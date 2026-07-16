-----------------
-- Module Setup --
-----------------
local ecsName = "Enhanced Character Statistics"
local ecs = LibStub("AceAddon-3.0"):GetAddon(ecsName)
local ecs_Hit = ecs:NewModule("Hit Rating")

local L = LibStub("AceLocale-3.0"):GetLocale(ecsName)


-- Localizations
local db = {}
local _, pClass = UnitClass("player")

local GameTooltip = GameTooltip
local GetSpellInfo = GetSpellInfo
local GetCombatRating = GetCombatRating
local GetNumTalentTabs = GetNumTalentTabs
local GetTalentTabInfo = GetTalentTabInfo
local GetSpellPenetration = GetSpellPenetration
local GetArmorPenetration = GetArmorPenetration
local UnitBuff, UnitDebuff = UnitBuff, UnitDebuff
local GetCombatRatingBonus = GetCombatRatingBonus

local HIGHLIGHT_FONT = HIGHLIGHT_FONT_COLOR_CODE -- White
local FONT_CLOSE = FONT_COLOR_CODE_CLOSE -- "|r"
local NORMAL_R = NORMAL_FONT_COLOR.r
local NORMAL_G = NORMAL_FONT_COLOR.g
local NORMAL_B = NORMAL_FONT_COLOR.b

local CR_HIT_MELEE = 6;
local CR_HIT_RANGED = 7;
local CR_HIT_SPELL = 8;
local CR_ARMOR_PEN = 25;
local HIT_RATING = COMBAT_RATING_NAME6
local RATING = RATING

local HitCapColor = { r = 1, g = 0.4, b = 0 }
local SpellHitCap = percent(17)
local MeleeHitCap = percent(8.2)
local DWHitCap = percent(27)

-----------------
-- Module Init --
-----------------
function ecs_Hit:OnEnable()
	ecs_Hit:SecureHook("UpdatePaperdollStats");
	db = EnhancedCharStats.db.profile.HitRating
end

function ecs_Hit:OnDisable()
	ecs_Hit:Unhook("UpdatePaperdollStats");
end

function ecs_Hit:ReloadDB()
	db = EnhancedCharStats.db.profile.HitRating
end

-------------------
-- Hit DataTable --
-------------------
-- NOTE: every entry below uses ["dynamic"] = true, which means the % bonus is
-- read straight off the talent's own tooltip (see ecs:GetTalentTooltipPercent
-- in EnhancedCharStats.lua) rather than a hardcoded per-rank number. This is
-- what keeps these working if a patch or private server changes the values -
-- there's no per-rank table here to go stale.
local HitDataTable = {}
if (pClass == "DEATHKNIGHT") then
	HitDataTable["CR_HIT_MELEE"] = {
		-- Nerves of Cold Steel - OneHanded/DW Hit
		["Nerves of Cold Steel"] = {
			["tab"] = 2,
			["num"] = 6,
			["spec"] = { 1, 0, 1, },
			["dynamic"] = true,
		},
	}
	HitDataTable["CR_HIT_SPELL"] = {
		-- Virulance: Diseases Hit (and other spells)
		["Virulance"] = {
			["tab"] = 3,
			["num"] = 2,
			["dynamic"] = true,
		},
	}
end
if (pClass == "DRUID") then
	HitDataTable["CR_HIT_SPELL"] = {
		-- Balance of Power: Arcane Hit
		["Balance of Power"] = {
			["tab"] = 1,
			["num"] = 17,
			["dynamic"] = true,
		},
	}
end
--Ackward implementation not added yet. 
--if (pClass == "HUNTER") then
--	HitDataTable["CR_HIT_RANGE"] = {
--		-- Focused Aim: Range Hit
--		["Focused Aim"] = {
--			["tab"] = 2,
--			["num"] = 3,
--			["dynamic"] = true,
--		},
--	}
--end
if (pClass == "MAGE") then
	HitDataTable["CR_HIT_SPELL"] = {
		-- Arcane Focus: Arcane Hit
		["Arcane Focus"] = {
			["tab"] = 1,
			["num"] = 2,
			["spec"] = { 1, 0, 0, },
			["dynamic"] = true,
		},
		-- Elemental Precision: Spell hit
		["Elemental Precision"] = {
			["tab"] = 3,
			["num"] = 6,
			["dynamic"] = true,
		},
	}
end
--if (pClass == "PALADIN") then
--end
if (pClass == "PRIEST") then
	HitDataTable["CR_HIT_SPELL"] = {
		-- Shadow Focus - Shadow Spell Hit
		["Shadow Focus"] = {
			["tab"] = 1,
			["num"] = 17,
			["spec"] = { 0, 0, 1, },
			["dynamic"] = true,
		},
	}
