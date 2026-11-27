-- KaLi HUD's profile in the fake game, piece by piece (hud/tools/profile.py runs this after loading the addon; Ikar
-- 2026-11-27: "Do a full in depth analysis. Piece by piece ... Ideally, every allocation should be marked, known.
-- Don't let the garbage collector make you careless"). Each piece run with the collector stopped, every allocation
-- charged to the addon's line that made it (F.Trace, the family's fake's, tools/lua/fakewow.lua: a hook on each line
-- run, each call and each return, the memory read between two; what the fake game's own code allocates for the
-- addon's call, a game function's table or string, charged to the addon's line that called it, as the game's C would
-- be; the fake frames' setters charged to none; the hook's own left out). PROFILE_RESULTS:
-- each piece { name, total KB, the addon's lines { key "file:line", KB, runs } }, for profile.py to print with each
-- line's text. PROFILE_OUT: the lines it prints as they are.
local F = FakeWoW
PROFILE_OUT, PROFILE_RESULTS = {}, {}
local function print(text)
    PROFILE_OUT[#PROFILE_OUT + 1] = text
end

-- ---------- The tracer: the family's fake's (F.Trace, tools/lua/fakewow.lua), the lean scenario's too ----------
-- A piece traced and kept for profile.py: its name, its whole, its lines.
local function piece(name, fn)
    local ok, kb, runs, total = pcall(F.Trace, fn)
    if not ok then
        print("  ! the piece raised: " .. tostring(kb))
        kb, runs, total = {}, {}, 0
    end
    local list, attributed = {}, 0
    for key, v in pairs(kb) do
        list[#list + 1] = { key = key, kb = v, runs = runs[key] or 0 }
        attributed = attributed + v
    end
    table.sort(list, function(a, b)
        return a.kb > b.kb
    end)
    PROFILE_RESULTS[#PROFILE_RESULTS + 1] = { name = name, total = total, attributed = attributed, lines = list }
    return total
end

-- ---------- The pieces ----------
-- the game's tickers, kept to play a second passing (each at its own rate)
local tickers, newTicker = {}, C_Timer.NewTicker
C_Timer.NewTicker = function(every, fn, iterations)
    tickers[#tickers + 1] = { every = every, fn = fn }
    return newTicker(every, fn, iterations)
end
piece("login (ADDON_LOADED to the world entered, its timers run)", function()
    login()
end)
C_Timer.NewTicker = newTicker
local ns = KaLiHUDDev.ns
local function memory()
    collectgarbage("collect")
    collectgarbage("collect")
    return collectgarbage("count")
end
-- a character as worn in game, the lean scenario's: some twenty-five buffs and twenty talents (the game's data's own
-- spells, every twentieth known), where the fake's has hardly any
do
    local spells = {}
    for spell in pairs(ns.EFFECTS) do
        spells[#spells + 1] = spell
    end
    table.sort(spells)
    for i = 1, 25 do
        F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Buff " .. i, spellId = spells[i * 20], icon = 1,
            applications = 0, auraInstanceID = 7000 + i }
    end
    for i = 1, 20 do
        F.talents[#F.talents + 1] = { spell = spells[i * 20 + 7], rank = 1, ranks = 1 }
    end
    F.Fire("UNIT_AURA", "player")
    F.Fire("CHARACTER_POINTS_CHANGED")
    F.RunTimers()
end
print(string.format("== After login: %.0f KB in all (the fake game's with it)", memory()))

-- `span` seconds of the game with nothing happening: each ticker as many times as it ticks in them (one of a minute
-- not in a second's)
local ticket = { cancelled = false, Cancel = function() end }
local function passing(span)
    for _, t in ipairs(tickers) do
        for _ = 1, math.floor(span / (t.every or 1) + 0.5) do
            t.fn(ticket)
        end
    end
    F.RunTimers()
end
local function second()
    passing(1)
end
second()
piece("a second, nothing happening (the tickers of a second and less, at their rates)", second)
passing(60)
piece("a minute, nothing happening (" .. #tickers .. " tickers at their rates)", function()
    passing(60)
end)
-- a frame passing: each frame's script the game runs each frame (OnUpdate), and the hooks on it, once (Blizzard's own
-- with the addon's hooks on them: the calendar's; the addon's own, Edit Mode's or a drag's, while they run)
local updating = {}
for _, frame in ipairs(F.frames) do
    if frame.scripts.OnUpdate or frame.hooks.OnUpdate then
        updating[#updating + 1] = frame
    end
end
local function frameOnce()
    for _, frame in ipairs(updating) do
        F.RunScript(frame, "OnUpdate", 0.016)
    end
end
frameOnce()
piece("a frame passing (" .. #updating .. " frames' OnUpdate and the hooks on them)", frameOnce)
-- the minimap under the pointer and left (its pockets and ring shown while it is)
local function mapHovered()
    F.RunScript(Minimap, "OnEnter")
    F.RunTimers()
    F.RunScript(Minimap, "OnLeave")
    F.RunTimers()
end
mapHovered()
piece("the minimap hovered and left", mapHovered)

-- each event the addon's frames listen to, once, as the game sends it in play (a unit's for the player's)
local events = {}
for _, frame in ipairs(F.frames) do
    for event in pairs(frame.events or {}) do
        events[event] = true
    end
end
local skip = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true,
    PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true, ADDON_ACTION_BLOCKED = true,
    ADDON_ACTION_FORBIDDEN = true, UI_SCALE_CHANGED = true, DISPLAY_SIZE_CHANGED = true, EDIT_MODE_LAYOUTS_UPDATED = true }
local names = {}
for event in pairs(events) do
    if not skip[event] then
        names[#names + 1] = event
    end
end
table.sort(names)
local byEvent = {}
for _, event in ipairs(names) do
    local args = event:find("^UNIT_") and { "player" } or event:find("^BAG_UPDATE$") and { 0 } or {}
    local fire = function()
        F.Fire(event, unpack(args))
        F.RunTimers()
    end
    fire()
    byEvent[#byEvent + 1] = { event = event, kb = piece("event " .. event, fire) }
end
table.sort(byEvent, function(a, b)
    return a.kb > b.kb
end)
print("== Each event once, what the addon allocates for it (KB), the most first")
for i, e in ipairs(byEvent) do
    if i > 40 then
        break
    end
    print(string.format("  %8.1f  %s", e.kb, e.event))
end

-- each of the bar's items hovered (its tooltip shown and gone)
local hovered = 0
piece("each item of the bar hovered once (its tooltip)", function()
    for _, e in ipairs(ns.Hub.Entries()) do
        local b = ns.HubButtons.Get(e.name)
        if b and b:IsVisible() and e.side ~= "folder" and b.scripts and b.scripts.OnEnter then
            F.RunScript(b, "OnEnter")
            F.RunScript(b, "OnLeave")
            hovered = hovered + 1
        end
    end
    F.RunTimers()
end)
print("== Bar items hovered: " .. hovered)

-- each folder opened then shut
local folders = ns.Folders.List()
piece("each folder opened then shut (" .. #folders .. ")", function()
    for _, id in ipairs(folders) do
        ns.Folders.SetOpen(id, true)
        F.RunTimers()
        ns.Folders.SetOpen(id, false)
        F.RunTimers()
    end
end)

-- a fight begun and ended
piece("a fight begun and ended", function()
    F.EnterCombat()
    F.RunTimers()
    F.LeaveCombat()
    F.RunTimers()
end)

-- the bar's menu, opened by a right click
piece("the bar's menu opened", function()
    F.RunScript(ns.InfoBar.frame, "OnMouseUp", "RightButton")
    F.RunTimers()
end)

-- the attributes: their folder open, an item under the pointer, every line worked out, and gone
F.items[3001] = { class = 4, subclass = 4, equip = "INVTYPE_CHEST" }
F.itemStats[61] = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_AGILITY_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 10,
    ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 10, ITEM_MOD_ATTACK_POWER_SHORT = 20,
    ITEM_MOD_HIT_RATING_SHORT = 10, ITEM_MOD_CRIT_RATING_SHORT = 10, ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 10,
    ITEM_MOD_SPELL_POWER_SHORT = 10, RESISTANCE0_NAME = 100, RESISTANCE2_NAME = 10 }
local chest = "|cffffffff|Hitem:3001:::::::::60:::::|h[Objet 61]|h|r"
local function hover()
    F.Hover("Item", { id = 3001, hyperlink = chest })
    F.RunTimers()
end
local function gone()
    F.RunScript(GameTooltip, "OnHide")
    F.RunTimers()
end
ns.StatCard.Unpin()
ns.Folders.SetOpen(ns.Folders.ByRole("stats"), true)
F.RunTimers()
piece("the attributes' folder open, a second passing", second)
-- a value that changes, its folder open: the strength a point more at each event (a buff, a level), its line drawn
-- again and the folder laid out again
do
    local unitStat, more = UnitStat, 0
    UnitStat = function(unit, i)
        local base, stat, pos, neg = unitStat(unit, i)
        if i == 1 and type(stat) == "number" then
            return base, stat + more, pos, neg
        end
        return base, stat, pos, neg
    end
    local change = function()
        more = more + 1
        F.Fire("UNIT_STATS", "player")
        F.RunTimers()
    end
    change()
    piece("the attributes' folder open, the strength changed (UNIT_STATS)", change)
    UnitStat = unitStat
    F.Fire("UNIT_STATS", "player")
    F.RunTimers()
end
hover()
gone()
piece("the attributes: an item under the pointer, every line worked out, and gone", function()
    hover()
    gone()
end)
piece("every line of the attributes read anew, the character too (an option changed: Stats.Refresh)", function()
    ns.Stats.Refresh()
end)
ns.Folders.SetOpen(ns.Folders.ByRole("stats"), false)
F.RunTimers()

-- the time of the hot paths, as before: their ms, the collector running
local rows = {}
local function measure(name, times, fn)
    fn()
    collectgarbage("collect")
    local t = os.clock()
    for _ = 1, times do
        fn()
    end
    rows[#rows + 1] = string.format("  %-62s %8.2f ms", name, (os.clock() - t) * 1000 / times)
end
ns.Folders.SetOpen(ns.Folders.ByRole("stats"), true)
F.RunTimers()
measure("the attributes: an item under the pointer, worked out, gone", 10, function()
    hover()
    gone()
end)
measure("a second, nothing happening", 10, second)
ns.Folders.SetOpen(ns.Folders.ByRole("stats"), false)
F.RunTimers()
print("== Time (the fake game's: Lua slower than the game's, its global lookups through a metatable)")
for _, row in ipairs(rows) do
    print(row)
end
