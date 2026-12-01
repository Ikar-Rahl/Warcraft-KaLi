-- KaLi HUD's attributes: which lines show, and what is tried from the game's tooltips. Its head takes what it uses of
-- the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Hub, Infos, L, LIST, Tried = Shared.Hub, Shared.Infos, Shared.L, Shared.LIST, Shared.Tried
local itemTried, talentTried, pinnedStat = Shared.itemTried, Shared.talentTried, Shared.pinnedStat
local redraw = Shared.redraw

-- (what a line worked out apart asks where a source tried has no figure: the « A % + B » lines', the sums')
for _, s in ipairs(LIST) do
    if s.dual or s.figure then
        s.whyAsked = L.STAT_WHY_WOULD
    end
end

-- Which lines show (`available`), asked again as the gear, the auras or the talents change, out of a fight: the folder
-- laid out anew only where one no longer says what the hub was last told (`told`, the hub's own asking: Hub.Add below;
-- the review of 2026-11-26: against the last asking alone, an item's data come between the hub's first list and that
-- asking at login had left its line out till the next change).
function Tried.Availability()
    for _, list in ipairs({ LIST, Tried.ALIASES }) do
        for _, s in ipairs(list) do
            if s.available and s.told ~= nil then
                local ok, shown = pcall(s.available)
                if (ok and shown == true) ~= s.told then
                    return true
                end
            end
        end
    end
    return false
end
-- (the character's auras alone, the game told to send its alone, Infos.OnPlayer: every unit's, a raid's and the
-- nameplates', had come here to be dropped; the profile of 2026-11-26)
function Tried.Watch()
    if InCombatLockdown() then
        return
    end
    ns.Later("stat lines shown", Tried.Shows)
end
function Tried.Shows()
    Tried.Measure()
    if Tried.Availability() then
        Hub.Changed()
    end
end
for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "CHARACTER_POINTS_CHANGED", "PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD" }) do
    ns.On(event, Tried.Watch)
end
Infos.OnPlayer("UNIT_AURA", Tried.Watch)

