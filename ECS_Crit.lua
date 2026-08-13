-----------------
-- Module Setup --
-----------------
local ecsName = "Enhanced Character Statistics"
local ecs = LibStub("AceAddon-3.0"):GetAddon(ecsName)
local ecs_Crit = ecs:NewModule("Crit Rating")

local L = LibStub("AceLocale-3.0"):GetLocale(ecsName)

-- Localizations
local db = {}
local _, pClass = UnitClass("player")
local pFaction = UnitFactionGroup("player")


local GameTooltip = GameTooltip
local GetCritChance = GetCritChance
local GetRangedCritChance = GetRangedCritChance
local GetSpellTexture = GetSpellTexture
local GetCombatRating = GetCombatRating
local GetSpellCritChance = GetSpellCritChance
local GetCombatRatingBonus = GetCombatRatingBonus
local loadstring, tonumber = loadstring, tonumber

local HIGHLIGHT_FONT = HIGHLIGHT_FONT_COLOR_CODE -- White
local FONT_CLOSE = FONT_COLOR_CODE_CLOSE -- "|r"

local MAX_SPELL_SCHOOLS = 7;
local CR_CRIT_MELEE = 9;
local CR_CRIT_RANGED = 10;
local CR_CRIT_SPELL = 11;

local CRIT_RATING = COMBAT_RATING_NAME9
local RATING = RATING

local DAMAGE_SCHOOLS = {
	DAMAGE_SCHOOL1, -- Physical
	DAMAGE_SCHOOL2,	-- Holy
	DAMAGE_SCHOOL3, -- Fire
	DAMAGE_SCHOOL4, -- Nature
	DAMAGE_SCHOOL5, -- Frost
	DAMAGE_SCHOOL6, -- Shadow
	DAMAGE_SCHOOL7, -- Arcane
} 

local CompactTable = {}
local CritDataTable = {}
local SpellSchoolInfo = {}

-----------------
-- Module Init --
-----------------
function ecs_Crit:OnEnable()
	-- Only Hook it if the Hit Module doesn't already do it.
	if not (ecs:GetModuleEnabled("Hit Rating")) then
		ecs_Crit:SecureHook("UpdatePaperdollStats");
	end
	db = EnhancedCharStats.db.profile.CritRating
end

function ecs_Crit:OnDisable()
	ecs_Crit:Unhook("UpdatePaperdollStats");
end

function ecs_Crit:ReloadDB()
	db = EnhancedCharStats.db.profile.CritRating
end

----------------
-- UnzipTable -- 
----------------
-- :UnzipTable, used to flesh out the compact crit table
-- This command may become core function if i need in any future modules.
function ecs_Crit:UnzipTable(table)
	for name, case in pairs(table) do
		-- Safety check to ensure "affects" exists and is a valid table
		if case.affects and type(case.affects) == "table" then
			-- Create the table for every affected spell if it doesnt exist.
			for i=1, #case.affects do
				if (not CritDataTable[case.affects[i]]) then
					CritDataTable[case.affects[i]] = {}
				end
				local currSpell = CritDataTable[case.affects[i]]
				-- Create a table for this particular case
				currSpell[name] = {}
				--Transfer basic data
				if case.tab then currSpell[name].tab = case.tab end
				if case.num then currSpell[name].num = case.num end
				if case.buff then currSpell[name].buff = case.buff end
				if case.glyph then currSpell[name].glyph = case.glyph end
				if case.rjump then currSpell[name].rjump = case.rjump end
				if case.setbonus then currSpell[name].setbonus = case.setbonus end
				if case.dynamic then currSpell[name].dynamic = case.dynamic end
				if case.matchIndex then currSpell[name].matchIndex = case.matchIndex end
				--Transfer table data
				if case.rank and type(case.rank) ~= "table" then currSpell[name].rank = case.rank
				elseif case.rank then
					currSpell[name].rank = {}
					for n=1, #case.rank do
						currSpell[name].rank[n] = case.rank[n]
					end
				end
				if case.buffset then
					currSpell[name].buffset = {}
					for n=1, #case.buffset do
						currSpell[name].buffset[n] = case.buffset[n]
					end
				end
				if case.gear then
					currSpell[name].gear = {}
					for n=1, #case.gear do
						currSpell[name].gear[n] = case.gear[n]
					end
				end
			end
		end
	end
	self.UnzipTable = nil
	CompactTable = nil
end

--------------------
-- Crit DataTables --
--------------------
-- NOTE: talent entries use ["dynamic"] = true, which reads the % bonus
-- straight off the talent's own tooltip (see ecs:GetTalentTooltipPercent in
-- EnhancedCharStats.lua) instead of a hardcoded ["rank"]/["rjump"] value.
-- This mirrors HitDataTable in ECS_Hit.lua and keeps these working if a
-- patch or private server changes the underlying talent values.
-- Only talent-tab entries (tab+num) can do this; setbonus/buff/glyph
-- entries have no talent tooltip to scan and keep their static ["rank"].
-- A few talents list more than one % in their tooltip (e.g. one number per
-- affected ability) - those use ["matchIndex"] to pick which number to
-- read and are flagged below; verify the tooltip order in-game.

