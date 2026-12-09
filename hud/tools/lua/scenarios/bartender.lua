-- Bartender4's own bars (its 4.19; Ikar 2026-12-08: "we already has a request for daylight, bartender need also to
-- work", then "no more specific code to bartender or others ?"): Blizzard's parked out of sight under its hidden frame
-- (Bartender4.UIHider, HideBlizzard.lua), each of its bars a 1 x 1 frame at a corner of its buttons (Bar.lua), its
-- action buttons LibActionButton's, its pet bar's made from Blizzard's template, Blizzard's micro buttons moved into
-- its micro menu bar. The plate finds each bar by its buttons, their outline, under the bar's own name; switched on
-- after a freeze with Blizzard's, or another bar addon in its place, it is frozen again at the next login. The
-- self-check finds Blizzard's own buttons wherever it put them. Moved in its own unlock mode (/bt4 lock), a bar
-- is taken where it stands at the next freeze, the plate live in Edit Mode alone (Ikar: "redraw only in edit mode, this
-- is a fine limitation").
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
local function rect(f)
    return f and string.format("%.1f %.1f %.1f %.1f", f.x, f.y, f.w, f.h) or "none"
end
expect(Plate.Frozen() and Plate.Frozen().under == false and x(taken("MainActionBar")) == 544.6,
    "without Bartender4, the plate isn't frozen round Blizzard's bars: " .. tostring(x(taken("MainActionBar"))))
-- a client that knows Blizzard's main bar under both its names (MainMenuBar, as before 11.0): taken, once
MainMenuBar = MainActionBar
Plate.Freeze()
local both = { record("MainActionBar"), record("MainMenuBar") }
MainMenuBar = nil
Plate.Freeze()
expect(both[1] and not both[2], "Blizzard's main bar known under both its names isn't taken, or taken twice: "
    .. rect(both[1]) .. " / " .. rect(both[2]))

-- Bartender4 switched on: Blizzard's bars parked under its hidden frame, which has no name; its own bars where its
-- profile puts them, each a 1 x 1 frame at a corner of its buttons: bar 1, bar 2 (its buttons "empty", no spell put),
-- bar 6, bar 5 disabled (hidden), its pet bar, its micro menu holding Blizzard's micro buttons
local hider = CreateFrame("Frame", nil, UIParent)
hider:Hide()
local PARKED = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "PetActionBar", "MicroMenuContainer", "BagsBar" }
-- a bar of Bartender4's whose buttons span left, bottom, w, h
local function bar(name, left, bottom, w, h, mark)
    local f = F.Geometry(CreateFrame("Frame", name, UIParent), left, bottom + h - 1, 1, 1)
    local span = { left = left, top = bottom + h, width = w, height = h }
    if mark then
        f.buttons = F.BarButtons(span, mark, { parent = f, name = name .. "Button" })
    end
    return f
