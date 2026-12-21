-- KaLi HUD's attributes: what would be with what is under the pointer. Its head takes what it uses of the files before
-- it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Infos, L, Stats, ATTRIBUTE_KEYS, LIST = Shared.Infos, Shared.L, Shared.Stats, Shared.ATTRIBUTE_KEYS, Shared.LIST
local Tried, sourcesOf, UNKNOWN = Shared.Tried, Shared.sourcesOf, Shared.UNKNOWN
local floor, max = Shared.floor, Shared.max

-- ---------- What would be ----------
-- (Ikar 2026-11-19: "even better, update with a different color on an item, talent, consumable hover"; of the colour,
-- on the sketches, "go for the light blue".) While a card is kept open, what is under the pointer is tried on its
-- value: an item that could be worn, in its slot; a talent, at its next rank; a consumable, drunk. The value's sources
-- are read a second time with it in place (Tried.would), the rows that differ said in the blue (what goes: its figure
-- greyed, an arrow, 0; what comes: its row; what changes: both figures), and the card's head says the value as it is,
-- by how much it would change and what it would be. Worked out from what the sources name: a figure that can't be,
-- the asterisk in its place. The blue the game's own darker one (GlobalColor's RARE_BLUE_COLOR, 0.27
-- of light where the sheet's green has 0.72; Ikar 2026-11-25, of the light blue's 0.59: "the blue is hard to
-- differenciate with the green, maybe let's make it darker").
local WOULD_HEX, WAS_HEX = "ff0091f2", "ff808080"
Stats.WOULD_HEX, Stats.WAS_HEX = WOULD_HEX, WAS_HEX

local STAT_BY_KEY = {}
for _, s in ipairs(LIST) do
    STAT_BY_KEY[s.key] = s
end

-- A value's sources as they are (`what` nil) or with `what` in place, all tallied, and the tally. What was being read
-- put back after: a value worked out inside another's reading (Tried.Change). Kept for the pass (Tried.Kept's), by the
-- value, what is tried and the kind of attack asked, with what its reading stood on, said again where asked
-- (Tried.leaned): the same reading asked again, a hand's physical damage for each hand and its damage a second, a
-- line's share for its line and its card (the profile of 2026-11-26: 202 readings a hover, many the same). Read, not
-- written: who adds to the list copies it. One its sources alone make, as it is, kept while the character stands
-- (Tried.world, Tried.Pure: the profile of 2026-11-27, each of the sheet's events read the 31 of them again).
-- Whether what the sources of `s` come to stands on what the character is alone (its gear, auras, talents, spells,
-- form, level): none of the game's figures read beside (its own value's, a kind of attack's, a rating's, how it moves,
-- a skill's line, the level's base), none read but on the events that change them. Known once for each.
function Tried.Pure(s)
    local pure = s.pure
    if pure == nil then
        local spec = s.sources
        pure = not (s.numbers or s.total or s.parts or spec.when or spec.channel or spec.rating or spec.speed
            or spec.levelPart or spec.stat or spec.itemLine or type(spec.gear) == "function")
        s.pure = pure
    end
    return pure
