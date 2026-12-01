-- KaLi HUD's attributes: the thresholds worth reaching, level by level. Its head takes what it uses of the files before
-- it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, L, ceil, floor, max, min = Shared.Format, Shared.L, Shared.ceil, Shared.floor, Shared.max, Shared.min
local Stats, G, percent, number, hitBy = Shared.Stats, Shared.G, Shared.percent, Shared.number, Shared.hitBy
local critBy, LIST, Tried, PERCENT_PER_DEFENSE = Shared.critBy, Shared.LIST, Shared.Tried, Shared.PERCENT_PER_DEFENSE
local weaponSkill, percentText, level = Shared.weaponSkill, Shared.percentText, Shared.level

-- ---------- Caps (Ikar 2026-11-19: "find for every carachteristic any possible cap, golden value etc.", then "go for
-- the live") ----------
-- The values worth reaching that this build's own texts and sheet code state, each against the value now: reached, or
-- what's missing. Against a raid boss, never to miss: 8 % with weapons, 17 % with spells, 27 % with two weapons
-- (CR_*_HIT_CAP_TOOLTIP, which has them as text alone); no critical strike from one: the defence that takes its 5 %
-- away, three levels above, at 0.04 % a point (the sheet's GetEnemyCritChance: five a level and 140, the 440 its
-- text names at 60); never dodged by one: 6.5 % of expertise (CR_EXPERTISE_TOOLTIP); the armour's most, 75 %
-- (ARMOR_MAX_EFFECTIVENESS_TOOLTIP), the armour that gives it asked of the game's own call, value by value; a
-- resistance's most on average, 75 % at five points a level (ExpectedSpellResistance).
-- Not all of them sure, and marked so (`unsure`): Forever's Skills tab takes 0.04 % of hit, dodge and parry a point of
-- weapon skill under a raid boss's 315 (0.6 % at 300), and nothing says whether the texts' 8 %, 27 % and 6.5 % hold it
-- already; a resistance's 75 % is the original game's, no text of this one's stating it; and a raid boss's parry is
-- 16.5 % in two of the game's texts and 14 % in the one its sheet shows, no figure in its code, none tested (the
-- raids open on 2026-12-09): both given, reached at the higher. The weapons' hit too (Ikar 2026-11-19: "do 10"): 8 %
-- in the texts, 9 % in the sheet's own code (CharacterHitFrame_OnEnter's meleeMissChances, a table it doesn't read),
-- and with two weapons 19 % more of either.
-- (what each level misses, dodges and parries: the attack tables' own sums, Rolls.WeaponBase and Rolls.SpellMiss, on
-- Rules.lua's figures, each with its source and what is known of it, two while the sources differ)
local BOSS_LEVELS, MOST = ns.Rule("BOSS_LEVELS"), ns.Rule("MOST")
-- `why`: the question the threshold leaves open, where there is one (two figures in the game, or none); `counts`:
-- whether the line's numeral goes by it (the kind of attack the line shows; the dodge, not the parry).
local function cap(list, label, have, need, missing, why, counts)
    list[#list + 1] = { label = label, reached = have >= need, missing = missing, why = why, counts = counts }
end
-- A figure a level's rows say with no threshold (what the enemy's blows come to, the glancing blows): neither reached
-- nor missing, in no numeral.
local function fact(list, label, why)
    list[#list + 1] = { label = label, why = why, fact = true }
end
-- A ceiling's row, or what else is no goal within reach (Ikar 2026-12-01, of « Plafond des coups blancs : 52,6 % — il
-- manque 46,4 % », a ceiling given a goal's words): its figure, then where the character stands (`tail`, in the
-- titles' bronze; `good`: reached, in the green), no « il manque ».
local function stands(list, label, tail, why, good)
    list[#list + 1] = { label = label, why = why, fact = true, tail = tail, good = good }
end
-- (what's missing, written short: « 3 % », never « 3,0 % »)
local function short(v)
    return percentText(Tried.Tenth(v))
end
-- What the armour takes off the blows of an enemy of the character's level, in percent, the game's own (the sheet's
-- armour tooltip); and the armour. The armour what is tried would make while what would be is read, the game's own
-- call taking any (Ikar 2026-11-25: "damage reduction too").
function Stats.ArmorCut()
    local _, effective = ns.Plain(UnitArmor("player"))
    effective = type(effective) == "number" and max(0, effective + Tried.Change("ARMOR")) or effective
    local share = type(effective) == "number"
        and ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectiveness, effective, UnitEffectiveLevel("player")))
    return type(share) == "number" and share * 100 or nil, effective
end
-- The levels of enemy the game's figures go to (Ikar 2026-11-20: "met un lvl avec dans l'info box tous les lvl, la
-- liste, comment, pourquoi"; "chiffre romain"): one of the character's level (I), one and two above (II, III), a raid
-- boss three above (IV); the game has no fifth. Each its rows, from `base` the level it counts from.
local ROMAN = { "I", "II", "III", "IV" }
Stats.ROMAN = ROMAN
-- A numeral's gold, and the words « Comment » and « Pourquoi »: the game's own (NORMAL_FONT_COLOR).
local TIER = "ffffd100"
Stats.TIER = TIER
local function tiersOf(base, fill)
    local tiers = {}
    for n = 1, #ROMAN do
        local t = { above = n - 1, level = base + n - 1, boss = n == #ROMAN, rows = {} }
        fill(t.rows, t.above, t.boss, t.level)
        tiers[n] = t
    end
    return tiers
end
-- The line's numeral: the highest level whose rows that count are all reached, every level under it too; nil for
-- none.
local function numeral(caps)
    local got
    for n, t in ipairs(caps and caps.tiers or Tried.NONE) do
        local any, all = false, true
        for _, c in ipairs(t.rows) do
            if c.counts then
                any, all = true, all and c.reached
            end
        end
        if not (any and all) then
            break
        end
        got = n
    end
    return got and ROMAN[got] or nil
end
-- The skill of the weapon in `slot` for the thresholds of the attacks made with it, which count the enemy's defence
-- against it (Rolls.WeaponBase, the attack tables' own sums: a skill short of its most more to reach, one past it, a
-- race's or an item's, less; Ikar 2026-11-30, of its being counted for nothing: "Yes, fix."): its value (its most
-- with no weapon of a skill there, a fishing pole, and unread), its most, its name, and whether it is read.
local function skillFor(slot)
    local have, most, name = weaponSkill(slot)
    local cap = level() * 5
    if type(have) ~= "number" then
        -- (no weapon of a skill there: nothing short, no question; unread: its most, asked)
        return cap, cap, nil, have == false
    end
    return have, most, name, true
end
-- Under the thresholds, that a skill short of its most, or past it, is counted in them (no question: the sums').
local function skillNote(list, name, have, most)
    if name and have ~= most then
        list[#list + 1] = { note = string.format(have < most and L.STAT_SKILL_SHORT or L.STAT_SKILL_OVER, name,
            number(have), number(most)) }
    end
end
-- The target as a card of levels takes it, the bars' own way (Rolls.Foes, AttackTables.lua's Tried.RollTarget, made
-- after this file and read when a card is): how far above `base` it stands; whether its figures are a raid boss's
-- (three levels above, or a world boss at the level's cap); whether it is a skull's (« ?? »: ten levels above, the
-- least it can be, asked); whether it is a player. Nil with no target to attack.
function Stats.TargetAbove(base)
    local target = Tried.RollTarget()
    if not target then
        return nil
    end
    local above, skull
    if target.boss then
        above = BOSS_LEVELS
    elseif not target.level then
        above, skull = ns.Rule("SKULL_ABOVE"), true
    else
        above = target.level - base
    end
    return above, target.boss == true or (above == BOSS_LEVELS and not target.player), skull, target.player
end
-- The target's own rows on a card of thresholds, under the raid boss's, whatever its level (Ikar 2026-12-01: "where I
-- focus a target, click on it basically, I expect a row, bellow raid boss, specific to that target"; of his "I don't
-- a selected level, when selecting a target" of the night before, read as a target of another level than the four
-- alone: one of the four had worn « · votre cible » on its level and had no rows of its own; "no"). `fill` as the
-- levels' (tiersOf's), `above` the target's level less `base`, a raid boss's figures three levels above as the bars'
-- row. `quick`: none, a line's numeral going by the four levels alone. `any`: for a player too (the armour, a
-- resistance: the game's own sums by the level alone); a creature's sums else, none for a player. A skull's ten
-- levels above, its header asking it (CardTexts.lua).
local function targetTier(caps, base, fill, quick, any)
    if quick then
        return
    end
    local above, boss, skull, player = Stats.TargetAbove(base)
    if not above or (player and not any) then
        return
    end
    local rows = {}
    fill(rows, above, boss, base + above)
    if #rows > 0 then
        caps.target = { level = base + above, skull = skull, rows = rows }
    end
end
-- The armour that takes `share` of a blow from one of level `lvl`, by the game's own sum: doubled until it does, then
-- halved down to the point; nil when the game says nothing, or never gets there.
local function armorFor(share, from, lvl)
    local get = C_PaperDollInfo.GetArmorEffectiveness
    local low, high, got = from, max(from, 1), nil
    for _ = 1, 24 do
        got = ns.Plain(ns.Call(get, high, lvl))
        if not got or got >= share then
            break
        end
        low, high = high, high * 2
    end
    if not got or got < share then
        return nil
    end
    for _ = 1, 30 do
        local mid = (low + high) / 2
        local v = ns.Plain(ns.Call(get, mid, lvl))
        if not v then
            return nil
        elseif v >= share then
            high = mid
        else
            low = mid
        end
    end
    return ceil(high - 0.001)
end
-- Each threshold's row: what it is and its figure (`what`), reached or what's missing.
local function row(what, figure)
    return string.format(L.STAT_TIER_ROW, what, figure)
end
-- One of a need of two figures, the game giving both: reached at the higher, what's short of each, the question said.
local function capEither(list, what, have, few, many, why, counts)
    cap(list, row(what, string.format(L.STAT_CAP_EITHER, percentText(few), percentText(many))), have, many,
        string.format(L.STAT_CAP_EITHER, short(max(0, few - have)), short(many - have)), why, counts)
end
-- The hit's thresholds, one kind of attack's, its line's (Ikar 2026-11-30: "if they are separate, separate them"):
-- level by level what never missing takes, a weapon's by its skill against the enemy's defence (Rolls.WeaponBase), two
-- weapons' beside the melee's; two figures where the enemy's defence passes the skill by more than 10 points, the hit's
-- first points counting for nothing there in the original game (asked: a raid boss's 8 and 9 %), a question too where
-- the weapon's skill can't be read; the spells' the level's alone, none missing once reached (the game's own word).
-- The target's rows after them (targetTier), asked past the game's tables (FAR); none for the line's numeral
-- (`quick`).
function Tried.HitCaps(channel, quick)
    local m, r, s, main, off = hitBy()
    if not m then
        return nil
    end
    local have, most, name, read = skillFor(channel == "r" and 18 or 16)
    local unread = not read and L.STAT_WHY_SKILL_UNREAD or nil
    local dual = channel == "m" and ns.Call(IsDualWielding)
    local function hit(list, word, need, more, value, why, counts)
        if more > 0 then
            capEither(list, word, value, need, need + more, why, counts)
        else
            cap(list, row(word, percentText(need)), value, need, short(need - value), why, counts)
        end
    end
    local caps = { notes = {}, lead = L.STAT_LEAD_HIT, how = L.STAT_HOW_HIT, goal = L.STAT_GOAL_HIT }
    -- (what each level misses, the attack tables' own sums: Rolls.WeaponBase, Rolls.SpellMiss)
    local foe = {}
    local function fill(list, above, boss, at)
        local far = above > BOSS_LEVELS and Tried.RollTitle("FAR") or nil
        if channel == "s" then
            hit(list, G("SPELLS", "Spells"), ns.Rolls.SpellMiss(above, boss), 0, s, far, true)
            return
        end
        foe.above, foe.boss, foe.level = above, boss, at
        local miss, dualMiss, ignored = ns.Rolls.WeaponBase(foe, have, most)
        local why = ignored > 0 and Tried.Why("HIT_IGNORED", level(), have, foe) or far or unread
        hit(list, channel == "r" and G("RANGED", "Ranged") or G("MELEE", "Melee"), miss, ignored, channel == "r" and r or m,
            why, true)
        if dual then
            hit(list, L.STAT_CAP_DUAL, dualMiss, ignored, min(main, off), why)
        end
    end
    caps.tiers = tiersOf(level(), fill)
    targetTier(caps, level(), fill, quick)
    if channel ~= "s" then
        skillNote(caps.notes, name, have, most)
    end
    return caps
end
-- Each a function giving { tiers, notes, target, how, goal }: its rows level by level, what a weapon's skill short of
-- its most adds (notes), the target's own rows (targetTier), how the figures
-- are had and why they're worth it; nil when the value can't be read. `quick`: for the line's numeral, what's
-- missing not worked out (the armour's asks the game some fifty times), nor the target's rows where they cost a sum.
local CAPS = {
    MELEE_HIT = function(quick) return Tried.HitCaps("m", quick) end,
    RANGED_HIT = function(quick) return Tried.HitCaps("r", quick) end,
    SPELL_HIT = function(quick) return Tried.HitCaps("s", quick) end,
    -- the white hits' glancing blows level by level and on the target, how often and what each takes off
    -- (Tried.GlancingAt), as the line says them at the character's level: what is, no threshold to reach
    GLANCING = function()
        local caps = { notes = {}, lead = L.STAT_LEAD_GLANCING, how = L.STAT_HOW_GLANCING, goal = L.STAT_GOAL_GLANCING,
            unnumbered = true }
        local function fill(list, _, _, at)
            local chance, cut = Tried.GlancingAt(at * 5)
            if chance then
                fact(list, row(L.STAT_TIER_GLANCING, Tried.GlancingRow(chance, cut)))
            end
        end
        caps.tiers = tiersOf(level(), fill)
        targetTier(caps, level(), fill)
        return caps
    end,
    -- The critical strikes white hits can hold (the review of 2026-11-21's proposals; Ikar: "go for the glancing"),
    -- where the line shows the melee's: a white hit, the main hand's automatic attack, takes one roll on a table, its
    -- misses (the hit counted, the two weapons' 19 % more), dodges (the expertise counted), glancing blows and critical
    -- strikes in that order, plain hits what's left; past what the others leave, a critical strike more takes a plain
    -- hit's place no more, lost on white hits (from behind; in front the parry takes more). The glancing blows asked of
    -- the game at each level's defence (Tried.GlancingAt), said as a figure. An enemy whose defence passes the
    -- weapon's skill takes some critical strikes, which the sheet's must hold more (Rolls.CritTaken: 0.2 % a point);
    -- two figures where the hit's first points may count for nothing (past 10 points), reached at the higher. The
    -- techniques roll apart: none.
    MELEE_CRIT = function(quick)
        local m = critBy()
        local _, _, _, main = hitBy()
        if not (m and main) then
            return nil
        end
        local have, most, _, read = skillFor(16)
        local unread = not read and L.STAT_WHY_SKILL_UNREAD or nil
        local expertise = ns.Plain(GetExpertise())
        expertise = type(expertise) == "number" and expertise or 0
        local dual = ns.Call(IsDualWielding)
        local what = dual and (L.STAT_TIER_WHITE_CAP .. ", " .. L.STAT_CAP_DUAL) or L.STAT_TIER_WHITE_CAP
        local caps = { notes = {}, lead = L.STAT_LEAD_CRIT, how = L.STAT_HOW_CRIT, goal = L.STAT_GOAL_CRIT,
            unnumbered = true }
        local foe = {}
        local function fill(list, above, boss, at)
            local defense = at * 5
            local glancing, cut = Tried.GlancingAt(defense)
            if not glancing then
                return
            end
            if glancing > 0 then
                fact(list, row(L.STAT_TIER_GLANCING, Tried.GlancingRow(glancing, cut)))
            end
            -- (what each level misses and dodges, and takes of a crit, by the weapon's skill: the attack tables' own
            -- sums; the lower ceiling where the hit's first points count for nothing, past 10 points)
            foe.above, foe.boss, foe.level = above, boss, at
            local missed, dualMissed, ignored, dodge = ns.Rolls.WeaponBase(foe, have, most)
            if dual then
                missed = dualMissed
            end
            local dodged = max(0, dodge - expertise)
            local taken = ns.Rolls.CritTaken(level(), have, foe)
            local function ceiling(hit)
                return max(0, min(100, 100 - max(0, missed - hit) - dodged - glancing + taken))
            end
            local few, many = ceiling(max(0, main - ignored)), ceiling(main)
            -- (a ceiling, no goal: how far the crit is of use, then the character's own, and what of it is past the
            -- ceiling, lost; two figures where the hit's first points may count for nothing, the higher the ceiling)
            local two = many - few > 0.005
            local figure = two and string.format(L.STAT_CAP_EITHER, percentText(few), percentText(many))
                or percentText(few)
            local over = m - (two and many or few)
            stands(list, row(what, figure), over >= 0.05
                and string.format(L.STAT_YOURS_OVER, percentText(m), short(over))
                or string.format(L.STAT_YOURS, percentText(m)), two and L.STAT_WHY_WHITE_CAP or unread)
        end
        caps.tiers = tiersOf(level(), fill)
        targetTier(caps, level(), fill, quick)
        return caps
    end,
    -- no critical strike from it: five points of defence a level of the enemy and its 5 % taken away, 0.04 % a point;
    -- what its blows come to, avoided or blocked, and where it has crushing blows, those that land and what leaves them
    -- no room: avoided or blocked, all its critical strikes leave (Tried.Blows, the blows taken's bars' own sum). The
    -- line's numeral the critical strike's alone. Its figures written short (« 20 % », where « 20,0 % » had stood
    -- beside « 19,2 % »), and asked against any other level, a target's below too (the same figures wear their
    -- asterisk on « Application, défense »): the review of 2026-12-01.
    DEFENSE = function(quick)
        local base, mod = ns.Plain(UnitDefenseSkill("player"))
        if not base then
            return nil
        end
        local have = max(0, base + (mod or 0))
        local foe = {}
        local function fill(list, above, _, at)
            local need = at * 5 + floor(ns.RULES.ENEMY.crit / PERCENT_PER_DEFENSE + 0.5)
            -- (the game's rule, its 5 %: asked, the enemies hardly striking critically in Forever)
            cap(list, row(L.STAT_TIER_NO_CRIT, string.format(L.STAT_DEFENSE_FIGURE, number(need))), have, need,
                number(need - have), Tried.RollTitle("ENEMY_CRIT"), true)
            local blows = Tried.Blows(at, Tried.blowsAt)
            if blows then
                foe.level = at
                local why = above ~= 0 and Tried.Why("AVOID_LEVEL", level(), nil, foe) or nil
                fact(list, row(L.STAT_TIER_AVOID, short(blows.avoided)), why)
                if blows.crushChance > 0 then
                    local room = 100 - blows.critChance
                    -- unsure only where the dodges, parries and blocks leave it less than its chance
                    fact(list, row(L.STAT_TIER_CRUSHING, string.format(L.STAT_CRUSHING_FIGURE,
                        short(blows.crush))), blows.crush < blows.crushChance and why or nil)
                    -- (what leaves them no room, and where the character stands: out of reach but for a tank's gear,
                    -- no « il manque »)
                    local reached = blows.avoided >= room
                    stands(list, row(L.STAT_TIER_NO_CRUSHING, string.format(L.STAT_NO_CRUSHING_FIGURE,
                        short(room))), reached and L.STAT_CAP_REACHED
                        or string.format(L.STAT_YOU, short(blows.avoided)), why, reached)
                end
            end
        end
        local caps = { notes = {}, lead = L.STAT_LEAD_DEFENSE, how = L.STAT_HOW_DEFENSE, goal = L.STAT_GOAL_DEFENSE }
        caps.tiers = tiersOf(level(), fill)
        targetTier(caps, level(), fill, quick)
        return caps
    end,
    -- never dodged, the line's; never parried: 5 % at the character's level (CR_EXPERTISE_TOOLTIP's « créatures de
    -- même niveau »; the full review of 2026-11-20), a raid boss's one figure or the other, none in the game for one or
    -- two levels above; each with what the weapon's skill lacks of its most on top
    EXPERTISE = function(quick)
        local main = ns.Plain(GetExpertise())
        if type(main) ~= "number" then
            return nil
        end
        local have, most, name, read = skillFor(16)
        local unread = not read and L.STAT_WHY_SKILL_UNREAD or nil
        local caps = { notes = {}, lead = L.STAT_LEAD_EXPERTISE, how = L.STAT_HOW_EXPERTISE,
            goal = L.STAT_GOAL_EXPERTISE }
        -- (what each level dodges and parries by the weapon's skill, the attack tables' own sums: the parry above the
        -- character's level asked, as on the bars)
        local foe = {}
        local function fill(list, above, boss, at)
            foe.above, foe.boss, foe.level = above, boss, at
            local _, _, _, dodge, parry = ns.Rolls.WeaponBase(foe, have, most)
            cap(list, row(L.STAT_TIER_NO_DODGE, percentText(dodge)), main, dodge, short(dodge - main),
                above > BOSS_LEVELS and Tried.RollTitle("FAR") or unread, true)
            if type(parry) == "table" then
                -- (its question's panel on its sum where the skill is short: Tried.Lead)
                capEither(list, L.STAT_TIER_NO_PARRY, main, parry[1], parry[2],
                    Tried.Why("BOSS_PARRY", level(), have, foe))
            else
                cap(list, row(L.STAT_TIER_NO_PARRY, percentText(parry)), main, parry, short(parry - main),
                    (above > 0 or at * 5 - min(have, most) > 10) and Tried.Why("PARRY_NEAR", level(), have, foe)
                    or unread)
            end
        end
        caps.tiers = tiersOf(level(), fill)
        targetTier(caps, level(), fill, quick)
        skillNote(caps.notes, name, have, most)
        return caps
    end,
    -- the armour's most, 75 %, at each level by the game's own call, and the armour short of it
    ARMOR = function(quick)
        local _, effective = ns.Plain(UnitArmor("player"))
        local lvl = UnitEffectiveLevel("player")
        if not (effective and C_PaperDollInfo) then
            return nil
        end
        local function most(list, at, counts)
            local taken = ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectiveness, effective, at))
            if taken then
                local need = not quick and armorFor(MOST, effective, at)
                cap(list, row(L.STAT_TIER_ARMOR, Format.Percent(MOST)), taken, MOST - 0.00005,
                    need and string.format(L.STAT_ARMOR_POINTS, number(need - effective))
                    or short((MOST - taken) * 100), nil, counts)
            end
        end
        local caps = { notes = {}, lead = L.STAT_LEAD_ARMOR, how = L.STAT_HOW_ARMOR, goal = L.STAT_GOAL_ARMOR }
        local function fill(list, _, _, at)
            most(list, at, true)
        end
        caps.tiers = tiersOf(lvl, fill)
        -- against the target, an enemy of another level than these four: the same call at its level, whatever it is
        targetTier(caps, lvl, fill, quick, true)
        return caps
    end,
}
for _, s in ipairs(LIST) do
    s.caps = CAPS[s.key]
    -- a resistance's most on average, 75 %, five points a level of the enemy; the target's of another level too; each
    -- level what the resistance takes off its spells on average (Rolls.Resisted: the enemies' spells by school, Ikar
    -- 2026-11-30: "Isn't it just damage bonus and résistance ?"), its question where the original game's most cuts it
    if s.school then
        s.caps = function()
            local _, _, effective = ns.Plain(UnitResistance("player", s.school))
            if not effective or level() <= 0 then
                return nil
            end
            local function most(list, at, counts)
                cap(list, row(L.STAT_TIER_RESIST, Format.Percent(MOST)), effective, at * 5,
                    string.format(L.STAT_RESIST_POINTS, number(at * 5 - effective)), L.STAT_WHY_RESIST, counts)
                -- (then what it takes off now, as the defence's facts after its threshold; against a caster below
                -- the character, the levels' part its rule's two figures, both, asked: Rolls.Resisted)
                local resisted, past, more = ns.Rolls.Resisted(level(), effective, { level = at })
                local figure, why = short(resisted), past and L.STAT_WHY_RESIST or nil
                if more and short(more) ~= figure then
                    figure = string.format(L.STAT_CAP_EITHER, figure, short(more))
                    why = why or Tried.RollTitle("LEVEL_RESIST")
                end
                fact(list, row(L.STAT_TIER_RESISTED, figure), why)
            end
            local caps = { notes = {}, lead = L.STAT_LEAD_RESIST, how = L.STAT_HOW_RESIST, goal = L.STAT_GOAL_RESIST }
            local function fill(list, _, _, at)
                most(list, at, true)
            end
            caps.tiers = tiersOf(level(), fill)
            targetTier(caps, level(), fill, nil, true)
            return caps
        end
    end
end

-- (for the files after this one)
Shared.ROMAN, Shared.TIER, Shared.numeral = ROMAN, TIER, numeral
