-- The addon's data wrong, and its cards put right by what the game does (UI/Hub/Infos/Stats/Measure.lua), over the
-- simulated server's characters (hud/tools/lua/characters.lua): one thing more on each, an aura with its stacks, a
-- talent, an enchantment, an item in an empty place, what the data says of it taken away, doubled, halved, said of
-- another attribute or of another value. The thing come, the judge hears the lines it moves otherwise than said, and each
-- of their cards then accounts for all of the game's figure; gone, what was measured stands, seen twice the same; back,
-- the cards say it at once, before the judge has read anything.
-- (2026-12-17: two faults of the judge's had been found by reading it again, a thing that gives nothing forgotten as it
-- goes and one worn twice, where the scenario `model` only holds it to find nothing wrong; this found the three after
-- them, the last over thousands of characters, --deal: what the game has in a value's base, a measure's own cut, a
-- figure the game holds at 0. Ikar 2026-12-15: "With all kind of tests you may figure out, using as much game file as
-- possible to validate.")
login()
local deal = characters()
local Server, CLASSES, PLACES = deal.Server, deal.CLASSES, deal.PLACES
local take, with, worn = deal.take, deal.with, deal.worn
local Stats, Shared, Measure = ns.Stats, ns.StatsShared, ns.Measure
local Tried, tallyWith = Shared.Tried, Shared.tallyWith

-- ---------- The data made wrong ----------
-- What a spell's effects are, by the kind of each, its misc and its points; a kind said to be the next one's.
local KINDS, AFTER = { 29, 99, 124, 52, 49, 22, 34, 230, 85, 13, 135, 54, 55, 140, 319, 79, 80, 101, 137, 142 }, {}
for i, kind in ipairs(KINDS) do
    AFTER[tostring(kind)] = KINDS[i % #KINDS + 1]
end
local function times(text, by)
    return (text:gsub("(%d+:%-?%d+:%d+:%d+:)(%-?[%d.]+)", function(head, v)
        return head .. tonumber(v) * by
    end))
end
local WRONG = {
    gone = function()
        return nil
    end,
    twice = function(text)
        return times(text, 2)
    end,
    half = function(text)
        return times(text, 0.5)
    end,
    attribute = function(text)
        return (text:gsub("%f[%d]29:(%-?%d+):", function(misc)
            return "29:" .. (misc + 1) % 5 .. ":"
        end))
    end,
    kind = function(text)
        return (text:gsub("(%d+)(:%-?%d+:%d+:%d+:)", function(kind, rest)
            return (AFTER[kind] or kind) .. rest
        end))
    end,
}
-- The data of the thing made wrong `way`; gives what puts it back. What each spell does, read once, is let go.
local function reread()
    wipe(Tried.parsed)
    for _, s in ipairs(Stats.LIST) do
        if s.sources then
            s.sources.touched = nil
        end
    end
end
local function spoil(thing, way)
    local put = {}
    local function set(data, id, v)
        put[#put + 1] = { data, id, data[id] }
        data[id] = v
    end
    if thing.enchant then
        set(ns.ENCHANTS, thing.enchant, way ~= "gone" and (ns.ENCHANTS[thing.enchant]:gsub("(%u):(%d+)",
            function(stat, v)
                return stat .. ":" .. (way == "twice" and v * 2 or way == "half" and v / 2 or v + 3)
            end)) or nil)
    elseif thing.item then
        set(ns.ITEM_SPELLS, thing.item, nil)
    else
        local points = ns.TALENT_POINTS[thing.spell]
        set(ns.EFFECTS, thing.spell, WRONG[way](ns.EFFECTS[thing.spell]))
        set(ns.TALENT_POINTS, thing.spell, points and way ~= "gone" and (points .. ";"):gsub("(%-?[%d.]+)([,;])",
            function(v, after)
                return v * (way == "half" and 0.5 or 2) .. after
            end) or nil)
    end
    reread()
    return function()
        for _, p in ipairs(put) do
            p[1][p[2]] = p[3]
        end
        reread()
    end
end

-- ---------- The thing more ----------
-- Each (c, n[, spell]) gives the same character with it and what it is; nil where the data says nothing of it.
local MORE = {
    aura = function(c, n)
        local spell = take("aura")
        for _, a in ipairs(c.auras) do
            if a[1] == spell then
                return nil
            end
        end
        return with(c, "auras", { spell, 1 + n % 5 }), { spell = spell }
    end,
    talent = function(c, n, spell)
        local at = 1 + n % #c.talents
        for i, t in ipairs(spell and c.talents or {}) do
            at = t.spell == spell and i or at
        end
        local c2 = with(c, "talents", c.talents[at])
        table.remove(c2.talents, at)
        return c2, { spell = table.remove(c.talents, at).spell }
    end,
    enchant = function(c, n)
        local slot, enchant = PLACES[1 + n % #PLACES], take("enchant")
        c.gear[slot] = worn(c.gear[slot].item)
        local c2 = with(c, "gear")
        c2.gear[slot] = worn(c.gear[slot].item, enchant)
        return c2, { enchant = enchant }
    end,
    item = function(c, n)
        local slot, item = PLACES[1 + n % #PLACES], nil
        for _ = 1, 200 do
            item = take(slot)
            if deal.sure(item) and #Server.Row("items", item)[5] > 0 then
                break
            end
        end
        local c2 = with(c, "gear")
        c2.gear[slot], c.gear[slot] = worn(item), nil
        return c2, { item = item }
    end,
}
local function known(thing)
    return thing and (thing.spell and ns.EFFECTS[thing.spell] or thing.enchant and ns.ENCHANTS[thing.enchant]
        or thing.item and ns.ITEM_SPELLS[thing.item]) ~= nil
end

-- ---------- What the judge makes of it ----------
local played, corrected, wrong, met = 0, 0, {}, {}
-- What a line's card leaves over, in words; nothing: "".
local function left(key)
    local out = {}
    for _, g in ipairs(ns.StatCheck.Gaps((tallyWith(stat(key), nil)))) do
        out[#out + 1] = ("%s %+.4g"):format(g.name, g.points)
    end
    return table.concat(out, ", ")
end
local function play(n, kind, way, spell)
    local c = deal.character(n)
    local c2, thing = MORE[kind](c, n, spell)
    if not known(thing) then
        return
    end
    c.shield, c2.shield = deal.shieldOf(c, n), deal.shieldOf(c2, n)
    local before, after = Server.Run(c).state, Server.Run(c2).state
    local mend = spoil(thing, way)
    local change, off
    local function say(line, what)
        wrong[#wrong + 1] = ("character %d, %s %d %s, %s: %s"):format(n, kind, thing.spell or thing.enchant or thing.item,
            way, line, what)
    end
    local function at(state, fn)
        local ok, problem = inState(state, fn)
        expect(ok, "character " .. n .. ", " .. kind .. " " .. way .. ": " .. tostring(problem))
    end
    Measure.Clear()
    Measure.Forget()
    at(before, Measure.Check)
    Measure.heard = function(of, lines)
        change, off = of, lines or {}
    end
    local after1, without = {}, {}
    at(after, function()
        Measure.Check()
        for key in pairs(off) do
            corrected, met[key], after1[key] = corrected + 1, true, left(key)
        end
    end)
    Measure.heard = nil
    if change and next(off) then
        at(before, function()
            Measure.Check()
            local kept = KaLiHUDDevDB.measures.things[change.label]
            for key, d in pairs(off) do
                -- (what another source of the same spell leaves, its data wrong with it: not this thing's)
                without[key] = left(key)
                local m = kept and kept.lines[key]
                if not m or m.n ~= 2 then
                    say(key, ("%+.4g more than said, gone, %s"):format(d, m and "seen " .. m.n .. " times" or "forgotten"))
                end
            end
        end)
        at(after, function()
            Tried.NewPass()
            for key, d in pairs(off) do
                for when, over in pairs({ ["after it"] = after1[key], back = left(key) }) do
                    if over ~= "" and without[key] == "" then
                        say(key, ("%+.4g more than said, %s, %s"):format(d, when, over))
                    end
                end
            end
        end)
    end
    played = played + (change and 1 or 0)
    mend()
end
local WAYS, THINGS = { "gone", "twice", "half", "attribute", "kind" }, { "talent", "aura", "enchant", "item", "aura",
    "talent", "enchant" }
for n = 1, DEAL or 150 do
    play(n, THINGS[1 + n % #THINGS], WAYS[1 + n % #WAYS])
end
-- (the one thing that gives a value in the game's own base of it, the shaman's Mental Dexterity, each way)
for n = 1, 2 * (DEAL or 40) do
    if CLASSES[1 + n % #CLASSES][2] == "SHAMAN" then
        play(n, "talent", WAYS[1 + math.floor(n / #CLASSES) % 3], 415140)
    end
end
Measure.Clear()
Measure.Forget()

expect(#wrong == 0, #wrong .. " lines the judge leaves wrong: " .. table.concat(wrong, "\n    ", 1, math.min(#wrong, 12)))
-- (it sees: so many things judged, so many lines corrected, of so many)
local lines = 0
for _ in pairs(met) do
    lines = lines + 1
end
expect(played >= 135 and corrected >= 70 and lines >= 25, ("the judge has had %d things, %d lines to correct, of %d kinds")
    :format(played, corrected, lines))
expect(errors() == 0, "errors: " .. select(2, errors()))
