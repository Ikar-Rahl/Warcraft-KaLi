-- KaLi HUD's probe: what this client answers to the questions the plan couldn't settle from Blizzard's source.
-- It changes nothing of the game's unless asked (/khprobe move), and keeps its findings in KaLiHUDProbeDB.
--   /khprobe              the passive checks (also 3 seconds after login, and after each Edit Mode exit)
--   /khprobe move <frame> <dx> <dy>   in Edit Mode only: moves an Edit Mode frame as a drag would; Revert undoes it
--   /khprobe blocked      the blocked actions and Lua warnings seen since login
--   /khprobe talents      every talent of the class's trees: its ranks, the game's tooltip at each, KaLi HUD's values
--   /khprobe show         the report so far
--   /khprobe regen        the regenerations as the game gives them, then the health regained measured standing and
--                         sitting (it sits the character down and stands it up; a quarter of the health to regain),
--                         the game's own figures alone where it keeps the health secret
--   /khprobe data         how much the measures in play hold (combat, effects, regen; hud/tools/probe_report.py reads
--                         them after a /reload)
-- In play, with nothing asked: combat's outcomes (UNIT_COMBAT), what each aura, oil, item, talent or form changes, and
-- what the character is at each login, level and change of gear (each kept in KaLiHUDProbeDB).
KaLiHUDProbeDB = KaLiHUDProbeDB or {}
local frame = CreateFrame("Frame")
local report

-- Everything KaLi HUD may hold, by global name.
local FRAMES = {
    "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar",
    "MultiCastActionBarFrame", "MainMenuBarVehicleLeaveButton", "OverrideActionBar",
    "MicroMenuContainer", "MicroMenu", "BagsBar", "MainMenuBarBackpackButton",
    "ChatFrame1", "GeneralDockManager", "ChatFrame1EditBox", "DamageMeter", "DamageMeterSessionWindow1",
    "MinimapCluster", "Minimap", "MinimapZoneText", "TimeManagerClockButton", "GameTimeFrame",
    "StatusTrackingBarManager", "MainStatusTrackingBarContainer",
    "FlareUI_XPBar", "FlareUI_ThreatMeter", "PlayerFrame", "TargetFrame", "PlayerCastingBarFrame",
}

local function say(msg)
    print("|cffffd200KaLi HUD probe :|r " .. tostring(msg))
end

