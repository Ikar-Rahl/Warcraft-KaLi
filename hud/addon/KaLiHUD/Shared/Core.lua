-- Copied from shared/addon/Core.lua by tools/sync_shared.py: edit the source, not this copy.
-- The namespace's core, shared by the KaLi addons: events, guarded calls, deferred work, chat, the combat refusal, and
-- what saved data needs (finite numbers, copies). The addon's own Core/Init.lua loads first and says who it is
-- (ns.TITLE, ns.SHORT, ns.SLASH); everything else hangs from ns. ns.G, the game's strings, is its Locale.lua's.
local ADDON, ns = ...

ns.ADDON = ADDON
ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "dev"

-- The account-wide saved table for debugging, <Addon>DevDB, once the game has loaded it. A file that holds anything
-- else there (a damaged one) has none until Debug.Init makes one: every event is traced before its handlers run, the
-- one that loads the saved data too, and indexing a number stopped them all (the review of 2026-12-21).
function ns.DevDB()
    local d = _G[ADDON .. "DevDB"]
    return type(d) == "table" and d or nil
end

-- Events: one frame, any number of handlers per event, each run guarded so one failure can't stop the others.
local handlers = {}
-- Frames start without a parent: SmartNavigationMixin hooks CreateFrame and rebuilds the caller's button groups.
local eventFrame = CreateFrame("Frame", nil, nil)

-- Events this client refused to register, in the order asked: a patch took them away, or renamed them.
local missingEvents = {}

