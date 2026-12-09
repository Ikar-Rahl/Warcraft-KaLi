-- DaylightUI's own bars (its 2.8; Ikar 2026-12-08: "we already has a request for daylight, bartender need also to
-- work", then "no more specific code to bartender or others ?"): Blizzard's bars 1 to 8 and the stance bar parked
-- under its hidden DaylightUIParkedBars (Park.lua, Small.lua), its own nameless holders of buttons made on Blizzard's
-- template (Bars.lua), Blizzard's pet bar left in place at alpha 0, its buttons moved into DaylightUI's. Loaded
-- before KaLi HUD, as in game: the first freeze finds them by their buttons, each under its first button's name (one
-- whose buttons each stand in a container of their own, as Blizzard's main bar's, as one), and not Blizzard's unseen
-- pet bar. Another addon's bar with no name, nor its buttons, is frozen under its place in the walk, not taken as gone
-- at the next login when that place changes; a loading screen looks for no bar gone. Leaving Edit Mode, the micro menu
-- it puts back the frame after is frozen there.
local F = FakeWoW
local Plate = ns.Plate
local parked = CreateFrame("Frame", "DaylightUIParkedBars", UIParent)
parked:Hide()
local PARKED = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "StanceBar" }
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(parked)
end
PetActionBar:SetAlpha(0)
PetActionBar:Show()
-- each of its bars made, as in game, hidden where switched off; bar 2's buttons each in a container of their own
local OWN = {
    { 1, 600, 30, 400, 40 }, { 2, 600, 74, 400, 40, wrap = true }, { 3, 1150, 30, 400, 40, off = true },
    { 4, 1700, 300, 40, 400, off = true }, { "pet", 560, 118, 300, 30 },
}
local holders = {}
for _, o in ipairs(OWN) do
    local f = F.Geometry(CreateFrame("Frame", nil, UIParent), o[2], o[3], o[4], o[5])
    holders[o[1]] = f
    if o[1] ~= "pet" then
        F.BarButtons(f, "action", { wrap = o.wrap, name = "DaylightUIBar" .. o[1] .. "Button" })
    end
    if o.off then
        f:Hide()
    end
end
-- Blizzard's pet buttons into its pet bar, at its two ends
local pets = { PetActionButton1, PetActionButton2 }
local petAt = {}
for i, b in ipairs(pets) do
    petAt[i] = { b.left, b.top - b.height, b.width, b.height }
    b:SetParent(holders.pet)
    F.Geometry(b, i == 1 and 560 or 830, 118, 30, 30)
end
-- what comes and goes, left out: the extra action button, there as the plate is frozen
ExtraActionBarFrame = F.Geometry(CreateFrame("Frame", "ExtraActionBarFrame", UIParent), 900, 300, 60, 60)
F.BarButtons(ExtraActionBarFrame, "action", { name = "ExtraActionButton" })
-- another addon's lone button, on UIParent itself: a bar of its own, not UIParent
local lone = F.Geometry(CreateFrame("CheckButton", "OtherAddonLoneButton", UIParent), 60, 600, 40, 40)
lone:SetAttribute("type", "action")
-- another addon's bar with no name, nor its buttons: named by its place in the walk, which moves on by one at the next
-- login, a bar before it in the walk armed since (hidden: no bar the plate takes)
local late = F.Geometry(CreateFrame("Frame", "LateArmedBar", UIParent), 60, 720, 80, 40)
local lateButtons = F.BarButtons(late, "action")
for _, b in ipairs(lateButtons) do
    b:SetAttribute("type", nil)
end
late:Hide()
F.BarButtons(F.Geometry(CreateFrame("Frame", nil, UIParent), 60, 660, 80, 40), "action")
login()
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
local function rect(f)
    return f and string.format("%.1f %.1f %.1f %.1f", f.x, f.y, f.w, f.h) or "none"
