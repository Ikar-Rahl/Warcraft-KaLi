-- Actions on the hub (Ikar 2026-12-09: "reduce the clutter in the action bars, and move all the spell, trinket usage,
-- spell like disenchant there"; "it should have its own type, not a macro, as we it woudl be nice to have reload time
-- with it. Then, when draging back, it shoudl be able to fill an action bar"): what an action bar's slot holds, a
-- spell, an item, a toy or one of the game's macros, let go on the hub from the spellbook, the bags, the character's
-- sheet, the toy box, the macro window or an action bar (Actions.Drop). Its secure button casts, uses or runs it, the
-- game's own actions ("spell", "item", "toy", "macro"); it wears the game's icon alone at first (Ikar: "by default
-- shoudl show only the icon"; its name shown at will, as any element's), the game's tooltip, and its cooldown, as an
-- action bar's button does; an item's count, its value (Ikar 2026-12-09: "value of object shoudl be numebr of
-- available"). Its name and its icon the game's, never the player's ("no change icon or rename on them"); its type a
-- spell or an object ("type shoudl be either object or spell"), a game's macro a macro. Dragged while the padlock is
-- open, it goes on the pointer as the game's own (Actions.Lift): let go on the hub, it moves as any element; on an
-- action bar's slot, it goes there and leaves the hub, as an action moved between bars (one action to undo); anywhere
-- else, it goes back.
local _, ns = ...

local Actions = {}
ns.Actions = Actions

local Hub = ns.Hub
local L = ns.L

-- Their ids, and the list of them (UI/Hub/Hub.lua's Made, shared with the folders, the macros and the separators).
local made = Hub.Made("actions")
local KINDS = ns.DB.ACTION_KINDS
-- Each kind's type, as its tooltip and its menu say it: an item and a toy are objects.
local TYPES = { spell = "TYPE_SPELL", item = "TYPE_OBJECT", toy = "TYPE_OBJECT", macro = "TYPE_MACRO" }
local GOLD, GREY = { 1, 0.82, 0 }, { 0.62, 0.62, 0.62 }

local objects = {}
-- Those whose button couldn't be set during a fight: set once it's over.
local unarmed = {}

local function all()
    return ns.db.actions
end

function Actions.Get(id)
    return all()[id]
end

function Actions.IsAction(name)
    return all()[name] ~= nil
end

-- Whether a name is an action's id, saved or not: its button is a secure one (HubButtons.Make).
Actions.IsId = made.IsId

-- Every action's id, in the order they were made: read it, never change it. The list is taken again when next asked for
-- once told to forget (Hub.Changed).
Actions.List, Actions.Forget = made.List, made.Forget

-- What it holds: its kind ("spell", "item", "toy", "macro") and the game's id of it (a macro's name); nil for none.
function Actions.What(a)
    if type(a) ~= "table" then
        return nil
    end
    for _, kind in ipairs(KINDS) do
        if a[kind] ~= nil then
            return kind, a[kind]
        end
    end
end

-- Its type's word (Menus.TypeOf), nil for none.
function Actions.Type(id)
    local kind = Actions.What(all()[id])
    return kind and L[TYPES[kind]] or nil
end

-- How many of an item the player has, its uses for one that has them, as an action bar's button counts them; nil for
-- anything else.
local function countOf(a)
    if type(a) == "table" and a.item then
        return ns.Plain(ns.Call(C_Item.GetItemCount, a.item, false, true)) or 0
    end
end

-- The game's icon of it: the spell's, the item's or the toy's, the game macro's; nil for a game's macro that's gone.
local function gameIcon(a)
    local kind, v = Actions.What(a)
    if kind == "spell" then
        return C_Spell and ns.Plain(ns.Call(C_Spell.GetSpellTexture, v)) or nil
    elseif kind == "item" or kind == "toy" then
        return C_Item and ns.Plain(ns.Call(C_Item.GetItemIconByID, v)) or nil
    elseif kind == "macro" then
        local _, icon = ns.Macros.Game(v)
        return icon
    end
end

-- ---------- Its secure button ----------

-- What its button's attribute holds, the game's action reading it (SecureTemplates.lua's SECURE_ACTIONS): a spell's id,
-- cast by CastSpellByID; an item as "item:<id>", which SecureCmdItemParse reads as a link, used as /use does (one worn
-- in a slot, a trinket, used there; one that can be worn and isn't, put on); a toy's id, UseToy's; a game macro's name,
-- nil once the game no longer has it.
local function attribute(kind, v)
    if kind == "item" then
        return "item:" .. v
    elseif kind == "macro" then
        return ns.Macros.Game(v) and v or nil
    end
    return v
end

-- What its cooldown is read from: its spell, its item or toy; a game macro's, the spell it casts or the item it uses
-- now (the game's own reading of it: GetMacroSpell, GetMacroItem).
local function cooling(a)
    local kind, v = Actions.What(a)
    if kind ~= "macro" then
        return kind, v
    end
    local index = ns.Macros.Game(v)
    if not index then
        return nil
    end
    local spell = ns.Plain(ns.Call(GetMacroSpell, index))
    if spell then
        return "spell", spell
    end
    local _, link = ns.Plain(ns.Call(GetMacroItem, index))
    local item = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
    return item and "item" or nil, item
end

-- Its cooldown on its icon, as an action bar's: a spell's through the game's duration (its start and length are hidden
-- from addons during a fight: C_Spell.GetSpellCooldown's SecretWhenCooldownsRestricted; GetSpellCooldownDuration's
-- isn't), an item's or a toy's from its start and length; none, cleared.
local function showCooldown(b, a)
    local cd = b and b.Cooldown
    if not cd then
        return
    end
    local kind, v = cooling(a)
    if kind == "spell" then
        if C_Spell.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject then
            local duration = ns.Call(C_Spell.GetSpellCooldownDuration, v)
            if duration and pcall(cd.SetCooldownFromDurationObject, cd, duration, true) then
                return
            end
        else
            local info = ns.Plain(ns.Call(C_Spell.GetSpellCooldown, v))
            local active, start, length, rate
            if type(info) == "table" then
                active, start, length, rate = ns.Plain(info.isActive, info.startTime, info.duration, info.modRate)
            end
            if active ~= false and start and length and length > 0 then
                cd:SetCooldown(start, length, rate or 1)
                return
            end
        end
    elseif kind == "item" or kind == "toy" then
        local start, length, enabled = ns.Plain(ns.Call(C_Item.GetItemCooldown, v))
        if start and length and length > 0 and enabled ~= false and enabled ~= 0 then
            cd:SetCooldown(start, length)
            return
        end
    end
    cd:Clear()
end

-- Its button as its fields say: a left click casts, uses or runs it, whatever the modifiers; nothing with the game's
-- macro gone, nor while it's dragged (disarmed). A right click is the hub's menu (UI/Hub/Buttons.lua), never secure.
-- During a fight, once it's over.
function Actions.Arm(id)
    local b = ns.HubButtons.Get(id)
    if not b then
        return
    end
    if InCombatLockdown() then
        unarmed[id] = true
        return
    end
    unarmed[id] = nil
    local a = all()[id]
    local kind, v = Actions.What(a)
    local value = kind and attribute(kind, v)
    for _, k in ipairs(KINDS) do
        b:SetAttribute(k, k == kind and value or nil)
    end
    b:SetAttribute("*type1", value and not b.kaliDisarmed and kind or nil)
    showCooldown(b, a)
end

-- While dragged it runs nothing, so the click that ends the drag doesn't run it; out of combat, as a drag is.
function Actions.Disarm(id, off)
    local b = ns.HubButtons.Get(id)
    if b then
        b.kaliDisarmed = off and true or nil
        Actions.Arm(id)
    end
end

-- Whether a cooldown's countdown hides its numbers, as the game's own buttons do (its « countdownForCooldowns »).
local function noNumbers()
    return not (C_CVar and C_CVar.GetCVarBool("countdownForCooldowns"))
end

-- An action's new button (HubButtons.Make, out of combat): it acts on the click's release, as our buttons are
-- registered (Macros.Wire says why); its cooldown over its icon, shown with it (HubButtons.Fill), its countdown's
-- numbers as the game's own buttons show them or not (noNumbers; countdownChanged after).
function Actions.Wire(b, id)
    b:SetAttribute("useOnKeyDown", false)
    local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    cd:SetAllPoints(b.Icon)
    cd:SetHideCountdownNumbers(noNumbers())
    b.Cooldown = cd
    Actions.Arm(id)
end

-- One of the game's settings changed, maybe its « countdownForCooldowns »: each made button's countdown as it says
-- (the review of 2026-12-10: as it was when its button was made, till a reload).
local function countdownChanged()
    local hide = noNumbers()
    for id in pairs(all()) do
        local b = ns.HubButtons.Get(id)
        if b and b.Cooldown then
            b.Cooldown:SetHideCountdownNumbers(hide)
        end
    end
end

-- Every one's cooldown read again: the game says one changed (a spell's, a bag's).
local function cooldownsChanged()
    for id, a in pairs(all()) do
        showCooldown(ns.HubButtons.Get(id), a)
    end
end

-- ---------- As an element of the hub ----------

-- Its tooltip, the game's of what it holds; a game macro's, its name, the game's macro it runs (or that it's gone) and
-- its commands.
local function tooltipOf(tooltip, id)
    local a = all()[id]
    local kind, v = Actions.What(a)
    if kind == "spell" then
        tooltip:SetSpellByID(v)
    elseif kind == "item" then
        tooltip:SetItemByID(v)
    elseif kind == "toy" then
        tooltip:SetToyByItemID(v)
    else
        tooltip:SetText(a and a.name or id, GOLD[1], GOLD[2], GOLD[3])
        local index, _, body = ns.Macros.Game(v)
        if index then
            tooltip:AddLine(string.format(L.MACRO_GAME_TIP, v), 0.8, 0.8, 0.8, true)
            if type(body) == "string" and body ~= "" then
                tooltip:AddLine(body, GREY[1], GREY[2], GREY[3], true)
            end
        elseif kind == "macro" then
            tooltip:AddLine(string.format(L.MACRO_GAME_MISSING, v), 1, 0.3, 0.3, true)
        end
    end
end

-- Its name and icon, the game's (the question mark for a game's macro that's gone); an item's count its value, in its
-- text after its name as ours write theirs (« Potion de soins 12 », Hub.Value: « 12 »): a value, an item's; a launcher,
-- any other.
local function dress(o, id)
    local a = all()[id]
    local count = countOf(a)
    o.label = a and a.name or id
    o.type = count and "data source" or "launcher"
    o.text = count and (o.label .. " " .. count) or nil
    o.icon = gameIcon(a) or QUESTION_MARK_ICON or 134400
end

-- The action as an element of the hub, its icon alone at first (its record's iconOnly, Hub.Shows), with its count for
-- an item. Its click opens nothing, so its tooltip stays (keepsTip).
function Actions.Object(id)
    local o = objects[id]
    if not o then
        o = { isAction = true, keepsTip = true }
        o.OnTooltipShow = function(tooltip)
            tooltipOf(tooltip, id)
        end
        objects[id] = o
    end
    dress(o, id)
    return o
end

-- Its button drawn again, the bar laid out anew (its width): what of it shows changed (Hub.SetShows).
function Actions.Redress(id)
    if objects[id] then
        dress(objects[id], id)
    end
    ns.InfoBar.Update(id)
    ns.InfoBar.Request()
end

-- An item's count read again, the bags changed: drawn again where it changed (during a fight, once it's over: the
-- bar holds a secure button's drawing till then).
local function countsChanged()
    for id, a in pairs(all()) do
        local o = objects[id]
        if a.item and o then
            local was = o.text
            dress(o, id)
            if o.text ~= was then
                ns.InfoBar.Update(id)
            end
        end
    end
end

-- ---------- Making, deleting ----------

-- A new one, spec = { name, and one of spell, item, toy (by id), macro (a game's macro's name) }, its icon alone shown;
-- its id, its name its type's where the game gives none. Where it stands is the hub's. Nil for a spec holding none of
-- them.
function Actions.Create(spec)
    local a = { iconOnly = true }
    for _, kind in ipairs(KINDS) do
        if ns.DB.IsGameThing(kind, spec[kind]) then
            a[kind] = spec[kind]
            break
        end
    end
    local kind = Actions.What(a)
    if not kind then
        return nil
    end
    a.name = Hub.CleanName(spec.name) or L[TYPES[kind]]
    local id = made.NewId()
    all()[id] = a
    objects[id] = nil
    made.Forget()
    -- a button left from one deleted before: set for this one
    Actions.Arm(id)
    Hub.Changed()
    return id
end

-- Its saved data changed under it (UI/Hub/History.lua): its button set and drawn as it says; gone, running nothing.
function Actions.Refresh(id)
    objects[id] = nil
    made.Forget()
    Actions.Arm(id)
end

-- Gone, its button left running nothing; not during a fight.
function Actions.Delete(id)
    if not all()[id] or InCombatLockdown() then
        return
    end
    all()[id] = nil
    Hub.Unplace(id)
    Actions.Refresh(id)
    Hub.Changed()
end

-- ---------- The pointer ----------

-- An item's name: the game's (an item on the pointer is known to it), else its link's, its quality's icon out of it (a
-- crafted one's link holds it after its name).
local function itemName(item, link)
    local name = C_Item and ns.Plain(ns.Call(C_Item.GetItemNameByID, item))
    if type(name) ~= "string" and type(link) == "string" then
        name = link:match("|h%[(.-)%]|h")
        name = name and name:gsub("|A.-|a", ""):gsub("%s+$", "")
    end
    return name
end

-- What the pointer holds, as an action's spec: a spell (its place in the spellbook, the book, then its id), an item
-- (its id, then its link), a toy the player has (an item to the pointer), one of the game's macros (its index); nil
-- for anything else (a mount, a pet, money).
local function fromPointer()
    local kind, a, b, c = GetCursorInfo()
    if kind == "spell" and ns.DB.IsGameThing("spell", c) then
        return { spell = c, name = C_Spell and ns.Plain(ns.Call(C_Spell.GetSpellName, c)) }
    elseif kind == "item" and ns.DB.IsGameThing("item", a) then
        local toy = ns.Call(PlayerHasToy, a) == true
        return { [toy and "toy" or "item"] = a, name = itemName(a, b) }
    elseif kind == "macro" and a then
        local name = ns.Plain(ns.Call(GetMacroInfo, a))
        return type(name) == "string" and { macro = name, name = name } or nil
    end
end

-- The one lifted off the hub onto the pointer (Lift), and the pointer's info then, to know where it went; the action
-- bars' slots changed since (ACTIONBAR_SLOT_CHANGED), by number, and those that held it already then.
local lifted
local held, changedSlots, heldThen = {}, {}, {}
-- The action bars' slots: fifteen pages of twelve (Blizzard_ActionBar's MultiActionBars.lua: MULTIBAR_7_ACTIONBAR_PAGE
-- is the last).
local SLOTS = 180

local function holdsLifted()
    local kind, a, b, c = GetCursorInfo()
    return kind ~= nil and kind == held[1] and a == held[2] and b == held[3] and c == held[4]
end

-- What the pointer is given of each kind, as the game's own windows give it.
local PICKUP = {
    spell = function(v)
        C_Spell.PickupSpell(v)
    end,
    item = function(v)
        C_Item.PickupItem(v)
    end,
    toy = function(v)
        C_ToyBox.PickupToyBoxItem(v)
    end,
    macro = function(v)
        PickupMacro(v)
    end,
}

-- Whether an action bar's slot holds `kind` `v` (Actions.What's), as the game says what a slot holds: a spell by its
-- id (or the one on the pointer), an item or a toy by its item's, a macro by its name.
local function holds(slot, kind, v)
    local there, what = ns.Call(GetActionInfo, slot)
    local text = C_ActionBar and C_ActionBar.GetActionText
    return kind == "spell" and there == "spell" and (what == v or what == held[4])
        or (kind == "item" or kind == "toy") and (there == "item" or there == "toy") and what == v
        or kind == "macro" and there == "macro" and ns.Plain(ns.Call(text, slot)) == v
end

-- Its drag starting (UI/Hub/Drag.lua's setUp): what it holds on the pointer, as the game's own windows put it there,
-- so an action bar's slot takes it as it's let go; the slots that hold it already noted (onABar). True if the pointer
-- has it; false for a game's macro that's gone.
function Actions.Lift(id)
    local kind, v = Actions.What(all()[id])
    if not kind or InCombatLockdown() or (kind == "macro" and not ns.Macros.Game(v)) then
        return false
    end
    ClearCursor()
    pcall(PICKUP[kind], v)
    held[1], held[2], held[3], held[4] = GetCursorInfo()
    if held[1] == nil then
        return false
    end
    lifted = id
    wipe(changedSlots)
    wipe(heldThen)
    for slot = 1, SLOTS do
        if holds(slot, kind, v) then
            heldThen[slot] = true
        end
    end
    return true
end

-- Whether an action bar's slot changed since it was lifted, which didn't hold it then, now holds it. Another slot
-- changing meanwhile (a macro's icon following its conditions, a form or a stance, an addon setting its bars) says
-- nothing of where it went (the review of 2026-12-10: it was taken off the hub for that, let go on the character's
-- sheet); nor one that held it already, drawn again (the trinket put on, a stance: the review of 2026-12-11).
local function onABar(id)
    local kind, v = Actions.What(all()[id])
    for slot in pairs(changedSlots) do
        if not heldThen[slot] and holds(slot, kind, v) then
            return true
        end
    end
    return false
end

-- Where the one lifted went once let go, read on the next frame (an action bar's slot takes it as its OnReceiveDrag
-- runs, which may come after the drag's end): still on the pointer, nowhere, back where it stood; taken off it by an
-- action bar's slot, which holds it now (what stood there on the pointer, as the game swaps them), onto that bar, gone
-- from the hub, one action to undo. Taken off it otherwise, it stays.
local function landed(id)
    if lifted ~= id then
        return
    end
    lifted = nil
    if holdsLifted() then
        ClearCursor()
    elseif all()[id] and onABar(id) and not InCombatLockdown() then
        ns.History.Do("delete", id, Actions.Delete, id)
    end
    wipe(changedSlots)
end

-- Its drag over (UI/Hub/Drag.lua's Finish and Cancel): let go on the hub (`back`), its place the drag's, the pointer
-- given up; elsewhere, where it went read on the next frame (landed).
function Actions.Settle(back)
    local id = lifted
    if not id then
        return
    end
    if back then
        lifted = nil
        if holdsLifted() then
            ClearCursor()
        end
        return
    end
    C_Timer.After(0, function()
        ns.SafeCall(landed, id)
    end)
end

-- What the pointer holds let go on the hub (its bar, a button of it, a folder's list), made an action where it was let
-- go, as a dragged element would go there (UI/Hub/Drag.lua's PlaceAt), its name the game's; let go on folder `onto`'s
-- button, last in it, wherever on its button (Ikar 2026-12-09: "We shoudl be able to drag and drop a spell or item
-- directly onto a folder"). Anything else stays on the pointer, and during a fight, when no secure button may be made
-- (the game's error line says so). One of ours lifted (Lift) is put back on the hub, its drag moving it
-- (Drag.Finish). Its id, or nil.
function Actions.Drop(onto)
    if lifted then
        if holdsLifted() then
            lifted = nil
            ClearCursor()
            return nil
        end
    end
    local spec = fromPointer()
    if not spec or ns.CombatRefused() then
        return nil
    end
    local ux, uy = ns.HubDrag.CursorUI()
    ClearCursor()
    return (ns.History.Do("create", nil, function()
        local id = Actions.Create(spec)
        if id and not (onto and Hub.InsertIntoFolder(id, onto)) then
            ns.HubDrag.PlaceAt(id, ux, uy, true)
        end
        return id
    end))
end

-- ---------- At login ----------

-- The game's macros changed: those running one are set and drawn again (one gone runs nothing, its icon the question
-- mark).
local function gameMacrosChanged()
    for id, a in pairs(all()) do
        if a.macro then
            Actions.Arm(id)
            if objects[id] then
                dress(objects[id], id)
            end
            ns.InfoBar.Update(id)
        end
    end
end

local function fightEnds()
    for id in pairs(unarmed) do
        Actions.Arm(id)
    end
end

function Actions.Start()
    ns.On("SPELL_UPDATE_COOLDOWN", function()
        ns.SafeCall(cooldownsChanged)
    end)
    ns.On("BAG_UPDATE_COOLDOWN", function()
        ns.SafeCall(cooldownsChanged)
    end)
    ns.On("BAG_UPDATE_DELAYED", function()
        ns.SafeCall(countsChanged)
    end)
    ns.On("UPDATE_MACROS", function()
        ns.SafeCall(gameMacrosChanged)
    end)
    ns.On("CVAR_UPDATE", function()
        ns.SafeCall(countdownChanged)
    end)
    ns.On("PLAYER_REGEN_ENABLED", function()
        ns.SafeCall(fightEnds)
    end)
    ns.On("ACTIONBAR_SLOT_CHANGED", function(_, slot)
        if lifted and type(slot) == "number" then
            changedSlots[slot] = true
        end
    end)
end

-- For the report and /kh status.
function Actions.Text()
    local lines = {}
    for _, id in ipairs(Actions.List()) do
        local a = all()[id]
        local kind, v = Actions.What(a)
        lines[#lines + 1] = string.format("%s: %s, %s %s%s%s", id, a.name, tostring(kind), tostring(v),
            kind == "macro" and not ns.Macros.Game(v) and " (gone)" or "",
            unarmed[id] and ", waits for the fight's end" or "")
    end
    return #lines > 0 and table.concat(lines, "\n") or "(none)"
end