if (pClass == "DEATHKNIGHT") then
	CompactTable = {
		["Subversion"] = {
			["tab"] = 1,
			["num"] = 2,
			["dynamic"] = true,
			["affects"] = { "Blood Strike", "Heart Strike", "Obliterate", "Scourge Strike", },
		},
		["Improved Death Strike"] = {
			["tab"] = 1,
			["num"] = 21,
			["dynamic"] = true,
			["affects"] = { "Death Strike", },
		},
		["Rime"] = {
			["tab"] = 2,
			["num"] = 18,
			["dynamic"] = true,
			["affects"] = { "Icy Touch", "Obliterate", },
		},
		["Vicious Strikes"] = {
			["tab"] = 3,
			["num"] = 1,
			["dynamic"] = true,
			["affects"] = { "Plague Strike", "Scourge Strike", },
		},
		["Tier7 Melee 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				39617, 39618, 39619, 39620, 39621, -- Scourgeborne 200,
				40550, 40552, 40554, 40556, 40557, -- Scourgeborne 213,
			},
			["rank"] = 5,
			["affects"] = { "Death Strike", "Obliterate", "Scourge Strike", }, 
		},
		["Tier7 Taknk 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				39623, 39624, 39625, 29626, 29627, -- Scourgeborne 200,
				40559, 40563, 40565, 40567, 40568, -- Scourgeborne 213,
			},
			["rank"] = 10,
			["affects"] = { "Plague Strike", }, 
		},
		["Tier8 Melee 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				45340, 45341, 45342, 45343, 45344, -- Darkruned 219,
				46111, 46113, 46115, 46116, 46117, -- Darkruned 226,
			},
			["rank"] = 8,
			["affects"] = { "Death Coil", "Frost Strike", }, 
		},
		["Glyph of Rune Strike"] = {
			["glyph"] = 58669,
			["rank"] = 10,
			["affects"] = { "Rune Strike", },
		},
	}
end

if (pClass == "DRUID") then
	CompactTable = {
		["Nature's Majesty"] = {
			["tab"] = 1,
			["num"] = 4,
			["dynamic"] = true,
			["affects"] = { "Healing Touch", "Nourish", "Starfall", "Starfire", "Wrath", },
		},
		["Improved Moonfire"] = {
			["tab"] = 1,
			["num"] = 5,
			["dynamic"] = true,
			["affects"] = { "Moonfire", },
		},
		["Nature's Bounty"] = {
			["tab"] = 3,
			["num"] = 16,
			["dynamic"] = true,
			["affects"] = { "Nourish", "Regrowth", }, 
		},
		["Tier7 Caster 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {
				39531, 39538, 39539, 39542, 49543, -- Dreamwalker 200,
				40460, 40461, 40462, 40463, 40465, -- Dreamwalker 213,
			},
			["rank"] = 5,
			["affects"] = { "Starfire", "Wrath", }, 
		},
		["Tier9 Melee 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {},
			["rank"] = 5,
			["affects"] = { "Ferocious Bite", "Rip", }, 
		},
		["Tier9 Healer 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {},
			["rank"] = 5,
			["affects"] = { "Nourish", },
		},
		["Eclipse"] = {
			["buff"] = 48518, -- Lunar Eclipse
			["rank"] = 40,
			["affects"] = { "Starfire", },
		},
		["Tier8 Caster 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				45351, 45352, 45353, 45354, 46313, -- Nightsong 219,
				46189, 46191, 46192, 46194, 46196, -- Nightsong 226,
			},
			["buff"] = 48518, -- Lunar Eclipse
			["rank"] = 7,
			["affects"] = { "Starfire", }, 
		},
		["Tier6 Caster 4Set"] = {
			["setbonus"] = 4,
			["gear"] = { 31035, 31040, 31043, 31046, 31049, 34446, 34555, 34572, }, -- Thunderheart,
			["rank"] = 5,
			["affects"] = { "Starfire", }, 
		},
		["Zul'Gurub 5Set"] = {
			["setbonus"] = 5,
			["gear"] = { 19613, 19838, 19839, 1940, 19955, }, -- Haruspex, 
			["buff"] = 48518, -- Lunar Eclipse
			["rank"] = 3,
			["affects"] = { "Starfire", },
		},
	}
	if pFaction == "Alliance" then
		CompactTable["Tier9 Melee 4Set"]["gear"] = {
			48213, 48214, 48215, 48216, 48217, -- Malfurion 232,
			48208, 48209, 48210, 48211, 48212, -- Malfurion 245,
			48203, 48204, 48205, 48206, 48207, -- Malfurion 258, 
		}
		CompactTable["Tier9 Healer 2Set"]["gear"] = {
			48102, 48129, 48130, 48131, 48132, -- Malfurion 232,
			48133, 48134, 48135, 48137, 48138, -- Malfurion 245, 
			48138, 48139, 48140, 48141, 49142, -- Malfurion 258,
		}
	elseif pFaction == "Horde" then
		CompactTable["Tier9 Melee 4Set"]["gear"] = {
			48188, 48189, 48190, 48191, 48192, -- Runetotem 232,
			48193, 48194, 48195, 48196, 48197, -- Runetotem 245, 
			48198, 48199, 48200, 48201, 48202, -- Runetotem 258,
		}
		CompactTable["Tier9 Healer 2Set"]["gear"] = {
			48153, 48154, 48155, 48156, 48157, -- Runetotem 232, 
			48148, 48149, 48150, 48151, 48152, -- Runetotem 245, 
			48143, 48144, 48145, 48146, 48147, -- Runetotem 258,
		}
	end
	SpellSchoolInfo = {
		["Healing Touch"] = 4,
		["Moonfire"] = 7,
		["Nourish"] = 4, 
		["Regrowth"] = 4,
		["Starfall"] = 7,
		["Starfire"] = 7,
		["Wrath"] = 4,
	}
