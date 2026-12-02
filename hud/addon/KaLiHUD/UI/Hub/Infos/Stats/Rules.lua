-- KaLi HUD's rules of the game that the game tells no addon, in one place (Ikar 2026-11-29, of them spread through
-- UI/Hub/Infos/Stats/: "Yes"): each rule its figures, where they come from (`from`), and what is known of them in
-- Forever (`known`):
-- - "game": the game's own code or texts say it (this build's Camelot interface, its strings);
-- - "said": Blizzard said it of Forever;
-- - "measured": the probe measured it in play (KaLiHUD_Probe, hud/tools/probe_report.py);
-- - "original": the original game's (Classic Era's server, as its players measured it), nothing of Forever's saying
--   it;
-- - "unknown": two figures where the sources differ, both shown, the asterisk after them (Stats.UNKNOWN).
-- A rule of two figures (`figures`) uses the one `use` names once `known` is no longer "unknown". A Blizzard change or
-- a measure is a line here: the attributes' files read them once, at load. The panels of the asterisks say these
-- figures in words (each language's STAT_WHY_*_MORE and ROLL_ASK_*_MORE): a figure changed here is changed there too.
local _, ns = ...

ns.RULES = {
    -- The attack power a point of damage a second takes, a point of defence's share of a percent, the strength a point
    -- of block value takes, the armour a point of agility gives: locals of the sheet's own code.
    POWER_PER_DAMAGE = { 14, known = "game", from = "Camelot's PaperDollFrame.lua, ATTACK_POWER_MAGIC_NUMBER" },
    PERCENT_PER_DEFENSE = { 0.04, known = "game",
        from = "Camelot's PaperDollFrameStats.lua and the Skills tab (SkillsFrame.lua's AddWeaponSkillRows)" },
    STRENGTH_PER_BLOCK = { 20, known = "measured",
        from = "Camelot's PaperDollFrameStats.lua; the probe, 2026-11-28: the game's figure at seven strengths" },
    ARMOR_PER_AGILITY = { 2, known = "game", from = "Camelot's PaperDollFrameStats.lua" },
    -- The classes whose block value is the strength's 20th less 1, with a shield or without, the whole cut: the
    -- original server's sum and Allakhazam's « (Strength / 20) - 1 »; the warrior, the paladin and the shaman alone
    -- get it of their strength by the Forever guides (Warcraft Tavern). Ikar's shaman, 2026-11-23 to 27: 62 and a
    -- shield of 7, the game's 9; 79, 68 and 74 with none, its 2. Issue #5's druid, 33 and no shield, the game's 1: the
    -- strength's point whole for the other classes.
    BLOCKERS = { classes = { WARRIOR = true, PALADIN = true, SHAMAN = true }, known = "measured",
        from = "Ikar's shaman's cards, 2026-11-23 to 27; the probe, 2026-11-28 (seven strengths, no shield)" },
    -- A class's own share of a chance, what the game's figure leaves once all else is named, seen the same at every
    -- level read: named without its question where the leftover is it. The shaman's: 1.7 % of dodge and of melee
    -- critical strike (`m` the melee's channel). Others asked until read.
    CLASS_PART = { classes = { SHAMAN = { DODGE = 1.7, m = 1.7 } }, known = "measured",
        from = "Ikar's cards at levels 26 to 28, 2026-11-23 to 27; the probe at 28 and 29; the original game's 1.7 %" },
    -- The mana the spirit gives a second: Forever gives every class 6.25 + spirit / 8, the original server's priests'
    -- and mages' sum (its shamans' 17 + spirit / 5 a tick).
    SPIRIT_MANA = { 6.25, 1 / 8, known = "measured",
        from = "Ikar's dwarf shaman, 2026-11-23 (13.75 at 60 spirit); wowsims/forever and gunba/wow-forever-sim" },
    -- The health a point of spirit gives a tick of 2 s, by class: the original server's slopes, asked (the game gives
    -- its figure at the spirit now alone); the classes the probe measured (`measured`) Forever's own, unasked: the
    -- shaman's 1/7, the game's figure in a line with the spirit at six readings of levels 28 and 29, half the
    -- original's 0.28.
    SPIRIT_HEALTH = { classes = { WARRIOR = 1.26, ROGUE = 0.84, HUNTER = 0.43, SHAMAN = 1 / 7, PALADIN = 0.25,
        PRIEST = 0.15, WARLOCK = 0.12, MAGE = 0.11, DRUID = 0.11 }, measured = { SHAMAN = true }, known = "original",
        from = "the original server's slopes; the shaman's, the probe's of 2026-11-28" },
    -- A main hand emptied, its fists: Forever's 1 - 1 at 2,00 (the original server's 1 - 2).
    FISTS = { low = 1, high = 1, speed = 2, known = "measured",
        from = "the probe, 2026-11-28: 39.14 at 2,00 with 267 attack power, its 38.14" },
    -- An enemy's blows on the character: its misses 5 % at the character's level, 0.04 % a point of defence either way
    -- of its skill (the sheet's own code, GetEnemyChanceToMiss, which it doesn't call, the original game's the same;
    -- the probe in play, 2026-11-30: 221 of 3,781 blows, 5.85 %, where the sum gives 5.46); its crushing blows 2 % a
    -- point of its skill past the defence (at most its most), less 15, from 15 (three levels above): the sheet's
    -- GetEnemyCrushingBlowChance, the original game's, seen in Forever (the probe's 5 of 34 three levels above;
    -- forever-bugs #620: "Crushing blows look correct").
    -- Its critical strikes: 5 % and 0.04 % a point by the same code (`crit`: the Defence's thresholds, the game's
    -- stated rule), but hardly any in Forever (`critSeen`, what the cards draw, asked: ENEMY_CRIT): 0.1 to 0.9 % of
    -- 196,769 logged blows whatever the level and the defence (forever-bugs #620, 2026-11-24: non-tank shamans 51 of
    -- 10,746, 0.47 %), 6 of the probe's 3,781 (0.16 %); two threads of the official forums of 2026-11-08, "Mobs can't
    -- crit"; Blizzard silent, its hotfix of 2026-11-25 for the pets' same 0 % alone. A fix would bring the 5 % back.
    -- A player target: the game shows an add-on none of another player's figures, and the character's own are never
    -- taken for them (Ikar 2026-12-02: "and never copy my stats to a target. If unknown, use estimated averages"; a
    -- hunter of 22 had dodged, blocked and struck as his shaman of 30). An average player of its level then, by the
    -- original game's base chances: 5 % of dodge; 5 % of parry for a class that parries (`parries`: those that learn
    -- it, SkillLineAbility's class mask 15); 5 % of block with a shield the game shows in its off hand alone; 5 % of
    -- crit (the game's own base for any attacker, BASE_ENEMY_CRIT_CHANCE); no hit of its gear; its defence and its
    -- weapon skill its level's most. Its gear and its talents move them, unread: asked on its row (PLAYER).
    PLAYER = { dodge = 5, parry = 5, block = 5, crit = 5, hit = 0,
        parries = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true }, known = "original",
        from = "the original game's base chances; Camelot's PaperDollFrameStats.lua (BASE_ENEMY_CRIT_CHANCE); "
            .. "SkillLineAbility (who learns Parry)" },
    ENEMY = { crit = 5, critSeen = 0.3, miss = 5, crushFrom = 15, known = "game",
        from = "Camelot's PaperDollFrameStats.lua (miss, crushing, the crit's rule); forever-bugs #620 and the probe (critSeen)" },
    -- A weapon's blows on a creature, by the points of its defence (five a level) past the weapon's skill, the
    -- original game's sums (Beaza's, as Magey's attack-table wikis give them and their logs bear out): missed 5 % and
    -- 0.1 % a point, 0.2 % a point once past 10 points; past 10 too, 0.2 % of hit a point past them counts for nothing
    -- (`ignored`: 1 % against a raid boss, the 9 % of the sheet's own table where its texts say 8 %: asked,
    -- HIT_IGNORED); dodged 5 % and 0.1 % a point; parried 5 % and 0.1 % a point, 0.6 % a point once past 10 (the skill
    -- counted to the level's most there: a skill past it took nothing off a raid boss's 14 % in Magey's 28,063 blows);
    -- its critical strikes 0.2 % less a point (`crit`), 0.04 % more a point of skill past the defence. The game's own
    -- texts are these sums at 0 and at 15 points (5 %; a raid boss's 8 %, 6.5 % and 14 %); Blizzard of Forever: "Weapon
    -- skill still works as it always has, but items with weapon skill offer less of it per item" (its Deep Dive of
    -- 2026-09-13, as RankedBoost quotes it); Magey's 3,835 blows two levels above in Forever's beta (forever-bugs #192:
    -- missed 5.89 %, critical 2.97 % for the sums' 6 and 2.72); the probe in play, 2026-11-30: 890 blows of a mace, the
    -- enemy's defence to 20 points past its skill, 7 missed and 56 parried where these sums give 4.6 and 59.9, and
    -- the Skills tab's 0.04 % a point (the cards' till then, its own code no more than a sum of the interface's) 0.2
    -- and 46.8.
    -- Not counted: a creature under level 10 (the original game's misses by its level's tenth), the original game's
    -- 1.8 % more off the crit against a raid boss, a skill past its most off the crit's 0.2 % a point (Magey's: none).
    WEAPON = { miss = { 5, 0.1, 10, 0.2 }, ignored = 0.2, dodge = { 5, 0.1 }, parry = { 5, 0.1, 10, 0.6 }, crit = 0.2,
        known = "original", from = "Magey's attack-table wikis (Beaza's sums); forever-bugs #192; the probe, 2026-11-30" },
    -- Two levels above at a full skill, Forever parries 10.8 % where the sums give 6 (Magey's 3,835 blows of its beta,
    -- 413 parried, forever-bugs #192, open): the cards' figure there, asked (PARRY_NEAR).
    PARRY_FOREVER = { [2] = 10.8, known = "measured", from = "forever-bugs #192 (magey, 2026-09-30): 413 of 3,835" },
    -- With spells, at the character's level and one and two above: 4, 5 and 6 % (the sheet's tables). No miss left
    -- once the hit matches them: the game's own text, « To never miss » 4 % and 17 % (CR_DEFAULT_HIT_CAP_TOOLTIP), where
    -- the original game always kept 1 % (its 3 and 16 % to reach); none of the probe's 570 spells missed at 6 % of hit
    -- (2026-11-30), and the Forever guides read the text the same (Blizzard unconfirmed).
    NEAR_SPELL_HIT = { [0] = 4, 5, 6, known = "game", from = "CharacterHitFrame_OnEnter's tables" },
    -- Past three levels above, which no text of the game reaches: a weapon's blows by the same sums (WEAPON); a spell
    -- misses 17 % three levels above and 11 % more a level (the original game's).
    FAR = { spell = { 17, 11 }, known = "original", from = "the original game's sums" },
    -- An enemy with a shield blocks from the front, 5 % at the character's level by the original game (the Forever
    -- hunter wiki saw some 4 to 5 % of shots blocked); the game tells no addon which enemies wear one: no bar counts it,
    -- its question says it (ROLL_ASK_SHIELD_MORE).
    ENEMY_BLOCK = { 5, known = "original", from = "the original game; the Forever hunter wiki (4 to 5 % seen)" },
    -- A spell against a target below its caster: missed 4 % at the caster's level, then 3, 2 and 1 % one, two and three
    -- levels below, never less (the original game's table, the sheet's 4 % at the same level; the character's spells on
    -- a lower enemy, as an enemy's on the character).
    ENEMY_SPELL_MISS = { [0] = 4, 3, 2, 1, known = "original", from = "the original game's table" },
    -- The resistance each level of the target above the caster adds, which no spell penetration takes: 5 by the
    -- original game's formula, 8 by a note of the same page (Warcraft Wiki's Resistance: « believed; the exact number
    -- may have been higher », a raid boss's « 15-24 »; read 2026-12-01, where the cards had said 5 as known). Nothing
    -- of Forever's says either: both, asked (LEVEL_RESIST), the bars the higher.
    RESIST_PER_LEVEL = { figures = { 5, 8 }, known = "unknown",
        from = "Warcraft Wiki, Resistance: 5 in its formula, 8 in its note" },
    -- A skull's enemy (« ?? »): ten levels above at least; a world boss's, a raid boss's three.
    SKULL_ABOVE = { 10, known = "game", from = "the unit frames' ?? past ten levels above" },
    -- Against a player: a spell misses 13 % three levels above, 7 % more a level (the original game's PvP table).
    PVP_SPELL = { 13, 7, known = "original", from = "the original game's PvP table" },
    -- Two weapons: 19 % more misses.
    DUAL_MORE = { 19, known = "game", from = "CR_HIT_CAP_TOOLTIP's figures, 8 % and 27 %" },
    -- A raid boss: three levels above; with weapons the sums' own (WEAPON: 8 % missed, 9 % to reach if the first point
    -- of hit counts for nothing, the sheet's texts and its table; 27 and 28 % with two weapons; 6.5 % dodged); with
    -- spells 17 %; its parry 14 % in the one text its sheet shows (the sums'), 16.5 % in two others, none in its code:
    -- both, asked. The raids open on 2026-12-09.
    BOSS_LEVELS = { 3, known = "game", from = "the sheet's raid boss, three levels above" },
    BOSS_SPELL_HIT = { 17, known = "game", from = "CR_HIT_CAP_TOOLTIP" },
    BOSS_PARRY = { figures = { 14, 16.5 }, known = "unknown",
        from = "the game's texts: 14 in the sheet's, 16.5 in two" },
    -- What a crit deals, a plain hit's share: 200 % with weapons, 150 % with spells; a creature's crits on the
    -- character 200 %, its crushing blows 150 % (the original game's; talents raising a crit's damage, Impale, Mortal
    -- Shots, Elemental Fury, Ice Shards, Ruin, not counted: the rating's question).
    CRIT_DAMAGE = { weapon = 200, spell = 150, enemy = 200, crush = 150, known = "original",
        from = "the original game's (Warcraft Wiki: Critical strike, Crushing blow)" },
    -- The armour's most, 75 % (ARMOR_MAX_EFFECTIVENESS_TOOLTIP); a resistance's most on average the same, the original
    -- game's (ExpectedSpellResistance).
    MOST = { 0.75, known = "game", from = "ARMOR_MAX_EFFECTIVENESS_TOOLTIP" },
}

-- A rule's figure: the one `use` names, or both (a pair the cards show with their question) while it is unknown; the
-- level's for a rule by level (`level`).
function ns.Rule(name, level)
    local rule = ns.RULES[name]
    local figures = rule.figures
    if not figures then
        return rule[level or 1]
    end
    if level and not figures[level] then
        return rule[level]
    end
    local pair = level and figures[level] or figures
    if rule.known == "unknown" then
        return { pair[1], pair[2] }
    end
    return pair[rule.use]
end
-- Whether a rule of two figures is still asked.
function ns.RuleAsked(name)
    local rule = ns.RULES[name]
    return rule.figures ~= nil and rule.known == "unknown"
end
