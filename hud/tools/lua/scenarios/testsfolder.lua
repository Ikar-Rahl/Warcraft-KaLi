-- The test addon's « Tests » folder (KaLiHUD_Tests/Folder.lua; Ikar 2026-12-07: "The test addon can add element to the
-- info bar ? It own folder, toggle macros ?"), made by KaLi HUD (UI/Hub/Seeds.lua's Register) at a login with the test
-- addon loaded before it: its four buttons in their order; the restrictions' a toggle, its commands putting the game's
-- forced restrictions on, then off, its icon filled while on. A locked folder (Ikar: "I am fine it bein a locked
-- folder"), its macros copied and never edited, each saying it's a locked one ("the macro is not written locked macro,
-- just macro, which is missleading"); made again at the next login as the code says, which is on kept, nothing
-- doubled; dragged out, a toggle's copy one too, off. The addon players get has none (every other scenario's login,
-- without it).
local F = FakeWoW
loadAddon("KaLiHUD_Tests")
login()
local Folders, Macros, Buttons, Seeds = ns.Folders, ns.Macros, ns.HubButtons, ns.Seeds
local id = Folders.ByRole("tests")
local function members()
    local list, names = {}, {}
    for _, e in ipairs(id and ns.Hub.InFolder(id) or {}) do
        local m = Macros.Get(e.name)
        list[#list + 1] = e.name
        names[#names + 1] = tostring(m and m.name)
    end
    return list, table.concat(names, ", ")
end
local list, names = members()
expect(id and names == "Restrictions, Tests, Reload, Debug",
    "the test addon's « Tests » folder isn't made with its four buttons: " .. tostring(id) .. ": " .. names)
local restrict = list[1]
local m = restrict and Macros.Get(restrict)
expect(m and m.leftToggle and m.text == "/kh restrict on" and m.leftOff == "/kh restrict off",
    "the « Tests » folder's restrictions aren't a toggle, on then off")
-- locked: its macros copied, never edited, each saying so where a macro of the player's says it's a macro
local editable = false
for _, entry in ipairs(restrict and Macros.Menu(restrict) or {}) do
    editable = editable or entry.text == ns.L.MACRO_EDIT
end
expect(id and Seeds.IsLockedFolder(id) and not editable, "the « Tests » folder isn't locked, or its macros are edited")
local mine = Macros.Create({ name = "Mine", text = "/sit" })
ns.Hub.Insert(mine, "right", 1)
F.RunTimers()
local Menus = ns.HubMenus
expect(restrict and Menus.TypeOf(restrict) == ns.L.TYPE_LOCKED_MACRO and Menus.TypeOf(mine) == ns.L.TYPE_MACRO,
    "a macro in a locked folder doesn't say « Macro verrouillée », or the player's says it: "
    .. tostring(restrict and Menus.TypeOf(restrict)) .. ", " .. tostring(Menus.TypeOf(mine)))
-- the slots unlocked, its drag says it makes a copy to edit; the player's moves
ns.Hub.SetLocked(false)
expect(restrict and Menus.DragHint(restrict) == ns.L.HINT_DRAG_COPY and Menus.DragHint(mine) == ns.L.HINT_DRAG_SLOT,
    "the drag's hint of a macro in a locked folder doesn't say it makes a copy to edit")
ns.Hub.SetLocked(true)
F.RunTimers()

-- a click on one of its buttons, its folder open: its commands run as the game runs them, KaLi HUD's through its
-- slash command
Folders.SetOpen(id, true)
F.RunTimers()
local function click(name)
    F.ranMacros = {}
    F.RunScript(Buttons.Get(name), "OnClick", "LeftButton")
    for _, r in ipairs(F.ranMacros) do
        for line in tostring(r.text):gmatch("[^\n]+") do
            local rest = line:match("^/kh (.*)$")
            if rest then
                SlashCmdList.KALIHUD(rest)
            end
        end
    end
    F.RunTimers()
end
local function forced()
    local n = 0
    for _, name in ipairs(ns.Commands.RESTRICTIONS) do
        n = n + (F.cvars[name] == "1" and 1 or 0)
    end
    return n
end
local b = restrict and Buttons.Get(restrict)
expect(b and forced() == 0 and b.Icon._atlas == "uitools-icon-warning",
    "the restrictions' button isn't there off, its own icon: " .. tostring(b and b.Icon._atlas))
if b then
    click(restrict)
    expect(forced() == #ns.Commands.RESTRICTIONS and b.Icon._atlas == "uitools-icon-warning-fill",
        "the restrictions' click doesn't put them all on, or its icon isn't filled: " .. forced() .. ", "
        .. tostring(b.Icon._atlas))
    click(restrict)
    expect(forced() == 0 and b.Icon._atlas == "uitools-icon-warning",
        "the restrictions' second click doesn't put them all off, or its icon stays filled: " .. forced())
end

-- made again at the next login as the code says, which is on kept, nothing doubled; a toggle saved by an older build
-- made as the code says
if b then
    click(restrict)
    m.leftOff = nil
end
Seeds.Sync()
F.RunTimers()
local again, againNames = members()
m = restrict and Macros.Get(restrict)
expect(table.concat(again, " ") == table.concat(list, " ") and againNames == names and m and m.on == "left"
    and m.leftOff == "/kh restrict off",
    "the « Tests » folder made again isn't as the code says, or forgets which is on: " .. againNames)
local count = 0
for _, folder in ipairs(Folders.List()) do
    count = count + (Folders.Get(folder).role == "tests" and 1 or 0)
end
expect(count == 1, "the « Tests » folder made again at the next login, beside the one there: " .. count)
-- the game started again, which forgets its restrictions: at the login, its icon as they are, off (the review of
-- 2026-12-07: lit, they were off, its next click putting them off again)
for _, name in ipairs(ns.Commands.RESTRICTIONS) do
    F.cvars[name] = "0"
end
Seeds.Sync()
F.RunTimers()
m = restrict and Macros.Get(restrict)
b = restrict and Buttons.Get(restrict)
expect(m and m.on == nil and b and b:GetAttribute("kali-on") == nil and b.Icon._atlas == "uitools-icon-warning",
    "the restrictions' toggle lit at a login when the game has them off: " .. tostring(m and m.on))

-- typed rather than clicked, each toggle's icon follows, in capitals too (the review of 2026-12-07: lit after
-- /kh debug off, its next click put it off again)
local debug = list[4]
local function lit(name)
    local made = name and Macros.Get(name)
    return tostring(made and made.on) .. " " .. tostring(name and Buttons.Get(name) and Buttons.Get(name).Icon._atlas)
end
SlashCmdList.KALIHUD("debug on")
F.RunTimers()
local debugOn = lit(debug)
SlashCmdList.KALIHUD("debug off")
F.RunTimers()
local debugOff = lit(debug)
SlashCmdList.KALIHUD("restrict ON")
F.RunTimers()
local restrictOn = lit(restrict)
SlashCmdList.KALIHUD("restrict off")
F.RunTimers()
expect(debugOn == "left uitools-icon-error-fill" and debugOff == "nil uitools-icon-error"
    and restrictOn == "left uitools-icon-warning-fill" and lit(restrict) == "nil uitools-icon-warning",
    "typed rather than clicked, a toggle's icon doesn't follow: debug " .. debugOn .. ", " .. debugOff
    .. "; restrictions " .. restrictOn .. ", " .. lit(restrict))

-- dragged out of it, a copy: a toggle too, off, the player's
local copy = Seeds.Copy(restrict)
local c = copy and Macros.Get(copy)
expect(c and c.leftToggle and c.leftOff == "/kh restrict off" and c.leftIcon == "uitools-icon-warning-fill"
    and c.on == nil and c.seed == nil, "a toggle dragged out of a locked folder isn't one, or isn't off")
if copy then
    ns.Hub.Insert(copy, "right", 1)
    F.RunTimers()
end
expect(copy and Menus.TypeOf(copy) == ns.L.TYPE_MACRO, "a macro's copy dragged out of a locked folder still says it's "
    .. "locked: " .. tostring(copy and Menus.TypeOf(copy)))
expect(errors() == 0, "the « Tests » folder errs: " .. select(2, errors()))
