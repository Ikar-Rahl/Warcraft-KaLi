-- KaLi HUD's attributes: the regenerations, a figure for each state. Its head takes what it uses of the files before
-- it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, Stats = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.Stats
local number, hasMana, Tried, iconed = Shared.number, Shared.hasMana, Shared.Tried, Shared.iconed
local spellIcon, fixedPoints, spellName, nameOf = Shared.spellIcon, Shared.fixedPoints, Shared.spellName, Shared.nameOf
local sourcesOf, signed, UNKNOWN, ask, bare = Shared.sourcesOf, Shared.signed, Shared.UNKNOWN, Shared.ask, Shared.bare
local MISTAKE, WAS_HEX, WOULD_HEX, ARROW = Shared.MISTAKE, Shared.WAS_HEX, Shared.WOULD_HEX, Shared.ARROW
local mergeRows, tallyWith, STAT_BY_KEY = Shared.mergeRows, Shared.tallyWith, Shared.STAT_BY_KEY

-- ---------- The regenerations, a figure for each state (Ikar 2026-11-23: "A, a table, and everything per 5s")
-- ---------- Each source of the mana's or the health's regeneration in each state the game splits it by, every figure
-- per 5 s as its sheet's own, cut to a whole as it writes them (the mana's a second's, to a tenth, with the option:
-- "Add an option to show mana as per second in the settigns menu"): the mana out of casting and in it (the 5 s after
-- spending mana, when the spirit's stops: the game's own « hors incantation »), the health standing, seated or lying
-- down (the spirit's a third more, the sheet's standing figure three quarters of GetHealthRegenFromSpirit's: asked, the
-- original server's a half; what is being eaten with it) and in a fight (Tried.HealthStanding: which of them the game's
-- figure holds). A share kept while casting or in a fight (134, 116) in that state's column alone, with what it comes
-- to. Under « En plus du chiffre du jeu », what an aura gives by itself every few seconds, which the game's figures
-- don't count (Data/Effects.lua's PERIODIC: Blessing of Wisdom, Mana Spring Totem, Mana Tide, the soups, a HoT; the
-- camp's well, from its tooltip, Stats.HiddenParts), its own rhythm under its name when it isn't 5 s (the review of
-- 2026-11-23: the camp's well had been the one said of 56 such spells). At the foot the totals, what the line and the
-- head show ("everything per 5s"), the game's own under the head.
do
    local MANA_STATES, HEALTH_STATES = { "out", "cast" }, { "stand", "seat", "fight" }
    -- not in that state: the game's dash, grey
    local NONE = Infos.Color("–", "ff808080")
    local EPSILON = 1e-6

    function Stats.PerSecond()
        return ns.db ~= nil and type(ns.db.options) == "table" and ns.db.options.manaPerSecond == true
    end
    -- the regenerations drawn as a table: the mana's while the character has mana, the health's
    function Stats.IsRegen(s)
        return s.key == "HEALTH_REGEN" or s.key == "REGEN" and hasMana()
    end
    -- A figure of `key`'s in its unit: per 5 s cut to a whole, a second's to a tenth.
    local function figure(key, v)
        if key == "REGEN" and Stats.PerSecond() then
            return Format.Decimal(v / 5, 1)
        end
        return number(floor(v + EPSILON))
    end
    -- one that changes the value: signed, green or red
    local function plus(key, v)
        return signed(v, figure(key, v))
    end
    -- a state first, the other in brackets: casting, or a fight, the sheet's first
    function Stats.RegenText(key, states, values)
        local first = states[#states == 2 and 2 or 3]
        return string.format("%s (%s)", figure(key, values[first]), figure(key, values[states[1]]))
    end

    -- An aura's points for one of its spell's effects (pointOf's numbering); nil where it gives none.
    local function auraPoint(aura, count, auras, index, place)
        local points = ns.Plain(aura.points)
        local v
        if type(points) == "table" then
            if #points >= count then
                v = points[index + 1]
            elseif #points == auras then
                v = points[place + 1]
            end
        end
        v = ns.Plain(v)
        return type(v) == "number" and v ~= 0 and v or nil
    end

    -- What `spell` gives by itself every few seconds of `key`'s (24 the mana's; 8, 20 and 84 the health's): each effect
    -- { per5, every, amount, eating, ofMost }, its amount the aura's own, else the data's where it's the same whoever
    -- casts it, else none (its question: a HoT's grows with its caster's healing); `ofMost`, a share of the most
    -- health.
    local function gainsOf(key, spell, aura)
        local known = ns.PERIODIC and ns.PERIODIC[spell]
        local count, auras, effects = (known or ""):match("^(%d+),(%d+);(.+)$")
        local out = {}
        for kind, index, place, period, fixed in (effects or ""):gmatch("(%d+):(%d+):(%d+):(%d+):([^;]*)") do
            kind = tonumber(kind)
            if (key == "REGEN") == (kind == 24) then
                local amount = aura and auraPoint(aura, tonumber(count), tonumber(auras), tonumber(index),
                    tonumber(place)) or fixedPoints(fixed)
                if amount and kind == 20 then
                    -- a share of the most health
                    local most = ns.Plain(UnitHealthMax("player"))
                    amount = type(most) == "number" and most * amount / 100 or nil
                end
                local every = tonumber(period) / 1000
                if amount ~= 0 then
                    out[#out + 1] = { per5 = amount and amount * 5 / every, every = every, amount = amount,
                        eating = kind == 84, ofMost = kind == 20 }
                end
            end
        end
        return out
    end

    -- Every such gain the character has now, and those `tried` would bring (a meal tried on a card kept open: its
    -- spells, the data's figures), each { name, per5, every, amount, eating, tip, tried, why }; none in a fight, the
    -- auras' points hidden then.
    -- Its auras those kept (Tried.Auras: the game's tables read once, as they change; the debuffs too, one that slows
    -- may heal: the simulated server, 2026-12-17), and what they give kept with the spells it comes from
    -- (Tried.GainsNow, Tried.gains: `seen`), read again once the auras kept are others (Tried.Check: a new list then),
    -- a fight begun or ended, the health's most changed (a share of it a tick) or the language; never with a camp's,
    -- whose text may change alone (Stats.HiddenParts). What is tried adds its own after them, theirs shared. The
    -- profile of 2026-11-27: each of the sheet's events read every buff again, a table of the game's and three of ours
    -- each, 18 KB an event with twenty-five buffs, twice for a caster; each item hovered, again.
    Tried.gains = {}
    function Tried.GainsNow(key)
        local auras, fight, most = Tried.Auras(), ns.InCombat(), ns.Plain(UnitHealthMax("player"))
        local kept = Tried.gains[key]
        if kept and kept.auras == auras and kept.fight == fight and kept.most == most and kept.locale == ns.LOCALE then
            return kept.list, kept.seen
        end
        local list, seen, camp = {}, {}, false
        if fight then
            return list, seen
        end
        for _, aura in ipairs(auras) do
            local spell = ns.Plain(aura.spellId)
            if spell then
                seen[spell] = true
                camp = camp or ns.HIDDEN_PARTS ~= nil and ns.HIDDEN_PARTS[spell] ~= nil
                local name = iconed(ns.Plain(aura.icon), ns.Plain(aura.name) or "?")
                local tip = { aura = ns.Plain(aura.auraInstanceID), spell = spell }
                for _, g in ipairs(gainsOf(key, spell, aura)) do
                    g.name, g.tip = name, tip
                    list[#list + 1] = g
                end
                -- the camp's, which its tooltip names: its well's mana
                if key == "REGEN" then
                    for _, part in ipairs(Stats.HiddenParts(aura) or Tried.NONE) do
                        local n = part.points[0]
                        if type(part.every) == "number" and part.every > 0 and type(n) == "number" and n > 0 then
                            list[#list + 1] = { name = iconed(spellIcon(part.spell),
                                string.format(L.STAT_CAMP_PART, part.name)), per5 = n * 5 / part.every,
                                every = part.every, amount = n, tip = { aura = tip.aura, spell = part.spell } }
                        end
                    end
                end
            end
        end
        for _, g in ipairs(list) do
            g.why = not g.per5 and string.format(L.STAT_WHY_CASTER, nameOf(g.name)) or nil
        end
        if not camp then
            kept = kept or {}
            Tried.gains[key] = kept
            kept.auras, kept.fight, kept.most, kept.locale, kept.list, kept.seen = auras, fight, most, ns.LOCALE, list,
                seen
        end
        return list, seen
    end
    -- (a share of the most health, by what is tried's change of it: the simulated server, 2026-12-16)
    local function followed(g)
        local most = g.ofMost and g.per5 and ns.Plain(UnitHealthMax("player"))
        local more = type(most) == "number" and most > 0 and Tried.Change("HEALTH") or 0
        if more == 0 then
            return g
        end
        local out, by = {}, 1 + more / most
        for k, v in pairs(g) do
            out[k] = v
        end
        out.per5, out.amount = g.per5 * by, g.amount * by
        return out
    end
    function Stats.Gains(key, tried)
        local now, seen = Tried.GainsNow(key)
        if type(tried) ~= "table" or ns.InCombat() then
            return now
        end
        local list = {}
        for i, g in ipairs(now) do
            list[i] = followed(g)
        end
        for _, spell in ipairs(tried.uses or Tried.NONE) do
            if not seen[spell] then
                for _, g in ipairs(gainsOf(key, spell, nil)) do
                    g.name, g.tried = iconed(tried.icon, tried.name or "?"), true
                    g.why = not g.per5 and string.format(L.STAT_WHY_CASTER, nameOf(g.name)) or nil
                    list[#list + 1] = g
                end
            end
        end
        return list
    end

    -- The health's as one stands, per 5 s. GetHealthRegen holds what the character did when the game last worked it
    -- out, and it works it out anew as something changes (a buff, gear), not as one sits down: standing, three quarters
    -- of what the spirit gives; seated or lying down, all of it and what is being eaten; nothing of it until the first
    -- change after a fight. (The probe in play, 2026-11-30: « Nourriture » +4.2 and +23 a second, the 21 and 115 per
    -- 5 s of its data, with a quarter of the spirit's more as one sat down to it; « Épines » -6.9, the spirit's share
    -- gone. Two cards of that day had « Autres +12 », a spirit's 47 and 45 taken for its 35 and 33; and what is eaten
    -- had been named under « En plus du chiffre du jeu », so added to a figure that had it.)
    -- Which of the three, by the spirit's part in it: what is left of the figure without what is eaten; where that fits
    -- none, or where a fight leaves some of it, by the tally (`t`, read where none is given): without what a fight
    -- leaves, the flat changes, but for one a share keeps the spirit's part in (the tally's flat changes then), its
    -- shares raising the part (a troll's: the 20 % more out of a fight and the 20 % kept in one hide each other). One
    -- that still fits none: seated where one eats or all of the part is in it. Kept by the figures it was read from.
    -- Returns the standing figure, what seated adds to it, what is eaten, what the shares multiply; nil in a fight.
    local held = {}
    local STANDING, SEATED, NOTHING = 0.75, 1, 0
    local function heldOf(own, part)
        for _, share in ipairs({ STANDING, SEATED, NOTHING }) do
            if math.abs(own - part * share) < 0.05 then
                return share
            end
        end
    end
    function Tried.HealthStanding(t)
        local a, b = ns.Plain(GetHealthRegen())
        local spirit = ns.Plain(GetHealthRegenFromSpirit())
        if ns.InCombat() or type(a) ~= "number" or type(b) ~= "number" then
            return nil
        end
        a, b, spirit = a * 5, b * 5, (type(spirit) == "number" and spirit or 0) * 5
        local eaten = 0
        for _, g in ipairs((Tried.GainsNow("HEALTH_REGEN"))) do
            eaten = eaten + (g.eating and g.per5 or 0)
        end
        if not (held.a == a and held.b == b and held.spirit == spirit and held.eaten == eaten) then
            local own, raise = a - eaten, 1
            local share = b == 0 and heldOf(own, spirit)
            if not share then
                t = t or select(2, tallyWith(STAT_BY_KEY.HEALTH_REGEN, nil))
                local flat, list = b, t and t.list or Tried.NONE
                raise = Tried.Raise(list)
                for _, e in ipairs(list) do
                    flat = e.keep and t.flat or flat
                end
                own = own - flat
                share = heldOf(own, spirit * raise)
                if not share and heldOf(own, spirit) then
                    share, raise = heldOf(own, spirit), 1
                end
                share = share or (eaten > 0 or own >= spirit * raise) and SEATED or STANDING
            end
            held.a, held.b, held.spirit, held.eaten, held.raise = a, b, spirit, eaten, raise
            held.stand = a - eaten - (share - STANDING) * spirit * raise
            held.more = (SEATED - STANDING) * spirit * raise
        end
        return held.stand, held.more, eaten, held.raise
    end

    -- `key`'s game figures per 5 s by state, the gains (Stats.Gains) and the totals with them, the line's and the
    -- head's; nil in a fight (the game hides its figures, the auras' points) or without mana. What is eaten is in the
    -- game's figure seated, what is tried of it not yet.
    -- `into`: the line's own, its tables filled again (Stats.RegenLine: three made at each of the sheet's events).
    function Stats.RegenTotals(key, tried, into)
        if ns.InCombat() then
            return nil
        end
        local a, b, more, eaten, raise
        if key == "REGEN" then
            a, b = ns.Plain(GetManaRegen())
            if not hasMana() or type(a) ~= "number" or type(b) ~= "number" then
                return nil
            end
        else
            a, more, eaten, raise = Tried.HealthStanding()
            b = select(2, ns.Plain(GetHealthRegen()))
            if not a then
                return nil
            end
        end
        local r = into or {}
        local game, totals = r.game or {}, r.totals or {}
        if key == "REGEN" then
            game.out, game.cast = a * 5, b * 5
        else
            game.stand, game.seat, game.fight = a, a + more + eaten, b * 5
        end
        r.raise = raise
        local states = key == "REGEN" and MANA_STATES or HEALTH_STATES
        local gains = Stats.Gains(key, tried)
        for _, state in ipairs(states) do
            local sum = floor(game[state] + EPSILON)
            for _, g in ipairs(gains) do
                if g.per5 and (not g.eating or g.tried and state == "seat") then
                    sum = sum + floor(g.per5 + EPSILON)
                end
            end
            totals[state] = sum
        end
        r.game, r.totals, r.gains, r.states = game, totals, gains, states
        return r
    end

    -- The line's text, all the character gets, and the game's own for the card's head where it differs (the card's
    -- alone: Stats.textOnly). Its totals its own, filled again (Tried.regenLine).
    Tried.regenLine = {}
    function Stats.RegenLine(key)
        local into = Tried.regenLine[key] or {}
        Tried.regenLine[key] = into
        local r = Stats.RegenTotals(key, nil, into)
        if not r then
            return nil
        end
        local total = Stats.RegenText(key, r.states, r.totals)
        if Stats.textOnly then
            return total
        end
        local own = Stats.RegenText(key, r.states, r.game)
        return total, own ~= total and string.format(L.STAT_GAME_FIGURE, own) or nil
    end

    -- The card's table of `s` from its tally `list` (sourcesOf's: out of casting, or standing): what the value stands
    -- on, the gear, the sets, the rest under « Bonus » with what is eaten, what's left; what the game doesn't count;
    -- the totals; each row a figure a state. `tried`: what is tried on a card kept open, its gains among them; `was`,
    -- the table as it is, whose leftover in casting or a fight is the value's as it is, the same in both (the game's
    -- figure doesn't change with what is only tried). Also what the named flat changes and the shares kept come to, for
    -- what would be. Nil while the game hides its figures.
    function Stats.RegenTable(s, list, tried, was)
        local key = s.key
        local r = Stats.RegenTotals(key, tried)
        if not r then
            return nil
        end
        local mana, states = key == "REGEN", r.states
        local inner = mana and "cast" or "fight"
        -- the spirit's part out of casting or standing, seated (the game's call, the sheet's three quarters); with the
        -- spirit tried, while the table tried is read (regenTried), the mana's and the health's
        local spirit
        if mana then
            spirit = Tried.ManaFromSpirit()
        else
            spirit = Tried.HealthFromSpirit()
        end
        spirit = (type(spirit) == "number" and spirit or 0) * 5
        local base = mana and spirit or spirit * 0.75
        -- by how much the shares of it raise it (Tried.RaiseNow; what is tried, as it is now)
        local raise = r.raise or was and was.raise
            or Tried.RaiseNow(key, select(2, tallyWith(s, nil)) or { list = Tried.NONE }, r.game.out) or 1
        -- what the shares kept come to: of the mana's as raised out of casting, all of it at the most; of the health's
        -- as one stands, past all of it too (the original servers hold the mana's at 100 % and not the health's: a
        -- troll's 20 % beside a trinket's 100); each the cut of their sum with those before it less theirs, so that
        -- they add up; whether a figure is missing or a share isn't worked out (no « Autres » then)
        local kept, keptShare, keptSum, named, open = {}, 0, 0, 0, false
        local function keep(e)
            local share = math.min(mana and 1 or math.huge, keptShare + e.keep)
            local sum = base * (mana and raise or 1) * share
            kept[e] = floor(sum + EPSILON) - floor(keptSum + EPSILON)
            return share, sum
        end
        for _, e in ipairs(list) do
            if e.keep then
                keptShare, keptSum = keep(e)
            end
            if not e.base and not e.other and not e.mistake then
                named = named + (type(e.points) == "number" and e.points or 0)
                open = open or e.share ~= nil or e.unsure == true
                    or (e.points == nil and e.share == nil and e.keep == nil)
            end
        end
        -- (a set's next bonus: what it would keep past them)
        local nexts = list.nexts or Tried.NONE
        for _, e in ipairs(nexts) do
            if e.keep then
                keep(e)
            end
        end
        local function cellsOf(e)
            local cells = {}
            for i, state in ipairs(states) do
                local parts = {}
                if e.points and e.points ~= 0 then
                    parts[#parts + 1] = plus(key, e.points)
                end
                if e.share and e.share ~= 0 and state ~= inner then
                    parts[#parts + 1] = signed(e.share, Format.Percent(e.share))
                end
                if e.keep and state == inner then
                    parts[#parts + 1] = Format.Percent(e.keep) .. " (" .. plus(key, kept[e] or 0) .. ")"
                end
                if e.unsure or (e.points == nil and e.share == nil and e.keep == nil) then
                    parts[#parts + 1] = ask(e.why)
                end
                cells[i] = #parts > 0 and table.concat(parts, " ") or NONE
                if e.next then
                    cells[i] = bare(cells[i])
                end
            end
            return cells
        end
        -- (what comes by itself every few seconds: what is eaten seated alone)
        local function gainCells(g)
            local cells = {}
            for i, state in ipairs(states) do
                if g.eating and state ~= "seat" then
                    cells[i] = NONE
                elseif g.per5 then
                    cells[i] = plus(key, g.per5)
                else
                    cells[i] = ask(g.why)
                end
            end
            return cells
        end
        local rows, gear, sets, rest, rests, extra = {}, {}, {}, {}, {}, {}
        for i, e in ipairs(list) do
            if e.base and not e.other and not e.mistake then
                -- the spirit's: out of casting or standing, seated a third more (RATIOS.HEALTH_REGEN says it), 0 in
                -- casting or a fight
                local cells = {}
                for n, state in ipairs(states) do
                    if state == "seat" then
                        cells[n] = figure(key, spirit)
                    elseif state == inner then
                        cells[n] = figure(key, 0)
                    else
                        cells[n] = figure(key, base)
                    end
                end
                rows[#rows + 1] = { left = e.name, cells = cells, tip = e.tip }
            elseif e.other or e.mistake then
                rests[#rests + 1] = e
            elseif e.kind == "set" then
                sets[#sets + 1] = e
            elseif e.kind == "gear" then
                gear[#gear + 1] = { e = e, i = i }
            else
                rest[#rest + 1] = e
            end
        end
        for _, e in ipairs(nexts) do
            sets[#sets + 1] = e
        end
        for _, g in ipairs(r.gains) do
            local into = g.eating and rest or extra
            into[#into + 1] = g
        end
        -- the gear by slot, as the other cards' (an item's own rows in their order)
        table.sort(gear, function(a, b)
            local sa, sb = a.e.slot or 99, b.e.slot or 99
            if sa ~= sb then
                return sa < sb
            end
            return a.i < b.i
        end)
        local function group(name, entries)
            if #entries == 0 then
                return
            end
            rows[#rows + 1] = { left = name, cells = {}, group = true }
            for _, x in ipairs(entries) do
                local e = x.e or x
                rows[#rows + 1] = { left = e.name, cells = e.eating and gainCells(e) or cellsOf(e), indent = true,
                    tip = e.tip or (e.slot and { slot = e.slot }) or nil, color = e.next and Infos.GREY or nil }
            end
        end
        group(L.STAT_GEAR, gear)
        group(L.STAT_SETS, sets)
        if (#rest > 0 or #rests > 0) and #rows > 0 then
            rows[#rows + 1] = { rule = true }
        end
        group(L.STAT_BONUS, rest)
        -- what's left: out of casting or standing the tally's (« Autres », the addon's mistake below 0); casting or in
        -- a fight the game's figure less what's named there, none beside a share not worked out or a figure missing
        local outer
        for _, e in ipairs(rests) do
            outer = (outer or 0) + (type(e.points) == "number" and e.points or 0)
        end
        local within
        if was then
            within = was.within
        elseif not open then
            local v = r.game[inner] - named - keptSum
            within = (v >= 0.5 or v <= -0.5) and floor(v + 0.5) or nil
        end
        if outer or within then
            local cells, wrong = {}, false
            for i, state in ipairs(states) do
                local v = state == inner and within or i == 1 and outer or nil
                if v and v < 0 then
                    wrong = true
                    cells[i] = Infos.Color(figure(key, v), Infos.BAD) .. " " .. ask(L.STAT_ADDON_ERROR_LESS)
                elseif v then
                    cells[i] = plus(key, v)
                else
                    cells[i] = ""
                end
            end
            rows[#rows + 1] = { left = wrong and L.STAT_ADDON_ERROR or L.STAT_OTHER, cells = cells, indent = #rest > 0,
                color = wrong and MISTAKE or Infos.GREY }
        end
        -- what the game's figures don't count, its rhythm under it when it isn't 5 s
        if #extra > 0 then
            rows[#rows + 1] = { rule = true }
            rows[#rows + 1] = { left = L.STAT_EXTRA, cells = {}, group = true }
            for _, g in ipairs(extra) do
                rows[#rows + 1] = { left = g.name, cells = gainCells(g), indent = true, tip = g.tip }
                if g.amount and math.abs(g.every - 5) > EPSILON then
                    rows[#rows + 1] = { left = string.format(L.STAT_RHYTHM, number(floor(g.amount + 0.5)),
                        number(g.every)), cells = {}, indent = 2, small = true, color = Infos.GREY }
                end
            end
        end
        rows[#rows + 1] = { rule = true }
        local cells = {}
        for i, state in ipairs(states) do
            cells[i] = figure(key, r.totals[state])
        end
        rows[#rows + 1] = { left = L.STAT_TOTAL, cells = cells, total = true }
        return { rows = rows, totals = r.totals, game = r.game, gains = r.gains, states = states, named = named,
            spirit = spirit, raise = raise, within = within,
            keptSum = keptSum, captions = mana and { L.STAT_COL_OUT_CAST, L.STAT_COL_CASTING }
                or { L.STAT_COL_STANDING, L.STAT_COL_SEATED, L.STAT_COL_FIGHT } }
    end

    -- What `what` would make of the table of `s` (its tally `list`; `would`, wouldBe's): the table now, the table
    -- tried, each state's total; no totals where nothing of it would change. Out of casting or standing by what the
    -- tally would change, casting or in a fight by what the flat changes and the shares kept would, and the gains
    -- tried. With them why the totals can't be said: a gain tried of no known figure, which they leave out (its row
    -- asks it). `what` with the attributes' changes (Tried.With's): the table tried read with it in place
    -- (Tried.would), the spirit's share and what is kept of it while casting the spirit tried's (Tried.ManaFromSpirit).
    local function regenTried(s, list, what, would)
        local now = Stats.RegenTable(s, list or {}, nil)
        local tried
        if now and what then
            local was = Tried.would
            Tried.would = what
            local ok, t = pcall(Stats.RegenTable, s, would and would.list or list or {}, what, now)
            Tried.would = was
            if not ok then
                error(t, 0)
            end
            tried = t
        end
        -- (nothing of it would change)
        local moves = tried and (would ~= nil or #tried.gains > #now.gains)
        for state, v in pairs(tried and tried.totals or Tried.NONE) do
            moves = moves or v ~= now.totals[state]
        end
        if not moves then
            return now
        end
        local inner = s.key == "REGEN" and "cast" or "fight"
        local totals = {}
        for i, state in ipairs(tried.states) do
            local change = state == inner and (tried.named - now.named + tried.keptSum - now.keptSum)
                or (would and would.delta or 0)
            -- (seated, the spirit's part whole where standing has three quarters of it: RegenTotals' seat)
            if state == "seat" then
                change = change + (tried.spirit - now.spirit) * 0.25 * now.raise
            end
            -- (the game's own figure so changed, cut to a whole as it is; none below 0)
            local is = tried.game[state]
            totals[state] = tried.totals[state] + floor(math.max(0, is + change) + EPSILON) - floor(is + EPSILON)
            tried.rows[#tried.rows].cells[i] = figure(s.key, totals[state])
        end
        local unknown
        for _, g in ipairs(tried.gains) do
            if g.tried and not g.per5 then
                unknown = unknown or g.why
            end
        end
        return now, tried, totals, would and would.unsure or unknown
    end

    -- The line's figures as `what` would make them (`would`, wouldBe's), in the blue; the asterisk
    -- where they can't be said; nil where they wouldn't change.
    function Stats.RegenLineWould(s, what, would)
        local now, tried, totals, unsure = regenTried(s, would and would.now or sourcesOf(s, true, false), what, would)
        if not totals then
            return nil
        elseif unsure then
            return UNKNOWN
        end
        local text = Stats.RegenText(s.key, tried.states, totals)
        if text == Stats.RegenText(s.key, now.states, now.totals) then
            return nil
        end
        -- (which way, each state's sum)
        local change = 0
        for _, state in ipairs(tried.states) do
            change = change + (totals[state] or 0) - (now.totals[state] or 0)
        end
        return Tried.WithArrow(Infos.Color(text, WOULD_HEX), change)
    end

    -- The card's table, and what `what` would make of it on a card kept open: its rows beside the table now (the
    -- blue), its totals, the head's (`data.regenWould`).
    function Stats.RegenCard(data, s, list, what, would)
        local now, tried, totals, unsure = regenTried(s, list, what, would)
        if not now then
            return false
        end
        data.sourcesTitle = L.STAT_SOURCES .. " ("
            .. ((s.key == "REGEN" and Stats.PerSecond()) and L.STAT_PER_SECOND or L.STAT_PER_5S) .. ")"
        data.sources, data.columns = now.rows, now.captions
        if not totals then
            return true
        end
        data.sources, data.wide = mergeRows(now.rows, tried.rows), true
        local was = Infos.Color(Stats.RegenText(s.key, now.states, now.totals), WAS_HEX) .. " " .. ARROW
        if unsure then
            data.regenWould = { value = ask(unsure), detail = was }
        else
            data.regenWould = { value = Infos.Color(Stats.RegenText(s.key, tried.states, totals), WOULD_HEX),
                detail = was }
        end
        return true
    end
end

-- What raises the experience gained now, for the XP bar's tooltip (UI/StatusBars.lua; Ikar 2026-11-23: "the xp bar
-- shoudl also have all the bonuses listed (and the total) this include any buff to xp, sleeping bag, rewsted, camp,
-- food etc."): the rest's, the game's own state (GetRestState's share of the creatures' experience, while there is
-- rest left); each aura the data says changes it (Data/Effects.lua's XP_BONUSES: the sleeping bag's « Bien reposé »,
-- an elixir, an event's), at the aura's own figures, else the data's; the hidden ones a visible aura's tooltip writes
-- (XP_PARTS: a meal's « Bien nourri »), under that aura's name. The camp's tents add to the rest, its benefits give no
-- experience (the game's data). Each { name, kills, quests }, in percent; none in a fight, the auras' figures hidden.
function Stats.XPBonuses()
    local list = {}
    if ns.InCombat() then
        return list
    end
    local _, rest, mult = ns.Plain(GetRestState())
    if type(mult) == "number" and mult > 1 and (ns.Plain(GetXPExhaustion()) or 0) > 0 then
        list[#list + 1] = { name = type(rest) == "string" and rest or L.XP_RESTED, kills = (mult - 1) * 100, quests = 0 }
    end
    local function add(e, gives, value)
        for kind, index, data in gives:gmatch("(%a):(%d+):([%d%.]+)") do
            local v = value(tonumber(index)) or tonumber(data) or 0
            if kind == "k" then
                e.kills = e.kills + v
            else
                e.quests = e.quests + v
            end
        end
        if e.kills ~= 0 or e.quests ~= 0 then
            list[#list + 1] = e
        end
    end
    for _, aura in Tried.PlayerAuras, "HELPFUL", 0 do
        local spell = ns.Plain(aura.spellId)
        local name = iconed(ns.Plain(aura.icon), ns.Plain(aura.name) or "?")
        local gives = spell and ns.XP_BONUSES and ns.XP_BONUSES[spell]
        if gives then
            local points = ns.Plain(aura.points)
            add({ name = name, kills = 0, quests = 0 }, gives, function(index)
                local v = type(points) == "table" and ns.Plain(points[index + 1])
                return type(v) == "number" and v or nil
            end)
        end
        if spell and ns.XP_PARTS and ns.XP_PARTS[spell] then
            for _, part in ipairs(Stats.HiddenParts(aura, ns.XP_PARTS) or {}) do
                local hidden = ns.XP_BONUSES and ns.XP_BONUSES[part.spell]
                if hidden then
                    -- (what the line doesn't write, none: a meal's gives the creatures' alone)
                    add({ name = name, kills = 0, quests = 0 }, hidden:gsub("(%a:%d+):[%d%.]+", "%1:0"), function(index)
                        return part.points[index]
                    end)
                end
            end
        end
    end
    return list
end

-- What raises the reputation gained with the faction `id`, for the reputation bar's tooltip (UI/StatusBars.lua; Ikar
-- 2026-11-23: "Reputation bonuses to the rep bar"), as the experience's: each aura, or passive spell known (a race's,
-- which no aura shows), the data says changes it (Data/Effects.lua's REP_BONUSES: the human's Diplomacy, +10 % with
-- every faction; Cenarion Favor, +25 % with the Cenarion Circle alone), at the aura's own figure, else the data's. Each
-- { name, share } in percent, the spells' order; none in a fight.
function Stats.RepBonuses(id)
    local list = {}
    if ns.InCombat() or type(ns.REP_BONUSES) ~= "table" then
        return list
    end
    local function add(spell, name, points)
        local v = 0
        for kind, index, data, faction in (ns.REP_BONUSES[spell] or ""):gmatch("(%a):(%d+):([%d%.]+):?(%d*)") do
            if kind == "a" or tonumber(faction) == id then
                v = v + (points and points(tonumber(index)) or tonumber(data) or 0)
            end
        end
        if v ~= 0 then
            list[#list + 1] = { name = name, share = v }
        end
    end
    local seen = {}
    for _, aura in Tried.PlayerAuras, "HELPFUL", 0 do
        local spell = ns.Plain(aura.spellId)
        if spell and ns.REP_BONUSES[spell] then
            seen[spell] = true
            local points = ns.Plain(aura.points)
            add(spell, iconed(ns.Plain(aura.icon), ns.Plain(aura.name) or "?"), function(index)
                local own = type(points) == "table" and ns.Plain(points[index + 1])
                return type(own) == "number" and own ~= 0 and own or nil
            end)
        end
    end
    local isKnown, spells = C_SpellBook and C_SpellBook.IsSpellKnown, {}
    for spell in pairs(ns.REP_BONUSES) do
        spells[#spells + 1] = spell
    end
    table.sort(spells)
    for _, spell in ipairs(spells) do
        if not seen[spell] and type(isKnown) == "function" and ns.Call(isKnown, spell) == true then
            add(spell, iconed(spellIcon(spell), spellName(spell)), nil)
        end
    end
    return list
end
