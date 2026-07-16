-----------------
-- Addon Setup --
-----------------
local ecsName = "Enhanced Character Statistics"

local ecs = LibStub("AceAddon-3.0"):GetAddon(ecsName)
local ecsVersion = GetAddOnMetadata(ecsName, "Version")

local L			= LibStub("AceLocale-3.0"):GetLocale(ecsName)
local AceConfig		= LibStub("AceConfig-3.0")
local AceConfigReg	= LibStub("AceConfigRegistry-3.0")
local AceConfigDialog	= LibStub("AceConfigDialog-3.0")

local modularOptions = {}

--Set Up Faction options. Hidden = True
local pFaction = UnitFactionGroup("player")
local alliance, horde = true, true
if pFaction == "Alliance" then alliance = false end
if pFaction == "Horde" then horde = false end

--Set UP Mana-bar check. Hidden = True
local mana = true
local pPower = UnitPowerType("player")
if pPower == 0 then mana = false end

--Set Up Class options. Hidden = True
local pClassLocal, pClass = UnitClass("player")
-------------------------
-- Localized Constants --
-------------------------
local STRENGTH = SPELL_STAT1_NAME
local AGILITY = SPELL_STAT2_NAME
local STAMINA = SPELL_STAT3_NAME
local INTELLECT = SPELL_STAT4_NAME
local SPIRIT = SPELL_STAT5_NAME
local ARMOR = ARMOR
local ATTACK_POWER = ATTACK_POWER_TOOLTIP
local MANA_REGEN = MANA_REGEN
local HIT_RATING = COMBAT_RATING_NAME6
local CRIT_RATING = COMBAT_RATING_NAME9

local MELEE = PLAYERSTAT_MELEE_COMBAT
local RANGE = PLAYERSTAT_RANGED_COMBAT
local SPELL = PLAYERSTAT_SPELL_COMBAT
local ENABLE = ENABLE
local SPELLS = SPELLS
local ABILITIES = ABILITIES

local DAMAGE_SCHOOL = DAMAGE_SCHOOL_TEXT
local DAMAGE_SCHOOLS = {
	DAMAGE_SCHOOL1, -- Physical
	DAMAGE_SCHOOL2,	-- Holy
	DAMAGE_SCHOOL3, -- Fire
	DAMAGE_SCHOOL4, -- Nature
	DAMAGE_SCHOOL5, -- Frost
	DAMAGE_SCHOOL6, -- Shadow
	DAMAGE_SCHOOL7, -- Arcane
} 

-------------------
-- Getter Setter --
-------------------
local function getter(info)
	local db = EnhancedCharStats.db.profile
	local opt,arg = strsplit(".", info.arg);
	if (arg) then
		return db[opt][arg];
	else
		return db[opt];
	end
end

local function setter(info, val)
	local db = EnhancedCharStats.db.profile
	local opt,arg = strsplit(".", info.arg);
	if (arg) then
		db[opt][arg] = val;
	else
		db[opt] = val;
	end
end

-- Config-Creating functions.

-- CreateToggle
-- Desc, Hidden, Width and Prefix are optional. 
-- Prefix is to differenciate several options with the same name.
-- Locale makes you use the localized name instead. Until i find a way to more dynamically find it.
local function CreateToggle(table, order, name, arg, desc, prefix, locale, hidden, width)
	local tableName = name
	if (prefix) then tableName = prefix..name end
	table["args"][tableName] = {}
	local opt = table["args"][tableName]
	opt["order"] = order
	opt["type"] = "toggle"
	if (locale) then name = L[name] end
	opt["name"] = name
	opt["arg"] = arg
	if (hidden) then opt["hidden"] = hidden end
	if (desc) and (locale) then desc = L[desc] end
	if (desc) then opt["desc"] = desc end
	if (width) then opt["width"] = width end
end
local function CreateHeader(table, order, name, prefix, hidden)
	local tableName = name
	if (prefix) then tableName = prefix..name end
	table["args"][tableName.."Header"] = {}
	local opt = table["args"][tableName.."Header"]
	opt["order"] = order
	opt["type"] = "header"
	opt["name"] = name
	if (hidden) then opt["hidden"] = hidden end