end
local function tallyWith(s, what)
    -- (none in a fight, as sourcesOf: what is kept left as it is, for the fight's end)
    if ns.InCombat() then
        return Tried.NONE, nil
    end
    local store = (what == nil and Tried.Pure(s)) and Tried.world or Tried.pass
    local tallies = store.tallies
    if not tallies then
        tallies = {}
        store.tallies = tallies
    end
    -- (by what is tried, then the value: one table for a thing tried, not one for each value)
    local key = what or Tried.NONE
    local into = tallies[key]
    if not into then
        into = {}
        tallies[key] = into
    end
    -- (not the speed's: how the character moves changes with no event, the water, a mount; read each second)
    local kept = not s.sources.speed and into[s]
    if not kept then
        local was = Tried.would
        Tried.would = what
        local ok, stands, _, _, t = pcall(Tried.Leaning, sourcesOf, s, true, true)
        Tried.would = was
        if not ok then
            error(stands, 0)
        end
        -- (the tally itself kept, with what it stood on; none, a record of its own)
        if t then
            t.stands, kept = stands, t
        else
            kept = { list = Tried.NONE, stands = stands, none = true }
        end
        into[s] = kept
    elseif Tried.leaned then
        for id in pairs(kept.stands) do
            Tried.leaned[id] = true
        end
    end
    return kept.list, not kept.none and kept or nil
end

-- A reading's list to add to: a copy of it, the sets' next bonuses with it (the reading is kept: tallyWith); itself
-- where it is one already.
function Tried.Copied(list)
    if list.copied then
        return list
    end
    local copy = { unpack(list) }
    copy.copied, copy.nexts = true, list.nexts
    return copy
end

-- What a tally's named sources come to: what the value stands on (the attributes' shares, the items' own), how many
-- of its sources have no amount, and the items' own alone (the armour's, which its shares raise). A share of an
-- attribute the game counts in its base (Mental Dexterity's, sourcesOf's levelPart) is in the flat changes already:
-- not again (the review of 2026-11-21: every item tried on a shaman's attack power had been short by it).
local function summed(list)
    local parts, unknown, own = 0, 0, 0
    for _, e in ipairs(list) do
        if e.base and not e.other and not e.ofStat and type(e.points) == "number" then
            parts = parts + e.points
            own = own + (e.item and e.points or 0)
        end
        if not e.idle and (e.unsure or (e.points == nil and e.share == nil and e.keep == nil and not e.base)) then
            unknown = unknown + 1
        end
    end
    return parts, unknown, own
end

-- What the shares of a regeneration's spirit's part come to (110 the mana's, 88 the health's), each of what the others
-- leave.
function Tried.Raise(list)
    local raise = 1
    for _, e in ipairs(list) do
        raise = raise * (1 + (e.share or 0))
    end
    return raise
end
-- By how much they raise it in the game's own figure (`figure`, in five seconds; `t` its tally): by all they come to,
-- or by nothing where the game's call of that part holds them already (no record says which yet: its figure does);
-- nil where neither gives it.
function Tried.RaiseNow(key, t, figure)
    if key == "HEALTH_REGEN" then
        return (select(4, Tried.HealthStanding(t)))
    end
    local raise, part = Tried.Raise(t.list), Tried.SpiritPart(key)
    if raise == 1 then
        return 1
    end
    for _, r in ipairs(part and figure and { raise, 1 } or Tried.NONE) do
        if math.abs(figure - part * r - t.flat) < 1.5 then
            return r
        end
    end
end

-- By how much `what` would change the value `s`, and whether that can't be said for sure; with the two readings. The
-- value is its base (with the parts named of it), raised by the shares of the base, then its flat changes and what
-- the game's sum leaves over, the whole by the shares of the whole: the same sum with the second reading's figures,
-- what is left over kept as it is: nothing where the sum explains the figure but for the game's cut to a whole
-- (Tried.Comes), else a whole number, what nothing names (a class's health, a hidden buff's points): the one that,
-- raised and cut as the game cuts it, gives its figure. What it would be is cut the same: an attribute's fraction had
-- gone on to the health, 15 a point (the simulated server, 2026-12-16).
local function changeOf(s, what)
    local nowList, now = tallyWith(s, nil)
    local wouldList, would = tallyWith(s, what)
    if not (now and would) then
        return nil, false, nowList, wouldList, now
    end
    local nowParts, nowUnknown, nowOwn = summed(nowList)
    local wouldParts, wouldUnknown, wouldOwn = summed(wouldList)
    -- (why it can't be said, the question the head's mark asks: a source more without a figure, a share without base)
    local unsure = wouldUnknown > nowUnknown and L.STAT_WHY_WOULD or (would.open and not now.open) and L.STAT_WHY_SHARE
        or nil
    -- (the value as it is, read so inside another's reading too: the damage reduction's, Tried.Change)
    local base, effective
    local was, spec = Tried.would, s.sources
    local raise, spirit
    Tried.would = nil
    if s.numbers then
        base, effective = s.numbers()
    elseif s.total then
        -- (no base: what it would be is its whole and the change, the change from its sources alone)
        effective = s.total()
    end
    if spec.keep then
        raise, spirit = Tried.RaiseNow(s.key, now, effective), Tried.SpiritPart(s.key) or 0
    end
    Tried.would = was
    local delta
    if spec.speed and effective and (now.expected or 0) > 0 and would.expected then
        -- (the speed's: by what its named sources would come to, the strongest of a kind alone: speedOf)
        delta = effective * (would.expected / now.expected - 1)
    elseif spec.multiplies and effective then
        -- (the haste's: each raise of what the others left, the ratings' one sum)
        delta = (100 + effective) * would.product * (100 + would.rated) / (now.product * (100 + now.rated)) - 100
            - effective
    elseif spec.keep then
        -- (a regeneration's: its shares are of the spirit's part alone; one come or gone isn't said in points)
        Tried.would = what
        delta = ((Tried.SpiritPart(s.key) or 0) - spirit) * (raise or 1) + would.flat - now.flat
        Tried.would = was
        unsure = unsure or (not raise or Tried.Raise(wouldList) ~= Tried.Raise(nowList)) and L.STAT_WHY_SHARE or nil
    else
        -- the same sum as sourcesOf's: the base it shows with the parts named of it, the flat changes, what the shares
        -- of the base raise of it (that base and the items' own; the armour's and the points added to them)
        local shown = base and (now.shownBase or base) or 0
        local function sum(t, parts, own)
            return shown + parts + t.flat + t.ofBase * (base and shown + parts + t.items or own + (t.basePoints or 0))
        end
        local is = sum(now, base and 0 or nowParts, nowOwn)
        local be = sum(would, base and wouldParts - nowParts or wouldParts, wouldOwn)
        local rest = effective and not Tried.Comes(effective, is * now.whole, spec)
            and Tried.Before(effective, now, is) - is or 0
        if effective and not spec.percent then
            delta = floor((be + math.ceil(rest - 1e-6)) * would.whole + 1e-6) - effective
        else
            delta = (be + rest) * would.whole - (is + rest) * now.whole
        end
        -- (held at 0 beside a source of no figure: how far below it isn't known, nor what would bring it back)
        if effective == 0 and not spec.percent and nowUnknown > 0 and is < 0 and be ~= is then
            unsure = unsure or L.STAT_WHY_WOULD
        end
        -- (a chance everyone has, at 0: the game holds it there, from how far below nobody says, so neither whether
        -- what would raise it brings it back; what lowers it leaves it at 0. The simulated server, 2026-12-21: a
        -- ranged critical strike said to stay at 0 with a bow tried, where it came to 0.55 %)
        if effective == 0 and spec.percent and spec.held and be > is + 0.005 then
            unsure = unsure or L.STAT_WHY_HELD
        end
    end
    -- (none below 0, but for the haste and the hit; a chance one doesn't have raised by nothing, Tried.Comes)
    if spec.percent and spec.baseOf and effective == 0 then
        delta = 0
    elseif effective and effective >= 0 and (not spec.percent or spec.baseOf) then
        delta = max(delta, -effective)
    end
    return delta, unsure, nowList, wouldList, now, effective
end

-- By how much the value of `key` would change with what is tried, while what would be is read (Tried.would; 0 else):
-- the figures worked out of another value follow it (Ikar 2026-11-25: "when hovering an item, it doesn't seems to
-- update everything, the output for example", then "damage reduction too"): the damage reduction its armour's, the
-- misses and critical strikes taken their defence's, the avoidance its dodge's, parry's and block's, these three their
-- defence's share, a card kept open's effects their value's (Tried.Effects). The same sum as the value's own line
-- (changeOf), once for what is tried (its `changes`), its question where it can't be said with it (`changeDoubts`),
-- which what stands on it asks (Tried.leaned, wouldBe). With what is tried as it comes (no attributes
-- worked out yet: Tried.With's own readings), nothing, and nothing kept in it (Tried.With copies it).
function Tried.Change(key)
    local w = Tried.would
    if not (w and w.attributes) then
        return 0
    end
    local id = key
    if Tried.leaned then
        Tried.leaned[id] = true
    end
    w.changes, w.changeDoubts = w.changes or {}, w.changeDoubts or {}
    if w.changes[id] == nil then
        local s = STAT_BY_KEY[key]
        -- (0 while it is worked out: a value standing on itself reads its own as it is)
        w.changes[id] = 0
        if s and s.sources then
            local ok, stands, delta, doubt = pcall(Tried.Leaning, changeOf, s, w)
            Tried.would = w
            if not ok then
                w.changes[id] = nil
                error(stands, 0)
            end
            -- (the question of what it stands on with its own: read again from what is kept, its attributes aren't;
            -- the review of 2026-11-26)
            w.changes[id], w.changeDoubts[id] = delta or 0, doubt or Tried.DoubtOf(w, stands) or nil
        end
    end
    return w.changes[id]
end
-- The first question of what a figure stands on (`stands`, Tried.leaned's: an attribute's index, a value's key), in
-- what is tried's doubts; nil where every change it stands on can be said.
function Tried.DoubtOf(tried, stands)
    for i = 1, #ATTRIBUTE_KEYS do
        if stands[i] and tried.doubts and tried.doubts[i] then
            return tried.doubts[i]
        end
    end
    for id in pairs(stands) do
        local doubt = type(id) == "string" and tried.changeDoubts and tried.changeDoubts[id]
        if doubt then
            return doubt
        end
    end
end

-- What `what` would change of each attribute, for the values that stand on them, and why each change can't be said.
local function attributesWith(what)
    local deltas, doubts = {}, {}
    for i, key in ipairs(ATTRIBUTE_KEYS) do
        local a = STAT_BY_KEY[key]
        local delta, doubt = nil, nil
        if a and a.sources then
            delta, doubt = changeOf(a, what)
        end
        deltas[i] = delta or 0
        doubts[i] = doubt or nil
    end
    return deltas, doubts
end

-- `what` with what it would change of the attributes (`attributes`) and why each change can't be said (`doubts`):
-- worked out once for every value it is tried on.
function Tried.With(what)
    local tried = {}
    for k, v in pairs(what) do
        tried[k] = v
    end
    tried.attributes, tried.doubts = attributesWith(what)
    return tried
end

-- The value `s` with `what` in place (`tried`: Tried.With's of it, when already had): nil when nothing of it would
-- change; else its sources then (list), those now (now), by how much it would change (delta), what it would be where
-- the game gives its number (value), and whether that can't be said (unsure): its own question, or an attribute's it
-- stands on (one a consumable's buff of no known figure would change asks nothing of the resistances).
local function wouldBe(s, what, tried)
    tried = tried or Tried.With(what)
    local was = Tried.leaned
    Tried.leaned = {}
    local ok, delta, unsure, nowList, wouldList, _, effective = pcall(changeOf, s, tried)
    local stands = Tried.leaned
    Tried.leaned = was
    if not ok then
        error(delta, 0)
    end
    unsure = unsure or Tried.DoubtOf(tried, stands)
    -- what the game's sums leave over is the value's as it is: the same in both (the reading kept, copied: tallyWith)
    for _, e in ipairs(nowList) do
        if e.other then
            wouldList = Tried.Copied(wouldList)
            wouldList[#wouldList + 1] = e
        end
    end
    -- nothing of it would change: the same sources by the same amounts, in whatever order (each row matched, nothing
    -- written out to compare: most lines, for most items)
    local function same(a, b)
        if #a ~= #b then
            return false
        end
        local used = {}
        for _, x in ipairs(a) do
            local found = false
            for j, y in ipairs(b) do
                if not used[j] and x.name == y.name and x.points == y.points and x.share == y.share
                    and x.keep == y.keep then
                    used[j], found = true, true
                    break
                end
            end
            if not found then
                return false
            end
        end
        return true
    end
    if not unsure and (not delta or (delta < 0.005 and delta > -0.005)) and same(nowList, wouldList)
        and same(nowList.nexts or Tried.NONE, wouldList.nexts or Tried.NONE) then
        return nil
    end
    return { list = wouldList, now = nowList, delta = delta or 0, value = effective and delta and effective + delta,
        unsure = unsure }
end

-- A row's figure without its colours, for one that is said in one colour whole.
local function plainText(text)
    -- (the asterisk as it is, its bronze and its link: a figure greyed or turned blue keeps its question)
    local kept = (text or ""):gsub("|cffc9a359%*|r", "\1")
    return (kept:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\1", UNKNOWN))
end
-- The arrow from what is to what would be: the game's own, as its character creation writes one in a line
-- (CreateAtlasMarkup("common-icon-forwardarrow", 8, 13)); the font has no "→", which showed as an empty box (Ikar's
-- screenshot of 2026-11-19).
local ARROW = "|A:common-icon-forwardarrow:13:8:0:0|a"
Stats.ARROW = ARROW
-- A figure and what it would be.
local function became(old, new)
    return Infos.Color(old, WAS_HEX) .. " " .. ARROW .. " " .. Infos.Color(new, WOULD_HEX)
end
Stats.Became = became

-- The rows as they would be, beside those as they are (a row is the same by its name, or by what it is where its name
-- holds a figure of what is tried: `match`, the armour of the damage reduction, the defence in a sum): one that would
-- come, its figure in the blue; one whose figure would change, both; one that would go, after the row it follows now,
-- greyed, its figure down to 0. A row of a table (the regenerations', `cells`: a figure a state), each of its figures
-- so.
local function mergeRows(now, would)
    local function keyOf(row)
        if row.match then
            return "\2" .. row.match
        end
        return row.left and (plainText(row.left) .. (row.group and "\1" or "")) or nil
    end
    -- what would come: blue; what changes: what is, the arrow, what would be; what goes: down to 0
    local function come(text)
        return text ~= "" and Infos.Color(plainText(text), WOULD_HEX) or text
    end
    local function change(old, new)
        local a, b = plainText(old), plainText(new)
        return a ~= b and became(a, b ~= "" and b or "0") or new
    end
    local function gone(text)
        return plainText(text) ~= "" and became(plainText(text), "0") or text
    end
    local had, stays = {}, {}
    for _, row in ipairs(now) do
        local key = keyOf(row)
        if key then
            had[key] = had[key] or row
        end
    end
    local out, at = {}, {}
    for _, row in ipairs(would) do
        local key = keyOf(row)
        local old = key and had[key]
        if key and not old then
            row.right = row.right and come(row.right)
            for i, c in pairs(row.cells or {}) do
                row.cells[i] = come(c)
            end
        elseif old then
            stays[key] = true
            row.right = row.right and change(old.right, row.right)
            for i in pairs(row.cells or {}) do
                row.cells[i] = change((old.cells or {})[i], row.cells[i])
            end
        end
        out[#out + 1] = row
        if key then
            at[key] = #out
        end
    end
    local after = 0
    for _, row in ipairs(now) do
        local key = keyOf(row)
        if key and stays[key] then
            after = at[key] or after
        elseif key and not row.group then
            -- (a group's name gone, its rows down to one, isn't a figure lost)
            after = after + 1
            local cells
            for i, c in pairs(row.cells or {}) do
                cells = cells or {}
                cells[i] = gone(c)
            end
            table.insert(out, after, { left = plainText(row.left), right = row.right and became(plainText(row.right), "0"),
                cells = cells, indent = row.indent, color = Infos.GREY })
            for k, i in pairs(at) do
                if i >= after then
                    at[k] = i + 1
                end
            end
        end
    end
    return out
end

-- (for the files after this one)
Shared.ARROW, Shared.WAS_HEX, Shared.WOULD_HEX, Shared.mergeRows = ARROW, WAS_HEX, WOULD_HEX, mergeRows
Shared.STAT_BY_KEY, Shared.became, Shared.plainText, Shared.wouldBe = STAT_BY_KEY, became, plainText, wouldBe
Shared.tallyWith = tallyWith
