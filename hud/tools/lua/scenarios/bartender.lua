-- Bartender4's own bars (its 4.19; Ikar 2026-12-08: "we already has a request for daylight, bartender need also to
-- work"): Blizzard's parked out of sight under its hidden frame (Bartender4.UIHider, HideBlizzard.lua), each of its
-- bars a 1 x 1 frame at a corner of its buttons, or their top's middle, the overlay their size from there (Bar.lua).
-- The plate takes them under Blizzard's names, by the page each holds, its bar 2 under its own name; switched on after
-- a freeze with Blizzard's, it is frozen again at the next login. Unlocked (/bt4 lock), the plate follows them live as
-- in Edit Mode, and freezes them where they stand as they lock.
local F = FakeWoW
local Plate = ns.Plate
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
local function relog()
    F.Fire("PLAYER_ENTERING_WORLD")
    F.RunTimers()
end
expect(Plate.Frozen() and Plate.Frozen().barAddon == false and x(taken("MainActionBar")) == 544.6,
    "without Bartender4, the plate isn't frozen round Blizzard's bars: " .. tostring(x(taken("MainActionBar"))))

-- Bartender4 switched on: the addon and its lock (Bartender4.lua), Blizzard's bars parked, its own bars where its
-- profile puts them: bar 1 (page 1) from its top left, bar 2 (page 2, no bar of Blizzard's) from its bottom left, bar 6
-- (page 6, Blizzard's bottom left bar) from its top's middle, bar 5 disabled (hidden), the micro menu from its bottom
-- right.
local hider = CreateFrame("Frame", nil, UIParent)
hider:Hide()
Bartender4 = { Locked = true, UIHider = hider }
function Bartender4:Unlock()
    self.Locked = false
end
function Bartender4:Lock()
    self.Locked = true
end
local PARKED = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MicroMenuContainer", "BagsBar" }
-- a bar of Bartender4's whose buttons span left, bottom, w, h, held at `anchor`
local function bar(name, left, bottom, w, h, anchor)
    local f = _G[name] or CreateFrame("Frame", name, UIParent)
    local ax = left + (w - 1) / 2
    if anchor:find("LEFT") then
        ax = left
    elseif anchor:find("RIGHT") then
        ax = left + w - 1
    end
    F.Geometry(f, ax, anchor:find("TOP") and bottom + h - 1 or bottom, 1, 1)
    f.overlay = f.overlay or CreateFrame("Button", name .. "Overlay", f)
    f.overlay:SetSize(w, h)
    f.overlay:ClearAllPoints()
    f.overlay:SetPoint(anchor, f, anchor)
    f.overlay:Hide()
    return f
end
local OWN = {
    { "BT4Bar1", 600, 30, 400, 40, "TOPLEFT" }, { "BT4Bar2", 600, 74, 400, 40, "BOTTOMLEFT" },
    { "BT4Bar6", 1150, 30, 400, 40, "TOP" }, { "BT4Bar5", 1150, 74, 400, 40, "TOPLEFT", off = true },
    { "BT4BarMicroMenu", 1600, 4, 300, 36, "BOTTOMRIGHT" },
}
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(hider)
end
for _, o in ipairs(OWN) do
    local f = bar(o[1], o[2], o[3], o[4], o[5], o[6])
    if o.off then
        f:Hide()
    end
end
local stale = Plate.Frozen()
relog()
local main, bar2, bar6, micro = record("MainActionBar"), record("BT4Bar2"), record("MultiBarBottomLeft"),
    record("MicroMenuContainer")
local function rect(f)
    return f and string.format("%.1f %.1f %.1f %.1f", f.x, f.y, f.w, f.h) or "none"
end
expect(Plate.Frozen() ~= stale and Plate.Frozen().barAddon == "Bartender4"
    and rect(main) == "600.0 30.0 400.0 40.0" and rect(bar2) == "600.0 74.0 400.0 40.0"
    and rect(bar6) == "1150.0 30.0 400.0 40.0" and rect(micro) == "1600.0 4.0 300.0 36.0"
    and not record("MultiBarBottomRight") and not record("MultiBarRight"),
    "Bartender4 switched on, the plate isn't frozen again round its bars' buttons, under Blizzard's names and its bar 2 "
    .. "under its own, or takes one that doesn't show: bar 1 " .. rect(main) .. ", bar 2 " .. rect(bar2) .. ", bar 6 "
    .. rect(bar6) .. ", micro menu " .. rect(micro) .. ", bar 5 " .. rect(record("MultiBarBottomRight")))

-- the self-check, on the player's game (Ikar 2026-12-08: "in the user test report, if they have one of thoses addon,
-- check that the name is good"): nothing to say while Bartender4 is as read, nor with its bar 1 switched off (none
-- made: still Bartender4's bars); a new version renaming its bars, its lock or its overlays, said
local function barCheck()
    for _, a in ipairs((ns.SelfCheck.Assumptions())) do
        if a.name == "bar addons" then
            return a.looked, a.wrong
        end
    end
    return 0, { "no self-check of the bar addons" }
end
local looked, wrong = barCheck()
expect(looked > 2 and #wrong == 0, "the self-check finds Bartender4's bars not as read: " .. table.concat(wrong, "; "))
local bar1, lock = BT4Bar1, Bartender4.Lock
BT4Bar1 = nil
local _, off = barCheck()
local offBy = ns.Frames.BarAddon()
BT4Bar1 = bar1
local kept = {}
for _, o in ipairs(OWN) do
    kept[o[1]], _G[o[1]] = _G[o[1]], nil
end
local _, renamed = barCheck()
for name, f in pairs(kept) do
    _G[name] = f
end
expect(#off == 0 and offBy == "Bartender4",
    "Bartender4's bar 1 switched off, its bars aren't known as its own, or the self-check says it's gone: "
    .. tostring(offBy) .. " / " .. table.concat(off, "; "))
Bartender4.Lock = nil
local _, unlocked = barCheck()
local overlay = BT4Bar1.overlay
Bartender4.Lock, BT4Bar1.overlay = lock, nil
local _, bare = barCheck()
BT4Bar1.overlay = overlay
expect(#renamed == 1 and renamed[1]:find("Bartender4 parked Blizzard's bars, but none of its own are there", 1, true)
    and #unlocked == 1 and unlocked[1]:find("Bartender4's lock", 1, true)
    and #bare == 1 and bare[1]:find("no overlay", 1, true),
    "the self-check doesn't say what of Bartender4's a new version renamed: " .. table.concat(renamed, "; ") .. " / "
    .. table.concat(unlocked, "; ") .. " / " .. table.concat(bare, "; "))

-- unlocked: followed live; locked: frozen where it stands
Bartender4:Unlock()
bar("BT4Bar1", 650, 30, 400, 40, "TOPLEFT")
F.RunScript(Plate.frame, "OnUpdate")
local live, text = x(taken("MainActionBar")), Plate.Text()
Bartender4:Lock()
F.RunTimers()
expect(live == 650 and x(record("MainActionBar")) == 650,
    "a bar of Bartender4's moved unlocked isn't followed, or not frozen where it stands as it locks: " .. tostring(live)
    .. ", " .. tostring(x(record("MainActionBar"))))
expect(text:find("Bartender4's own", 1, true) and text:find("live: Bartender4's unlock mode", 1, true)
    and text:find("BT4Bar2: taken", 1, true) and text:find("MultiBarBottomRight: hidden", 1, true),
    "the report doesn't say Bartender4's bars stand in, or that its unlock mode makes the plate live: " .. text)

-- a fight's start: Bartender4 locks again, already locked (its CombatLockdown); the plate stays as frozen, not made
-- again with what a fight shows (its bar 2 there in a fight)
local frozenBefore = Plate.Frozen()
bar("BT4Bar2", 900, 74, 400, 40, "BOTTOMLEFT")
Bartender4:Lock()
F.RunTimers()
expect(Plate.Frozen() == frozenBefore and x(record("BT4Bar2")) == 600,
    "Bartender4 locking again at a fight's start, already locked, freezes the plate again: bar 2 at "
    .. tostring(x(record("BT4Bar2"))))
bar("BT4Bar2", 600, 74, 400, 40, "BOTTOMLEFT")

-- the game left unlocked, bar 1 dragged: Bartender4 keeps it there and comes back locked without a word; the plate is
-- frozen again at the next login
Bartender4:Unlock()
bar("BT4Bar1", 700, 30, 400, 40, "TOPLEFT")
F.Fire("PLAYER_LOGOUT")
local left = Plate.Frozen()
Bartender4.Locked = true
relog()
expect(left.stale and Plate.Frozen() ~= left and not Plate.Frozen().stale and x(record("MainActionBar")) == 700,
    "the game left with Bartender4 unlocked, its bar moved, the plate isn't frozen again at the next login: "
    .. tostring(x(record("MainActionBar"))))
Bartender4:Lock()
F.RunTimers()

-- Bartender4 switched off (a reload without it: none of its frames, Blizzard's on their own parent)
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
for _, o in ipairs(OWN) do
    _G[o[1]] = nil
end
Bartender4 = nil
relog()
expect(Plate.Frozen().barAddon == false and x(record("MainActionBar")) == 544.6 and not record("BT4Bar2"),
    "Bartender4 switched off, the plate isn't frozen again round Blizzard's bars: " .. tostring(x(record("MainActionBar"))))
looked, wrong = barCheck()
expect(looked == 1 and #wrong == 0, "the self-check finds something wrong with Blizzard's own bars: "
    .. table.concat(wrong, "; "))
-- a bar addon KaLi HUD doesn't know, parking Blizzard's bars under a frame of its own: said
MainActionBar:SetParent(CreateFrame("Frame", "OtherBarsHider", UIParent))
looked, wrong = barCheck()
MainActionBar:SetParent(UIParent)
expect(#wrong == 1 and wrong[1]:find("under OtherBarsHider, which KaLi HUD doesn't know:", 1, true),
    "the self-check doesn't say an addon it doesn't know parked Blizzard's main bar: " .. table.concat(wrong, "; "))
-- a new Bartender4 parking them under a hidden frame renamed: said, with Bartender4 loaded
Bartender4 = { Locked = true }
table.insert(F.addonList, "Bartender4")
MainActionBar:SetParent(CreateFrame("Frame", nil, UIParent))
looked, wrong = barCheck()
MainActionBar:SetParent(UIParent)
table.remove(F.addonList)
Bartender4 = nil
expect(#wrong == 1 and wrong[1]:find("under a frame with no name, which KaLi HUD doesn't know (Bartender4 loaded", 1,
    true), "the self-check doesn't say Bartender4 is loaded as Blizzard's bars are under a frame it doesn't know: "
    .. table.concat(wrong, "; "))
expect(errors() == 0, "Bartender4's bars: errors: " .. select(2, errors()))