end
if (pClass == "ROGUE") then
	HitDataTable["CR_HIT_MELEE"] = {
			-- Precision - Melee Hit
		["Precision"] = {
			["tab"] = 2,
			["num"] = 6,
			["dynamic"] = true,
		},
	}
	HitDataTable["CR_HIT_SPELL"] = {
		-- Precision - Spell Hit (Poisons are spells)
		["Precision"] = {
			["tab"] = 2,
			["num"] = 6,
			["dynamic"] = true,
		},
	}
end
if (pClass == "SHAMAN") then
	HitDataTable["CR_HIT_MELEE"] = {
		-- Dual Wield Specialization - DualWield Hit
		["Dual Wield Specialization"] = {
			["tab"] = 2,
			["num"] = 19,
			["spec"] = { 0, 0, 1, },
			["dynamic"] = true,
		},
	}
	HitDataTable["CR_HIT_SPELL"] = {
		-- Elemental Precision - Elemental Spell Hit
		["Elemental Precision"] = {
			["tab"] = 1,
			["num"] = 14,
			["spec"] = { 1, 0, 0, },
			["dynamic"] = true,
		},
		-- Dual Wield Specialization - DualWield Spell Hit
		["Dual Wield Specialization"] = {
			["tab"] = 2,
			["num"] = 19,
			["spec"] = { 1, 1, 1, },
			["dynamic"] = true,
		},
	}
end
if (pClass == "WARLOCK") then
	HitDataTable["CR_HIT_SPELL"] = {
		-- Suppression - Spell Hit
		["Suppression"] = {
			["tab"] = 1,
			["num"] = 2,
			["dynamic"] = true,
		},
	}
end
if (pClass == "WARRIOR") then
	HitDataTable["CR_HIT_MELEE"] = {
		-- Precision - Melee Hit
		["Precision"] = {
			["tab"] = 2,
			["num"] = 13,
			["dynamic"] = true,
		},
	}
end
---------------
-- API Hooks --
---------------
function ecs_Hit:UpdatePaperdollStats(prefix, index)
	if (PaperDollOpen()) then
		local stat3 = _G[prefix..3];
		local stat4 = _G[prefix..4];
		local stat5 = _G[prefix..5];
		stat3:SetScript("OnEnter",PaperDollStatTooltip);
		stat4:SetScript("OnEnter",PaperDollStatTooltip);
		stat5:SetScript("OnEnter",PaperDollStatTooltip);
		if ( index == "PLAYERSTAT_MELEE_COMBAT" ) then
			stat4:SetScript("OnEnter", ecs_MeleeHit)
			-- Handling Crit module business again
			if (ecs:GetModuleEnabled("Crit Rating")) then
				stat5:SetScript("OnEnter", ecs_MeleeCrit);
			end
		end
		if ( index == "PLAYERSTAT_RANGED_COMBAT") then
			if (ecs:GetModuleEnabled("Crit Rating")) then
				stat5:SetScript("OnEnter", ecs_RangedCrit);
			end
		end
		if ( index == "PLAYERSTAT_SPELL_COMBAT" ) then
			stat3:SetScript("OnEnter", ecs_SpellHit);
			--Also handle Crit module hooking, or else it causes conflicts.
			if (ecs:GetModuleEnabled("Crit Rating")) then
				stat4:SetScript("OnEnter",ecs_SpellCrit);
			else 
				stat4:SetScript("OnEnter", CharacterSpellCritChance_OnEnter);
			end
		end
	end
end

-----------------------------------
-- Shared Hit Data (UI-agnostic) --
-----------------------------------
-- These build a plain-data breakdown of the hit tooltip - no GameTooltip calls.
-- The Blizzard paperdoll renderers below consume them, and so does the
-- DragonUI_NewEra compatibility module (ECS_DragonUI.lua) for its own sidebar
-- tooltip format. Keeping the calculation in one place means both UIs always
-- agree and only need to be fixed once.
local NumMeleeTabs = { L["ONE_HANDED"], L["TWO_HANDED"], L["DUAL_WIELD"], }
local MeleeTabTexture = { 20196, 55107, 30798 }
-- MeleeTabTexture SpellIDs { One-Handed Weapon Spec, Two-Handed Weapon Spec, Dual Wield }

function ecs_Hit:BuildSpellHitData()
	local spellHitBonus = GetCombatRatingBonus(CR_HIT_SPELL)
	local data = {
		rating = GetCombatRating(CR_HIT_SPELL),
		ratingBonus = spellHitBonus,
		tabs = {},
	}
	for i = 1, GetNumTalentTabs() do
		local bonusHit = ecs:ScanMods(HitDataTable, "CR_HIT_SPELL", i) + ecs_Hit:HitBuffs("spell")
		local tabName, tabTexture = GetTalentTabInfo(i)
		table.insert(data.tabs, { name = tabName, texture = tabTexture, percent = spellHitBonus + bonusHit })
	end
	if db.hitCap then
		data.hitCap = SpellHitCap
	end
	if db.spellPen then
		data.spellPen = GetSpellPenetration()
		data.spellPenLong = db.spellPenLong
	end
	return data