end
local function GenerateOptionList(optTable, baseord, listTable, headername)
	local ord = baseord
	CreateHeader(optTable, ord, pClassLocal.." "..headername)
	ord = ord + 1
	for i=1, #listTable do
		local currSpell = listTable[i]
		CreateToggle(optTable, ord, currSpell, "CritRating."..currSpell);
		ord = ord + 1
	end
end
-------------------
-- Options Menus --
-------------------
local options = nil
local function fullOptions()
	
	-- There isn't many global options for ECS yet. :P
	if (not options) then
		options = {
			type = "group",
			name = ecsName,
			get = getter,
			set = setter,
			args = {
				General = {
					order	= 1,
					type	= "group",
					name	= "General",
					args	= {
						ecsName = {
							order	= 1,
							type	= "description",
							name	= L["ECS_DESC"],
						},
					},
				},
			},
		}

		for k,v in pairs(modularOptions) do
			options.args[k] = (type(v) == "function") and v() or v;
		end
	end
	return options;
end

------------------
-- Stats Module -- 
------------------
local Stats = nil
local function giveStats()
	
	-- Create Core config.
	if (not Stats) then
		Stats = {
			type = "group",
			name = ecsName,
			get = getter,
			set = setter,
			args = {
				modEnable = {
					order	= 1,
					type	= "toggle",
					name	= ENABLE,
					desc	= L["MODULE_STATS"],
					get	= function() return ecs:GetModuleEnabled("Stats") end,
					set	= function(info, value) ecs:SetModuleEnabled("Stats", value) end,
				},
				statsEmptySpace = {
					order	= 2,
					type	= "toggle",
					name	= L["GENERAL_EMPTYSPACE"],
					desc	= L["GENERAL_EMPTYSPACE_DESC"],
					arg	= "Stats.emptySpace",
				},
			},
		}
	end
	-- Create the more dynamic controls now. 
	-- Order: 10 Str, 20 Agi, 30, Sta, 40 Int, 50, Spi, 60 Custom, 70 Mana.
	CreateHeader(Stats, 21, AGILITY);
	CreateHeader(Stats, 41, INTELLECT);
	CreateHeader(Stats, 71, MANA_REGEN, nil, mana);
	CreateToggle(Stats, 22, "Show Dodge", "Stats.dodge", "ADD_DODGE", "agi")
	CreateToggle(Stats, 42, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_INT", "ADD_SPELL_DMG_MOD_INT", "int", true)
	CreateToggle(Stats, 49, "Show Replenish", "Stats.intreplenish", "REPLENISH_INT_DESC", "int", true, mana)
	CreateToggle(Stats, 72, "Show Replenish", "Stats.replenish", "REPLENISH_REGEN_DESC", "mana", true, mana)
	
	if (pClass == "DEATHKNIGHT") then
		CreateHeader(Stats, 11, STRENGTH);
		CreateHeader(Stats, 61, ARMOR);
		CreateToggle(Stats, 12, "Show Parry", "Stats.ADD_CR_PARRY_MOD_STR", "ADD_CR_PARRY_MOD_STR", "str", true)
		CreateToggle(Stats, 62, "Show Attack Power", "Stats.ADD_AP_MOD_ARMOR","ADD_AP_MOD_ARMOR", "armor", true)
	end
	if (pClass == "DRUID") then
		CreateHeader(Stats, 51, SPIRIT)
		CreateToggle(Stats, 23, "Show Healing", "Stats.ADD_HEALING_MOD_AGI","ADD_HEALING_MOD_AGI", "agi", true)
		CreateToggle(Stats, 43, "Show Mana Regen", "Stats.ADD_MANA_REG_MOD_INT", "ADD_MANA_REG_MOD_INT", "int", true)
		CreateToggle(Stats, 52, "Show Healing", "Stats.ADD_HEALING_MOD_SPI","ADD_HEALING_MOD_SPI", "spi", true)
		CreateToggle(Stats, 53, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_SPI", "ADD_SPELL_DMG_MOD_SPI", "spi", true)
	end
	if (pClass == "HUNTER") then
		CreateHeader(Stats, 31, STAMINA);
		CreateToggle(Stats, 32, "Show Attack Power", "Stats.ADD_AP_MOD_STA", "ADD_AP_MOD_STA", "sta", true)
		CreateToggle(Stats, 43, "Show Ranged Attack Power", "Stats.ADD_RANGED_AP_MOD_INT", "ADD_RANGED_AP_MOD_INT", "int", true)
	end
	if (pClass == "MAGE") then
		CreateHeader(Stats, 51, SPIRIT)
		CreateToggle(Stats, 43, "Show Armor", "Stats.ADD_ARMOR_MOD_INT", "ADD_ARMOR_MOD_INT", "int", true)
		CreateToggle(Stats, 52, "Show Spell Critical", "Stats.ADD_SPELL_CRIT_RATING_MOD_SPI", "ADD_SPELL_CRIT_RATING_MOD_SPI", "spi", true)
	end
	if (pClass == "PALADIN") then
		CreateHeader(Stats, 11, STRENGTH);
		CreateHeader(Stats, 61, ATTACK_POWER)
		CreateToggle(Stats, 12, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_STR", "ADD_SPELL_DMG_MOD_STR", "str", true)
		CreateToggle(Stats, 62, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_AP","ADD_SPELL_DMG_MOD_AP", "ap", true)
	end
	if (pClass == "PRIEST") then 
		CreateHeader(Stats, 51, SPIRIT)
		CreateToggle(Stats, 52, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_SPI", "ADD_SPELL_DMG_MOD_SPI", "spi", true)
	end
	--if (pClass == "ROGUE") then
	--end
	if (pClass == "SHAMAN") then
		CreateHeader(Stats, 61, ATTACK_POWER)
		CreateToggle(Stats, 43, "Show Healing", "Stats.ADD_HEALING_MOD_INT","ADD_HEALING_MOD_INT", "int", true)
		CreateToggle(Stats, 44, "Show Attack Power", "Stats.ADD_AP_MOD_INT","ADD_AP_MOD_INT", "int", true)
		CreateToggle(Stats, 45, "Show Mana Regen", "Stats.ADD_MANA_REG_MOD_INT", "ADD_MANA_REG_MOD_INT", "int", true)
		CreateToggle(Stats, 62, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_AP","ADD_SPELL_DMG_MOD_AP", "ap", true)
	end
	if (pClass == "WARLOCK") then
		CreateHeader(Stats, 51, SPIRIT)
		CreateHeader(Stats, 61, PET)
		CreateToggle(Stats, 52, "Show Spellpower", "Stats.ADD_SPELL_DMG_MOD_SPI", "ADD_SPELL_DMG_MOD_SPI", "spi", true)
		CreateToggle(Stats, 62, "Show Spellpower (Sta)", "Stats.ADD_SPELL_DMG_MOD_PET_STA", "ADD_SPELL_DMG_MOD_PET_STA", "petsta", true)
		CreateToggle(Stats, 62, "Show Spellpower (Int)", "Stats.ADD_SPELL_DMG_MOD_PET_INT", "ADD_SPELL_DMG_MOD_PET_INT", "petint", true)
	end
	if (pClass == "WARRIOR") then
		CreateHeader(Stats, 61, ARMOR);
		CreateToggle(Stats, 62, "Show Attack Power", "Stats.ADD_AP_MOD_ARMOR","ADD_AP_MOD_ARMOR", "armor", true)
	end

	return Stats;
end

-----------------------
-- Hit Rating Module --
-----------------------
local HitRating = nil
local function giveHitRating()

	if (not HitRating) then
		HitRating = {
			type = "group",
			name = ecsName,
			get = getter,
			set = setter,
			args = {
				modEnable = {
					order	= 1,
					type	= "toggle",
					name	= ENABLE,
					desc	= L["MODULE_HIT"],
					get	= function() return ecs:GetModuleEnabled("Hit Rating") end,
					set	= function(info, value) ecs:SetModuleEnabled("Hit Rating", value) end,
					width	= "full",
				},
				displayHitCap = {
					order	= 2,
					type	= "toggle",
					name	= L["Show Hit Cap"],
					desc	= L["SHOW_HITCAP_DESC"],
					arg	= "HitRating.hitCap",
				},
				meleeHeader = {
					order	= 11,
					type	= "header",
					name	= MELEE,
				},
				displayArmorPen = {
					order	= 12,
					type	= "toggle",
					name	= L["SHOW_ARMORPEN"],
					desc	= L["SHOW_ARMORPEN_DESC"],
					arg	= "HitRating.armorPen",
					--width	= "double",
				},
				displayArmorPenLong = {
					order	= 13,
					type	= "toggle",
					name	= L["SHOW_VERBOSE"],
					desc	= L["SHOW_ARMORPEN_LONG_DESC"],
					arg	= "HitRating.armorPenLong",
				},
				--[[
				rangeHeader = {
					order	= 21,
					type	= "header",
					name	= RANGE,
				}, ]]
				spellHeader = {
					order	= 31,
					type	= "header",
					name	= SPELL,
				},
				spellDebuffOn = {
					order	= 32,
					type	= "toggle",
					name	= L["HIT_DEBUFF"],
					desc	= L["HIT_DEBUFF_DESC"],
					arg	= "HitRating.hitDebuff",
				},
				spellHeroicOn = {
					order	= 33,
					type	= "toggle",
					name	= L["HIT_HEROIC"],
					desc	= L["HIT_HEROIC_DESC"],
					arg	= "HitRating.heroicOn",
				},
				displaySpellPen = {
					order	= 34,
					type	= "toggle",
					name	= L["SHOW_SPELLPEN"],
					desc	= L["SHOW_SPELLPEN_DESC"],
					arg	= "HitRating.spellPen",
					--width	= "double",
				},
				dispalySpellPenLong = {
					order	= 35,
					type	= "toggle",
					name	= L["SHOW_VERBOSE"],
					desc	= L["SHOW_SPELLPEN_LONG_DESC"],
					arg	= "HitRating.spellPenLong",
				},
			},
		}
	end

	return HitRating;
end

-----------------------
-- Crit Rating Module --
-----------------------
local CritRating = nil
local function giveCritRating()

	-- Global Options related to this module.
	if (not CritRating) then
		CritRating = {
			type = "group",
			name = ecsName,
			get = getter,
			set = setter,
			args = {
				modEnable = {
					order	= 1,
					width	= "full",
					type	= "toggle",
					name	= ENABLE,
					desc	= L["MODULE_CRIT"], 
					get	= function() return ecs:GetModuleEnabled("Crit Rating") end,
					set	= function(info, value) ecs:SetModuleEnabled("Crit Rating", value) end,
				},
			},
		}
	end
	
	--Options to disable Base school crits.
	local ord = 3
	CreateHeader(CritRating, ord, DAMAGE_SCHOOL)
	ord = ord + 1
	-- Skip Physical
	for i=2, MAX_SPELL_SCHOOLS do
		CreateToggle(CritRating, ord, DAMAGE_SCHOOLS[i], "CritRating."..DAMAGE_SCHOOLS[i]);
		ord = ord + 1
	end
	if (ecs.SpellList["Melee"]) then 
		GenerateOptionList(CritRating, ord + 10, ecs.SpellList["Melee"], ABILITIES) 
	end
	if (ecs.SpellList["Range"]) then
		GenerateOptionList(CritRating, ord + 30, ecs.SpellList["Range"], RANGE.." "..ABILITIES)
	end
	if (ecs.SpellList["Spell"]) then 
		GenerateOptionList(CritRating, ord + 50, ecs.SpellList["Spell"], SPELLS) 
	end

	return CritRating;
end

-------------------
-- Options Setup --
-------------------
local function giveProfiles()
	return LibStub("AceDBOptions-3.0"):GetOptionsTable(EnhancedCharStats.db)
end

function ecs:SetupOptions()
	AceConfigReg:RegisterOptionsTable(ecsName, fullOptions);
	self.optionsFrame = AceConfigDialog:AddToBlizOptions(ecsName, nil, nil, "General");

	-- Fill up our modular options...
	self:RegisterModuleOptions("Stats", giveStats());
	self:RegisterModuleOptions(HIT_RATING, giveHitRating());
	self:RegisterModuleOptions("Crit Rating", giveCritRating());
	self:RegisterModuleOptions("Profiles", giveProfiles());

	-- Add in the about panel to the Bliz options
	if LibStub:GetLibrary("LibAboutPanel", true) then
		self.optionsFrame["About"] = LibStub:GetLibrary("LibAboutPanel").new(ecsName,"EnhancedCharStats")
	end
end

function ecs:RegisterModuleOptions(name, optionsTable)
	modularOptions[name] = optionsTable
	self.optionsFrame[name] = AceConfigDialog:AddToBlizOptions(ecsName, name, ecsName, name)
end