end

if (pClass == "HUNTER") then
	CompactTable = {
		["Improved Barrage"] = {
			["tab"] = 2,
			["num"] = 20,
			["dynamic"] = true,
			["affects"] = { "Aimed Shot", "Multi-Shot", }, 
		},
		["Survival Instincts"] = {
			["tab"] = 3,
			["num"] = 7,
			["dynamic"] = true,
			["affects"] = { "Arcane Shot", "Explosive Shot", "Kill Shot", "Steady Shot", }, 
		},
		["Savage Strikes"] = {
			["tab"] = 3,
			["num"] = 3,
			["dynamic"] = true,
			["affects"] = { "Counterattack", "Mongoose Bite", "Raptor Strike",  }, 
		},
		["Glyph of Trueshot Aura"] = {
			["buff"] = 19506,
			["glyph"] = 56842,
			["rank"] = 10,
			["affects"] = { "Aimed Shot", },
		},
		["Glyph of Explosive Shot"] = {
			["glyph"] = 63066,
			["rank"] = 4,
			["affects"] = { "Explosive Shot", },
		},
		["Tier5 4Set"] = {
			["setbonus"] = 4,
			["gear"] = { 30139, 30140, 30141, 30142, 30143, }, -- RiftStalker
			["rank"] = 5,
			["affects"] = { "Steady Shot", },
		},
	}
end

if (pClass == "MAGE") then
	CompactTable = {
		["Incineration"] = {
			["tab"] = 2,
			["num"] = 2,
			["dynamic"] = true,
			["affects"] = {	"Arcane Blast", "Cone of Cold", "Scorch", "Fire Blast", },
		},
		["World In Flames"] = {
			["tab"] = 2,
			["num"] = 6, 
			["dynamic"] = true,
			["affects"] = {	
				"Arcane Explosion", "Blast Wave", "Dragon's Breath", 
				"Living Bomb", "Blizzard", "Pyroblast", "Flamestrike", 
			},
		}, 
		["Improved Scorch"] = {
			["tab"] = 2,
			["num"] = 11, 
			["dynamic"] = true,
			["affects"] = {	"Fireball", "Frostfire Bolt", "Scorch", },
		},
		["Glyph of Frostfire Bolt"] = {
			["glyph"] = 61205,
			["rank"] = 5,
			["affects"] = { "Frostfire Bolt" },
		},
		["Tier9 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {},
			["rank"] = 5, 
			["affects"] = { "Arcane Blast", "Arcane Missiles", "Fireball", "Frostbolt", }, 
		},
	}
	if pFaction == "Alliance" then
		CompactTable["Tier9 4Set"]["gear"] = {
			47748, 47749, 47750, 47751, 47752, -- Khadgar 232,
			47753, 47754, 47755, 47756, 47757, -- Khadgar 245,
			47758, 47759, 47760, 47761, 47762, -- Khadgar 258,
		}
	elseif pFaction == "Horde" then
		CompactTable["Tier9 4Set"]["gear"] = {
			47773, 47774, 47775, 47776, 47777, -- Sunstrider 232,
			47768, 47769, 47770, 47771, 47772, -- Sunstrider 245,
			47763, 47764, 47765, 47766, 47767, -- Sunstrider 258,
		}
	end
	SpellSchoolInfo = {
		["Arcane Blast"] = 7,
		["Arcane Explosion"] = 7,
		["Arcane Missiles"] = 7, 
		["Blast Wave"] = 3,
		["Blizzard"] = 5,
		["Cone of Cold"] = 5,
		["Dragon's Breath"] = 3,
		["Fireball"] = 3,
		["Frostbolt"] = 5,
		["Frostfire Bolt"] = 3,
		["Flamestrike"] = 3,
		["Living Bomb"] = 3,
		["Pyroblast"] = 3,
		["Scorch"] = 3,
	}