end

function ecs_Hit:BuildMeleeHitData()
	local meleeHitBonus = GetCombatRatingBonus(CR_HIT_MELEE)
	local data = {
		rating = GetCombatRating(CR_HIT_MELEE),
		ratingBonus = meleeHitBonus,
		tabs = {},
	}
	for i = 1, #NumMeleeTabs do
		local bonusHit = ecs:ScanMods(HitDataTable, "CR_HIT_MELEE", i) + ecs_Hit:HitBuffs("melee")
		local _, _, texture = GetSpellInfo(MeleeTabTexture[i])
		table.insert(data.tabs, { name = NumMeleeTabs[i], texture = texture, percent = meleeHitBonus + bonusHit })
	end
	if db.hitCap then
		data.hitCap = MeleeHitCap
		data.dwHitCap = DWHitCap
	end
	if db.armorPen then
		data.armorPenRating = GetCombatRating(CR_ARMOR_PEN)
		data.armorPen = GetArmorPenetration()
		data.armorPenLong = db.armorPenLong
	end
	return data
end

------------------------------------
-- Blizzard Paperdoll Tooltips --
------------------------------------

-- Spell Hit Tooltip
function ecs_SpellHit(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	local d = ecs_Hit:BuildSpellHitData()
	GameTooltip:SetText(HIGHLIGHT_FONT..HIT_RATING.." "..d.rating..FONT_CLOSE);
	GameTooltip:AddDoubleLine(RATING,percent(d.ratingBonus));
	for _, tabData in ipairs(d.tabs) do
		GameTooltip:AddDoubleLine(tabData.name, percent(tabData.percent));
		GameTooltip:AddTexture(tabData.texture);
	end
	if d.hitCap then
		GameTooltip:AddDoubleLine(L["Hit Cap"],d.hitCap,NORMAL_R, NORMAL_G, NORMAL_B,HitCapColor.r,HitCapColor.g,HitCapColor.b);
	end
	if d.spellPen then
		GameTooltip:AddLine(" ");
		if d.spellPenLong then
			GameTooltip:AddLine(format(L["SPELL_PEN_LONG"],d.spellPen,d.spellPen), NORMAL_R, NORMAL_G, NORMAL_B,1);
		else
			GameTooltip:AddLine(L["SPELL_PEN"]..d.spellPen);
		end
	end
	GameTooltip:Show();
end

-- Melee Hit Tooltip
function ecs_MeleeHit(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	local d = ecs_Hit:BuildMeleeHitData()
	GameTooltip:SetText(HIGHLIGHT_FONT..HIT_RATING.." "..d.rating..FONT_CLOSE);
	GameTooltip:AddDoubleLine(RATING,percent(d.ratingBonus));
	for _, tabData in ipairs(d.tabs) do
		GameTooltip:AddDoubleLine(tabData.name, percent(tabData.percent));
		GameTooltip:AddTexture(tabData.texture);
	end
	if d.hitCap then
		GameTooltip:AddDoubleLine(L["Hit Cap"],d.hitCap,NORMAL_R, NORMAL_G, NORMAL_B,HitCapColor.r,HitCapColor.g,HitCapColor.b);
		local dwHitText = (L["DUAL_WIELD"] and L["Hit Cap"]) and (L["DUAL_WIELD"] .. " " .. L["Hit Cap"]) or "Dual Wield Hit Cap"
		GameTooltip:AddDoubleLine(dwHitText,d.dwHitCap,NORMAL_R, NORMAL_G, NORMAL_B,HitCapColor.r,HitCapColor.g,HitCapColor.b);
	end
	if d.armorPen then
		GameTooltip:AddLine(" ");
		if d.armorPenLong then
			GameTooltip:AddLine(format(L["ARMOR_PEN_LONG"],d.armorPenRating,d.armorPen),NORMAL_R,NORMAL_G,NORMAL_B,1);
		else
			GameTooltip:AddDoubleLine(L["ARMOR_PEN"]..d.armorPenRating, percent(d.armorPen));
		end
	end
	GameTooltip:Show();
end

--------------------
-- Other Commands --
--------------------
function ecs_Hit:HitBuffs(school)
	--Heroic Presence
	local bonus = 0
	if (db.heroicOn) then bonus = bonus + 1;
	elseif (UnitBuff("player", GetSpellInfo(6562))) then bonus = bonus + 1;
	elseif (UnitBuff("player", GetSpellInfo(28878))) then bonus = bonus + 1;
	end
	--Misery Ranks
	if (school == "spell") then
		if (db.hitDebuff) then bonus = bonus + 3;
		elseif (UnitDebuff("target", GetSpellInfo(33198))) then bonus = bonus + 3;
		elseif (UnitDebuff("target", GetSpellInfo(33197))) then bonus = bonus + 2;
		elseif (UnitDebuff("target", GetSpellInfo(33196))) then bonus = bonus + 1;
		end
	end
	return bonus
end