-- What the game did in play (hud/tools/lua/corpus.lua; hud/tools/measures.py writes it, and plays the live files' own
-- here before it adds them), read again by the addon as it is now. (Ikar 2026-12-15: "I want a more solid, robust base
-- for this addon. With all kind of tests you may figure out, using as much game file as possible to validate.")
-- - Each single change, played through the addon's own judge (UI/Hub/Infos/Stats/Measure.lua): one thing come, the cards
--   must say what the game's figures did, every line of them.
-- - Each state, what a character was with all the game said of it then: no card leaves anything over; and a class's own
--   share of the dodge and of the melee's critical strike (Rules.lua's CLASS_PART) is what is left there, named as known
--   (the ranged's where it was read; none with a skill the card can't say the share of, a fishing pole's).
-- - Each card kept in play: nothing left over on it.
-- - What was read of a class or a level (`facts`): the spirit's rates, the block value, the fists, a share kept casting.
-- - And one question, its answer said and nothing expected (`words`): whether the spells' own words follow the share of
--   their school's damage, in the changes whose states hold them (KaLiHUD_Probe's `schoolWords`).
-- One that can't be explained (`unexplained`, its reason by line) must still not be: once it is, its reason goes.
-- OUTCOMES: what was found of each, for hud/tools/measures.py.
local F = FakeWoW
login()
local Stats, Measure, StatCheck, Tried = ns.Stats, ns.Measure, ns.StatCheck, ns.StatsShared.Tried
local corpus = corpus()
OUTCOMES = {}
local function outcome(kind, label, wrong)
    OUTCOMES[#OUTCOMES + 1] = { kind = kind, label = label, wrong = wrong or false }
    expect(not wrong, label .. ": " .. tostring(wrong))
end

-- What is wrong of some lines, in a line: each in `off` without a reason, each reason no line needs.
local function wrongOf(off, reasons, text)
    local wrong = {}
    for key, d in pairs(off) do
        if not (reasons and reasons[key]) then
            wrong[#wrong + 1] = text:format(key, d)
        end
    end
    for key, why in pairs(reasons or {}) do
        if not off[key] then
            wrong[#wrong + 1] = key .. " is explained now, no longer « " .. why .. " »"
        end
    end
    table.sort(wrong)
    return wrong[1] and table.concat(wrong, ", ")
end
-- What a card's rows leave over, its sum.
local function left(rows)
    local sum = 0
    for _, g in ipairs(StatCheck.Gaps(rows)) do
        sum = sum + g.points
    end
    return sum
end

-- Whether some spell's figures moved as a share that came did (`by`: what it multiplies the damage by): "yes", each that
-- moved by as much, to the point the game rounds to; "no", none moved; "otherwise"; nil where none would move a point.
local function followed(old, new, by)
    local moved, most = false, 0
    for i, v in ipairs(old) do
        most = math.max(most, v * math.abs(by - 1))
        if new[i] ~= v then
            if not new[i] or math.abs(new[i] - v * by) > 1 then
                return "otherwise"
            end
            moved = true
        end
    end
    return moved and "yes" or most > 1 and "no" or nil
end
expect(followed({ 331, 389, 8 }, { 364, 428, 8 }, 1.1) == "yes" and followed({ 331, 389 }, { 331, 389 }, 1.1) == "no"
    and followed({ 331, 389 }, { 350, 389 }, 1.1) == "otherwise" and followed({ 14, 22 }, { 14, 22 }, 1.02) == nil,
    "whether the words follow a share is said wrong")
-- Each school's share and spell power in a state, as its line has them.
local function schools(state)
    local out = {}
    local ok, err = inState(state, function()
        Tried.NewPass()
        for school in pairs(state.schoolWords) do
            local s = stat("SPELLPOWER_" .. school)
            out[school] = { share = Tried.Tally(s.dual.share), power = s.total() or 0 }
        end
    end)
    expect(ok, "the schools' shares: " .. tostring(err))
    return out
end
local function words(label, before, after)
    if not (before.schoolWords and after.schoolWords) then
        return
    end
    local a, b = schools(before), schools(after)
    for school, said in pairs(after.schoolWords) do
        local was, now = a[school], b[school]
        for spell, figures in pairs(said) do
            local old = was and before.schoolWords[school][spell]
            local by = was and (1 + now.share / 100) / (1 + was.share / 100)
            -- (a power that moved with the share: what each did can't be told apart)
            local answer = old and by ~= 1 and now.power == was.power and followed(old, figures, by)
            if answer then
                OUTCOMES[#OUTCOMES + 1] = { kind = "words", label = ("%s, %s %+.4g %%, spell %d"):format(label, school,
                    (by - 1) * 100, spell), said = answer, wrong = false }
            end
        end
    end
end

-- the changes
local KINDS = { aura = Tried.AURA, enchant = Tried.ENCHANT, item = Tried.ITEM, talent = Tried.TALENT, form = Tried.FORM }
for _, c in ipairs(corpus.changes or {}) do
    local before = stateOf(corpus, c.before)
    local after = stateOver(before, c.after)
    local heard, off, held
    Measure.Clear()
    Measure.Forget()
    local ok, err = inState(before, Measure.Check)
    Measure.heard = function(change, lines, n)
        heard, off, held = change, lines, n
    end
    if ok then
        ok, err = inState(after, Measure.Check)
    end
    Measure.heard = nil
    local wrong
    if not ok then
        wrong = "an error: " .. tostring(err)
    elseif not heard and next(c.after or {}) == nil then
        -- (a talent no line counts, Redoute's chance when struck, and nothing of the sheet moved as it came: the card
        -- says nothing of it, and is right)
        wrong = nil
    elseif not heard or heard.thing ~= Tried.Thing(KINDS[c.kind], c.id, c.n) or not heard.came then
        wrong = "isn't told as the one thing that came: " .. tostring(heard and heard.label)
    elseif held == 0 then
        wrong = "says nothing of any line"
    else
        wrong = wrongOf(off, c.unexplained, "%s %+.4g more than its card says")
    end
    local label = ("%s %d%s%s (%s), level %s %s"):format(c.kind, c.id, c.n and " x" .. c.n or "",
        c.from and " < " .. tostring(c.from) or "", tostring(c.name), tostring(c.level), tostring(c.class))
        .. (c.caster and (", cast by a level %s"):format(tostring(c.caster)) or "")
    outcome("change", label, wrong)
    words(label, before, after)
end
Measure.Clear()

-- the states, those with the game's own answers
local names = {}
for name in pairs(corpus.states or {}) do
    names[#names + 1] = name
end
table.sort(names)
for _, name in ipairs(names) do
    local state = stateOf(corpus, name)
    if state.calls then
        local off, asked = {}, {}
        local ok, err = inState(state, function()
            -- (the ranged's too where it was read, CLASS_PART's `r`; but with a skill the card can't say the share
            -- of, left with the class's own: a fishing pole's, Tried.UnreadSkill)
            local part = ns.RULES.CLASS_PART.classes[state.class[2]]
            local keys = part and { "DODGE", "MELEE_CRIT" } or {}
            keys[#keys + 1] = part and part.r and not state.made and "RANGED_CRIT" or nil
            for _, key in ipairs(keys) do
                local rows = Stats.SourcesOf(stat(key), true) or {}
                local unread = Tried.UnreadSkill(key == "MELEE_CRIT" and "m" or key == "RANGED_CRIT" and "r")
                if not unread and (not (rows[1] and rows[1].origin) or rows[1].asks) then
                    asked[key] = rows[1] and rows[1].points or 0
                end
            end
            for _, s in ipairs(Stats.LIST) do
                local rest = s.sources and left(Stats.SourcesOf(s, true) or {}) or 0
                if rest ~= 0 then
                    off[s.key] = rest
                end
            end
        end)
        outcome("state", ("state %s, level %s %s"):format(name, tostring(state.level), tostring(state.class[2])),
            ok and (wrongOf(off, state.unexplained, "%s leaves %+.4g")
                or wrongOf(asked, nil, "its class's own share of %s is asked, %+.4g left"))
                or not ok and "an error: " .. tostring(err))
    end
end

-- (whoever has nothing to shoot with, as the probe read a paladin and a shaman: its ranged critical strike's class
-- share named without its question beside the skill counted, Rules.lua's NO_RANGED and CLASS_PART's `r`, held here
-- whatever the rule says today; and where the game's figure isn't what they make, 2 less here, the leftover is named
-- the class's and that skill's together, asked, never the addon's mistake: Tried.Confirm)
do
    local function card(state)
        return inState(state, function()
            local rows = Stats.SourcesOf(stat("RANGED_CRIT"), true) or {}
            local skill = false
            for _, e in ipairs(rows) do
                skill = skill or tostring(e.name):find(ns.L.STAT_NO_RANGED, 1, true) ~= nil
            end
            return { own = rows[1] and rows[1].origin and true or false, asks = rows[1] and rows[1].asks,
                skill = skill, left = left(rows), shoots = Tried.SkillLineOf(18) ~= nil }
        end)
    end
    local held, wrong, seen = 0, {}, {}
    for _, name in ipairs(names) do
        local state = stateOf(corpus, name)
        local game = state.calls and state.calls.GetRangedCritChance
        local part = state.class and ns.RULES.CLASS_PART.classes[state.class[2]]
        -- (a state made of what was known has none of the game's figure: `made`, corpus.lua)
        if game and part and part.r and not state.made and not select(2, card(state)).shoots then
            seen[state.class[2]] = true
            held = held + 1
            local ok, now = card(state)
            local other = ns.DeepCopy(state)
            other.calls.GetRangedCritChance = { game[1] - 2 }
            local okLess, less = card(other)
            if not (ok and now.own and not now.asks and now.skill and now.left == 0) then
                wrong[#wrong + 1] = name .. ": its share asked, or the skill of nothing to shoot with not counted"
            elseif not (okLess and less.own and less.asks and less.left == 0) then
                wrong[#wrong + 1] = name .. ": 2 less of the game's, the leftover not asked, or the addon's mistake"
            end
        end
    end
    expect(seen.PALADIN and seen.SHAMAN and #wrong == 0, "a ranged critical strike with nothing to shoot with (" .. held
        .. " states): " .. table.concat(wrong, "; "))
end

-- the cards kept: from what each value's own calls gave, or, in a state that has the game's answers, from them
for _, card in ipairs(corpus.cards or {}) do
    local state = stateOf(corpus, card.state)
    local ok, rows = replay({ stat = card.stat, state = state, value = card.value, freshParts = state.calls ~= nil })
    local rest = ok and left(rows) or 0
    outcome("card", ("card %s, level %s %s, %s v%s"):format(card.stat, tostring(state.level), tostring(state.class[2]),
        tostring(card.last), tostring(card.version)),
        ok and wrongOf(rest ~= 0 and { [card.stat] = rest } or {}, card.unexplained, "%s leaves %+.4g")
            or not ok and "an error: " .. tostring(rows))
end
-- (a card kept from 0.9.3 to 0.9.11 holds the point less among its own parts: read again from them, it isn't taken
-- off a second time; Parts.lua's settle)
do
    local state = { level = 28, class = { "SHAMAN", "SHAMAN", 0 }, race = { "", "", 0 }, power = { 0, "MANA" },
        stats = { { 62, 62, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 } },
        auras = { HELPFUL = {}, HARMFUL = {} }, items = {}, enchants = {}, talents = {}, known = {}, ratings = {},
        move = { 0, 7, 7, 4.72 }, moving = {} }
    local ok, rows = replay({ stat = "BLOCKVALUE", state = state, value = { key = "BLOCKVALUE", total = 9,
        parts = { { name = "Bouclier", points = 7 }, { name = "Force", points = 3 },
            { name = ns.L.STAT_BASE, points = -1 } } } })
    expect(ok and left(rows) == 0, "a kept card's own point less is taken off a second time: "
        .. tostring(ok and left(rows) or rows))
end

-- the facts
local facts = corpus.facts or {}
-- (the health the spirit gives a second, from one of a level's readings to another: what would be is what was)
for _, level in ipairs(facts.spiritHealth or {}) do
    for i = 2, #level.read do
        local from, to = level.read[i - 1], level.read[i]
        local state = { level = level.level, class = { level.class, level.class, 0 }, race = { "", "", 0 },
            power = { 0, "MANA" }, stats = { { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 },
                { from[1], from[1], 0, 0 } }, auras = { HELPFUL = {}, HARMFUL = {} }, items = {}, enchants = {},
            talents = {}, known = {}, ratings = {}, move = { 0, 7, 7, 4.72 }, moving = {},
            calls = { GetHealthRegenFromSpirit = { from[2] } } }
        local ok, would = inState(state, function()
            Tried.would = { attributes = { [5] = to[1] - from[1] } }
            local v = Tried.HealthFromSpirit()
            Tried.would = nil
            return v
        end)
        outcome("fact", ("spirit %d to %d, level %d %s"):format(from[1], to[1], level.level, level.class),
            not (ok and math.abs(would - to[2]) < 1e-4) and ("the health a second would be %s where it was %s"):format(
                tostring(would), tostring(to[2])))
    end
end
-- (the mana it gives in five seconds, cut to a whole)
for _, read in ipairs(facts.spiritMana or {}) do
    local rule = ns.RULES.SPIRIT_MANA
    local mana = math.floor(Tried.BySpirit(read[2], rule.upTo, rule[1], rule[2]) * 5 + 1e-6)
    outcome("fact", ("the mana of %d spirit, %s"):format(read[2], read[1]),
        mana ~= read[3] and ("%d where it was %d"):format(mana, read[3]))
end
-- (a share of it kept while casting, Mindfulness: from one rank to the next)
for _, read in ipairs(facts.casting or {}) do
    local rule = ns.RULES.SPIRIT_MANA
    local gave = Tried.BySpirit(read[1], rule.upTo, rule[1], rule[2]) * (read[3] - read[2]) / 100
    outcome("fact", ("%d %% then %d %% of the mana kept casting, %d spirit"):format(read[2], read[3], read[1]),
        math.abs(gave - read[4]) > 1e-4 and ("%s a second where it was %s"):format(gave, read[4]))
end
-- (the block value by the strength and the shield's own block)
-- (what its card leaves of the game's `value`; `worn`: an item's own block value, on the head)
local function blockLeft(class, strength, shield, value, worn)
    local items = shield > 0 and { [17] = { item = "item:15207", name = "Bouclier", class = 4, subclass = 6,
        stats = {} } } or {}
    items[1] = worn and { item = "item:2901", name = "Heaume", class = 4, subclass = 3,
        stats = { ITEM_MOD_BLOCK_VALUE_SHORT = worn } } or nil
    local state = { level = 30, class = { class, class, 0 }, race = { "", "", 0 }, power = { 0, "MANA" },
        stats = { { strength, strength, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 } },
        auras = { HELPFUL = {}, HARMFUL = {} }, items = items, enchants = {}, talents = {}, known = {}, ratings = {},
        move = { 0, 7, 7, 4.72 }, moving = {}, shield = shield > 0 and shield or nil,
        calls = { GetShieldBlock = { value } } }
    return inState(state, function()
        return left(Stats.SourcesOf(stat("BLOCKVALUE"), true) or {})
    end)
end
for _, read in ipairs(facts.blockValue or {}) do
    local class, strength, shield, value = unpack(read)
    local ok, rest = blockLeft(class, strength, shield, value)
    outcome("fact", ("the block value of %d strength, a shield of %d, %s"):format(strength, shield, class),
        rest ~= 0 and ("leaves %s of %s"):format(tostring(rest), tostring(value)) or not ok and tostring(rest))
end
-- (no reading of these two, the rule's own: a blocker with nothing named has the game's least, Rules.lua's BLOCKERS;
-- an item's own block value is counted before the point less, a strength's one and an item's one making 1)
do
    local ok, rest = blockLeft("WARRIOR", 18, 0, 1)
    expect(ok and rest == 0, "a blocker with nothing named isn't given the game's least: " .. tostring(rest))
    ok, rest = blockLeft("WARRIOR", 25, 0, 1, 1)
    expect(ok and rest == 0, "an item's own block value isn't counted before the point less: " .. tostring(rest))
end
-- (a class's base health at a level, the game's figure less its stamina's and its effects': Data/BaseStats.lua's
-- table, the original game's but where these readings said otherwise)
do
    local byClass = {}
    for _, read in ipairs(facts.baseHealth or {}) do
        local class, level, value = unpack(read)
        if not byClass[class] then
            byClass[class] = {}
            for v in ((ns.BASE_STATS.health or {})[class] or ""):gmatch("%d+") do
                byClass[class][#byClass[class] + 1] = tonumber(v)
            end
        end
        outcome("fact", ("the base health of a level %d %s"):format(level, class),
            byClass[class][level] ~= value and ("%s in the table where the game's is %s"):format(
                tostring(byClass[class][level]), tostring(value)))
    end
end
-- (the fists' blow, its attack power's part a 14th of it a second)
for _, read in ipairs(facts.fists or {}) do
    local rule = ns.RULES.FISTS
    local blow = rule.low + read.power / ns.RULES.POWER_PER_DAMAGE[1] * rule.speed
    outcome("fact", ("the fists with %d attack power"):format(read.power),
        (rule.speed ~= read.speed or math.abs(blow - read.damage) > 1e-4) and ("%s at %s where it was %s at %s"):format(
            blow, rule.speed, read.damage, read.speed))
end
expect(errors() == 0, "errors: " .. select(2, errors()))
