-- KaLi HUD's attack tables (Ikar 2026-11-29, of the sketches: "Option 1, bars. But not mega table, per type table,
-- opened separatly, and still the source column. Also, critical after hit, and crushing even after."; 2026-11-30:
-- "Implement the first version, we will iterate on the game after. Do not butcher the task. Do carefull analysis of
-- all the cases."): what a blow comes to against an enemy of a level, outcome by outcome, each kind of attack by its
-- own rolls (hud/docs/research-2026-11-29-attack-tables.md, « All the cases »). Pure: handed what the character is
-- (`me`) and whom it strikes or is struck by (`foe`), it gives each outcome's chance in percent, what a blow comes to
-- on average (`damage`, its rating: a plain hit's damage the 100, Ikar 2026-11-30: "One number, 100 percent mean that
-- on average, you will do 100% of your blow, even if split between parry, crit etc."; "same for reduction") and the
-- questions its figures leave open (keys: AttackTables.lua turns them into the card's asterisks). The rules are
-- Rules.lua's; where one has two figures while unknown, the bar draws the higher (« visez le plus haut », as the
-- thresholds), its question saying both. A table handed as `into` is filled again, nothing made: the lines read them
-- at each of the sheet's events (hud/tools/lua/scenarios/lean.lua).
local _, ns = ...

local Rolls = {}
ns.Rolls = Rolls

local max, min, floor = math.max, math.min, math.floor
local R = ns.RULES
local PER_POINT = R.PERCENT_PER_DEFENSE[1]
local NONE = {}
-- The resistance a level of the target above the caster gives it: the rule's figure, or its two while unknown, the
-- lower and the higher (read once: the rolls make nothing).
local RESIST_LOW, RESIST_HIGH
do
    local v = ns.Rule("RESIST_PER_LEVEL")
    local two = type(v) == "table"
    RESIST_LOW, RESIST_HIGH = two and min(v[1], v[2]) or v, two and max(v[1], v[2]) or v
end
-- (for the words of its question: AttackTables.lua's Tried.Lead)
function Rolls.LevelResistance()
    return RESIST_LOW, RESIST_HIGH
end

-- A chance held between 0 and 100 %.
local function chance(v)
    return max(0, min(100, v))
end
-- A player target's figures, an average player's of its level and class, never the character's own (Ikar 2026-12-02:
-- "never copy my stats to a target. If unknown, use estimated averages"; its own can't be read): `foe.estimate()`,
-- AttackTables.lua's Tried.Estimate, read as the roll is made: defenseOver and skillOver (its defence and its weapon
-- skill past its level's most: none), dodge, parry, block, shield, hit, crit; nil for a creature.
local function estimateOf(foe)
    return foe.player and type(foe.estimate) == "function" and foe.estimate() or nil
end
-- The higher of a rule's two figures while it is unknown, its one otherwise.
local function higher(v)
    if type(v) == "table" then
        return max(v[1], v[2])
    end
    return v
end
-- A question once in a list, in the order met; none kept without a list.
local function asked(asks, key)
    if not asks then
        return
    end
    for _, k in ipairs(asks) do
        if k == key then
            return
        end
    end
    asks[#asks + 1] = key
end
Rolls.Asked = asked
-- A table handed to be filled again, emptied; or a new one.
local function fresh(into)
    if not into then
        return { asks = {}, from = {} }
    end
    local asks = into.asks
    if asks then
        for i = #asks, 1, -1 do
            asks[i] = nil
        end
    else
        into.asks = {}
    end
    into.from = into.from or {}
    return into
end

-- Where each outcome's figure comes from (a roll's `from`, by outcome: Rules.lua's rule, or what the game's own
-- calls give, the sheet's figures and its glancing blows): what its question's panel says of it (the parry Forever's
-- own two levels above, the game's texts at the character's level and a raid boss's). Plain hits have none: what the
-- others leave.
-- (each outcome's, filled again: none but those given)
local function from(t, miss, dodge, parry, glance, block, crit, crush)
    local f = t.from
    f.miss, f.dodge, f.parry, f.glance, f.block, f.crit, f.crush = miss, dodge, parry, glance, block, crit, crush
end

-- Each kind's outcomes in the bar's order (Ikar 2026-11-29: "critical after hit, and crushing even after"): what the
-- enemy takes off the blow first, cold, then what lands, warm (Ikar the same day: "cold color for negative output,
-- warmer for positive").
Rolls.ORDERS = {
    white = { "miss", "dodge", "parry", "glance", "block", "hit", "crit" },
    special = { "miss", "dodge", "parry", "block", "hit", "crit" },
    ranged = { "miss", "block", "hit", "crit" },
    spell = { "miss", "hit", "crit" },
    taken = { "miss", "dodge", "parry", "block", "hit", "crit", "crush" },
}
Rolls.ORDERS.wand = Rolls.ORDERS.ranged

-- The enemies a card's rows stand against: one of the character's level (I), one and two above (II, III), a raid boss
-- three above (IV), the game's own four (the thresholds' tiers); then the target (its crosshair) when it is one to
-- attack, at its
-- level: a world boss at the level's cap as a raid boss, a skull's (« ?? ») ten above at least, a player its own
-- (no glancing, no crushing, an average player's avoidance, never a raid boss's figures), their questions said.
-- `target`: { level = its own, nil for a skull; boss = a raid boss; player = a player; estimate = Tried.Estimate }.
function Rolls.Foes(level, target)
    local foes = {}
    for n = 0, 3 do
        foes[n + 1] = { level = level + n, above = n, boss = n == 3, numeral = n + 1, asks = {} }
    end
    if target then
        local f = { target = true, player = target.player == true, estimate = target.estimate, asks = {} }
        if target.boss then
            f.above, f.boss = 3, true
        elseif not target.level then
            f.above, f.skull = R.SKULL_ABOVE[1], true
            asked(f.asks, "SKULL")
        else
            f.above = target.level - level
            f.boss = f.above == 3 and not f.player
        end
        f.level = level + f.above
        if f.player then
            asked(f.asks, "PLAYER")
        end
        foes[#foes + 1] = f
    end
    return foes
end

-- What a weapon of skill `skill` misses (alone and with two weapons), is dodged by and parried by, from the front,
-- against `foe` (its `level`, `above` the character's, `boss`), `most` the skill's most at the character's level: the
-- original game's sums by the gap of the enemy's defence, five points a level, to the skill (Rules.lua's WEAPON, where
-- they come from and what bears them out in Forever):
-- - missed 5 % and 0.1 % a point, 0.2 % a point once the gap passes 10; past 10 too, 0.2 % of the hit a point past
--   them counts for nothing (`ignored`, third returned; whether Forever does it asked, HIT_IGNORED: a raid boss's 8 %
--   of the texts and 9 % of the sheet's table);
-- - dodged 5 % and 0.1 % a point;
-- - parried 5 % and 0.1 % a point, 0.6 % a point once past 10, the skill counted to its most alone; two levels above,
--   Forever's own 10.8 % where the sums give less (PARRY_FOREVER); a raid boss's two figures of the game's texts
--   while unknown, a skill short on top; asked above the character's level and past 10 points (PARRY_NEAR, BOSS_PARRY).
-- A player 5 % and 0.04 % a point either way, its dodge and parry an average player's (estimateOf), none of a
-- creature's questions. Then the rules each comes from. `shots`: a ranged weapon's or a wand's, never parried: none
-- of the parry's questions (they had stood on the shots' rows, an asterisk for a figure no shot meets: the review of
-- 2026-12-01).
local function weaponBase(foe, skill, most, asks, shots)
    local W, dual = R.WEAPON, ns.Rule("DUAL_MORE")
    local gap = foe.level * 5 - skill
    if foe.player then
        -- (a player as an average one of its level, its own unread (Ikar 2026-12-02: "in pvp either we both can crit,
        -- or neither can", then "never copy my stats to a target. If unknown, use estimated averages"; it had had
        -- none, then the character's own): missed 5 % and 0.04 % a point of its defence past the skill, its defence
        -- its level's most; dodged and parried at its base chances, moved 0.04 % a point of its level's most past the
        -- skill, as the character's against its blows (Rolls.Taken's `over`)
        local m = estimateOf(foe)
        local miss = chance(W.miss[1] + (gap + (m and m.defenseOver or 0)) * PER_POINT)
        local shift = gap * PER_POINT
        local dodge = (m and m.dodge > 0) and chance(m.dodge + shift) or 0
        local parry = (m and m.parry > 0) and chance(m.parry + shift) or 0
        return miss, miss + dual, 0, dodge, parry, "PVP", "PVP", "PVP"
    end
    local past = gap > W.miss[3]
    local miss = chance(W.miss[1] + gap * (past and W.miss[4] or W.miss[2]))
    local ignored = past and (gap - W.miss[3]) * W.ignored or 0
    if ignored > 0 then
        asked(asks, "HIT_IGNORED")
    end
    local dodge = chance(W.dodge[1] + gap * W.dodge[2])
    -- (the game's own texts' figures: an enemy of the character's level at a skill at its most, a raid boss's)
    local texts = (foe.above == 0 and gap == 0) or (foe.boss and gap == ns.Rule("BOSS_LEVELS") * 5)
    local missFrom = texts and "TEXTS" or "WEAPON"
    local own = foe.level * 5 - min(skill, most)
    local parry = chance(W.parry[1] + own * (own > W.parry[3] and W.parry[4] or W.parry[2]))
    local parryFrom = (foe.above == 0 and own == 0) and "TEXTS" or "WEAPON"
    if foe.boss then
        local pair = ns.Rule("BOSS_PARRY")
        local more = (own - ns.Rule("BOSS_LEVELS") * 5) * W.parry[4]
        parry = type(pair) == "table" and { pair[1] + more, pair[2] + more } or pair + more
        parryFrom = "BOSS_PARRY"
        if ns.RuleAsked("BOSS_PARRY") and not shots then
            asked(asks, "BOSS_PARRY")
        end
    else
        local seen = R.PARRY_FOREVER[foe.above]
        if seen and parry < seen then
            parry, parryFrom = seen, "PARRY_FOREVER"
        end
        if (foe.above >= 1 or own > W.parry[3]) and not shots then
            asked(asks, "PARRY_NEAR")
        end
    end
    if foe.above > ns.Rule("BOSS_LEVELS") then
        asked(asks, "FAR")
    end
    return miss, miss + dual, ignored, dodge, parry, missFrom, missFrom, parryFrom
end
-- (the thresholds' too, Stats/Caps.lua's, and a weapon skill's tooltip's: one sum of what each level misses, dodges
-- and parries)
Rolls.WeaponBase = weaponBase

-- What an enemy takes of the sheet's critical strike (which holds the weapon skill against the character's own
-- level's most already, 0.04 % a point): where its defence passes the weapon's skill, the original game's 0.2 % a
-- point of it, the skill's share of the sheet taken back (Rules.lua's WEAPON: Forever keeps it, Magey's 2.97 % two
-- levels above for the rule's 2.72 where the Skills tab's 0.04 % a point gave 4.32); else 0.04 % a point the other way
-- (more crit against a defence below the skill). A player's 0.04 % a point. Asked past 10 points (CRIT_ABOVE: with a
-- skill short the probe saw fewer still, 2 in 142 blows where the rule gives 11; the original game's 1.8 % more
-- against a raid boss uncounted). Then where the crit comes from. (The white hits' ceiling too, Stats/Caps.lua's.)
function Rolls.CritTaken(level, skill, foe)
    local defense, most = foe.level * 5, level * 5
    if foe.player then
        -- (its defence past its level's most: none of an average player's, estimateOf)
        local m = estimateOf(foe)
        return (defense + (m and m.defenseOver or 0) - most) * PER_POINT
    elseif defense <= skill then
        return (defense - most) * PER_POINT
    end
    return (skill - most) * PER_POINT + (defense - skill) * R.WEAPON.crit
end
local function critTaken(level, skill, foe, asks)
    local taken = Rolls.CritTaken(level, skill, foe)
    local gap = foe.level * 5 - skill
    if foe.player or gap <= 0 then
        return taken, "SHEET"
    elseif gap > R.WEAPON.miss[3] then
        asked(asks, "CRIT_ABOVE")
        return taken, "CRIT_ABOVE"
    end
    return taken, "CRIT_GAP"
end

-- What the target's level resists of a magic blow on average (a spell's, a wand's shot): its resistance of each level
-- above the caster (Rules.lua's RESIST_PER_LEVEL: 5 or 8, the sources differing), which no penetration takes, over
-- five times the caster's level, three quarters of it, at most three quarters (the original game's); none for holy,
-- which none resists, nor at the caster's level or below. `me`: level, holy. By the rule's higher figure, what the
-- bars count, then by its lower.
local function levelResisted(me, foe)
    if me.holy or foe.above <= 0 then
        return 0, 0
    end
    local most = R.MOST[1] * 100
    local share = most * foe.above / max(1, me.level * 5)
    return min(most, share * RESIST_HIGH), min(most, share * RESIST_LOW)
end
-- (into a roll: what the level resists, `resisted` the higher and `resistedLow`, asked where they differ)
local function resisted(t, me, foe, asks)
    t.resisted, t.resistedLow = levelResisted(me, foe)
    if t.resisted > t.resistedLow then
        asked(asks, "LEVEL_RESIST")
    end
end

-- A weapon's blows against `foe`. `kind`: "white" (a hand's automatic attack, one roll: missed, dodged, parried,
-- glancing, blocked, then its crits, plain hits what's left, a crit past it pushed off the table), "special" (a
-- technique: landing first, no glancing, no two weapons' misses, then its own crit roll on what lands), "ranged" (a
-- bow's, a gun's, a crossbow's, thrown: missed, then its crit; never dodged, parried nor glancing, the Forever hunter
-- wiki's), "wand" (as ranged, its magic resisted by the target's level as a spell's: `resisted`). `me`: level, skill
-- (nil unread: its most, asked), hit, expertise, crit (the sheet's, of its kind), dual (two weapons),
-- glancing(skill, defense) (the game's own chance, in percent), holy (a wand's school). Each outcome within what those
-- before it on the roll leave (two weapons against an enemy far above, its glancing blows, fill it). Past 10 points of
-- its defence over the skill, part of the hit counts for nothing (weaponBase's `ignored`). No enemy's shield in the
-- rows: the card asks it. `into`: the table to fill again. Its outcomes by name, `landed` what lands (glancing blows
-- and blocks among it), its questions in `asks`.
function Rolls.Weapon(kind, me, foe, into)
    local t = fresh(into)
    local asks = t.asks
    for _, k in ipairs(foe.asks or NONE) do
        asked(asks, k)
    end
    local most = me.level * 5
    local skill = me.skill
    if type(skill) ~= "number" then
        skill = most
        asked(asks, "SKILL_UNREAD")
    end
    -- (each by the gap of the enemy's defence to the skill, a skill short of its most or past it in it: weaponBase;
    -- the hit less what of it counts for nothing past 10 points, the higher of a raid boss's two parries)
    local melee = kind == "white" or kind == "special"
    local miss, dualMiss, ignored, dodge, parry, missFrom, dodgeFrom, parryFrom = weaponBase(foe, skill, most, asks,
        not melee)
    local hit = max(0, (me.hit or 0) - ignored)
    -- (`missBase`: what the enemy's level and the skill make it before the hit, said where the hit covers it whole)
    t.missBase = chance((kind == "white" and me.dual) and dualMiss or miss)
    miss = chance(t.missBase - hit)
    dodge = (melee and dodge) and min(chance(dodge - (me.expertise or 0)), 100 - miss) or 0
    parry = (melee and parry) and min(chance(higher(parry) - (me.expertise or 0)), 100 - miss - dodge) or 0
    local glance = 0
    if kind == "white" and not foe.player and me.glancing then
        glance = min(chance(me.glancing(skill, foe.level * 5) or 0), 100 - miss - dodge - parry)
    end
    -- (a player blocks at its base chance with a shield the game shows on it alone, a weapon's blows and its shots,
    -- never a wand's magic; moved as its dodge: weaponBase. A blocked blow counted whole, as the blows taken's)
    local block = 0
    local m = kind ~= "wand" and estimateOf(foe)
    if m and m.shield and m.block > 0 then
        block = min(chance(m.block + (foe.level * 5 - skill) * PER_POINT), 100 - miss - dodge - parry - glance)
    end
    local taken, critFrom = critTaken(me.level, skill, foe, asks)
    local crit = (me.crit or 0) - taken
    from(t, missFrom, melee and dodgeFrom or nil, melee and parryFrom or nil, kind == "white" and "GLANCING" or nil,
        block > 0 and "PVP" or nil, critFrom, nil)
    t.miss, t.dodge, t.parry, t.glance, t.block = miss, dodge, parry, glance, block
    t.critLost = 0
    local lands = chance(100 - miss - dodge - parry)
    if kind == "white" then
        local room = chance(lands - glance - block)
        t.crit = min(max(0, crit), room)
        t.hit = room - t.crit
        -- (what of the crit the table has no room for: lost to white hits, the « crit cap »)
        t.critLost = max(0, crit - room)
    else
        t.crit = (lands - block) * chance(crit) / 100
        t.hit = lands - block - t.crit
    end
    t.crush = 0
    t.landed = lands
    t.resisted, t.resistedLow = 0, 0
    if kind == "wand" then
        resisted(t, me, foe, asks)
    end
    -- (its rating, `damage`: a plain hit's damage the 100, its crits 200 %, a glancing blow less the game's cut at this
    -- defence, `glanceCut` (me.glancingPenalty, in percent), a wand's shot less what the level resists)
    t.glanceCut = glance > 0 and me.glancingPenalty and me.glancingPenalty(skill, foe.level * 5) or 0
    t.damage = (t.hit + block + t.crit * R.CRIT_DAMAGE.weapon / 100 + glance * (1 - t.glanceCut / 100))
        * (1 - t.resisted / 100)
    return t
end

-- What a spell misses by the level: the game's 4, 5, 6 and 17 % from the target's level to three above; past it the
-- original game's 11 % more a level; a player three above or more 13 % and 7 % a level (the original game's PvP);
-- below the caster 3, 2, then 1 % (the same table the other way). `above`: the target's level less the caster's. Then
-- the rule it comes from.
local function spellMiss(above, boss, player, asks)
    if player and above >= 3 then
        return R.PVP_SPELL[1] + (above - 3) * R.PVP_SPELL[2], "PVP_SPELL"
    elseif boss or above == 3 then
        return ns.Rule("BOSS_SPELL_HIT"), "BOSS_SPELL_HIT"
    elseif above > 3 then
        asked(asks, "FAR")
        return R.FAR.spell[1] + (above - 3) * R.FAR.spell[2], "FAR"
    elseif above >= 0 then
        return ns.Rule("NEAR_SPELL_HIT", above), "NEAR_SPELL_HIT"
    end
    return ns.Rule("ENEMY_SPELL_MISS", min(3, -above)), "ENEMY_SPELL_MISS"
end
-- (the spells' hit thresholds' too, Stats/Caps.lua's)
Rolls.SpellMiss = spellMiss

-- A spell's against `foe`: missed by the level less the spell hit, none left once the hit matches it (the game's own
-- « To never miss », where the original game kept 1 %: Rules.lua's NEAR_SPELL_HIT), then its crit on what lands, a
-- second roll (the bars' share of it, as the blows' crits: Ikar 2026-11-30, "why not show crit as for phisical ?").
-- `me`: level, hit, crit (the sheet's one spell crit), holy (no resistance).
-- `resisted`: the average share of the damage the target's level resists (levelResisted), its own resistance on top
-- unknown (the card asks it).
function Rolls.Spell(me, foe, into)
    local t = fresh(into)
    local asks = t.asks
    for _, k in ipairs(foe.asks or NONE) do
        asked(asks, k)
    end
    local above = foe.above
    local base, missFrom = spellMiss(above, foe.boss, foe.player, asks)
    local miss = chance(base - (me.hit or 0))
    t.missBase = base
    from(t, missFrom, nil, nil, nil, nil, "SHEET", nil)
    local lands = 100 - miss
    t.miss, t.dodge, t.parry, t.glance, t.block, t.crush = miss, 0, 0, 0, 0, 0
    t.crit = lands * chance(me.crit or 0) / 100
    t.hit = lands - t.crit
    t.landed = lands
    resisted(t, me, foe, asks)
    -- (its rating, `damage`: what lands plain, its crits 150 %, less what the level resists)
    t.damage = (t.hit + t.crit * R.CRIT_DAMAGE.spell / 100) * (1 - t.resisted / 100)
    return t
end

-- (a chance of the sheet's against an enemy of another level: `over` less, within the `room` the roll leaves it; none
-- where the sheet gives none, as the original server: one who can't parry parries no lower enemy's blows either)
local function avoidance(v, over, room)
    if not v or v <= 0 then
        return 0
    end
    return min(chance(v - over), max(0, room))
end

-- An enemy's blows on the character, one roll: missed, dodged, parried, blocked, its crits, its crushing blows, plain
-- hits what's left, each within what those before it leave. The game's own sums, which its sheet doesn't call (its 5 %
-- to miss, 0.04 % a point of the defence past its skill either way; its crushing blows 2 % a point of its skill past
-- the defence, at most its most, less 15: from three levels above, or nearer with a defence short of its most:
-- Camelot's GetEnemyChanceToMiss, GetEnemyCrushingBlowChance), its crits as seen in Forever, hardly any, whatever the
-- level and the defence (Rules.lua's ENEMY.critSeen, where the same code says 5 %), the original game's where it
-- has none (the dodge, parry and block 0.04 % a point of its skill past the defence's most lower, as much higher below
-- it). `me`: level, defense (the skill), dodge, parry, block (the sheet's), shield (worn: no block without). A player
-- strikes no crushing blow; its skill, hit and crits an average player's (estimateOf), its question says it. The Défense lines
-- and thresholds read it too (AttackTables.lua's Tried.Blows): one sum for both.
function Rolls.Taken(me, foe, into)
    local t = fresh(into)
    local asks = t.asks
    for _, k in ipairs(foe.asks or NONE) do
        asked(asks, k)
    end
    local skill, most, have = foe.level * 5, me.level * 5, me.defense or me.level * 5
    -- (a player as an average one: its weapon skill its level's most, no hit of its gear, estimateOf; its crits
    -- below)
    local m = estimateOf(foe)
    if m then
        skill = skill + m.skillOver
    end
    local diff = skill - have
    local miss = chance(R.ENEMY.miss - diff * PER_POINT - (m and m.hit or 0))
    local over = (skill - most) * PER_POINT
    if over ~= 0 then
        asked(asks, "AVOID_LEVEL")
    end
    local dodge = avoidance(me.dodge, over, 100 - miss)
    local parry = avoidance(me.parry, over, 100 - miss - dodge)
    local block = me.shield and avoidance(me.block, over, 100 - miss - dodge - parry) or 0
    local avoided = min(100, miss + dodge + parry + block)
    -- (its crits' and its crushing blows' chances, `critChance` and `crushChance`, the Défense lines' and thresholds';
    -- each within what those before it on the roll leave)
    -- (a creature's as seen in Forever, whatever the level and the defence: Rules.lua's ENEMY. A player's an
    -- average player's base (Ikar 2026-12-02: "in pvp either we both can crit, or neither can"), less 0.04 % a
    -- point of the defence past its level's most, as the character's on it (Rolls.CritTaken); with no estimate
    -- given, the game's own sum for any attacker, the same 5 % and 0.04 % a point of its skill past the defence
    -- (Camelot's GetEnemyCritChance))
    local critChance = R.ENEMY.critSeen
    if m then
        critChance = chance(m.crit - (have - foe.level * 5) * PER_POINT)
    elseif foe.player then
        critChance = chance(R.ENEMY.crit + diff * PER_POINT)
    else
        asked(asks, "ENEMY_CRIT")
    end
    local crit = min(critChance, 100 - avoided)
    local crushChance = 0
    local past = skill - min(have, most)
    if not foe.player and past >= R.ENEMY.crushFrom then
        crushChance = chance(past * R.ENEMY.crush[1] - R.ENEMY.crush[2])
    end
    local crush = min(crushChance, max(0, 100 - avoided - crit))
    local avoidFrom = over ~= 0 and "AVOID" or "SHEET"
    from(t, foe.player and "PVP" or "ENEMY", avoidFrom, avoidFrom, nil, avoidFrom, foe.player and "PVP" or "ENEMY_CRIT",
        "CRUSH")
    t.miss, t.dodge, t.parry, t.glance, t.block, t.missBase = miss, dodge, parry, 0, block, nil
    t.crit, t.crush, t.critChance, t.crushChance = crit, crush, critChance, crushChance
    t.hit = max(0, 100 - avoided - crit - crush)
    -- (what doesn't land at all, the Défense's avoidance; with the blocks, what doesn't land whole)
    t.evaded, t.avoided = miss + dodge + parry, avoided
    t.landed = chance(100 - miss - dodge - parry)
    -- (its rating, `damage`: what of an enemy's blow the character takes on average, its crits 200 %, its crushing
    -- blows 150 %, a blocked blow whole (the block apart: a fixed amount, whatever the blow), then the armour's cut
    -- against its level, `armorCut` (me.armorCut(level), in percent))
    t.armorCut = me.armorCut and me.armorCut(foe.level) or 0
    t.damage = (t.hit + block + crit * R.CRIT_DAMAGE.enemy / 100 + crush * R.CRIT_DAMAGE.crush / 100)
        * (1 - t.armorCut / 100)
    return t
end

-- What a resistance takes off a caster's spells on average (`level` the character's, `foe` the caster, an enemy of a
-- level: their misses the level's alone, whatever their school; a resistance's card says this level by level,
-- Caps.lua's CAPS): the resistance and the levels' the character stands above it, over five times its level, three
-- quarters of it, at most three quarters (the original game's most); then whether the figure uncut passes it (its
-- question: the sheet counts on past it). The levels' part by the rule's lower figure, the cautious one here; then
-- what its higher would make it, where the two differ (a caster below the character: both said, asked).
function Rolls.Resisted(level, resistance, foe)
    local most = R.MOST[1] * 100
    local above, over = max(0, level - foe.level), max(1, foe.level * 5)
    local whole = most * (resistance + RESIST_LOW * above) / over
    local more = most * (resistance + RESIST_HIGH * above) / over
    return min(most, whole), whole > most, more > whole and min(most, more) or nil
end

-- A roll as it is shown (Ikar 2026-12-01, of « 40,4 + 40 × 0,65 + 4,7 × 2 » under « 75,7 % », a sum that came to
-- 75,8, each figure rounded on its own, and of shares that came to 100,1: "yes"): its shares to a tenth so that they
-- come to 100 (the tenths the rounding leaves over to those it cut the most, the later outcome among equals), what is
-- taken off all that lands to a tenth of a percent, and its rating worked out of these. The line, the bar, its hover
-- and its sum then say the same figures, and the sum comes to its result. `kind`: the roll's (ORDERS). In place,
-- nothing made: the lines read it at each of the sheet's events (lean.lua). The lines and thresholds of the Défense
-- read the roll as it is, unrounded.
local shownTenths, shownLeft = {}, {}
local function tenth(v)
    return floor((v or 0) * 10 + 0.5) / 10
end
function Rolls.Shown(kind, t)
    local order = Rolls.ORDERS[kind]
    local total = 0
    for i, key in ipairs(order) do
        local v = (t[key] or 0) * 10
        local whole = floor(v + 1e-6)
        shownTenths[i], shownLeft[i] = whole, v - whole
        total = total + whole
    end
    for _ = 1, min(#order, max(0, floor(1000 - total + 0.5))) do
        local best
        for i = 1, #order do
            if not best or shownLeft[i] >= shownLeft[best] - 1e-6 then
                best = i
            end
        end
        shownTenths[best], shownLeft[best] = shownTenths[best] + 1, -1
    end
    for i, key in ipairs(order) do
        t[key] = shownTenths[i] / 10
    end
    t.glanceCut, t.armorCut = tenth(t.glanceCut), tenth(t.armorCut)
    t.resisted, t.resistedLow = tenth(t.resisted), tenth(t.resistedLow)
    t.landed = max(0, 100 - t.miss - t.dodge - t.parry)
    local C = R.CRIT_DAMAGE
    if kind == "taken" then
        t.damage = (t.hit + t.block + t.crit * C.enemy / 100 + t.crush * C.crush / 100) * (1 - t.armorCut / 100)
    elseif kind == "spell" then
        t.damage = (t.hit + t.crit * C.spell / 100) * (1 - t.resisted / 100)
    else
        t.damage = (t.hit + t.crit * C.weapon / 100 + t.glance * (1 - t.glanceCut / 100)) * (1 - t.resisted / 100)
    end
    return t
end
