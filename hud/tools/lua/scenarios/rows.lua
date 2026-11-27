-- What the stat cards' rows say in cases the smoke's session no longer meets (found 2026-11-25, when every
-- deliberate break was run against its link: each had passed for caught while the smoke's state had moved on).
-- - The hit chance's « Effets », each kind's: melee, ranged, spells (UI/Hub/Infos/Stats.lua's GIVES.HITCHANCE).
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
    -- what its weapon skill does (Ikar 2026-11-27: "How weapon skills affect damage ? Unclear."): said, then the game's
    -- own sentences against an enemy of the character's level, its glancing blows with them
    local skilled = columnsOf("MAINHAND_DAMAGE")
    expect(skilled:find(L.STAT_SKILL_DAMAGE, 1, true) and skilled:find(ns.G("WEAPON_SKILL_DETAIL_SAME_LEVEL_HEADER"), 1, true)
        and skilled:find("coups déviés", 1, true), "a weapon's card doesn't say what its skill does to its blows: "
        .. flat(skilled))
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
    expect(chance == ns.Format.PercentOf(5, 1), "the block's chance isn't to a tenth as the dodge's: " .. tostring(chance))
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

-- the hit chance's effects, each kind's
local hit = card("HITCHANCE")
local effects = hit:find("\n" .. L.STAT_EFFECTS .. "\n", 1, true)
local gives = effects and hit:sub(effects) or ""
expect(effects and gives:find(ns.G("MELEE", "Melee"), 1, true) and gives:find(ns.G("RANGED", "Ranged"), 1, true)
    and gives:find(ns.G("SPELLS", "Spells"), 1, true),
    "the hit chance's card doesn't say what each kind's hit gives: " .. flat(hit))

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