end
local OWN = {
    { "BT4Bar1", 600, 30, 400, 40, "action" }, { "BT4Bar2", 600, 74, 400, 40, "empty" },
    { "BT4Bar6", 1150, 30, 400, 40, "action" }, { "BT4Bar5", 1150, 74, 400, 40, "action", off = true },
    { "BT4BarPetBar", 300, 120, 200, 30, F.PET },
    { "BT4BarMicroMenu", 1600, 4, 300, 36 },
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
-- Blizzard's micro buttons into its micro menu bar, at its two ends
local micro = { CharacterMicroButton, MainMenuMicroButton }
local microAt = {}
for i, b in ipairs(micro) do
    microAt[i] = { b:GetRect() }
    b:SetParent(BT4BarMicroMenu)
    F.Geometry(b, i == 1 and 1600 or 1864, 4, 36, 36)
end
local stale = Plate.Frozen()
relog()
local bar1, bar2, bar6, pet, menu = record("BT4Bar1"), record("BT4Bar2"), record("BT4Bar6"), record("BT4BarPetBar"),
    record("BT4BarMicroMenu")
expect(Plate.Frozen() ~= stale and Plate.Frozen().under == ""
    and rect(bar1) == "600.0 30.0 400.0 40.0" and rect(bar2) == "600.0 74.0 400.0 40.0"
    and rect(bar6) == "1150.0 30.0 400.0 40.0" and rect(pet) == "300.0 120.0 200.0 30.0"
    and rect(menu) == "1600.0 4.0 300.0 36.0" and not record("BT4Bar5") and not record("MainActionBar")
    and not record("MicroMenuContainer"),
    "Bartender4 switched on, the plate isn't frozen again round its bars' buttons, or takes one that doesn't show, or "
    .. "Blizzard's parked: bar 1 " .. rect(bar1) .. ", bar 2 " .. rect(bar2) .. ", bar 6 " .. rect(bar6) .. ", pet "
    .. rect(pet) .. ", micro menu " .. rect(menu) .. ", bar 5 " .. rect(record("BT4Bar5")))
expect(pet and pet.group == "bars" and menu and menu.group == "bags",
    "a bar found by its buttons isn't in its buttons' margin group: pet " .. tostring(pet and pet.group)
    .. ", micro menu " .. tostring(menu and menu.group))

-- the self-check, on the player's game: nothing to say while Bartender4's bars show, Blizzard's own buttons found
-- where it put them (the 4 Blizzard buttons looked at, and whether a bar shows)
local function barCheck()
    for _, a in ipairs((ns.SelfCheck.Assumptions())) do
        if a.name == "bars" then
            return a.looked, a.wrong, a.note
        end
    end
    return 0, { "no self-check of the bars" }
end
local looked, wrong = barCheck()
expect(looked == 5 and #wrong == 0, "the self-check finds Bartender4's bars wrong: " .. looked .. ", "
    .. table.concat(wrong, "; "))

-- moved in its own unlock mode: the plate stays as frozen; Edit Mode opened and shut, frozen where it stands
local kept = Plate.Frozen()
for i, b in ipairs(BT4Bar1.buttons) do
    F.Geometry(b, i == 1 and 650 or 1010, 30, 40, 40)
end
F.RunTimers()
local still = x(record("BT4Bar1"))
F.EnterEditMode()
F.RunScript(Plate.frame, "OnUpdate")
local live = x(taken("BT4Bar1"))
F.ExitEditMode()
F.RunTimers()
expect(Plate.Frozen() ~= kept and still == 600 and live == 650 and x(record("BT4Bar1")) == 650,
    "a bar of Bartender4's moved in its unlock mode isn't kept as frozen until Edit Mode, or taken where it stands "
    .. "then: " .. tostring(still) .. ", " .. tostring(live) .. ", " .. tostring(x(record("BT4Bar1"))))
local text = Plate.Text()
expect(text:find("BT4Bar1: taken, 650.0", 1, true) and not text:find("BT4Bar5", 1, true)
    and text:find("other bars not showing: ", 1, true)
    and text:find("MainActionBar: hidden", 1, true) and text:find("Blizzard's main bar under a frame with no name", 1,
    true), "the report doesn't say what the plate made of Bartender4's bars: " .. text)

-- a bar made since (its bar 7 switched on in its options), with no Edit Mode: taken at the next freeze, the UI scale
-- changed
bar("BT4Bar7", 1150, 118, 400, 40, "action")
F.Fire("UI_SCALE_CHANGED")
F.RunTimers()
expect(rect(record("BT4Bar7")) == "1150.0 118.0 400.0 40.0",
    "a bar of Bartender4's made since the last freeze isn't found at the next: " .. rect(record("BT4Bar7")))
BT4Bar7:Hide()

-- the game left in Edit Mode: frozen again at the next login, Edit Mode shut without a word
F.EnterEditMode()
F.Fire("PLAYER_LOGOUT")
local left = Plate.Frozen()
F.editMode = false
relog()
expect(left.stale and Plate.Frozen() ~= left and not Plate.Frozen().stale,
    "the game left in Edit Mode, the plate isn't frozen again at the next login")

-- Bartender4 switched off, another bar addon in its place (a reload: none of Bartender4's bars made, the micro buttons
-- back in Blizzard's micro menu, parked), which parks Blizzard's bars under a frame with no name too (here the same:
-- Blizzard's main bar's place says nothing either way): frozen again at the next login all the same, its bars found
-- then, not by an older walk; the next login, nothing changed, as frozen
local before = Plate.Frozen()
for _, o in ipairs(OWN) do
    for _, b in ipairs(_G[o[1]].buttons or {}) do
        b:SetAttribute("type", nil)
        b[F.PET] = nil
    end
    _G[o[1]]:Hide()
end
for i, b in ipairs(micro) do
    b:SetParent(MicroMenu)
    F.Geometry(b, unpack(microAt[i]))
end
local other = bar("OtherBarAddonBar1", 600, 30, 400, 40, "action")
relog()
local switched = Plate.Frozen()
relog()
expect(switched ~= before and switched.under == "" and rect(record("OtherBarAddonBar1")) == "600.0 30.0 400.0 40.0"
    and not record("BT4Bar1") and not record("BT4BarMicroMenu") and Plate.Frozen() == switched,
    "another bar addon in Bartender4's place, the plate isn't frozen again round its bars, or frozen again at each "
    .. "login: " .. rect(record("OtherBarAddonBar1")) .. ", Bartender4's bar 1 " .. rect(record("BT4Bar1")))

-- that one switched off too (a reload without it: Blizzard's bars on their own parent, none of its bars showing)
for _, name in ipairs(PARKED) do
    _G[name]:SetParent(UIParent)
end
other:Hide()
relog()
expect(Plate.Frozen().under == false and x(record("MainActionBar")) == 544.6 and not record("BT4Bar2")
    and record("MicroMenuContainer"),
    "Bartender4 switched off, the plate isn't frozen again round Blizzard's bars: " .. tostring(x(record("MainActionBar"))))
looked, wrong = barCheck()
expect(looked == 4 and #wrong == 0, "the self-check finds something wrong with Blizzard's own bars: " .. looked .. ", "
    .. table.concat(wrong, "; "))
-- Blizzard's bars all hidden by the player (Edit Mode's « Bar visible »), on UIParent still: nothing to say
local shown = {}
for _, name in ipairs({ "MultiCastActionBarFrame", unpack(PARKED) }) do
    if _G[name]:IsShown() then
        shown[#shown + 1] = _G[name]
        _G[name]:Hide()
    end
end
looked, wrong = barCheck()
for _, f in ipairs(shown) do
    f:Show()
end
expect(looked == 4 and #wrong == 0, "the self-check finds something wrong with Blizzard's bars hidden by the player: "
    .. table.concat(wrong, "; "))
-- Blizzard's own buttons no longer marked as KaLi HUD knows them (a new build): each said
local marks = { { PetActionButton1, F.PET }, { StanceButton1, F.STANCE }, { CharacterMicroButton, F.MICRO } }
ActionButton1:SetAttribute("type", "macro")
for _, m in ipairs(marks) do
    m[3], m[1][m[2]] = m[1][m[2]], nil
end
looked, wrong = barCheck()
ActionButton1:SetAttribute("type", "action")
for _, m in ipairs(marks) do
    m[1][m[2]] = m[3]
end
local said = table.concat(wrong, "; ")
expect(#wrong == 4 and said:find("ActionButton1 isn't seen as a bar's button: the plate leaves out Blizzard's "
    .. "action bars", 1, true) and said:find("PetActionButton1 isn't", 1, true)
    and said:find("StanceButton1 isn't", 1, true) and said:find("CharacterMicroButton isn't", 1, true),
    "the self-check doesn't say each of Blizzard's buttons it no longer finds: " .. said)
-- Blizzard's main bar parked alone, its other bars showing still: nothing to say
MainActionBar:SetParent(hider)
looked, wrong = barCheck()
MainActionBar:SetParent(UIParent)
expect(looked == 5 and #wrong == 0, "the self-check finds something wrong with Blizzard's other bars showing: "
    .. table.concat(wrong, "; "))
-- a bar addon whose buttons KaLi HUD doesn't see as a bar's, parking Blizzard's bars under a frame with no name, the
-- totem bar too: said
local all = { "MultiCastActionBarFrame", unpack(PARKED) }
for _, name in ipairs(all) do
    _G[name]:SetParent(hider)
end
looked, wrong = barCheck()
expect(#wrong == 1 and wrong[1]:find("main bar is under a frame with no name, and no bar's buttons show", 1,
    true), "the self-check doesn't say no bar shows with Blizzard's parked: " .. table.concat(wrong, "; "))
-- not asked while the game hides every bar: a pet battle's bar standing in for all (Blizzard's micro menu moved into
-- it, no bar of its own then), or the whole interface hidden (a cinematic)
local battle = CreateFrame("Frame", "PetBattleFrame", UIParent)
MicroMenu:SetParent(battle)
local _, battleWrong, battleNote = barCheck()
local menuTaken = false
for i = 1, ns.Frames.ExtraCount() do
    menuTaken = menuTaken or ns.Frames.Extra(i) == "MicroMenu"
end
MicroMenu:SetParent(MicroMenuContainer)
battle:Hide()
UIParent:Hide()
local _, hiddenWrong, hiddenNote = barCheck()
UIParent:Show()
for _, name in ipairs(all) do
    _G[name]:SetParent(UIParent)
end
expect(#battleWrong == 0 and #hiddenWrong == 0 and battleNote == "the game hides the bars"
    and hiddenNote == "the game hides the bars" and not menuTaken, "the self-check asks for bars while the game hides "
    .. "them, or the micro menu in a pet battle is taken as a bar: " .. table.concat(battleWrong, "; ") .. " / "
    .. table.concat(hiddenWrong, "; ") .. ", " .. tostring(menuTaken))
expect(errors() == 0, "Bartender4's bars: errors: " .. select(2, errors()))
