-- A folder's editor (UI/Hub/FolderEditor.lua; Ikar 2026-12-09: "configuring them rigth now is a pain, each modification
-- close the menu, you have to reopen the folder to see the effct ... Edit folder basically"; "settings leave, but
-- affichage stays"; "live changes"; "go for contenu and ajouter"). Its menu holds « Modifier… » and every element's
-- entries, none of its settings. The editor opens beside it, off its list, the list held open (no auto-hide, no hover,
-- no press elsewhere) and back as it was after. Each change made at once; all of them one step to undo; « Annuler »
-- puts all back. Its contents moved, taken out next to it, taken off the HUD; « Ajouter… » puts any element in and takes
-- it out. A locked folder's: how it opens alone. In a fight: greyed, « Fermer » not. Its values shown or not; its list
-- up and to the right of its button, whichever folder; a member's menu without how it shows nor where it stands; a
-- spell let go on its button, or in its open list, an action in it.
local F = FakeWoW
local L = ns.L
login()
local Folders, Buttons, Hub, History = ns.Folders, ns.HubButtons, ns.Hub, ns.History
local Editor = ns.FolderEditor
local function press(b)
    if b:IsEnabled() then
        F.RunScript(b, "OnClick", "LeftButton")
    end
    F.RunTimers()
end
local function tick(box)
    if box:IsEnabled() then
        box:SetChecked(not box:GetChecked())
        F.RunScript(box, "OnClick", "LeftButton")
    end
    F.RunTimers()
end
local function copy(v)
    if type(v) ~= "table" then
        return v
    end
    local t = {}
    for k, x in pairs(v) do
        t[k] = copy(x)
    end
    return t
end
local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, x in pairs(a) do
        if not same(x, b[k]) then
            return false
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end
    return true
end
-- the hub's saved places and folders, whether a folder is open left out
local function state()
    local s = copy({ items = ns.db.items, folders = ns.db.folders, separators = ns.db.separators })
    for _, f in pairs(s.folders) do
        f.opened = nil
    end
    return s
