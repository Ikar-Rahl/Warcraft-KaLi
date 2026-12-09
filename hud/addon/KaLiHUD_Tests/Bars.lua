-- The bars as KaLi HUD finds them by their buttons (Core/Frames.lua, Frames.FindBars), on the player's own game: /kh
-- bars, then /reload, and KaLiHUDDevDB.barScan holds the last, to read beside the plate's freeze (Ikar 2026-12-08: "we
-- need to know what are thoses 312"). What the finding costs; each bar found, with its margin group and outline, or
-- hidden; Blizzard's bars, each shown or not and holding a button that shows or not; what holds Blizzard's main bar;
-- the click types the game's frames carry, a few of each named (a bar addon whose buttons aren't seen as a bar's shows
-- there: the self-check's « bars »); where Blizzard's own pet, stance, micro menu and bag buttons are; the freeze.
-- Reads only. The first scans (2026-12-08, FlareUI alone): 30938 frames walked in 10 ms, read in 14 ms; FlareUI's six
-- bars in use found, their outlines the freeze's to the tenth.
local ADDON = ...
local BASE = ADDON:gsub("_Tests$", "")
local T = _G[BASE .. "Tests"]
local ns = _G[BASE .. "Dev"].ns
T.Bars = T.Bars or {}
local Bars = T.Bars

-- Blizzard's own buttons and frames, looked at by name: where each is, under what.
Bars.NAMED = { "PetActionButton1", "PetActionButton10", "StanceButton1", "StanceButton10", "MultiCastActionButton1",
    "CharacterMicroButton", "MainMenuBarBackpackButton", "CharacterBag0Slot", "ExtraActionButton1", "ZoneAbilityFrame",
    "OverrideActionBar" }
-- How many frames of each click type are named: enough to see what they are.
local SAMPLES = 6
-- The methods Blizzard's templates copy into each pet, stance and micro menu button, which Core/Frames.lua reads.
local PET, STANCE, MICRO = "PetActionButtonMixin_OnLoad", "StanceButtonMixin_OnLoad", "MainMenuBarMicroButton_OnLoad"

local function round(v)
    return v and math.floor(v * 10 + 0.5) / 10 or nil
end

-- Left, bottom, width, height in UIParent's units (Frames.Rect); nil where it has none, or the game hides it.
local function rect(f)
    local ok, x, y, w, h = pcall(ns.Frames.Rect, f)
    if not ok then
        return nil
    end
    x, y, w, h = ns.Plain(x, y, w, h)
    if x and y and w and h then
        return x, y, w, h
    end
    return nil
end

-- What the game calls a frame, its address too where it has no other: this is read once, not kept from one session
-- to the next.
local function nameOf(f)
    if type(f) ~= "table" then
        return "(none)"
    end
    local name = ns.Plain(ns.Call(f.GetDebugName, f) or ns.Call(f.GetName, f))
    return type(name) == "string" and name or "(no name)"
end

