-- FlareUI's own action bars (its Action Bars module, since its 7.3; Ikar 2026-12-08: "can we just be compatible and
-- adapt to flare ui bars ?", then "no more specific code to bartender or others ?"): Blizzard's bars parked out of
-- sight under its hidden parents, its own made of LibActionButton's buttons. The plate finds them by their buttons
-- (Core/Frames.lua, Frames.FindBars), each under its own name, follows them in Edit Mode, and freezes again when
-- Blizzard's main bar isn't where its freeze found it: parked seconds after the login's settling (FlareUI waits for
-- the game's settings, then for a fight's end), a login after a freeze from before KaLi HUD read that, then given back.
-- Blizzard's bars parked with none showing in their place said in chat once.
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
    F.Fire("PLAYER_ENTERING_WORLD", true, false)
    F.RunTimers()
end
expect(Plate.Frozen() and Plate.Frozen().under == false and x(taken("MainActionBar")) == 544.6,
    "without FlareUI's bars, the plate isn't frozen round Blizzard's: " .. tostring(x(taken("MainActionBar"))))
-- Blizzard's own bars taken as Blizzard's frames, not found as other bars by their buttons
expect(record("MainActionBar").group == nil and record("MicroMenuContainer") and not record("MicroMenu"),
    "Blizzard's own bars taken as found by their buttons, not as Blizzard's frames")

-- FlareUI's bars switched on (Modules/ActionBarsOwn.lua, ActionBarsSmall.lua): Blizzard's parked, its own where its
-- layout puts them, its bar 4 off (its state driver hides it), its bar 5 off the screen; LibActionButton's buttons,
-- "empty" where no spell is put
local hidden = CreateFrame("Frame", "FlareUI_HiddenBarParent", UIParent)
hidden:Hide()
local totems = CreateFrame("Frame", "FlareUI_TotemBarParked", UIParent)
totems:Hide()
local PARKED = { MainActionBar = hidden, MultiBarBottomLeft = hidden, MultiBarBottomRight = hidden,
    MultiBarRight = hidden, MultiBarLeft = hidden, MultiCastActionBarFrame = totems }
local OWN = {
    { "FlareUI_ActionBar1", 600, 30, 400, 40 }, { "FlareUI_ActionBar2", 600, 74, 400, 40, mark = "empty" },
    { "FlareUI_ActionBar3", 1150, 30, 400, 40 }, { "FlareUI_ActionBar4", 1150, 74, 400, 40, off = true },
    { "FlareUI_ActionBar5", -1000, 30, 400, 40 },
    { "FlareUI_TotemBar", 560, 118, 230, 38 },
}
local function flareOn()
    for name, park in pairs(PARKED) do
        _G[name]:SetParent(park)
    end
    for _, o in ipairs(OWN) do
        local f = _G[o[1]]
        if f then
            f:Show()
        else
            f = F.Geometry(CreateFrame("Frame", o[1], UIParent), o[2], o[3], o[4], o[5])
            F.BarButtons(f, o.mark or "action", { name = o[1] .. "Button" })
        end
        if o.off then
            f:Hide()
        end
    end
end
-- parked after the login has settled, no login since
local stale = Plate.Frozen()
flareOn()
F.RunTimers()
local bar1, bar2, bar3, totem = record("FlareUI_ActionBar1"), record("FlareUI_ActionBar2"),
    record("FlareUI_ActionBar3"), record("FlareUI_TotemBar")
expect(Plate.Frozen() ~= stale and Plate.Frozen().under == "FlareUI_HiddenBarParent" and x(bar1) == 600
    and x(bar2) == 600 and x(bar3) == 1150 and x(totem) == 560 and bar1.w == 400 and bar1.h == 40
    and not record("FlareUI_ActionBar4") and not record("FlareUI_ActionBar5") and not record("MainActionBar"),
    "FlareUI's bars switched on, the plate isn't frozen again round them, or takes one that doesn't show, or "
    .. "Blizzard's parked: " .. tostring(x(bar1)) .. ", " .. tostring(x(bar2)) .. ", " .. tostring(x(bar3)) .. ", "
    .. tostring(x(totem)) .. ", bar 4 " .. tostring(x(record("FlareUI_ActionBar4"))))
expect(bar1 and bar1.group == "bars", "a bar found by its buttons is frozen without its margin group")
-- a freeze from before this version, which says nothing of where Blizzard's main bar was: made again at the next login
Plate.Frozen().under = nil
stale = Plate.Frozen()
relog()
expect(Plate.Frozen() ~= stale and Plate.Frozen().under == "FlareUI_HiddenBarParent",
    "a freeze from before KaLi HUD read where Blizzard's main bar is isn't made again at the next login")
expect(x(taken("FlareUI_ActionBar1")) == 600 and not taken("FlareUI_ActionBar4") and not taken("MainActionBar"),
    "the plate drawn isn't round FlareUI's bars: " .. tostring(x(taken("FlareUI_ActionBar1"))))
