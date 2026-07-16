-----------------
-- Module Setup --
-----------------
local ecsName = "Enhanced Character Statistics"
local ecs = LibStub("AceAddon-3.0"):GetAddon(ecsName)
local ecs_Stats = ecs:NewModule("Stats")

local SL = LibStub("LibStatLogic-1.1")
local L = LibStub("AceLocale-3.0"):GetLocale(ecsName)

-- Localizations
local db = {}
local _, pClass = UnitClass("player")
local _, pRace = UnitRace("player")

local floor = floor

local GameTooltip = GameTooltip
local UnitStat = UnitStat
local UnitArmor = UnitArmor
local UnitManaMax = UnitManaMax
local UnitAttackPower = UnitAttackPower

local CR_PARRY = 4;
local CR_CRIT_SPELL = 11;

-----------------
-- Module Init --
-----------------
function ecs_Stats:OnEnable()
	ecs_Stats:SecureHook("PaperDollFrame_SetStat");
	ecs_Stats:SecureHook("PaperDollFrame_SetArmor");
	ecs_Stats:SecureHook("PaperDollFrame_SetAttackPower");
	ecs_Stats:SecureHook("PaperDollFrame_SetManaRegen");
	db = EnhancedCharStats.db.profile.Stats
end

function ecs_Stats:ReloadDB()
	db = EnhancedCharStats.db.profile.Stats
end

----------------------
-- StatLogic Tables --
----------------------
local GetStatList = {"Str", "Agi", "Sta", "Int", "Spi", }

local GetModList = {}
if (pClass == "DEATHKNIGHT") then
	GetModList["Str"] = { "ADD_CR_PARRY_MOD_STR", }
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_INT", }
	GetModList["Armor"] = { "ADD_AP_MOD_ARMOR", }
end
if (pClass == "DRUID") then
	GetModList["Agi"] = { "ADD_HEALING_MOD_AGI", }
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_INT", "ADD_MANA_REG_MOD_INT", }
	GetModList["Spi"] = { "ADD_SPELL_DMG_MOD_SPI", "ADD_HEALING_MOD_SPI", }
end
if (pClass == "HUNTER") then
	GetModList["Sta"] = { "ADD_AP_MOD_STA", }
	GetModList["Int"] = { "ADD_RANGED_AP_MOD_INT", "ADD_SPELL_DMG_MOD_INT",  }
end
if (pClass == "MAGE") then
	GetModList["Int"] = { "ADD_ARMOR_MOD_INT", "ADD_SPELL_DMG_MOD_INT", }
	GetModList["Spi"] = { "ADD_SPELL_CRIT_RATING_MOD_SPI", }
end
if (pClass == "PALADIN") then
	GetModList["Str"] = { "ADD_SPELL_DMG_MOD_STR", }
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_INT", }
	GetModList["AP"] = { "ADD_SPELL_DMG_MOD_AP", }
end
if (pClass == "PRIEST") then
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_INT", }
	GetModList["Spi"] = { "ADD_SPELL_DMG_MOD_SPI", }
end
if (pClass == "ROGUE") then
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_INT", }
end
if (pClass == "SHAMAN") then
	GetModList["Int"] = { "ADD_AP_MOD_INT", "ADD_HEALING_MOD_INT", "ADD_MANA_REG_MOD_INT", "ADD_SPELL_DMG_MOD_INT", }
	GetModList["AP"] = { "ADD_SPELL_DMG_MOD_AP", }
end
if (pClass == "WARLOCK") then
	GetModList["Sta"] = { "ADD_SPELL_DMG_MOD_PET_STA", }
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_PET_INT", }
	GetModList["Spi"] = { "ADD_SPELL_DMG_MOD_SPI", }
end
if (pClass == "WARRIOR") then
	GetModList["Int"] = { "ADD_SPELL_DMG_MOD_INT", }
	GetModList["Armor"] = { "ADD_AP_MOD_ARMOR", }
end

local GetTooltipText = {
	ADD_CR_PARRY_MOD_STR		= L["INC_PARRY_CHANCE"],
	ADD_AP_MOD_STA			= L["INC_ATTACK_POWER"],
	ADD_AP_MOD_INT			= L["INC_ATTACK_POWER"],
	ADD_AP_MOD_ARMOR		= L["INC_ATTACK_POWER"],
	ADD_SPELL_DMG_MOD_STR		= L["INC_SPELL_POWER"],
	ADD_SPELL_DMG_MOD_STA		= L["INC_SPELL_POWER"],
	ADD_SPELL_DMG_MOD_INT		= L["INC_SPELL_POWER"],
	ADD_SPELL_DMG_MOD_SPI		= L["INC_SPELL_POWER"],
	ADD_SPELL_DMG_MOD_AP		= L["INC_SPELL_POWER"],
	ADD_HEALING_MOD_AGI		= L["INC_HEALING_POWER"],
	ADD_HEALING_MOD_INT		= L["INC_HEALING_POWER"],
	ADD_HEALING_MOD_SPI		= L["INC_HEALING_POWER"],
	ADD_MANA_REG_MOD_INT		= L["INC_MANA_REGEN"],
	ADD_RANGED_AP_MOD_INT		= L["INC_RANGED_POWER"],
	ADD_ARMOR_MOD_INT		= L["INC_ARMOR"],
	ADD_SPELL_CRIT_RATING_MOD_SPI	= L["INC_SPELL_CRIT"],
	ADD_SPELL_DMG_MOD_PET_STA	= L["INC_SPELL_POWER_PETSTA"],
	ADD_SPELL_DMG_MOD_PET_INT	= L["INC_SPELL_POWER_PETINT"],
}