-- Whether the line of `s` shows: its own button (the attributes' folder open), or a copy's; whether any does. Asked
-- at each of the game's tooltips of an item or a spell, with no saved data too (refused, as a newer version's is, all
-- session long, or not loaded yet: Core/Main.lua): no copy then.
function Tried.Shown(s)
    local b = ns.HubButtons.Get(s.item)
    if b and b:IsVisible() then
        return true
    end
    for id, c in pairs(ns.db and ns.db.copies or {}) do
        local copy = c.of == s.item and ns.HubButtons.Get(id)
        if copy and copy:IsVisible() then
            return true
        end
    end
    -- (a retired line's item, or its copy, showing it now: Tried.ALIASES)
    for _, a in ipairs(s.aliases or Tried.NONE) do
        if a.resolve() == s and Tried.Shown(a) then
            return true
        end
    end
    return false
end
function Tried.AnyShown()
    for _, s in ipairs(LIST) do
        if (s.sources or s.would) and Tried.Shown(s) then
            return true
        end
    end
    return false
end

-- What the line of `s` says of what is tried: its figure (LineOf's), false for nothing, WAIT while it isn't worked
-- out yet (`work`: worked out now). (LineOfFull: the guarded call's, no function made at each line.)
function Tried.LineOfFull(s)
    return Tried.LineOf(s, Tried.Full())
end
function Tried.Line(s, work)
    if not Tried.what or not (s.sources or s.would) or Tried.broken[s.key] or ns.InCombat() then
        return false
    end
    local got = Tried.lines[s.key]
    if got ~= nil then
        return got
    elseif not Tried.Shown(s) then
        return false
    elseif not work then
        return Tried.WAIT
    end
    local ok, figure = ns.SafeCall(Tried.LineOfFull, s)
    Tried.broken[s.key] = not ok or nil
    got = ok and figure or false
    Tried.lines[s.key] = got
    return got
end

-- Each line's figure let go, to be worked out again; `all`, those waiting too.
function Tried.Forget(all)
    wipe(Tried.lines)
    Tried.full = nil
    if all then
        wipe(Tried.queue)
        wipe(Tried.queued)
        wipe(Tried.worked)
    end
end
function Tried.Queue(s)
    if not Tried.queued[s.key] then
        Tried.queued[s.key] = true
        Tried.queue[#Tried.queue + 1] = s
    end
    ns.Later("stat lines", Tried.Pass)
end

-- What is tried, written whole, so that the same again changes nothing.
function Tried.Key(v)
    if type(v) ~= "table" then
        return tostring(v)
    end
    local parts = {}
    for k, x in pairs(v) do
        parts[#parts + 1] = tostring(k) .. "=" .. Tried.Key(x)
    end
    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end
Tried.key = Tried.Key(nil)

-- What the game's tooltip shows, tried on the cards kept open and the lines that show: an item's, a spell's (a
-- talent's); nothing once it has gone. The game's own way for an addon to read its tooltips (TooltipDataProcessor's
-- post calls), read alone. Not one a card's own row shows (StatCard.lua's kaliCardTip): its talent tried there would
-- draw the card again under the pointer, and that tooltip with it. Each line as it is at once, those that show worked
-- out again for it. The last asked in a frame alone (`pending`): a window that sets its tooltip again each refresh (the
-- auction house's buttons, UpdateTooltip their OnEnter) hides it first (SetOwner) and shows the same item at once; each
-- hide had dropped what was tried and each show worked every line out anew, back and forth (Ikar 2026-11-26, in game:
-- "when I hover an item in the auction house. It cycle back and forth").
local function try(what)
    Tried.pending = what
    ns.Later("stat try", Tried.Apply)
end
function Tried.Apply()
    local what = Tried.pending
    local key = Tried.Key(what)
    if key == Tried.key then
        return
    end
    Tried.key, Tried.what = key, what
    -- (what was read for the last tried let go: a pass of its own, Tried.Kept)
    Tried.NewPass()
    ns.Later("stat card", redraw)
    Tried.Forget(true)
    for _, s in ipairs(LIST) do
        if s.line then
            Tried.SetText(s, s.line, s.lineText, s.lineTail)
        end
        if what and (s.sources or s.would) and not ns.InCombat() and Tried.Shown(s) then
            Tried.Queue(s)
        end
    end
end
-- What each of the two asks: the pointer's tooltip (GameTooltip) and the window of an item or a spell opened from a
-- link (ItemRefTooltip, its cross shutting it), which the game compares as it does the pointer's (Ikar 2026-11-26: "It
-- should count the same when hovered. The game react to it by showing me what it will replace and what it get equiped
-- with"), the window's only while the pointer is on it (the same day: "It should be only when hovered I said"): what
-- it shows kept (`window`), tried as the pointer enters it, let go as it leaves or the window shuts.
Tried.asked = {}
function Tried.Ask(tooltip, what)
    if tooltip == GameTooltip then
        Tried.asked.pointer = what
    else
        Tried.window = what
        Tried.asked.window = Tried.overWindow and what or nil
    end
    try(Tried.asked.pointer or Tried.asked.window)
end
function Tried.OverWindow(over)
    Tried.overWindow = over
    Tried.asked.window = over and Tried.window or nil
    try(Tried.asked.pointer or Tried.asked.window)
end
function Tried.Asking(tooltip)
    return tooltip ~= nil and (tooltip == GameTooltip or tooltip == ItemRefTooltip)
end
if TooltipDataProcessor and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ns.Guarded(function(tooltip, data)
        local owner = tooltip == GameTooltip and tooltip.GetOwner and tooltip:GetOwner()
        if owner and owner.kaliCardTip then
            return
        end
        if Tried.Asking(tooltip) and type(data) == "table" and (next(pinnedStat) or Tried.AnyShown()) then
            local link = ns.Plain(data.hyperlink)
            if type(link) ~= "string" and TooltipUtil and TooltipUtil.GetDisplayedItem then
                link = select(2, TooltipUtil.GetDisplayedItem(tooltip))
            end
            Tried.Ask(tooltip, itemTried(link, data))
        end
    end))
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, ns.Guarded(function(tooltip, data)
        local owner = tooltip == GameTooltip and tooltip.GetOwner and tooltip:GetOwner()
        if owner and owner.kaliCardTip then
            return
        end
        if Tried.Asking(tooltip) and type(data) == "table" and (next(pinnedStat) or Tried.AnyShown()) then
            Tried.Ask(tooltip, talentTried(ns.Plain(data.id)))
        end
    end))
end
for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
    if tooltip.HookScript then
        tooltip:HookScript("OnHide", ns.Guarded(function()
            -- (the window shut by its cross under the pointer: no leaving said)
            if tooltip ~= GameTooltip then
                Tried.overWindow = false
            end
            Tried.Ask(tooltip, nil)
        end))
    end
end
if ItemRefTooltip and ItemRefTooltip.HookScript then
    ItemRefTooltip:HookScript("OnEnter", ns.Guarded(function()
        Tried.OverWindow(true)
    end))
    ItemRefTooltip:HookScript("OnLeave", ns.Guarded(function()
        Tried.OverWindow(false)
    end))
end