end

if (pClass == "PALADIN") then
	CompactTable = {
		["Santified Light"] = {
			["tab"] = 1,
			["num"] = 14,
			["dynamic"] = true,
			["affects"] = { "Holy Light", "Holy Shock", },
		},
		["Fanaticism"] = {
			["tab"] = 3,
			["num"] = 20, 
			["dynamic"] = true,
			["buffset"] = { 53736, 31801, 20375, 21084, },
			["affects"] = { "Judgement of Justice", "Judgement of Wisdom", "Judgement of Light", },
		},
		["Sanctified Wrath"] = {
			["tab"] = 3,
			["num"] = 21, 
			["dynamic"] = true,
			["affects"] = { "Hammer of Wrath", },
		},
		["Infusion of Light R1"] = {
			["buff"] = 53672,
			["rank"] = 10,
			["affects"] = { "Holy Light", },
		},
		["Infusion of Light R2"] = {
			["buff"] = 54149,
			["rank"] = 20,
			["affects"] = { "Holy Light", },
		},
		["Glyph of Flash of Light"] = {
			["glyph"] = 54936,
			["rank"] = 5,
			["affects"] = { "Flash of Light", },
		},
		["Healer Tier6 4Set"] = {
			["setbonus"] = 4,
			["gear"] = { 30983, 30988, 30992, 30994, 30996, 34432, 34487, 34559, },
			["rank"] = 5,
			["affects"] = { "Holy Light", },
		},
		["Healer Tier7 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				39628, 39629, 39630, 39631, 39632, -- Redemption 200
				40569, 40570, 40571, 40572, 40573, -- Redemption 213
			},
			["rank"] = 10,
			["affects"] = { "Holy Shock", },
		}, 
		["Melee Tier8 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {
				45375, 45376, 45377, 45379, 45380, -- Aegis 219,
				46152, 46153, 46154, 46155, 46156, -- Aegis 226,
			},
			["rank"] = 10,
			["affects"] = { "Crusader Strike", "Divine Storm" },
		},
		["Melee Tier9 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {}, 
			["buffset"] = { 53736, 31801, 20375, 21084, },
			["rank"] = 5,
			["affects"] = { "Judgement of Justice", "Judgement of Wisdom", "Judgement of Light", },
		},
		["Paladin PvP Healer Gloves"] = {
			["setbonus"] = 1,
			["gear"] = { 31614, 32021, 33723, 35060, 40918, 40925, 40926, 40927, 40928, }, -- Arenas
			["rank"] = 2,
			["affects"] = { "Flash of Light", },
		}, 
	}
	if pFaction == "Alliance" then
		CompactTable["Melee Tier9 4Set"]["gear"] = {
			48602, 48603, 48604, 48605, 48606, -- Turalyon 232,
			48607, 48608, 48609, 48610, 48611, -- Turalyon 245,
			48612, 48613, 48614, 48615, 48616, -- Turalyon 258,
		}
	elseif pFaction == "Horde" then
		CompactTable["Melee Tier9 4Set"]["gear"] = {
			48617, 48618, 48619, 48620, 48621, -- Liadrin 258, 
			48622, 48623, 48624, 48625, 48626, -- Liadrin 245,
			48627, 48628, 48629, 48630, 48631, -- Liadrin 232,
		}
	end
	SpellSchoolInfo = {
		["Flash of Light"] = 2,
		["Holy Light"] = 2,
		["Holy Shock"] = 2, 
	}
end

if (pClass == "PRIEST") then
	CompactTable = {
		["Mind Melt"] = {
			["tab"] = 3,
			["num"] = 17,
			["dynamic"] = true,
			["affects"] = { 
				"Devouring Plague", "Mind Blast", "Mind Flay", 
				"Mind Sear", "Shadow Word: Pain", "Vampiric Touch",
			},
		},
		["Healer Tier8 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				45386, 45387, 45388, 45389, 45390, -- Santification 219
				46188, 46190, 46193, 46195, 46197, -- Santification 226
			},
			["rank"] = 5,
			["affects"] = { "Prayer of Healing", },
		},
		["Caster Tier7 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {
				39521, 39523, 39528, 39529, 39530, -- Faith 200
				40454, 40456, 40457, 40458, 40459, -- Faith 213
			},
			["rank"] = 10,
			["affects"] = { "Shadow Word: Death", },
		},
		["Caster Tier9 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {},
			["rank"] = 5,
			["affects"] = { "Mind Flay", },
		},
	}
	if pFaction == "Alliance" then
		CompactTable["Caster Tier9 4Set"]["gear"] = {
			48072, 48073, 48074, 48075, 48076, -- Velen 232
			48077, 48078, 48079, 48080, 48081, -- Velen 245
			48082, 48083, 48084, 48085, 48086, -- Velen 258
		}
	elseif pFaction == "Horde" then
		CompactTable["Caster Tier9 4Set"]["gear"] = {
			48087, 48088, 48089, 48090, 48091, -- Zabra 258
			48092, 48093, 48094, 48095, 48096, -- Zabra 245
			48097, 48098, 48099, 48100, 48101, -- Zabra 232
		}
	end
	SpellSchoolInfo = {
		["Devouring Plague"] = 6,
		["Mind Blast"] = 6,
		["Mind Flay"] = 6,
		["Mind Sear"] = 6,
		["Prayer of Healing"] = 2, 
		["Shadow Word: Pain"] = 6,
		["Shadow Word: Death"] = 6,
		["Vampiric Touch"] = 6,
	}