end
local bar1, bar2, pet = record("DaylightUIBar1Button1's bar"), record("DaylightUIBar2Button1's bar"),
    record("PetActionButton1's bar")
expect(Plate.Frozen() and Plate.Frozen().under == "DaylightUIParkedBars" and rect(bar1) == "600.0 30.0 400.0 40.0"
    and rect(bar2) == "600.0 74.0 400.0 40.0" and rect(pet) == "560.0 118.0 300.0 30.0"
    and not record("DaylightUIBar3Button1's bar") and not record("PetActionBar") and not record("MainActionBar")
    and not record("DaylightUIBar2Button2's bar") and not record("ExtraActionBarFrame")
    and not record("ExtraActionButton1's bar") and rect(record("OtherAddonLoneButton")) == "60.0 600.0 40.0 40.0"
    and not record("UIParent"),
    "with DaylightUI's bars, the plate isn't frozen round them by their buttons, a bar's buttons in containers as one, "
    .. "or takes one that doesn't show, or Blizzard's unseen pet bar: bar 1 " .. rect(bar1) .. ", bar 2 " .. rect(bar2)
    .. ", pet " .. rect(pet) .. ", Blizzard's pet bar " .. rect(record("PetActionBar")) .. ", the extra button "
    .. rect(record("ExtraActionButton1's bar")) .. ", a lone button " .. rect(record("OtherAddonLoneButton")))
-- the self-check: nothing to say while DaylightUI's bars show
local function barCheck()
    for _, a in ipairs((ns.SelfCheck.Assumptions())) do
        if a.name == "bars" then
            return a.looked, a.wrong
        end
    end
    return 0, { "no self-check of the bars" }
end
local looked, wrong = barCheck()
expect(looked == 5 and #wrong == 0, "the self-check finds DaylightUI's bars wrong: " .. looked .. ", "
    .. table.concat(wrong, "; "))
-- the next login, nothing changed: as frozen, the bar with no name at another place in the walk too
local placed
for _, f in ipairs(Plate.Frozen().frames) do
    placed = placed or f.key:find("^bar %d+$") and f
end
local kept = Plate.Frozen()
for _, b in ipairs(lateButtons) do
    b:SetAttribute("type", "action")
end
F.Fire("PLAYER_ENTERING_WORLD", true, false)
F.RunTimers()
expect(rect(placed) == "60.0 660.0 80.0 40.0" and Plate.Frozen() == kept,
    "a bar with no name isn't frozen under its place, or a login with the same bars freezes the plate again: "
    .. rect(placed) .. ", " .. tostring(Plate.Frozen() == kept))
-- a loading screen, a bar of the freeze's gone meanwhile: nothing looked for (an addon comes or goes with a login
-- alone), as frozen
lone:SetAttribute("type", nil)
F.Fire("PLAYER_ENTERING_WORLD", false, false)
F.RunTimers()
lone:SetAttribute("type", "action")
expect(Plate.Frozen() == kept, "a loading screen looks for the freeze's bars, every frame walked")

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

-- DaylightUI switched off (a reload without it: Blizzard's bars as the game has them, the pet buttons back, none of
-- its own showing)
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
PetActionBar:SetAlpha(1)
for i, b in ipairs(pets) do
    b:SetParent(PetActionBar)
    F.Geometry(b, unpack(petAt[i]))
end
for _, f in pairs(holders) do
    f:Hide()
end
F.Fire("PLAYER_ENTERING_WORLD", false, true)
F.RunTimers()
expect(Plate.Frozen().under == false and x(record("MainActionBar")) == 544.6 and not record("PetActionButton1's bar")
    and x(record("PetActionBar")) == 0,
    "DaylightUI switched off, the plate isn't frozen again round Blizzard's bars: "
    .. tostring(x(record("MainActionBar"))) .. ", pet bar " .. rect(record("PetActionBar")))
expect(errors() == 0, "DaylightUI's bars: errors: " .. select(2, errors()))
