-- FlareUI's own action bars (its Action Bars module, since its 7.3; Ikar 2026-12-08: "can we just be compatible and
-- adapt to flare ui bars ?"): Blizzard's bars parked out of sight under its hidden parents, its own frames standing in
-- for them. The plate takes FlareUI's under Blizzard's names (Core/Frames.lua), follows them in Edit Mode, and freezes
-- it again when its bars aren't those its freeze was made with: FlareUI's parked seconds after the login's settling
-- (it waits for the game's settings, then for a fight's end), a login after a freeze from before KaLi HUD knew them
-- (Ikar's plate took no bar), then switched off. A new FlareUI renaming its bars said in chat once they're parked.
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
    "without FlareUI's bars, the plate isn't frozen round Blizzard's: " .. tostring(x(taken("MainActionBar"))))

-- FlareUI's bars switched on (Modules/ActionBarsOwn.lua, ActionBarsSmall.lua): Blizzard's parked, its own where its
-- layout puts them, its bar 4 off (its state driver hides it), its bar 5 off the screen
local hidden = CreateFrame("Frame", "FlareUI_HiddenBarParent", UIParent)
hidden:Hide()
local totems = CreateFrame("Frame", "FlareUI_TotemBarParked", UIParent)
totems:Hide()
local PARKED = { MainActionBar = hidden, MultiBarBottomLeft = hidden, MultiBarBottomRight = hidden,
    MultiBarRight = hidden, MultiBarLeft = hidden, MultiCastActionBarFrame = totems }
local OWN = {
    { "FlareUI_ActionBar1", 600, 30, 400, 40 }, { "FlareUI_ActionBar2", 600, 74, 400, 40 },
    { "FlareUI_ActionBar3", 1150, 30, 400, 40 }, { "FlareUI_ActionBar4", 1150, 74, 400, 40, off = true },
    { "FlareUI_ActionBar5", -1000, 30, 400, 40 },
    { "FlareUI_TotemBar", 560, 118, 230, 38 },
}
local function flareOn()
    for name, park in pairs(PARKED) do
        _G[name]:SetParent(park)
    end
    for _, o in ipairs(OWN) do
        local f = F.Geometry(_G[o[1]] or CreateFrame("Frame", o[1], UIParent), o[2], o[3], o[4], o[5])
        if o.off then
            f:Hide()
        end
    end
end
-- parked after the login has settled, no login since
local stale = Plate.Frozen()
flareOn()
F.RunTimers()
local main, bar2, bar3, totem = record("MainActionBar"), record("MultiBarBottomLeft"), record("MultiBarBottomRight"),
    record("MultiCastActionBarFrame")
expect(Plate.Frozen() ~= stale and Plate.Frozen().barAddon == "FlareUI" and x(main) == 600 and x(bar2) == 600
    and x(bar3) == 1150 and x(totem) == 560 and not record("MultiBarRight"),
    "FlareUI's bars switched on, the plate isn't frozen again round them under Blizzard's names, or takes a bar of "
    .. "FlareUI's that doesn't show: " .. tostring(x(main)) .. ", " .. tostring(x(bar2)) .. ", " .. tostring(x(bar3))
    .. ", " .. tostring(x(totem)) .. ", bar 4 " .. tostring(x(record("MultiBarRight"))))
-- a freeze from before this version, which says nothing of FlareUI's bars: made again at the next login
Plate.Frozen().barAddon = nil
stale = Plate.Frozen()
relog()
expect(Plate.Frozen() ~= stale and Plate.Frozen().barAddon == "FlareUI",
    "a freeze from before KaLi HUD knew FlareUI's bars isn't made again at the next login")
expect(x(taken("MainActionBar")) == 600 and not taken("MultiBarRight"),
    "the plate drawn isn't round FlareUI's bars: " .. tostring(x(taken("MainActionBar"))))
-- the next login, nothing changed: as frozen
local kept = Plate.Frozen()
relog()
expect(Plate.Frozen() == kept, "a login with the same bars freezes the plate again")

-- moved in Edit Mode: followed, frozen where it stands
F.EnterEditMode()
F.Geometry(FlareUI_ActionBar1, 650, 30, 400, 40)
F.RunScript(Plate.frame, "OnUpdate")
local live = x(taken("MainActionBar"))
F.ExitEditMode()
F.RunTimers()
expect(live == 650 and x(record("MainActionBar")) == 650,
    "a bar of FlareUI's moved in Edit Mode isn't followed, or not frozen where it stands: " .. tostring(live) .. ", "
    .. tostring(x(record("MainActionBar"))))
local text = Plate.Text()
expect(text:find("FlareUI's own", 1, true) and text:find("MainActionBar: taken, 650.0", 1, true)
    and text:find("MultiBarRight: hidden", 1, true) and text:find("MultiBarLeft: off screen", 1, true),
    "the report doesn't say FlareUI's bars stand in: " .. text)

-- FlareUI's bars switched off (a reload without its module: none of its frames, Blizzard's on their own parent)
for name in pairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
for _, o in ipairs(OWN) do
    _G[o[1]] = nil
end
relog()
expect(Plate.Frozen().barAddon == false and x(record("MainActionBar")) == 544.6 and x(taken("MultiBarRight")) == 1162.6,
    "FlareUI's bars switched off, the plate isn't frozen again round Blizzard's: "
    .. tostring(x(record("MainActionBar"))))

-- a new FlareUI renaming its bars, parking Blizzard's seconds after login: the self-check, quiet at login, said in
-- chat then (once for this build and version), its finding kept for the report
local function told()
    local list = ns.DevDB().apiChecks or {}
    local entry = list[#list]
    return entry and entry.told and table.concat(entry.told.what, "; ") or ""
end
local before = told()
MainActionBar:SetParent(hidden)
F.RunTimers()
local after = told()
MainActionBar:SetParent(UIParent)
F.RunTimers()
expect(before == "" and after:find("bar addons: FlareUI parked Blizzard's bars, but none of its own are there", 1, true),
    "a renamed FlareUI parking Blizzard's bars after login isn't said in chat: " .. before .. " / " .. after)
expect(errors() == 0, "FlareUI's bars: errors: " .. select(2, errors()))