end

if (pClass == "ROGUE") then
	CompactTable = {
		-- Puncturing Wounds has one tooltip covering both Backstab and
		-- Mutilate, previously approximated with two different flat
		-- multipliers (rjump 10 vs 5). The tooltip lists two %s - verify
		-- in-game which line is Backstab vs Mutilate and swap matchIndex
		-- if these come out backwards.
		["Puncturing Wounds Backstab"] = {
			["tab"] = 1,
			["num"] = 6, 
			["dynamic"] = true,
			["matchIndex"] = 1,
			["affects"] = { "Backstab", },
		},
		["Puncturing Wounds Mutilate"] = {
			["tab"] = 1,
			["num"] = 6, 
			["dynamic"] = true,
			["matchIndex"] = 2,
			["affects"] = { "Mutilate", },
		},
		["Improved Ambush"] = {
			["tab"] = 3,
			["num"] = 12, 
			["dynamic"] = true,
			["affects"] = { "Ambush", },
		},
		["Remorseless Attacks R1"] = {
			["buff"] = 14143,
			["rank"] = 20,
			["affects"] = { 
				"Ambush", "Backstab", "Ghostly Strike", 
				"Hemorrhage", "Mutilate", "Sinister Strike", 
			},
		},
		["Remorseless Attacks R2"] = {
			["buff"] = 14149,
			["rank"] = 40,
			["affects"] = { 
				"Ambush", "Backstab", "Ghostly Strike", 
				"Hemorrhage", "Mutilate", "Sinister Strike", 
			},
		},
		["Turn the Tables R1"] = {
			["buff"] = 52914,
			["rank"] = 2,
			["affects"] = { 
				"Backstab", "Ghostly Strike", "Hemorrhage", 
				"Mutilate", "Riposte", "Sinister Strike", 
			},
		},
		["Turn the Tables R2"] = {
			["buff"] = 52915,
			["rank"] = 4,
			["affects"] = { 
				"Backstab", "Ghostly Strike", "Hemorrhage", 
				"Mutilate", "Riposte", "Sinister Strike", 
			},
		},
		["Turn the Tables R3"] = {
			["buff"] = 52910,
			["rank"] = 6,
			["affects"] = { 
				"Backstab", "Ghostly Strike", "Hemorrhage", 
				"Mutilate", "Riposte", "Sinister Strike",
			},
		},
		["Tier3 8Set Revealed Flaw"] = {
			["buff"] = 28815,
			["rank"] = 100,
			["affects"] = { "Backstab", "Hemorrhage", "Sinister Strike", },
		},
		["Glyph of Eviscerate"] = {
			["glyph"] = 56802,
			["rank"] = 10,
			["affects"] = { "Eviscerate", },
		},
		["Tier9 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {},
			["rank"] = 5,
			["affects"] = { "Backstab", "Hemorrhage", "Mutilate", "Sinister Strike", },
		},
	}
	if pFaction == "Alliance" then
		CompactTable["Tier9 4Set"]["gear"] = {
			48218, 48219, 48220, 48221, 48222, -- VanCleef 232
			48223, 48224, 48225, 48226, 48227, -- VanCleef 245
			48228, 48229, 48230, 48231, 48232, -- VanCleef 258
		}
	elseif pFaction == "Horde" then
		CompactTable["Tier9 4Set"]["gear"] = {
			48233, 48234, 48235, 48236, 48237, -- Garona 258
			48238, 48239, 48240, 48241, 48242, -- Garona 245
			48243, 48244, 48245, 48246, 48247, -- Garona 232
		}
	end
end

