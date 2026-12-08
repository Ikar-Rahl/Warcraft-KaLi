-- DaylightUI's own bars (its 2.8; Ikar 2026-12-08: "we already has a request for daylight, bartender need also to
-- work"): Blizzard's bars 1 to 8 and the stance bar parked under its hidden DaylightUIParkedBars (Park.lua, Small.lua),
-- the pet bar left in place at alpha 0, its holders sized to their buttons (Bars.lua). Loaded before KaLi HUD, as in
-- game: the first freeze takes them under Blizzard's names. Read through its API (DaylightUI.API, API.lua): its bars
-- by number or key, nameless here as nothing else finds them; its unlock mode (/dui unlock, told by "UnlockChanged")
-- moves them and Blizzard's frames it has movers for: the plate follows them live as in Edit Mode, and freezes them
-- where they stand as it locks.
local F = FakeWoW
local Plate = ns.Plate
local parked = CreateFrame("Frame", "DaylightUIParkedBars", UIParent)
parked:Hide()
local told, holders, unlocked = {}, {}, false
DaylightUI = { API = { major = 1, minor = 27 } }
function DaylightUI.API.On(event, fn)
    told[event] = told[event] or {}
    table.insert(told[event], fn)
    return {}
end
function DaylightUI.API.IsUnlocked()
    return unlocked
end
function DaylightUI.API.GetActionBar(bar)
    return holders[bar]
end
local function unlock(on)
    unlocked = on
    for _, fn in ipairs(told.UnlockChanged or {}) do
        fn(on)
    end
end
local PARKED = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "StanceBar" }
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(parked)
end
PetActionBar:SetAlpha(0)
PetActionBar:Show()
-- each of its bars made, as in game, hidden where switched off
local OWN = {
    { 1, 600, 30, 400, 40 }, { 2, 600, 74, 400, 40 }, { 3, 1150, 30, 400, 40, off = true },
    { 4, 1700, 300, 40, 400, off = true }, { 5, 1650, 300, 40, 400, off = true },
    { "stance", 600, 118, 120, 30, off = true }, { "pet", 560, 118, 300, 30 },
}
for _, o in ipairs(OWN) do
    holders[o[1]] = F.Geometry(CreateFrame("Frame", nil, UIParent), o[2], o[3], o[4], o[5])
    if o.off then
        holders[o[1]]:Hide()
    end
end
login()
local function taken(name)
    for _, f in ipairs(Plate.last and Plate.last.taken or {}) do
        if f.key == name then
            return f
        end
    end
end
local function record(name)
    for _, f in ipairs(Plate.Frozen() and Plate.Frozen().frames or {}) do
        if f.key == name then
            return f
        end
    end
end
local function x(f)
    return f and math.floor(f.x * 10 + 0.5) / 10
end
expect(Plate.Frozen() and Plate.Frozen().barAddon == "DaylightUI" and x(record("MainActionBar")) == 600
    and x(record("MultiBarBottomLeft")) == 600 and x(record("PetActionBar")) == 560
    and not record("MultiBarBottomRight"),
    "with DaylightUI's bars, the plate isn't frozen round them under Blizzard's names, its pet bar round Blizzard's "
    .. "unseen one, or takes one that doesn't show: " .. tostring(x(record("MainActionBar"))) .. ", "
    .. tostring(x(record("MultiBarBottomLeft"))) .. ", pet " .. tostring(x(record("PetActionBar"))) .. ", bar 3 "
    .. tostring(x(record("MultiBarBottomRight"))))
-- the self-check: nothing to say while DaylightUI is as read; a new version whose API lacks what is read, or without
-- one of its bars in the place of Blizzard's it parked, said
local function barCheck()
    for _, a in ipairs((ns.SelfCheck.Assumptions())) do
        if a.name == "bar addons" then
            return a.looked, a.wrong
        end
    end
    return 0, { "no self-check of the bar addons" }
end
local looked, wrong = barCheck()
local isUnlocked = DaylightUI.API.IsUnlocked
DaylightUI.API.IsUnlocked = nil
local _, renamed = barCheck()
DaylightUI.API.IsUnlocked = isUnlocked
local bar2 = holders[2]
holders[2] = nil
local _, gone = barCheck()
holders[2] = bar2
expect(looked > 1 and #wrong == 0 and #renamed == 1 and renamed[1]:find("DaylightUI's API", 1, true)
    and #gone == 1 and gone[1]:find("parked Blizzard's MultiBarBottomLeft, but its own isn't there", 1, true),
    "the self-check finds DaylightUI's bars not as read, or doesn't say its API changed or one of its bars is gone: "
    .. table.concat(wrong, "; ") .. " / " .. table.concat(renamed, "; ") .. " / " .. table.concat(gone, "; "))

-- unlocked: its bar and Blizzard's micro menu moved, followed live; locked: frozen where they stand
local microWas = x(record("MicroMenuContainer"))
unlock(true)
F.Geometry(holders[1], 650, 30, 400, 40)
F.Geometry(MicroMenuContainer, 1500, 4, MicroMenuContainer.width, MicroMenuContainer.height)
F.RunScript(Plate.frame, "OnUpdate")
local live, text = x(taken("MainActionBar")), Plate.Text()
unlock(false)
F.RunTimers()
expect(microWas and microWas ~= 1500 and live == 650 and x(record("MainActionBar")) == 650
    and x(record("MicroMenuContainer")) == 1500,
    "what DaylightUI's unlock mode moves isn't followed, or not frozen where it stands as it locks: bar 1 "
    .. tostring(live) .. ", " .. tostring(x(record("MainActionBar"))) .. ", micro menu " .. tostring(microWas) .. " to "
    .. tostring(x(record("MicroMenuContainer"))))
expect(text:find("DaylightUI's own", 1, true) and text:find("live: DaylightUI's unlock mode", 1, true),
    "the report doesn't say DaylightUI's bars stand in, or that its unlock mode makes the plate live: " .. text)

-- leaving Edit Mode: DaylightUI puts the micro menu back at its own spot the frame after (its Hide.lua, from Edit
-- Mode's OnHide), a timer started after the plate's; frozen there, not at Edit Mode's
EventRegistry:RegisterCallback("EditMode.Exit", function()
    C_Timer.After(0, function()
        F.Geometry(MicroMenuContainer, 1400, 4, MicroMenuContainer.width, MicroMenuContainer.height)
    end)
end, {})
F.EnterEditMode()
F.Geometry(MicroMenuContainer, 900, 4, MicroMenuContainer.width, MicroMenuContainer.height)
F.ExitEditMode()
F.RunTimers()
expect(x(record("MicroMenuContainer")) == 1400,
    "leaving Edit Mode, the micro menu is frozen where Edit Mode put it, not where DaylightUI puts it back the frame "
    .. "after: " .. tostring(x(record("MicroMenuContainer"))))

-- DaylightUI switched off (a reload without it: none of its frames, Blizzard's as the game has them)
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
PetActionBar:SetAlpha(1)
holders = {}
DaylightUI = nil
F.Fire("PLAYER_ENTERING_WORLD")
F.RunTimers()
expect(Plate.Frozen().barAddon == false and x(record("MainActionBar")) == 544.6,
    "DaylightUI switched off, the plate isn't frozen again round Blizzard's bars: " .. tostring(x(record("MainActionBar"))))
expect(errors() == 0, "DaylightUI's bars: errors: " .. select(2, errors()))
