-----------------
-- Addon Setup --
-----------------
local ecsName = "Enhanced Character Statistics"

EnhancedCharStats = LibStub("AceAddon-3.0"):NewAddon(ecsName, "AceConsole-3.0", "AceHook-3.0")
EnhancedCharStats:SetDefaultModuleLibraries("AceHook-3.0")
local ecs = LibStub("AceAddon-3.0"):GetAddon(ecsName)
local ecsVersion = GetAddOnMetadata(ecsName, "Version")
ecs.optionsFrame = {}

--Other Libs
local SL = LibStub("LibStatLogic-1.1")
local L = LibStub("AceLocale-3.0"):GetLocale(ecsName)

---------------------
-- Local Variables --
---------------------

local db = {}
local _, pClass = UnitClass("player")
local _, pRace = UnitRace("player")

--local wowBuildNo = tonumber((select(2, GetBuildInfo())))
--local loadstring = loadstring
local floor, format, select = floor, format, select
local strsplit, tolower = string.split, string.lower

local GetSpellInfo = GetSpellInfo
local GetGlyphSocketInfo = GetGlyphSocketInfo
local UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff

--Small functions
function percent(arg) 
	return format("%.2f%%",arg);
end

function PaperDollOpen()
	return PaperDollFrame:IsVisible();
end

-------------------------------
-- Dynamic Talent Tooltip Scan --
-------------------------------
-- Reads the live percentage straight out of a talent's own tooltip instead of
-- a hardcoded per-rank table, so hit/expertise/etc-style talents keep working
-- even if a patch or private server changes the numbers behind them.

local ECS_ScanTooltip = CreateFrame("GameTooltip", "ECS_ScanTooltip", nil, "GameTooltipTemplate")
ECS_ScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")

local talentTooltipCache = {}

local ECS_TalentScanFrame = CreateFrame("Frame")
ECS_TalentScanFrame:RegisterEvent("CHARACTER_POINTS_CHANGED")
ECS_TalentScanFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
ECS_TalentScanFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
ECS_TalentScanFrame:SetScript("OnEvent", function()
	table.wipe(talentTooltipCache)
end)

-- Scans a talent's tooltip and returns every "%" value found on it, in the
-- order they appear (top to bottom). The values already reflect the CURRENT
-- rank (Blizzard's tooltip shows the cumulative effect for points invested),
-- so callers should add the returned number directly rather than multiplying
-- it by rank.
function ecs:GetTalentTooltipValues(tab, num)
	local _, _, _, _, rank = GetTalentInfo(tab, num)
	if not rank or rank == 0 then return nil end

	local cacheKey = tab.."-"..num.."-"..rank
	local cached = talentTooltipCache[cacheKey]
	if cached then return cached end

	ECS_ScanTooltip:ClearLines()
	ECS_ScanTooltip:SetTalent(tab, num)

	local values = {}
	for i = 1, ECS_ScanTooltip:NumLines() do
		local fontString = _G["ECS_ScanTooltipTextLeft"..i]
		local text = fontString and fontString:GetText()
		if text then
			for value in text:gmatch("(%d+%.?%d*)%%") do
				table.insert(values, tonumber(value))
			end
		end
	end

	talentTooltipCache[cacheKey] = values
	return values
end

-- Convenience wrapper - returns a single % value (first match by default).
-- A HitDataTable/CritDataTable/StatsDataTable entry can set case.matchIndex
-- to pick a later number when a talent's tooltip lists more than one
-- percentage (e.g. a talent that touches two different stats at once).
function ecs:GetTalentTooltipPercent(tab, num, matchIndex)
	local values = ecs:GetTalentTooltipValues(tab, num)
	if not values then return nil end
	return values[matchIndex or 1]
end

--------------------
-- Initialization --
--------------------
function EnhancedCharStats:OnInitialize()

	--Creating Database Defaults
	local defaults = {
		profile = {
			ModuleEnabledState = {
				["*"] = true
			},
			General = {
			},
			Stats = {
				dodge = true,
				replenish = true,
				intreplenish = true,
				emptySpace = true,
				["*"] = true 
			},
			HitRating = {
				hitDebuff = false,
				heroicOn = false,
				armorPen = true,
				spellPen = true,
				armorPenLong = false,
				spellPenLong = false,
				hitCap = true,
			},
			
			CritRating = {
				Holy = true,
				Fire = true,
				Nature = true,
				Frost = true,
				Shadow = true,
				Arcane = true,
				["*"] = false,
			},
		},
	}
	if (pClass == "ROGUE") or (pClass == "WARRIOR") or (pClass == "DEATHKNIGHT") then
		defaults.profile.Stats.replenish = false;
		defaults.profile.Stats.intreplenish = false;
		defaults.profile.Stats["ADD_SPELL_DMG_MOD_INT"] = false;
	end
	
	-- Database Init
	self.db = LibStub("AceDB-3.0"):New("EnhancedCharStatsDB",defaults);
	self.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
	db = self.db.profile

	-- Enable/disable modules based on saved settings
	for name, module in self:IterateModules() do
		module:SetEnabledState(ecs:GetModuleEnabled(name) or false)
	end

	-- Add dual-spec support
	local LibDualSpec = LibStub('LibDualSpec-1.0')
	LibDualSpec:EnhanceDatabase(self.db, "EnhancedCharStats")
	local profileTable = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db) 
	LibDualSpec:EnhanceOptions(profileTable, self.db)

	self:SetupOptions();
	self:RegisterChatCommand("ecs", "ChatCommand");
	self:RegisterChatCommand("enhancedcharstats", "ChatCommand");

	self.OnInitialize = nil