if (pClass == "SHAMAN") then
	CompactTable = {
		["Call of Thunder"] = {
			["tab"] = 1,
			["num"] = 12, 
			["dynamic"] = true,
			["affects"] = { "Chain Lightning", "Lightning Bolt", "Thunderstorm", },
		},
		["Tidal Mastery"] = {
			["tab"] = 3,
			["num"] = 11,
			["dynamic"] = true,
			["affects"] = { 
				"Chain Heal", "Chain Lightning", "Healing Wave", "Lesser Healing Wave",
				"Lightning Bolt", "Lightning Shield", "Riptide", "Thunderstorm", 
			},
		},
		["Tidal Wave"] = {
			["buff"] = 53390,
			["rank"] = 25,
			["affects"] = { "Lesser Healing Wave", },
		},
		["Healer Tier9 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {},
			["rank"] = 5,
			["affects"] = { "Chain Heal" },
		},
		["Vanilla Rare PvP"] = {
			["setbonus"] = 4,
			["gear"] = {},
			["rank"] = 2,
			["affects"] = { "Earth Shock", "Frost Shock", "Flame Shock", },
		},
		["Vanilla Epic PvP"] = {
			["setbonus"] = 3,
			["gear"] = {},
			["rank"] = 2,
			["affects"] = { "Earth Shock", "Frost Shock", "Flame Shock", },
		},
	}
	-- Ensure the base table exists just in case
CompactTable = CompactTable or {}

if pFaction == "Alliance" then
    -- Ensure sub-tables exist before adding "gear"
    CompactTable["Healer Tier9 4Set"] = CompactTable["Healer Tier9 4Set"] or {}
    CompactTable["Vanilla Rare PvP"] = CompactTable["Vanilla Rare PvP"] or {}
    CompactTable["Vanilla Epic PvP"] = CompactTable["Vanilla Epic PvP"] or {}

    CompactTable["Healer Tier9 4Set"]["gear"] = {
        48280, 48281, 48282, 48283, 48284, -- Nobundo 232
        48285, 48286, 48287, 48288, 48289, -- Nobundo 245
        48290, 48291, 48292, 48293, 48294, -- Nobundo 258
    }
    CompactTable["Vanilla Rare PvP"]["gear"] = { 29594, 29595, 29596, 29597, 29598, 29599, }
    CompactTable["Vanilla Epic PvP"]["gear"] = { 29606, 29607, 29608, 29609, 29610, 29611, }

elseif pFaction == "Horde" then
    -- Ensure sub-tables exist before adding "gear"
    CompactTable["Healer Tier9 4Set"] = CompactTable["Healer Tier9 4Set"] or {}
    CompactTable["Vanilla Rare PvP"] = CompactTable["Vanilla Rare PvP"] or {}
    CompactTable["Vanilla Epic PvP"] = CompactTable["Vanilla Epic PvP"] or {}

    CompactTable["Healer Tier9 4Set"]["gear"] = {
        48295, 48296, 48297, 48298, 48299, -- Thrall 232
        48300, 48301, 48302, 48303, 48304, -- Thrall 245
        48305, 48306, 48307, 48308, 48309, -- Thrall 258
    }
    CompactTable["Vanilla Rare PvP"]["gear"] = { 22857, 22867, 22876, 22887, 23259, 23260, }
    CompactTable["Vanilla Epic PvP"]["gear"] = { 16577, 16578, 16580, 16573, 16574, 16579, }
end
	SpellSchoolInfo = {
		["Chain Heal"] = 4,
		["Chain Lightning"] = 4,
		["Earth Shock"] = 4,
		["Flame Shock"] = 4,
		["Frost Shock"] = 4,
		["Healing Wave"] = 4,
		["Lesser Healing Wave"] = 4,
		["Lightning Bolt"] = 4,
		["Lightning Shield"] = 4,
		["Riptide"] = 4,
		["Thunderstorm"] = 4,
	}
end

