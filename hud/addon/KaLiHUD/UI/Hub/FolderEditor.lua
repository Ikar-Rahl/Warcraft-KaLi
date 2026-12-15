-- A folder's editor (Ikar 2026-12-09: "the folders, configuring them rigth now is a pain, each modification close the
-- menu, you have to reopen the folder to see the effct, maybe let's have a small setting menu that open next to the
-- folder and allow us to tweak it ? Edit folder basically ... I want to make it much more interesting to use"). Opened
-- from its menu's « Modifier… » (UI/Hub/Folders.lua's Menu), beside the folder away from where its list opens, the
-- list held open (Folders' held) so each change is seen as it's made: made at once, no « Sauver » ("live changes"),
-- all of them one step to undo (UI/Hub/History.lua's Begin), what's done meanwhile to anything else a step of its own
-- (ofFolder). « Annuler » puts back all that changed in the folder since it opened; « Fermer », its X or Escape keep
-- it. Held by its ground, it moves.
-- From the top: the folder's icon (a click opens the library beside it) and its name, typed; « Icône seule »; what its
-- list shows (three pictures: icons alone, with their text, text alone), its members' values shown or not (Ikar
-- 2026-12-09: "value may be shown or not in a folder"), aligned, those that say nothing in grey; the way its lines run;
-- as many to a line, a slider; how it opens; where new addons land, where what doesn't fit on the bar goes. Which way
-- it opens isn't one (Ikar 2026-12-09: "s'ouvre vers is useless, not an option"): every list opens up and to the
-- right (Folders.Place). Then « Contenu »: what it holds in its order,
-- each moved up or down, taken out next to the folder, or taken off the HUD as its menu does (deleted, asked first,
-- for what the player made); a click lights it in the list, a right-click opens its menu. « Ajouter… » makes something
-- in it or puts any element in (UI/Hub/Menus.lua's AddTo; "go for contenu and ajouter").
-- A locked folder's (UI/Hub/Seeds.lua): its contents listed, all greyed but how it opens (Ikar 2026-11-23: "No edit,
-- no reset"; 2026-11-25: "users shoudl be able to set opening behaviour, even on locked folders"). During a fight it
-- opens to read, all greyed as the menus grey what moves the bar, but « Fermer ».
local _, ns = ...

local Editor = {}
ns.FolderEditor = Editor

local L = ns.L
local Hub, Folders, Buttons = ns.Hub, ns.Folders, ns.HubButtons
local max, min = math.max, math.min

local NAME = "KaLiHUDFolderEditor"
-- Its width; inside its edge; the icon's cell; between rows; a choice's button; a box; the slider's width; the
-- dropdown's.
local W, PAD, ICON, GAP, CHOICE_W, CHOICE_H, CHECK, SLIDER_W, DROP_W = 300, 12, 36, 6, 30, 22, 22, 128, 160
-- The contents: lines shown at once, each this tall, its tools this wide.
local LINES, LINE_H, TOOL = 6, 20, 16
local NAME_LETTERS = 40
local GROUND, HOVER, PICKED = { 1, 1, 1, 0.06 }, { 1, 1, 1, 0.12 }, { 0.79, 0.64, 0.35, 0.45 }
local INK = { 0.9, 0.9, 0.9, 0.9 }
local GREY = { 0.5, 0.5, 0.5 }
-- The game's forward arrow, turned (counter-clockwise from pointing right): the way the lines run.
local ARROW = "common-icon-forwardarrow"
local TURN = { horizontal = 0, vertical = -math.pi / 2 }
-- A line's tools, right to left.
local TOOLS = { "remove", "out", "down", "up" }
local TOOL_ATLAS = { up = "minimal-scrollbar-small-arrow-top", down = "minimal-scrollbar-small-arrow-bottom",
    out = "common-icon-undo", remove = "common-icon-redx" }
-- The folders' own icon, offered back while it wears another (as Folders.PickIcon).
local FOLDER_ICON = ns.ICONS[1][1]

local frame
-- The folder open; whether it and those it stands in were open before (shut again on closing).
local id, wasOpen
-- The lists it opened, to shut as it's shut; shut during a fight, which keeps them as they are (Folders.SetOpen),
-- once it's over (shutLists: they stayed open, the review of 2026-12-11).
local toShut = {}
-- The first of its contents shown; whether it's to be placed once its list is laid out; « Annuler » pressed; the
-- slider set by the code.
local first, placing, reverting, syncing = 1, false, false, false

local guarded = ns.Guarded

local function locked()
    return id ~= nil and ns.Seeds.IsLockedFolder(id)
end

-- Whether what it shows may change now: not during a fight, when the bar holds still (as the menus' held entries).
local function free()
    return not ns.InCombat()
end

local function label(text, template, parent)
    local fs = (parent or frame):CreateFontString(nil, "OVERLAY", template or "GameFontNormalSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    fs:SetText(text)
    local c = ns.IconPicker.LABEL
    fs:SetTextColor(c[1], c[2], c[3])
    return fs
end

-- Its tooltip: a title and a line (each a value or a function giving it); greyed by a fight, the game's words why.
local function tip(region, title, text)
    region:SetMotionScriptsWhileDisabled(true)
    region:SetScript("OnEnter", guarded(function(self)
        local head = type(title) == "function" and title() or title
        if not head then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(head, 1, 1, 1)
        local more = type(text) == "function" and text() or text
        if more then
            GameTooltip:AddLine(more, nil, nil, nil, true)
        end
        if self.IsEnabled and not self:IsEnabled() and ns.InCombat() then
            local why = ns.G("ERR_NOT_IN_COMBAT", "Impossible de faire ceci tout en combattant.")
            GameTooltip_AddErrorLine(GameTooltip, why, true)
        end
        GameTooltip:Show()
    end))
    region:SetScript("OnLeave", guarded(function(self)
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end))
end

-- A button standing for one choice among a few: lit gold while it's the one, dimmed while it can't be clicked.
local function choice(w, h, parent)
    local b = CreateFrame("Button", nil, parent or frame)
    b:SetSize(w, h)
    b.Ground = b:CreateTexture(nil, "BACKGROUND")
    b.Ground:SetAllPoints()
    b.Ground:SetColorTexture(GROUND[1], GROUND[2], GROUND[3], GROUND[4])
    b.Picked = b:CreateTexture(nil, "BORDER")
    b.Picked:SetAllPoints()
    b.Picked:SetColorTexture(PICKED[1], PICKED[2], PICKED[3], PICKED[4])
    b.Picked:Hide()
    local lit = b:CreateTexture(nil, "HIGHLIGHT")
    lit:SetAllPoints()
    lit:SetColorTexture(HOVER[1], HOVER[2], HOVER[3], HOVER[4])
    b:RegisterForClicks("LeftButtonUp")
    return b
end

local function arrow(b, way)
    b.Art = b:CreateTexture(nil, "ARTWORK")
    b.Art:SetAtlas(ARROW)
    b.Art:SetSize(14, 14)
    b.Art:SetPoint("CENTER")
    b.Art:SetRotation(TURN[way])
end

-- A list's look drawn small: icons in a grid, icons with a line of text, lines of text.
local function picture(b, style)
    local function bit(x, y, w, h)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(INK[1], INK[2], INK[3], INK[4])
        t:SetSize(w, h)
        t:SetPoint("TOPLEFT", b, "CENTER", x - 9, 6 - y)
    end
    for row = 0, 1 do
        if style == "icons" then
            for col = 0, 2 do
                bit(col * 7, row * 7, 5, 5)
            end
        elseif style == "text" then
            bit(0, row * 7, 5, 5)
            bit(7, row * 7 + 1, 11, 3)
        else
            bit(0, row * 7 + 1, 18, 3)
        end
    end
end

local function check(text, more)
    local c = CreateFrame("CheckButton", nil, frame)
    c:SetSize(CHECK, CHECK)
    c:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    c:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    c:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
    c:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    c.Label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.Label:SetJustifyH("LEFT")
    c.Label:SetPoint("LEFT", c, "RIGHT", 2, 0)
    c.Label:SetText(text)
    tip(c, text, more)
    return c
end

-- Usable or not, and seen so.
local function enable(w, on)
    on = on and true or false
    w:SetEnabled(on)
    if w.Label then
        local c = on and INK or GREY
        w.Label:SetTextColor(c[1], c[2], c[3])
    elseif w.Picked then
        w:SetAlpha(on and 1 or 0.4)
    end
end

-- ---------- What it does ----------

local sync

-- What of an action is the editor's step (History.Begin's `about`): a change to its folder's record (its settings, its
-- name, its icon), or to where something stands in it, before or after (put in, taken out, moved up or down, taken off
-- the HUD), whatever did it (its lines' tools, « Ajouter… », a drag in its list). Anything else done while it's open (a
-- macro's commands saved in their editor, a member renamed, the rest of the bar arranged, the folder's own place in it
-- too) is a step of its own, which « Annuler » leaves (the review of 2026-12-11: it put them back, with nothing to do
-- again).
local function standsIn(row, folder)
    return type(row) == "table" and row.side == "folder" and row.folder == folder
end

local function ofFolder(folder)
    return function(t, key, was, now)
        if t == "folders" then
            return key == folder
        elseif t ~= "items" or not (standsIn(was, folder) or standsIn(now, folder)) then
            return false
        end
        was, now = type(was) == "table" and was or {}, type(now) == "table" and now or {}
        return was.side ~= now.side or was.folder ~= now.folder or was.order ~= now.order
    end
end

-- The lists it opened shut (toShut), once no fight holds them.
local function shutLists()
    if InCombatLockdown() then
        return
    end
    for f in pairs(toShut) do
        Folders.SetOpen(f, false)
    end
    wipe(toShut)
end

-- One change of the player's: part of the editor's step (History.Begin), the bar laid out again, the editor redrawn.
local function apply(fn, ...)
    if not id then
        return
    end
    ns.History.Do("edit", id, fn, ...)
    ns.InfoBar.Forget()
    ns.InfoBar.Request()
    sync()
end

local function set(key, v)
    if not (Folders.Get(id) and Folders.Setting(id, key) == v) then
        apply(Folders.Set, id, key, v)
    end
end

-- Its name alone shown, its icon by it, or back to both.
local function iconOnly(on)
    if on then
        Hub.SetShows(id, "icon", true)
        Hub.SetShows(id, "name", false)
    else
        Hub.SetShows(id, "name", true)
    end
end

local function pickIcon()
    local f = Folders.Get(id)
    if not f or locked() or not free() then
        return
    end
    local folder = id
    ns.IconPicker.Open(folder, Buttons.Get(folder), f.name, Folders.Setting(folder, "icon"), function(atlas)
        if Folders.Get(folder) then
            ns.History.Do("edit", folder, Hub.SetIcon, folder, atlas)
            sync()
        end
    end, frame, f.icon ~= nil and f.icon ~= FOLDER_ICON and { atlas = FOLDER_ICON } or nil)
end

-- A line's tool used on `name`: moved up or down in the folder, taken out next to it, or taken off the HUD as its menu
-- does (Menus.Removal: deleted, asked first, for what the player made; hidden for any other).
local function use(tool, name)
    local folder = id
    if not (folder and name and free()) or locked() then
        return
    end
    if tool == "up" or tool == "down" then
        ns.History.Do("move", name, Hub.Step, name, tool == "up" and -1 or 1)
    elseif tool == "out" then
        ns.History.Do("move", name, Folders.TakeOut, folder, name)
        ns.InfoBar.Flash(name)
    else
        local leave = ns.HubMenus.Removal(name, Hub.Entry(name))
        if leave then
            leave.func()
        end
    end
    sync()
end

-- What a tool does, said in its tooltip.
local function toolText(tool, name)
    if tool == "up" then
        return L.FOLDER_UP
    elseif tool == "down" then
        return L.FOLDER_DOWN
    elseif tool == "out" then
        return L.FOLDER_TAKE_OUT
    end
    local e = name and Hub.Entry(name)
    local leave = e and ns.HubMenus.Removal(name, e)
    return leave and leave.text or L.ITEM_REMOVE
end

-- ---------- Drawn as the folder is ----------

-- The contents' lines from `first`, as many as show: an icon, a name, the tools; greyed where it can't move that way.
local function showLines()
    local members = Hub.InFolder(id)
    local n = #members
    first = max(1, min(first, n - LINES + 1))
    local can = free() and not locked()
    for i, line in ipairs(frame.Lines) do
        local e = members[first + i - 1]
        line.name = e and e.name
        line:SetShown(e ~= nil)
        if e then
            local obj = e.obj or {}
            line.Text:SetText(Hub.Label(e.name, obj))
            local w = Buttons.SetIcon(line.Icon, obj, TOOL, Hub.ChosenIcon(e.name))
            line.Icon:SetShown(w ~= nil)
            line.Icon:SetVertexColor(obj.iconR or 1, obj.iconG or 1, obj.iconB or 1)
            local at = first + i - 1
            enable(line.up, can and at > 1)
            enable(line.down, can and at < n)
            enable(line.out, can and Folders.CanTakeOut(id, e.name))
            enable(line.remove, can and ns.HubMenus.Removal(e.name, e) ~= nil)
        end
    end
    frame.Empty:SetShown(n == 0)
    frame.Content:SetText(string.format(L.FOLDER_CONTENT, n))
    -- where the lines shown stand among all, along their right edge
    local more = n > LINES
    frame.Thumb:SetShown(more)
    if more then
        local h = LINES * LINE_H
        frame.Thumb:SetHeight(max(8, h * LINES / n))
        frame.Thumb:ClearAllPoints()
        frame.Thumb:SetPoint("TOPRIGHT", frame.List, "TOPRIGHT", 0, -(h - frame.Thumb:GetHeight()) * (first - 1)
            / (n - LINES))
    end
end

-- Every part as the folder is now, usable or greyed as it can change; gone, the editor shut.
function sync()
    if not (frame and frame:IsShown() and id) then
        return
    end
    local f = Folders.Get(id)
    if not f then
        frame:Hide()
        return
    end
    local can = free() and not locked()
    frame.Title:SetText(string.format(L.FOLDER_EDIT_TITLE, f.name))
    if not frame.Name.typing then
        frame.Name:SetText(f.name)
    end
    enable(frame.Name, can)
    enable(frame.IconButton, can)
    local art, atlas = frame.IconButton.Art, Folders.Setting(id, "icon")
    art:SetVertexColor(1, 1, 1)
    local _, missing = Buttons.FitIcon(art, atlas, ICON - 8)
    if Hub.IsGlyph(atlas) and not missing then
        art:SetVertexColor(unpack(Folders.TINT))
    end
    local named, iconed = Hub.Shows(id)
    frame.IconOnly:SetChecked(iconed and not named)
    enable(frame.IconOnly, can)
    local style = Folders.Setting(id, "style")
    for key, b in pairs(frame.Styles) do
        b.Picked:SetShown(style == key)
        enable(b, can)
    end
    local values = not Folders.Setting(id, "hideValues")
    frame.Values:SetChecked(values)
    frame.Align:SetChecked(f.align == true)
    frame.Dim:SetChecked(f.dim == true)
    enable(frame.Values, can and style ~= "icons")
    enable(frame.Align, can and style ~= "icons" and values)
    enable(frame.Dim, can and style ~= "icons")
    local flow = Folders.Setting(id, "flow")
    for key, b in pairs(frame.Flows) do
        b.Picked:SetShown(flow == key)
        enable(b, can)
    end
    frame.PerLabel:SetText(flow == "vertical" and L.FOLDER_PER_COLUMN or L.FOLDER_PER_LINE)
    -- (set again only when it says another count: not under the pointer as it's dragged)
    local per = Folders.Setting(id, "perLine")
    if frame.perShown ~= per then
        syncing = true
        local right = MinimalSliderWithSteppersMixin.Label.Right
        frame.PerLine:Init(per, ns.DB.PER_LINE[1], ns.DB.PER_LINE[2], ns.DB.PER_LINE[2] - ns.DB.PER_LINE[1],
            { [right] = CreateMinimalSliderFormatter(right) })
        syncing = false
        frame.perShown = per
    end
    frame.PerLine:SetEnabled(can)
    -- how it opens, a locked one's too
    frame.Opening:SetEnabled(free())
    if frame.Opening.GenerateMenu then
        frame.Opening:GenerateMenu()
    end
    frame.Default:SetChecked(f.default == true)
    frame.Overflow:SetChecked(f.overflow == true)
    enable(frame.Default, can)
    enable(frame.Overflow, can)
    enable(frame.Add, can)
    enable(frame.Cancel, free())
    showLines()
end

-- Beside the folder, on its left where there's room (its list opening to the right), else on its right; off its open
-- list and those it stands in, rising from the bar as the list does. A folder in a folder, beside the one on the bar.
-- Its button not shown, mid-screen.
local function place()
    local UW, UH = UIParent:GetWidth(), UIParent:GetHeight()
    local pw, ph = frame:GetWidth(), frame:GetHeight()
    local outer, at, steps = id, Folders.Host(id), 0
    while at and steps <= #Folders.List() do
        outer, at, steps = at, Folders.Host(at), steps + 1
    end
    local owner = Buttons.Get(outer)
    frame:ClearAllPoints()
    if not (owner and owner:IsVisible() and owner.ux) then
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
        return
    end
    local bw, bh = owner:GetWidth(), owner:GetHeight()
    local l, r = owner.ux - bw / 2, owner.ux + bw / 2
    local f, n = id, 0
    while f and n <= #Folders.List() do
        local p = Folders.Panel(f)
        local rect = p and p:IsShown() and p.rect
        if rect then
            l, r = min(l, rect.x0), max(r, rect.x0 + rect.w)
        end
        f, n = Folders.Host(f), n + 1
    end
    local after, before = r + GAP, l - GAP - pw
    local x = before >= 0 and before or after
    local y = owner.uy + bh / 2 + GAP
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", max(0, min(UW - pw, x)), max(0, min(UH - ph, y)))
end

-- ---------- Made once ----------

-- A line of the contents: its icon, its name, its tools; a click lights it in the list, a right-click its menu.
local function line(i)
    local row = CreateFrame("Button", nil, frame.List)
    row:SetHeight(LINE_H)
    row:SetPoint("TOPLEFT", frame.List, "TOPLEFT", 0, -(i - 1) * LINE_H)
    row:SetPoint("RIGHT", frame.List, "RIGHT", -6, 0)
    local lit = row:CreateTexture(nil, "HIGHLIGHT")
    lit:SetAllPoints()
    lit:SetColorTexture(HOVER[1], HOVER[2], HOVER[3], HOVER[4])
    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetPoint("LEFT", 2, 0)
    row.Text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.Text:SetJustifyH("LEFT")
    row.Text:SetWordWrap(false)
    row.Text:SetPoint("LEFT", TOOL + 6, 0)
    row.Text:SetPoint("RIGHT", row, "RIGHT", -(#TOOLS * (TOOL + 2) + 4), 0)
    for k, tool in ipairs(TOOLS) do
        local t = CreateFrame("Button", nil, row)
        t:SetSize(TOOL, TOOL)
        t:SetPoint("RIGHT", row, "RIGHT", -(k - 1) * (TOOL + 2), 0)
        t.Art = t:CreateTexture(nil, "ARTWORK")
        t.Art:SetAllPoints()
        t.Art:SetAtlas(TOOL_ATLAS[tool])
        local glow = t:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(HOVER[1], HOVER[2], HOVER[3], HOVER[4])
        t.Picked = glow
        t:RegisterForClicks("LeftButtonUp")
        t:SetScript("OnClick", guarded(function()
            use(tool, row.name)
        end))
        tip(t, function()
            return toolText(tool, row.name)
        end, tool == "out" and L.FOLDER_TAKE_OUT_TIP or nil)
        row[tool] = t
    end
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", guarded(function(self, button)
        if not self.name then
            return
        elseif button == "RightButton" then
            ns.HubMenus.OpenElement(self, self.name)
        else
            ns.InfoBar.Flash(self.name)
        end
    end))
    tip(row, function()
        local e = row.name and Hub.Entry(row.name)
        return e and Hub.Label(row.name, e.obj)
    end, function()
        local kind = row.name and ns.HubMenus.TypeOf(row.name)
        return (kind and kind .. "\n" or "") .. L.FOLDER_ROW_TIP
    end)
    return row
end

-- What can be made in it, then every element, ticked while in it (Menus.AddTo).
local function addMenu(owner)
    local folder = id
    MenuUtil.CreateContextMenu(owner, guarded(function(_, root)
        ns.HubMenus.AddTo(folder, root)
    end))
end

local function openingMenu(_, root)
    for _, way in ipairs(Folders.OPENINGS) do
        root:CreateRadio(L["FOLDER_OPEN_" .. way], function()
            return id ~= nil and Folders.Setting(id, "open") == way
        end, guarded(function()
            set("open", way)
        end))
    end
end

local function build()
    frame = CreateFrame("Frame", NAME, UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(60)
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetWidth(W)
    frame:Hide()
    tinsert(UISpecialFrames, NAME)
    ns.IconPicker.Plain(frame)
    frame:SetScript("OnHide", guarded(function()
        -- the whole interface hidden (Alt+Z, a cinematic), which the game tells it too: not shut
        if frame:IsShown() then
            return
        end
        local folder = id
        id = nil
        if not (reverting and ns.History.Revert()) then
            ns.History.Finish()
        end
        reverting = false
        ns.IconPicker.Close(folder)
        -- its lists shut again where they were, each back to its own way of opening (the next layout's); during a
        -- fight, once it's over
        for f, was in pairs(wasOpen or {}) do
            if not was then
                toShut[f] = true
            end
        end
        wasOpen = nil
        shutLists()
        ns.InfoBar.Request()
    end))
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:SetScript("OnEvent", guarded(function(_, event)
        if event == "PLAYER_REGEN_ENABLED" then
            shutLists()
        end
        -- (as the fight starts, ns.InCombat says so already: greyed before the lockdown)
        ns.Later("folder editor", sync)
    end))

    local top = PAD
    frame.Title = label("", "GameFontNormal")
    frame.Title:SetPoint("TOPLEFT", PAD, -top)
    frame.Title:SetPoint("RIGHT", frame, "RIGHT", -PAD - 22, 0)
    frame.Close = ns.CloseButton(frame, 1, 1)
    frame.Close:SetSize(22, 22)
    top = top + 20
    frame.Locked = label(L.FOLDER_EDIT_LOCKED, "GameFontHighlightSmall")
    frame.Locked:SetTextColor(GREY[1], GREY[2], GREY[3])
    frame.Locked:SetPoint("TOPLEFT", PAD, -top)
    frame.Locked:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)
    frame.lockedTop = top

    -- its icon, a click opening the library; its name by it, then « Icône seule »
    local head = CreateFrame("Frame", nil, frame)
    head:SetSize(W - 2 * PAD, ICON + CHECK + 4)
    frame.Head = head
    local b = CreateFrame("Button", nil, head)
    b:SetSize(ICON, ICON)
    b:SetPoint("TOPLEFT")
    b.Ground = b:CreateTexture(nil, "BACKGROUND")
    b.Ground:SetAllPoints()
    b.Ground:SetColorTexture(GROUND[1], GROUND[2], GROUND[3], GROUND[4])
    b.Art = b:CreateTexture(nil, "ARTWORK")
    b.Art:SetPoint("CENTER")
    local lit = b:CreateTexture(nil, "HIGHLIGHT")
    lit:SetAllPoints()
    lit:SetColorTexture(HOVER[1], HOVER[2], HOVER[3], HOVER[4])
    b.Picked = lit
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnClick", guarded(function(self)
        pickIcon()
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end))
    tip(b, L.ITEM_ICON)
    frame.IconButton = b
    local left = ICON + 2 * GAP
    local nameLabel = label(ns.G("NAME", "Nom"), nil, head)
    nameLabel:SetPoint("TOPLEFT", left, 0)
    frame.Name = CreateFrame("EditBox", nil, head, "InputBoxTemplate")
    frame.Name:SetAutoFocus(false)
    frame.Name:SetMaxLetters(NAME_LETTERS)
    frame.Name:SetSize(W - 2 * PAD - left - 4, 20)
    frame.Name:SetPoint("TOPLEFT", nameLabel, "BOTTOMLEFT", 4, -2)
    frame.Name:SetScript("OnEnterPressed", frame.Name.ClearFocus)
    frame.Name:SetScript("OnEscapePressed", frame.Name.ClearFocus)
    frame.Name:SetScript("OnEditFocusGained", guarded(function(self)
        self.typing = true
    end))
    -- typed, its name at once (a blank one not: its name back as the box is left)
    frame.Name:SetScript("OnTextChanged", guarded(function(self, typed)
        if not typed or not id or locked() or not free() then
            return
        end
        local text = Hub.CleanName(self:GetText())
        local f = Folders.Get(id)
        if text and f and text ~= f.name then
            ns.History.Do("rename", id, Hub.Rename, id, text)
            sync()
        end
    end))
    frame.Name:SetScript("OnEditFocusLost", guarded(function(self)
        self.typing = false
        sync()
    end))
    frame.IconOnly = check(L.FOLDER_ICON_ONLY)
    frame.IconOnly:SetParent(head)
    frame.IconOnly:SetPoint("TOPLEFT", head, "TOPLEFT", left, -(ICON + 4))
    frame.IconOnly:SetScript("OnClick", guarded(function(self)
        apply(iconOnly, self:GetChecked() and true or false)
    end))

    -- the list (layout puts it under the head, the lock's line or not)
    local list = CreateFrame("Frame", nil, frame)
    list:SetSize(W - 2 * PAD, 1)
    frame.Settings = list
    top = 0
    local function row(h)
        local at = top
        top = top + h + GAP
        return at
    end
    -- what it shows
    local at = row(CHOICE_H)
    label(L.FOLDER_SHOW, nil, list):SetPoint("LEFT", list, "TOPLEFT", 0, -(at + CHOICE_H / 2))
    frame.Styles = {}
    for i, v in ipairs(Folders.STYLES) do
        local c = choice(CHOICE_W, CHOICE_H, list)
        c:SetPoint("TOPRIGHT", list, "TOPRIGHT", -(#Folders.STYLES - i) * (CHOICE_W + 4), -at)
        picture(c, v)
        c:SetScript("OnClick", guarded(function()
            set("style", v)
        end))
        tip(c, L["FOLDER_STYLE_" .. v])
        frame.Styles[v] = c
    end
    frame.Values = check(L.FOLDER_VALUES, L.FOLDER_VALUES_TIP)
    frame.Align = check(L.FOLDER_ALIGN, L.FOLDER_ALIGN_TIP)
    frame.Dim = check(L.FOLDER_DIM, L.FOLDER_DIM_TIP)
    for _, key in ipairs({ "Values", "Align", "Dim" }) do
        local c = frame[key]
        c:SetParent(list)
        c:SetPoint("TOPLEFT", list, "TOPLEFT", 8, -row(CHECK - 4))
    end
    frame.Values:SetScript("OnClick", guarded(function(self)
        set("hideValues", not self:GetChecked())
    end))
    for _, key in ipairs({ "Align", "Dim" }) do
        frame[key]:SetScript("OnClick", guarded(function(self)
            set(string.lower(key), self:GetChecked() and true or false)
        end))
    end
    -- the way its lines run
    at = row(CHOICE_H)
    label(L.FOLDER_FLOW, nil, list):SetPoint("LEFT", list, "TOPLEFT", 0, -(at + CHOICE_H / 2))
    frame.Flows = {}
    for i, v in ipairs(Folders.FLOWS) do
        local c = choice(CHOICE_W, CHOICE_H, list)
        c:SetPoint("TOPRIGHT", list, "TOPRIGHT", -(#Folders.FLOWS - i) * (CHOICE_W + 4), -at)
        arrow(c, v)
        c:SetScript("OnClick", guarded(function()
            set("flow", v)
        end))
        tip(c, L["FOLDER_FLOW_" .. v])
        frame.Flows[v] = c
    end
    -- as many to a line (Ikar 2026-11-20: "Ça doit être un slider avec la limite max à 25")
    at = row(CHOICE_H)
    frame.PerLabel = label("", nil, list)
    frame.PerLabel:SetPoint("LEFT", list, "TOPLEFT", 0, -(at + CHOICE_H / 2))
    frame.PerLine = CreateFrame("Frame", nil, list, "MinimalSliderWithSteppersTemplate")
    frame.PerLine:SetSize(SLIDER_W, CHOICE_H)
    frame.PerLine:SetPoint("TOPRIGHT", list, "TOPRIGHT", -24, -at)
    frame.PerLine:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
        if not syncing then
            frame.perShown = math.floor(value + 0.5)
            ns.SafeCall(set, "perLine", frame.perShown)
        end
    end, frame)
    -- how it opens
    at = row(CHOICE_H + 4)
    label(L.FOLDER_OPEN, nil, list):SetPoint("LEFT", list, "TOPLEFT", 0, -(at + CHOICE_H / 2 + 2))
    frame.Opening = CreateFrame("DropdownButton", nil, list, "WowStyle1DropdownTemplate")
    frame.Opening:SetWidth(DROP_W)
    frame.Opening:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -at)
    frame.Opening:SetupMenu(guarded(openingMenu))
    -- where new addons land, where what doesn't fit goes
    frame.Default = check(L.FOLDER_DEFAULT)
    frame.Overflow = check(L.FOLDER_OVERFLOW_HERE, L.FOLDER_OVERFLOW_TIP)
    for _, key in ipairs({ "Default", "Overflow" }) do
        local c = frame[key]
        c:SetParent(list)
        c:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -row(CHECK - 4))
    end
    frame.Default:SetScript("OnClick", guarded(function(self)
        apply(Folders.SetDefault, id, self:GetChecked() and true or false)
    end))
    frame.Overflow:SetScript("OnClick", guarded(function(self)
        apply(Folders.SetOverflow, id, self:GetChecked() and true or false)
    end))
    -- what it holds, « Ajouter… » by it
    at = row(CHOICE_H)
    frame.Content = label("", nil, list)
    frame.Content:SetPoint("LEFT", list, "TOPLEFT", 0, -(at + CHOICE_H / 2))
    frame.Add = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
    frame.Add:SetText(L.FOLDER_ADD)
    frame.Add:SetSize(100, CHOICE_H)
    frame.Add:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -at)
    frame.Add:SetScript("OnClick", guarded(function(self)
        addMenu(self)
    end))
    tip(frame.Add, L.FOLDER_ADD, L.FOLDER_ADD_TIP)
    at = row(LINES * LINE_H)
    frame.List = CreateFrame("Frame", nil, list)
    frame.List:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -at)
    frame.List:SetSize(W - 2 * PAD, LINES * LINE_H)
    frame.List.Ground = frame.List:CreateTexture(nil, "BACKGROUND")
    frame.List.Ground:SetAllPoints()
    frame.List.Ground:SetColorTexture(0, 0, 0, 0.25)
    frame.List:EnableMouseWheel(true)
    frame.List:SetScript("OnMouseWheel", guarded(function(_, delta)
        first = first - delta
        showLines()
    end))
    frame.Thumb = frame.List:CreateTexture(nil, "ARTWORK")
    frame.Thumb:SetWidth(3)
    frame.Thumb:SetColorTexture(PICKED[1], PICKED[2], PICKED[3], 0.8)
    frame.Empty = frame.List:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.Empty:SetTextColor(GREY[1], GREY[2], GREY[3])
    frame.Empty:SetPoint("CENTER")
    frame.Empty:SetText(L.FOLDER_EDIT_EMPTY)
    frame.Lines = {}
    for i = 1, LINES do
        frame.Lines[i] = line(i)
    end
    -- « Annuler », « Fermer »
    at = row(CHOICE_H)
    frame.Done = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
    frame.Done:SetText(ns.G("CLOSE", "Fermer"))
    frame.Done:SetSize(100, CHOICE_H)
    frame.Done:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, -at)
    frame.Done:SetScript("OnClick", guarded(function()
        frame:Hide()
    end))
    frame.Cancel = CreateFrame("Button", nil, list, "UIPanelButtonTemplate")
    frame.Cancel:SetText(ns.G("CANCEL", "Annuler"))
    frame.Cancel:SetSize(100, CHOICE_H)
    frame.Cancel:SetPoint("RIGHT", frame.Done, "LEFT", -GAP, 0)
    frame.Cancel:SetScript("OnClick", guarded(function()
        reverting = true
        frame:Hide()
    end))
    tip(frame.Cancel, ns.G("CANCEL", "Annuler"), L.FOLDER_CANCEL_TIP)
    list:SetHeight(top - GAP)
end

-- Under the title, the lock's line for a locked folder, the head, then the rest: its height as they are.
local function layout()
    local top = frame.lockedTop
    local isLocked = locked()
    frame.Locked:SetShown(isLocked)
    if isLocked then
        top = top + 16
    end
    frame.Head:ClearAllPoints()
    frame.Head:SetPoint("TOPLEFT", PAD, -top)
    top = top + frame.Head:GetHeight() + GAP
    frame.Settings:ClearAllPoints()
    frame.Settings:SetPoint("TOPLEFT", PAD, -top)
    frame:SetHeight(top + frame.Settings:GetHeight() + PAD)
end

-- ---------- Its use ----------

-- Folder `folderId` in the editor, next to it, its list opened and held open (those it stands in too, the outermost
-- first); another open in it shut first, its changes kept. Its changes from now on one step (History.Begin).
function Editor.Open(folderId)
    if not Folders.Get(folderId) then
        return
    end
    if not frame then
        build()
    end
    if frame:IsShown() then
        if id == folderId then
            frame:Raise()
            return
        end
        frame:Hide()
    end
    id, first, placing, reverting = folderId, 1, true, false
    ns.History.Begin("edit", folderId, ofFolder(folderId))
    wasOpen = {}
    local chain, at, steps = {}, folderId, 0
    while at and steps <= #Folders.List() do
        table.insert(chain, 1, at)
        at, steps = Folders.Host(at), steps + 1
    end
    for _, f in ipairs(chain) do
        -- (one it left open, shut during a fight, still its own to shut)
        wasOpen[f] = Folders.IsOpen(f) and not toShut[f]
        toShut[f] = nil
        Folders.SetOpen(f, true)
    end
    layout()
    frame:Show()
    sync()
    place()
    frame:Raise()
    -- each held open: the next layout arms them so (Folders' held)
    ns.InfoBar.Request()
end

-- Its list laid out (Folders.Layout, open): the editor placed beside it, the first time since it opened (later, it
-- stays where it is, or where the player moved it).
function Editor.Laid(folderId)
    if placing and folderId == id and frame:IsShown() then
        placing = false
        place()
    end
end

-- What the hub holds changed (Hub.Changed: an undo, a rename, a move): drawn again on the next frame.
function Editor.Changed()
    if frame and frame:IsShown() then
        ns.Later("folder editor", sync)
    end
end

-- Shut, its changes kept; given a folder, only if it's the one open.
function Editor.Close(folderId)
    if frame and frame:IsShown() and (folderId == nil or folderId == id) then
        frame:Hide()
    end
end

-- The folder open, for Folders' held and the tests.
function Editor.Current()
    return frame and frame:IsShown() and id or nil
end

function Editor.Frame()
    return frame
end