end

function ecs:OnEnable()
	ecs:Hook("UpdatePaperdollStats",nil,true);
end

function ecs:OnDisable()
end

function ecs:ChatCommand(input)
	InterfaceOptionsFrame_OpenToCategory(self.optionsFrame["About"])
end

function ecs:OnProfileChanged(event, database, newProfileKey)
	db = self.db.profile
	for name, module in self:IterateModules() do 
		if db.ModuleEnabledState[name] then
			module:Enable()
		else
			module:Disable()
		end
		module:ReloadDB();
	end
end

function ecs:GetModuleEnabled(module)
	return db.ModuleEnabledState[module]
end

function ecs:SetModuleEnabled(module, value)
	if db.ModuleEnabledState[module] ~= value then
		if value then
			self:EnableModule(module)
		else
			self:DisableModule(module)
		end
	end
	db.ModuleEnabledState[module] = value
end

--------------
-- API Hook --
--------------

-- Have to hook because Blizzard default doesn't clear every stat: 
function ecs:UpdatePaperdollStats(prefix, index)
	if (PaperDollOpen()) then
		local stat3 = _G[prefix..3];
		local stat4 = _G[prefix..4];
		local stat5 = _G[prefix..5];
		stat3:SetScript("OnEnter",PaperDollStatTooltip);
		stat4:SetScript("OnEnter",PaperDollStatTooltip);
		stat5:SetScript("OnEnter",PaperDollStatTooltip);
	end
end

--------------
-- ECS Core --
--------------

--List used by Crit module and automatically generated configs.

ecs.SpellList = {}
if (pClass == "DEATHKNIGHT") then
	ecs.SpellList["Melee"] = {
		"Blood Strike", "Death Coil", "Death Strike", "Frost Strike", "Heart Strike",
		"Icy Touch", "Obliterate", "Plague Strike", "Rune Strike", "Scourge Strike",
	}
end
if (pClass == "DRUID") then
	ecs.SpellList["Melee"] = { "Rip", "Ferocious Bite", }
	ecs.SpellList["Spell"] = { 
		"Moonfire", "Starfire", "Starfall", "Wrath", "Healing Touch", "Nourish", "Regrowth",
	}
end
if (pClass == "HUNTER") then
	ecs.SpellList["Range"] = { 
		"Aimed Shot", "Arcane Shot", "Counterattack", "Explosive Shot", "Kill Shot",
		"Mongoose Bite", "Multi-Shot", "Raptor Strike", "Steady Shot", 
	}
end
if (pClass == "MAGE") then
	ecs.SpellList["Spell"] = { 
		"Arcane Blast", "Arcane Explosion", "Arcane Missiles", "Blast Wave", "Blizzard",
		"Cone of Cold", "Dragon's Breath", "Fireball", "Frostbolt", "Frostfire Bolt", 
		"Flamestrike", "Living Bomb", "Pyroblast", "Scorch",
	}
end
if (pClass == "PALADIN") then
	ecs.SpellList["Melee"] = {
		"Crusader Strike", "Divine Storm", "Hammer of Wrath", 
		"Judgement of Justice", "Judgement of Light", "Judgement of Wisdom", 
	}
	ecs.SpellList["Spell"] = { "Flash of Light", "Holy Light", "Holy Shock", }
end
if (pClass == "PRIEST") then
	ecs.SpellList["Spell"] = { 
		"Devouring Plague", "Mind Blast", "Mind Flay", "Mind Sear", "Prayer of Healing",
		"Shadow Word: Pain", "Shadow Word: Death", "Vampiric Touch",
	}
