-- What KaLiHUD_Probe keeps of each single change in play (Probe.lua's `changes`, told by the addon's own judge,
-- UI/Hub/Infos/Stats/Measure.lua): all that was read of the character without the thing and with it, as
-- hud/tools/measures.py plays it again. One that the cards say right, once, then counted; gone, kept as the thing come;
-- one they don't, its last reading with the lines that are off; two at once, nothing; a value sent late, never the next
-- one's; what it kept before 2026-12-16 let go; the explained ones first to go past its most. And what the spells of
-- each school say then (`schoolWords`), for the question hud/tools/measures.py answers.
local F = FakeWoW
KaLiHUDProbeDB = { effects = { aura = { ["990099"] = { n = 2 } } } }
loadAddon("KaLiHUD_Probe")
-- (a spell's description as the game gives it: nothing the first time it is asked, loaded from then on)
do
    local loaded, describe = {}, C_Spell.GetSpellDescription
    C_Spell.GetSpellDescription = function(spell)
        local text = loaded[spell] and describe(spell) or ""
        loaded[spell] = true
        return text
    end
    F.spellWords[133] = "Lance une boule de feu qui inflige 14 à 22 points de dégâts de Feu."
    F.spellWords[10199] = "Foudroie l'ennemi et lui inflige 331 à 389 points de dégâts de Feu."
end
login()
local Stats, Measure, StatCheck = ns.Stats, ns.Measure, ns.StatCheck
expect(KaLiHUDProbeDB.effects == nil, "what the probe kept of old is still there")
expect(type(Measure.heard) == "function", "the probe doesn't listen to the judge")

-- the strength, the attack power it gives and the health, each what the case gives it (the strength between two of its
-- points of block value)
local strength, health = 121, 1013
do
    local unitStat = UnitStat
    UnitStat = function(unit, i)
        if i == 1 then
            return strength, strength, 10, 0
        end
        return unitStat(unit, i)
    end
    UnitAttackPower = function() return 49 + 2 * strength, 20, 0 end
    UnitHealthMax = function() return health end
end
local function aura(name, spell, points)
    return { name = name, spellId = spell, icon = 1, applications = 0, auraInstanceID = spell, points = points }
end
-- the buffs and the values as they are now, read and judged
local function settle(auras, s, h)
    F.auras.HELPFUL, strength, health = auras, s or 121, h or 1013
    readAnew()
    Measure.Check()
end
local function list()
    return (KaLiHUDProbeDB.changes or {}).list or {}
end
local function count(t)
    local n = 0
    for _ in pairs(t) do
        n = n + 1
    end
    return n
end
-- a state with what differs over it, as the scenario `measured` makes it
local function over(state, diff)
    local out = {}
    for k, v in pairs(state) do
        out[k] = v
    end
    for k, v in pairs(diff) do
        out[k] = v or nil
    end
    out.calls = {}
    for _, calls in ipairs({ state.calls, diff.calls or {} }) do
        for call, answers in pairs(calls) do
            out.calls[call] = answers
        end
    end
    return out
end
settle({})

-- Strength of Earth's 8 (8076), as its points say: kept once, with all that was read before and after
do
    local earth, level = aura("Force de la Terre", 8076, { 8 }), UnitLevel
    earth.sourceUnit = "nameplate3"
    UnitLevel = function(unit)
        return unit == "nameplate3" and 14 or level(unit)
    end
    settle({ earth }, 129)
    UnitLevel = level
end
do
    local e = list()["aura 8076"]
    local states = KaLiHUDProbeDB.changes.states
    expect(e and e.kind == "aura" and e.id == 8076 and e.times == 1 and not e.off and e.class == "WARRIOR"
        and e.level == 23 and e.version == ns.VERSION, "a buff the cards say right isn't kept: "
        .. StatCheck.Literal(list()))
    expect(e and e.caster == 14, "the level of who cast it isn't kept: " .. tostring(e and e.caster))
    local before = e and states[e.before]
    expect(before and before.stats[1][2] == 121 and #before.auras.HELPFUL == 0 and count(states) == 1,
        "what was read without it isn't kept")
    local after, now = before and over(before, e.after), Stats.ReadState()
    -- (the schools' words, the probe's own beside what the addon reads: there from the first change on, the same after)
    expect(after and StatCheck.Literal(after.schoolWords) == StatCheck.Literal({ ARCANE = {}, FROST = {}, HOLY = {},
        NATURE = {}, SHADOW = {}, FIRE = { [133] = { 14, 22 }, [10199] = { 331, 389 } } }) and not e.after.schoolWords,
        "what the spells of each school say isn't kept: " .. StatCheck.Literal((after or {}).schoolWords))
    now.schoolWords = after and after.schoolWords
    -- (what was asked without it alone, the strength as it was, is still answered: no card asks it)
    local calls = {}
    for call in pairs(now.calls) do
        calls[call] = after and after.calls[call]
    end
    if after then
        after.calls = calls
    end
    expect(after and after.stats[1][2] == 129 and after.auras.HELPFUL[1].spellId == 8076
        and StatCheck.Literal(after) == StatCheck.Literal(now), "nor what was read with it, whole: "
        .. StatCheck.Literal(after or {}) .. " / " .. StatCheck.Literal(now))
end
-- gone: the same thing come, once more
settle({})
do
    local e = list()["aura 8076"]
    expect(count(list()) == 1 and e and e.times == 2 and e.after.stats[1][2] == 129,
        "a buff gone isn't kept as the same come: " .. StatCheck.Literal(list()))
end
-- first seen as it goes: kept as come all the same
settle({ aura("Deux", 990101), aura("Force de la Terre", 8076, { 8 }) }, 129)
settle({ aura("Deux", 990101) })
KaLiHUDProbeDB.changes = nil
settle({ aura("Deux", 990101), aura("Force de la Terre", 8076, { 8 }) }, 129)
KaLiHUDProbeDB.changes = nil
settle({ aura("Deux", 990101) })
do
    local e = list()["aura 8076"]
    local before = e and KaLiHUDProbeDB.changes.states[e.before]
    expect(before and before.stats[1][2] == 121 and e.after.stats[1][2] == 129,
        "a buff first seen as it goes isn't kept as come: " .. StatCheck.Literal(list()))
end
settle({})

-- the words of a school's spells moved with the thing: as they were without it, as they are with it
KaLiHUDProbeDB.changes = nil
F.spellWords[133] = "Lance une boule de feu qui inflige 15 à 24 points de dégâts de Feu."
F.spellWords[10199] = "Foudroie l'ennemi et lui inflige 364 à 428 points de dégâts de Feu."
settle({ aura("Force de la Terre", 8076, { 8 }) }, 129)
do
    local e = list()["aura 8076"]
    local before = e and KaLiHUDProbeDB.changes.states[e.before]
    expect(before and before.schoolWords.FIRE[10199][1] == 331 and e.after.schoolWords
        and e.after.schoolWords.FIRE[10199][1] == 364 and e.after.schoolWords.FIRE[133][2] == 24,
        "the words of a school's spells aren't read anew with each change: " .. StatCheck.Literal(list()))
end
settle({})

-- one the cards don't explain: its lines, its last reading
KaLiHUDProbeDB.changes = nil
settle({ aura("Inconnue", 990102) }, 121, 1063)
do
    local e = list()["! aura 990102"]
    expect(e and e.off and e.off.HEALTH == 50 and e.after.calls["UnitHealthMax player"][1] == 1063,
        "a buff the cards don't explain isn't kept with what they miss: " .. StatCheck.Literal(list()))
end
settle({})
settle({ aura("Inconnue", 990102) }, 121, 1073)
do
    local e = list()["! aura 990102"]
    expect(e and e.times == 2 and e.after.calls["UnitHealthMax player"][1] == 1073,
        "its last reading isn't the one kept: " .. StatCheck.Literal(e or {}))
end
settle({})
Measure.Clear()

-- two at once: nothing
KaLiHUDProbeDB.changes = nil
settle({ aura("Une", 990103), aura("Deux", 990104) }, 128)
expect(count(list()) == 0, "two at once are kept: " .. StatCheck.Literal(list()))
settle({})

-- a buff whose strength the game sends late, then another with its own 3: the late 5 no one's, never the next one's
settle({ aura("Tardive", 990105) })
settle({ aura("Tardive", 990105) }, 126)
settle({ aura("Tardive", 990105), aura("Suivante", 8076, { 3 }) }, 129)
do
    local e = list()["aura 8076"]
    expect(e and not e.off and e.after.stats[1][2] == 129 and KaLiHUDProbeDB.changes.states[e.before].stats[1][2] == 126,
        "a value sent late is the next buff's: " .. StatCheck.Literal(list()))
end
settle({})

-- past its most, the explained ones seen longest ago go first, and the states none needs
do
    local kept = KaLiHUDProbeDB.changes
    for i = 1, 60 do
        kept.list["aura " .. (995000 + i)] = { kind = "aura", id = 995000 + i, last = "2026-01-01 00:00:" .. i,
            before = "old" }
    end
    kept.list["! aura 995099"] = { kind = "aura", id = 995099, last = "2025-01-01", off = { HEALTH = 1 }, before = "old" }
    kept.states.old, kept.states.none = {}, {}
    Measure.Clear()
    settle({ aura("Inconnue", 990102) }, 121, 1063)
    settle({})
    Measure.Clear()
    expect(count(kept.list) == 60 and kept.list["! aura 995099"] and kept.list["! aura 990102"]
        and not kept.list["aura 995001"] and kept.states.old and not kept.states.none,
        "past its most, what isn't explained goes before the rest, or a state no change holds stays")
end
-- what doesn't come from a single change (a first reading, several at once, a level's values) is told with no change:
-- nothing kept of it, no error
do
    local before = count(KaLiHUDProbeDB.measureErrors or {})
    Measure.heard(nil, { HEALTH = 4 }, 3)
    expect(count(list()) == 60 and count(KaLiHUDProbeDB.measureErrors or {}) == before,
        "what no single change made is kept, or stops the probe: "
            .. StatCheck.Literal(KaLiHUDProbeDB.measureErrors or {}))
end
-- what /khprobe data says of them
do
    local said, own = {}, print
    print = function(...)
        said[#said + 1] = table.concat({ ... }, " ")
    end
    SlashCmdList.KALIHUDPROBE("data")
    print = own
    local text = table.concat(said, "\n")
    expect(text:find("single changes 60, 2 the cards don't explain", 1, true), "/khprobe data doesn't count them: " .. text)
end
expect(errors() == 0, "errors: " .. select(2, errors()))
