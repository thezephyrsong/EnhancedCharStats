-----------------------------------------------------------------------------
-- ECS_DragonUI.lua - DragonUI_NewEra character-panel compatibility shim.
--
-- DragonUI_NewEra replaces Blizzard's PaperDollFrame stat frames with its own
-- custom sidebar (NE_CharacterStatsPane). Because of that, ECS's normal
-- UpdatePaperdollStats hook (see ECS_Hit.lua) never fires for it - there is
-- no "CharacterAttack3/4/5" frame for DragonUI to show, so ECS's tooltip
-- never gets attached and the sidebar just shows its own plain one-line
-- tooltip instead.
--
-- DragonUI_NewEra exposes DragonUI_NewEra.charpanel.GetStatElement(id), which
-- returns the live element table backing a given sidebar row. Each row
-- re-reads element.func() fresh on every mouseover, so we can swap in our own
-- talent-aware func for the hit rows and DragonUI will render it exactly like
-- any other row - no need to touch DragonUI's frames or hook its widgets.
--
-- This file does nothing unless DragonUI_NewEra is actually loaded, and it
-- restores DragonUI's original row func if the Hit Rating module is disabled
-- or ECS is reloaded/disabled.
-----------------------------------------------------------------------------

local ecsName = "Enhanced Character Statistics"
local ecs = LibStub("AceAddon-3.0"):GetAddon(ecsName)
local L = LibStub("AceLocale-3.0"):GetLocale(ecsName)

local HIT_RATING = COMBAT_RATING_NAME6
local SPELL_HIT_RATING = COMBAT_RATING_NAME8

-- Turns one of ECS_Hit's BuildXHitData() tables into DragonUI's
-- (value, tipTitle, tipBody, tipLines) tuple. tipTitle is left nil so
-- DragonUI falls back to its own row label ("Hit Rating" / "Spell Hit"),
-- keeping the header consistent with the rest of its sidebar.
local function RenderHitRowData(data)
	local lines = {}
	for _, tabData in ipairs(data.tabs) do
		table.insert(lines, { left = tabData.name, right = percent(tabData.percent) })
	end
	if data.hitCap then
		table.insert(lines, { left = L["Hit Cap"] or "Hit Cap", right = data.hitCap })
	end
	if data.dwHitCap then
		local dwLabel = (L["DUAL_WIELD"] and L["Hit Cap"]) and (L["DUAL_WIELD"] .. " " .. L["Hit Cap"]) or "Dual Wield Hit Cap"
		table.insert(lines, { left = dwLabel, right = data.dwHitCap })
	end
	if data.spellPen then
		table.insert(lines, { left = " " })
		table.insert(lines, { left = (L["SPELL_PEN"] or "Spell Penetration ") .. data.spellPen, white = true })
	end
	if data.armorPen then
		table.insert(lines, { left = " " })
		table.insert(lines, { left = (L["ARMOR_PEN"] or "Armor Penetration ") .. data.armorPenRating, right = percent(data.armorPen) })
	end
	return tostring(data.rating), nil, nil, lines
end

-- Wraps a DragonUI stat element's .func with an ECS-powered version, keeping
-- a handle on the original so it can be restored later.
local function HookStatElement(CP, id, builderName)
	local el = CP.GetStatElement(id)
	if not el or el._ecsOriginalFunc then return end

	el._ecsOriginalFunc = el.func
	el.func = function()
		local ecs_Hit = ecs:GetModule("Hit Rating", true)
		if not ecs_Hit or not ecs:GetModuleEnabled("Hit Rating") then
			return el._ecsOriginalFunc()
		end

		local builder = ecs_Hit[builderName]
		local ok, data = pcall(builder, ecs_Hit)
		if not ok or not data then
			return el._ecsOriginalFunc()
		end

		return RenderHitRowData(data)
	end
end

local function UnhookStatElement(CP, id)
	local el = CP.GetStatElement(id)
	if el and el._ecsOriginalFunc then
		el.func = el._ecsOriginalFunc
		el._ecsOriginalFunc = nil
	end
end

local STAT_HOOKS = {
	{ id = "hit",   builder = "BuildMeleeHitData" },
	{ id = "s_hit", builder = "BuildSpellHitData" },
	-- NOTE: ECS doesn't currently build a ranged-hit breakdown (see the
	-- commented-out Hunter "Focused Aim" entry in ECS_Hit.lua), so "r_hit"
	-- is left on DragonUI's own getter for now.
}

local function TryHookDragonUI()
	local NE = _G.DragonUI_NewEra
	if not (NE and NE.charpanel and NE.charpanel.GetStatElement) then
		return false
	end

	local CP = NE.charpanel
	for _, hook in ipairs(STAT_HOOKS) do
		HookStatElement(CP, hook.id, hook.builder)
	end
	return true
end

-- Re-apply/undo the hook whenever the Hit Rating module is toggled, so the
-- sidebar immediately reflects the option instead of waiting for a hover.
local function RestoreDragonUI()
	local NE = _G.DragonUI_NewEra
	if not (NE and NE.charpanel and NE.charpanel.GetStatElement) then return end
	local CP = NE.charpanel
	for _, hook in ipairs(STAT_HOOKS) do
		UnhookStatElement(CP, hook.id)
	end
end

-- DragonUI_NewEra may load before or after ECS depending on .toc order and
-- OptionalDeps, so poll briefly on login rather than assuming load order.
local waiter = CreateFrame("Frame")
waiter:RegisterEvent("PLAYER_LOGIN")
waiter:SetScript("OnEvent", function()
	if TryHookDragonUI() then
		waiter:UnregisterEvent("PLAYER_LOGIN")
		return
	end
	-- DragonUI_NewEra's sidebar is built lazily (first time the character
	-- panel opens), so GetStatElement may still return nothing at login even
	-- if the addon itself is loaded. Retry for a bit longer via a ticker.
	local attempts = 0
	local ticker
	ticker = C_Timer and C_Timer.NewTicker and C_Timer.NewTicker(1, function()
		attempts = attempts + 1
		if TryHookDragonUI() or attempts >= 15 then
			if ticker then ticker:Cancel() end
		end
	end)
end)

-- Expose for manual use (e.g. /run) and for ECSConfig.lua to call when the
-- Hit Rating module gets toggled in the options panel.
ecs.DragonUIHook = TryHookDragonUI
ecs.DragonUIUnhook = RestoreDragonUI