end
if (pClass == "ROGUE") then
	ecs.SpellList["Melee"] = {
		"Ambush", "Backstab", "Eviscerate", "Ghostly Strike", 
		"Hemorrhage", "Mutilate", "Riposte", "Sinister Strike", 
	}
end
if (pClass == "SHAMAN") then
	ecs.SpellList["Spell"] = { 
		"Chain Heal", "Chain Lightning", "Earth Shock", "Flame Shock", "Frost Shock", "Healing Wave", 
		"Lesser Healing Wave", "Lightning Bolt", "Lightning Shield", "Riptide", "Thunderstorm", 
	}
end
if (pClass == "WARLOCK") then
	ecs.SpellList["Spell"] = { 
		"Chaos Bolt", "Conflagrate", "Corruption", "Immolate", "Incinerate", 
		"Rain Of Fire", "Searing Pain", "Seed of Corruption", "Shadow Bolt", 
		"Shadowburn", "Shadowfury", "Shadowflame", "Unstable Affliction",
	}
end
if (pClass == "WARRIOR") then
	ecs.SpellList["Melee"] = {
		"Bloodthirst", "Cleave", "Devastate", "Heroic Strike", "Mortal Strike", 
		"Overpower", "Slam", "Shield Slam", "Thunder Clap", 
	}
end

local function PlayerBuff(buff)
	return UnitBuff("player", buff)
end

-- Need Global for loadstring
function ECS_PlayerHasGlyph(glyph, talentGroup)
	for i = 1, 6 do
		local _, _, glyphSpellID = GetGlyphSocketInfo(i, talentGroup)
		if glyphSpellID == glyph then
			return true
		end
	end
end

---------------
-- :ScanMods -- 
---------------
-- Main table scanning function used by ECS modules.

function ecs:ScanMods(dataTable, stat, school)
	local bonus = 0

	if (dataTable[stat]) and (type(dataTable[stat]) == "table") then
		
		for _, case in pairs(dataTable[stat]) do
			local ok = true
			--Commenting out features not used at the moment.
			--if ok and case.new and wowBuildNo < case.new then ok = nil end
			--if ok and case.old and wowBuildNo > case.old then ok = nil end
			if ok and case.spec and case.spec[school] == 0 then ok = nil end
			--if ok and case.condition and not loadstring("return "..case.condition)() then ok = nil end
			if ok and case.buff and not PlayerBuff(GetSpellInfo(case.buff)) then ok = nil end
			if ok and case.glyph and not ECS_PlayerHasGlyph(case.glyph) then ok = nil end
			if ok and case.buffset then
				local found = false
				for n=1, #case.buffset do 
					if (PlayerBuff(GetSpellInfo(case.buffset[n]))) then found = true end
				end
				if (not found) then ok = nil end
			end
			if ok then
				local rank = 0
				local set = 0

				-- Check if it requires a talent.
				if case.tab and case.num then
					_, _, _, _, rank = GetTalentInfo(case.tab, case.num)
				
				-- Check if it requires a set bonus
				elseif case.setbonus and case.gear then
					for n=1, #case.gear do
						if (IsEquippedItem(case.gear[n])) then set = set + 1 end
					end
					if set >= case.setbonus then rank = 1 end
				
				-- if it only requires a buff or glyph
				else rank = 1
				end

				-- Now proceed to calcuate ranks.
				if rank and rank ~= 0 then

					-- Dynamic: read the value straight off the talent's own tooltip
					-- instead of a hardcoded rank table. Keeps working across patch/
					-- balance changes since it's the same text the player sees.
					if (case.dynamic) and case.tab and case.num then
						local tooltipValue = ecs:GetTalentTooltipPercent(case.tab, case.num, case.matchIndex)
						if tooltipValue then
							bonus = bonus + tooltipValue
						else
							-- Tooltip scan failed (unexpected text/localization) - fall back
							-- to a naive 1%-per-rank guess rather than silently giving 0.
							bonus = bonus + rank
						end

					-- Check if there is a rank case.
					elseif (case.rank) then
						-- If Rank is a single rank. 
						if (type(case.rank) ~= "table") then
							bonus = bonus + case.rank
						-- If its a table instead
						elseif (case.rank[rank]) then 
							bonus = bonus + case.rank[rank]
						end

					-- Check if its a constant rank multiple.
					elseif (case.rjump) then
						bonus = bonus + rank * case.rjump

					-- If there is no jump or rank the jump is considered to be 1.
					else bonus = bonus + rank
					end

				end
			end
		end
	end

	return bonus
end