-- the next login, nothing changed: as frozen
local kept = Plate.Frozen()
relog()
expect(Plate.Frozen() == kept, "a login with the same bars freezes the plate again")

-- moved in Edit Mode: followed, frozen where it stands; a bar made since the freeze (its bar 6 switched on in its
-- options) found as Edit Mode opens
local bar6 = F.Geometry(CreateFrame("Frame", "FlareUI_ActionBar6", UIParent), 1150, 118, 400, 40)
F.BarButtons(bar6, "action", { name = "FlareUI_ActionBar6Button" })
F.EnterEditMode()
F.RunScript(Plate.frame, "OnUpdate")
local made = x(taken("FlareUI_ActionBar6"))
FlareUI_ActionBar1:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 650, 30)
F.RunScript(Plate.frame, "OnUpdate")
local live = x(taken("FlareUI_ActionBar1"))
F.ExitEditMode()
F.RunTimers()
bar6:Hide()
expect(live == 650 and x(record("FlareUI_ActionBar1")) == 650 and made == 1150,
    "a bar of FlareUI's moved in Edit Mode isn't followed, or not frozen where it stands, or one made since the "
    .. "freeze not found as Edit Mode opens: " .. tostring(live) .. ", " .. tostring(x(record("FlareUI_ActionBar1")))
    .. ", bar 6 " .. tostring(made))
local text = Plate.Text()
expect(text:find("FlareUI_ActionBar1: taken, 650.0", 1, true) and not text:find("FlareUI_ActionBar4", 1, true)
    and not text:find("FlareUI_ActionBar5", 1, true) and text:find("other bars not showing: 2", 1, true)
    and text:find("MainActionBar: hidden", 1, true)
    and text:find("Blizzard's main bar under FlareUI_HiddenBarParent", 1, true),
    "the report doesn't say what the plate made of FlareUI's bars: " .. text)

-- FlareUI's pet bar with no pet out (Ikar 2026-12-09: "posture bar is detected, but not the familliar bar, I see it
-- in edit mode"): Blizzard's pet buttons moved onto its frame, hidden; the frame shown in Edit Mode alone, its empty
-- slots drawn under them. Taken in Edit Mode where the buttons stand (the game measures a hidden button: the probe's
-- bar scan of 2026-12-08), where bar 4, switched off, isn't. Edit Mode closed, the frame left showing with none of its
-- buttons (as a bar with nothing on it): frozen without it.
local pet = F.Geometry(CreateFrame("Frame", "FlareUI_PetBar", UIParent), 1200, 74, 70, 30)
local grid = CreateFrame("Frame", nil, pet)
for i, b in ipairs({ PetActionButton1, PetActionButton2 }) do
    b:SetParent(grid)
    b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 1200 + (i - 1) * 40, 74)
    b:Hide()
    b.GetRect = function(self)
        return self.left, self.top - self.height, self.width, self.height
    end
end
pet:Hide()
F.EnterEditMode()
pet:Show()
F.RunScript(Plate.frame, "OnUpdate")
local placed, off, report = taken("PetActionButton1's bar"), taken("FlareUI_ActionBar4"), Plate.Text()
F.ExitEditMode()
F.RunTimers()
pet:Hide()
expect(x(placed) == 1200 and placed.w == 70 and not off and not record("PetActionButton1's bar"),
    "FlareUI's pet bar with no pet out isn't taken in Edit Mode where its buttons stand, or is frozen, or a bar "
    .. "switched off is taken: " .. tostring(x(placed)) .. ", bar 4 " .. tostring(x(off)) .. "\n" .. report)

-- FlareUI's bars switched off (a reload without its module: Blizzard's on their own parent, none of its own showing)
for name in pairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
for _, o in ipairs(OWN) do
    _G[o[1]]:Hide()
end
relog()
expect(Plate.Frozen().under == false and x(record("MainActionBar")) == 544.6 and x(taken("MultiBarRight")) == 1162.6
    and not record("FlareUI_ActionBar1"),
    "FlareUI's bars switched off, the plate isn't frozen again round Blizzard's: "
    .. tostring(x(record("MainActionBar"))))

-- Blizzard's bars parked seconds after login, none showing in their place (an addon's made of buttons KaLi HUD
-- doesn't see as a bar's): the self-check, quiet at login, says so in chat then (once for this build and version),
-- its finding kept for the report
local function told()
    local list = ns.DevDB().apiChecks or {}
    local entry = list[#list]
    return entry and entry.told and table.concat(entry.told.what, "; ") or ""
end
local before = told()
for name, park in pairs(PARKED) do
    _G[name]:SetParent(park)
end
F.RunTimers()
local after = told()
for name in pairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
F.RunTimers()
expect(before == "" and after:find("bars: Blizzard's main bar is under FlareUI_HiddenBarParent, and no bar's "
    .. "buttons show", 1, true),
    "Blizzard's bars parked with none in their place after login isn't said in chat: " .. before .. " / " .. after)
expect(errors() == 0, "FlareUI's bars: errors: " .. select(2, errors()))