if (pClass == "WARLOCK") then
	CompactTable = {
		-- NOTE: "Malediction" and "Devastation" are two different named
		-- talents that were mistakenly both pointed at tab 3 / num 14 -
		-- that's the same talent slot, so this pair should be treated the
		-- same way as Rogue's Puncturing Wounds if both really share one
		-- tooltip. Left as separate dynamic reads with matchIndex 1/2
		-- pending in-game verification of the actual talent positions.
		["Malediction"] = {
			["tab"] = 3,
			["num"] = 14, 
			["dynamic"] = true,
			["matchIndex"] = 1,
			["affects"] = { "Corruption", "Unstable Affliction", },
		},
		["Devastation"] = {
			["tab"] = 3,
			["num"] = 14, 
			["dynamic"] = true,
			["matchIndex"] = 2,
			["affects"] = { 
				"Chaos Bolt", "Conflagrate", "Immolate", "Incinerate", "Rain of Fire", 
				"Searing Pain", "Shadow Bolt", "Shadowburn", "Shadowflame", "Shadowfury", 
			},
		},
		["Fire and Brimstone"] = {
			["tab"] = 3,
			["num"] = 25, 
			["dynamic"] = true,
			["affects"] = { "Conflagrate", },
		},
		["Improved Searing Pain"] = {
			["tab"] = 3,
			["num"] = 11,
			["dynamic"] = true,
			["affects"] = { "Searing Pain", },
		},
		["Improved Corruption"] = {
			["tab"] = 1,
			["num"] = 3,
			["dynamic"] = true,
			["affects"] = { "Seed of Corruption", },
		},
		["Glyph of Shadowburn"] = {
			["glyph"] = 56229,
			["rank"] = 20,
			["affects"] = { "Shadowburn", },
		},
		["Molten Core R1"] = {
			["buff"] = 47383,
			["rank"] = 5,
			["affects"] = { "Soul Fire", },
		},
		["Molten Core R2"] = {
			["buff"] = 71162,
			["rank"] = 10,
			["affects"] = { "Soul Fire", },
		},
		["Molten Core R3"] = {
			["buff"] = 71165,
			["rank"] = 15,
			["affects"] = { "Soul Fire", },
		},
		["Tier7 2Set Demonic Soul"] = {
			["buff"] = 61595,
			["rank"] = 10,
			["affects"] = { "Incinerate", "Shadow Bolt", },
		},
		["Tier8 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {
				45417, 45419, 45420, 45421, 45422, -- Deathbringer 219
				46135, 46136, 46137, 46139, 46140, -- Deathbringer 226
			},
			["rank"] = 5,
			["affects"] = { "Incinerate", "Shadow Bolt", },
		},
	}
	SpellSchoolInfo = {
		["Chaos Bolt"] = 3,
		["Conflagrate"] = 3,
		["Corruption"] = 6,
		["Immolate"] = 3,
		["Incinerate"] = 3,
		["Rain of Fire"] = 3,
		["Searing Pain"] = 3,
		["Seed of Corruption"] = 6,
		["Shadow Bolt"] = 6,
		["Shadowburn"] = 6,
		["Shadowfury"] = 6,
		["Shadowflame"] = 6,
		["Unstable Affliction"] = 6,
	}
	ShowSpellInfo = {
		["Spell"] = {
			["Corruption"] = "tonumber((select(5, GetTalentInfo(1,26) )))"
		},
	}
end
if (pClass == "WARRIOR") then
	CompactTable = {
		-- NOTE: the two entries below were both previously named "Critical
		-- Block", which is an illegal duplicate Lua table key - the first
		-- (Overpower) one was being silently discarded at load, so Overpower
		-- never actually got its crit bonus applied. Renamed to fix that.
		["Critical Block (Overpower)"] = {
			["tab"] = 1,
			["num"] = 7,
			["dynamic"] = true,
			["affects"] = { "Overpower" }, 
		},
		["Incite"] = {
			["tab"] = 3,
			["num"] = 4, 
			["dynamic"] = true,
			["affects"] = { "Cleave", "Heroic Strike", "Thunder Clap", },
		},
		["Critical Block (Shield Slam)"] = {
			["tab"] = 3,
			["num"] = 24,
			["dynamic"] = true,
			["affects"] = { "Shield Slam" }, 
		},
		["Sword and Board"] = {
			["tab"] = 3,
			["num"] = 25,
			["dynamic"] = true,
			["affects"] = { "Devastate" }, 
		},
		["Melee Tier8 4Set"] = {
			["setbonus"] = 4,
			["gear"] = {
				45429, 45430, 45431, 45432, 45433, -- Siegebreaker 219
				46146, 46148, 46149, 46150, 46151, -- Siegebreaker 226
			},
			["rank"] = 10,
			["affects"] = { "Bloodthirst", "Mortal Strike", },
		},
		["Tank Tier8 2Set"] = {
			["setbonus"] = 2,
			["gear"] = {
				45424, 45425, 45426, 45427, 45428, -- Siegebreaker 219
				46162, 46164, 46166, 46167, 46169, -- Siegebreaker 226
			},
			["rank"] = 10,
			["affects"] = { "Devastate", },
		},
		["Melee Tier9 4Set"] = {
			["setbonus"] = 2,
			["gear"] = {},
			["rank"] = 5,
			["affects"] = { "Heroic Strike", "Slam", },
		},
	}
	if pFaction == "Alliance" then
		CompactTable["Melee Tier9 4Set"]["gear"] = {
			48371, 48372, 48373, 48374, 48375, -- Wrynn 232
			48376, 48377, 48378, 48379, 48380, -- Wrynn 245
			48381, 48382, 48383, 48384, 48385, -- Wrynn 258
		}
	elseif pFaction == "Horde" then
		CompactTable["Melee Tier9 4Set"]["gear"] = {
			48386, 48387, 48388, 48389, 48390, -- Hellscream 232
			48391, 48392, 48393, 48394, 48395, -- Hellscream 245
			48396, 48397, 48398, 48399, 48400, -- Hellscream 258
		}
	end
end

-- Function to add external conditions before showing a spell.
-- Examples: Do not show Corruption crit chance unless it is talented.
local function ShowSpell(spell, school)
	--Check if there is any conditions
	if (ShowSpellInfo) and (ShowSpellInfo[school]) and (ShowSpellInfo[school][spell]) then
		--Return depending on condition
		return loadstring("return "..ShowSpellInfo[school][spell])()
	--No Condition required, return true
	else return true
	end
end

