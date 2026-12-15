-- The slot hub's menus: an element's hub menu (its right-click: its own settings, then where it goes and how it shows),
-- the quick menu of what has no hub menu (a separator, the zone), the bar's own menu (the lock, Edit Mode, folders,
-- macros, and every element by category, shown or hidden), and the hint lines an element's tooltip ends with.
-- One right-click (Ikar 2026-11-17: "Let's focus on having a consistent right click", the Ctrl+right-click gone): the
-- padlock decides, as Edit Mode does. Shut, the HUD is used: a right-click is the element's own, ours its hub menu,
-- another addon's object or map button its addon's, untouched. Open, the HUD is arranged: a right-click on any
-- element opens its hub menu, nothing of the element's runs.
-- During a fight what would move, show or hide something on the bar or in a folder is greyed, its tooltip saying why
-- (Ikar 2026-11-16: "grey out any menu item that becomes unusable, in case the user tries to show, hide or move
-- anything during combat, with a clear tooltip"): the bar holds still then (UI/Hub/InfoBar.lua).
local _, ns = ...

local Menus = {}
ns.HubMenus = Menus

local Hub = ns.Hub
local L = ns.L

local ANGLES = {
    { 90, L.ANGLE_TOP }, { 45, L.ANGLE_TR }, { 0, L.ANGLE_RIGHT }, { 315, L.ANGLE_BR },
    { 270, L.ANGLE_BOTTOM }, { 225, L.ANGLE_BL }, { 180, L.ANGLE_LEFT }, { 135, L.ANGLE_TL },
}
local SHOW_MODES = { "always", "hover" }
-- (not the attributes' nor the reputations': each stands in its locked folder, whose box stands for it; the review of
-- 2026-11-26: a retired attribute, out of its folder, had been listed alone)
local CATEGORIES = { "folders", "macros", "actions", "world", "time", "character", "skills", "social", "group",
    "system", "minimap", "addons" }

-- Usable out of a fight only; the menu asks again while it's open (a function: Blizzard's menu polls it), so one open
-- as a fight starts greys too.
local function outOfCombat()
    return not ns.InCombat()
end

-- Why it's greyed: the game's own words, then ours.
local function combatTooltip(tooltip, desc)
    GameTooltip_SetTitle(tooltip, MenuUtil.GetElementText(desc))
    GameTooltip_AddErrorLine(tooltip, ns.G("ERR_NOT_IN_COMBAT", "Impossible de faire ceci tout en combattant."), true)
    GameTooltip_AddNormalLine(tooltip, L.COMBAT_HELD, true)
end

-- An entry held during a fight: greyed then, with its tooltip when the menu is opened in one.
function Menus.Hold(desc)
    desc:SetEnabled(outOfCombat)
    if ns.InCombat() then
        desc:SetTooltip(combatTooltip)
    end
    return desc
end

-- A line under an entry's text as the pointer is on it; out of a fight, Hold's in one. A function gives it as the
-- tooltip shows, none at all for nil.
function Menus.Tip(desc, line)
    desc:SetTooltip(function(tooltip, d)
        GameTooltip_SetTitle(tooltip, MenuUtil.GetElementText(d))
        local text = line
        if type(line) == "function" then
            text = line()
        end
        if text then
            GameTooltip_AddNormalLine(tooltip, text, true)
        end
    end)
    return desc
end