---------------------
-- Stats DataTable --
---------------------
local StatsDataTable = {
	["ADD_SPELL_DMG_MOD_INT"] = {
		-- Wrath of Spellfire 3 pieces: Increases spell power by 7% of your total Intellect.
		["Wrath of Spellfire"] = {
			["setbonus"] = 3,
			["gear"] = { 21846, 21847, 21849, },
			["rank"] = 0.07,
		},
		-- Whitemend Wisdom 2 pieces: Increases spell power by 10% of your total Intellect.
		["Whitemend Wisdom"] = {
			["setbonus"] = 2,
			["gear"] = { 24264, 24261, },
			["rank"] = 0.1,
		},
	},
}

-------------------
-- Scan Function --
-------------------
function ecs_Stats:AddTooltipLine(statFrame, text)
	if (not statFrame.tooltip2) then
		statFrame.tooltip2 = text
	else 
		statFrame.tooltip2 = statFrame.tooltip2.."\n"..text
	end
end

function ecs_Stats:ScanTooltipMods(statFrame, Stat, Mod)
	emptySpace = false
	local total
	for n=1, #GetModList[Mod] do
		local StatMod, SLMod = GetModList[Mod][n]
		-- If there is any conversions to do.
		SLMod = SL:GetStatMod(StatMod)
		-- No need to call ScanMods when only 1 out of 30 mods actually return something.
		if (StatMod == "ADD_SPELL_DMG_MOD_INT") then 
			SLMod = SLMod + ecs:ScanMods(StatsDataTable,StatMod)
		end
		if (db[StatMod]) and (SLMod > 0) then
			total = floor((Stat*SLMod)+0.5);
			--If conversion is a Rating, convert into percent chance
			if (StatMod == "ADD_CR_PARRY_MOD_STR") then
				total = percent(SL:GetEffectFromRating(total, CR_PARRY));
			end
			if (StatMod == "ADD_SPELL_CRIT_RATING_MOD_SPI") then
				total = percent(SL:GetEffectFromRating(total, CR_CRIT_SPELL));
			end
			--Insert new data into the tooltip text, insert empty space if possible.
			if (db.emptySpace) and (not emptySpace) then
				ecs_Stats:AddTooltipLine(statFrame, "");
				emptySpace = true;
			end
			ecs_Stats:AddTooltipLine(statFrame, GetTooltipText[StatMod]..total);
		end
	end
end

---------------
-- API Hooks --
---------------

function ecs_Stats:PaperDollFrame_SetStat(statFrame, statIndex)
	if (PaperDollOpen()) then
		local _, statNum = UnitStat("player",statIndex);
		local statList = GetStatList[statIndex]
		if (type(GetModList[statList]) == "table") then
			ecs_Stats:ScanTooltipMods(statFrame, statNum, statList);
		end
		if (db.dodge) and (statIndex == 2) then
			local ModAgi = percent(SL:GetDodgeFromAgi(statNum));
			ecs_Stats:AddTooltipLine(statFrame,L["INC_DODGE"]..ModAgi);
		end
		if (db.intreplenish) and (statIndex == 4) then
			local ModInt = floor((statNum * 15 * 0.01) + 0.5)
			ecs_Stats:AddTooltipLine(statFrame,L["INC_REPLENISH"]..ModInt);
		end
		statFrame:Show(); 
	end
end

function ecs_Stats:PaperDollFrame_SetArmor(statFrame, unit)
	if (PaperDollOpen()) then
		if (type(GetModList["Armor"]) == "table") then
			ecs_Stats:ScanTooltipMods(statFrame, UnitArmor("player"), "Armor");
		end
	end
end

function ecs_Stats:PaperDollFrame_SetAttackPower(statFrame, unit)
	if (PaperDollOpen()) then
		if (type(GetModList["AP"]) == "table") then
			ecs_Stats:ScanTooltipMods(statFrame, UnitAttackPower("player"), "AP");
		end
	end
end

function ecs_Stats:PaperDollFrame_SetManaRegen(statFrame)
	if (db.replenish) and (PaperDollOpen()) then
		local replenish = floor((UnitManaMax("player") * 0.01) + 0.5)
		ecs_Stats:AddTooltipLine(statFrame, replenish..L["REPLENISH"]);
	end
end