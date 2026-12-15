-- Undo and redo (Ikar 2026-11-16: "add an undo/redo stack, up to 10 actions. movement, deletion, creation"): what the
-- player does to the hub's elements, the last 10 of it, undone and done again from the bar's menu (UI/Hub/Menus.lua)
-- or a key the player binds (Bindings.xml). An action is moving an element (a drag, its menu, hiding or showing it),
-- making one (a folder, a macro, a note, a separator, a paste), deleting one, resetting one (UI/Hub/Seeds.lua),
-- renaming a folder, or all that was done to a folder while its editor was open (History.Begin). Each keeps what it
-- changed in the saved data, field by field: undoing puts those fields back as they were, and only those, so what
-- changed meanwhile apart from it (a macro's commands saved in its editor) stays; doing it again puts them as they
-- were just before the undo. For this session only; not during a fight, when the bar holds still, nor while something
-- is dragged.
local _, ns = ...

local History = {}
ns.History = History

local L = ns.L

History.MOST = 10
-- The saved tables an action changes: the options (an item's own, reset with it), where each element stands, the
-- folders, the macros, the separators, the copies (UI/Hub/Hub.lua's), the hub's actions (UI/Hub/Actions.lua).
local TABLES = { "options", "items", "folders", "macros", "separators", "copies", "actions" }
-- What no action changes: whether a folder is open (the player's click, the pointer).
local VOLATILE = { folders = { opened = true } }

-- The actions done, the last one last; those undone, the last undone last.
local done, undone = {}, {}
-- Inside an action, the actions it's made of are part of it.
local depth = 0
-- A long action going on (History.Begin): its kind and its element, which actions are of it (`about`), what those
-- changed (`changes`) and where, each row of the saved tables made or deleted, or its fields changed (`touched`).
local session

local function copy(v, skip)
    if type(v) ~= "table" then
        return v
    end
    local t = {}
    for k, x in pairs(v) do
        if not (skip and skip[k]) then
            t[k] = copy(x)
        end
    end
    return t
end

local function same(a, b)
    if a == b then
        return true
    end
    if type(a) ~= "table" or type(b) ~= "table" then
        return false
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

local function snapshot()
    local s = {}
    for _, t in ipairs(TABLES) do
        local rows, skip = {}, VOLATILE[t]
        for key, v in pairs(ns.db[t]) do
            rows[key] = copy(v, skip)
        end
        s[t] = rows
    end
    return s
end

-- What changed since `before`: { t, key, field, before, after }, a field of a row in both, else the row; nil with
-- nothing changed.
local function diff(before)
    local changes = {}
    for _, t in ipairs(TABLES) do
        local was, now, skip = before[t], ns.db[t], VOLATILE[t]
        local keys = {}
        for key in pairs(was) do
            keys[key] = true
        end
        for key in pairs(now) do
            keys[key] = true
        end
        for key in pairs(keys) do
            local a, b = was[key], now[key]
            if type(a) == "table" and type(b) == "table" then
                local fields = {}
                for f in pairs(a) do
                    fields[f] = true
                end
                for f in pairs(b) do
                    fields[f] = true
                end
                for f in pairs(fields) do
                    if not (skip and skip[f]) and not same(a[f], b[f]) then
                        changes[#changes + 1] = { t = t, key = key, field = f, before = copy(a[f]), after = copy(b[f]) }
                    end
                end
            elseif not same(a, b) then
                changes[#changes + 1] = { t = t, key = key, before = a, after = copy(b, skip) }
            end
        end
    end
    return #changes > 0 and changes or nil
end

-- What a change is now: its field, or its row.
local function current(c)
    local row = ns.db[c.t][c.key]
    if c.field == nil then
        return copy(row, VOLATILE[c.t])
    end
    return type(row) == "table" and copy(row[c.field]) or nil
end

local function put(c, v)
    local rows = ns.db[c.t]
    if c.field == nil then
        rows[c.key] = copy(v)
        return
    end
    local row = rows[c.key]
    if type(row) ~= "table" then
        -- its row gone meanwhile: made again for a value, left gone for none
        if v == nil then
            return
        end
        row = {}
        rows[c.key] = row
    end
    row[c.field] = copy(v)
end

-- What it changed drawn anew: a folder or a macro gone or back, each module told; then the whole hub.
local function redraw(changes)
    local seen = {}
    for _, c in ipairs(changes) do
        local key = c.t .. "\0" .. c.key
        if not seen[key] then
            seen[key] = true
            if c.t == "folders" then
                ns.Folders.Refresh(c.key)
            elseif c.t == "macros" then
                ns.Macros.Refresh(c.key)
            elseif c.t == "actions" then
                ns.Actions.Refresh(c.key)
            elseif c.t == "separators" then
                ns.Separators.Refresh(c.key)
            end
        end
    end
    ns.InfoBar.Forget()
    ns.Hub.Changed()
    if ns.Items and ns.Items.Update then
        ns.Items.Update()
    end
end

-- What an element is called, while there is one by that name.
local function labelOf(name)
    local e = type(name) == "string" and ns.Hub.Entry(name)
    return e and ns.Hub.Label(name, e.obj) or nil
end

-- `fn(...)` run whole or not at all: true and its first two results; or, when it raises an error, what it had changed
-- in the saved data put back as it was, each module told and the hub drawn again, the error kept with the place it
-- came from, and false. An action that failed half way left the saved data half changed, with no step to undo it by,
-- and its error named this file in place of what failed (the review of 2026-11-18); what's made once for the player
-- runs through here too (UI/Hub/Seeds.lua).
local failedAt
local function failed(err)
    failedAt = debugstack and debugstack(2) or debug.traceback()
    return err
end

local function attempt(fn, ...)
    local n, args = select("#", ...), { ... }
    local before = snapshot()
    depth = depth + 1
    local ok, a, b = xpcall(function()
        return fn(unpack(args, 1, n))
    end, failed)
    depth = depth - 1
    if ok then
        return true, a, b, before
    end
    local changes = diff(before)
    if changes then
        for i = #changes, 1, -1 do
            put(changes[i], changes[i].before)
        end
        ns.SafeCall(redraw, changes)
    end
    ns.Debug.Error(a, failedAt)
    return false
end

-- Whether the saved data differs from `before` (a snapshot), the volatile fields aside: told at the first difference,
-- nothing made to say it (what diff makes, for an undo, is no answer to "did it change").
local function differs(before)
    for _, t in ipairs(TABLES) do
        local was, now, skip = before[t], ns.db[t], VOLATILE[t]
        for key, a in pairs(was) do
            local b = now[key]
            if type(a) == "table" and type(b) == "table" then
                for f, x in pairs(a) do
                    if not same(x, b[f]) then
                        return true
                    end
                end
                for f in pairs(b) do
                    if a[f] == nil and not (skip and skip[f]) then
                        return true
                    end
                end
            elseif not same(a, b) then
                return true
            end
        end
        for key in pairs(now) do
            if was[key] == nil then
                return true
            end
        end
    end
    return false
end

-- For what isn't an action of the player's, and is no step to undo: true and its first result once done, false with
-- all put back; third, whether it changed the saved data (Seeds.Sync: the hub drawn again only then).
function History.Attempt(fn, ...)
    local ok, a, _, before = attempt(fn, ...)
    return ok, a, ok and differs(before) or false
end

-- One step more to undo, the steps undone forgotten.
local function push(kind, label, changes, element)
    done[#done + 1] = { text = string.format(L["ACT_" .. kind], label), changes = changes, element = element }
    if #done > History.MOST then
        table.remove(done, 1)
    end
    wipe(undone)
end

-- Whether an action's `changes` (`before`: the saved tables as they were) are part of the long action going on: one
-- is of it, as it says (its `about`: UI/Hub/FolderEditor.lua's, its folder and what stands in it), or touches what it
-- changed already (a macro made in it, its commands then saved in their editor). A step of its own touching that
-- would be undone after the long action put it back, on rows it no longer finds (half a macro made again). Any other
-- is a step of its own (a macro's commands saved meanwhile, the rest of the bar arranged), which « Annuler » leaves:
-- it had put them back with the rest, nothing to do again (the review of 2026-12-11).
local function joins(changes, before)
    local about, touched = session.about, session.touched
    if not about then
        return true
    end
    for _, c in ipairs(changes) do
        local was = touched[c.t .. "\0" .. c.key]
        if was and (was == true or c.field == nil or was[c.field])
            or about(c.t, c.key, before[c.t][c.key], ns.db[c.t][c.key]) then
            return true
        end
    end
    return false
end

-- An action's changes part of the long action going on, each row and field marked (joins).
local function join(changes)
    local touched = session.touched
    for _, c in ipairs(changes) do
        session.changes[#session.changes + 1] = c
        local key = c.t .. "\0" .. c.key
        if c.field == nil then
            touched[key] = true
        elseif touched[key] ~= true then
            touched[key] = touched[key] or {}
            touched[key][c.field] = true
        end
    end
end

-- `fn(...)` done as one action of the player's, `kind` saying what it is (L.ACT_<kind>) and `name` which element (its
-- name before; with none, the one `fn` gives back, made by it); its results given back. Inside another, part of that
-- one; while a long action goes on (History.Begin), part of it when it's of it (joins), else a step of its own. One
-- that fails changes nothing (attempt) and gives nothing back.
function History.Do(kind, name, fn, ...)
    if depth > 0 or not ns.db then
        return fn(...)
    end
    local label = labelOf(name)
    local ok, a, b, before = attempt(fn, ...)
    if not ok then
        return
    end
    local changes = diff(before)
    if changes then
        -- the player arranged the bar: each item's place its own width again (UI/Hub/InfoBar.lua's places)
        ns.InfoBar.Forget()
        if session and joins(changes, before) then
            join(changes)
        else
            label = label or labelOf(a) or labelOf(name) or "?"
            -- element: the one acted on (the one made, for a creation), lit where an undo or a redo leaves it
            push(kind, label, changes, type(name) == "string" and name or type(a) == "string" and a or nil)
        end
    end
    return a, b
end

-- A long action (UI/Hub/FolderEditor.lua: a folder set while its editor is open, each change seen at once; Ikar
-- 2026-12-09, "each modification close the menu ... maybe let's have a small setting menu that open next to the
-- folder"): begun, the actions done till it ends that are of it are one step, `kind` on element `name`; `about(t, key,
-- was, now)` says which (a row of saved table `t` changed from `was` to `now`; every one with none), any other done
-- meanwhile a step of its own (joins). What changes meanwhile by no action (the padlock, a toggle macro switched on:
-- the review of 2026-12-10) isn't part of it, as of any step. False when one is going on already, or with no saved
-- data.
function History.Begin(kind, name, about)
    if session or not ns.db then
        return false
    end
    session = { kind = kind, name = name, label = labelOf(name), about = about, changes = {}, touched = {} }
    return true
end

-- Whether a long action is going on.
function History.Going()
    return session ~= nil
end

-- What a long action is called: its element's name as it began (renamed in it, it's undone by its name before, as a
-- renaming is).
local function named(s)
    return s.label or labelOf(s.name) or "?"
end

-- The long action ended: what it changed one step to undo. Whether it changed anything.
function History.Finish()
    local s = session
    session = nil
    if not (s and ns.db and #s.changes > 0) then
        return false
    end
    ns.InfoBar.Forget()
    push(s.kind, named(s), s.changes, s.name)
    return true
end

-- What undoing and doing again would do, for the menus: their texts, nil with none. A long action that changed
-- something is what an undo takes back first (settled: ended, it's the last step), and nothing is then done again (its
-- step forgets those undone, as any new one): the menu had offered the step before it, and a redo that did nothing.
function History.Next()
    if session and #session.changes > 0 then
        return string.format(L["ACT_" .. session.kind], named(session)), nil
    end
    local last, next = done[#done], undone[#undone]
    return last and last.text, next and next.text
end

-- Not during a fight (the game's line saying why) nor while something is dragged.
local function refused()
    return ns.CombatRefused() or ns.HubDrag.Current() ~= nil
end

-- The long action ended, all it changed put back as it was when it began, each module told: no step to undo. False
-- with none going on, or refused (a fight, a drag), when it goes on.
function History.Revert()
    if not session or refused() then
        return false
    end
    local changes = session.changes
    session = nil
    if ns.db and #changes > 0 then
        for i = #changes, 1, -1 do
            put(changes[i], changes[i].before)
        end
        redraw(changes)
    end
    return true
end

-- The saved tables changed whole by `fn`, by none of the player's actions on the bar (a set of settings applied:
-- Core/Sets.lua): done whole or not at all, what it changed drawn anew as an undo's is, each module told, and the
-- steps to undo forgotten, which were steps of what is no longer there. True once done; false when it failed (all
-- put back) or is refused (a fight, a drag).
function History.Replace(fn)
    if refused() then
        return false
    end
    local ok, _, _, before = attempt(fn)
    if not ok then
        return false
    end
    local changes = diff(before)
    wipe(done)
    wipe(undone)
    if changes then
        ns.SafeCall(redraw, changes)
    end
    -- a long action going on goes on from what the saved data says now, nothing of the set applied its own
    if session then
        wipe(session.changes)
        wipe(session.touched)
    end
    return true
end

-- An undo or a redo while a long action goes on: that one ended first, a step of its own the undo takes back; begun
-- again after (its editor still open), from what the saved data then says.
local function settled(fn)
    local s = session
    History.Finish()
    local ok = fn()
    History.Begin(s.kind, s.name, s.about)
    return ok
end

-- The last action undone; false with none, or refused.
function History.Undo()
    if refused() then
        return false
    elseif session then
        return settled(History.Undo)
    end
    local action = done[#done]
    if not action then
        return false
    end
    done[#done] = nil
    for i = #action.changes, 1, -1 do
        local c = action.changes[i]
        c.after = current(c)
        put(c, c.before)
    end
    undone[#undone + 1] = action
    redraw(action.changes)
    -- back where it was, which may be out of sight: lit there (UI/Hub/InfoBar.lua's Flash; nothing for one gone)
    ns.InfoBar.Flash(action.element)
    return true
end

-- The last undone done again; false with none, or refused.
function History.Redo()
    if refused() then
        return false
    elseif session then
        return settled(History.Redo)
    end
    local action = undone[#undone]
    if not action then
        return false
    end
    undone[#undone] = nil
    for _, c in ipairs(action.changes) do
        c.before = current(c)
        put(c, c.after)
    end
    done[#done + 1] = action
    redraw(action.changes)
    ns.InfoBar.Flash(action.element)
    return true
end

-- How many there are to undo and to do again, for the tests.
function History.Count()
    return #done, #undone
end

-- For the tests: as at login.
function History.Clear()
    wipe(done)
    wipe(undone)
    session = nil
end

local BINDINGS = { undo = History.Undo, redo = History.Redo }

-- The game's key bindings, under KaLi HUD (Bindings.xml): undo and redo, named once the languages have loaded.
BINDING_HEADER_KALIHUD = ns.TITLE
BINDING_NAME_KALIHUD_UNDO = ns.L.BINDING_UNDO
BINDING_NAME_KALIHUD_REDO = ns.L.BINDING_REDO

-- The keys bound in the game's key bindings, under KaLi HUD (Bindings.xml).
function KaLiHUD_Binding(action)
    if ns.db and BINDINGS[action] then
        ns.SafeCall(BINDINGS[action])
    end
end
