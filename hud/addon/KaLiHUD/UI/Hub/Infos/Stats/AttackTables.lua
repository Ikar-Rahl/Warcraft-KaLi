-- KaLi HUD's attributes: the attack tables' lines and cards. Its head takes what it uses of the files before it, in the
-- TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, max = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.max
local Stats, G, number, hitBy, critBy = Shared.Stats, Shared.G, Shared.number, Shared.hitBy, Shared.critBy
local hasteBy, LIST, read, Tried, wornLink = Shared.hasteBy, Shared.LIST, Shared.read, Shared.Tried, Shared.wornLink
local PERCENT_PER_DEFENSE, weaponSkill, sourcesOf = Shared.PERCENT_PER_DEFENSE, Shared.weaponSkill, Shared.sourcesOf
local signed, percentText, ask, classFile = Shared.signed, Shared.percentText, Shared.ask, Shared.classFile
local level, ROMAN, sourceRows, WOULD_HEX = Shared.level, Shared.ROMAN, Shared.sourceRows, Shared.WOULD_HEX
local STAT_BY_KEY, plainText = Shared.STAT_BY_KEY, Shared.plainText
local percent, SCHOOL_ORDER, min = Shared.percent, Shared.SCHOOL_ORDER, Shared.min

-- ---------- The attack tables ----------
-- (Ikar 2026-11-29 and 30: Rolls.lua's head.) A line each kind of attack, its card the bars: what a blow
-- comes to, level by level (I, II, III, IV, the target its crosshair), each outcome in its colour (StatCard.lua's ROLL_COLORS),
-- each figure the game doesn't give its asterisk, the panel of its question saying what is known, the cases and why
-- the bar draws what it draws. « Application, mêlée » and « Application, techniques » under Mêlée, « Application,
-- main gauche » with two weapons; « Application, distance » under Distance, « Application, baguette » under Baguette;
-- « Application, défense » under Défense; « Application, sorts » under Sorts, every school at once (the names: the
-- lines' block below); each resistance's card its enemies' spells', level by level. The cards' sources what makes the
-- bars (the hit and the crit of the kind and what makes each, the weapon's skill, the expertise; the defence, the
-- dodge, the parry, the block), what they give on the right (what a blow comes to on average, at the character's
-- level and on the target). Nothing in a fight, the game hiding its figures then.

-- The rolls' questions (Rolls' keys), each its title: the cards' own sentence where they ask it already, else the
-- roll's; each with what more it says (`_MORE`), wherever it is asked (Tried.MORE). The kind's own, which hold for
-- every row, on the column's title, « À savoir » (CARD_ASKS); the others after the rows they hold for.
Tried.ROLL_WHY = { HIT_IGNORED = "STAT_WHY_HIT_IGNORED", BOSS_PARRY = "STAT_WHY_BOSS_PARRY",
    AVOID_LEVEL = "STAT_WHY_AVOID_LEVEL", SKILL_UNREAD = "STAT_WHY_SKILL_UNREAD" }
Tried.CARD_ASKS = { SHIELD = true, SPECIAL = true, RANGED = true, WAND = true, ENEMY_CRIT = true, SPELL_RESIST = true,
    CRIT_DAMAGE = true }
-- (a string of the language's, nil where it has none: L gives the key back then)
function Tried.Text(key)
    local v = L[key]
    return v ~= key and v or nil
end
function Tried.RollTitle(key)
    return Tried.Text(Tried.ROLL_WHY[key] or ("ROLL_ASK_" .. key)) or key
end
function Tried.RollMore(key)
    return Tried.Text((Tried.ROLL_WHY[key] or ("ROLL_ASK_" .. key)) .. "_MORE")
end
-- What more each of the cards' own questions says, wherever it is asked (ask): by its title, or by its form for one
-- whose title holds a name (a buff's, a talent's, a rating's: STAT_WHY_CASTER's « %s : son montant… »).
Tried.MORE_NAMES = { "STAT_WHY_HIT_IGNORED", "STAT_WHY_BOSS_PARRY", "STAT_WHY_AVOID_LEVEL",
    "STAT_WHY_RESIST", "STAT_WHY_HAND", "STAT_WHY_FIGHT_SHARE", "STAT_WHY_WOULD", "STAT_WHY_SHARE", "STAT_WHY_HELD",
    "STAT_WHY_SKILL_UNREAD", "STAT_WHY_WHITE_CAP", "STAT_ADDON_ERROR_TIP", "STAT_ADDON_ERROR_LESS", "STAT_WHY_LEFT",
    "STAT_WHY_CASTER", "STAT_WHY_TALENT", "STAT_WHY_WORDS", "STAT_WHY_MEASURED", "STAT_WHY_ITEM_LEVEL",
    "STAT_WHY_RATING" }
Tried.MORE_FORMS = {}
-- (a form's pattern: its text as it is, each « %s » any name)
function Tried.PatternOf(form)
    local parts, from = {}, 1
    while true do
        local a, b = form:find("%s", from, true)
        parts[#parts + 1] = (form:sub(from, a and a - 1 or -1):gsub("[%%%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"))
        if not a then
            break
        end
        from = b + 1
    end
    return "^" .. table.concat(parts, ".-") .. "$"
end
for _, name in ipairs(Tried.MORE_NAMES) do
    local title, more = Tried.Text(name), Tried.Text(name .. "_MORE")
    if title and more then
        if title:find("%s", 1, true) then
            Tried.MORE_FORMS[#Tried.MORE_FORMS + 1] = { Tried.PatternOf(title), more }
        else
            Tried.MORE[title] = more
        end
    end
end
-- (each roll's own question's panel wherever its title is asked, a threshold's too: the expertise's parry above)
for _, key in ipairs({ "SKULL", "PLAYER", "PARRY_NEAR", "FAR", "CRIT_ABOVE", "ENEMY_CRIT", "SHIELD", "SPECIAL",
    "RANGED", "WAND", "SPELL_RESIST", "CRIT_DAMAGE", "LEVEL_RESIST" }) do
    local title = Tried.RollTitle(key)
    Tried.MORE[title] = Tried.MORE[title] or Tried.RollMore(key)
end
function Tried.MoreOf(why)
    local more = Tried.MORE[why]
    if more then
        return more
    end
    for _, form in ipairs(Tried.MORE_FORMS) do
        if why:find(form[1]) then
            return form[2]
        end
    end
end
-- What a question's panel says first, where its figure is a row's or a level's own: the sum with the figures at
-- hand (Ikar 2026-12-01: "they don't explain how the formula is done"; the panels said each rule in general, and no
-- figure of the reader's): the character's `level`, the weapon's `skill` (its most where unread), the enemy `foe`
-- (its level, how far above, a raid boss), the sheet's `crit` of the kind and the `expertise` where they count. The
-- rolls' own sums (Rolls.WeaponBase, Rolls.CritTaken), read again for the words alone. Nil for a question with no
-- figure of its own, or against a player. Since the review of 2026-12-01: a skill past its most named as it is
-- counted against the parry (« votre compétence d'arme (115) » had stood for a skill of 125 two lines under « (125) »);
-- a raid boss's parry with a skill short (22,5 % had stood under « 14 % ou 16,5 % » with no sum); the level's
-- resistance, its two figures.
function Tried.Lead(key, lvl, skill, foe, crit, expertise)
    if not (foe and type(lvl) == "number") or foe.player then
        return nil
    end
    local most, defense = lvl * 5, foe.level * 5
    skill = type(skill) == "number" and skill or most
    local W = ns.RULES.WEAPON
    local function figure(v)
        return percentText(Tried.Tenth(v))
    end
    if key == "HIT_IGNORED" then
        local _, _, ignored = ns.Rolls.WeaponBase(foe, skill, most)
        if ignored > 0 then
            return string.format(L.ROLL_LEAD_HIT_IGNORED, number(defense), number(defense - skill), number(skill),
                figure(ignored))
        end
    elseif key == "PARRY_NEAR" then
        local _, _, _, _, parry, _, _, from = ns.Rolls.WeaponBase(foe, skill, most)
        local own, lead = defense - min(skill, most), nil
        if from == "PARRY_FOREVER" then
            lead = string.format(L.ROLL_LEAD_PARRY_FOREVER, figure(parry))
        elseif type(parry) == "number" and own > 0 then
            lead = string.format(own > W.parry[3] and L.ROLL_LEAD_PARRY_STEEP or L.ROLL_LEAD_PARRY_GENTLE,
                figure(parry), number(own), number(defense), number(min(skill, most)))
            if skill > most then
                lead = lead .. " " .. string.format(L.ROLL_LEAD_PARRY_CAPPED, number(skill), number(most))
            end
        end
        if lead and (expertise or 0) > 0 then
            lead = lead .. " " .. string.format(L.ROLL_LEAD_EXPERTISE, figure(expertise))
        end
        return lead
    elseif key == "BOSS_PARRY" then
        -- (with a skill short of its most alone: at its most the bar draws the title's own figures)
        local _, _, _, _, parry = ns.Rolls.WeaponBase(foe, skill, most)
        local short = most - min(skill, most)
        if type(parry) == "table" and short > 0 then
            local lead = string.format(L.ROLL_LEAD_BOSS_PARRY, figure(parry[1]), figure(parry[2]), number(short),
                number(skill), number(most))
            if (expertise or 0) > 0 then
                lead = lead .. " " .. string.format(L.ROLL_LEAD_EXPERTISE, figure(expertise))
            end
            return lead
        end
    elseif key == "LEVEL_RESIST" then
        local above = foe.above or (foe.level - lvl)
        local low, high = ns.Rolls.LevelResistance()
        if above > 0 and high > low then
            local share = ns.RULES.MOST[1] * 100 * above / max(1, most)
            return string.format(L.ROLL_LEAD_LEVEL_RESIST, figure(share * low), figure(share * high),
                number(low * above), number(high * above), number(most))
        end
    elseif key == "CRIT_ABOVE" then
        local gap = defense - skill
        if gap > 0 and type(crit) == "number" then
            -- (the sheet's crit holds the skill against its most already: taken back, a skill at its most's)
            local full = crit - (skill - most) * PERCENT_PER_DEFENSE
            return string.format(L.ROLL_LEAD_CRIT, figure(max(0, crit - ns.Rolls.CritTaken(lvl, skill, foe))),
                figure(full), number(gap), number(defense), number(skill))
        end
    elseif key == "AVOID_LEVEL" then
        local over = defense - most
        if over ~= 0 then
            return string.format(over > 0 and L.ROLL_LEAD_AVOID_LESS or L.ROLL_LEAD_AVOID_MORE,
                figure(math.abs(over) * PERCENT_PER_DEFENSE), number(math.abs(over)), number(defense), number(most))
        end
    end
    return nil
end
-- (a threshold's question as its row hands it to `ask`: its title, with its lead where it has one and a card or a
-- tooltip is being made; its title alone for a line's numeral, nothing made)
function Tried.Why(key, lvl, skill, foe, crit, expertise)
    local title = Tried.RollTitle(key)
    local lead = Tried.questions and Tried.Lead(key, lvl, skill, foe, crit, expertise) or nil
    return lead and { title, lead } or title
end
-- Several questions behind one asterisk (a row's, the column title's): one panel, its title `title`, each question its
-- title in gold, its lead, then what more it says; one alone its own.
Tried.QUESTION_HEX = "ffffd100"
-- (one of the rolls' questions, wherever a figure asks it: the Défense's crit taken, as the blows taken's bars)
function Tried.AskRoll(key, lvl, skill, foe, crit, expertise)
    -- (its words looked up only while a card or a tooltip asks: a line's asterisk alone else)
    if not Tried.questions then
        return Stats.UNKNOWN
    end
    return ask(Tried.RollTitle(key), Tried.RollMore(key), Tried.Lead(key, lvl, skill, foe, crit, expertise))
end
function Tried.AskAll(keys, title, lvl, skill, foe, crit, expertise)
    if #keys == 0 then
        return nil
    elseif #keys == 1 then
        return Tried.AskRoll(keys[1], lvl, skill, foe, crit, expertise)
    end
    local parts = {}
    for _, key in ipairs(keys) do
        parts[#parts + 1] = Infos.Color(Tried.RollTitle(key), Tried.QUESTION_HEX)
        parts[#parts + 1] = Tried.questions and Tried.Lead(key, lvl, skill, foe, crit, expertise) or nil
        parts[#parts + 1] = Tried.RollMore(key)
    end
    return ask(title, table.concat(parts, "\n"))
end

-- What the character is for a kind's rolls (Rolls' `me`), into `me` filled again where handed: `hand` "main", "off",
-- "ranged" (a ranged weapon's, a wand's); its kind's hit, its hand's expertise, its kind's crit (the off hand's skill's
-- share apart, the sheet's being the main hand's), its weapon's skill (nil unread), two weapons, the game's glancing
-- blows (a wand's school its bars': Tried.WandHoly). With what is tried while what would be is read (Tried.would): each
-- figure's change (Tried.Change, the values' own sources: an item's hit, crit or expertise, a buff's), the skill of the
-- weapon tried, two weapons with an off hand tried. Nil in a fight, or before the level is known.
Tried.WORLD.rollskill = true
function Tried.ReadRollSkill(slot)
    local have = weaponSkill(slot)
    return type(have) == "number" and have or false
end
-- (kept till a skill changes, Tried.SkillsChanged; read again with what is tried, a weapon of another skill)
function Tried.RollSkill(slot)
    if Tried.would then
        return Tried.ReadRollSkill(slot) or nil
    end
    return Tried.Kept("rollskill", slot, Tried.ReadRollSkill) or nil
end
function Tried.Glancing(skill, defense)
    local v = ns.Plain(ns.Call(GetGlancingBlowChance, skill, defense))
    return type(v) == "number" and v * 100 or nil
end
-- (what a glancing blow takes off it, in percent: the game's own, its Skills tab's)
function Tried.GlancingPenalty(skill, defense)
    local v = ns.Plain(ns.Call(GetGlancingBlowPenalty, skill, defense))
    return type(v) == "number" and v * 100 or nil
end
-- The white hits' glancing blows against `defense`: how often and what each takes off, in percent, the game's own calls
-- at the main hand's skill (Tried.RollSkill: with what is tried, a weapon of another skill), nothing else in them; nil
-- while the game hides one. Written as the block's line writes its chance and its value (Ikar 2026-11-30: "same format
-- ... as blocked, chance and reduction"): « 30 % · -15 % », the line's, its card's, the crit's card's, a bar's hover,
-- a weapon skill's tooltip (Stats.GlancingFigure).
function Tried.GlancingAt(defense)
    local skill = Tried.RollSkill(16)
    local chance = skill and Tried.Glancing(skill, defense)
    local cut = chance and Tried.GlancingPenalty(skill, defense)
    if not cut then
        return nil
    end
    return chance, cut
end
function Tried.CutText(cut)
    return " · -" .. percentText(Tried.Tenth(cut))
end
function Tried.GlancingFigure(chance, cut)
    return percentText(Tried.Tenth(chance)) .. Tried.CutText(cut)
end
Stats.GlancingFigure = Tried.GlancingFigure
-- (on a card's row and in a tooltip, where there is room for words: « 40 % des coups, -35 % de dégâts »; the line
-- keeps its two figures alone, Ikar's of 2026-11-30, « 40 % · -35 % »)
function Tried.GlancingRow(chance, cut)
    return string.format(L.STAT_GLANCING_ROW, percentText(Tried.Tenth(chance)), "-" .. percentText(Tried.Tenth(cut)))
end
Stats.GlancingRow = Tried.GlancingRow
-- What a weapon skill `skill` does against an enemy of level `at` (`boss`: a raid boss), a character of level `level`,
-- row by row as its tooltip and its hand's damage card say it: its blows missed, dodged and parried (a ranged
-- weapon's, `ranged`, missed alone) before the hit and the expertise, a raid boss's two parries both; what the enemy
-- takes off or adds to the critical strike of a skill at its most against the character's level; a melee weapon's
-- glancing blows. The attack tables' own sums (Rolls.WeaponBase, Rolls.CritTaken, the game's glancing calls).
Tried.skillFoe = {}
function Stats.SkillRows(skill, level, at, boss, ranged)
    local foe, most, rows = Tried.skillFoe, level * 5, {}
    foe.level, foe.above, foe.boss = at, at - level, boss
    local miss, _, _, dodge, parry = ns.Rolls.WeaponBase(foe, skill, most)
    local function figure(v)
        return type(v) == "table" and string.format(L.STAT_CAP_EITHER, percentText(v[1]), percentText(v[2]))
            or percentText(v)
    end
    -- (the bars' own words of each outcome, a capital first: a row's head)
    local function word(w)
        return (w:gsub("^%l", string.upper))
    end
    rows[1] = string.format(L.STAT_TIER_ROW, word(L.ROLL_MISS), figure(miss))
    if not ranged then
        rows[#rows + 1] = string.format(L.STAT_TIER_ROW, word(L.ROLL_DODGE), figure(dodge))
        rows[#rows + 1] = string.format(L.STAT_TIER_ROW, word(L.ROLL_PARRY), figure(parry))
    end
    -- (against a skill at its most, an enemy of the character's level: the sheet's share of the skill with it)
    -- (to a tenth; gained in the green, lost in the red, none as it is)
    local crit = Tried.Tenth((skill - most) * 0.04 - ns.Rolls.CritTaken(level, skill, foe))
    rows[#rows + 1] = string.format(L.STAT_TIER_ROW, G("STAT_CRITICAL_STRIKE", "Critical Strike"),
        crit == 0 and percentText(0) or signed(crit, percentText(crit)))
    local glancing = not ranged and Tried.Glancing(skill, at * 5)
    local cut = glancing and glancing > 0 and Tried.GlancingPenalty(skill, at * 5)
    if cut then
        rows[#rows + 1] = string.format(L.STAT_TIER_ROW, L.STAT_TIER_GLANCING, Tried.GlancingRow(glancing, cut))
    end
    return rows
end
-- (the line's: against an enemy of the character's level; its text kept while its figures stay, the lean scenario's
-- budget: an event that changes nothing makes no string)
Tried.glancingKept = {}
function Tried.GlancingLine()
    local chance, cut = Tried.GlancingAt(level() * 5)
    if not chance then
        return nil
    end
    local k = Tried.glancingKept
    if k.chance ~= chance or k.cut ~= cut then
        k.chance, k.cut, k.text = chance, cut, Tried.GlancingFigure(chance, cut)
    end
    return k.text
end
-- (what the armour takes off an enemy of level `at`'s blows, in percent, with what is tried: Stats.ArmorCut's at any
-- level)
function Tried.ArmorCutAt(at)
    local _, effective = ns.Plain(UnitArmor("player"))
    effective = type(effective) == "number" and max(0, effective + Tried.Change("ARMOR")) or nil
    local share = effective and ns.Plain(ns.Call(C_PaperDollInfo.GetArmorEffectiveness, effective, at))
    return type(share) == "number" and share * 100 or nil
end
-- (two weapons: a weapon in the off hand, as the game's IsDualWielding, with what is tried: an off hand tried, or
-- emptied by a two-handed weapon; kept till the gear changes)
Tried.WORLD.rolldual = true
function Tried.WeaponIn(slot)
    local link = wornLink(slot)
    if not link then
        return false
    end
    local ok, _, _, _, _, _, class = pcall(C_Item.GetItemInfoInstant, link)
    return ok and class == (Enum.ItemClass and Enum.ItemClass.Weapon or 2)
end
function Tried.RollDual()
    if Tried.would then
        return Tried.WeaponIn(17)
    end
    return Tried.Kept("rolldual", 17, Tried.WeaponIn) == true
end
-- (a shield worn, or tried: an off hand tried decides it)
function Tried.RollShield()
    local link = Tried.would and Tried.would.links and Tried.would.links[17]
    if link ~= nil then
        return link and Tried.Shield(link) or false
    end
    return Tried.Kept("shield", 1, Tried.WornShield) and true or false
end
function Tried.RollMe(hand, me)
    local lvl = level()
    local _, r, _, main, off = hitBy()
    if not main or lvl <= 0 then
        return nil
    end
    local dual = Tried.RollDual()
    -- (the off hand's blows with a weapon there alone)
    if hand == "off" and not dual then
        return nil
    end
    me = me or {}
    me.level, me.glancing, me.dual, me.skillCrit = lvl, Tried.Glancing, dual, nil
    me.glancingPenalty = Tried.GlancingPenalty
    local critMelee = ns.Plain(GetCritChance())
    if hand == "ranged" then
        local crit = ns.Plain(GetRangedCritChance())
        me.hit, me.expertise, me.skill = r + Tried.Change("RANGED_HIT"), 0, Tried.RollSkill(18)
        me.crit = type(crit) == "number" and crit + Tried.Change("RANGED_CRIT") or nil
    else
        local exMain, exOff = ns.Plain(GetExpertise())
        local skill = Tried.RollSkill(hand == "off" and 17 or 16)
        me.hit = (hand == "off" and off or main) + Tried.Change("MELEE_HIT")
        me.skill = skill
        me.crit = type(critMelee) == "number" and critMelee + Tried.Change("MELEE_CRIT") or nil
        me.expertise = ((hand == "off" and exOff or exMain) or 0) + Tried.Change("EXPERTISE")
        -- (`skillCrit`: the off hand's skill's share of its crit against the main hand's, which the sheet's holds:
        -- Tried.RollSources says it, the crit's sources being the sheet's)
        local mainSkill = hand == "off" and Tried.RollSkill(16)
        me.skillCrit = (mainSkill and skill and me.crit) and (skill - mainSkill) * PERCENT_PER_DEFENSE or nil
        if me.skillCrit then
            me.crit = me.crit + me.skillCrit
        end
    end
    if type(me.crit) ~= "number" or type(me.hit) ~= "number" then
        return nil
    end
    return me
end
-- Against the enemy's blows: the defence, the dodge, the parry and the block (with what is tried), a shield worn.
function Tried.RollTakenMe(me)
    local lvl, have = level(), Tried.Defense()
    local dodge, parry, block = Tried.Chance("DODGE"), Tried.Chance("PARRY"), Tried.Chance("BLOCK")
    if not have or lvl <= 0 or not (dodge and parry and block) then
        return nil
    end
    me = me or {}
    me.level, me.defense, me.dodge, me.parry, me.block = lvl, have, dodge, parry, block
    me.shield, me.armorCut = Tried.RollShield(), Tried.ArmorCutAt
    return me
end
-- An enemy of level `at`'s blows on the character, into `into` filled again: Rolls.Taken, the blows taken's bars' own
-- sum, the Défense lines' and thresholds' too (Ikar 2026-11-30: "communitize the enemy blow"); nil while the game hides
-- what they stand on.
Tried.blowsMe, Tried.blowsFoe, Tried.blowsAt = {}, {}, {}
function Tried.Blows(at, into)
    local me = Tried.RollTakenMe(Tried.blowsMe)
    if not me then
        return nil
    end
    -- (no rating wanted of them: no armour read)
    me.armorCut = nil
    local foe = Tried.blowsFoe
    foe.level, foe.above = at, at - me.level
    return ns.Rolls.Taken(me, foe, into)
end
-- What an enemy of the character's level gets against it (the Défense lines: its misses, what it doesn't land, its
-- crits), with the defence and the level's most for their sums (`have`, `most`); nil while the game hides them. Read
-- once a pass where nothing is tried and nothing gathers what it stands on (Tried.leaned): the three lines' values and
-- figures, six readings an update (the profile of 2026-11-27); the pass's one table filled again, what is tried's and
-- what a reading leans on its own one (`takenNow`), read at once by whoever asks (the lean scenario's budget: Rolls'
-- tables are larger than the old sum's). Read, not written.
function Stats.Taken()
    if not Tried.would and not Tried.leaned then
        return Tried.Kept("taken", 1, Tried.TakenKept) or nil
    end
    return Tried.TakenNow(Tried.takenNow)
end
Tried.taken, Tried.takenNow = {}, {}
function Tried.TakenKept()
    return Tried.TakenNow(Tried.taken)
end
function Tried.TakenNow(into)
    local t = Tried.Blows(level(), into)
    if t then
        t.have, t.most = Tried.blowsMe.defense, Tried.blowsMe.level * 5
    end
    return t
end
-- The spells, every school at once (Ikar 2026-11-30, of a hit by school: "Isn't it just damage bonus and résistance ?",
-- then "let's ignore school crit chances, or add them in the bar chart as note"): the sheet's one spell hit and its one
-- spell crit, GetSpellCritChance's with no school, as its crit line (each with what is tried), the crits in the bars as
-- the blows' (Ikar the same day: "why not show crit as for phisical ?"), each school's under them
-- (Tried.SpellCritNote); the level's resistance said for all but holy (Tried.RollNotes).
function Tried.RollSpellsMe(me)
    local lvl = level()
    local _, _, hit = hitBy()
    local _, _, crit = critBy()
    if not hit or type(crit) ~= "number" or lvl <= 0 then
        return nil
    end
    me = me or {}
    me.level, me.holy = lvl, false
    me.hit = hit + Tried.Change("SPELL_HIT")
    me.crit = crit + Tried.Change("SPELL_CRIT")
    return me
end
-- Each school's crit as the sheet gives it, to a tenth: « Arcanes 1,5 %, Feu 9,0 %, … », and the one figure where all
-- are the same; nil while the game hides one. The spells' crit's card says them where they differ, its bars always.
function Tried.SchoolCrits()
    local figures, first, same = {}, nil, true
    for _, r in ipairs(SCHOOL_ORDER) do
        local v = ns.Plain(GetSpellCritChance(r[1]))
        if type(v) ~= "number" then
            return nil
        end
        local figure = percent(v)
        first = first or figure
        same = same and figure == first
        figures[#figures + 1] = G("DAMAGE_SCHOOL" .. r[1], r[2]) .. " " .. figure
    end
    return table.concat(figures, ", "), same and first or nil
end
-- (a note under the spells' bars: one figure where all are the same)
function Tried.SpellCritNote()
    local list, same = Tried.SchoolCrits()
    if not list then
        return nil
    end
    return same and string.format(L.ROLL_SPELL_CRIT_SAME, same) or string.format(L.ROLL_SPELL_CRITS, list)
end

-- The target as Rolls.Foes takes it: an enemy, its level (none for a skull's), a player, a world boss at the level's
-- cap (a raid boss's three levels then); nil for none.
function Tried.RollTarget()
    -- (any target, friendly or not, a creature or a player: Ikar 2026-12-02, "Why friendly do not trigger it ?", then
    -- "everything ?"; it had been an enemy alone. Not the character itself, its level's row the first already.)
    if not ns.Call(UnitExists, "target") or ns.Plain(ns.Call(UnitIsUnit, "target", "player")) == true then
        return nil
    end
    local theirs = ns.Plain(ns.Call(UnitLevel, "target"))
    local player = ns.Call(UnitIsPlayer, "target") == true
    -- (a player's own figures unread: an average player's, Tried.Estimate)
    local estimate = player and Tried.Estimate or nil
    if type(theirs) == "number" and theirs > 0 then
        return { level = theirs, player = player, estimate = estimate }
    end
    local capped = level() >= (ns.Plain(ns.Call(GetMaxPlayerLevel)) or 60)
    return { boss = capped and ns.Call(UnitClassification, "target") == "worldboss", player = player, estimate = estimate }
end

-- A player target as an average player of its level and its class, never the character's own figures (Ikar
-- 2026-12-02; of a row with none of its own, "in pvp either we both can crit, or neither can"; of one given the
-- character's own, a hunter of 22 dodging, blocking and striking as his shaman of 30, "and never copy my stats to a
-- target. If unknown, use estimated averages"): Rules.lua's PLAYER, its base chances; its parry its class's (the
-- game tells a target's class), its shield its own where the game shows one (Tried.TargetShield); its defence and its
-- weapon skill its level's most, no hit of its gear (Rolls' estimateOf). Its table filled again.
Tried.estimate = {}
function Tried.Estimate()
    local P, m = ns.RULES.PLAYER, Tried.estimate
    -- (its class secret where the game hides who a unit is, a match of players: no parry counted then)
    local _, class = ns.Plain(ns.Call(UnitClass, "target"))
    m.defenseOver, m.skillOver, m.hit, m.crit = 0, 0, P.hit, P.crit
    m.dodge, m.parry = P.dodge, P.parries[class or ""] and P.parry or 0
    m.block, m.shield = P.block, Tried.TargetShield()
    return m
end

-- Whether the game shows a shield in the target's off hand (Ikar 2026-12-02, of a hunter's row, inspected, a polearm in
-- her hands, that blocked with the character's own shield: "why do I see blocked on targets with no shield ?"; then, of
-- the character's shield kept where the game tells nothing of the target's gear: "Anyway, the default shoudl be no
-- shield, not copy me ..."): its off hand's item by its number, else by its link, a shield; anything else, nothing
-- there or nothing told, none. What the game tells of a player's gear without an inspection isn't written anywhere
-- (its documentation gives the inspection alone, NotifyInspect then INSPECT_READY): the probe counts it
-- (KaLiHUD_Probe's « target gear »).
function Tried.TargetShield()
    local item = ns.Plain(ns.Call(GetInventoryItemID, "target", 17))
    if type(item) ~= "number" then
        item = ns.Plain(ns.Call(GetInventoryItemLink, "target", 17))
    end
    return Tried.Shield(item) == true
end

-- A line's figure: what a blow of its kind comes to on average against an enemy of the character's level, its rating
-- (Rolls' `damage`, of the roll as it is shown, Rolls.Shown: the figure its card's first bar ends on; one table
-- filled again for all, nothing made: the lines are read at each of the sheet's events; lean.lua).
Tried.rollLine = { me = {}, foe = { level = 0, above = 0, boss = false }, t = {} }
function Tried.RollRating(line)
    local l = Tried.rollLine
    local me = line.me(l.me)
    if not me then
        return nil
    end
    l.foe.level = me.level
    return ns.Rolls.Shown(line.kind, line.roll(me, l.foe, l.t)).damage
end

-- The rating with what is tried (Tried.would set to it), and as it is; nil where either can't be read.
function Tried.RollRatingWith(line, tried)
    local now = Tried.RollRating(line)
    if not now then
        return nil
    end
    local was = Tried.would
    Tried.would = tried
    local ok, would = pcall(Tried.RollRating, line)
    Tried.would = was
    if not ok then
        error(would, 0)
    end
    return would, now
end

-- A chance to a tenth, as the cards write them; a figure on a bar, whole or to a tenth, no sign; a row's words; an
-- outcome's word (a spell's miss « résisté »).
function Tried.Tenth(v)
    return floor(v * 10 + 0.5) / 10
end
function Tried.RollFigure(v)
    local whole = floor(v + 0.5)
    if math.abs(v - whole) < 0.05 then
        return number(whole)
    end
    return Format.Decimal(v, 1)
end
function Tried.RollLabel(foe)
    if foe.target then
        return string.format(L.ROLL_TARGET, foe.skull and "??" or tostring(foe.level))
    elseif foe.boss then
        return L.ROLL_BOSS
    end
    return string.format(L.ROLL_LEVEL, foe.level)
end
function Tried.RollWho(foe)
    if foe.target then
        return string.format(foe.player and L.ROLL_TARGET_PLAYER or L.ROLL_TARGET_WHO,
            foe.skull and "??" or tostring(foe.level))
    elseif foe.boss then
        return string.format(L.STAT_TIER_BOSS, foe.level)
    end
    return string.format(L.STAT_TIER_LEVEL, foe.level)
end
function Tried.RollWord(kind, key)
    if key == "miss" and kind == "spell" then
        return L.ROLL_RESISTED
    end
    return L["ROLL_" .. key:upper()]
end

-- The bars of a line's card (StatCard.lua's bars): each enemy's row (Rolls.Foes: I to IV, the target its crosshair: StatCard.lua's TARGET_MARK), its outcomes
-- in the kind's order with their figures, the asterisk of its own questions (the kind's on the column's title), its
-- hover (below), the legend, the kind's words. On a card kept open while something is under the pointer
-- (Tried.cardKept, Tried.what), the rows are what they would be with it, as its head and its effects: a row that would
-- change its numeral in the blue, its hover each figure as it is and as it would be; as they are where what it would
-- be can't be said (a source of no known figure: the head's asterisk says it). Kept for the card being made, its
-- effects read from it (Tried.RollGives).
-- A bar's hover (Ikar 2026-12-01, of « (98,5 % + 1,5 % × 1,5) × 0,97 » and of a « résiste » the bar had no slice of:
-- "they don't explain how the formula is done", "wil la player understand why the hell do we have a 0.97 here, and
-- 50% there"): whom it is against, what the hundred are (« Sur 100 coups blancs »), then a line an outcome in the
-- bar's order (Ikar 2026-11-30: "touche on hover of the bar is out of order"), its word, what it does (« éraflé ·
-- 65 % des dégâts ») and its share, an asterisk after a figure one of the row's questions leaves open
-- (Tried.ASK_MARKS); what takes a share off all that lands and is no slice of the bar, a line of its own (the level's
-- resistance, « atténué », the armour); the result (« En moyenne : 63,2 % de vos dégâts normaux »), then its sum,
-- every factor of it said on a line above. No stretch of the roll nor each figure's source any more (his "yes").
Tried.ASK_MARKS = { HIT_IGNORED = { "miss" }, PARRY_NEAR = { "parry" }, BOSS_PARRY = { "parry" }, CRIT_ABOVE = { "crit" },
    ENEMY_CRIT = { "crit" }, AVOID_LEVEL = { "dodge", "parry", "block" }, FAR = { "miss", "dodge", "parry" },
    SKILL_UNREAD = { "miss", "dodge", "parry" }, SKULL = { "miss", "dodge", "parry", "glance", "crit", "crush" },
    PLAYER = { "hit" }, LEVEL_RESIST = { "resisted" } }
Tried.marked = {}
function Tried.RollMarked(asks)
    local marked = Tried.marked
    for key in pairs(marked) do
        marked[key] = nil
    end
    for _, key in ipairs(asks) do
        for _, outcome in ipairs(Tried.ASK_MARKS[key] or Tried.NONE) do
            marked[outcome] = true
        end
    end
    return marked
end
-- (what an outcome does, after its word in grey: none of the damage, a share of it, the whole, a multiple; a miss
-- the hit leaves none of, `covered`: what the hit covers)
Tried.DOES_HEX = "ff9a9a9a"
-- (what a crit deals of a plain hit's damage, by kind: Rules.lua's CRIT_DAMAGE; a bar's hover and its sum)
function Tried.CritTimes(kind)
    local R = ns.RULES.CRIT_DAMAGE
    return (kind == "taken" and R.enemy or kind == "spell" and R.spell or R.weapon) / 100
end
function Tried.RollDoes(kind, key, t, covered)
    local does
    if covered then
        does = string.format(L.ROLL_DOES_COVERED, percentText(Tried.Tenth(t.missBase)))
    elseif key == "miss" then
        does = kind == "spell" and L.ROLL_DOES_FAIL or L.ROLL_DOES_NONE
    elseif key == "dodge" or key == "parry" then
        does = L.ROLL_DOES_NONE
    elseif key == "glance" then
        does = string.format(L.ROLL_DOES_SHARE, percentText(Tried.Tenth(100 - (t.glanceCut or 0))))
    elseif key == "block" then
        does = L.ROLL_DOES_BLOCK
    elseif key == "hit" then
        does = L.ROLL_DOES_PLAIN
    elseif key == "crit" then
        does = string.format(L.ROLL_DOES_TIMES, Tried.Factor(Tried.CritTimes(kind)))
    elseif key == "crush" then
        does = string.format(L.ROLL_DOES_TIMES, Tried.Factor(ns.RULES.CRIT_DAMAGE.crush / 100))
    end
    return does and Infos.Color(" · " .. does, Tried.DOES_HEX) or ""
end
-- (each outcome's chance of a roll `t` and of the same as it would be, `w`, and its rating: whether any of them would
-- change; an armour tried changes the blows taken's rating alone)
function Tried.RollChanged(order, t, w)
    if math.abs((t.damage or 0) - (w.damage or 0)) >= 0.05 then
        return true
    end
    for _, key in ipairs(order) do
        if math.abs((t[key] or 0) - (w[key] or 0)) >= 0.05 then
            return true
        end
    end
    return false
end
-- A factor as the sums write it: whole, else to two places at most (« 0,65 », « 1,5 »), three for what a share
-- taken off leaves (`fine`: « 0,967 » beside its « -3,3 % »).
function Tried.Factor(x, fine)
    local whole = floor(x + 0.5)
    if math.abs(x - whole) < 0.0005 then
        return number(whole)
    end
    local tenth, hundredth = floor(x * 10 + 0.5) / 10, floor(x * 100 + 0.5) / 100
    if math.abs(x - tenth) < 0.0005 then
        return Format.Decimal(x, 1)
    elseif not fine or math.abs(x - hundredth) < 0.0005 then
        return Format.Decimal(x, 2)
    end
    return Format.Decimal(x, 3)
end
-- A row's rating as its sum (Rolls' `damage`): each share of the roll by what it deals, then what the level resists
-- or the armour takes, « (29,9 + 40 × 0,65 + 3,7 × 2) × 0,967 »: the figures and the factors of the lines above it,
-- each as its line writes it (a glancing blow's « 65,3 % des dégâts » its « × 0,653 »): the roll shown is rounded so
-- (Rolls.Shown), and the sum comes to the result above it.
function Tried.RatingSum(kind, t)
    local R = ns.RULES.CRIT_DAMAGE
    local terms = {}
    local function term(v, by)
        if (v or 0) >= 0.05 then
            -- (each share as its line above writes it, to the same tenth)
            terms[#terms + 1] = Tried.RollFigure(Tried.Tenth(v))
                .. (by and by ~= 1 and (" × " .. Tried.Factor(by, true)) or "")
        end
    end
    term(t.hit)
    term(t.block)
    term(t.glance, 1 - (t.glanceCut or 0) / 100)
    term(t.crit, Tried.CritTimes(kind))
    term(t.crush, R.crush / 100)
    local sum = table.concat(terms, " + ")
    local after = kind == "taken" and t.armorCut or t.resisted
    if (after or 0) >= 0.05 then
        sum = (#terms > 1 and ("(" .. sum .. ")") or sum) .. " × " .. Tried.Factor(1 - after / 100, true)
    end
    return sum
end
-- (what is tried, for the bars of a card kept open; nil for none, or where what it would be can't be said)
function Tried.RollTried(line)
    if not (Tried.cardKept and Tried.what) or ns.InCombat() then
        return nil
    end
    local tried = Tried.Full()
    local was = Tried.would
    Tried.would = tried
    local ok, stands, me = pcall(Tried.Leaning, line.me)
    Tried.would = was
    if not ok then
        error(stands, 0)
    elseif not me or Tried.DoubtOf(tried, stands) then
        return nil
    end
    return tried, me
end
-- (a wand of holy worn, or tried there: its shots resisted by no level, Rolls.Weapon's `resisted`; read for its bars
-- alone, the lines asking only what lands: lean.lua)
function Tried.WandHoly()
    local link = wornLink(18)
    return link ~= nil and Tried.Wand(18, link) and Tried.WandSchool(nil, link) == 2 or false
end
-- (a figure as it is and, where what is under the pointer would change it, as it would be, `t` against `now`)
function Tried.ChangeFigure(v, was)
    local figure = percentText(Tried.Tenth(v))
    if math.abs(v - was) >= 0.05 then
        figure = Stats.Became(percentText(Tried.Tenth(was)), figure)
    end
    return figure
end
function Tried.RollNoteFigure(t, now, key)
    local v, was = t[key] or 0, now[key] or 0
    if v < 0.05 and was < 0.05 then
        return nil
    end
    return Tried.ChangeFigure(v, was)
end
-- What takes a share off all that lands, no slice of the bar, a line of its own after the outcomes': what the
-- target's level resists of a spell or of a wand's shot (« atténué »: the spell lands, for less; « résisté » is the
-- spell that fails), what the armour takes of an enemy's blows.
-- What the level resists is two figures while its rule has two (Rules.lua's RESIST_PER_LEVEL, 5 or 8 points a level:
-- Ikar 2026-12-01, "yes"), « -3,3 % ou -5,2 % », the asterisk of its question after them (`marked`, the row asking
-- LEVEL_RESIST; the hover's foot then says its asterisk: the second returned); the sum counts the higher.
function Tried.CutFigure(t, key)
    local v = t[key] or 0
    if v < 0.05 then
        return percentText(0)
    end
    local high = "-" .. percentText(Tried.Tenth(v))
    local low = key == "resisted" and t.resistedLow or nil
    if low and low >= 0.05 and math.abs(low - v) >= 0.05 then
        return string.format(L.STAT_CAP_EITHER, "-" .. percentText(Tried.Tenth(low)), high)
    end
    return high
end
function Tried.RollCuts(kind, t, now, lines, marked)
    local taken = kind == "taken"
    local key = taken and "armorCut" or "resisted"
    if (t[key] or 0) < 0.05 and (now[key] or 0) < 0.05 then
        return lines, false
    end
    local figure, was = Tried.CutFigure(t, key), Tried.CutFigure(now, key)
    if was ~= figure then
        figure = Stats.Became(was, figure)
    end
    local asks = not taken and marked and marked.resisted and (t[key] or 0) >= 0.05
    if asks then
        figure = figure .. " " .. Stats.UNKNOWN
    end
    lines[#lines + 1] = { cut = true, right = figure, left = (taken and L.ROLL_ARMOR or L.ROLL_DAMPENED)
        .. Infos.Color(" · " .. (taken and L.ROLL_ARMOR_ON or L.ROLL_DAMPENED_BY), Tried.DOES_HEX) }
    return lines, asks and true or false
end
-- (what more a row says under its sum, into its tooltip's `notes`: the crits a white hit loses, as they are and as
-- they would be, a crit item's crit lost to a raid boss's table said there, the bars not moving; what the dampening
-- leaves unsaid, holy and the target's own resistance)
function Tried.RollNotes(kind, t, now, notes)
    local lost = Tried.RollNoteFigure(t, now, "critLost")
    if lost then
        notes[#notes + 1] = string.format(L.ROLL_CRIT_LOST, lost)
    end
    if kind ~= "taken" and ((t.resisted or 0) >= 0.05 or (now.resisted or 0) >= 0.05) then
        notes[#notes + 1] = kind == "spell" and L.ROLL_DAMPENED_NOTE or L.ROLL_DAMPENED_NOTE_WAND
    end
    return notes
end
-- (for the tests)
Stats.RollNotes, Stats.RollCuts = Tried.RollNotes, Tried.RollCuts
function Tried.Bars(line)
    -- (none kept for the effects till these are made: a failure leaves none, not another pass's: Tried.RollGives)
    Tried.lastBars = nil
    local me = line.me()
    if not me then
        return nil
    end
    local tried, triedMe = Tried.RollTried(line)
    if line.kind == "wand" then
        me.holy = Tried.WandHoly()
        if triedMe then
            local was = Tried.would
            Tried.would = tried
            local ok, holy = pcall(Tried.WandHoly)
            Tried.would = was
            if not ok then
                error(holy, 0)
            end
            triedMe.holy = holy
        end
    end
    local order = ns.Rolls.ORDERS[line.kind]
    local b = { rows = {}, legend = {} }
    local used, cardAsks = {}, {}
    for _, foe in ipairs(ns.Rolls.Foes(me.level, Tried.RollTarget())) do
        local now = ns.Rolls.Shown(line.kind, line.roll(me, foe))
        local t = now
        if tried then
            local was = Tried.would
            Tried.would = tried
            local ok, w = pcall(line.roll, triedMe, foe)
            Tried.would = was
            if not ok then
                error(w, 0)
            end
            t = ns.Rolls.Shown(line.kind, w)
        end
        local changed = t ~= now and Tried.RollChanged(order, now, t)
        local r = { numeral = not foe.target and ROMAN[foe.numeral] or nil, label = Tried.RollLabel(foe), target = foe.target,
            segs = {}, t = t, now = now, changed = changed, foe = foe }
        -- (its rating after the bar, in the blue where what is under the pointer would change it)
        r.rating = percentText(Tried.Tenth(t.damage or 0))
        if changed and math.abs((t.damage or 0) - (now.damage or 0)) >= 0.05 then
            r.rating = Infos.Color(r.rating, WOULD_HEX)
        end
        local tip = { title = Tried.RollWho(foe), head = L["ROLL_HEAD_" .. line.kind], lines = {}, notes = {} }
        for _, key in ipairs(order) do
            local v = t[key] or 0
            if v >= 0.05 then
                used[key] = true
                r.segs[#r.segs + 1] = { key = key, v = v, text = Tried.RollFigure(v) }
            end
        end
        -- (its lines in the bar's order: the outcome, what it does, its share; a miss the hit covers whole said too,
        -- at none: why the bar has no slice of it)
        local marked, any = Tried.RollMarked(t.asks), false
        for _, key in ipairs(order) do
            local v, was = t[key] or 0, now[key] or 0
            local covered = key == "miss" and v < 0.05 and (t.missBase or 0) >= 0.05
            if v >= 0.05 or (changed and was >= 0.05) or covered then
                local figure = changed and Tried.ChangeFigure(v, was) or percentText(Tried.Tenth(v))
                if marked[key] then
                    figure, any = figure .. " " .. Stats.UNKNOWN, true
                end
                tip.lines[#tip.lines + 1] = { key = key, right = figure,
                    left = Tried.RollWord(line.kind, key) .. Tried.RollDoes(line.kind, key, t, covered) }
            end
        end
        any = select(2, Tried.RollCuts(line.kind, t, now, tip.lines, marked)) or any
        -- (the result, then its sum, each of its factors said on a line above: Tried.RatingSum)
        tip.sum = string.format(line.kind == "taken" and L.ROLL_AVERAGE_TAKEN or L.ROLL_AVERAGE, r.rating)
        tip.notes[1] = string.format(L.ROLL_CALC, Tried.RatingSum(line.kind, t))
        Tried.RollNotes(line.kind, t, now, tip.notes)
        if any then
            tip.notes[#tip.notes + 1] = string.format(L.ROLL_MARKED, Stats.UNKNOWN)
        end
        r.tip = tip
        local own = {}
        for _, key in ipairs(t.asks) do
            if Tried.CARD_ASKS[key] then
                ns.Rolls.Asked(cardAsks, key)
            else
                own[#own + 1] = key
            end
        end
        -- (each of its questions opens on its sum with this row's figures: Tried.Lead)
        local mine = tried and triedMe or me
        r.ask = Tried.AskAll(own, string.format(L.ROLL_ASKS_ROW, Tried.RollWho(foe)), mine.level, mine.skill, foe,
            mine.crit, mine.expertise)
        b.rows[#b.rows + 1] = r
    end
    for _, key in ipairs(line.asks or Tried.NONE) do
        ns.Rolls.Asked(cardAsks, key)
    end
    for _, key in ipairs(order) do
        if used[key] then
            b.legend[#b.legend + 1] = { key = key, name = Tried.RollWord(line.kind, key) }
        end
    end
    b.ask = Tried.AskAll(cardAsks, string.format(L.ROLL_ASKS_CARD, L[line.word]))
    -- (what holds for every row, under them: what each row's figure is, its rating; the spells' crit, school by school;
    -- the blows taken's blocked blows, a shield worn)
    b.notes = { line.kind == "taken" and L.ROLL_DAMAGE_NOTE_TAKEN
        or (line.kind == "spell" or line.kind == "wand") and L.ROLL_DAMAGE_NOTE_SPELLS or L.ROLL_DAMAGE_NOTE }
    local note = line.chartNote and line.chartNote()
    b.notes[2] = note
    Tried.lastBars = { line = line, bars = b }
    return b
end
-- What a line's card gives on the right: its rating at the character's level (the kind's asterisk after it) and on the
-- target (its row's, the kind's where it has none); against its blows, what of them the character takes at its level
-- (the kind's asterisk) and from
-- a raid boss, and a raid boss's crushing blows. From the bars just made for the card: a figure that would change with
-- what is under the pointer in the blue, its arrow which way.
function Tried.RollGives(line)
    local kept = Tried.lastBars
    if not (kept and kept.line == line) then
        return {}
    end
    local tiles, rows = {}, kept.bars.rows
    local function tile(row, key, caption, mark, lower)
        local v, was = row.t[key] or 0, row.now[key] or 0
        local figure = percentText(Tried.Tenth(v))
        if row.changed and math.abs(v - was) >= 0.05 then
            figure = Tried.WithArrow(Infos.Color(figure, WOULD_HEX), v - was, lower)
        end
        tiles[#tiles + 1] = { figure = figure .. (mark and (" " .. mark) or ""), caption = caption }
    end
    local mine, target = rows[1], rows[#rows].target and rows[#rows] or nil
    if line.kind == "taken" then
        tile(mine, "damage", L.ROLL_GIVES_TAKEN, kept.bars.ask, true)
        local boss = rows[4]
        if boss then
            tile(boss, "damage", L.ROLL_GIVES_TAKEN_BOSS, boss.ask, true)
            if boss.t.crush > 0 then
                tile(boss, "crush", L.ROLL_GIVES_CRUSH, boss.ask, true)
            end
        end
        return tiles
    end
    tile(mine, "damage", L.ROLL_GIVES_DAMAGE, kept.bars.ask)
    if target then
        -- (the kind's own questions hold for the target's figure too: « 100,8 % * » had stood over « 97,5 % »)
        tile(target, "damage", L.ROLL_GIVES_DAMAGE_TARGET, target.ask or kept.bars.ask)
    end
    return tiles
end

-- A card's sources: its kind's hit and what makes it, two weapons' misses on white hits (`white`), its crit and what
-- makes it (each its figure, its sources under it: the cards' own, of that kind; the off hand's, the sheet's being the
-- main hand's, its skill's share against the main hand's after them, as they come to its figure), the weapon's skill
-- against its most, the hand's expertise.
-- (a line's group of them: its name and figure, its sources under it: the line `key`, of one kind of attack)
function Tried.SourceGroup(rows, key, name, figure)
    rows[#rows + 1] = { left = name, right = figure, group = true }
    local s = STAT_BY_KEY[key]
    local ok, list = pcall(sourcesOf, s, true)
    for _, row in ipairs((ok and list) and sourceRows(s, list) or Tried.NONE) do
        if not row.group and not row.rule then
            row.indent = true
            rows[#rows + 1] = row
        end
    end
end
function Tried.RollSources(me, channel, slot, withExpertise, white)
    local rows = {}
    Tried.SourceGroup(rows, channel == "r" and "RANGED_HIT" or "MELEE_HIT", L.ROLL_SOURCE_HIT, (me.hit > 0 and "+" or "") .. percentText(me.hit))
    -- (the white hits' 19 % more misses with two weapons, which the bars hold and the hit doesn't say)
    if white and me.dual then
        rows[#rows + 1] = { left = L.ROLL_SOURCE_DUAL, right = "+" .. percentText(ns.Rule("DUAL_MORE")) }
    end
    Tried.SourceGroup(rows, channel == "r" and "RANGED_CRIT" or "MELEE_CRIT", L.ROLL_SOURCE_CRIT, percentText(me.crit))
    if me.skillCrit and math.abs(me.skillCrit) >= 0.005 then
        rows[#rows + 1] = { left = L.ROLL_SOURCE_SKILL_GAP, right = signed(me.skillCrit, percentText(me.skillCrit)),
            indent = true }
    end
    local have, most, name = weaponSkill(slot)
    if type(have) == "number" then
        rows[#rows + 1] = { left = name, right = number(have) .. " / " .. number(most) }
    end
    if withExpertise then
        rows[#rows + 1] = { left = G("STAT_EXPERTISE", "Expertise"), right = percentText(me.expertise or 0) }
    end
    return rows
end
-- Against the enemy's blows: the defence against its most, the dodge, the parry, the block with a shield alone (Ikar
-- 2026-11-28: "You can hide blocks when there is no shield.").
function Tried.TakenSources(me)
    local rows = {
        { left = G("DEFENSE", "Defense"), right = number(me.defense) .. " / " .. number(me.level * 5) },
        { left = G("STAT_DODGE", "Dodge"), right = percentText(me.dodge) },
        { left = G("STAT_PARRY", "Parry"), right = percentText(me.parry) },
    }
    if me.shield then
        rows[#rows + 1] = { left = G("STAT_BLOCK", "Block"), right = percentText(me.block) }
    end
    return rows
end
-- (under the bars of the blows taken, a shield worn: a blocked blow counted whole)
function Tried.BlockedNote()
    return Tried.RollShield() and L.ROLL_DAMAGE_NOTE_BLOCKED or nil
end
-- The spells': the spell hit and the spell crit, each with what makes it, as the blows' (each school's crit under the
-- bars).
function Tried.SpellSources(me)
    local rows = {}
    Tried.SourceGroup(rows, "SPELL_HIT", L.ROLL_SPELL_HIT, (me.hit > 0 and "+" or "") .. percentText(me.hit))
    Tried.SourceGroup(rows, "SPELL_CRIT", L.ROLL_SPELL_CRIT, percentText(me.crit))
    return rows
end


-- The lines: their kind, what the character is for them (`me`), their rolls (`roll`), their sources, the kind's own
-- questions (`asks`: no enemy's shield in the rows, the techniques' and the ranged weapons' rolls, a wand's). Each
-- says what a blow of its kind comes to on average against an enemy of the character's level, its rating, a plain
-- hit's damage the 100 % (Ikar 2026-11-30: "Can we have a damage application rating instead ?"; against the blows
-- taken, what of the enemy's the character takes, the armour's cut in), to a tenth; what it would say with what is
-- under the pointer in the blue, its arrow which way (the lines' and the card's head: Tried.LineOf, Tried.Would), the
-- asterisk where a source of it would have no figure (Tried.DoubtOf).
function Tried.RollLine(line)
    local s = { key = line.key, available = line.available,
        name = function() return L[line.word] end,
        value = function()
            local v = Tried.RollRating(line)
            return v and percentText(Tried.Tenth(v))
        end,
        rows = function()
            local me = line.me()
            return me and line.sources(me) or nil
        end,
        bars = function() return Tried.Bars(line) end,
        gives = function() return Tried.RollGives(line) end }
    s.would = function(tried)
        local would, now = Tried.RollRatingWith(line, tried)
        if not would then
            -- (gone with what is tried: the off hand emptied by a two-handed weapon, « Aucune » as its damage's line)
            return now and Infos.Color(G("NONE", "None"), WOULD_HEX) or nil
        end
        local text = percentText(Tried.Tenth(would))
        if plainText(text) == plainText((read(s))) then
            return nil
        end
        return Tried.WithArrow(Infos.Color(text, WOULD_HEX), would - now, line.kind == "taken")
    end
    line.s = s
    return Tried.AddLine(s)
end
-- The glancing blows' line: what it would say with what is tried (a weapon of another skill), both figures, lower
-- better; its card's source the weapon's skill against its most.
do
    local s = STAT_BY_KEY.GLANCING
    s.would = function(tried)
        local chance, cut = Tried.GlancingAt(level() * 5)
        if not chance then
            return nil
        end
        local was = Tried.would
        Tried.would = tried
        local ok, wChance, wCut = pcall(Tried.GlancingAt, level() * 5)
        Tried.would = was
        if not ok then
            error(wChance, 0)
        elseif not wChance or (math.abs(wChance - chance) < 0.05 and math.abs(wCut - cut) < 0.05) then
            return nil
        end
        return Tried.WithArrow(Infos.Color(Tried.GlancingFigure(wChance, wCut), WOULD_HEX),
            math.abs(wChance - chance) >= 0.05 and wChance - chance or wCut - cut, true)
    end
    s.rows = function()
        local have, most, name = weaponSkill(16)
        return type(have) == "number" and { { left = name, right = number(have) .. " / " .. number(most) } } or nil
    end
end
-- The lines' names: the word, what a blow comes to (Ikar 2026-11-30: "let's call it simply Application. It is damage
-- application.", « Coups », « Tirs », « Sorts » and « Coups reçus » before), then its kind (Ikar 2026-12-01: "let's
-- name them Application melee, main gauche, distance, baguette et sort", "Application ... in each, we agree ?"):
-- « Application, mêlée », « Application, main gauche », « Application, techniques », « Application, distance »,
-- « Application, baguette », « Application, sorts », and the enemy's blows' by the same rule, « Application,
-- défense ». A card's title is its line's name. The lines had shared the one word under each section, the wand's the
-- ranged weapon's, their cards' titles the word and the section's, « Application · Mêlée »: a copy on the bar read
-- « Application » whatever its kind.
-- (the classes whose blows have techniques: the warrior's, the rogue's, the hunter's and the druid's from their first
-- levels; the shaman's with Stormstrike learned (Forever's, the original's), the paladin's with Holy Strike (each of
-- its eight ranks, the trainer's: SkillLineAbility's Retribution line, 184, of build 71139) or Crusader Strike (the
-- ability, its rune))
Tried.SPECIAL_CLASSES = { WARRIOR = true, ROGUE = true, HUNTER = true, DRUID = true }
-- (the classes that cast no spell: no line of the spells' table)
Tried.NO_SPELLS = { WARRIOR = true, ROGUE = true }
function Stats.Casts()
    return not Tried.NO_SPELLS[classFile()]
end
Tried.SPECIAL_SPELLS = { SHAMAN = { 17364, 410156 },
    PALADIN = { 679, 678, 1866, 680, 2495, 5569, 10332, 10333, 407676, 409914 } }
function Tried.HasSpecials()
    local class = classFile()
    if Tried.SPECIAL_CLASSES[class] then
        return true
    end
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown or IsPlayerSpell
    for _, spell in ipairs(Tried.SPECIAL_SPELLS[class] or Tried.NONE) do
        if ns.Call(isKnown, spell) then
            return true
        end
    end
    return false
end
do
    local function weapon(kind, hand)
        return function(me, foe, into) return ns.Rolls.Weapon(kind, me, foe, into) end,
            function(into) return Tried.RollMe(hand, into) end
    end
    local roll, me = weapon("white", "main")
    Tried.RollLine({ key = "MELEE_ROLL", kind = "white", word = "ROLL_NAME_MELEE", roll = roll, me = me,
        asks = { "SHIELD", "CRIT_DAMAGE" },
        sources = function(m) return Tried.RollSources(m, "m", 16, true, true) end })
    roll, me = weapon("white", "off")
    Tried.RollLine({ key = "OFFHAND_ROLL", kind = "white", word = "ROLL_NAME_OFFHAND", roll = roll, me = me,
        asks = { "SHIELD", "CRIT_DAMAGE" },
        sources = function(m) return Tried.RollSources(m, "m", 17, true, true) end,
        available = STAT_BY_KEY.OFFHAND_DAMAGE.available })
    roll, me = weapon("special", "main")
    Tried.RollLine({ key = "SPECIAL_ROLL", kind = "special", word = "ROLL_NAME_SPECIAL", roll = roll, me = me,
        asks = { "SPECIAL", "SHIELD", "CRIT_DAMAGE" },
        sources = function(m) return Tried.RollSources(m, "m", 16, true) end, available = Tried.HasSpecials })
    roll, me = weapon("ranged", "ranged")
    Tried.RollLine({ key = "RANGED_ROLL", kind = "ranged", word = "ROLL_NAME_RANGED", roll = roll, me = me,
        asks = { "RANGED", "SHIELD", "CRIT_DAMAGE" },
        sources = function(m) return Tried.RollSources(m, "r", 18, false) end, available = Stats.HasRanged })
    roll, me = weapon("wand", "ranged")
    Tried.RollLine({ key = "WAND_ROLL", kind = "wand", word = "ROLL_NAME_WAND", roll = roll, me = me,
        asks = { "WAND", "CRIT_DAMAGE" },
        sources = function(m) return Tried.RollSources(m, "r", 18, false) end, available = Stats.HasWand })
    Tried.RollLine({ key = "TAKEN_ROLL", kind = "taken", word = "ROLL_NAME_TAKEN",
        roll = ns.Rolls.Taken, me = Tried.RollTakenMe,
        asks = { "CRIT_DAMAGE" }, sources = Tried.TakenSources, chartNote = Tried.BlockedNote })
    -- the spells, every school at once, under « Sorts » (Ikar 2026-11-30, of their bars on each school's card:
    -- "Isn't it just damage bonus and résistance ?", "let's ignore school crit chances, or add them in the bar chart as
    -- note"): their misses by level, their crits in the bars (Ikar the same day: "why not show crit as for phisical
    -- ?"), each school's under them; the classes that cast them
    Tried.RollLine({ key = "SPELL_ROLL", kind = "spell", word = "ROLL_NAME_SPELLS", roll = ns.Rolls.Spell,
        me = Tried.RollSpellsMe, asks = { "SPELL_RESIST", "CRIT_DAMAGE" },
        sources = Tried.SpellSources, chartNote = Tried.SpellCritNote,
        available = function() return Stats.Casts() end })
end
