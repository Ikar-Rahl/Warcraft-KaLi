-- A toggle macro (UI/Hub/Macros.lua; Ikar 2026-12-07: "A toggle would have a different icon when you click on it.
-- Actually 3 state, none, left click, right click"): each of its buttons switches it on, that button's icon then worn,
-- and off, its own icon back; one on at a time, the other's click switching it off first ("Left off, then right on");
-- in a fight too, by the game's secure code, nothing blocked; shift held, the right's commands its own; what's on saved
-- ("Remember it") and set again on its button; no longer a toggle, off.
local F = FakeWoW
local L = ns.L
login()
local Macros, Buttons, Hub = ns.Macros, ns.HubButtons, ns.Hub
local icons = {}
for atlas in pairs(ns.DB.FOLDER_CHOICES.icon) do
    icons[#icons + 1] = atlas
end
table.sort(icons)
local LEFT_ON, RIGHT_ON, OWN = icons[1], icons[2], Macros.ICON
local id = Macros.Create({ name = "Bascule", text = "/sit", leftToggle = true, leftOff = "/stand", leftIcon = LEFT_ON,
    right = "/dance", rightToggle = true, rightOff = "/wave", rightIcon = RIGHT_ON })
Hub.Insert(id, "right", 1)
F.RunTimers()
local b = Buttons.Get(id)
-- a click on it, what it ran
local function click(button)
    F.ranMacros = {}
    F.RunScript(b, "OnClick", button)
    F.RunTimers()
    local ran = {}
    for _, r in ipairs(F.ranMacros) do
        ran[#ran + 1] = tostring(r.text or r.macro)
    end
    return table.concat(ran, " | ")
end
local function on()
    return Macros.Get(id).on
end
local function state(ran)
    return string.format("ran %q, on %s, icon %s", tostring(ran), tostring(on()), tostring(b and b.Icon._atlas))
end

expect(b and F.wrapped[b] == 1 and b.Icon._atlas == OWN, "a toggle's button isn't wrapped once by its snippet, or "
    .. "doesn't wear its own icon while off: " .. state())
local ran = click("LeftButton")
expect(ran == "/sit" and on() == "left" and b.Icon._atlas == LEFT_ON,
    "a toggle's left click doesn't run its commands to switch on and wear its icon: " .. state(ran))
ran = click("LeftButton")
expect(ran == "/stand" and on() == nil and b.Icon._atlas == OWN,
    "a toggle's second left click doesn't run its commands to switch off and wear its own icon: " .. state(ran))
click("LeftButton")
ran = click("RightButton")
expect(ran == "/stand\n/dance" and on() == "right" and b.Icon._atlas == RIGHT_ON,
    "the right's click, the left on, doesn't switch the left off then the right on: " .. state(ran))
-- its tooltip: which is on, and what a click runs now
GameTooltip:Hide()
F.RunScript(b, "OnEnter")
local tip = table.concat(F.tooltip.lines, "\n")
expect(tip:find(L.MACRO_ON_RIGHT, 1, true) and tip:find("/wave", 1, true) and not tip:find("/dance", 1, true),
    "a toggle's tooltip doesn't say which is on, or what its click runs now: " .. tip)
F.RunScript(b, "OnLeave")

-- in a fight: the game's secure code switches it and it wears its icon at once, nothing blocked
local blocked = #F.blocked
F.EnterCombat()
ran = click("RightButton")
expect(ran == "/wave" and on() == nil and b.Icon._atlas == OWN and #F.blocked == blocked,
    "in a fight, a toggle isn't switched off, or doesn't wear its own icon, or the game blocks something: "
    .. state(ran) .. ", " .. (#F.blocked - blocked) .. " blocked")
ran = click("LeftButton")
expect(ran == "/sit" and on() == "left" and b.Icon._atlas == LEFT_ON and #F.blocked == blocked,
    "in a fight, a toggle isn't switched on, or doesn't wear its icon: " .. state(ran))
F.LeaveCombat()
F.RunTimers()
expect(b.Icon._atlas == LEFT_ON, "drawn whole after the fight, a toggle doesn't wear its icon: " .. state())

-- shift held: the right's click runs its own commands, never the left's
F.shift = true
ran = click("RightButton")
F.shift = nil
expect(ran == "/stand\n/dance" and on() == "right", "shift held, a toggle's right click runs the left's: " .. state(ran))

-- the padlock open, the HUD arranged: its right-click is the hub menu's, nothing run nor switched
Hub.SetLocked(false)
F.RunTimers()
ran = click("RightButton")
expect(ran == "" and on() == "right", "the padlock open, a toggle's right click switches it: " .. state(ran))
Hub.SetLocked(true)
F.RunTimers()

-- what's on is saved, and set again on its button: its next click switches it off
Macros.Refresh(id)
F.RunTimers()
expect(b:GetAttribute("kali-on") == "right" and on() == "right" and b.Icon._atlas == RIGHT_ON,
    "set again from what's saved, a toggle forgets which is on: " .. state())
expect(Macros.Text():find("toggle left right, on: right", 1, true), "the report doesn't say a toggle's state: "
    .. Macros.Text())

-- copied and pasted: a toggle too, off
Macros.Copy(id)
local copy = Macros.Paste(nil, id)
local c = copy and Macros.Get(copy)
expect(c and c.leftToggle and c.rightToggle and c.rightOff == "/wave" and c.leftIcon == LEFT_ON and c.on == nil,
    "a toggle's copy isn't one, or isn't off")

-- a set applied: which is on is no setting, neither kept in the set nor taken from one (a text's, an older build's);
-- a button the set makes no toggle, off (the review of 2026-12-07: a set put back the icon of what was no longer on)
local Sets = ns.Sets
local saved = Sets.Capture()
expect(saved.macros[id] and saved.macros[id].on == nil, "a set keeps which of a toggle's buttons is on")
saved.macros[id].on = "left"
expect(Sets.Apply(saved, { "bar" }), "a set isn't applied")
F.RunTimers()
b = Buttons.Get(id)
expect(on() == "right" and b:GetAttribute("kali-on") == "right" and b.Icon._atlas == RIGHT_ON,
    "a set applied takes which of a toggle's buttons is on from the set, or forgets it: " .. state())
-- (its button set again, Macros.Arm: no toggle, nothing on)
saved.macros[id].rightToggle = nil
Sets.Apply(saved, { "bar" })
F.RunTimers()
b = Buttons.Get(id)
expect(on() == nil and b:GetAttribute("kali-on") == nil and b.Icon._atlas == OWN,
    "a set that makes the button on no toggle leaves it on: " .. state())
-- the set's rows themselves, as for a button not built (in a closed folder): what's on off, where it would stay till
-- the next login's repair, its button never set again (Macros.Arm idle the while)
local plain = Macros.Create({ name = "Rangée", text = "/sit", leftToggle = true, leftOff = "/stand" })
Macros.Get(plain).on = "left"
local none = Sets.Capture()
none.macros[plain].leftToggle, none.macros[plain].leftOff = nil, nil
local arm = Macros.Arm
Macros.Arm = function() end
Sets.Apply(none, { "bar" })
Macros.Arm = arm
expect(Macros.Get(plain) and Macros.Get(plain).on == nil,
    "a set that makes a macro no toggle leaves its row on: " .. tostring(Macros.Get(plain) and Macros.Get(plain).on))
Macros.Delete(plain)
Macros.Update(id, { name = "Bascule", text = "/sit", leftToggle = true, leftOff = "/stand", leftIcon = LEFT_ON,
    right = "/dance", rightToggle = true, rightOff = "/wave", rightIcon = RIGHT_ON })
F.RunTimers()

-- no longer a toggle: off, its own icon, its commands each click
Macros.Update(id, { name = "Bascule", text = "/sit", right = "/dance" })
F.RunTimers()
expect(on() == nil and b.Icon._atlas == OWN and b:GetAttribute("kali-on") == nil,
    "a macro no longer a toggle stays on: " .. state())
ran = click("RightButton")
expect(ran == "/dance" and on() == nil, "a macro no longer a toggle still switches: " .. state(ran))

-- the editor: a button's box ticked shows its icon once on, by its commands then to switch on, and a box for those to
-- switch off; its icon from the library; saved, it's a toggle. A left button running one of the game's macros has none.
local Editor = ns.MacroEditor
Editor.Open(id)
local ed = Editor.Frame()
local t = ed.Toggles.right
expect(t.Check:IsShown() and not t.Check:GetChecked() and not t.Off.scroll:IsShown() and not t.Icon:IsShown(),
    "the editor's toggle box isn't there unticked, or shows what a toggle has")
t.Check:SetChecked(true)
F.RunScript(t.Check, "OnClick", "LeftButton")
expect(t.Off.scroll:IsShown() and t.Icon:IsShown() and ed.RightLabel:GetText() == L.MACRO_COMMANDS_ON
    and select(3, t.Off.scroll:GetPoint()) < select(3, ed.Right.scroll:GetPoint())
    and select(3, ed.Tip.scroll:GetPoint()) < select(3, t.Off.scroll:GetPoint()),
    "ticked, the right's toggle shows no icon, no commands to switch on, or no box to switch off under them")
F.Type(t.Off, "/wave")
expect(t.Count:GetText() == string.format(L.MACRO_COUNT, 5, Macros.LETTERS), "a toggle's commands to switch off "
    .. "aren't counted: " .. tostring(t.Count:GetText()))
F.RunScript(t.Icon, "OnClick", "LeftButton")
local picker = _G.KaLiHUDIconPicker
for _, c in ipairs(picker and picker.cells or {}) do
    if c.atlas == RIGHT_ON then
        F.RunScript(c, "OnClick", "LeftButton")
    end
end
F.RunScript(ed.Save, "OnClick", "LeftButton")
F.RunTimers()
local m = Macros.Get(id)
expect(m.rightToggle and m.rightOff == "/wave" and m.rightIcon == RIGHT_ON and not m.leftToggle and not ed:IsShown(),
    "the editor doesn't save the right's toggle, its commands to switch off and its icon: " .. tostring(m.rightToggle)
    .. ", " .. tostring(m.rightOff) .. ", " .. tostring(m.rightIcon))
-- a button's toggle ticked, its icon picked, then unticked: shut, nothing to ask, saving would keep nothing of it (the
-- review of 2026-12-07)
Editor.Open(id)
local lt = ed.Toggles.left
lt.Check:SetChecked(not lt.Check:GetChecked())
F.RunScript(lt.Check, "OnClick", "LeftButton")
F.RunScript(lt.Icon, "OnClick", "LeftButton")
picker = _G.KaLiHUDIconPicker
for _, c in ipairs(picker and picker.cells or {}) do
    if c.atlas == LEFT_ON then
        F.RunScript(c, "OnClick", "LeftButton")
    end
end
lt.Check:SetChecked(false)
F.RunScript(lt.Check, "OnClick", "LeftButton")
F.popup = nil
ed:Hide()
expect(F.popup == nil, "the editor shut with a toggle ticked, its icon picked, then unticked asks about it")
Editor.Open(id)
local game = F.MenuItem("Monture", F.DropdownMenu(ed.Runs))
game.choose(game.data)
expect(not ed.Toggles.left.Check:IsShown() and ed.Toggles.right.Check:IsShown(),
    "the left running one of the game's macros offers to be a toggle")
Editor.Close()

-- a left button running one of the game's macros saved as a toggle (a text's, a file's): not armed as one, the secure
-- button running the game's macro whatever the snippet set (the review of 2026-12-07)
local g = Macros.Create({ name = "Jeu", text = "/sit", leftToggle = true, leftOff = "/stand" })
Hub.Insert(g, "right", 2)
F.RunTimers()
local gm = Macros.Get(g)
gm.macro, gm.text, gm.on = "Monture", nil, "left"
Macros.Refresh(g)
F.RunTimers()
local gb = Buttons.Get(g)
expect(gb and gb:GetAttribute("kali-toggle-left") == nil and gb:GetAttribute("kali-on") == nil,
    "a left button running one of the game's macros armed as a toggle")
expect(errors() == 0, "a toggle errs: " .. select(2, errors()))