---------------
-- API Hooks --
---------------
--Doesn't Trigger if the Hit Module is enabled.
function ecs_Crit:UpdatePaperdollStats(prefix, index)
	if (PaperDollOpen()) then
		local stat4 = _G[prefix..4];
		local stat5 = _G[prefix..5];
		stat5:SetScript("OnEnter",PaperDollStatTooltip);
		stat4:SetScript("OnEnter",PaperDollStatTooltip);
		if ( index == "PLAYERSTAT_MELEE_COMBAT" ) then
			stat5:SetScript("OnEnter", ecs_MeleeCrit);
		end
		if ( index == "PLAYERSTAT_RANGED_COMBAT" ) then
			stat5:SetScript("OnEnter", ecs_RangedCrit);
		end
		if ( index == "PLAYERSTAT_SPELL_COMBAT" ) then
			stat4:SetScript("OnEnter", ecs_SpellCrit);
		end
	end
end

function ecs_SpellCrit(self)
	if (CompactTable) then ecs_Crit:UnzipTable(CompactTable) end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetText(HIGHLIGHT_FONT..CRIT_RATING.." "..GetCombatRating(CR_CRIT_SPELL)..FONT_CLOSE);
	local spellCrit;

	-- Start at 2 to skip physical damage
	for i=2, MAX_SPELL_SCHOOLS do
		spellCrit = GetSpellCritChance(i);
		if (db[DAMAGE_SCHOOLS[i]]) then 
			GameTooltip:AddDoubleLine(DAMAGE_SCHOOLS[i],percent(spellCrit));
			GameTooltip:AddTexture("Interface\\PaperDollInfoFrame\\SpellSchoolIcon"..i)
		end
	end

	-- Make sure the class has any spells that can be modified
	if (ecs.SpellList["Spell"]) then
		local emptySpace = false
		for i=1, #ecs.SpellList["Spell"] do
			local currSpell = ecs.SpellList["Spell"][i]
			if (db[currSpell]) and (ShowSpell(currSpell,"Spell")) then
				if (not emptySpace) then
					GameTooltip:AddLine(" ");
					emptySpace = true
				end
				spellCrit = GetSpellCritChance(SpellSchoolInfo[currSpell])
				spellCrit = spellCrit + ecs:ScanMods(CritDataTable,currSpell);
				GameTooltip:AddDoubleLine(currSpell,percent(spellCrit));
				GameTooltip:AddTexture(GetSpellTexture(currSpell));
			end
		end
	end

	GameTooltip:Show();
end

function ecs_MeleeCrit(self)
	if (CompactTable) then ecs_Crit:UnzipTable(CompactTable) end
	local meleeCrit = GetCritChance();
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetText(HIGHLIGHT_FONT..CRIT_RATING.." "..percent(meleeCrit)..FONT_CLOSE);
	GameTooltip:AddDoubleLine(RATING.." "..GetCombatRating(CR_CRIT_MELEE), percent(GetCombatRatingBonus(CR_CRIT_MELEE)));
	
	-- Make Sure the class has any melee abilities to be modified.
	if (ecs.SpellList["Melee"]) then
		local emptySpace = false
		for i=1, #ecs.SpellList["Melee"] do
			local currSpell = ecs.SpellList["Melee"][i]
			if (db[currSpell]) then
				if (not emptySpace) then
					GameTooltip:AddLine(" ");
					emptySpace = true
				end
				meleeCrit = GetCritChance()
				meleeCrit = meleeCrit + ecs:ScanMods(CritDataTable,currSpell);
				GameTooltip:AddDoubleLine(currSpell,percent(meleeCrit));
				GameTooltip:AddTexture(GetSpellTexture(currSpell));
			end
		end
	end
	
	GameTooltip:Show();
end

function ecs_RangedCrit(self)
	if (CompactTable) then ecs_Crit:UnzipTable(CompactTable) end
	local rangedCrit = GetRangedCritChance();
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
	GameTooltip:SetText(HIGHLIGHT_FONT..CRIT_RATING.." "..percent(rangedCrit)..FONT_CLOSE);
	GameTooltip:AddDoubleLine(RATING.." "..GetCombatRating(CR_CRIT_RANGED), percent(GetCombatRatingBonus(CR_CRIT_RANGED)));
	
	-- Make Sure the class has any ranged abilities to be modified.
	if (ecs.SpellList["Range"]) then
		local emptySpace = false
		for i=1, #ecs.SpellList["Range"] do
			local currSpell = ecs.SpellList["Range"][i]
			if (db[currSpell]) then
				if (not emptySpace) then
					GameTooltip:AddLine(" ");
					emptySpace = true
				end
				rangedCrit = GetRangedCritChance()
				rangedCrit = rangedCrit + ecs:ScanMods(CritDataTable,currSpell);
				GameTooltip:AddDoubleLine(currSpell,percent(rangedCrit));
				GameTooltip:AddTexture(GetSpellTexture(currSpell));
			end
		end
	end

	GameTooltip:Show();
end