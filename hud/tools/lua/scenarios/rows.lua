-- What the stat cards' rows say in cases the smoke's session no longer meets (found 2026-11-25, when every
-- deliberate break was run against its link: each had passed for caught while the smoke's state had moved on).
-- - The hit chance's cards, a kind of attack each since 2026-11-30: the melee's rows, the ranged weapon's (each kind's
--   « Effets » on one card before, Stats.lua's GIVES.HITCHANCE, gone).
-- - A source of one school alone on the spell penetration's card: named with its school, « Pénétration du feu
--   (Fire) » (the spell power's cards are a school each since 2026-11-23: their sources never say it).
-- - A value nothing changes, the game giving no bonus of it: what it stands on all the same, the defence's skill;
--   and what a set's next pieces would give it (the armour's sources come from its whole since 2026-11-19: it is never
--   a value nothing changes, which the smoke's case of this took it for).
local F = FakeWoW
local L = ns.L
login()
local function card(key)
    local name = "KaLiHUD_Attr_" .. key
    ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
    local text = table.concat((ns.StatCard.Lines()), "\n")
    ns.Hub.Object(name).OnLeave()
    return text
end
local function flat(t)
    return (t:gsub("\n", " | "))
end

-- the card as wide as its head needs (the review of 2026-11-19: a weapon's damage and its changes, longer than a column,
-- ran into its name; the smoke's card of it has more columns than that since): a head longer than its one column
do
    local title, value, detail = ("Main droite "):rep(5), ("41 - 64 "):rep(3), ("(32 - 56 +4) "):rep(4)
    ns.StatCard.Show(UIParent, { title = title, value = value, detail = detail,
        sources = { { left = "Objet 16", right = "32 - 56" } } })
    local needs, width = (#title + #value + #detail) * 6, KaLiHUDStatCard:GetWidth()
    ns.StatCard.Hide()
    expect(width >= needs, "a card is narrower than its head: " .. width .. " for " .. needs)
end

-- the cards that had their « À savoir » on the left (Ikar 2026-11-27: "some stats don't follow the design with the a
-- savoir in the middle, source on the left"): a weapon's damage and the damage a second, their sources first (the
-- weapon's own, the attack power's), the thorns at 0 « Aucune »
do
    local function columnsOf(key)
        local name = "KaLiHUD_Attr_" .. key
        ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
        local lines, columns = ns.StatCard.Lines()
        ns.Hub.Object(name).OnLeave()
        return table.concat(lines, "\n"), columns
    end
    -- (the fake's own weapon says no damage: its base whole for the weapon's, nothing taken apart)
    local whole = columnsOf("MAINHAND_DAMAGE")
    expect(whole:find("Objet 16\n41 - 64", 1, true) and not whole:find(ns.G("STAT_ATTACK_POWER", "Attack Power") .. " (",
        1, true), "a weapon whose damage its tooltip doesn't say is taken apart all the same: " .. flat(whole))
    -- (the sword worn, 30 - 45 at 2,60, its hits the game's with the attack power's 289, a point a second for 14 a hit,
    -- as follow.lua's)
    local hit = 289 * 2.6 / 14
    local lines16, unitDamage = F.itemLines[16], UnitDamage
    F.itemLines[16] = { { "Dégâts\194\160: 30 - 45", "Vitesse 2,60" } }
    UnitDamage = function()
        return 30 + hit, 45 + hit, 0, 0, 0, 0, 1
    end
    local power = ns.G("STAT_ATTACK_POWER", "Attack Power") .. " (289)"
    local wants = { MAINHAND_DAMAGE = { "30 - 45", power, "+54" }, MELEE_DPS = { "14,4", power, "+20,6" } }
    for key, list in pairs(wants) do
        local text = columnsOf(key)
        local all = true
        for _, want in ipairs(list) do
            all = all and text:find(want, 1, true) ~= nil
        end
        expect(all, key .. "'s card doesn't take its weapon's own and the attack power's apart: " .. flat(text))
    end
    -- every card the folder shows with a value has its sources first, whatever it is at (the thorns at 0, the threat at
    -- 0 %, the movement at 100 %, a rage's regeneration at 0)
    local off = {}
    for _, s in ipairs(ns.Stats.LIST) do
        local name = "KaLiHUD_Attr_" .. s.key
        local o = ns.Hub.Object(name)
        if o and o.OnEnter and not s.retired and (not s.available or s.available()) then
            local text, columns = columnsOf(s.key)
            if columns[1] ~= "sources" and select(2, strsplit("\n", text)) ~= "—" then
                off[#off + 1] = s.key .. " [" .. table.concat(columns, ",") .. "]"
            end
        end
    end
    expect(#off == 0, "cards without their sources first: " .. table.concat(off, ", "))
    -- a druid in a form strikes with its paws: its base whole, the form named, nothing of its staff taken apart
    local unitClass, shapeshift, formInfo = UnitClass, GetShapeshiftForm, GetShapeshiftFormInfo
    UnitClass = function()
        return "Druidesse", "DRUID", 11
    end
    GetShapeshiftForm = function()
        return 3
    end
    GetShapeshiftFormInfo = function()
        return 132115, true, true, 768
    end
    F.spellNames[768] = "Forme de félin"
    local paws = columnsOf("MAINHAND_DAMAGE")
    UnitClass, GetShapeshiftForm, GetShapeshiftFormInfo, F.spellNames[768] = unitClass, shapeshift, formInfo, nil
    expect(paws:find("Forme de félin\n", 1, true) and not paws:find(power, 1, true),
        "a druid's paws are taken apart by its staff: " .. flat(paws))
    -- the weapon's own unread: its flat bonuses said all the same (the rows add up); the damage's share in the
    -- language's percent
    F.itemLines[16] = nil
    UnitDamage = function()
        return (36.2 + 5) * 1.05, (58.8 + 5) * 1.05, 0, 0, 5, 0, 1.05
    end
    local bonus = columnsOf("MAINHAND_DAMAGE")
    expect(bonus:find(L.STAT_OTHER .. "\n+5", 1, true) and bonus:find("+" .. ns.Format.PercentOf(5, 1), 1, true),
        "a weapon's flat bonuses or its damage's share aren't said as they are: " .. flat(bonus))
    -- a wand, 20 - 38 at 1,50: its damage its own whole, nothing of the ranged attack power's 53 taken apart (the
    -- original server's: a wand's damage is magic)
    -- (its own card since Ikar's "Let's go B" of 2026-11-28, « Baguette (Givre) », its section among the spells: what
    -- its damage is said; its own link, the bow's saying no school)
    local rangedDamage, lines18, frostWord = UnitRangedDamage, F.itemLines[18], DAMAGE_SCHOOL5
    DAMAGE_SCHOOL5 = "Givre"
    F.itemIDs[18], F.items[3019] = 3019, { class = 2, subclass = 19, equip = "INVTYPE_RANGEDRIGHT" }
    F.itemLines[18] = { { "Dégâts (Givre) : 20 - 38", "Vitesse 1,50" } }
    UnitRangedDamage = function()
        return 1.5, 20, 38, 0, 0, 1
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.RunTimers()
    local wand = columnsOf("WAND_DAMAGE")
    -- (nor does the ranged attack power's card give a wand damage a second: Ikar 2026-11-28, "Magical ranged category ?")
    local wandPower = columnsOf("RANGED_ATTACK_AP")
    UnitRangedDamage, F.itemIDs[18], F.items[3019], F.itemLines[18] = rangedDamage, nil, nil, lines18
    DAMAGE_SCHOOL5 = frostWord
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.RunTimers()
    expect(wand:find(L.STAT_WAND .. " (Givre)\n20 - 38", 1, true) and wand:find(string.format(L.STAT_WAND_MAGIC, "Givre"), 1, true)
        and not wand:find(ns.G("RANGED_ATTACK_POWER", "Ranged Attack Power"), 1, true)
        and not wand:find(L.STAT_OTHER, 1, true), "a wand's damage is taken apart by the ranged attack power, or its "
        .. "card isn't its own: " .. flat(wand))
    expect(not wandPower:find(ns.G("DAMAGE_PER_SECOND", "Damage per second"), 1, true),
        "the ranged attack power's card gives a wand damage a second: " .. flat(wandPower))
    -- in a fight, a hand the game gives no figure of (the fake's bow, at 0): no « Aucune », the game may hide them there
    local lockdown = InCombatLockdown
    InCombatLockdown = function()
        return true
    end
    local fought, fight, fightColumns = pcall(columnsOf, "RANGED_DAMAGE")
    InCombatLockdown = lockdown
    local calm, calmColumns = columnsOf("RANGED_DAMAGE")
    expect(fought and fightColumns[1] ~= "sources" and calmColumns[1] == "sources",
        "a hand's card says « Aucune » in a fight: " .. (fought and flat(fight) .. " [" .. table.concat(fightColumns, ",")
        .. "]" or tostring(fight)) .. " / out of it: " .. flat(calm) .. " [" .. table.concat(calmColumns, ",") .. "]")
    F.itemLines[16], UnitDamage = lines16, unitDamage
    -- what its weapon skill does (Ikar 2026-11-27: "How weapon skills affect damage ? Unclear."): said, then against an
    -- enemy of the character's level its blows missed, dodged and parried and its glancing blows, the attack tables'
    -- own sums (the Skills tab's sentences till 2026-11-30)
    local skilled = columnsOf("MAINHAND_DAMAGE")
    expect(skilled:find(L.STAT_SKILL_DAMAGE, 1, true)
        and skilled:find(string.format(L.STAT_TIER_LEVEL, UnitLevel("player")), 1, true)
        and skilled:find(string.format(L.STAT_TIER_ROW, "Paré", ns.Format.Percent(0.05)), 1, true)
        -- (the glancing blows' two figures named, and what the crit's row is compared with said once under the rows:
        -- Ikar 2026-12-01, of figures with no name)
        and skilled:find(string.format(L.STAT_TIER_ROW, L.STAT_TIER_GLANCING, string.format(L.STAT_GLANCING_ROW,
            ns.Format.Percent(0.4), "-" .. ns.Format.Percent(0.35))), 1, true)
        and skilled:find(L.STAT_SKILL_CRIT_NOTE, 1, true),
        "a weapon's card doesn't say what its skill does to its blows: " .. flat(skilled))
end

-- what else Ikar's screenshot of 2026-11-27 showed (his "Review the screenshot. All issues appeared there."): the
-- game's figures in its own texts as the language writes them (the dodge's « 5,10 % », not the game's « 5.10% »); the
-- physical damage at its nothing « Aucune », no table of dashes; a blocked blow's « 2 de dégâts en moins », not « -2 »;
-- the block's chance to a tenth, as the dodge's; a source's name as wide as its own figure leaves it
do
    -- (the game's own sentence, French: its « %.2f%% »)
    CR_DODGE_BASE_STAT_TOOLTIP = "Augmente les chances d’|cFFFFFFFFesquiver|r de %.2f%%."
    local dodge = card("DODGE")
    CR_DODGE_BASE_STAT_TOOLTIP = nil
    expect(dodge:find("de " .. ns.Format.PercentOf(5.1, 2) .. ".", 1, true) and not dodge:find("5.10%", 1, true),
        "a game's text writes its figures not as the language does: " .. flat(dodge))
    local physical = "KaLiHUD_Attr_PHYSICAL"
    ns.Hub.Object(physical).OnEnter(ns.HubButtons.Get(physical) or UIParent)
    local lines, columns = ns.StatCard.Lines()
    ns.Hub.Object(physical).OnLeave()
    local nothing = table.concat(lines, "\n")
    expect(columns[1] == "sources" and nothing:find(L.STAT_SOURCES .. "\n" .. ns.G("NONE", "None"), 1, true)
        and not nothing:find(L.STAT_TOTAL, 1, true), "the physical damage at its nothing isn't « Aucune »: " .. flat(nothing))
    local shieldBlock, blockChance = GetShieldBlock, GetBlockChance
    GetShieldBlock, GetBlockChance = function()
        return 2
    end, function()
        return 5
    end
    local blocked = ns.Hub.Object("KaLiHUD_Attr_BLOCKVALUE") and card("BLOCKVALUE") or ""
    local chance
    for _, s in ipairs(ns.Stats.LIST) do
        if s.key == "BLOCK" then
            chance = s.value()
        end
    end
    GetShieldBlock, GetBlockChance = shieldBlock, blockChance
    expect(blocked:find("\n2\n" .. L.STAT_GIVES_BLOCKED, 1, true), "a blocked blow's damage isn't said « 2 … less »: "
        .. flat(blocked))
    -- (its value beside it since 2026-11-30, the block's line saying both: « 5,0 % · 2 »)
    expect(chance == ns.Format.PercentOf(5, 1) .. " · " .. ns.Format.Number(2),
        "the block's chance isn't to a tenth as the dodge's, or its value not beside it: " .. tostring(chance))
    -- (two rows of one name, a short figure and a long one: the first name the wider by what its figure leaves)
    ns.StatCard.Show(UIParent, { title = "Essai", value = "1", sourcesTitle = L.STAT_SOURCES,
        sources = { { left = "Nom", right = "53" }, { left = "Nom", right = "+1 234 567" } },
        about = {}, effects = {}, tiles = {}, hints = {} })
    local widths = {}
    for i = 1, KaLiHUDStatCard.used do
        local t = KaLiHUDStatCard.texts[i]
        if t:GetText() == "Nom" then
            widths[#widths + 1] = t:GetWidth()
        end
    end
    ns.StatCard.Hide()
    expect(#widths == 2 and widths[1] - widths[2] == (#"+1 234 567" - #"53") * 6,
        "a source's name doesn't get the room its own figure leaves: " .. table.concat(widths, ", "))
end

-- the hit chance's cards, each its kind's alone (Ikar 2026-11-30: "if they are separate, separate them")
local hit, ranged = card("MELEE_HIT"), card("RANGED_HIT")
expect(hit:find(ns.G("MELEE", "Melee"), 1, true) and not hit:find(ns.G("RANGED", "Ranged"), 1, true)
    and not hit:find(ns.G("SPELLS", "Spells"), 1, true) and ranged:find(ns.G("RANGED", "Ranged"), 1, true)
    and not ranged:find(ns.G("MELEE", "Melee"), 1, true),
    "the hit chance's card doesn't say what each kind's hit gives: " .. flat(hit) .. " / " .. flat(ranged))

-- the target's own rows, under the raid boss's, whatever its level (Ikar 2026-12-01: "I don't a selected level, when
-- selecting a target", then, of rows given to a target of another level than the four alone, one of the four wearing
-- « · votre cible » on its level: "no, I meant where I focus a target, click on it basically, I expect a row, bellow
-- raid boss, specific to that target"). The warrior of 23, the swords' 125 of 115, 3 % of hit:
-- - two below (21, a defence of 105, 20 points under the skill): missed and dodged 3 % (0.1 % a point less), the
--   hit's reached; parried 4 % (the skill to its most, 10 points); the white hits' ceiling 56.6 % (40 % of glancing
--   blows, 3 % dodged, 0.4 % of crit more against it); no critical strike from it at 230 of defence; all before the
--   weapon's skill's note, which says « les chiffres ci-dessus »;
-- - five above (28, 140, 15 points past the skill): missed 8 % or 9 % (0.2 % a point, 1 % of the hit for nothing),
--   asked; dodged 6.5 %, asked (past the game's tables); parried 20 % (0.6 % a point of its 25 past the skill's
--   most), asked; 265 of defence; a spell missed 39 % (17 % and 11 % a level past three), asked, 2 % two below;
-- - one of the four (24): its own rows too, its level's figures (missed 4.5 %), after the raid boss's;
-- - a player: none of a creature's sums (the armour's own rows all the same); a skull, no level: its rows ten levels
--   above, the least it can be, « ?? » and the asterisk of its question on its header.
do
    local mine = UnitLevel("player")
    local function P(v)
        return v == math.floor(v) and ns.Format.Percent(v / 100) or ns.Format.PercentOf(v, 1)
    end
    local function row(what, figure)
        return string.format(L.STAT_TIER_ROW, what, figure)
    end
    local function esc(text)
        return (text:gsub("%p", "%%%0"))
    end
    local function with(key, theirs, player)
        F.target, F.targetPlayer = theirs, player
        local text = card(key)
        F.target, F.targetPlayer = nil, nil
        return text
    end
    local function who(theirs)
        return string.format(L.STAT_CAP_TARGET, theirs) .. "\n"
    end
    local melee, asked = ns.G("MELEE", "Melee"), " " .. ns.Stats.UNKNOWN
    local either = string.format(L.STAT_CAP_EITHER, P(8), P(9))
    local below, far = who(mine - 2), who(mine + 5)
    local hit, expertise = with("MELEE_HIT", mine - 2), with("EXPERTISE", mine - 2)
    local crit, defense = with("MELEE_CRIT", mine - 2), with("DEFENSE", mine - 2)
    expect(hit:find(esc(below .. row(melee, P(3))) .. "[^\n]*" .. esc(L.STAT_CAP_REACHED))
        and expertise:find(below .. row(L.STAT_TIER_NO_DODGE, P(3)), 1, true)
        and expertise:find("\n" .. row(L.STAT_TIER_NO_PARRY, P(4)), 1, true)
        and crit:find(esc(below) .. "[^\n]*\n" .. esc(row(L.STAT_TIER_WHITE_CAP, P(56.6))))
        and defense:find(below .. row(L.STAT_TIER_NO_CRIT, ns.Format.Number(230)), 1, true),
        "a target below the character's level has no rows of its own on the cards of thresholds: " .. flat(hit) .. " / "
        .. flat(expertise) .. " / " .. flat(crit) .. " / " .. flat(defense))
    -- (before the weapon's skill's note)
    local note = hit:find(string.format(L.STAT_SKILL_OVER, "Épées", ns.Format.Number(125), ns.Format.Number(115)), 1, true)
    local rows = hit:find(below, 1, true)
    expect(note and rows and rows < note, "the target's rows come after the note that says « ci-dessus »: " .. flat(hit))
    hit, expertise, defense = with("MELEE_HIT", mine + 5), with("EXPERTISE", mine + 5), with("DEFENSE", mine + 5)
    expect(hit:find(far .. row(melee, either) .. asked, 1, true)
        and expertise:find(far .. row(L.STAT_TIER_NO_DODGE, P(6.5)) .. asked, 1, true)
        and expertise:find("\n" .. row(L.STAT_TIER_NO_PARRY, P(20)) .. asked, 1, true)
        and defense:find(far .. row(L.STAT_TIER_NO_CRIT, ns.Format.Number(265)), 1, true),
        "a target past a raid boss's level has no rows of its own, or unasked: " .. flat(hit) .. " / " .. flat(expertise)
        .. " / " .. flat(defense))
    -- (the spells', a warrior having no line of them: the thresholds' own sum)
    local Tried = ns.StatsShared.Tried
    local function spells(theirs)
        F.target = theirs
        local caps = Tried.HitCaps("s")
        F.target = nil
        local c = caps and caps.target and caps.target.rows[1]
        return c and c.label or "", c and c.why
    end
    local farSpell, farWhy = spells(mine + 5)
    expect(spells(mine - 2) == row(ns.G("SPELLS", "Spells"), P(2)) and farSpell == row(ns.G("SPELLS", "Spells"), P(39))
        and farWhy == Tried.RollTitle("FAR") and spells(mine + 1) == row(ns.G("SPELLS", "Spells"), P(5)),
        "the spells' hit doesn't say the target's level: " .. spells(mine - 2) .. " / " .. farSpell .. " / "
        .. tostring(farWhy) .. " / " .. spells(mine + 1))
    -- (one of the four: its own rows after the raid boss's, its level unmarked; three above, a raid boss's figures
    -- as the bars' row; a player: none; a skull: ten levels above, 13 % or 19 % missed, « ?? » and its asterisk)
    local near, boss = with("MELEE_HIT", mine + 1), with("EXPERTISE", mine + 3)
    local player, skull = with("MELEE_HIT", mine + 5, true), with("MELEE_HIT", -1)
    local armour = with("ARMOR", mine + 5, true)
    local own = near:find(who(mine + 1) .. row(melee, P(4.5)), 1, true)
    local fourth = near:find(string.format(L.STAT_TIER_BOSS, mine + 3), 1, true)
    local unknown = string.format(L.STAT_CAP_TARGET, "??") .. asked .. "\n"
    expect(own and fourth and own > fourth
        and near:find(string.format(L.STAT_TIER_LEVEL, mine + 1) .. "\n", 1, true)
        and boss:find(who(mine + 3) .. row(L.STAT_TIER_NO_DODGE, P(5.5)), 1, true)
        and boss:find("\n" .. row(L.STAT_TIER_NO_PARRY, string.format(L.STAT_CAP_EITHER, P(14), P(16.5))), boss:find(
            who(mine + 3), 1, true), true)
        and not player:find(far, 1, true) and armour:find(far, 1, true)
        and skull:find(unknown .. row(melee, string.format(L.STAT_CAP_EITHER, P(13), P(19))) .. asked, 1, true),
        "a target of one of the four levels or a skull has no rows of its own, or a player a creature's: "
        .. flat(near) .. " / " .. flat(boss) .. " / " .. flat(player) .. " / " .. flat(skull))
    -- (a friendly target its rows too, as any; not the character itself: Ikar 2026-12-02, "Why friendly do not
    -- trigger it ?", then "everything ?")
    do
        F.targetFriendly = true
        local friendly = with("MELEE_HIT", mine + 1)
        F.targetFriendly, F.targetSelf = nil, true
        local itself = with("MELEE_HIT", mine)
        F.targetSelf = nil
        expect(friendly:find(who(mine + 1) .. row(melee, P(4.5)), 1, true) ~= nil
            and not itself:find(who(mine), 1, true),
            "a friendly target has no rows of its own, or the character itself has: " .. flat(friendly) .. " / "
            .. flat(itself))
    end
    -- (a weapon skill's tooltip the same: the target's rows after the four, whatever its level; none for a player)
    do
        local function tooltip(theirs, isPlayer)
            F.target, F.targetPlayer = theirs, isPlayer
            GameTooltip:ClearLines()
            ns.Hub.Object("KaLiHUD_Skill_43").OnTooltipShow(GameTooltip)
            F.target, F.targetPlayer = nil, nil
            return table.concat(F.tooltip.lines, "\n")
        end
        local same, foe, none = tooltip(mine + 1), tooltip(mine + 1, true), tooltip(-1)
        expect(same:find(string.format(L.STAT_CAP_TARGET, mine + 1), 1, true)
            and not foe:find(L.STAT_CAP_TARGET:match("^[^%(]+"), 1, true)
            and none:find(string.format(L.STAT_CAP_TARGET, "??"), 1, true) and none:find(L.ROLL_ASK_SKULL, 1, true),
            "a weapon skill's tooltip doesn't give the target its own rows, or gives a player a creature's: "
            .. flat(same) .. " / " .. flat(foe) .. " / " .. flat(none))
    end
    -- (the Défense card: a target below asked as one above, the same figures wearing their asterisk on
    -- « Application, défense »; its figures written short, no « ,0 »)
    do
        local low = with("DEFENSE", mine - 2)
        local at = low:find(below, 1, true)
        local avoided = at and low:match(esc(L.STAT_TIER_AVOID) .. "[^\n]*", at)
        -- (a figure that comes to a whole, 5 % missed, 8 % dodged, 7.02 % parried: « 20 % », where « 20,0 % » had
        -- stood beside « 19,2 % »)
        local dodge, parry, block, skill = GetDodgeChance, GetParryChance, GetBlockChance, UnitDefenseSkill
        GetDodgeChance, GetParryChance, GetBlockChance = function()
            return 8
        end, function()
            return 7.02
        end, function()
            return 0
        end
        UnitDefenseSkill = function()
            return mine * 5, 0
        end
        F.Fire("SKILL_LINES_CHANGED")
        F.Fire("UNIT_STATS", "player")
        F.RunTimers()
        local round = card("DEFENSE")
        GetDodgeChance, GetParryChance, GetBlockChance, UnitDefenseSkill = dodge, parry, block, skill
        F.Fire("SKILL_LINES_CHANGED")
        F.Fire("UNIT_STATS", "player")
        F.RunTimers()
        expect(avoided and avoided:find(ns.Stats.UNKNOWN, 1, true)
            and round:find(row(L.STAT_TIER_AVOID, ns.Format.Percent(0.2)) .. "\n", 1, true),
            "the Défense card doesn't ask what a target below avoids, or writes a figure with a decimal that says "
            .. "nothing: " .. flat(low) .. " / " .. flat(round))
    end
    -- (a resistance against a caster below the character, the target's rows: the levels' part its rule's two
    -- figures, 10 points or 16 for two levels, both, asked; one figure against the four, none of them below)
    do
        local fire = with("FIRE", mine - 2)
        local _, _, effective = UnitResistance("player", 2)
        local function share(points)
            return P(math.floor(75 * (effective + points) / ((mine - 2) * 5) * 10 + 0.5) / 10)
        end
        local at = fire:find(below, 1, true)
        -- (the four levels' rows, before the target's: one figure each, no « ou »)
        local four, either = at and fire:sub(1, at) or "", L.STAT_CAP_EITHER:match("%%s(.-)%%s")
        expect(at and fire:find(row(L.STAT_TIER_RESISTED, string.format(L.STAT_CAP_EITHER, share(10), share(16)))
                .. asked, at, true)
            and not four:find(esc(L.STAT_TIER_RESISTED) .. "[^\n]*" .. esc(either)),
            "a resistance against a caster below doesn't say the levels' two figures: " .. flat(fire))
    end
    -- (a line's numeral goes by the four levels alone: the target's rows not worked out for it)
    F.target = mine - 2
    local forNumeral, forCard = {}, {}
    for _, s in ipairs(ns.Stats.LIST) do
        if s.key == "MELEE_HIT" or s.key == "EXPERTISE" or s.key == "MELEE_CRIT" or s.key == "DEFENSE" then
            forNumeral[#forNumeral + 1] = s.caps(true).target and s.key or nil
            forCard[#forCard + 1] = s.caps().target and s.key or nil
        end
    end
    F.target = nil
    expect(#forNumeral == 0 and #forCard == 4, "the target's rows are worked out for a line's numeral, or not for its "
        .. "card: " .. table.concat(forNumeral, ", ") .. " / " .. table.concat(forCard, ", "))
    -- (a roll's questions its own: the thresholds' sums, read with no list of them, had left theirs in the rolls'
    -- shared empty table, which every roll for an enemy with no questions of its own then took, the lines' among them)
    local t = ns.Rolls.Weapon("white", { level = mine, skill = mine * 5, hit = 0, crit = 5 }, { level = mine, above = 0 })
    expect(#t.asks == 0, "a roll takes the questions of the thresholds read before it: " .. table.concat(t.asks, ", "))
end

-- a roll as it is shown (Ikar 2026-12-01, of « 40,4 + 40 × 0,65 + 4,7 × 2 » under « 75,7 % », a sum that came to
-- 75,8, and of shares that came to 100,1: "yes"): its shares to a tenth that come to 100, the later outcome taking
-- what the rounding leaves among equals (40.35 and 4.65: « 40,3 » and « 4,7 »); its rating worked out of them; its
-- sum, each figure and factor as its line writes it, coming to that rating: a bar's, a spell's with its level's
-- resistance, an enemy's with the armour's cut. The line's figure the first bar's.
do
    local Rolls, Tried = ns.Rolls, ns.StatsShared.Tried
    local function worth(sum)
        local text = sum:gsub("×", "*"):gsub(",", "."):gsub("[^%d%.%+%*%(%) ]", "")
        return (loadstring or load)("return " .. text)()
    end
    local function whole(kind, t)
        local total = 0
        for _, key in ipairs(Rolls.ORDERS[kind]) do
            total = total + t[key]
        end
        return math.abs(total - 100) < 1e-6
    end
    local foes = Rolls.Foes(23)
    local short = { level = 23, skill = 105, hit = 3, expertise = 0, crit = 6.25,
        glancing = function() return 40 end, glancingPenalty = function() return 34.7 end }
    local white = Rolls.Shown("white", Rolls.Weapon("white", short, foes[1]))
    local spell = Rolls.Shown("spell", Rolls.Spell({ level = 23, hit = 4.5, crit = 1.5 }, foes[2]))
    local taken = Rolls.Shown("taken", Rolls.Taken({ level = 23, defense = 143, dodge = 5.12, parry = 5.04,
        block = 5.44, shield = true, armorCut = function() return 36.27 end }, foes[4]))
    local sums = { Tried.RatingSum("white", white), Tried.RatingSum("spell", spell), Tried.RatingSum("taken", taken) }
    expect(math.abs(white.hit - 40.3) < 1e-6 and math.abs(white.crit - 4.7) < 1e-6 and whole("white", white)
        and whole("spell", spell) and whole("taken", taken)
        and math.abs(worth(sums[1]) - white.damage) < 1e-6 and math.abs(worth(sums[2]) - spell.damage) < 1e-6
        and math.abs(worth(sums[3]) - taken.damage) < 1e-6
        -- (a glancing blow's factor as its line writes it, « 65,3 % des dégâts »: three places)
        and sums[1]:find(" × " .. ns.Format.Decimal(0.653, 3), 1, true),
        "a roll shown: its shares don't come to 100, or its sum doesn't come to its rating: " .. table.concat(sums, " / ")
        .. " / " .. table.concat({ white.hit, white.crit, white.damage, spell.damage, taken.damage }, " "))
    -- (a line's figure its roll's as shown: 2.34 % missed, 41.335 % plain and 4.325 % crits come to 2,4, 41,3 and
    -- 4,3, and to 75,9 %, where the roll as it is comes to 75,985)
    local odd = { level = 23, skill = 105, hit = 3.66, expertise = 0, crit = 5.925,
        glancing = function() return 40 end, glancingPenalty = function() return 35 end }
    local rating = Tried.RollRating({ kind = "white", me = function() return odd end,
        roll = function(me, foe, into) return Rolls.Weapon("white", me, foe, into) end })
    expect(math.abs(rating - 75.9) < 1e-6, "a line's figure isn't its roll's as it is shown: " .. tostring(rating))
    -- (the card's own: each bar's sum its rating, its hover's shares 100; the line's figure the first bar's)
    local s = ns.StatsShared.STAT_BY_KEY.MELEE_ROLL
    F.target = UnitLevel("player") + 2
    local bars, off = s.bars(), nil
    for i, r in ipairs(bars and bars.rows or {}) do
        if not whole("white", r.t) or math.abs(worth(Tried.RatingSum("white", r.t)) - r.t.damage) > 1e-6 then
            off = off or i
        end
    end
    -- (and on the target, the kind's own asterisk where its row has none: at the character's level, nothing asked)
    F.target = UnitLevel("player")
    bars = s.bars()
    local tiles = s.gives()
    F.target = nil
    local line = ns.Stats.Plain and ns.Stats.Plain(s.value()) or s.value()
    expect(bars and #bars.rows == 5 and not off and line == ns.Format.PercentOf(bars.rows[1].t.damage, 1)
        and #tiles == 2 and bars.rows[5].ask == nil and tiles[2].figure:find(ns.Stats.UNKNOWN, 1, true),
        "a card's bars: a sum doesn't come to its rating (row " .. tostring(off) .. "), the line isn't the first "
        .. "bar's, or the target's effect isn't asked: " .. tostring(line) .. " / " .. tostring(tiles[2]
            and tiles[2].figure))
    -- (a player target as an average player of its level and class, never the character's own figures: Ikar
    -- 2026-12-02, of a row with none, "in pvp either we both can crit, or neither can"; of one given the character's,
    -- "and never copy my stats to a target. If unknown, use estimated averages". Its shield its own, none unless the
    -- game shows one: of a hunter's row, a polearm in her hands, "why do I see blocked on targets with no shield ?",
    -- then "the default shoudl be no shield, not copy me")
    local function pvpRow(class, items)
        F.target, F.targetPlayer, F.targetClassFile, F.targetItems = UnitLevel("player") + 2, true, class, items
        local card = s.bars()
        F.target, F.targetPlayer, F.targetClassFile, F.targetItems = nil, nil, nil, nil
        return card and card.rows[5] and card.rows[5].foe.player and card.rows[5].t or {}
    end
    local hunter, mage = pvpRow("HUNTER"), pvpRow("MAGE")
    expect((hunter.dodge or 0) > 0 and (hunter.crit or 0) > 0 and (hunter.parry or 0) > 0 and mage.parry == 0
        and mage.dodge == hunter.dodge,
        "a player target isn't an average player of its class: it dodges, its class parries or doesn't: "
        .. tostring(hunter.dodge) .. " " .. tostring(hunter.parry) .. " / " .. tostring(mage.parry))
    -- (never the character's: its own dodge, parry and block raised change nothing of the row)
    do
        local dodgeOf, parryOf, blockOf = GetDodgeChance, GetParryChance, GetBlockChance
        GetDodgeChance = function()
            return (dodgeOf() or 0) + 20
        end
        GetParryChance, GetBlockChance = function()
            return 30
        end, function()
            return 30
        end
        local raised = pvpRow("HUNTER", { [17] = 1017 })
        GetDodgeChance, GetParryChance, GetBlockChance = dodgeOf, parryOf, blockOf
        local plain = pvpRow("HUNTER", { [17] = 1017 })
        expect(raised.dodge == hunter.dodge and raised.parry == hunter.parry and raised.block == plain.block
            and (plain.block or 0) > 0,
            "a player target takes the character's own dodge, parry or block: " .. tostring(raised.dodge) .. " "
            .. tostring(raised.parry) .. " " .. tostring(raised.block) .. " / " .. tostring(plain.block))
    end
    local untold, none, other, shield = pvpRow("WARRIOR").block, pvpRow("WARRIOR", { [16] = 2000, [5] = 2001 }).block,
        pvpRow("WARRIOR", { [16] = 2000, [17] = 2002 }).block, pvpRow("WARRIOR", { [17] = 1017 }).block
    expect(ns.Stats.HasShield() and untold == 0,
        "a player target whose gear the game doesn't tell blocks with the character's own shield: " .. tostring(untold))
    expect(none == 0 and other == 0, "a player target with no shield, or something else in its off hand, blocks nothing: "
        .. tostring(none) .. " / " .. tostring(other))
    expect((shield or 0) > 0, "a player target the game shows a shield on blocks nothing: " .. tostring(shield))
    -- (its off hand's number alone told, no link: a shield all the same)
    F.targetLinksUntold = true
    local byNumber = pvpRow("WARRIOR", { [17] = 1017 }).block
    F.targetLinksUntold = nil
    expect(byNumber == shield, "a shield told by its item's number alone isn't seen: " .. tostring(byNumber))
    -- (the target's row marked by the game's crosshair, the font having no ◎: an empty box in Ikar's screenshot of
    -- 2026-12-02, "use the crosshair"; its drawn part alone, as tall as the row less two, on the numerals' left edge
    -- and the row's middle: "too small and off center" in a line of text)
    F.target = UnitLevel("player") + 2
    ns.Hub.Object("KaLiHUD_Attr_MELEE_ROLL").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_MELEE_ROLL") or UIParent,
        "LeftButton")
    F.RunTimers()
    local card, box = ns.StatCard.PinnedFrame("MELEE_ROLL"), false
    for i = 1, card and card.used or 0 do
        box = box or tostring(card.texts[i]:GetText() or ""):find("◎", 1, true) ~= nil
    end
    local mark = card and card.TargetMark
    local markShown, markHeight = mark and mark:IsShown(), mark and mark:GetHeight()
    ns.StatCard.Unpin()
    F.RunTimers()
    -- (no target, no mark: drawn again without it)
    F.target = nil
    ns.Hub.Object("KaLiHUD_Attr_MELEE_ROLL").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_MELEE_ROLL") or UIParent,
        "LeftButton")
    F.RunTimers()
    local after = ns.StatCard.PinnedFrame("MELEE_ROLL")
    local gone = not (after and after.TargetMark and after.TargetMark:IsShown())
    ns.StatCard.Unpin()
    F.RunTimers()
    expect(card and markShown and markHeight == 14 and not box and gone,
        "the target's row has no crosshair, one of the wrong size, a mark the game's font lacks, or one left without "
        .. "a target: " .. tostring(markHeight))
end

-- the words of 2026-12-01 (Ikar: "they don't explain how the formula is done", "wil la player understand why the hell
-- do we have a 0.97 here, and 50% there"; of the panels: "All the details, but doesn't mean unreadable either. The
-- probleme is clarity, not extend."). The sword 15 points short of an enemy of the character's level's defence, 100
-- against 115:
-- - a question's panel opens on its sum with the figures of the row asking it, then says the rest as it did: the
--   parry of an enemy of the character's level, 14 % (5 % and 0.6 % for each of the 15 points), and of one above,
--   17 % (20 points, 120), two panels of one title; the hit that may be worth 1 % less past 10 points; what an
--   enemy one level above takes off the dodge, the parry and the block, 0.2 % each (0.04 % for each of the 5 points
--   of its weapon skill past the defence's most);
-- - a bar's asterisk stacks its row's questions, each its title, its sum, then the rest: the crit's among them,
--   3.9 %, that of a skill at its most (6.9 %) less 0.2 % for each of the 15 points;
-- - a source worked out of a skill says its sum in words, « 15 points sous 115, à 0,04 % le point » (« × 0,04 % »
--   after the « 115 » read as their product, and one point was « 1 points »: the review of that day);
-- - a sum's figures are those of the lines above it, to the same tenth;
-- - a parry's sum against a skill past its most says it is counted to that most (the sword's 125: « 115 » had stood
--   for « votre compétence d'arme » under a line saying 125); a raid boss's parry with a skill short opens on its
--   sum too (23 % or 25.5 %: 14 or 16.5 and 0.6 % for each of the 15 points short); the level's resistance on its
--   two figures; the hit that may count for nothing said as a part of the hit.
do
    local Tried, Card = ns.StatsShared.Tried, ns.StatCard
    local function P(v)
        return v == math.floor(v) and ns.Format.Percent(v / 100) or ns.Format.PercentOf(v, 1)
    end
    local sword = F.skills[2]
    local rank, modifier = sword.rank, sword.modifier
    do
        -- (the sword at 125, past its most: one level above, 5.5 % by the 5 points of its defence past 115)
        local level, foe = UnitLevel("player"), { level = UnitLevel("player") + 1, above = 1 }
        local capped = Tried.Lead("PARRY_NEAR", level, 125, foe)
        local dampened = Tried.Lead("LEVEL_RESIST", level, nil, foe)
        expect(capped == string.format(L.ROLL_LEAD_PARRY_GENTLE, P(5.5), "5", "120", "115") .. " "
                .. string.format(L.ROLL_LEAD_PARRY_CAPPED, "125", "115")
            and Tried.Lead("PARRY_NEAR", level, 110, foe) == string.format(L.ROLL_LEAD_PARRY_GENTLE, P(6), "10", "120",
                "110")
            and dampened == string.format(L.ROLL_LEAD_LEVEL_RESIST, P(3.3), P(5.2), "5", "8", "115")
            and Tried.Lead("LEVEL_RESIST", level, nil, { level = level, above = 0 }) == nil,
            "a parry's sum doesn't say a skill past its most is counted to it, or the level's resistance has no sum: "
            .. tostring(capped) .. " / " .. tostring(dampened))
    end
    sword.rank, sword.modifier = 100, 0
    F.Fire("SKILL_LINES_CHANGED")
    F.RunTimers()
    local function pinned(key)
        Card.Unpin()
        F.RunTimers()
        local name = "KaLiHUD_Attr_" .. key
        ns.Hub.Object(name).OnClick(ns.HubButtons.Get(name) or UIParent, "LeftButton")
        F.RunTimers()
        return Card.PinnedFrame(key), table.concat((Card.PinnedLines(nil, key)), "\n")
    end
    -- (the texts of the card's questions of one title, in the order asked)
    local function asked(f, title)
        local found = {}
        for _, q in ipairs(f and f.questions or {}) do
            if q.why == title then
                found[#found + 1] = q.more or ""
            end
        end
        return found
    end
    local bossParry = asked(pinned("EXPERTISE"), L.STAT_WHY_BOSS_PARRY)[1]
    expect(bossParry == string.format(L.ROLL_LEAD_BOSS_PARRY, P(23), P(25.5), "15", "100", "115") .. "\n"
        .. L.STAT_WHY_BOSS_PARRY_MORE, "a raid boss's parry with a skill short doesn't open on its sum: "
        .. tostring(bossParry):sub(1, 200))
    local parries = asked(pinned("EXPERTISE"), L.ROLL_ASK_PARRY_NEAR)
    local own = string.format(L.ROLL_LEAD_PARRY_STEEP, P(14), "15", "115", "100")
    local above = string.format(L.ROLL_LEAD_PARRY_STEEP, P(17), "20", "120", "100")
    expect(#parries == 3 and parries[1] == own .. "\n" .. L.ROLL_ASK_PARRY_NEAR_MORE
        and parries[2] == above .. "\n" .. L.ROLL_ASK_PARRY_NEAR_MORE,
        "a threshold's question doesn't open on its sum with its level's figures, or two levels share one panel: "
        .. #parries .. " / " .. tostring(parries[1]):sub(1, 200) .. " / " .. tostring(parries[2]):sub(1, 200))
    local ignored = asked(pinned("MELEE_HIT"), L.STAT_WHY_HIT_IGNORED)
    local avoided = asked(pinned("DEFENSE"), L.STAT_WHY_AVOID_LEVEL)
    expect(ignored[1] == string.format(L.ROLL_LEAD_HIT_IGNORED, "115", "15", "100", P(1)) .. "\n"
            .. L.STAT_WHY_HIT_IGNORED_MORE
        and avoided[1] == string.format(L.ROLL_LEAD_AVOID_LESS, P(0.2), "5", "120", "115") .. "\n"
            .. L.STAT_WHY_AVOID_LEVEL_MORE,
        "the hit's or the defence's question doesn't open on its sum: " .. tostring(ignored[1]):sub(1, 200) .. " / "
        .. tostring(avoided[1]):sub(1, 200))
    local bars, blows = pinned("MELEE_ROLL")
    local row = asked(bars, string.format(L.ROLL_ASKS_ROW, string.format(L.STAT_TIER_LEVEL, 23)))[1] or ""
    local gold = function(title)
        return ns.Infos.Color(title, "ffffd100")
    end
    expect(row:find(gold(L.STAT_WHY_HIT_IGNORED) .. "\n" .. string.format(L.ROLL_LEAD_HIT_IGNORED, "115", "15", "100",
            P(1)) .. "\n" .. L.STAT_WHY_HIT_IGNORED_MORE, 1, true)
        and row:find(gold(L.ROLL_ASK_PARRY_NEAR) .. "\n" .. own .. "\n" .. L.ROLL_ASK_PARRY_NEAR_MORE, 1, true)
        and row:find(gold(L.ROLL_ASK_CRIT_ABOVE) .. "\n" .. string.format(L.ROLL_LEAD_CRIT, P(3.9), P(6.9), "15", "115",
            "100") .. "\n" .. L.ROLL_ASK_CRIT_ABOVE_MORE, 1, true),
        "a bar's asterisk doesn't stack its row's questions, each its title, its sum with the row's figures, then the "
        .. "rest: " .. row:sub(1, 900))
    -- (a source worked out of a skill: its sum in words, the points short of the level's most by 0.04 %)
    local each = ns.Format.PercentOf(0.04, 2)
    local function points(n)
        return string.format(L.STAT_POINTS, n)
    end
    expect(blows:find(string.format(L.STAT_PART_BELOW, string.format(L.STAT_SKILL_PART, "Épées"), points("15"), "115",
            each), 1, true)
        and ns.Stats.PartSum("Défense", 143, 115) == string.format(L.STAT_PART_ABOVE, "Défense", points("28"), "115",
            each)
        -- (one point: its own word, « 1 point »)
        and ns.Stats.PartSum("Défense", 116, 115) == string.format(L.STAT_PART_ABOVE, "Défense", L.STAT_POINT, "115",
            each)
        and L.STAT_POINT ~= points("1") and L.STAT_PART_BELOW ~= L.STAT_PART_ABOVE,
        "a source worked out of a skill doesn't say its sum in words: " .. flat(blows):sub(1, 500) .. " / "
        .. ns.Stats.PartSum("Défense", 143, 115))
    -- (a sum's figures the lines' own: 3.65 and 29.85, each to the tenth its line writes, « 3,7 », « 29,9 »)
    local sum = Tried.RatingSum("white", { hit = 29.85, glance = 40, glanceCut = 35, crit = 3.65 })
    expect(sum == ns.Format.Decimal(29.9, 1) .. " + 40 × " .. ns.Format.Decimal(0.65, 2) .. " + "
        .. ns.Format.Decimal(3.7, 1) .. " × 2", "a sum's figures aren't its lines': " .. sum)
    sword.rank, sword.modifier = rank, modifier
    F.Fire("SKILL_LINES_CHANGED")
    Card.Unpin()
    F.RunTimers()
end

-- one school's penetration, named with its school
F.spellNames[25766] = "Pénétration du feu"
F.auras.HELPFUL[1] = { name = "Pénétration du feu", spellId = 25766, points = { -30 }, auraInstanceID = 52 }
F.Fire("UNIT_AURA", "player")
local spells = card("SPELLPENETRATION")
F.auras.HELPFUL[1] = nil
F.Fire("UNIT_AURA", "player")
expect(spells:find("Pénétration du feu (" .. ns.G("DAMAGE_SCHOOL3", "Fire") .. ")", 1, true),
    "a source of one school alone isn't named with its school: " .. flat(spells))

-- a value nothing changes: its skill all the same, and a set's next pieces
local unitDefense = UnitDefenseSkill
UnitDefenseSkill = function()
    return 140, 0
end
local defense = card("DEFENSE")
expect(defense:find(ns.G("SKILL_LEVEL", "Skill Level") .. "\n140", 1, true),
    "a value nothing changes doesn't show what it stands on: " .. flat(defense))
ns.ITEM_SETS[999] = "2:7427;4:7427;6:7427"
for _, id in ipairs({ 1001, 1003, 1007 }) do
    F.items[id] = { class = 4, subclass = 4, set = 999 }
end
F.setNames[999] = "Armure d'essai"
-- (pieces of a set worn in their place, as the game says it)
F.Fire("PLAYER_EQUIPMENT_CHANGED")
defense = card("DEFENSE")
expect(defense:find(string.format(ns.G("ITEM_SET_NAME", "%s (%d/%d)"), "Armure d'essai", 3, 4) .. "\n+3", 1, true),
    "a set's next pieces aren't said for a value nothing changes: " .. flat(defense))
UnitDefenseSkill = unitDefense
expect(errors() == 0, "the cards' rows err: " .. select(2, errors()))