-- A frame that answers: a forbidden one answers nothing but that it is one (Collect.lua's walk).
local function usable(f)
    if type(f.IsForbidden) ~= "function" then
        return true
    end
    local ok, forbidden = pcall(f.IsForbidden, f)
    return ok and not forbidden
end

local function where(f)
    local x, y, w, h = rect(f)
    return { parent = nameOf(ns.Call(f.GetParent, f)), shown = ns.Call(f.IsShown, f) and true or false,
        visible = ns.Call(f.IsVisible, f) and true or false, alpha = round(ns.Plain(ns.Call(f.GetEffectiveAlpha, f))),
        x = round(x), y = round(y), w = round(w), h = round(h) }
end

-- The click types the game's frames carry, counted, a few of each named with their parent.
local function clickTypes()
    local types, samples = {}, {}
    local f = EnumerateFrames()
    while f do
        local ok, kind = pcall(UIParent.GetAttribute, f, "type")
        kind = ok and ns.Plain(kind)
        if type(kind) == "string" then
            types[kind] = (types[kind] or 0) + 1
            local s = samples[kind] or {}
            samples[kind] = s
            if #s < SAMPLES then
                local at = where(f)
                s[#s + 1] = nameOf(f) .. " < " .. at.parent .. (at.visible and "" or " (hidden)")
            end
        end
        f = EnumerateFrames(f)
    end
    return types, samples
end

function Bars.Scan()
    local Frames = ns.Frames
    local result = { at = date("%Y-%m-%d %H:%M:%S"), version = ns.VERSION,
        combat = InCombatLockdown() and true or false }
    local t0 = debugprofilestop()
    Frames.FindBars()
    result.findMs = round(debugprofilestop() - t0)
    local under = Frames.MainBarUnder()
    result.under = under == false and "UIParent" or under ~= "" and under or "(a frame with no name)"
    result.blizzard = {}
    for _, entry in ipairs(Frames.ACCEPTED) do
        local f = entry[2] == "bar" and Frames.Get(entry[1])
        if f then
            result.blizzard[entry[1]] = { visible = f:IsVisible() and true or false, holds = Frames.Holds(entry[1]) }
        end
    end
    result.bars, result.hidden = {}, {}
    for i = 1, Frames.ExtraCount() do
        local key, group = Frames.Extra(i)
        local x, y, w, h = Frames.ExtraSpan(i)
        if x then
            result.bars[#result.bars + 1] = { key = key, group = group, x = round(x), y = round(y), w = round(w),
                h = round(h) }
        else
            result.hidden[#result.hidden + 1] = key
        end
    end
    result.types, result.others = clickTypes()
    result.named = {}
    for _, name in ipairs(Bars.NAMED) do
        local f = _G[name]
        if type(f) == "table" and f.GetParent and usable(f) then
            result.named[name] = where(f)
        end
    end
    -- the plate's freeze, to set beside the bars found
    local frozen = ns.Plate and ns.Plate.Frozen and ns.Plate.Frozen()
    if type(frozen) == "table" and type(frozen.frames) == "table" then
        local plate = { under = frozen.under, stale = frozen.stale, frames = {} }
        for i, r in ipairs(frozen.frames) do
            plate.frames[i] = { key = r.key, group = r.group, x = round(r.x), y = round(r.y), w = round(r.w),
                h = round(r.h) }
        end
        result.plate = plate
    end
    return result
end

-- /kh bars
function T.Commands.bars()
    local db = ns.DevDB()
    if type(db) ~= "table" then
        ns.Say("bars: the debugging data isn't loaded yet.")
        return
    end
    local r = Bars.Scan()
    db.barScan = r
    ns.Say(string.format("bars: found in %s ms, %d showing, %d hidden; Blizzard's main bar under %s. /reload to keep "
        .. "it.", tostring(r.findMs), #r.bars, #r.hidden, r.under))
end
-- Its word among those the slash command loads this addon for, which the shared check sets against each command:
-- KaLi HUD's tests load with it (Folder.lua), so it's said here, for KaLi HUD alone.
ns.Commands.TEST_WORDS.bars = true

-- Bars of the test's own, made once: a game can't drop a frame, and each /kh test would make more.
local probe
local function makeProbe()
    if probe then
        return probe
    end
    -- a frame placed x from its parent's left, 30 high; the offline game lays nothing out: given its rect there
    local function place(f, parent, x, w)
        f:SetSize(w, 30)
        f:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, 0)
        if not f:GetRect() then
            f.probeX = (parent.probeX or 0) + x
            function f:GetRect()
                return self.probeX, 100, w, 30
            end
        end
        return f
    end
    -- plain buttons: the type is read as any attribute, and a secure one's Show is refused in a fight
    local function button(parent, x, kind, mark, name)
        local b = place(CreateFrame("CheckButton", name, parent), parent, x, 30)
        if kind then
            b:SetAttribute("type", kind)
        end
        if mark then
            b[mark] = function() end
        end
        return b
    end
    local function holder(name)
        local f = CreateFrame("Frame", name, UIParent)
        f:SetSize(100, 30)
        f:SetPoint("CENTER")
        f.probeX = 100
        return f
    end
    local named, nameless = holder("KaLiHUDTestsBarsProbe"), holder(nil)
    local wrapped, marked = holder("KaLiHUDTestsBarsWrapped"), holder("KaLiHUDTestsBarsMarked")
    local micro = holder("KaLiHUDTestsBarsMicro")
    probe = { holders = { named, nameless, wrapped, marked, micro } }
    -- two that show; one hidden; one parked far off the screen; one that casts a spell, no bar's
    button(named, 0, "action")
    button(named, 35, "empty")
    probe.hidden = button(named, 70, "action")
    button(named, -10000, "action")
    button(named, 200, "spell")
    button(nameless, 0, "action", nil, "KaLiHUDTestsBarsLone1")
    button(nameless, 35, "action", nil, "KaLiHUDTestsBarsLone2")
    button(place(CreateFrame("Frame", nil, wrapped), wrapped, 0, 30), 0, "action")
    button(place(CreateFrame("Frame", nil, wrapped), wrapped, 35, 30), 0, "action")
    button(marked, 0, nil, PET)
    button(marked, 35, "spell", STANCE)
    button(micro, 0, nil, MICRO)
    button(micro, 35, nil, MICRO)
    return probe
end

T.Add("bars", "the bars found by their buttons (Frames.FindBars): by their click type or their template's mark, "
    .. "whatever their type; each the outline of its buttons that show on the screen; under its frame's name, else its "
    .. "first button's, never an address; Blizzard's containers seen through; the micro menu's in the bags' group",
    function()
    local p = makeProbe()
    for _, f in ipairs(p.holders) do
        f:Show()
    end
    p.hidden:Hide()
    local Frames = ns.Frames
    local ok, err = pcall(Frames.FindBars)
    local by, lone = {}, nil
    if ok then
        for i = 1, Frames.ExtraCount() do
            local key, group = Frames.Extra(i)
            local _, _, w = Frames.ExtraSpan(i)
            by[key] = { group = group, w = w }
            if key:find("^KaLiHUDTestsBarsLone%d's bar$") then
                lone = key
            end
        end
    end
    for _, f in ipairs(p.holders) do
        f:Hide()
    end
    T.True(ok, "found: " .. tostring(err))
    local function bar(key, group, what)
        local g = by[key]
        T.True(g ~= nil and g.group == group and g.w ~= nil and math.abs(g.w - 65) < 0.5, what .. ": " .. key .. ", "
            .. tostring(g and g.group) .. ", " .. tostring(g and g.w) .. " wide (65)")
    end
    bar("KaLiHUDTestsBarsProbe", "bars", "a bar of its own buttons, the hidden, far and spell's left out")
    T.True(lone ~= nil, "a bar with no name, under its first button's")
    if lone then
        bar(lone, "bars", "the bar with no name")
    end
    bar("KaLiHUDTestsBarsWrapped", "bars", "a bar holding each button in a container of its own, one bar")
    bar("KaLiHUDTestsBarsMarked", "bars", "a pet's and a stance's buttons, by their template, one cast as a spell")
    bar("KaLiHUDTestsBarsMicro", "bags", "micro menu buttons, by their template")
end)
