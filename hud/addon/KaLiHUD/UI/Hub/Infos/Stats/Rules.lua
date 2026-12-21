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
    -- shield of 7, the game's 9; 79, 68 and 74 with none, its 2. The other classes: `others`, the game's figure
    -- whatever the strength (a mage's 1 at 15, 16, 17 and 22 of it, issue #5's druid's 1 at 33; the strength's point
    -- whole till 2026-12-15, read on the druid alone: none of it for a mage, whose 1 was then « Autres »).
    -- Never below 1 (`least`): the point less is taken where all that is named comes to 2 at least (the strength's,
    -- the shield's, the gear's, the effects'). A dwarf paladin's 1 at a strength of 24 to 33 with no shield, 1 with a
    -- shield of 1 at 31, 3 with one of 3 at 32 (the probe, 2026-12-20: the strength's one less the point had made 0,
    -- the card « Autres 1 » at nine levels; the shaman's readings all stood at 2 or more). No blocker's below 20 of
    -- strength was read: the least taken there too, as a mage's 1 at 15 of it.
    BLOCKERS = { classes = { WARRIOR = true, PALADIN = true, SHAMAN = true }, others = 1, least = 1,
        known = "measured",
        from = "Ikar's shaman's cards, 2026-11-23 to 27; the probe, 2026-11-28 to 12-20 (19 strengths of a shaman, "
            .. "with a shield and without, 4 of a mage, 9 of a paladin with two shields); issue #5" },
    -- A class's own share of a chance, what the game's figure leaves once all else is named, seen the same at every
    -- level read: named without its question where the leftover is it, to the hundredth, and asked where it isn't (so a
    -- figure of this table the game doesn't say is never shown). The dodge's and the melee critical strike's (`m` the
    -- melee's channel) the same, the original game's: the shaman's 1.7 % and the mage's 3.2 % read in play, the others'
    -- till one is. The ranged's (`r`) where it was read with nothing to shoot with (NO_RANGED): the paladin's, its
    -- melee's own at nine levels.
    CLASS_PART = { classes = { SHAMAN = { DODGE = 1.7, m = 1.7 }, MAGE = { DODGE = 3.2, m = 3.2 },
        PRIEST = { DODGE = 3, m = 3 }, WARLOCK = { DODGE = 2, m = 2 }, DRUID = { DODGE = 0.9, m = 0.9 },
        PALADIN = { DODGE = 0.7, m = 0.7, r = 0.7 } }, known = "measured",
        from = "Ikar's cards of a shaman at levels 26 to 28, 2026-11-23 to 27; the probe, the shaman at 28 to 30, "
            .. "the mage at 1 to 10 and the paladin at 1 to 10; the others the original game's, wowsims/forever's "
            .. "ClassBaseDodge the same" },
    -- The ranged critical strike of a character with nothing to shoot with: the game counts a skill of 1 there against
    -- the level's five a level, 0.04 % a point as any weapon's (a dwarf paladin's at levels 1 to 6 and 8 to 10, the
    -- probe 2026-12-20: its figure less its agility's is 0.74 less 0.2 a level, where the card had said « Paladin
    -- 0.54 ? » at level 1 and « Erreur de l'add-on » from level 4). Named for the classes whose own share was read with
    -- it (CLASS_PART's `r`) alone: a shaman's at 30, a totem in the slot, answers a skill of 82, which nothing read
    -- explains (its fists' skill wasn't kept: a state keeps it since, State.lua); the others' is left with their share.
    NO_RANGED = { skill = 1, known = "measured", from = "the probe, 2026-12-20: a paladin's nine levels" },
    -- A fishing pole in the main hand: the melee's critical strike follows the fishing skill late and in part (the
    -- same paladin at 10, the probe 2026-12-20: a figure that answered a skill of 34 at 34, of 26 once a lure added 25
    -- to it, of 52 at 52 and still at 75, of 34 again as a world buff came at 52). What is measured is that it
    -- doesn't follow it, no rule of how: the skill's share isn't said apart from the class's (Tried.UnreadSkill), and
    -- no change is judged with one in hand (Measure.lua). Its figure: the skill line of the poles.
    POLE_SKILL = { 356, known = "measured",
        from = "the probe, 2026-12-20: five readings of a paladin's, none following its fishing skill to the point" },
    -- What the spirit gives a second, at two rates a point: one up to 50 points (`upTo`), one past them.
    -- The mana's, every class's: a quarter a point, an eighth past 50. (6.25 + spirit / 8 for all of it till
    -- 2026-12-15: read on one shaman above 50, half what a point gives under 50.)
    SPIRIT_MANA = { 1 / 4, 1 / 8, upTo = 50, known = "measured",
        from = "the probe, 2026-12-01 to 15 (+3 of spirit, +0.75; past 50 +8, +1); wowsims/forever's EV-0253, seven "
            .. "characters under 50 and five above, of the seven classes with mana" },
    -- The health's: up to 50 a rate by the class and the level (0.079 at a mage's level 1, 0.102 at its 10; 0.167 at a
    -- shaman's 30), which the game's own figure at the spirit now tells; past 50 a class's one (`past`), the shaman's
    -- read in play at levels 28 to 30.
    SPIRIT_HEALTH = { upTo = 50, past = { WARRIOR = 1 / 2, PALADIN = 1 / 8, HUNTER = 1 / 8, ROGUE = 1 / 3,
        PRIEST = 1 / 24, SHAMAN = 1 / 14, MAGE = 1 / 24, WARLOCK = 1 / 22, DRUID = 1 / 16 }, known = "measured",
        from = "the probe, 2026-11-28 to 12-15: 26 readings of a mage under 50 and a shaman above, to the sixth "
            .. "decimal; wowsims/forever's EV-0158: the logs of the nine classes follow The Burning Crusade's table" },
    -- A main hand emptied, its fists: Forever's 1 - 1 at 2,00 (the original server's 1 - 2).
    FISTS = { low = 1, high = 1, speed = 2, known = "measured",
        from = "the probe, 2026-11-28: 39.14 at 2,00 with 267 attack power, its 38.14" },
    -- An enemy's blows on the character: its misses 5 % at the character's level, 0.04 % a point of defence either way
    -- of its skill (the sheet's own code, GetEnemyChanceToMiss, which it doesn't call, the original game's the same;
    -- the probe in play, 2026-11-30: 221 of 3,781 blows, 5.85 %, where the sum gives 5.46); its crushing blows 2 % a
    -- point of its skill past the defence (at most its most), less 15 (`crush`), from 15 (three levels above): the
    -- sheet's GetEnemyCrushingBlowChance, the original game's, seen in Forever (the probe's 5 of 34 three levels above;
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
    ENEMY = { crit = 5, critSeen = 0.3, miss = 5, crushFrom = 15, crush = { 2, 15 }, known = "game",
        from = "Camelot's PaperDollFrameStats.lua: GetEnemyChanceToMiss, GetEnemyCritChance, "
            .. "GetEnemyCrushingBlowChance; critSeen: forever-bugs #620 and the probe" },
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
    NEAR_SPELL_HIT = { [0] = 4, 5, 6, known = "game", from = "PaperDollFrameStats.lua, CharacterHitFrame_OnEnter" },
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
    SKULL_ABOVE = { 10, known = "original", from = "the original game's unit frames: ?? from ten levels above" },
    -- Against a player: a spell misses 13 % three levels above, 7 % more a level (the original game's PvP table).
    PVP_SPELL = { 13, 7, known = "original", from = "the original game's PvP table" },
    -- Two weapons: 19 % more misses.
    DUAL_MORE = { 19, known = "game",
        from = "PaperDollFrame.lua, DUAL_WIELD_HIT_PENALTY; CR_WARRIOR_HIT_CAP_TOOLTIP's 8 % and 27 %" },
    -- A raid boss: three levels above; with weapons the sums' own (WEAPON: 8 % missed, 9 % to reach if the first point
    -- of hit counts for nothing, the sheet's texts and its table; 27 and 28 % with two weapons; 6.5 % dodged); with
    -- spells 17 %; its parry 14 % in the one text its sheet shows (the sums'), 16.5 % in two others, none in its code:
    -- both, asked. The raids open on 2026-12-09.
    BOSS_LEVELS = { 3, known = "game", from = "PaperDollFrameStats.lua, AddDefenseChanceTable: its skull" },
    BOSS_SPELL_HIT = { 17, known = "game", from = "CR_DEFAULT_HIT_CAP_TOOLTIP; CharacterHitFrame_OnEnter" },
    BOSS_PARRY = { figures = { 14, 16.5 }, known = "unknown",
        from = "the game's texts: 14 in the sheet's (CR_RANGED_EXPERTISE_TOOLTIP), 16.5 in two "
            .. "(CR_EXPERTISE_TOOLTIP)" },
    -- What a crit deals, a plain hit's share: 200 % with weapons, 150 % with spells; a creature's crits on the
    -- character 200 %, its crushing blows 150 % (the original game's; talents raising a crit's damage, Impale, Mortal
    -- Shots, Elemental Fury, Ice Shards, Ruin, not counted: the rating's question).
    CRIT_DAMAGE = { weapon = 200, spell = 150, enemy = 200, crush = 150, known = "original",
        from = "the original game's (Warcraft Wiki: Critical strike, Crushing blow)" },
    -- The armour's most, 75 % (ARMOR_MAX_EFFECTIVENESS_TOOLTIP); a resistance's most on average the same, the original
    -- game's (ExpectedSpellResistance).
    MOST = { 0.75, known = "game", from = "ARMOR_MAX_EFFECTIVENESS_TOOLTIP; ExpectedSpellResistance" },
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
