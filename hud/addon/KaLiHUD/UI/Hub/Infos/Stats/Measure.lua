-- KaLi HUD's attributes: what the game does as one thing comes or goes, held against what the cards say of it. (Ikar
-- 2026-12-15: "Is there a fundamentally better way to handle stats ?", then "rework then the stats with the better
-- approaches": hud/docs/research-2026-12-15-stats.md. The data says what each thing gives and nothing corrected it: two
-- world buffs the probe had measured weeks before were still « Autres ».) Out of a fight, a second after the sheet's
-- values last moved, each line's rest is set beside what it was: what its figure leaves once all its card names is off
-- it, its base and what nothing named gives. One thing alone come or gone since (a buff or a debuff, an enchantment, an
-- item in an empty slot, a talent's rank, a form), all else the same: a rest that moved is what the game gives of that
-- thing and the card doesn't say, or says wrong. It is kept, and the card says it from then on: seen once, with the
-- asterisk; seen again the same, confirmed. Nothing is said of two things at once, of a fight or while the game hides
-- the auras, nor of one thing come with another level, place, pet, quiver or kind of power.
-- Kept in the account's KaLiHUDDevDB.measures, beside the cards kept (StatCheck.lua), in the bug report with them and
-- emptied with them; counted only while the data's own figure of the thing is the one it was measured against: a table
-- mended since is heard first. KaLiHUD_Probe listens (Measure.heard: each reading, the change, the lines it moved
-- otherwise than said, how many it was held against) and keeps what each was read from: the tests' cases
-- (hud/tools/measures.py, the scenario `measured`).
local _, ns = ...
local Shared = ns.StatsShared
local L, Infos, Stats, Tried, LIST = Shared.L, Shared.Infos, Shared.Stats, Shared.Tried, Shared.LIST
local floor, min, G, iconed = Shared.floor, Shared.min, Shared.G, Shared.iconed
local tallyWith, nameOf, itemName, spellIcon = Shared.tallyWith, Shared.nameOf, Shared.itemName, Shared.spellIcon
local enchanted, spellName, WEAPONS = Shared.enchanted, Shared.spellName, Shared.WEAPONS
local PERMANENT, STAT_BY_KEY = Shared.PERMANENT, Shared.STAT_BY_KEY

local Measure = {}
ns.Measure = Measure

-- ---------- The things ----------
-- Each known by a number: its kind, its id (an aura's and a talent's spell), how many (an aura's stacks, a talent's
-- rank). The sources read carry it (Sources.lua: their rows' `key`).
local KINDS = { "aura", "enchant", "item", "talent", "form" }
Tried.AURA, Tried.ENCHANT, Tried.ITEM, Tried.TALENT, Tried.FORM = 1, 2, 3, 4, 5
function Tried.Thing(kind, id, n)
    return (kind * 1e8 + id) * 1000 + min(type(n) == "number" and n or 0, 999)
end
local function partsOf(thing)
    return floor(thing / 1e11), floor(thing / 1000) % 1e8, thing % 1000
end
-- As the saved data writes it, « aura 22888 », « aura 11971 x2 »; its name in the game's words.
local function labelOf(thing)
    local kind, id, n = partsOf(thing)
    return KINDS[kind] .. " " .. id .. (n > 0 and " x" .. n or "")
end
local function plainName(thing)
    local kind, id = partsOf(thing)
    if kind == Tried.ITEM then
        local ok, name = pcall(C_Item.GetItemInfo, id)
        return ok and type(name) == "string" and name or labelOf(thing)
    end
    return (kind == Tried.AURA or kind == Tried.TALENT) and spellName(id) or labelOf(thing)
end

-- ---------- What is read ----------
-- The lines judged: those the game gives a figure of, which only what the character holds changes (the health's
-- regeneration as one stands: Tried.HealthStanding). Not the speed, which is how the character moves, nor the defence's
-- four worked out of others.
local LEFT_OUT = { MOVESPEED = true, ARMORCUT = true, MISSED = true, AVOIDANCE = true, CRITTAKEN = true }
local judged
local function lines()
    if not judged then
        judged = {}
        for _, s in ipairs(LIST) do
            if s.sources and (s.numbers or s.total) and not LEFT_OUT[s.key] then
                judged[#judged + 1] = s
            end
        end
    end
    return judged
end
Measure.Lines = lines

-- A line's figure now, the game's (`t` its tally), and its own base of it where it gives one.
local function figureOf(s, t)
    if s.numbers then
        local base, effective = s.numbers()
        return effective, base
    end
    return (s.total(t))
end
-- What it leaves once all its card names is off it, the shares of the whole divided out: the same sum as sourcesOf's,
-- the game's own base left in it (the attack powers' too, theirs named by parts). Then whether the figure hides it: one
-- at 0 that the card's sum isn't says nothing of how far below 0 what lowers it comes, be it named (a shout on a mage)
-- or not; nor does one whose shares leave nothing of the sum. Then what is left of a base whose parts the card names
-- (the attack powers'), their level's still in it.
local function restOf(s, list, t, figure, base)
    local parts, own, inBase = 0, s.numbers and (t.shownBase or 0) + t.items or t.basePoints or 0, 0
    for _, e in ipairs(list) do
        if e.base and not e.other and type(e.points) == "number" then
            if not e.ofStat then
                parts = parts + e.points
                own = own + (e.item and not s.numbers and e.points or 0)
            end
            inBase = inBase + (e.item and 0 or e.points)
        end
    end
    local sum = parts + own * t.ofBase + t.flat
    -- (or the game's own figure follows late what it stands on: a fishing pole's skill, Parts.lua's `unfollowed`; a
    -- lure's 25 points of it had been kept as 1.32 % of critical strike lost, a world buff's 10 % as 9.28)
    local hidden = t.whole == 0
        or figure == 0 and math.abs(sum + (base and (t.shownBase or 0) - parts or 0)) > 0.75
        or s.sources.unfollowed ~= nil and s.sources.unfollowed(s.channel) == true
    return Tried.Before(figure, t, sum) - sum, hidden, s.sources.levelPart and base and base - inBase or nil
end

-- What the character holds that a value stands on, each thing and how many of it.
local function count(held, kind, id, n)
    local thing = Tried.Thing(kind, id, n)
    held[thing] = (held[thing] or 0) + 1
end
local function readHeld(held)
    wipe(held)
    for _, aura in ipairs(Tried.Auras()) do
        local spell = ns.Plain(aura.spellId)
        if spell then
            count(held, Tried.AURA, spell, ns.Plain(aura.applications))
        end
    end
    for _, g in pairs(Tried.WornGear()) do
        if g.info.id then
            count(held, Tried.ITEM, g.info.id)
        end
        if (g.info.enchant or 0) > 0 then
            count(held, Tried.ENCHANT, g.info.enchant)
        end
    end
    for _, w in ipairs(WEAPONS) do
        local enchants = C_Item and ns.Call(C_Item.GetWeaponEnchantInfo, w[1])
        for _, e in pairs(type(enchants) == "table" and enchants or Tried.NONE) do
            if type(e) == "table" and e.hasEnchant and e.enchantType ~= PERMANENT and e.enchantID then
                count(held, Tried.ENCHANT, e.enchantID)
            end
        end
    end
    for _, talent in ipairs(Tried.Taken()) do
        count(held, Tried.TALENT, talent.spell, talent.rank)
    end
    local form = ns.Call(GetShapeshiftFormID) or 0
    if form ~= 0 then
        count(held, Tried.FORM, form)
    end
end
-- What else a value stands on, which no thing of these is: a change with one of them says nothing.
local AROUND = { "level", "place", "difficulty", "power", "pet", "quiver" }
local function readAround(into)
    into.level = ns.Plain(UnitLevel("player"))
    into.place, into.difficulty = select(2, ns.Plain(GetInstanceInfo()))
    into.power = select(2, ns.Plain(UnitPowerType("player")))
    into.pet = UnitExists("pet") == true
    into.quiver = (Tried.WornQuiver()) or false
end
-- All of it as it is now, into a record kept from one reading to the next (two, turn about: nothing made but the
-- tallies).
local function read(into)
    Tried.NewPass()
    readHeld(into.held)
    readAround(into)
    wipe(into.rest)
    for _, s in ipairs(lines()) do
        local list, t = tallyWith(s, nil)
        local figure, base
        if t then
            figure, base = figureOf(s, t)
        end
        if type(figure) == "number" then
            into.list[s.key], into.tally[s.key], into.figure[s.key] = list, t, figure
            into.rest[s.key], into.hidden[s.key], into.base[s.key] = restOf(s, list, t, figure, base)
        end
    end
    return into
end
local function record()
    return { held = {}, list = {}, tally = {}, figure = {}, rest = {}, hidden = {}, base = {} }
end

-- ---------- What is kept ----------
-- { agreed = how many single changes the cards had right, things = { [label] = { name, class, level, build, version,
-- at, lines = { [a line's key] = { own, gave, n, base } } } } }: `own` the data's figure of the thing on that line when
-- it was measured, `gave` the game's, `n` how many times running it was seen so, `base` (the attack powers' alone)
-- whether the game has it in its own base of the value, or in its bonus; swaps = { { from, to, names, level, class,
-- lines = { [key] = by how much the two are off } } }: an item or an enchantment in place of another, an aura's stacks
-- or a talent's rank in place of fewer, which of the two is wrong not known: in the report alone. `epoch`: the cards
-- it was all held against (EPOCH).
Measure.MAX_THINGS, Measure.MAX_SWAPS = 60, 20
-- What the cards say changed with the addon: a measure held against the cards of before says nothing of those lines
-- now. By the store's `epoch`: behind, those lines are emptied, once. 2 (0.9.12): the block value's least and the
-- weapons' critical strike with a skill the card can't read. A paladin's two shields had been kept as a point of
-- block value less, the point being the card's own; a lure's 25 points of fishing as 1.32 % of critical strike lost
-- and a world buff's 10 % as 9.28, both read with a fishing pole in hand, where nothing is judged since: nothing
-- would have mended those.
Measure.EPOCH = 2
local RELEARN = { [2] = { "BLOCKVALUE", "MELEE_CRIT", "RANGED_CRIT" } }
local function relearn(kept, from)
    -- (a line off one of a list's entries: whether none is left of it)
    local function without(list, at, key)
        local e = list[at]
        if type(e) == "table" and type(e.lines) == "table" and e.lines[key] ~= nil then
            e.lines[key] = nil
            return next(e.lines) == nil
        end
        return false
    end
    for epoch = from + 1, Measure.EPOCH do
        for _, key in ipairs(RELEARN[epoch] or Tried.NONE) do
            for label in pairs(kept.things) do
                if without(kept.things, label, key) then
                    kept.things[label] = nil
                end
            end
            for i = #kept.swaps, 1, -1 do
                if without(kept.swaps, i, key) then
                    table.remove(kept.swaps, i)
                end
            end
        end
    end
end
local function store()
    local d = ns.DevDB()
    if type(d) ~= "table" then
        return nil
    end
    local kept = d.measures
    if type(kept) ~= "table" or type(kept.things) ~= "table" or type(kept.swaps) ~= "table" then
        kept = { agreed = 0, things = {}, swaps = {}, epoch = Measure.EPOCH }
        d.measures = kept
    end
    local epoch = tonumber(kept.epoch) or 1
    if epoch < Measure.EPOCH then
        relearn(kept, epoch)
        kept.epoch = Measure.EPOCH
    end
    return kept
end
-- The same by line, for the cards: { [a line's key] = { [a thing's number] = { own, gave, n } } }.
local byLine
local function numberOf(label)
    local kind, id, n = label:match("^(%a+) (%d+) ?x?(%d*)$")
    for i, name in ipairs(KINDS) do
        if name == kind then
            return Tried.Thing(i, tonumber(id), tonumber(n))
        end
    end
end
local function index()
    byLine = {}
    for label, e in pairs((store() or { things = {} }).things) do
        local thing = type(label) == "string" and numberOf(label)
        for key, m in pairs(thing and type(e) == "table" and type(e.lines) == "table" and e.lines or {}) do
            if type(m) == "table" and ns.Finite(m.own) and ns.Finite(m.gave) and STAT_BY_KEY[key] then
                byLine[key] = byLine[key] or {}
                byLine[key][thing] = m
            end
        end
    end
end
function Tried.MeasuredOf(s)
    if not byLine then
        if not ns.DevDB() then
            return nil
        end
        index()
    end
    return byLine[s.key]
end
local function prune(kept)
    local all = {}
    for label, e in pairs(kept.things) do
        all[#all + 1] = { label, tonumber(e.seen) or 0 }
    end
    if #all > Measure.MAX_THINGS then
        table.sort(all, function(a, b) return a[2] > b[2] end)
        for i = Measure.MAX_THINGS + 1, #all do
            kept.things[all[i][1]] = nil
        end
    end
    while #kept.swaps > Measure.MAX_SWAPS do
        table.remove(kept.swaps, 1)
    end
end
local function stamp(e)
    local kept = store()
    kept.seen = (tonumber(kept.seen) or 0) + 1
    e.seen, e.level, e.class = kept.seen, ns.Plain(UnitLevel("player")), select(2, ns.Plain(UnitClass("player")))
    e.build, e.version = select(2, GetBuildInfo()), ns.VERSION
    return e
end

-- ---------- The judgement ----------
-- A change with its words: its kind, its id, how many, how the saved data writes it and its name; the same of what it
-- took the place of (`from`, `fromName`); whether it came or went (`came`).
local function told(change)
    local kind, id, n = partsOf(change.thing)
    change.kind, change.id, change.n = KINDS[kind], id, n > 0 and n or nil
    change.label, change.name = labelOf(change.thing), plainName(change.thing)
    local other = change.instead or change.was
    if other then
        change.from, change.fromName = labelOf(other), plainName(other)
    end
    return change
end
-- The one thing that differs between two readings: { thing, with, without, was }, the readings with it and without it
-- (`was`: what it was before, for an aura's stacks or a talent's rank that changed); one item or one enchantment in
-- place of another, { thing, with, without, instead }; nil where none did, or more than one, or anything else a value
-- stands on.
local function changeOf(before, after)
    for _, key in ipairs(AROUND) do
        if before[key] ~= after[key] then
            return nil
        end
    end
    local come, gone, n = nil, nil, 0
    local function look(a, b)
        for thing, times in pairs(a) do
            local other = b[thing] or 0
            if times > other then
                n = n + times - other
                if a == after.held then
                    come = thing
                else
                    gone = thing
                end
            end
        end
    end
    look(after.held, before.held)
    look(before.held, after.held)
    if n == 1 then
        return told({ thing = come or gone, with = come and after or before, without = come and before or after,
            came = come ~= nil })
    elseif n == 2 and come and gone then
        local kind, id = partsOf(come)
        local otherKind, otherId = partsOf(gone)
        local same = kind == otherKind and id == otherId
        if same or kind == otherKind and (kind == Tried.ITEM or kind == Tried.ENCHANT) then
            return told({ thing = come, was = same and gone or nil, instead = not same and gone or nil, with = after,
                without = before, came = true })
        end
    end
end
-- What the rows of a thing come to on a line's card, and of that the data's own figure (what was measured of it before
-- apart: Tried.Correct); whether others change it; a share of it that the card names without what it comes to (the
-- regenerations', Innervate's); whether it is in the value's base (a share of an attribute, the attack powers'), and
-- whether the data says so.
local function saidOf(reading, s, thing)
    local said, own, others, apart, inBase, ownInBase = 0, 0, false, false, false, false
    for _, e in ipairs(reading.list[s.key] or Tried.NONE) do
        if e.key == thing then
            said = said + (e.points or 0)
            own = own + (e.points or 0) - (e.measured or 0)
            apart = apart or s.sources.shareOnly ~= nil and e.share ~= nil
            inBase = inBase or e.ofStat == true
            ownInBase = inBase ~= (e.moved == true)
        elseif not e.base and not e.other and e.points then
            others = true
        end
    end
    -- (the data's of a thing that gives nothing, its rows gone: Tried.Correct)
    local nothing = reading.tally[s.key] and reading.tally[s.key].nothing
    return said, own + (nothing and nothing[thing] or 0), others, apart, inBase, ownInBase
end
-- The same of what a change brought: less what one had of it already (two of a ring, an enchantment on both weapons).
local function giftOf(change, s)
    local said, own, others, apart, inBase, ownInBase = saidOf(change.with, s, change.thing)
    local had, hadOwn = saidOf(change.without, s, change.thing)
    return said - had, own - hadOwn, others, apart, inBase, ownInBase
end
-- By how much less than the truth a rest can be off by itself: what the game cuts to a whole, or the sheet's float; the
-- more where a share lowers the whole, the rest being before it (a quarter of the armour left by a resurrection's
-- sickness, a point cut is four of it).
local function tolerance(s, a, b)
    if s.sources.percent then
        return 0.05
    end
    local shared = a.whole ~= 1 or b.whole ~= 1 or a.ofBase ~= 0 or b.ofBase ~= 0 or a.ofStat or b.ofStat
    return (shared or s.key == "REGEN" or s.key == "HEALTH_REGEN") and 1.5 / min(1, a.whole, b.whole) or 0.75
end
-- By how much the game gives more of the thing than a line's card says (less: below 0), 0 within the tolerance; nil
-- where it can't be told: no figure on a side, or one that hides it (restOf), one of another source unknown, a share
-- whose worth the card doesn't say, a chance the character doesn't have at all (no weapon to parry with). Then whether
-- it is in the game's own base of an attack power (nil for the others), and whether the card says any of it otherwise.
local function missing(s, change)
    local now, was, key = change.with, change.without, s.key
    local a, b = now.rest[key], was.rest[key]
    local with, without = now.tally[key], was.tally[key]
    if not (a and b) or with.open and without.open or now.hidden[key] or was.hidden[key] then
        return nil
    end
    local figure, other = now.figure[key], was.figure[key]
    local spec, most = s.sources, tolerance(s, with, without)
    if spec.baseOf and spec.percent and (figure == 0 or other == 0) then
        return nil
    end
    local said, _, others, apart, saidInBase = giftOf(change, s)
    if apart then
        return nil
    end
    local d
    if spec.multiplies then
        -- (the haste: the game's whole by so much, whatever else there is, what it took the place of divided out; how
        -- it sums two that it names isn't known)
        local gone = change.instead or change.was
        local lost = gone and saidOf(was, s, gone) or 0
        d = ((100 + figure) / (100 + other) * (100 + lost) / 100 - 1) * 100 - said
        if (said ~= 0 or lost ~= 0) and others and math.abs(d) > 0.1 then
            return nil
        end
    else
        d = a - b
    end
    d = math.abs(d) > most and d or 0
    if not now.base[key] then
        return d, nil, d ~= 0
    end
    -- (an attack power: the game gives its base and its bonus apart, and each moved by what is in it: a share of an
    -- attribute in the base, Mental Dexterity's, all else in the bonus. Read there, where no share of the whole is)
    local more = now.base[key] - was.base[key]
    local given = (saidInBase and said or 0) + (math.abs(more) > 1 and more or 0)
    local inBase = math.abs(given) > math.abs(said + d - given)
    if inBase then
        d = given - said
    end
    return d, inBase, d ~= 0 or said ~= 0 and inBase ~= saidInBase
end
-- What one change shows: the lines it moved otherwise than said, { [key] = by how much }, and how many it was held
-- against.
local function judge(change)
    local off, n = {}, 0
    for _, s in ipairs(lines()) do
        local d, _, otherwise = missing(s, change)
        n = n + (d and 1 or 0)
        if otherwise then
            off[s.key] = d
        end
    end
    return off, n
end
-- A measure of what a thing gives a line: the same as the last, seen once more; another, in its place; the data's own
-- figure, nothing to keep.
local function learn(kept, change, off)
    local label = change.label
    local e = kept.things[label]
    local changed = false
    for _, s in ipairs(lines()) do
        local m = e and type(e.lines) == "table" and e.lines[s.key]
        local d, inBase
        if off[s.key] or m then
            d, inBase = missing(s, change)
        end
        if d then
            local said, own, _, _, _, ownInBase = giftOf(change, s)
            local gave = said + d
            if math.abs(gave - own) < 0.01 and (inBase == nil or inBase == ownInBase) then
                if m then
                    e.lines[s.key], changed = nil, true
                end
            elseif m and math.abs(m.gave - gave) <= (s.sources.percent and 0.05 or 1.5)
                and math.abs(m.own - own) < 0.01 and m.base == inBase then
                m.n = (tonumber(m.n) or 1) + 1
                changed = changed or m.n == 2
            else
                e = e or { lines = {} }
                e.lines = type(e.lines) == "table" and e.lines or {}
                e.lines[s.key] = { own = own, gave = gave, n = 1, base = inBase }
                changed = true
            end
        end
    end
    if e and next(e.lines) then
        e.name = change.name
        kept.things[label] = stamp(e)
    elseif e then
        kept.things[label] = nil
    end
    return changed
end

-- The last reading, and the one before, taken back for the next.
local last, spare
function Measure.Check()
    if ns.InCombat() or Tried.AurasHidden() then
        last = nil
        return
    end
    local now = read(spare or record())
    local before = last
    last, spare = now, before
    local kept, change = store(), before and changeOf(before, now)
    local off, held
    if change and kept then
        off, held = judge(change)
        local changed = false
        if change.from and next(off) then
            kept.swaps[#kept.swaps + 1] = stamp({ from = change.from, to = change.label,
                names = change.fromName .. " > " .. change.name, lines = off })
            prune(kept)
        elseif not change.instead then
            changed = learn(kept, change, off)
        end
        if held > 0 and not next(off) then
            kept.agreed = (tonumber(kept.agreed) or 0) + 1
        end
        if changed then
            -- (and the reading made anew with what was learned: the next one is held against it)
            prune(kept)
            index()
            Tried.Changed()
            last = read(now)
            ns.Later("stat measure", Shared.redraw)
        end
    end
    if Measure.heard then
        ns.SafeCall(Measure.heard, change, off, held)
    end
end
-- (forgotten: the next reading starts anew)
function Measure.Forget()
    last = nil
end

-- A second after the values last moved (Update.lua's update says each time; the game sends them a moment after the
-- thing itself), checked each second; a fight's end too, its start forgetting what was read.
local moved
function Measure.Moved()
    moved = GetTime()
end
function Measure.Tick()
    if moved and GetTime() - moved >= 1 then
        moved = nil
        Measure.Check()
    end
end
Infos.Updates(Measure.Tick, nil, 1)
ns.On("PLAYER_REGEN_DISABLED", Measure.Forget)
ns.On("PLAYER_REGEN_ENABLED", Measure.Moved)
ns.On("PLAYER_ENTERING_WORLD", function()
    Measure.Forget()
    Measure.Moved()
end)

-- ---------- On the cards ----------
-- What the game was seen to give with the thing the tally is at (t.key) past the data's figure, or short of it: on its
-- row, or a row of its own (named by `name`) where nothing said it; none left of a thing that gives nothing, the data's
-- figure of it kept apart (`t.nothing`, for the judge: else as it goes it would be one the data had right). `open`:
-- whether the tally was before it, what it gives being known now. (A row of the same thing corrected already is
-- another's of it, worn twice.) An attack power's is in the base or in the bonus, as the game was seen to have it
-- (`m.base`); a row `moved`: the data says the other.
function Tried.Correct(t, m, open, name)
    local row, at, own = nil, nil, 0
    for i, e in ipairs(t.list) do
        if e.key == t.key and not e.measured then
            row, at = row or e, at or i
            own = own + (e.points or 0)
        end
    end
    if math.abs(own - m.own) > 0.01 then
        return
    end
    local d = m.gave - own
    local inBase, ownInBase = m.base, row and row.ofStat == true
    if inBase == nil then
        inBase = ownInBase
    end
    t.flat, t.open, t.near = t.flat + d, open, true
    if inBase or ownInBase then
        t.ofStat = (t.ofStat or 0) - (ownInBase and own or 0) + (inBase and m.gave or 0)
    end
    if t.product then
        t.product = t.product * (100 + m.gave) / (100 + own)
    end
    if row and (row.points or 0) + d == 0 and not row.share then
        t.nothing = t.nothing or {}
        t.nothing[t.key] = own
        table.remove(t.list, at)
        return
    elseif not row then
        local kind, id = partsOf(t.key)
        row = { name = name(t, id), kind = t.kind, slot = t.slot, tip = Tried.TipFor(t, id), key = t.key,
            item = kind == Tried.ITEM or nil }
        t.list[#t.list + 1] = row
    end
    row.points, row.measured = (row.points or 0) + d, d
    row.ofStat, row.moved = inBase or nil, (inBase == true) ~= (ownInBase == true) or nil
    row.unsure = (tonumber(m.n) or 1) < 2 or nil
    row.why = row.unsure and string.format(L.STAT_WHY_MEASURED, nameOf(row.name)) or nil
end
-- (the names of a row made so, the tally at the thing)
function Tried.ItemRowName(t)
    return itemName(GetInventoryItemLink("player", t.slot) or "", t.slot)
end
function Tried.EnchantRowName(t)
    return enchanted(t.slot)
end
function Tried.UseRowName()
    return iconed(Tried.would.icon, Tried.would.name)
end
function Tried.FormRowName()
    local _, _, _, _, spell = pcall(GetShapeshiftFormInfo, ns.Call(GetShapeshiftForm) or 0)
    return type(spell) == "number" and iconed(spellIcon(spell), spellName(spell)) or G("FORM", "Form")
end

-- ---------- The report, and clearing ----------
-- How many things the game was seen to do otherwise than the data says, and how many changes agreed.
function Measure.Count()
    local kept = store()
    return kept and ns.Count(kept.things) + #kept.swaps or 0, kept and tonumber(kept.agreed) or 0
end
local function figure(v)
    return string.format("%.4g", v)
end
function Measure.Text()
    local kept = store()
    local things, agreed = Measure.Count()
    local out = { agreed .. " changes as the cards say" .. (things > 0 and ", " .. things .. " otherwise:" or "") }
    local labels = {}
    for label in pairs(kept and kept.things or {}) do
        labels[#labels + 1] = label
    end
    table.sort(labels)
    local function said(lines, text)
        local all = {}
        for key, m in pairs(lines) do
            all[#all + 1] = key .. " " .. text(m)
        end
        table.sort(all)
        return table.concat(all, ", ")
    end
    for _, label in ipairs(labels) do
        local e = kept.things[label]
        out[#out + 1] = string.format("%s (%s), level %s %s, v%s build %s: %s", label, tostring(e.name),
            tostring(e.level), tostring(e.class), tostring(e.version), tostring(e.build), said(e.lines, function(m)
                return figure(m.own) .. " -> " .. figure(m.gave) .. " x" .. tostring(m.n)
            end))
    end
    for _, e in ipairs(kept and kept.swaps or {}) do
        out[#out + 1] = string.format("%s > %s (%s), level %s %s, v%s build %s: %s", tostring(e.from), tostring(e.to),
            tostring(e.names), tostring(e.level), tostring(e.class), tostring(e.version), tostring(e.build),
            said(e.lines, figure))
    end
    return table.concat(out, "\n")
end
function Measure.Clear()
    local d = ns.DevDB()
    if type(d) == "table" then
        d.measures = nil
    end
    byLine = nil
    Tried.Changed()
end
-- /kh clear empties them with the errors and the cards kept.
local clearAll = ns.Debug.Clear
function ns.Debug.Clear(...)
    clearAll(...)
    Measure.Clear()
end