end
local function names(id)
    local list = {}
    for _, e in ipairs(Hub.InFolder(id)) do
        list[#list + 1] = e.name
    end
    return table.concat(list, " ")
end

-- a folder of the player's on the bar's left, shut, opening on hover, three of ours in it
local id = Folders.Create("Essai")
Hub.Insert(id, "left", 1)
local CLOCK, GOLD, BAGS = "KaLiHUD_Clock", "KaLiHUD_Gold", "KaLiHUD_Bags"
for _, name in ipairs({ CLOCK, GOLD, BAGS }) do
    Hub.InsertIntoFolder(name, id)
end
Folders.Get(id).open = "hover"
Hub.Changed()
F.RunTimers()
local b, list = Buttons.Get(id), Folders.Panel(id)
expect(not Folders.IsOpen(id) and b:GetAttribute("kali-hover"), "setup: a shut folder opening on hover")

-- its menu: « Modifier… », how it shows and the rest of every element's, none of its settings
F.RunScript(b, "OnClick", "RightButton")
F.RunTimers()
expect(F.MenuItem(L.FOLDER_EDIT) and F.MenuItem(L.LOOK) and F.MenuItem(L.ITEM_RENAME) and F.MenuItem(L.HUB_POSITION)
    and not F.MenuItem(L.FOLDER_SHOW) and not F.MenuItem(L.FOLDER_OPEN) and not F.MenuItem(L.FOLDER_DEFAULT)
    and not F.MenuItem(L.SEPARATOR_ADD) and not F.MenuItem(L.MACRO_CREATE),
    "a folder's menu has no « Modifier… », or keeps its settings")

-- opened: its list open and held so, the editor beside it, off it
local before, steps = state(), History.Count()
F.MenuItem(L.FOLDER_EDIT).choose()
F.RunTimers()
local fe = Editor.Frame()
local point, _, _, x, y = fe:GetPoint()
local r = list.rect or {}
local off = point == "BOTTOMLEFT" and x and r.x0
    and (x >= r.x0 + r.w or x + fe:GetWidth() <= r.x0 or y >= r.y0 + r.h or y + fe:GetHeight() <= r.y0)
expect(Editor.Current() == id and Folders.IsOpen(id) and list:IsShown() and off,
    "the editor doesn't open its folder's list, or stands over it: " .. tostring(point) .. " " .. tostring(x))
expect(b:GetAttribute("kali-hover") == nil and b:GetAttribute("kali-leave") == nil and list.hideAt == nil,
    "a folder being edited still opens on hover or shuts once left")
-- up from its button and to the right of it, read from the left (Ikar 2026-12-09: "alway in the direction of reading,
-- top right")
local cells = list.cells
expect(r.x0 and math.abs(r.x0 - (b.ux - b:GetWidth() / 2)) < 0.5 and r.y0 > b.uy
    and cells[2] and cells[2].x > cells[1].x,
    "a folder's list doesn't open up and to the right of its button, read from the left")
F.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
F.RunTimers()
expect(Folders.IsOpen(id), "a press elsewhere shuts the folder being edited")
expect(fe.Title:GetText() == string.format(L.FOLDER_EDIT_TITLE, "Essai") and fe.Name:GetText() == "Essai"
    and fe.Styles.icons.Picked:IsShown() and not fe.Align:IsEnabled() and fe.Flows.horizontal.Picked:IsShown()
    and fe.PerLabel:GetText() == L.FOLDER_PER_LINE,
    "the editor doesn't show the folder as it is")

-- each change at once: its look, its lines, as many to a line, its values, its name, « Icône seule »
press(fe.Styles.text)
expect(Folders.Setting(id, "style") == "text" and fe.Styles.text.Picked:IsShown() and fe.Align:IsEnabled(),
    "a look picked isn't the folder's at once, or its boxes stay greyed")
tick(fe.Align)
press(fe.Flows.vertical)
fe.PerLine:SetValue(2)
F.RunTimers()
expect(Folders.Get(id).align == true and Folders.Setting(id, "flow") == "vertical" and Folders.Get(id).perLine == 2
    and fe.PerLabel:GetText() == L.FOLDER_PER_COLUMN, "a setting changed in the editor isn't the folder's at once")
-- its values hidden: each member's name alone, nothing to align; shown again (Ikar 2026-12-09: "value may be shown or
-- not in a folder")
local gold = Buttons.Get(GOLD)
local valued = fe.Values:GetChecked() and fe.Values:IsEnabled() and gold.Value ~= nil and gold.Value:IsShown()
tick(fe.Values)
local label = Hub.Label(GOLD, Hub.Entry(GOLD).obj)
expect(valued and Folders.Get(id).hideValues == true and gold.Text:GetText() == label and not gold.Value:IsShown()
    and not fe.Align:IsEnabled(), "« " .. L.FOLDER_VALUES .. " » unticked doesn't leave each member's name alone: "
    .. tostring(gold.Text:GetText()))
tick(fe.Values)
expect(Folders.Get(id).hideValues == nil and gold.Value:IsShown() and fe.Align:IsEnabled(),
    "« " .. L.FOLDER_VALUES .. " » ticked again doesn't show them")
-- (hidden with nothing else ticked: the name alone still)
tick(fe.Align)
local inText = gold.Text:GetText() ~= label
tick(fe.Values)
expect(inText and gold.Text:GetText() == label, "values hidden in a list doing nothing else with them still show: "
    .. tostring(gold.Text:GetText()))
tick(fe.Values)
tick(fe.Align)
F.Type(fe.Name, "  ")
F.Type(fe.Name, "Nouveau nom")
F.RunTimers()
expect(Folders.Get(id).name == "Nouveau nom" and fe.Title:GetText() == string.format(L.FOLDER_EDIT_TITLE, "Nouveau nom"),
    "a name typed isn't the folder's at once, or a blank one is")
tick(fe.IconOnly)
local named, iconed = Hub.Shows(id)
expect(not named and iconed, "« Icône seule » doesn't hide its name")
press(fe.IconButton)
expect(ns.IconPicker.Current() == id, "the editor's icon doesn't open the library")
ns.IconPicker.Close()

-- its contents: in their order; moved up, down; taken out, next to it on the bar; taken off the HUD
local function line(name)
    for _, l in ipairs(fe.Lines) do
        if l:IsShown() and l.name == name then
            return l
        end
    end
end
expect(fe.Lines[1].name == CLOCK and fe.Lines[3].name == BAGS and not fe.Lines[4]:IsShown()
    and not fe.Lines[1].up:IsEnabled() and not fe.Lines[3].down:IsEnabled()
    and fe.Content:GetText() == string.format(L.FOLDER_CONTENT, 3), "the editor's contents aren't the folder's")
press(line(BAGS).up)
expect(names(id) == CLOCK .. " " .. BAGS .. " " .. GOLD and fe.Lines[2].name == BAGS, "« Monter » doesn't move it up")
press(line(CLOCK).down)
expect(names(id) == BAGS .. " " .. CLOCK .. " " .. GOLD, "« Descendre » doesn't move it down")
-- a member's menu: nothing of how it shows nor where it stands, its folder's (Ikar 2026-12-09: "The affichage, aller
-- a gaucge aller a droite and emplacement of an element inside a folder make no sense")
F.RunScript(line(CLOCK), "OnClick", "RightButton")
F.RunTimers()
expect(F.MenuItem(L.ITEM_RENAME) and not F.MenuItem(L.LOOK) and not F.MenuItem(L.GO_LEFT)
    and not F.MenuItem(L.GO_RIGHT) and not F.MenuItem(L.HUB_POSITION),
    "a member's menu says how it shows or where it stands, which its folder says")
press(line(GOLD).out)
local left = Hub.Side("left")
expect(names(id) == BAGS .. " " .. CLOCK and left[1].name == id and left[2].name == GOLD,
    "« Sortir du dossier » doesn't put it next to the folder")
press(line(CLOCK).remove)
expect(Hub.Entry(CLOCK).side == "hidden" and names(id) == BAGS, "a line's « Retirer » doesn't take it off the HUD")

-- « Ajouter… »: what can be made in it, then every element, ticked while in it; ticked, put in, last, shown again;
-- unticked, taken out
F.RunScript(fe.Add, "OnClick", "LeftButton")
local menu = F.lastMenu
local clock, bags = F.MenuItem(Hub.Label(CLOCK), menu), F.MenuItem(Hub.Label(BAGS), menu)
expect(F.MenuItem(L.SEPARATOR_ADD, menu) and F.MenuItem(L.NOTE_CREATE, menu) and clock and not clock.isSelected()
    and bags and bags.isSelected() and not F.MenuItem(Hub.Label(id), menu),
    "« Ajouter… » doesn't offer to make things in it, nor every element ticked while in it, or offers the folder itself")
-- (nothing copied: no « Coller », the line under what can be made still there)
expect(menu.items[4] and menu.items[4].kind == "divider",
    "« Ajouter… » has no line under what can be made, nothing copied")
if clock and bags then
    clock.choose()
    bags.choose()
end
F.RunTimers()
expect(names(id) == CLOCK and Hub.Side("left")[2].name == BAGS, "an element ticked in « Ajouter… » isn't put in, "
    .. "or one unticked isn't taken out: " .. names(id))
F.MenuItem(L.SEPARATOR_ADD, menu).choose()
F.RunTimers()
expect(#Hub.InFolder(id) == 2 and Hub.InFolder(id)[2].isSeparator and fe.Lines[2].name == Hub.InFolder(id)[2].name,
    "« Ajouter… »'s separator isn't put last, or the contents aren't drawn again")
-- a separator stands in a folder only: this one's on the bar, so it can't be taken out
expect(not fe.Lines[2].out:IsEnabled() and not Folders.TakeOut(id, fe.Lines[2].name) and #Hub.InFolder(id) == 2,
    "a separator can be taken out of a folder on the bar")
-- where new addons land: ticked, this one; unticked, none (other addons' buttons come in and go)
tick(fe.Default)
local landing = Folders.Default() == id and fe.Default:GetChecked()
tick(fe.Default)
expect(landing and Folders.Default() == nil, "« " .. L.FOLDER_DEFAULT .. " » isn't the folder's at once")

-- all of it one step: nothing to undo till it's shut; then one, putting all back; done again, all as made
expect(History.Count() == steps, "a change in the editor is a step of its own")
local made = state()
press(fe.Done)
expect(Editor.Current() == nil and History.Count() == steps + 1 and not Folders.IsOpen(id)
    and b:GetAttribute("kali-hover"), "« Fermer » doesn't make one step of it, or leaves the list open or held")
History.Undo()
F.RunTimers()
expect(same(state(), before) and Folders.Get(id).name == "Essai" and Hub.Entry(CLOCK).side == "folder",
    "the editor's step undone isn't the folder as it was")
History.Redo()
F.RunTimers()
expect(same(state(), made), "the editor's step done again isn't as it was done")

-- « Annuler »: all put back, no step; a list open before stays open
Folders.SetOpen(id, true)
F.RunTimers()
local now, count = state(), History.Count()
-- (open on hover, it's in the game's auto-hide; held by its editor, out of it)
local registered = F.autoHide[list] ~= nil
Editor.Open(id)
F.RunTimers()
expect(registered and F.autoHide[list] == nil, "a list held open by its editor stays in the game's auto-hide")
press(fe.Styles.icons)
tick(fe.IconOnly)
-- (what changes meanwhile by no action, the padlock, isn't the editor's: left as it is; the review of 2026-12-10)
local wasLocked = Hub.IsLocked()
Hub.SetLocked(not wasLocked)
F.RunTimers()
press(fe.Cancel)
expect(same(state(), now) and History.Count() == count and Editor.Current() == nil and Folders.IsOpen(id),
    "« Annuler » doesn't put all back, makes a step, or shuts a list open before")
expect(Hub.IsLocked() == not wasLocked and ns.db.options.slotsLocked == not wasLocked,
    "« Annuler » puts the padlock back, which no change of the editor's moved")
Hub.SetLocked(wasLocked)
F.RunTimers()

-- what's done meanwhile to anything else a step of its own, which « Annuler » leaves (the review of 2026-12-11: it put
-- them back, nothing to do again): a macro's commands saved in its editor, opened from its line's menu; a member
-- renamed; the rest of the bar arranged. Till it's shut, the bar's menu offers the editor's step to undo first, and
-- nothing to do again (it offered the step before it, and a redo that did nothing).
local macro = ns.Macros.Create({ name = "Commandes", text = "/wave" })
Hub.InsertIntoFolder(macro, id)
-- (no step kept before, none of them pushed out by the ten kept)
History.Clear()
History.Do("hide", GOLD, Hub.SetShown, GOLD, false)
History.Undo()
F.RunTimers()
local style = Folders.Setting(id, "style")
Editor.Open(id)
F.RunTimers()
count = History.Count()
local _, again = History.Next()
press(fe.Styles.names)
local undoing, redoing = History.Next()
expect(again and undoing == string.format(L.ACT_edit, Folders.Get(id).name) and redoing == nil,
    "while the editor has changed something, the bar's menu doesn't offer its step to undo, or offers to do one again: "
    .. tostring(undoing) .. ", " .. tostring(redoing))
F.RunScript(line(macro), "OnClick", "RightButton")
F.RunTimers()
local editing = F.MenuItem(L.MACRO_EDIT)
if editing then
    editing.choose()
end
F.RunTimers()
local med = ns.MacroEditor.Frame()
if med and med:IsShown() then
    F.Type(med.Text, "/dance")
    F.RunScript(med.Save, "OnClick", "LeftButton")
end
History.Do("rename", CLOCK, Hub.Rename, CLOCK, "Montre")
History.Do("hide", GOLD, Hub.SetShown, GOLD, false)
F.RunTimers()
press(fe.Cancel)
expect(Folders.Setting(id, "style") == style and ns.Macros.Get(macro).text == "/dance" and Hub.Label(CLOCK) == "Montre"
    and Hub.Entry(GOLD).side == "hidden" and History.Count() == count + 3,
    "« Annuler » puts back what was done meanwhile to anything but its folder, or makes no step of it: "
    .. tostring(ns.Macros.Get(macro).text) .. ", " .. (History.Count() - count))
History.Undo()
History.Undo()
History.Undo()
F.RunTimers()
expect(ns.Macros.Get(macro).text == "/wave" and Hub.Label(CLOCK) ~= "Montre" and Hub.Entry(GOLD).side ~= "hidden",
    "what was done meanwhile isn't undone as any step")
ns.Macros.Delete(macro)
F.RunTimers()
-- a macro made from « Ajouter… », its commands then saved: all of it the editor's, which « Annuler » takes away whole
-- (a step of its own for its commands, undone after, had made half a macro again)
Editor.Open(id)
F.RunTimers()
count = History.Count()
F.RunScript(fe.Add, "OnClick", "LeftButton")
local making = F.MenuItem(L.MACRO_CREATE, F.lastMenu)
if making then
    making.choose()
end
F.RunTimers()
local made = ns.MacroEditor.Current()
med = ns.MacroEditor.Frame()
if made and med then
    F.Type(med.Text, "/cheer")
    F.RunScript(med.Save, "OnClick", "LeftButton")
end
F.RunTimers()
local typed = made and ns.Macros.Get(made) and ns.Macros.Get(made).text == "/cheer" and History.Count() == count
press(fe.Cancel)
expect(typed and ns.db.macros[made] == nil and Hub.Saved(made) == nil and History.Count() == count,
    "a macro made in the editor, its commands then saved, isn't all of the editor's step, or « Annuler » leaves "
    .. "something of it")

-- an undo while it's open: what it changed so far undone, the editor showing it, its next changes a step again
Editor.Open(id)
F.RunTimers()
press(fe.Flows.horizontal)
History.Undo()
F.RunTimers()
expect(Folders.Setting(id, "flow") == "vertical" and fe.Flows.vertical.Picked:IsShown() and Editor.Current() == id,
    "an undo while the editor is open doesn't undo its changes, or it doesn't show it")
press(fe.Done)

-- many in it: as many lines as show, the wheel going down them
local more = {}
for _, e in ipairs(Hub.Entries()) do
    if #more < 8 and e.ours and e.side ~= "folder" and not Hub.IsFixed(e.name) and Folders.CanHold(id, e.name) then
        more[#more + 1] = e.name
    end
end
for _, name in ipairs(more) do
    Hub.InsertIntoFolder(name, id)
end
-- (its list shut, for the editor to open it)
Folders.SetOpen(id, false)
F.RunTimers()
Editor.Open(id)
F.RunTimers()
local held = #Hub.InFolder(id)
local top = fe.Lines[1].name
F.RunScript(fe.List, "OnMouseWheel", -1)
expect(held > #fe.Lines and fe.Thumb:IsShown() and fe.Lines[1].name == Hub.InFolder(id)[2].name and top ~= fe.Lines[1].name,
    "the editor's contents don't scroll: " .. held)

-- in a fight: greyed, but « Fermer »; shut then, the list it opened shut once the fight is over (the review of
-- 2026-12-11: it stayed open, the fight refusing it)
F.EnterCombat()
F.RunTimers()
local greyed = not fe.Styles.text:IsEnabled() and not fe.Name:IsEnabled() and not fe.Add:IsEnabled()
    and not fe.Cancel:IsEnabled() and not fe.Lines[1].out:IsEnabled() and not fe.Opening:IsEnabled()
style = Folders.Setting(id, "style")
press(fe.Styles.names)
expect(greyed and Folders.Setting(id, "style") == style and fe.Done:IsEnabled(), "the editor changes things in a fight")
press(fe.Done)
F.LeaveCombat()
F.RunTimers()
expect(Editor.Current() == nil and not Folders.IsOpen(id),
    "« Fermer » doesn't shut the editor in a fight, or the list it opened stays open after it")

-- a spell let go on its button, past its icon: an action of it, last in it (Ikar 2026-12-09: "We shoudl be able to drag
-- and drop a spell or item directly onto a folder"); in its open list, in it there
local function dropped(frame, ux, uy)
    local had = {}
    for _, a in ipairs(ns.Actions.List()) do
        had[a] = true
    end
    local k = UIParent:GetEffectiveScale()
    F.cursorX, F.cursorY = ux * k, uy * k
    F.cursor = { "spell", 12, "spell", 13262 }
    F.RunScript(frame, "OnReceiveDrag")
    F.RunTimers()
    for _, a in ipairs(ns.Actions.List()) do
        if not had[a] then
            return a
        end
    end
end
local spell = dropped(b, b.ux + 3 * Hub.IconSize(), b.uy)
local inside = Hub.InFolder(id)
expect(spell and inside[#inside].name == spell and F.cursor == nil,
    "a spell let go on a folder's button isn't an action last in it")
Folders.SetOpen(id, true)
F.RunTimers()
r = list.rect
local another = dropped(list, r.x0 + r.w / 2, r.y0 + r.h / 2)
local e = another and Hub.Entry(another)
expect(e and e.side == "folder" and e.folder == id, "a spell let go in a folder's open list isn't an action in it")
-- in « Ajouter… », the actions apart, not among the macros (the review of 2026-12-11); none in the bar's menu, where an
-- action, deleted, never hidden, has no box
local adding, barMenu = F.MenuDescription(), F.MenuDescription()
ns.HubMenus.AddTo(id, adding)
ns.HubMenus.Bar(nil, barMenu)
local acts, macs = F.MenuItem(L.CAT_actions, adding), F.MenuItem(L.CAT_macros, adding)
local actionLabel = spell and Hub.Label(spell)
expect(acts and actionLabel and F.MenuItem(actionLabel, acts) and not (macs and F.MenuItem(actionLabel, macs))
    and not F.MenuItem(L.CAT_actions, barMenu), "« Ajouter… » lists an action among the macros, or the bar's menu "
    .. "lists the actions")
-- (one made from the bar's menu, opened there, stays out of it, as it did: the review of 2026-12-10)
local fromMenu = ns.Macros.Create({ name = "Ici" })
ns.HubDrag.PlaceAt(fromMenu, r.x0 + r.w / 2, r.y0 + r.h / 2)
local placed = Hub.Saved(fromMenu)
expect(placed and placed.side ~= "folder", "a macro made from the bar's menu by a folder's open list goes in it")
ns.Macros.Delete(fromMenu)
Folders.SetOpen(id, false)
F.RunTimers()

-- a locked folder's: listed, greyed, how it opens alone
local stats = Folders.ByRole("stats")
Editor.Open(stats)
F.RunTimers()
expect(fe.Locked:IsShown() and fe.Opening:IsEnabled() and not fe.Name:IsEnabled() and not fe.Styles.icons:IsEnabled()
    and not fe.Add:IsEnabled() and fe.Lines[1]:IsShown() and not fe.Lines[1].remove:IsEnabled(),
    "a locked folder's editor lets more than how it opens change, or doesn't list it")
press(fe.Done)
expect(errors() == 0, "the folder's editor errs: " .. select(2, errors()))