-- The game raises an error for an event it doesn't know, and its docs give the call a result, false for one it
-- refuses otherwise. One event gone with a patch mustn't take the rest of a start-up function with it: the handler is
-- kept, never called, and the API check names the event.
function ns.On(event, fn)
    local list = handlers[event]
    if not list then
        list = {}
        handlers[event] = list
        local ok, registered = pcall(eventFrame.RegisterEvent, eventFrame, event)
        if not ok or registered == false then
            missingEvents[#missingEvents + 1] = event
        end
    end
    list[#list + 1] = fn
end

-- (while its event is being sent, a handler taken off is blanked, false in its place, and the list tidied once the
-- sending is over, Fire's: none after it skipped, nothing copied)
local firing, blanked = {}, {}
-- The handlers that take an event's payload as it came (ns.OnRaw), by event: the same function, a plain handler of
-- another, gets that one's without what was hidden; taken off by ns.Off (the review of 2026-12-07).
local raw = {}
local function tidy(event)
    local list = handlers[event]
    if not list then
        return
    end
    for i = #list, 1, -1 do
        if list[i] == false then
            table.remove(list, i)
        end
    end
    if #list == 0 then
        handlers[event] = nil
        pcall(eventFrame.UnregisterEvent, eventFrame, event)
    end
end
function ns.Off(event, fn)
    local list = handlers[event]
    if not list then
        return
    end
    for i = #list, 1, -1 do
        if list[i] == fn then
            list[i] = false
        end
    end
    if raw[event] then
        raw[event][fn] = nil
    end
    if (firing[event] or 0) > 0 then
        blanked[event] = true
    else
        tidy(event)
    end
end

function ns.MissingEvents()
    return missingEvents
end

local eventCounts = {} -- since login, for the diagnostics and the report

function ns.EventCounts()
    return eventCounts
end

-- An event's payload as its handlers get it: each value as it came, but nil in place of one the game hid, and of a
-- table it hid anything in, looked at four levels down: an aura's points, in UNIT_AURA's list of those added, the
-- deepest a payload holds (the review of 2026-12-07: three let a hidden point through). A table hidden in part is
-- unreadable as a whole, nil, which a handler takes for "can't read it now", as it takes ns.Plain's nil: the player's aura
-- changes come hidden as a fight starts, before PLAYER_REGEN_DISABLED, and testing a hidden isFullUpdate was an error
-- for a player (2026-12-06). Nothing is made when nothing is hidden. The offline checks fail an event the API docs
-- mark as possibly hidden that reaches a handler without it (tools/kali/checks.py).
local function shown(v, depth)
    if issecretvalue(v) then
        return false
    end
    if type(v) ~= "table" then
        return true
    end
    if issecrettable and issecrettable(v) then
        return false
    end
    if depth > 0 then
        for _, field in pairs(v) do
            if not shown(field, depth - 1) then
                return false
            end
        end
    end
    return true
end
local DEPTH = 4
local function anyHidden(n, v, ...)
    if n == 0 then
        return false
    end
    if not shown(v, DEPTH) then
        return true
    end
    return anyHidden(n - 1, ...)
end
local function unhidden(n, v, ...)
    if n == 0 then
        return
    end
    if not shown(v, DEPTH) then
        v = nil
    end
    return v, unhidden(n - 1, ...)
end
local function hides(...)
    return issecretvalue ~= nil and anyHidden(select("#", ...), ...)
end
function ns.Payload(...)
    if hides(...) then
        return unhidden(select("#", ...), ...)
    end
    return ...
end
-- Since login, by event, how many payloads came with something hidden: which events the game does hide, and how
-- often, in a player's play, for the report (2026-12-07: what the docs say it may hide, a player's game says it does).
local hiddenCounts = {}
function ns.HiddenCounts()
    return hiddenCounts
end
-- A handler that tells a value the game hid from one that never came (the chat's: a line whose sender is hidden, just
-- after the player sent one, is the player's own) takes the payload as it came, and reads each value through
-- ns.Plain. Every other one gets it through ns.Payload.
function ns.OnRaw(event, fn)
    raw[event] = raw[event] or {}
    raw[event][fn] = true
    ns.On(event, fn)
end

-- The handlers there as it starts, each once: one added meanwhile waits for the next time (the loop's end read once),
-- one taken off is blanked (ns.Off), the list tidied after. Nothing is made: a copy of the list had been, at every
-- event (the profile of 2026-11-27); the payload without what the game hid, only when it hid something.
local function deliver(list, event, plain, ...)
    firing[event] = (firing[event] or 0) + 1
    local rawOnes = raw[event]
    for i = 1, #list do
        local fn = list[i]
        if fn then
            if plain and not (rawOnes and rawOnes[fn]) then
                ns.SafeCall(fn, event, unpack(plain, 1, plain.n))
            else
                ns.SafeCall(fn, event, ...)
            end
        end
    end
    firing[event] = firing[event] - 1
    if firing[event] == 0 and blanked[event] then
        blanked[event] = nil
        tidy(event)
    end
end
-- The payload without what the game hid, for the handlers, counted for the report: nil when nothing was. Looked at
-- twice when something was, to find it, then to take it out (three times, the review of 2026-12-07 found).
local function plainOf(event, ...)
    if hides(...) then
        hiddenCounts[event] = (hiddenCounts[event] or 0) + 1
        return { n = select("#", ...), unhidden(select("#", ...), ...) }
    end
end
-- The payload when looking at it failed (the error kept as any other's, ns.SafeCall's), where it had stopped every
-- handler (the review of 2026-12-07): each value the game says is plain kept, a table nil.
local function plainValues(n, v, ...)
    if n == 0 then
        return
    end
    local ok, hidden = pcall(issecretvalue, v)
    if not ok or hidden ~= false or type(v) == "table" then
        v = nil
    end
    return v, plainValues(n - 1, ...)
end
local function bare(...)
    return { n = select("#", ...), plainValues(select("#", ...), ...) }
end
-- The payload as the handlers get it: plainOf's, or bare's where looking at it failed.
local function handed(event, ...)
    local ok, plain = ns.SafeCall(plainOf, event, ...)
    if not ok then
        plain = bare(...)
    end
    return plain
end
-- An event's payload as a handler of it gets it, for a frame of an addon's own that sends events as ns.Fire does
-- (KaLi HUD's, the player's alone: UI/Hub/Infos/Infos.lua), looking at it failed too (the review of 2026-12-07: none of
-- that event's handlers ran).
function ns.PayloadOf(event, ...)
    local plain = handed(event, ...)
    if plain then
        return unpack(plain, 1, plain.n)
    end
    return ...
end
-- The handlers get the payload with nothing the game hid in it (ns.Payload), but for ns.OnRaw's; the debug log, as it
-- came.
function ns.Fire(event, ...)
    local list = handlers[event]
    if not list then
        return
    end
    eventCounts[event] = (eventCounts[event] or 0) + 1
    if ns.Debug then
        ns.Debug.TraceEvent(event, ...)
    end
    deliver(list, event, handed(event, ...), ...)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    ns.Fire(event, ...)
end)

-- A game function that may be missing from this client or fail on odd input: its first three results, or nothing.
function ns.Call(fn, ...)
    if type(fn) ~= "function" then
        return nil
    end
    local ok, a, b, c = pcall(fn, ...)
    if ok then
        return a, b, c
    end
end

-- The colon after the addon's name, in the player's language: the game's own (HEADER_COLON), which French writes after
-- a no-break space and the other languages without one (Ikar 2026-11-21: "with each language it own rules").
function ns.Colon()
    return ns.G and ns.G("HEADER_COLON", ":") or ":"
end

function ns.Say(msg)
    print("|cffffd200" .. ns.TITLE .. ns.Colon() .. "|r " .. tostring(msg))
end

-- What an error in a guarded call does: kept with its stack (ns.Debug), given back.
local function failed(err)
    if ns.Debug then
        ns.Debug.Error(err, debugstack and debugstack(2) or debug.traceback())
    end
    return err
end

-- Runs fn and reports an error instead of letting it escape. Returns ok, then fn's results. Nothing is made at each
-- call (the profile of 2026-11-27: a table and two functions each time, under every event and every guarded draw):
-- fn and its arguments wait in these for the one function the guard runs, which reads them at once and lets them go,
-- so a guarded call inside fn has its own; fn called with as many as it was given, as it was. More than six (a chat
-- message's eighteen values) wait in `stash`, made once, each taken out as it is handed on (they had a table and a
-- function made at each, every chat message: the review of 2026-12-01).
local callFn, callN, c1, c2, c3, c4, c5, c6
local stash = {}
local function take(i, n)
    if i > n then
        return
    end
    local v = stash[i]
    stash[i] = nil
    return v, take(i + 1, n)
end
local function runMany()
    local fn, n = callFn, callN
    callFn = nil
    return fn(take(1, n))
end
local function runCall()
    local fn, n, x1, x2, x3, x4, x5, x6 = callFn, callN, c1, c2, c3, c4, c5, c6
    callFn, c1, c2, c3, c4, c5, c6 = nil, nil, nil, nil, nil, nil, nil
    if n == 0 then
        return fn()
    elseif n == 1 then
        return fn(x1)
    elseif n == 2 then
        return fn(x1, x2)
    elseif n == 3 then
        return fn(x1, x2, x3)
    elseif n == 4 then
        return fn(x1, x2, x3, x4)
    elseif n == 5 then
        return fn(x1, x2, x3, x4, x5)
    end
    return fn(x1, x2, x3, x4, x5, x6)
end
function ns.SafeCall(fn, ...)
    local n = select("#", ...)
    if n > 6 then
        for i = 1, n do
            stash[i] = (select(i, ...))
        end
        callFn, callN = fn, n
        return xpcall(runMany, failed)
    end
    callFn, callN = fn, n
    c1, c2, c3, c4, c5, c6 = ...
    return xpcall(runCall, failed)
end

-- A handler the game runs every frame (a frame's OnUpdate). An error in one comes back every frame, thousands a
-- minute (KaLi HUD kept 6,000 of one in a session, 2026-11-13). Set through here, the first error is kept as any other
-- and takes the handler off its frame; after(frame), if given, then leaves things as they should stand without it.
-- Setting it again, as the next animation or the next drag does, tries again; fn nil takes it off. Nothing is made
-- each frame: what the handler was called with waits in these three for the guarded call.
local frameFn, frameSelf, frameElapsed
local function runFrame()
    return frameFn(frameSelf, frameElapsed)
end
local frameFailed = failed
function ns.EveryFrame(frame, fn, after)
    if not fn then
        frame:SetScript("OnUpdate", nil)
        return
    end
    frame:SetScript("OnUpdate", function(self, elapsed)
        frameFn, frameSelf, frameElapsed = fn, self, elapsed
        if not xpcall(runFrame, frameFailed) then
            self:SetScript("OnUpdate", nil)
            if after then
                ns.SafeCall(after, self)
            end
        end
    end)
end

-- A handler the game runs on the player's doing (a frame's script, a hook on one of the game's functions, a menu's
-- entry): fn under the same guard, its first six arguments passed on and its first three results given back. An error
-- there went to the game's own handler alone, and neither the addon's log nor its bug report had it (KaLi HUD's review
-- of 2026-11-18). Nothing is made at each call: what the handler was called with waits in these six for the guarded
-- call, as above; a handler called from inside itself has read its own by then.
function ns.Guarded(fn)
    local a1, a2, a3, a4, a5, a6
    local function run()
        return fn(a1, a2, a3, a4, a5, a6)
    end
    return function(b1, b2, b3, b4, b5, b6)
        a1, a2, a3, a4, a5, a6 = b1, b2, b3, b4, b5, b6
        local ok, r1, r2, r3 = xpcall(run, frameFailed)
        a1, a2, a3, a4, a5, a6 = nil, nil, nil, nil, nil, nil
        if ok then
            return r1, r2, r3
        end
    end
end

-- Work asked for many times in one frame runs once, on the next frame: the first asking's, in the order asked. One
-- timer a frame for them all, its function made once (the profile of 2026-11-27: a function made at each asking, a
-- hundred a hover of the attributes); what is asked while they run waits for the next frame, as it did.
local pending, queue, spare, queued = {}, {}, {}, false
local function runLater()
    queued = false
    local list = queue
    queue, spare = spare, list
    for i = 1, #list do
        local key = list[i]
        list[i] = nil
        local fn = pending[key]
        pending[key] = nil
        ns.SafeCall(fn)
    end
end
function ns.Later(key, fn)
    if pending[key] then
        return
    end
    pending[key] = fn
    queue[#queue + 1] = key
    if not queued then
        queued = true
        C_Timer.After(0, runLater)
    end
end

-- In a fight, from its first moment to its last. The game sends PLAYER_REGEN_DISABLED just before the fight's lockdown
-- starts: while that event is handled InCombatLockdown() still says no, so what is drawn then by asking it shows no
-- fight (the settings dialog kept its rows lit as a fight began). What an addon may do is InCombatLockdown()'s to say;
-- what it shows asks this. Registered first, so it holds for every other handler of the two events.
local fighting = false
ns.On("PLAYER_REGEN_DISABLED", function()
    fighting = true
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    fighting = false
end)
function ns.InCombat()
    return fighting or InCombatLockdown() == true
end

-- A value the game may hide from addons, a "secret" value: a unit's name or GUID where identities are restricted, its
-- speed in a fight. A hidden value can be kept and passed on, but comparing it, joining it to text or looking inside
-- it is an error, so every read of one goes through here first: each value as it is, or nil in place of a hidden one.
-- The offline checks fail a call the API docs mark as possibly secret that doesn't (tools/kali/checks.py).
local function plain(n, v, ...)
    if n == 0 then
        return
    end
    if issecretvalue and issecretvalue(v) then
        v = nil
    end
    return v, plain(n - 1, ...)
end
function ns.Plain(...)
    return plain(select("#", ...), ...)
end

-- In a fight the game's windows don't open from an addon: true then, with the game's own error line, so the click
-- says why instead of doing nothing.
function ns.CombatRefused()
    if not InCombatLockdown() then
        return false
    end
    if UIErrorsFrame and UIErrorsFrame.AddExternalErrorMessage then
        UIErrorsFrame:AddExternalErrorMessage(ns.G("ERR_NOT_IN_COMBAT", "In combat"))
    end
    return true
end

-- ---------- Saved data ----------

-- A number a saved file can hold, read from how it prints, not by comparing it: the game's Lua compares nan as equal
-- to itself and to everything (KaLi Recipe's /kr test in game, 2026-11-10), so `v == v` and `v < math.huge` let it
-- through. A finite number prints with digits, a point, e and signs only; nan and inf print with letters or # ("nan",
-- "-nan(ind)", "inf", "1.#INF", "-1.#IND"), whatever the C library. The offline checks fail a value compared with
-- itself in the addons' code.
function ns.Finite(v)
    return type(v) == "number" and not tostring(v):find("[^%d%.,eE%+%-]")
end
local finite = ns.Finite

-- A copy all the way down; a table met twice is copied once.
function ns.DeepCopy(v, seen)
    if type(v) ~= "table" then
        return v
    end
    seen = seen or {}
    if seen[v] then
        return seen[v]
    end
    local copy = {}
    seen[v] = copy
    for k, val in pairs(v) do
        copy[ns.DeepCopy(k, seen)] = ns.DeepCopy(val, seen)
    end
    return copy
end

-- How many keys a table holds; 0 for anything else.
function ns.Count(t)
    local n = 0
    if type(t) == "table" then
        for _ in pairs(t) do
            n = n + 1
        end
    end
    return n
end

-- Before the game writes a saved table: a number it can't write back as one (nan, inf), as a key or a value, would
-- make the whole file unreadable, so none stays, all the way down. Returns how many were taken out.
function ns.DropNonFinite(t, seen)
    seen = seen or {}
    if type(t) ~= "table" or seen[t] then
        return 0
    end
    seen[t] = true
    local n = 0
    for k, v in pairs(t) do
        if (type(k) == "number" and not finite(k)) or (type(v) == "number" and not finite(v)) then
            t[k] = nil
            n = n + 1
        elseif type(v) == "table" then
            n = n + ns.DropNonFinite(v, seen)
        end
    end
    return n
end