local function dump(v, depth)
    depth = depth or 0
    if type(v) ~= "table" then
        return type(v) == "string" and string.format("%q", v) or tostring(v)
    end
    if depth > 3 then
        return "{...}"
    end
    local keys = {}
    for k in pairs(v) do
        keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do
        parts[#parts + 1] = tostring(k) .. "=" .. dump(v[k], depth + 1)
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function call(fn, ...)
    if type(fn) ~= "function" then
        return "missing"
    end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then
        return "error: " .. tostring(a)
    end
    return a, b, c, d
end

local function note(section, key, value)
    report[section] = report[section] or {}
    report[section][key] = type(value) == "table" and dump(value) or tostring(value)
end

local function round(v)
    return type(v) == "number" and math.floor(v * 10 + 0.5) / 10 or v
end

-- A region's rectangle in UIParent's units, whatever its own scale.
local function rect(f)
    local left, bottom, width, height = f:GetRect()
    if not left then
        return "no position"
    end
    local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return string.format("left %s bottom %s width %s height %s (scale %s)", round(left * k), round(bottom * k), round(width * k), round(height * k), round(f:GetScale()))
end

local function anchor(f)
    local point, relativeTo, relativePoint, x, y = f:GetPoint(1)
    if not point then
        return "none"
    end
    local name = relativeTo and (relativeTo.GetName and relativeTo:GetName() or "?") or "nil"
    return string.format("%s %s %s %s %s (%d points)", point, tostring(name), tostring(relativePoint), round(x), round(y), f:GetNumPoints())
end

-- The Edit Mode settings that size an action bar.
local function barSettings(f)
    local S = Enum.EditModeActionBarSetting
    if not (S and f.GetSettingValue) then
        return "no settings"
    end
    local out = {}
    for _, key in ipairs({ "Orientation", "NumRows", "NumIcons", "IconSize", "IconPadding", "VisibleSetting", "HideBarArt" }) do
        if S[key] then
            out[key] = tostring((call(f.GetSettingValue, f, S[key])))
        end
    end
    return out
end

local function frames()
    for _, name in ipairs(FRAMES) do
        local f = _G[name]
        if not f then
            note("frames", name, "missing")
        else
            local ok, err = pcall(function()
                -- Some names are font strings, which have no strata.
                local parts = {
                    type = f:GetObjectType(),
                    shown = tostring(f:IsShown()) .. "/" .. tostring(f:IsVisible()),
                    protected = tostring(f.IsProtected and (f:IsProtected()) or "n/a"),
                    rect = rect(f),
                    anchor = anchor(f),
                    strata = f.GetFrameStrata and (f:GetFrameStrata() .. " " .. f:GetFrameLevel()) or "n/a",
                    parent = f:GetParent() and (f:GetParent():GetName() or "unnamed") or "nil",
                }
                if f.system then
                    parts.editMode = string.format("system %s index %s default %s canMove %s", tostring(f.system), tostring(f.systemIndex), tostring(f.isInDefaultPosition), tostring((call(f.CanBeMoved, f))))
                end
                if name:find("Bar") and f.GetSettingValue then
                    parts.settings = barSettings(f)
                end
                note("frames", name, parts)
            end)
            if not ok then
                note("frames", name, "error: " .. tostring(err))
            end
        end
    end
    -- Titan Panel's bars, whatever their names on this version.
    local titan = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and k:find("^Titan_Bar__Display_") and type(v) == "table" then
            pcall(function()
                titan[#titan + 1] = k .. " " .. tostring(v:IsShown()) .. " " .. rect(v)
            end)
        end
    end
    table.sort(titan)
    note("frames", "Titan bars", #titan > 0 and table.concat(titan, " | ") or "none")
end

-- A library another addon loaded, or nil.
local function library(name)
    local stub = _G.LibStub
    return type(stub) == "table" and stub.GetLibrary(stub, name, true) or nil
end

local function editMode()
    note("editMode", "manager", tostring(EditModeManagerFrame ~= nil))
    note("editMode", "Enum.EditModeSystem", Enum.EditModeSystem or "missing")
    note("editMode", "Enum.EditModeActionBarSystemIndices", Enum.EditModeActionBarSystemIndices or "missing")
    if EditModeManagerFrame then
        local info = call(EditModeManagerFrame.GetActiveLayoutInfo, EditModeManagerFrame)
        if type(info) == "table" then
            note("editMode", "active layout", string.format("%s type %s", tostring(info.layoutName), tostring(info.layoutType)))
        end
        note("editMode", "Enum.EditModeLayoutType", Enum.EditModeLayoutType or "missing")
        note("editMode", "active", tostring((call(EditModeManagerFrame.IsEditModeActive, EditModeManagerFrame))))
        note("editMode", "OnSystemPositionChange", type(EditModeManagerFrame.OnSystemPositionChange))
        note("editMode", "magnetism", type(EditModeMagnetismManager) == "table" and type(EditModeMagnetismManager.RegisterFrame) or "missing")
    end
    note("editMode", "LibEditModeOverride", tostring(library("LibEditModeOverride-1.0") ~= nil))
    note("editMode", "FlareEditMode", tostring(library("FlareEditMode") ~= nil))
end

local function broker()
    local ldb = library("LibDataBroker-1.1")
    if not ldb then
        note("broker", "LibDataBroker", "missing")
        return
    end
    for name, obj in ldb.DataObjectIterator(ldb) do
        note("broker", name, string.format("type %s text %s icon %s label %s OnClick %s OnTooltipShow %s OnEnter %s",
            tostring(obj.type), tostring(obj.text ~= nil), tostring(obj.icon ~= nil), tostring(obj.label ~= nil),
            type(obj.OnClick), type(obj.OnTooltipShow), type(obj.OnEnter)))
    end
end

-- The game calls the info bar and the status bars would make.
local function apis()
    local version, build = GetBuildInfo()
    note("environment", "build", version .. " " .. build)
    note("environment", "locale", GetLocale())
    note("environment", "screen", string.format("%s x %s units, physical %s x %s, UIParent scale %s",
        round(GetScreenWidth()), round(GetScreenHeight()), tostring((call(GetPhysicalScreenSize))), tostring(select(2, call(GetPhysicalScreenSize))), round(UIParent:GetEffectiveScale())))
    note("apis", "UnitXP", string.format("%s / %s rested %s", tostring((call(UnitXP, "player"))), tostring((call(UnitXPMax, "player"))), tostring((call(GetXPExhaustion)))))
    note("apis", "C_Reputation.GetWatchedFactionData", (C_Reputation and C_Reputation.GetWatchedFactionData) and dump((call(C_Reputation.GetWatchedFactionData))) or "missing")
    note("apis", "GetWatchedFactionInfo", GetWatchedFactionInfo and dump({ call(GetWatchedFactionInfo) }) or "missing")
    note("apis", "honor", (UnitHonor and UnitHonorMax) and string.format("%s / %s", tostring((call(UnitHonor, "player"))), tostring((call(UnitHonorMax, "player")))) or "missing")
    note("apis", "GetFramerate", tostring((call(GetFramerate))))
    note("apis", "GetNetStats", dump({ call(GetNetStats) }))
    note("apis", "GetUnitSpeed", dump({ call(GetUnitSpeed, "player") }))
    note("apis", "GetMoney", tostring((call(GetMoney))))
    note("apis", "C_Container", (C_Container and C_Container.GetContainerNumFreeSlots) and tostring((call(C_Container.GetContainerNumFreeSlots, 0))) or "missing")
    note("apis", "GetInventoryItemDurability", dump({ call(GetInventoryItemDurability, 5) }))
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        local data = call(C_TooltipInfo.GetInventoryItem, "player", 5)
        note("apis", "C_TooltipInfo.GetInventoryItem repairCost", type(data) == "table" and tostring(data.repairCost) or tostring(data))
    else
        note("apis", "C_TooltipInfo.GetInventoryItem", "missing")
    end
    note("apis", "UpdateAddOnMemoryUsage", type(UpdateAddOnMemoryUsage))
    note("apis", "position", dump({ call(function()
        local map = C_Map.GetBestMapForUnit("player")
        local pos = map and C_Map.GetPlayerMapPosition(map, "player")
        return map, pos and round(pos.x * 100), pos and round(pos.y * 100)
    end) }))
    note("apis", "zone", string.format("%s / %s / pvp %s", tostring(GetZoneText()), tostring(GetSubZoneText()), tostring((call(GetZonePVPInfo)))))
    note("apis", "clock", string.format("server %s local %s", dump({ call(GetGameTime) }), date("%H:%M")))
    note("apis", "MenuUtil.CreateContextMenu", (MenuUtil and type(MenuUtil.CreateContextMenu)) or "missing")
    note("apis", "mail", tostring((call(HasNewMail))))
    local cluster = MinimapCluster
    if cluster then
        note("minimap", "pieces", string.format("Tracking %s IndicatorFrame %s ZoneTextButton %s BorderTop %s",
            tostring(cluster.Tracking ~= nil), tostring(cluster.IndicatorFrame ~= nil), tostring(cluster.ZoneTextButton ~= nil), tostring(cluster.BorderTop ~= nil)))
        local mail = cluster.IndicatorFrame and cluster.IndicatorFrame.MailFrame
        note("minimap", "MailFrame", mail and rect(mail) or "missing")
        note("minimap", "Tracking", cluster.Tracking and rect(cluster.Tracking) or "missing")
    end
end

-- What KaLi HUD's attributes' tooltips name their sources from (Ikar 2026-11-17: "I don't see the effect of my elixirs
-- and buffs"): each aura on the player as the game gives it (its spell, its points), each worn item's stats by their
-- names, the sheet's sums, the ratings.
local function stats()
    for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
        for i = 1, 40 do
            local aura = C_UnitAuras and call(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
            if type(aura) ~= "table" then
                if i == 1 then
                    note("stats", filter, tostring(aura))
                end
                break
            end
            note("stats", string.format("%s %02d", filter, i), string.format("%s spell %s points %s stacks %s",
                tostring(aura.name), tostring(aura.spellId), dump(aura.points), tostring(aura.applications)))
        end
    end
    for slot = 1, 19 do
        local link = GetInventoryItemLink("player", slot)
        if link then
            note("stats", string.format("slot %02d", slot), tostring(link:match("%[(.-)%]")) .. " "
                .. dump((call(C_Item.GetItemStats, link))))
        end
    end
    for i = 1, 5 do
        note("stats", "UnitStat " .. i, dump({ call(UnitStat, "player", i) }))
    end
    for _, name in ipairs({ "UnitArmor", "UnitAttackPower", "UnitRangedAttackPower", "UnitDefenseSkill" }) do
        note("stats", name, dump({ call(_G[name], "player") }))
    end
    for _, kind in ipairs({ "CR_HIT_MELEE", "CR_CRIT_MELEE", "CR_DODGE", "CR_PARRY", "CR_BLOCK" }) do
        note("stats", kind, _G[kind] and string.format("%s rating %s bonus %s", tostring(_G[kind]),
            tostring((call(GetCombatRating, _G[kind]))), tostring((call(GetCombatRatingBonus, _G[kind])))) or "missing")
    end
end

-- What the attributes' tooltips read beside the auras (Ikar 2026-11-17: "Can we extend to include all sources?"), to
-- confirm what KaLi HUD infers: each worn item's item string (its enchantment, second), its tooltip's enchantment line
-- (type 15), its class, subclass and set (C_Item.GetItemInfo's 12th, 13th, 16th) and its armour among its stats; the
-- weapons' enchantments for a while; the form; what the attributes give as the sheet works it out; and the talents as
-- trait nodes, each one bought with its rank, its definition's spell and the effects' points the game gives, which say
-- whether that spell's points are the rank's own or the first rank's.
local function sources()
    for slot = 1, 19 do
        local link = GetInventoryItemLink("player", slot)
        if link then
            local info = { pcall(C_Item.GetItemInfo, link) }
            local data = C_TooltipInfo and call(C_TooltipInfo.GetInventoryItem, "player", slot)
            local lines = {}
            for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
                if type(line) == "table" and line.type == 15 then
                    lines[#lines + 1] = tostring(line.leftText)
                end
            end
            local stats = call(C_Item.GetItemStats, link)
            note("sources", string.format("slot %02d", slot), string.format("%s class %s subclass %s set %s armour %s "
                .. "enchant line %s", tostring(link:match("|H(item:[^|]*)")), tostring(info[13]), tostring(info[14]),
                tostring(info[17]), tostring(type(stats) == "table" and stats.RESISTANCE0_NAME), dump(lines)))
        end
    end
    for name, slot in pairs(Enum.WeaponSlot or {}) do
        note("sources", "weapon enchants " .. name, dump((call(C_Item.GetWeaponEnchantInfo, slot))))
    end
    note("sources", "form", tostring((call(GetShapeshiftFormID))))
    local _, agility = call(UnitStat, "player", 2)
    local _, strength = call(UnitStat, "player", 1)
    local _, intellect = call(UnitStat, "player", 4)
    note("sources", "attributes give", string.format("AP str %s agi %s, ranged agi %s, crit agi %s, spell crit int %s, "
        .. "dodge %s, hp/sta %s, mana regen spirit %s, breaks %s %s %s", tostring((call(GetAttackPowerForStat, 1, strength))),
        tostring((call(GetAttackPowerForStat, 2, agility))), tostring((call(GetRangedAttackPowerForStat, 2, agility))),
        tostring((call(GetCritChanceFromStat, 2, agility))), tostring((call(GetSpellCritChanceFromStat, 4, intellect))),
        tostring((call(GetDodgeChanceFromAttribute))), tostring((call(UnitHPPerStamina, "player"))),
        tostring((call(GetManaRegenFromSpirit))), tostring(STAMINA_BREAK), tostring(INTELLECT_BREAK),
        tostring(MANA_PER_INTELLECT)))
    local config = C_ClassTalents and call(C_ClassTalents.GetActiveConfigID)
    note("sources", "talent config", tostring(config))
    local info = type(config) == "number" and C_Traits and call(C_Traits.GetConfigInfo, config)
    for _, tree in ipairs(type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}) do
        local nodes = call(C_Traits.GetTreeNodes, tree)
        for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
            local n = call(C_Traits.GetNodeInfo, config, node)
            local rank = type(n) == "table" and n.activeRank or 0
            if type(rank) == "number" and rank > 0 then
                local entryID = type(n.activeEntry) == "table" and n.activeEntry.entryID
                local entry = entryID and call(C_Traits.GetEntryInfo, config, entryID)
                local definition = type(entry) == "table" and entry.definitionID
                    and call(C_Traits.GetDefinitionInfo, entry.definitionID)
                note("sources", string.format("talent %d", node), string.format("rank %s/%s ranksPurchased %s entry %s "
                    .. "definition %s spell %s known %s", tostring(rank), tostring(n.maxRanks), tostring(n.ranksPurchased),
                    tostring(entryID), tostring(type(entry) == "table" and entry.definitionID),
                    tostring(type(definition) == "table" and definition.spellID),
                    tostring(type(definition) == "table" and C_SpellBook
                        and (call(C_SpellBook.IsSpellKnown, definition.spellID)))))
            end
        end
    end
end

local function passive()
    report = {}
    for _, section in ipairs({ { "frames", frames }, { "editMode", editMode }, { "broker", broker }, { "apis", apis },
        { "stats", stats }, { "sources", sources } }) do
        local ok, err = pcall(section[2])
        if not ok then
            note("errors", section[1], err)
        end
    end
    report.at = date("%Y-%m-%d %H:%M:%S")
    KaLiHUDProbeDB.report = report
end

-- Moves an Edit Mode frame as a drag would, so Edit Mode's Save or Revert decide: the way "put a bar here" would work.
local function move(name, dx, dy)
    local f = _G[name or ""]
    if not f then
        say("no frame " .. tostring(name))
        return
    end
    if not (EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive()) then
        say("open Edit Mode first")
        return
    end
    if InCombatLockdown() then
        say("not in a fight")
        return
    end
    local before = rect(f)
    local left, bottom = f:GetLeft(), f:GetBottom()
    local ok, err = pcall(function()
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left + (tonumber(dx) or 0), bottom + (tonumber(dy) or 0))
        EditModeManagerFrame:OnSystemPositionChange(f)
    end)
    local entry = {
        at = date("%H:%M:%S"),
        frame = name,
        ok = tostring(ok) .. (err and (" " .. tostring(err)) or ""),
        before = before,
        after = rect(f),
        anchor = anchor(f),
        frameChanges = tostring(f.hasActiveChanges),
        managerChanges = tostring((call(EditModeManagerFrame.HasActiveChanges, EditModeManagerFrame))),
    }
    KaLiHUDProbeDB.moves = KaLiHUDProbeDB.moves or {}
    table.insert(KaLiHUDProbeDB.moves, entry)
    say(dump(entry))
end

local function remember(kind, ...)
    KaLiHUDProbeDB.blocked = KaLiHUDProbeDB.blocked or {}
    local list = KaLiHUDProbeDB.blocked
    if #list < 200 then
        list[#list + 1] = date("%m-%d %H:%M:%S") .. " " .. kind .. " " .. dump({ ... })
    end
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("ADDON_ACTION_BLOCKED")
frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then
        -- Kept across reloads: a block after a move may come in a later session.
        KaLiHUDProbeDB.blocked = KaLiHUDProbeDB.blocked or {}
        KaLiHUDProbeDB.editMode = KaLiHUDProbeDB.editMode or {}
        table.insert(KaLiHUDProbeDB.editMode, date("%m-%d %H:%M:%S") .. " login")
        C_Timer.After(3, passive)
        if EventRegistry then
            for _, name in ipairs({ "EditMode.Enter", "EditMode.Exit" }) do
                EventRegistry:RegisterCallback(name, function()
                    table.insert(KaLiHUDProbeDB.editMode, date("%m-%d %H:%M:%S") .. " " .. name)
                    if name == "EditMode.Exit" then
                        C_Timer.After(0.5, passive)
                    end
                end, frame)
            end
        end
    else
        remember(event, ...)
    end
end)

-- Every talent of the class's trees KaLi HUD has values for (Ikar 2026-11-21: "review all talent, all similar
-- assumption, can't you test them ?"): the node's ranks as the game gives them, the game's own tooltip at each rank
-- (C_TooltipInfo.GetTraitEntry, the talent frame's), the HUD's values by rank, and for one learned its aura's points
-- if the game shows it as an aura. Kept in KaLiHUDProbeDB.talents for the offline check.
local function talentsProbe()
    local ns = KaLiHUDDev and KaLiHUDDev.ns
    local points, effects = ns and ns.TALENT_POINTS or {}, ns and ns.EFFECTS or {}
    local config = C_ClassTalents and call(C_ClassTalents.GetActiveConfigID)
    local info = type(config) == "number" and call(C_Traits.GetConfigInfo, config)
    if type(info) ~= "table" then
        say("talents: no active configuration")
        return
    end
    local function list(v)
        return type(v) == "table" and v or {}
    end
    local out, n, learned = { level = UnitLevel("player"), class = select(2, UnitClass("player")) }, 0, 0
    for _, tree in ipairs(list(info.treeIDs)) do
        for _, node in ipairs(list(call(C_Traits.GetTreeNodes, tree))) do
            local ni = call(C_Traits.GetNodeInfo, config, node)
            for _, entryID in ipairs(type(ni) == "table" and list(ni.entryIDs) or {}) do
                local entry = call(C_Traits.GetEntryInfo, config, entryID)
                local def = type(entry) == "table" and entry.definitionID and call(C_Traits.GetDefinitionInfo, entry.definitionID)
                local spell = type(def) == "table" and def.spellID
                if spell and (points[spell] or effects[spell]) then
                    local t = { spell = spell, name = C_Spell and call(C_Spell.GetSpellName, spell), points = points[spell],
                        effects = effects[spell], activeRank = ni.activeRank, currentRank = ni.currentRank,
                        ranksPurchased = ni.ranksPurchased, ranksIncreased = ni.ranksIncreased, maxRanks = ni.maxRanks,
                        totalMaxRanks = ni.totalMaxRanks, entryMax = entry.maxRanks, ranks = {} }
                    for rank = 1, math.max(ni.maxRanks or 1, entry.maxRanks or 1) do
                        local data = C_TooltipInfo and call(C_TooltipInfo.GetTraitEntry, entryID, rank)
                        local lines = {}
                        for _, line in ipairs(type(data) == "table" and list(data.lines) or {}) do
                            lines[#lines + 1] = tostring(line.leftText or "") .. (line.rightText and (" | " .. tostring(line.rightText)) or "")
                        end
                        t.ranks[rank] = table.concat(lines, " // ")
                    end
                    if (ni.activeRank or 0) > 0 then
                        learned = learned + 1
                        local aura = C_UnitAuras and call(C_UnitAuras.GetPlayerAuraBySpellID, spell)
                        t.aura = type(aura) == "table" and dump(aura.points) or tostring(aura)
                    end
                    out[#out + 1] = t
                    n = n + 1
                end
            end
        end
    end
    KaLiHUDProbeDB.talents = out
    say(string.format("talents: %d with KaLi HUD values, %d learned; /reload to save", n, learned))
end

-- The regenerations as the game gives them, one reading a call, kept in a row (Ikar 2026-11-21: "health regen ?"):
-- read standing, then sitting, it tells whether the game's whole follows the standing (the sheet takes three quarters
-- of the spirit's, « 33 % more sitting »); and what the card's bases are held against: the race, the class, the level,
-- the attributes, the most health and mana, the chances.
local function regenProbe()
    local health, fight = call(GetHealthRegen)
    local spirit, spiritFight = call(GetHealthRegenFromSpirit)
    local t = { health = { health, fight }, healthFromSpirit = { spirit, spiritFight }, mana = { call(GetManaRegen) },
        manaFromSpirit = { call(GetManaRegenFromSpirit) }, race = { call(UnitRace, "player") },
        class = { call(UnitClass, "player") }, level = call(UnitLevel, "player"),
        health_max = call(UnitHealthMax, "player"), power_max = call(UnitPowerMax, "player"),
        crit = { call(GetCritChance), call(GetRangedCritChance), call(GetSpellCritChance) },
        dodge = call(GetDodgeChance), parry = call(GetParryChance), block = call(GetBlockChance), stats = {} }
    for i = 1, 5 do
        t.stats[i] = dump({ call(UnitStat, "player", i) })
    end
    KaLiHUDProbeDB.regen = KaLiHUDProbeDB.regen or {}
    local list = KaLiHUDProbeDB.regen
    list[#list + 1] = t
    local function five(v)
        return type(v) == "number" and string.format("%.1f", v * 5) or tostring(v)
    end
    say(string.format("regen %d: health %s in 5 s (fight %s), the spirit's %s (fight %s); /reload to save", #list,
        five(health), five(fight), five(spirit), five(spiritFight)))
end

-- ---------- What the cards can't settle, measured in play ----------
-- Ikar 2026-11-27, of the cards' question marks: "Add probes. For everything that you are still unsure." Each kept in
-- KaLiHUDProbeDB and read offline by hud/tools/probe_report.py, which sets each measure against what the game's code
-- and the original game say. Nothing of the game's changes (but /khprobe regen's sitting down and standing up). A value
-- the game keeps secret (issecretvalue) is never computed with: left out, or, for the sheet's figures beside the
-- blows, the one read last plain.
local function plain(v)
    if type(v) ~= "number" or (issecretvalue and issecretvalue(v)) then
        return nil
    end
    return v
end
local function store(name)
    local t = KaLiHUDProbeDB[name]
    if type(t) ~= "table" then
        t = {}
        KaLiHUDProbeDB[name] = t
    end
    return t
end
local function slot(t, k)
    local v = t[k]
    if type(v) ~= "table" then
        v = {}
        t[k] = v
    end
    return v
end
local function add(t, k, v)
    if v ~= nil then
        t[k] = (t[k] or 0) + v
    end
end
local function hud()
    return KaLiHUDDev and KaLiHUDDev.ns
end
-- The main hand's weapon skill as KaLi HUD reads it (its kind's skill line, a druid's form's), nil unread.
local function weaponSkill(slotId)
    local ns = hud()
    local fn = ns and ns.Stats and ns.Stats.WeaponSkill
    return fn and plain((call(fn, slotId or 16))) or nil
end
-- A wand in the ranged slot, and whether its auto-shot repeats (START_AUTOREPEAT_SPELL, STOP_AUTOREPEAT_SPELL): its
-- shots are magic, of its school, apart from the spells' (Ikar 2026-11-28: "Magical ranged category ?").
local shooting = false
-- A shield in the off hand: the blows on you it may block counted apart (`shieldN`, `shieldBlocks`). One block, the
-- game telling it two ways: BLOCK where the block value took the whole blow, a wound's BLOCK_REDUCED where the rest
-- got through (its combat text's « 12 (Block) », COMBAT_TEXT_BLOCK_REDUCED; most of them).
local function shieldWorn()
    local ok, _, _, _, _, _, class, subclass = pcall(C_Item.GetItemInfoInstant, GetInventoryItemLink("player", 17) or "")
    return ok and class == 4 and subclass == 6
end
local function wandWorn()
    local ok, _, _, _, _, _, class, subclass = pcall(C_Item.GetItemInfoInstant, GetInventoryItemLink("player", 18) or "")
    return ok and class == 2 and subclass == 19
end
-- (a school's mask, as UNIT_COMBAT gives it, to its index, as GetSpellCritChance takes it: 2 holy ... 7 arcane)
local SCHOOL_INDEX = { [2] = 2, [4] = 3, [8] = 4, [16] = 5, [32] = 6, [64] = 7 }
-- The wand's school as KaLi HUD reads it from its tooltip, as UNIT_COMBAT's mask; nil unread. While it shoots, what
-- else lands on the target is no shot of its (a damage over time's ticks, another school's).
local function wandMask()
    local ns = hud()
    local fn = ns and ns.Stats and ns.Stats.WandSchool
    local index = fn and plain((call(fn)))
    return index and 2 ^ (index - 1) or nil
end
local function fail(where, err)
    local list = store("measureErrors")
    if #list < 50 then
        list[#list + 1] = date("%m-%d %H:%M:%S") .. " " .. where .. ": " .. tostring(err)
    end
end
local function outOfFight()
    return not InCombatLockdown() and not (UnitAffectingCombat and UnitAffectingCombat("player"))
end

-- Combat's outcomes as the game tells them to addons (UNIT_COMBAT: the outcome and its flag; its amount secret, kept
-- only where it isn't; this build keeps the combat log to its secure code, C_CombatLogSecure). What the cards ask: a
-- point of weapon skill short, the enemies above, the glancing blows, the critical strikes; your dodge, parry and block
-- against them; the spells' misses.
-- - Yours on your target, alone (no group, no pet: whose else could they be): physical by its level against yours and
--   its defence over your weapon skill (a raid boss's, level unknown: 99 and -999), the sheet's critical strike and hit
--   and the game's own glancing chance at that defence summed beside to set against them; a spell's by its school.
-- - The blows on you while your target is attacking you, physical, by its level against yours and its weapon skill
--   over your defence, the sheet's dodge, parry and block summed beside.
-- - Every unit the game tells them for, counted: whether it tells them for your target at all.
-- The sheet's figures may be secret in a fight (their docs' SecretWhenUnitStatsRestricted, when unknown): each is then
-- the one read last plain (`steady`: out of a fight at each change, at a new target, as a fight starts), each sum with
-- its own count beside and how many of it were so kept (the review of 2026-11-27: a sum short of its secret readings,
-- over all the blows, had read low, and a defence kept secret had left the blows on you uncounted).
local OUTCOMES = { WOUND = true, MISS = true, DODGE = true, PARRY = true, BLOCK = true, DEFLECT = true, ABSORB = true,
    IMMUNE = true, EVADE = true, RESIST = true }
local steady = {}
-- A figure of the game's as it is, else as last read plain; true beside where it is the kept one.
local function reading(key, fn, ...)
    local v = plain((call(fn, ...)))
    if v ~= nil then
        steady[key] = v
        return v, false
    end
    return steady[key], true
end
-- A figure summed into a bucket, its count, and its kept readings'.
local function summed(bucket, name, v, kept)
    if v ~= nil then
        add(bucket, name .. "Sum", v)
        add(bucket, name .. "N", 1)
        add(bucket, name .. "Kept", kept and 1 or nil)
    end
end
-- (a yes the game may keep secret, never compared then: no; UnitIsUnit's on a restricted map)
local function truly(v)
    return not (issecretvalue and issecretvalue(v)) and v == true
end
local function defenseSkill()
    local base, mod = call(UnitDefenseSkill, "player")
    base, mod = plain(base), plain(mod)
    if base then
        steady.defense = base + (mod or 0)
        return steady.defense, false
    end
    return steady.defense, true
end
-- The sheet's figures read while they are plain, for a fight that keeps them secret: the target's glancing chance at
-- its defence with your skill.
local function steadyRead()
    for key, fn in pairs({ crit = GetCritChance, hit = GetHitModifier, spellHit = GetSpellHitModifier,
        dodge = GetDodgeChance, parry = GetParryChance, block = GetBlockChance, rangedCrit = GetRangedCritChance }) do
        reading(key, fn)
    end
    -- (each school's spell critical strike, a wand's shots set against theirs)
    for index = 2, 7 do
        reading("spellCrit " .. index, GetSpellCritChance, index)
    end
    defenseSkill()
    local level, skill = plain(UnitLevel("target")), weaponSkill()
    if level and level > 0 and skill then
        reading("glance " .. skill .. " " .. level * 5, GetGlancingBlowChance, skill, level * 5)
        reading("penalty " .. skill .. " " .. level * 5, GetGlancingBlowPenalty, skill, level * 5)
    end
end
local function count(bucket, event, flag, amount)
    add(bucket, "n", 1)
    add(bucket, event, 1)
    if type(flag) == "string" and flag ~= "" then
        add(bucket, flag, 1)
    end
    local v = event == "WOUND" and plain(amount)
    if v then
        local kind = (type(flag) == "string" and flag ~= "") and flag or "NORMAL"
        add(bucket, "dmg " .. kind, v)
        add(bucket, "dmgN " .. kind, 1)
    end
end
-- Whether your blows on your target are yours to tell (UNIT_COMBAT says not whose): with no pet of yours, alone, or in
-- a party where no one else nor their pet has your target as theirs, nor had since you took it (`shared`: a damage
-- over time of theirs may tick still); none in a raid (Ikar 2026-11-29: "Can you enhance the probe so it work if I am
-- alone doing damage in a group ?"). A groupmate's strike on it from another target (a cleave, an area's) unseen.
local PARTY, PARTY_TARGET = {}, {}
for i = 1, 4 do
    for _, who in ipairs({ "party" .. i, "partypet" .. i }) do
        PARTY[#PARTY + 1] = who
        PARTY_TARGET[who] = who .. "target"
    end
end
local shared = false
local function yoursAlone()
    if truly(call(UnitExists, "pet")) then
        return false
    elseif not truly(call(IsInGroup)) then
        return true
    elseif shared or truly(call(IsInRaid)) then
        return false
    end
    for _, who in ipairs(PARTY) do
        if truly(call(UnitExists, who)) and truly(call(UnitIsUnit, PARTY_TARGET[who], "target")) then
            shared = true
            return false
        end
    end
    return true
end
local function combat(unit, event, flag, amount, school)
    local t = store("combat")
    add(slot(t, "units"), tostring(unit), 1)
    if not OUTCOMES[event] or (unit ~= "target" and unit ~= "player") then
        return
    end
    local me, level = plain(UnitLevel("player")), plain(UnitLevel("target"))
    if not (me and level) or not truly(call(UnitCanAttack, "player", "target")) then
        return
    end
    local diff = level < 0 and 99 or level - me
    if unit == "target" then
        if not yoursAlone() then
            return
        end
        local bucket
        if school == 1 then
            local skill = weaponSkill()
            if not skill then
                return
            end
            local defense = level < 0 and -999 or level * 5
            bucket = slot(slot(slot(t, "out"), diff), defense < 0 and -999 or defense - skill)
            summed(bucket, "crit", reading("crit", GetCritChance))
            summed(bucket, "hit", reading("hit", GetHitModifier))
            if defense > 0 then
                local glancing, keptGlancing = reading("glance " .. skill .. " " .. defense, GetGlancingBlowChance, skill,
                    defense)
                local penalty, keptPenalty = reading("penalty " .. skill .. " " .. defense, GetGlancingBlowPenalty, skill,
                    defense)
                summed(bucket, "glance", glancing and glancing * 100, keptGlancing)
                summed(bucket, "penalty", penalty and penalty * 100, keptPenalty)
            end
        elseif shooting and wandWorn() and (wandMask() or school) == school then
            -- a wand's shot, magic: by its level and its defence over the wand's skill, the sheet's ranged and its
            -- school's spell critical strike beside, and both hits (which are a wand's, the probe's own to say)
            local skill = weaponSkill(18)
            if not skill then
                return
            end
            local defense = level < 0 and -999 or level * 5
            bucket = slot(slot(slot(t, "wand"), diff), defense < 0 and -999 or defense - skill)
            local index = SCHOOL_INDEX[school]
            add(bucket, "school " .. tostring(school), 1)
            summed(bucket, "crit", reading("rangedCrit", GetRangedCritChance))
            if index then
                summed(bucket, "spellCrit", reading("spellCrit " .. index, GetSpellCritChance, index))
            end
            summed(bucket, "hit", reading("hit", GetHitModifier))
            summed(bucket, "spellHit", reading("spellHit", GetSpellHitModifier))
        else
            bucket = slot(slot(slot(t, "spell"), diff), tostring(school))
            summed(bucket, "hit", reading("spellHit", GetSpellHitModifier))
        end
        count(bucket, event, flag, amount)
    elseif school == 1 and truly(call(UnitIsUnit, "targettarget", "player")) then
        -- (a player's blows left out, counted alone: no crushing blow, its own hit and critical strike, none of the
        -- cards' rules of a creature; fourteen blows of one thirteen levels above had read as a creature's with none
        -- crushing, 2026-11-30)
        if truly(call(UnitIsPlayer, "target")) then
            add(t, "playerBlows", 1)
            return
        end
        local defense, keptDefense = defenseSkill()
        if not defense then
            return
        end
        local bucket = slot(slot(slot(t, "incoming"), diff), level < 0 and -999 or level * 5 - defense)
        add(bucket, "defenseKept", keptDefense and 1 or nil)
        summed(bucket, "dodge", reading("dodge", GetDodgeChance))
        summed(bucket, "parry", reading("parry", GetParryChance))
        summed(bucket, "block", reading("block", GetBlockChance))
        local blocked = (event == "BLOCK" or flag == "BLOCK_REDUCED") and 1 or nil
        local sheath = plain(call(GetSheathState))
        if shieldWorn() then
            add(bucket, "shieldN", 1)
            add(bucket, "shieldBlocks", blocked)
            -- (the shield on the back, the weapons not drawn: the game's sheath state other than 2, a cast's too; the
            -- original game blocked nothing then, its patch 2.1.0's « You can now block attacks while your shield is
            -- in the sheathed position »; whether Forever does, counted: 60 blocks in 1,519 blows with a shield where
            -- the sheet said 5.4 %, 2026-11-30)
            if sheath ~= 2 then
                add(bucket, "sheathedN", 1)
                add(bucket, "sheathedBlocks", blocked)
            end
        elseif blocked then
            -- (a block with no shield read, 3 in 815 blows on 2026-11-30: what the off hand held then, the sheath
            -- state and the blow, kept to be looked at; twenty at most)
            local odd = slot(t, "oddBlocks")
            if #odd < 20 then
                odd[#odd + 1] = table.concat({ tostring(event), tostring(flag), "level " .. tostring(diff),
                    "sheath " .. tostring(sheath), "off hand " .. tostring(GetInventoryItemLink("player", 17)) }, ", ")
            end
        end
        count(bucket, event, flag, amount)
    end
end

-- The sheet's values, each read alone: what an aura, a weapon's oil or stone, an item, a talent or a form changes,
-- measured by them (effects, below).
local function sum3(fn)
    local a, b, c = call(fn, "player")
    a, b, c = plain(a), plain(b), plain(c)
    return a and (a + (b or 0) + (c or 0)) or nil
end
local function best(fn, from, to)
    local most
    for school = from, to do
        local v = plain((call(fn, school)))
        if v and (not most or v > most) then
            most = v
        end
    end
    return most
end
local VALUES = {
    { "strength", function() return select(2, call(UnitStat, "player", 1)) end },
    { "agility", function() return select(2, call(UnitStat, "player", 2)) end },
    { "stamina", function() return select(2, call(UnitStat, "player", 3)) end },
    { "intellect", function() return select(2, call(UnitStat, "player", 4)) end },
    { "spirit", function() return select(2, call(UnitStat, "player", 5)) end },
    { "attack power", function() return sum3(UnitAttackPower) end },
    { "ranged attack power", function() return sum3(UnitRangedAttackPower) end },
    { "melee crit", function() return call(GetCritChance) end },
    { "ranged crit", function() return call(GetRangedCritChance) end },
    { "spell crit", function() return best(GetSpellCritChance, 2, 7) end },
    { "dodge", function() return call(GetDodgeChance) end },
    { "parry", function() return call(GetParryChance) end },
    { "block", function() return call(GetBlockChance) end },
    { "block value", function() return call(GetShieldBlock) end },
    { "armor", function() return select(2, call(UnitArmor, "player")) end },
    { "fire resistance", function() return select(2, call(UnitResistance, "player", 2)) end },
    { "nature resistance", function() return select(2, call(UnitResistance, "player", 3)) end },
    { "frost resistance", function() return select(2, call(UnitResistance, "player", 4)) end },
    { "shadow resistance", function() return select(2, call(UnitResistance, "player", 5)) end },
    { "arcane resistance", function() return select(2, call(UnitResistance, "player", 6)) end },
    { "health", function() return call(UnitHealthMax, "player") end },
    { "mana", function() return call(UnitPowerMax, "player", 0) end },
    { "health regen", function() return call(GetHealthRegen) end },
    { "health regen in fight", function() return select(2, call(GetHealthRegen)) end },
    { "mana regen", function() return call(GetManaRegen) end },
    { "mana regen casting", function() return select(2, call(GetManaRegen)) end },
    { "spell power", function() return best(GetSpellBonusDamage, 2, 7) end },
    { "healing", function() return call(GetSpellBonusHealing) end },
    { "hit", function() return call(GetHitModifier) end },
    { "spell hit", function() return call(GetSpellHitModifier) end },
    { "defense", function() return sum3(UnitDefenseSkill) end },
    { "attack speed", function() return call(UnitAttackSpeed, "player") end },
    { "damage low", function() return call(UnitDamage, "player") end },
    { "damage high", function() return select(2, call(UnitDamage, "player")) end },
}
local function snapshot()
    local t = {}
    for _, v in ipairs(VALUES) do
        local ok, x = pcall(v[2])
        t[v[1]] = ok and plain(x) or nil
    end
    return t
end

-- What the character holds that changes those values, each by a key: its auras (by spell), its weapons' oils and
-- stones (by enchantment), its worn items (by slot), its talents' ranks (by node), its form; and its level, which
-- changes everything.
local function holdings()
    local h = { aura = {}, enchant = {}, item = {}, talent = {}, form = tostring((call(GetShapeshiftFormID))),
        level = plain(UnitLevel("player")) }
    for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
        for i = 1, 40 do
            local a = C_UnitAuras and call(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
            if type(a) ~= "table" then
                break
            end
            local spell = plain(a.spellId)
            if spell then
                h.aura[spell] = { name = tostring(a.name), points = dump(a.points), stacks = plain(a.applications) }
            end
        end
    end
    for name, slotId in pairs(Enum.WeaponSlot or {}) do
        local list = C_Item and call(C_Item.GetWeaponEnchantInfo, slotId)
        for _, e in ipairs(type(list) == "table" and list or {}) do
            if type(e) == "table" and e.hasEnchant and plain(e.enchantID) and e.enchantType ~= 1 then
                h.enchant[name .. " " .. e.enchantID] = { name = "enchantment " .. e.enchantID .. " (" .. name .. ")" }
            end
        end
    end
    for slotId = 1, 19 do
        local link = GetInventoryItemLink("player", slotId)
        h.item[slotId] = link and { name = tostring(link:match("%[(.-)%]")), link = link:match("|H(item:[^|]*)") } or false
    end
    local config = C_ClassTalents and call(C_ClassTalents.GetActiveConfigID)
    local info = type(config) == "number" and C_Traits and call(C_Traits.GetConfigInfo, config)
    for _, tree in ipairs(type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs or {}) do
        local nodes = call(C_Traits.GetTreeNodes, tree)
        for _, node in ipairs(type(nodes) == "table" and nodes or {}) do
            local n = call(C_Traits.GetNodeInfo, config, node)
            local rank = type(n) == "table" and plain(n.activeRank) or 0
            if rank > 0 then
                h.talent[node] = { name = "talent node " .. node .. " rank " .. rank, rank = rank }
            end
        end
    end
    return h
end
-- The one thing that differs between two holdings, as (kind, key, it, sign): +1 come, -1 gone; nil if none or more.
local function oneChange(a, b)
    if a.level ~= b.level then
        return nil
    end
    local found, n = nil, 0
    if a.form ~= b.form then
        -- (a form left, its effect the other way; one taken from another, both: kept as the pair)
        if b.form == "nil" then
            n, found = n + 1, { "form", a.form, { name = "form " .. a.form }, -1 }
        else
            n, found = n + 1, { "form", a.form == "nil" and b.form or (a.form .. " > " .. b.form),
                { name = "form " .. b.form }, 1 }
        end
    end
    for _, kind in ipairs({ "aura", "enchant", "talent" }) do
        for k, v in pairs(b[kind]) do
            local was = a[kind][k]
            if not was then
                n, found = n + 1, { kind, k, v, 1 }
            elseif kind == "talent" and was.rank ~= v.rank then
                n, found = n + 1, { "talent rank", k .. " " .. was.rank .. " > " .. v.rank, v, 1 }
            elseif kind == "aura" and was.points ~= v.points then
                n, found = n + 1, { "aura points", k .. " " .. was.points .. " > " .. v.points, v, 1 }
            end
        end
        for k, v in pairs(a[kind]) do
            if not b[kind][k] then
                n, found = n + 1, { kind, k, v, -1 }
            end
        end
    end
    for slotId = 1, 19 do
        local was, now = a.item[slotId], b.item[slotId]
        if (was and was.link) ~= (now and now.link) then
            if now and not was then
                n, found = n + 1, { "item", now.link, now, 1 }
            elseif was and not now then
                n, found = n + 1, { "item", was.link, was, -1 }
            else
                n, found = n + 1, { "swap", was.link .. " > " .. now.link, { name = was.name .. " > " .. now.name }, 1 }
            end
        end
    end
    if n == 1 then
        return unpack(found)
    end
end
-- Out of a fight, a second after the last of these events (a thing's and the values' own: the game sends the values a
-- moment after the thing): the one thing that differs, its values' difference kept by it (the average and the last,
-- with the aura's points as the game gives them); nothing kept where two changed at once, or nothing did (the values
-- that moved alone taken as they are, never charged to the next thing).
local before, beforeValues, pending = nil, nil, 0
local function effectsCheck()
    if not outOfFight() then
        before, beforeValues = nil, nil
        return
    end
    local now, values = holdings(), snapshot()
    if before then
        local kind, key, it, sign = oneChange(before, now)
        if kind then
            local e = slot(slot(store("effects"), kind), tostring(key))
            e.name, e.points, e.level = it.name, it.points, now.level
            e.n = (e.n or 0) + 1
            local sum, last = slot(e, "sum"), {}
            for name, v in pairs(values) do
                local was = beforeValues[name]
                local d = was and (v - was) * sign
                if d and (d > 1e-6 or d < -1e-6) then
                    sum[name] = (sum[name] or 0) + d
                    last[name] = d
                end
            end
            e.last = last
        end
    end
    before, beforeValues = now, values
    -- (the sheet's figures as they stand now, for a fight that would keep them secret)
    steadyRead()
end
local function effectsLater()
    pending = pending + 1
    local mine = pending
    C_Timer.After(1, function()
        if mine ~= pending then
            return
        end
        local ok, err = pcall(effectsCheck)
        if not ok then
            fail("effects", err)
        end
    end)
end

-- What the character is at a login, a level gained, a change of its gear, out of a fight: its block value against its
-- strength and shield (the classes' rule), its class's own share of the dodge and the melee critical strike as KaLi
-- HUD works it out (what the game's figure leaves), its bases by level (Forever's own curve), what each rating point
-- is worth at its level, the health its spirit regenerates (its class's slope), its fists' damage with no weapon.
local RATINGS = { "CR_HIT_MELEE", "CR_HIT_SPELL", "CR_CRIT_MELEE", "CR_CRIT_SPELL", "CR_HASTE_MELEE", "CR_HASTE_SPELL",
    "CR_DODGE", "CR_PARRY", "CR_BLOCK", "CR_DEFENSE_SKILL", "CR_EXPERTISE", "CR_RESILIENCE_CRIT_TAKEN" }
local function share(ns, key)
    for _, s in ipairs(ns.Stats.LIST or {}) do
        if s.key == key then
            local ok, list, channel = pcall(ns.Stats.SourcesOf, s, true)
            for _, e in ipairs(ok and type(list) == "table" and list or {}) do
                if e.origin and plain(e.points) then
                    return e.points, channel
                end
            end
        end
    end
end
local function facts()
    if not outOfFight() then
        return
    end
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    local level = plain(UnitLevel("player"))
    if not (class and race and level) then
        return
    end
    local strength = plain(select(2, call(UnitStat, "player", 1)))
    local ns = hud()
    local link = GetInventoryItemLink("player", 17)
    local shield = link and ns and ns.Stats and ns.Stats.ShieldBlock and plain((call(ns.Stats.ShieldBlock, link))) or 0
    local value = plain((call(GetShieldBlock)))
    -- (the gear's own block value beside, the items' ITEM_MOD_BLOCK_VALUE_SHORT: the shield's tooltip holds its block)
    local gear = 0
    for slotId = 1, 19 do
        local item = GetInventoryItemLink("player", slotId)
        local stats = item and call(C_Item.GetItemStats, item)
        gear = gear + (type(stats) == "table" and plain(stats.ITEM_MOD_BLOCK_VALUE_SHORT) or 0)
    end
    if strength and value then
        slot(store("block"), class)[strength .. " str, shield " .. shield .. ", gear " .. gear] = value
    end
    if ns and ns.Stats and ns.Stats.LIST then
        local s = slot(slot(store("classShare"), class), level)
        s.dodge = share(ns, "DODGE")
        s.crit, s.critChannel = share(ns, "CRITCHANCE")
    end
    local b = slot(slot(store("bases"), race .. " " .. class), level)
    for i = 1, 5 do
        b[i] = plain((call(UnitStat, "player", i)))
    end
    b.health, b.mana = plain((call(UnitHealthMax, "player"))), plain((call(UnitPowerMax, "player", 0)))
    b.stamina, b.intellect = plain(select(2, call(UnitStat, "player", 3))), plain(select(2, call(UnitStat, "player", 4)))
    for _, name in ipairs(RATINGS) do
        local id = _G[name]
        local rating = type(id) == "number" and plain((call(GetCombatRating, id)))
        local bonus = rating and rating > 0 and plain((call(GetCombatRatingBonus, id)))
        if bonus then
            slot(slot(store("ratings"), name), level)[rating] = bonus
        end
    end
    local spirit = plain(select(2, call(UnitStat, "player", 5)))
    local regen = plain((call(GetHealthRegenFromSpirit)))
    if spirit and regen then
        slot(slot(store("spirit"), class), level)[spirit] = regen
    end
    if not GetInventoryItemLink("player", 16) then
        local low, high = call(UnitDamage, "player")
        slot(store("fists"), level)[class] = { low = plain(low), high = plain(high),
            speed = plain((call(UnitAttackSpeed, "player"))), power = sum3(UnitAttackPower) }
    end
end

-- In a fight, a second in: which of the values the cards read the game keeps secret there (each call's answer counted
-- secret or plain), the cards keeping their last figure while it does.
local function secrets()
    local s = store("secrets")
    local function note2(name, ...)
        local any = false
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if v ~= nil and type(v) ~= "string" then
                any = any or (issecretvalue and issecretvalue(v)) or false
            end
        end
        add(slot(s, name), any and "secret" or "plain", 1)
    end
    -- (the game's own answers where it has them: whether this build keeps anything secret at all, and the unit stats
    -- and the auras now)
    for _, name in ipairs({ "HasSecretRestrictions", "ShouldUnitStatsBeSecret", "ShouldAurasBeSecret" }) do
        local fn = C_Secrets and C_Secrets[name]
        if fn then
            local v = call(fn)
            add(slot(s, "C_Secrets." .. name), (issecretvalue and issecretvalue(v)) and "secret" or tostring(v), 1)
        end
    end
    note2("UnitStat", call(UnitStat, "player", 1))
    note2("UnitAttackPower", call(UnitAttackPower, "player"))
    note2("GetCritChance", call(GetCritChance))
    note2("GetDodgeChance", call(GetDodgeChance))
    note2("UnitArmor", call(UnitArmor, "player"))
    note2("GetHealthRegen", call(GetHealthRegen))
    note2("GetManaRegen", call(GetManaRegen))
    note2("GetShieldBlock", call(GetShieldBlock))
    note2("GetSpellBonusDamage", call(GetSpellBonusDamage, 2))
    note2("UnitDamage", call(UnitDamage, "player"))
    note2("UnitHealth", call(UnitHealth, "player"))
    note2("UnitHealthMax", call(UnitHealthMax, "player"))
    note2("UnitLevel target", call(UnitLevel, "target"))
    local a = C_UnitAuras and call(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL")
    if type(a) == "table" then
        note2("aura spellId", a.spellId)
        note2("aura points", type(a.points) == "table" and a.points[1] or nil)
    end
end

-- The health regained standing, then sitting, measured (/khprobe regen; Ikar 2026-11-27, of « 33 % » or « 50 % »):
-- out of a fight, a quarter of the health or more to regain: 10 s standing, the character sat down, a second to settle,
-- 10 s sitting, stood up again. Each way, the health a second from the first rise of the health to the last (whole
-- ticks: a window's edges, between two, had swung a rate by a fifth, more than the 4/3 the game's sheet says and the
-- 3/2 of the original server are apart), the window's own where fewer than two rises came; their ratio; the game's own
-- figures read in each (its whole and its spirit's); the buffs it had (one that regenerates, eaten or cast, spoils it).
-- The health the game keeps secret: its own figures alone, standing and sitting, nothing measured, and said so (the
-- review of 2026-11-27: it had asked for a quarter of the health lost, again and again). This build keeps it secret
-- always: UnitHealth's docs say SecretReturns with no condition, where UnitHealthMax's and UnitPower's have one, and
-- Ikar's two runs of 2026-12-02, out of a fight, in the open, found it so. Its last line had read « the game's own
-- figure, 7.48 a second standing, 7.48 sitting, ratio 1.00 », a ratio of one figure read twice ("the result were
-- suspicious", "Is it because I was full health ?"): it says that nothing was measured, and what the figure tells.
local measuring, rises
local function regenMeasure()
    if measuring then
        say("regen: measuring already")
        return
    end
    local health = UnitHealth and UnitHealth("player")
    local secret = issecretvalue and issecretvalue(health) or false
    local hp, most = plain(health), plain(UnitHealthMax("player"))
    if not outOfFight() then
        say("regen: out of a fight only")
        return
    elseif not secret and (not (hp and most) or most - hp < most * 0.25) then
        say("regen: lose a quarter of your health first (a fall, a fight), then /khprobe regen")
        return
    end
    -- (the buffs it had, by spell: one that regenerates, eaten or cast, spoils it)
    local buffs = {}
    for i = 1, 40 do
        local a = C_UnitAuras and call(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if type(a) ~= "table" then
            break
        end
        buffs[#buffs + 1] = tostring(a.spellId) .. " " .. tostring(a.name)
    end
    measuring = { at = date("%Y-%m-%d %H:%M:%S"), level = UnitLevel("player"), class = select(2, UnitClass("player")),
        spirit = plain(select(2, call(UnitStat, "player", 5))), buffs = buffs, health = secret and "secret" or nil }
    local m = measuring
    local function phase(name, from, to, done)
        C_Timer.After(from, function()
            local h0, t0 = UnitHealth("player"), GetTime()
            rises = { from = plain(h0) }
            C_Timer.After(to - from, function()
                local h1, t1 = UnitHealth("player"), GetTime()
                local first, last = rises[1], rises[#rises]
                if #rises >= 2 and last.t > first.t then
                    m[name] = (last.hp - first.hp) / (last.t - first.t)
                    m[name .. " ticks"] = #rises
                elseif not secret then
                    m[name] = plain(h1) and plain(h0) and t1 > t0 and (h1 - h0) / (t1 - t0) or nil
                    m[name .. " ticks"] = "window"
                end
                rises = nil
                m[name .. " game"] = plain((call(GetHealthRegen)))
                m[name .. " spirit"] = plain((call(GetHealthRegenFromSpirit)))
                m[name .. " full"] = plain(h1) and plain(UnitHealthMax("player")) and h1 >= UnitHealthMax("player") or nil
                done()
            end)
        end)
    end
    call(DoEmote, "STAND")
    say(secret and "regen: the game hides your health from add-ons, full or not, so nothing can be measured; its own "
        .. "figures read, 10 s standing, then 10 s sitting"
        or "regen: 10 s standing, then 10 s sitting; don't move")
    phase("standing", 1, 11, function()
        call(DoEmote, "SIT")
        phase("sitting", 1, 11, function()
            call(DoEmote, "STAND")
            if not outOfFight() then
                m.spoiled = "a fight"
            end
            local list = store("regenMeasures")
            list[#list + 1] = m
            measuring = nil
            if secret then
                local a, b = m["standing game"], m["sitting game"]
                say(string.format("regen: nothing measured, the game hides your health from add-ons. Its own figure reads "
                    .. "%s a second standing and %s sitting%s; /reload to save", tostring(a), tostring(b),
                    a ~= nil and a == b and ": it doesn't follow sitting" or ""))
                return
            end
            local a, b = m.standing, m.sitting
            local ratio = a and b and a > 0 and b / a
            say(string.format("regen: %s a second standing, %s sitting, ratio %s; /reload to save", tostring(a),
                tostring(b), ratio and string.format("%.2f", ratio) or "?"))
        end)
    end)
end

-- How much the measures hold (/khprobe data): enough to settle, or play on.
local function gathered()
    local c = KaLiHUDProbeDB.combat or {}
    local function total(t, depth)
        local n = 0
        for _, v in pairs(t or {}) do
            if type(v) == "table" then
                n = n + (depth > 1 and total(v, depth - 1) or (v.n or 0))
            end
        end
        return n
    end
    local kinds = 0
    for _, list in pairs(KaLiHUDProbeDB.effects or {}) do
        for _ in pairs(list) do
            kinds = kinds + 1
        end
    end
    local units = {}
    for unit, n in pairs(c.units or {}) do
        units[#units + 1] = unit .. " " .. n
    end
    table.sort(units)
    say(string.format("your blows on your target %d, wand shots %d, spells %d, blows on you %d; effects of %d things; "
        .. "%d regen measures", total(c.out, 2), total(c.wand, 2), total(c.spell, 2), total(c.incoming, 2), kinds,
        #(KaLiHUDProbeDB.regenMeasures or {})))
    say("the game told outcomes for: " .. (#units > 0 and table.concat(units, ", ") or "none yet"))
end

-- A player target's gear, as the game tells it (Ikar 2026-12-02: "you don't know if the game show target equipement ?";
-- its documentation gives the inspection alone, NotifyInspect then INSPECT_READY, and says nothing of a player merely
-- targeted): at each player targeted, and a second later, its main hand, its off hand and its chest by their numbers
-- and its main hand by its link, each told, untold or secret, counted apart while the game's inspect window shows
-- that player. An attack table's row for a player gives it a shield where its off hand reads as one
-- (AttackTables.lua's TargetShield).
local GEAR = { { "main hand id", GetInventoryItemID, 16 }, { "main hand link", GetInventoryItemLink, 16 },
    { "off hand id", GetInventoryItemID, 17 }, { "chest id", GetInventoryItemID, 5 } }
local function targetGear(when)
    if not truly(call(UnitIsPlayer, "target")) or truly(call(UnitIsUnit, "target", "player")) then
        return
    end
    local inspect = InspectFrame
    local inspected = type(inspect) == "table" and inspect.IsShown and inspect:IsShown() and type(inspect.unit) == "string"
        and truly(call(UnitIsUnit, inspect.unit, "target"))
    local bucket = slot(slot(store("targetGear"), inspected and "inspected" or "not inspected"), when)
    for _, g in ipairs(GEAR) do
        local ok, v = pcall(g[2], "target", g[3])
        local how = not ok and "failed" or issecretvalue and issecretvalue(v) and "secret" or v ~= nil and "told"
            or "untold"
        local key = g[1] .. " " .. how
        bucket[key] = (bucket[key] or 0) + 1
    end
end

local measure = CreateFrame("Frame")
-- (the values' own events: they move the baseline where nothing else changed)
local VALUE_EVENTS = { UNIT_STATS = true, UNIT_ATTACK_POWER = true, UNIT_RANGED_ATTACK_POWER = true,
    UNIT_RESISTANCES = true, UNIT_MAXHEALTH = true, UNIT_MAXPOWER = true, UNIT_DAMAGE = true, UNIT_RANGEDDAMAGE = true,
    UNIT_ATTACK_SPEED = true, UNIT_DEFENSE = true, COMBAT_RATING_UPDATE = true, SPELL_POWER_CHANGED = true,
    PLAYER_DAMAGE_DONE_MODS = true, SKILL_LINES_CHANGED = true }
for _, event in ipairs({ "PLAYER_LOGIN", "UNIT_COMBAT", "UNIT_AURA", "WEAPON_ENCHANT_CHANGED", "PLAYER_EQUIPMENT_CHANGED",
    "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_LEVEL_UP",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_HEALTH", "PLAYER_TARGET_CHANGED", "START_AUTOREPEAT_SPELL",
    "STOP_AUTOREPEAT_SPELL", "UNIT_TARGET" }) do
    pcall(measure.RegisterEvent, measure, event)
end
for event in pairs(VALUE_EVENTS) do
    pcall(measure.RegisterEvent, measure, event)
end
measure:SetScript("OnEvent", function(_, event, unit, ...)
    if event == "UNIT_HEALTH" then
        -- (a rise of the health while /khprobe regen measures, from the health its phase began with: its time and its
        -- health)
        if rises and unit == "player" then
            local hp = plain(UnitHealth("player"))
            local last = rises[#rises]
            local below = last and last.hp or rises.from
            if hp and below and hp > below then
                rises[#rises + 1] = { t = GetTime(), hp = hp }
            end
        end
        return
    elseif VALUE_EVENTS[event] and type(unit) == "string" and unit ~= "player" then
        return
    elseif event == "START_AUTOREPEAT_SPELL" or event == "STOP_AUTOREPEAT_SPELL" then
        shooting = event == "START_AUTOREPEAT_SPELL"
    elseif event == "UNIT_COMBAT" then
        local ok, err = pcall(combat, unit, ...)
        if not ok then
            fail("combat", err)
        end
    elseif event == "UNIT_TARGET" then
        -- (one of the party taking your target: what lands on it no longer yours alone, till you take another)
        if PARTY_TARGET[unit] and truly(call(UnitIsUnit, PARTY_TARGET[unit], "target")) then
            shared = true
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        shared = false
        local ok, err = pcall(steadyRead)
        if not ok then
            fail("steady", err)
        end
        -- (a player's gear as the game tells it, now and a second on: targetGear)
        ok, err = pcall(targetGear, "at once")
        if not ok then
            fail("target gear", err)
        end
        C_Timer.After(1, function()
            local ok2, err2 = pcall(targetGear, "a second on")
            if not ok2 then
                fail("target gear", err2)
            end
        end)
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- (the sheet's figures as the fight starts, while they may still be plain)
        local ok, err = pcall(steadyRead)
        if not ok then
            fail("steady", err)
        end
        C_Timer.After(1, function()
            local ok, err = pcall(secrets)
            if not ok then
                fail("secrets", err)
            end
        end)
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_LEVEL_UP" then
        C_Timer.After(3, function()
            for _, step in ipairs({ { "facts", facts }, { "effects", effectsCheck } }) do
                local ok, err = pcall(step[2])
                if not ok then
                    fail(step[1], err)
                end
            end
        end)
    elseif event == "UNIT_AURA" and unit ~= "player" then
        return
    else
        if event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_REGEN_ENABLED" then
            C_Timer.After(1, function()
                local ok, err = pcall(facts)
                if not ok then
                    fail("facts", err)
                end
            end)
        end
        local ok, err = pcall(effectsLater)
        if not ok then
            fail("effects", err)
        end
    end
end)

SLASH_KALIHUDPROBE1 = "/khprobe"
SlashCmdList.KALIHUDPROBE = function(msg)
    local cmd, a, b, c = strsplit(" ", strtrim(msg or ""))
    if cmd == "move" then
        move(a, b, c)
    elseif cmd == "blocked" then
        local list = KaLiHUDProbeDB.blocked or {}
        say(#list .. " blocked or forbidden")
        for i = 1, math.min(#list, 10) do
            say(list[i])
        end
    elseif cmd == "talents" then
        local ok, err = pcall(talentsProbe)
        if not ok then
            say("talents: " .. tostring(err))
        end
    elseif cmd == "regen" then
        local ok, err = pcall(regenProbe)
        if not ok then
            say("regen: " .. tostring(err))
        end
        ok, err = pcall(regenMeasure)
        if not ok then
            measuring = nil
            say("regen: " .. tostring(err))
        end
    elseif cmd == "data" then
        local ok, err = pcall(gathered)
        if not ok then
            say("data: " .. tostring(err))
        end
    elseif cmd == "show" then
        say(dump(KaLiHUDProbeDB.report))
    else
        passive()
        say("checks done, saved at the next /reload or logout")
    end
end