-- A `menu` list: { text, checked = bool or fn, radio, func, items = submenu, divider, title, held, tooltip,
-- disabled }, or a function giving one; held: greyed during a fight (Menus.Hold); tooltip: a line under its text as
-- the pointer is on it (or a function giving it); disabled: greyed always, a line saying something, its tooltip more;
-- or a function, greyed while it gives true. A box or a radio picked has the hub drawn again (a folder's settings).
function Menus.AddEntries(desc, entries)
    if type(entries) == "function" then
        entries = entries()
    end
    for _, e in ipairs(type(entries) == "table" and entries or {}) do
        local made
        if e.divider then
            desc:CreateDivider()
        elseif e.title then
            desc:CreateTitle(e.title)
        elseif e.items then
            made = desc:CreateButton(e.text)
            Menus.AddEntries(made, e.items)
        elseif e.checked ~= nil then
            local function isOn()
                if type(e.checked) == "function" then
                    return e.checked() and true or false
                end
                return e.checked and true or false
            end
            local function pick()
                if e.func then
                    ns.SafeCall(e.func)
                end
                -- the player's own choice (a clock by twelve hours, a folder's name alone): each item of the bar its
                -- own width again, as when he arranges it (UI/Hub/InfoBar.lua's places)
                ns.InfoBar.Forget()
                ns.InfoBar.Request()
            end
            if e.radio then
                made = desc:CreateRadio(e.text, isOn, ns.Guarded(pick))
            else
                made = desc:CreateCheckbox(e.text, isOn, ns.Guarded(pick))
            end
        else
            made = desc:CreateButton(e.text, function()
                if e.func then
                    ns.SafeCall(e.func)
                end
            end)
        end
        if made and e.tooltip then
            Menus.Tip(made, e.tooltip)
        end
        -- (greyed always wins over greyed in a fight alone: Hold would make it usable again out of one; greyed while a
        -- function says so, asked each time the menu is drawn, a box ticked keeping it open)
        if made and type(e.disabled) == "function" then
            made:SetEnabled(function()
                return not e.disabled() and (not e.held or outOfCombat())
            end)
            if e.held and ns.InCombat() then
                made:SetTooltip(combatTooltip)
            end
        elseif made and e.disabled then
            made:SetEnabled(false)
        elseif made and e.held then
            Menus.Hold(made)
        end
    end
end

-- What a menu's entry does is run under the handlers' guard (ns.Guarded), as a frame's scripts: an error there went
-- to the game alone, and the addon's log and report never had it (the review of 2026-11-18).
local function lockBox(root)
    Menus.Hold(root:CreateCheckbox(L.SLOTS_LOCKED, Hub.IsLocked, ns.Guarded(function()
        Hub.SetLocked(not Hub.IsLocked())
    end)))
end

-- `fn(...)` as one action of the player's, undone from the bar's menu (UI/Hub/History.lua): a menu's func.
local function act(kind, name, fn, ...)
    local args = { n = select("#", ...), ... }
    return ns.Guarded(function()
        ns.History.Do(kind, name, fn, unpack(args, 1, args.n))
    end)
end

-- The hub menu of one element, the same for all but a separator (ours, an addon's, a Blizzard widget, a map button, a
-- folder, a macro, a note, a copy): its own settings first (what it does: a folder's list, a macro's text, the gold's
-- copper), then how it shows (lookEntries), going left or right, the folder it goes into (or a new one), its angle on
-- the ring, whether it shows always or on hover round the map; back as it comes for one KaLi HUD brings
-- (UI/Hub/Seeds.lua), back to its default place for any other; a map button can be left to its addon; then how it
-- leaves the HUD (removal). What changes it is one action each, undone from the bar's menu.
-- How it shows, the same for every element but a separator (Ikar 2026-12-02: "All shoudl have the same exact basic
-- functionality ... User shoudl not have to care what category an element is to understand what they can or cannot do
-- with it"): « Affichage », its name shown, its icon shown ("So 2 checkbos, show name, show icon"; Hub.Shows), its
-- value shown (Ikar 2026-12-07: "some like the professions may be used just with the icon"), then « Renommer… » and
-- « Changer l'icône… », none for an action. Greyed where they can't change, the tooltip saying why: another's frame,
-- a locked folder's (Hub.Unchangeable); the icon's box with no icon yet; the value's with no value (a folder, a macro,
-- a launcher); the box that would leave it showing nothing.
-- Each one action, undone from the bar's menu. The boxes' grey is asked again each time the menu is drawn: a box
-- ticked keeps the menu open, and one unticked can leave another the last it shows (it had stayed usable, and
-- unticked, the element then showing nothing but for Hub.Shows' fallback).
local function lookEntries(name)
    local e = Hub.Entry(name)
    local obj = e and e.obj or {}
    local why = Hub.Unchangeable(name)
    -- what of it shows, by its box
    local function showing(which)
        local n, i, v = Hub.Shows(name)
        return ({ name = n, icon = i, value = v })[which], n, i, v
    end
    -- why a box can't be clicked now, nil where it can
    local function cannot(which)
        if why then
            return why
        elseif which == "icon" and not (Hub.ChosenIcon(name) ~= nil or type(obj.atlas) == "string" or obj.icon ~= nil) then
            return L.LOOK_NO_ICON_TIP
        elseif which == "value" and (Hub.Value(obj) == nil or e and (e.isFolder or e.isMacro)) then
            return L.LOOK_NO_VALUE_TIP
        end
        -- (what it shows alone can't be hidden)
        local shown, n, i, v = showing(which)
        if shown and not ((which ~= "name" and n) or (which ~= "icon" and i) or (which ~= "value" and v)) then
            return L.LOOK_LAST_TIP
        end
    end
    local function box(text, which)
        return { text = text, held = true,
            disabled = function()
                return cannot(which) ~= nil
            end,
            tooltip = function()
                return cannot(which)
            end,
            checked = function()
                return (showing(which))
            end,
            func = function()
                ns.History.Do("edit", name, Hub.SetShows, name, which, not showing(which))
            end }
    end
    local entries = {}
    -- in a folder, its list shows it as the folder says (UI/Hub/FolderEditor.lua; Ikar 2026-12-09: "The affichage ...
    -- of an element inside a folder make no sense")
    if not (e and e.side == "folder") then
        entries[1] = { text = L.LOOK, held = true, items = {
            box(L.LOOK_NAME, "name"),
            box(L.LOOK_ICON, "icon"),
            box(L.LOOK_VALUE, "value"),
        } }
    end
    -- an action's name and icon the game's (Ikar 2026-12-09: "no change icon or rename on them")
    if not (e and e.isAction) then
        entries[#entries + 1] = { text = L.ITEM_RENAME, held = true, disabled = why ~= nil, tooltip = why,
            func = function()
                Hub.AskName(name)
            end }
        entries[#entries + 1] = { text = L.ITEM_ICON, held = true, disabled = why ~= nil, tooltip = why,
            func = function()
                Hub.PickIcon(name)
            end }
    end
    return entries
end

-- How it leaves the HUD, the same entry for all, its word saying what happens: what the player made is deleted, asked
-- first (a folder, a macro, a note; a copy); what KaLi HUD or another addon gives is taken off, the bar's menu bringing
-- it back (« Retirer »: the review of 2026-11-20), KaLi HUD's own folders too (Ikar 2026-11-20: "built in folder, when
-- deleted, shoudl only be deselected"). None for the zone, which stays; nor for one already hidden.
local function removal(name, e)
    if e.isCopy then
        return { text = L.COPY_DELETE, held = true, func = act("delete", name, Hub.DeleteCopy, name) }
    elseif e.isFolder then
        if ns.Seeds.IsLockedFolder(name) or ns.Seeds.FolderSpec(name) ~= nil then
            return { text = L.ITEM_REMOVE, held = true, tooltip = L.DELETE_HIDES_TIP, func = function()
                ns.Folders.SetOpen(name, false)
                ns.History.Do("hide", name, Hub.SetShown, name, false)
            end }
        end
        return { text = L.FOLDER_DELETE, held = true, func = function()
            ns.Folders.AskDelete(name)
        end }
    elseif e.isMacro then
        -- (a note says it's a note: Ikar 2026-12-02, "why a note type is marked "macro" ?")
        local m = ns.Macros.Get(name)
        return { text = m and m.note and L.NOTE_DELETE or L.MACRO_DELETE, held = true, func = function()
            ns.Macros.AskDelete(name)
        end }
    elseif e.isAction then
        -- (none asked: it holds nothing of the player's but its place, and comes back from the undo)
        return { text = L.ACTION_DELETE, held = true, func = act("delete", name, ns.Actions.Delete, name) }
    elseif e.side ~= "hidden" and not Hub.IsFixed(name) then
        return { text = L.ITEM_REMOVE, held = true, tooltip = L.DELETE_HIDES_TIP,
            func = act("hide", name, Hub.SetShown, name, false) }
    end
end

-- (a folder's editor's rows take it too, UI/Hub/FolderEditor.lua)
Menus.Removal = removal

function Menus.Element(name, root)
    local entry = Hub.Entry(name)
    if not entry then
        return
    end
    local obj = entry.obj or {}
    root:CreateTitle(Hub.Label(name, obj))
    -- In a locked folder (UI/Hub/Seeds.lua), nothing of it changes nor moves (Ikar 2026-11-23: "No edit, no reset"):
    -- its own entries alone (one of ours, how it reads; a macro, copying it), how it shows greyed saying so, then that
    -- a drag takes a copy out.
    if ns.Seeds.InLockedFolder(name) then
        if obj.menu and not entry.isSeparator then
            Menus.AddEntries(root, obj.menu)
            root:CreateDivider()
        end
        if not entry.isSeparator then
            Menus.AddEntries(root, lookEntries(name))
            root:CreateDivider()
        end
        Menus.AddEntries(root, { { text = L.FOLDER_LOCKED_DRAG, disabled = true, tooltip = L.FOLDER_LOCKED_TIP } })
        root:CreateDivider()
        lockBox(root)
        return
    end
    if obj.menu then
        Menus.AddEntries(root, obj.menu)
        root:CreateDivider()
    end
    if not entry.isSeparator then
        Menus.AddEntries(root, lookEntries(name))
    end
    -- the zone stays where it stands, shown (Hub.IsFixed): nothing of its place; nor one in a folder, moved in it from
    -- the folder's editor, or dragged (Ikar 2026-12-09: "aller a gauche aller a droite and emplacement of an element
    -- inside a folder make no sense")
    local fixed = Hub.IsFixed(name)
    local inFolder = entry.side == "folder"
    if entry.side ~= "hidden" and not fixed and not inFolder then
        Menus.Hold(root:CreateButton(L.GO_LEFT, act("move", name, Hub.Step, name, -1)))
        Menus.Hold(root:CreateButton(L.GO_RIGHT, act("move", name, Hub.Step, name, 1)))
    end
    -- Where it goes from its menu: into a folder, any but itself and those it holds, or a new one. The bar's sides, the
    -- map's pockets and ring and « Masqué » were listed here too (Ikar 2026-11-17: "remove all the send to, except
    -- folders. They are noisy options"): its place on the bar or round the map is the drag's, the padlock open, and
    -- « Retirer », below, takes it off the HUD.
    local placeSub = not (fixed or inFolder) and Menus.Hold(root:CreateButton(L.HUB_POSITION)) or nil
    if placeSub then
        for _, id in ipairs(ns.Folders.List()) do
            if ns.Folders.CanHold(id, name) then
                placeSub:CreateRadio(string.format(L.SIDE_folder, ns.Folders.Get(id).name), function()
                    local cur = Hub.Entry(name)
                    return cur and cur.side == "folder" and cur.folder == id
                end, ns.Guarded(function()
                    ns.History.Do("move", name, Hub.InsertIntoFolder, name, id)
                    -- gone from under the pointer: lit where it went, its folder's button when its list is shut
                    ns.InfoBar.Flash(name)
                end))
            end
        end
        placeSub:CreateButton(L.FOLDER_CREATE, ns.Guarded(function()
            Hub.NewFolder(name)
        end))
    end
    if entry.side == "ring" then
        local angleSub = Menus.Hold(root:CreateButton(L.HUB_ANGLE))
        for _, preset in ipairs(ANGLES) do
            local deg = preset[1]
            angleSub:CreateRadio(string.format("%s (%d°)", preset[2], deg), function()
                local cur = Hub.Entry(name)
                return cur and math.abs(((cur.angle - deg + 180) % 360) - 180) <= 12
            end, act("move", name, Hub.Save, name, { angle = deg }))
        end
    end
    if Hub.ROUND[entry.side] then
        local visSub = Menus.Hold(root:CreateButton(L.HUB_VISIBILITY))
        for _, mode in ipairs(SHOW_MODES) do
            visSub:CreateRadio(mode == "always" and L.SHOW_ALWAYS or L.SHOW_HOVER, function()
                local cur = Hub.Entry(name)
                return cur and cur.show == mode
            end, ns.Guarded(function()
                Hub.Save(name, { show = mode })
            end))
        end
    end
    if Hub.IsOurs(name) then
        -- asked first (ns.Ask), the question saying what comes back, as its tooltip
        Menus.Hold(Menus.Tip(root:CreateButton(ns.G("RESET", "Réinitialiser"), ns.Guarded(function()
            ns.Ask(string.format(L.RESET_ASK, Hub.Label(name, obj), L.ITEM_RESET_TIP),
                act("reset", name, ns.Seeds.ResetItem, name))
        end)), L.ITEM_RESET_TIP))
    elseif placeSub and Hub.Saved(name) ~= nil and not ns.Seeds.IsBundled(name) and not entry.isCopy then
        placeSub:CreateDivider()
        placeSub:CreateButton(ns.G("RESET", "Réinitialiser"), act("move", name, Hub.Reset, name))
    end
    if entry.foreign then
        Menus.Hold(root:CreateButton(L.BUTTON_LEAVE, ns.Guarded(function()
            ns.Collect.Leave(name)
        end)))
    end
    local leave = removal(name, entry)
    if leave then
        Menus.AddEntries(root, { leave })
    end
    root:CreateDivider()
    lockBox(root)
end

function Menus.OpenElement(owner, name)
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(owner, ns.Guarded(function(_, root)
        Menus.Element(name, root)
    end))
end

-- The quick menu of what has no hub menu, its own entries alone: a separator's.
function Menus.OpenQuick(owner, name, obj)
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(owner, ns.Guarded(function(_, root)
        root:CreateTitle(Hub.Label(name, obj))
        Menus.AddEntries(root, obj.menu)
    end))
end

-- Whether an element's right-click is another addon's: its LibDataBroker object (its OnClick takes the right button, as
-- Titan Panel passes it) or its map button (its own frame's scripts). Blizzard's widgets have none of their own: the
-- tracking button and the addon compartment take the left button alone, the calendar's right does what its left does
-- (GameTimeFrameMixin:OnClick), the mail and the day/night ring take no click. Nor has another addon's object with no
-- click at all, a plain readout: its right-click did nothing while shut, its hub menu out of reach (the review of
-- 2026-11-17), so it opens the hub menu as ours do.
function Menus.Theirs(e)
    if e.foreign then
        return true
    elseif e.ours or e.native or e.isFolder or e.isMacro or e.isAction or e.isSeparator then
        return false
    end
    return type(e.obj) == "table" and type(e.obj.OnClick) == "function"
end

-- Whether a right-click on an element opens its hub menu: open, every element's but a separator's (its own menu);
-- shut, every one whose right-click isn't another addon's nor a macro's own (its right-click's commands,
-- UI/Hub/Macros.lua).
function Menus.RightIsHub(name)
    local e = Hub.Entry(name)
    if not e or e.isSeparator then
        return false
    end
    local own = Menus.Theirs(e) or e.isMacro and ns.Macros.RightClick(name) ~= nil
    return not Hub.IsLocked() or not own
end

-- What kind of element it is, in the player's language (Ikar 2026-11-17: "add a type field, can you propose names
-- for each?"): ours an information; another addon's object its launcher or its information (LibDataBroker's own two
-- kinds), its map button; Blizzard's widget; a folder, a macro, a note, an action, a separator. None says
-- « (KaLi HUD) », those KaLi HUD brought neither (Ikar 2026-11-17: "remove the (kali hud) from type"). Nil for no
-- element.
local function kindOf(name, e)
    if e.isCopy then
        return L.TYPE_COPY
    elseif e.ours then
        return L.TYPE_OURS
    elseif e.isFolder then
        -- (Ikar 2026-11-23: "The type shoudl be also "locked folder"")
        return ns.Seeds.IsLockedFolder(name) and L.TYPE_LOCKED_FOLDER or L.TYPE_FOLDER
    elseif e.isMacro then
        local m = ns.Macros.Get(name)
        return m and m.note and L.TYPE_NOTE or L.TYPE_MACRO
    elseif e.isAction then
        return ns.Actions.Type(name)
    elseif e.isSeparator then
        return L.TYPE_SEPARATOR
    elseif e.native then
        return L.TYPE_NATIVE
    elseif e.foreign then
        return L.TYPE_MAP_BUTTON
    end
    return type(e.obj) == "table" and e.obj.type == "launcher" and L.TYPE_LAUNCHER or L.TYPE_ADDON_INFO
end
-- What stands in a locked folder, made again at each login and never changed, says so, whatever it is, as a locked
-- folder does (Ikar 2026-12-07: "the macro is not written locked macro, just macro, which is missleading"; "it shoudl
-- be the same for everything in a locked folder"; "Type : Macro verrouillée"): each kind a locked folder holds, its
-- word. Its copy dragged out of it is the player's, its own kind.
local LOCKED = { TYPE_OURS = "TYPE_LOCKED_OURS", TYPE_MACRO = "TYPE_LOCKED_MACRO", TYPE_NOTE = "TYPE_LOCKED_NOTE",
    TYPE_SEPARATOR = "TYPE_LOCKED_SEPARATOR", TYPE_FOLDER = "TYPE_LOCKED_FOLDER" }
function Menus.TypeOf(name)
    local e = name and Hub.Entry(name)
    if not e then
        return nil
    end
    local kind = kindOf(name, e)
    if ns.Seeds.InLockedFolder(name) then
        for plain, locked in pairs(LOCKED) do
            if kind == L[plain] then
                return L[locked]
            end
        end
    end
    return kind
end

-- The drag's hint, the slots unlocked: out of a locked folder, it makes a copy, the player's to change; an action goes
-- onto an action bar too (UI/Hub/Actions.lua).
function Menus.DragHint(name)
    if ns.InCombat() then
        return L.HINT_DRAG_COMBAT
    end
    return ns.Seeds.InLockedFolder(name) and L.HINT_DRAG_COPY or ns.Actions.IsAction(name) and L.HINT_DRAG_ACTION
        or L.HINT_DRAG_SLOT
end

-- Its type's line (TypeOf), muted, the tooltip's last (Ikar 2026-11-17: "make type last").
function Menus.AddType(tooltip, name)
    local kind = Menus.TypeOf(name)
    if kind then
        tooltip:AddLine(string.format(L.TYPE_LINE, kind), 0.6, 0.6, 0.6, true)
    end
end

-- The lines under an element's tooltip (ours, another addon's, a Blizzard widget's): what its right-click opens when
-- it's the hub menu, but on one of ours whose tooltip names its right-click itself (its icon, « options »: those with a
-- menu of their own, which comes first in it); while open, that it drags, after the fight during one; its type last.
-- Its own hints come last in its own tooltip, its left button's before its right's, so the buttons' hints follow one
-- another, left then right, in every tooltip (Ikar 2026-11-17: "make sure bouttons always come one after another,
-- same order, left then right").
function Menus.AddHints(tooltip, name)
    local e = name and Hub.Entry(name)
    if e and Menus.RightIsHub(name) and not (e.ours and type(e.obj) == "table" and e.obj.menu) then
        tooltip:AddLine(L.HINT_HUB_MENU, 0.5, 0.5, 0.5, true)
    end
    if not Hub.IsLocked() then
        tooltip:AddLine(Menus.DragHint(name), 0.5, 0.5, 0.5, true)
    end
    Menus.AddType(tooltip, name)
end

-- (an action, as a macro, is deleted, never hidden: both left out of the bar's menu, shownEntries; listed apart in a
-- folder's « Ajouter… », where it had been among the macros: the review of 2026-12-11)
local function categoryOf(entry)
    if entry.isFolder then
        return "folders"
    elseif entry.isMacro then
        return "macros"
    elseif entry.isAction then
        return "actions"
    elseif entry.native then
        return "minimap"
    end
    return entry.ours and entry.obj.category or "addons"
end

local function byLabel(a, b)
    return ns.TextLess(a.label, b.label)
end

-- Undo and redo, each saying what (UI/Hub/History.lua): greyed with none, and during a fight.
local function historyEntries(root)
    local undo, redo = ns.History.Next()
    local u = Menus.Hold(root:CreateButton(undo and string.format(L.UNDO_WHAT, undo) or L.UNDO, ns.Guarded(function()
        ns.History.Undo()
    end)))
    local r = Menus.Hold(root:CreateButton(redo and string.format(L.REDO_WHAT, redo) or L.REDO, ns.Guarded(function()
        ns.History.Redo()
    end)))
    if not undo then
        u:SetEnabled(false)
    end
    if not redo then
        r:SetEnabled(false)
    end
end

-- The bar's own menu (right-click on empty bar space or on the padlock): undo and redo, the lock, Edit Mode, a new
-- folder, one from a text, a new macro, the one copied pasted, the map buttons left to their addons, then every
-- element by category, ticked while shown (hidden or shown again, one action each); where each goes is in its own
-- menu. A folder, a macro or a note made from it goes where it was opened (UI/Hub/Drag.lua's PlaceAt).
-- The bar's menu: what it shows first, by category, its main use; then the padlock, Edit Mode and what can be made
-- there; undo and redo last, greyed while there is none (the review of 2026-11-20: they opened it, greyed, above all).
local shownEntries, shownBox
function Menus.Bar(_, root)
    local at = { ns.HubDrag.CursorUI() }
    root:CreateTitle(L.BAR_TITLE)
    shownEntries(root)
    root:CreateDivider()
    lockBox(root)
    Menus.Hold(root:CreateButton(ns.G("HUD_EDIT_MODE_MENU", "Mode Édition"), function()
        ns.SafeCall(ns.EditFrame.OpenEditMode)
    end))
    Menus.Hold(root:CreateButton(L.FOLDER_CREATE, ns.Guarded(function()
        Hub.NewFolder(nil, at)
    end)))
    -- a folder from a text a folder's « Exporter… » wrote (UI/Hub/FolderShare.lua; Ikar 2026-12-10: "right click, next
    -- to create new folder, import new folder")
    Menus.Hold(Menus.Tip(root:CreateButton(L.FOLDER_IMPORT, ns.Guarded(function()
        ns.FolderShare.AskImport(at)
    end)), L.FOLDER_IMPORT_TIP))
    Menus.Hold(root:CreateButton(L.MACRO_CREATE, ns.Guarded(function()
        ns.Macros.New(nil, nil, nil, at)
    end)))
    Menus.Hold(root:CreateButton(L.NOTE_CREATE, ns.Guarded(function()
        ns.Macros.New(nil, nil, true, at)
    end)))
    local paste = ns.Macros.PasteEntry()
    if paste then
        Menus.Hold(root:CreateButton(paste.text, ns.Guarded(paste.func)))
    end
    local left = {}
    for button in pairs(ns.db.buttonsLeft) do
        left[#left + 1] = button
    end
    if #left > 0 then
        table.sort(left, ns.TextLess)
        local sub = Menus.Hold(root:CreateButton(L.BUTTONS_LEFT))
        for _, button in ipairs(left) do
            sub:CreateButton(string.format(L.TAKE_BACK, button), ns.Guarded(function()
                ns.Collect.TakeBack(button)
            end))
        end
    end
    -- The options and a bug report, as KaLi Quest's gear's menu has them (Ikar 2026-11-24: "KaLi hud need an option
    -- and report bug in the right click menu, like the kali quests"); in a fight the options page says it can't open
    root:CreateDivider()
    Menus.Hold(root:CreateButton(ns.G("OPTIONS", "Options"), function()
        ns.SafeCall(ns.Options.Open)
    end))
    Menus.Hold(root:CreateButton(L.REPORT_TITLE, function()
        ns.SafeCall(ns.Report.Open)
    end))
    root:CreateDivider()
    historyEntries(root)
end

-- Each category's elements, a box each: shown or taken off the HUD, one action each.
function shownEntries(root)
    local groups = {}
    for _, entry in ipairs(Hub.Entries()) do
        -- (not a copy, deleted from its own menu, nor what a locked folder holds, its folder's box standing for it)
        local locked = ns.Seeds.InLockedFolder(entry.name) or entry.ours and ns.Seeds.HomeLocked(entry.obj)
        if not Hub.IsFixed(entry.name) and not entry.isSeparator and not entry.isCopy and not locked then
            local cat = categoryOf(entry)
            groups[cat] = groups[cat] or {}
            table.insert(groups[cat], { name = entry.name, label = Hub.Label(entry.name, entry.obj) })
        end
    end
    -- the macros left out (Ikar 2026-11-20: "the emote huge list when you right click on the bar. The whole emote
    -- category shoudl go, keep only the folder"): one is deleted, never hidden, so its tick did nothing a folder's
    -- doesn't; « Emote » stays among the folders
    -- « Add-ons » or « Suite » gone (renamed, it is the player's), unticked among the folders, by name: ticked, made
    -- again as made (Ikar 2026-11-20: "and I still don't see how to bring back my emote folder")
    for _, gone in ipairs(ns.Seeds.Missing()) do
        groups.folders = groups.folders or {}
        table.insert(groups.folders, { label = gone.name, role = gone.role })
    end
    for _, cat in ipairs(CATEGORIES) do
        local list = cat ~= "macros" and cat ~= "actions" and groups[cat]
        if list then
            table.sort(list, byLabel)
            local sub = root:CreateButton(L["CAT_" .. cat])
            for _, item in ipairs(list) do
                if item.role then
                    Menus.Hold(sub:CreateCheckbox(item.label, function()
                        return false
                    end, ns.Guarded(function()
                        local id = ns.History.Do("create", nil, ns.Seeds.Restore, item.role)
                        if id then
                            ns.InfoBar.Flash(id)
                        end
                    end)))
                else
                    shownBox(sub, item)
                end
            end
        end
    end
end

-- An element's box in the bar's menu: shown, or taken off the HUD. Its two functions every box's, its element its data
-- (the game's menu passes it to both: Blizzard_Menu's Menu.lua), none made at each opening (the profile of
-- 2026-11-27: four a box, sixty boxes).
function Menus.IsShown(name)
    local cur = Hub.Entry(name)
    return cur ~= nil and cur.side ~= "hidden"
end
Menus.ToggleShown = ns.Guarded(function(name)
    local cur = Hub.Entry(name)
    local show = cur ~= nil and cur.side == "hidden"
    ns.History.Do(show and "show" or "hide", name, Hub.SetShown, name, show)
    -- shown again where it was, often in a shut folder: lit there, so it's seen to have come
    if show then
        ns.InfoBar.Flash(name)
    end
end)
function shownBox(sub, item)
    Menus.Hold(sub:CreateCheckbox(item.label, Menus.IsShown, Menus.ToggleShown, item.name))
end
-- the menu's own making, as what its entries do
Menus.Bar = ns.Guarded(Menus.Bar)

-- A folder's « Ajouter… » (its editor, UI/Hub/FolderEditor.lua; Ikar 2026-12-09: "go for contenu and ajouter"): what
-- can be made in it first, last in it (a separator, a macro, a note, the macro copied); then every element by
-- category, ticked while it stands in it: ticked, put in it, last, shown again if it was off the HUD; unticked, taken
-- out, next to it. A box keeps the menu open, for the next. Not what can't go in it (itself, a folder holding it), nor
-- the zone, a separator (its folder's), what a locked folder holds; the macros and the actions too, as any element.
-- Each one action, part of the editor's (UI/Hub/History.lua's Begin). Greyed during a fight.
local function inFolder(name, id)
    local e = Hub.Entry(name)
    return e ~= nil and e.side == "folder" and e.folder == id
end
function Menus.AddTo(id, root)
    local made = {
        { text = L.SEPARATOR_ADD, held = true, func = function()
            ns.Separators.Create(id)
        end },
        { text = L.MACRO_CREATE, held = true, func = function()
            ns.Macros.New(id)
        end },
        { text = L.NOTE_CREATE, held = true, func = function()
            ns.Macros.New(id, nil, true)
        end },
    }
    -- (« Coller » only with something copied: no hole in the list, where the line under it was lost)
    made[#made + 1] = ns.Macros.PasteEntry(id)
    made[#made + 1] = { divider = true }
    Menus.AddEntries(root, made)
    local groups = {}
    for _, entry in ipairs(Hub.Entries()) do
        local locked = ns.Seeds.InLockedFolder(entry.name) or entry.ours and ns.Seeds.HomeLocked(entry.obj)
        if ns.Folders.CanHold(id, entry.name) and not Hub.IsFixed(entry.name) and not entry.isSeparator
            and not locked then
            local cat = categoryOf(entry)
            groups[cat] = groups[cat] or {}
            table.insert(groups[cat], { name = entry.name, label = Hub.Label(entry.name, entry.obj) })
        end
    end
    for _, cat in ipairs(CATEGORIES) do
        local list = groups[cat]
        if list then
            table.sort(list, byLabel)
            local sub = root:CreateButton(L["CAT_" .. cat])
            for _, item in ipairs(list) do
                Menus.Hold(sub:CreateCheckbox(item.label, function()
                    return inFolder(item.name, id)
                end, ns.Guarded(function()
                    if inFolder(item.name, id) then
                        ns.History.Do("move", item.name, ns.Folders.TakeOut, id, item.name)
                    else
                        ns.History.Do("move", item.name, Hub.InsertIntoFolder, item.name, id)
                    end
                end)))
            end
        end
    end
end
Menus.AddTo = ns.Guarded(Menus.AddTo)
