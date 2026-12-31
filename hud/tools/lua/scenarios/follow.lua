-- Every line of the attributes' folder follows what is under the pointer (Ikar 2026-11-26: "Everything should follow,
-- every, single, line. Not a single exception. Under no cisrcumstances"): for each, something that changes it, and
-- the line says what it would be, in the blue; at the end, a line none of them turned blue fails, a new line too.
-- The hands' figures checked (UI/Hub/Infos/Stats/Weapons.lua's Tried.Hand), and the health's regeneration by the
-- spirit's two rates (Tried.HealthFromSpirit).
local F = FakeWoW
login()
local BLUE = "|c" .. ns.Stats.WOULD_HEX
local function object(key)
    return ns.Hub.Object("KaLiHUD_Attr_" .. key)
end
-- (its figure alone: the arrow after it, which way, checked apart below; `raw` with it)
local function raw(key)
    return tostring(object(key).text)
end
local function text(key)
    return (raw(key):gsub(" |A:UI%-HUD%-ActionBar%-Page%a+Arrow%-Up:[^|]*|a", ""):gsub(" |cffffd100±|r", ""))
end
local function link(id, name)
    return "|cffffffff|Hitem:" .. id .. ":::::::::60:::::|h[Objet " .. name .. "]|h|r"
end
local function hover(id, name)
    F.Hover("Item", { id = id, hyperlink = link(id, name) })
    F.RunTimers()
end
local function gone()
    F.RunScript(GameTooltip, "OnHide")
    F.RunTimers()
end
-- (the health's regeneration standing and in a fight, and the spirit's share of it, three quarters standing, as the
-- game gives them: the fake's own has none)
GetHealthRegen = function()
    return 1.625, 0.5
end
GetHealthRegenFromSpirit = function()
    return 1.5
end
ns.StatCard.Unpin()
ns.Folders.SetOpen(ns.Folders.ByRole("stats"), true)
F.RunTimers()
-- each line said in the blue so far
local followed = {}
local function seen()
    for _, s in ipairs(ns.Stats.LIST) do
        if object(s.key) and text(s.key):find(BLUE, 1, true) then
            followed[s.key] = true
        end
    end
end
-- the card of `key` kept open, an item hovered (by its link where given): what it says, and whether its sources were
-- drawn wider for what would be beside
local function pinned(key, id, name, hyperlink)
    local card = "KaLiHUD_Attr_" .. key
    ns.Hub.Object(card).OnClick(ns.HubButtons.Get(card) or UIParent, "LeftButton")
    F.RunTimers()
    if hyperlink then
        F.Hover("Item", { id = id, hyperlink = hyperlink })
        F.RunTimers()
    else
        hover(id, name)
    end
    local shown = table.concat((ns.StatCard.PinnedLines(nil, key)), "\n")
    local frame = ns.StatCard.PinnedFrame(key)
    local wide = frame and frame.wide
    gone()
    ns.StatCard.Unpin()
    F.RunTimers()
    return shown, wide
end

-- a chest of everything an item can carry
F.items[3001] = { class = 4, subclass = 4, equip = "INVTYPE_CHEST" }
F.itemStats[61] = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_AGILITY_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 10,
    ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 10, ITEM_MOD_HEALTH_SHORT = 50, ITEM_MOD_MANA_SHORT = 50,
    ITEM_MOD_ATTACK_POWER_SHORT = 20, ITEM_MOD_RANGED_ATTACK_POWER_SHORT = 20, ITEM_MOD_HIT_RATING_SHORT = 10,
    ITEM_MOD_CRIT_RATING_SHORT = 10, ITEM_MOD_HASTE_RATING_SHORT = 10, ITEM_MOD_EXPERTISE_RATING_SHORT = 10,
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 10, ITEM_MOD_DODGE_RATING_SHORT = 10, ITEM_MOD_PARRY_RATING_SHORT = 10,
    ITEM_MOD_BLOCK_RATING_SHORT = 10, ITEM_MOD_BLOCK_VALUE_SHORT = 10, ITEM_MOD_HEALTH_REGEN_SHORT = 5,
    ITEM_MOD_MANA_REGENERATION_SHORT = 5, ITEM_MOD_SPELL_POWER_SHORT = 10, ITEM_MOD_SPELL_HEALING_DONE_SHORT = 10,
    ITEM_MOD_SPELL_PENETRATION_SHORT = 10, RESISTANCE0_NAME = 100, RESISTANCE2_NAME = 10, RESISTANCE3_NAME = 10,
    RESISTANCE4_NAME = 10, RESISTANCE5_NAME = 10, RESISTANCE6_NAME = 10 }
hover(3001, 61)
seen()
local spirited, struck, blocking = text("HEALTH_REGEN"), text("MAINHAND_DAMAGE"), text("BLOCK")
gone()
expect(struck:find(BLUE, 1, true), "the main hand doesn't follow the attack power the chest raises: " .. struck)
-- (the block's chance it would have to a tenth, as the one it has: Ikar's screenshot of 2026-11-27, « Blocage 5 % »)
local wouldBlock = blocking:match(BLUE:gsub("%p", "%%%0") .. "([^|]+)|r")
expect(wouldBlock and wouldBlock:find(ns.L.DECIMAL, 1, true), "the block's chance the chest would give isn't to a "
    .. "tenth: " .. blocking)
expect(spirited:find(BLUE, 1, true) and not spirited:find(ns.Stats.UNKNOWN, 1, true),
    "the health's regeneration doesn't follow the chest's spirit, or asks: " .. spirited)

-- a mage's spells, every school at once (a warrior casts none: no line of theirs), 1 % of spell hit (the fake's 4.5 %
-- would leave them at the 1 % no hit takes, which nothing moves): the chest's hit, what they land in the blue
do
    local unitClass, spellHit = UnitClass, GetSpellHitModifier
    UnitClass = function()
        return "Mage", "MAGE", 8
    end
    GetSpellHitModifier = function()
        return 0
    end
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.RunTimers()
    hover(3001, 61)
    seen()
    local spells = object("SPELL_ROLL") and text("SPELL_ROLL") or ""
    gone()
    UnitClass, GetSpellHitModifier = unitClass, spellHit
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.RunTimers()
    expect(spells:find(BLUE, 1, true), "a mage's spells don't follow the chest's hit: " .. spells)
end

-- a helm of 30 spirit, the health's regeneration's card kept open: its spirit's row standing at 70 points of it, the
-- game's 1.5 a second at 40 a rate of 0.0375 a point up to 50, a warrior's half a point past; its total seated by the
-- whole spirit's share (standing three quarters of it), the game's figures cut to a whole first
F.items[3006] = { class = 4, subclass = 4, equip = "INVTYPE_HEAD" }
F.itemStats[66] = { ITEM_MOD_SPIRIT_SHORT = 30 }
local lifted = 1.5 / 40 * 50 + 20 / 2 - 1.5
local function standing(more)
    return math.floor((1.5 + more) * 0.75 * 5 + 1e-6)
end
ns.Hub.Object("KaLiHUD_Attr_HEALTH_REGEN").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_HEALTH_REGEN") or UIParent,
    "LeftButton")
F.RunTimers()
hover(3006, 66)
local regenCard = table.concat((ns.StatCard.PinnedLines(nil, "HEALTH_REGEN")), "\n")
gone()
ns.StatCard.Unpin()
F.RunTimers()
local seatNow = math.floor(1.625 * 5 + 1.5 * 5 * 0.25 + 1e-6)
local seated = math.floor(seatNow + standing(lifted) - standing(0) + lifted * 5 * 0.25 + 1e-6)
expect(seated > seatNow and regenCard:find(ns.Stats.Became(standing(0), standing(lifted)), 1, true)
    and regenCard:find(ns.Stats.Became(seatNow, seated), 1, true),
    "the health's regeneration's card doesn't follow a helm's spirit: " .. regenCard)

-- the hands (UI/Hub/Infos/Stats/Weapons.lua's Tried.Hand): the sword worn, 30 - 45 at 2,60, its hits the game's with
-- the attack power's 289 (a point a second for 14 a hit); one of 50 - 80 at 2,80 tried in its place
local power = 289 * 2.6 / 14
F.itemLines[16] = { { "Dégâts\194\160: 30 - 45", "Vitesse 2,60" } }
local unitDamage, attackSpeed, rangedDamage = UnitDamage, UnitAttackSpeed, UnitRangedDamage
UnitDamage = function()
    return 30 + power, 45 + power, 0, 0, 0, 0, 1
end
F.items[3002] = { class = 2, subclass = 7, equip = "INVTYPE_WEAPON" }
F.linkLines[link(3002, 62)] = { { "Dégâts\194\160: 50 - 80", "Vitesse 2,80" } }
hover(3002, 62)
local sword = text("MAINHAND_DAMAGE")
seen()
gone()
local tried = 289 * 2.8 / 14
expect(sword == object("MAINHAND_DAMAGE").label .. " " .. BLUE .. math.floor(50 + tried) .. "-"
    .. math.ceil(80 + tried) .. "|r", "the main hand doesn't say what a sword tried would hit for: " .. sword)
-- its card kept open: its head what the line says, its speed and its damage a second as they would be
ns.Hub.Object("KaLiHUD_Attr_MAINHAND_DAMAGE").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_MAINHAND_DAMAGE") or UIParent,
    "LeftButton")
F.RunTimers()
hover(3002, 62)
local shown = table.concat((ns.StatCard.PinnedLines(nil, "MAINHAND_DAMAGE")), "\n")
gone()
ns.StatCard.Unpin()
F.RunTimers()
local Format = ns.Format
expect(shown:find(BLUE .. math.floor(50 + tried) .. "-" .. math.ceil(80 + tried) .. "|r", 1, true)
    and shown:find(ns.Stats.Became(Format.Decimal(2.6, 2), Format.Decimal(2.8, 2)), 1, true)
    and shown:find(ns.Stats.Became(Format.Decimal((75 + 2 * power) / 2 / 2.6, 1),
        Format.Decimal((130 + 2 * tried) / 2 / 2.8, 1)), 1, true)
    -- (its sources too: the weapon's own, what the attack power adds at its speed; Ikar 2026-11-26, "Everything
    -- should follow, every, single, line")
    and shown:find(ns.Stats.Became("30 - 45", "50 - 80"), 1, true)
    and shown:find(ns.Stats.Became("+54", "+58"), 1, true),
    "the main hand's card kept open doesn't say what a sword tried would make of it: " .. shown)
-- (a sword tried that says no damage yet: each of its sources asked, as its line)
F.items[3009] = { class = 2, subclass = 7, equip = "INVTYPE_WEAPON" }
local unread = pinned("MAINHAND_DAMAGE", 3009, 69)
F.items[3009] = nil
expect(unread:find(ns.Stats.Became("30 - 45", ns.Stats.UNKNOWN), 1, true)
    and unread:find(ns.Stats.Became("+54", ns.Stats.UNKNOWN), 1, true),
    "the main hand's card kept open doesn't ask its sources with a sword tried that says no damage: " .. unread)
-- (the sword tried with its enchantment, its damage unread: what else the base would hold asked, a row of its own
-- though none is now)
local enchanted = "|cffffffff|Hitem:3002:1897::::::::60:::::|h[Objet 62]|h|r"
F.linkLines[enchanted] = F.linkLines[link(3002, 62)]
local enchantedCard = pinned("MAINHAND_DAMAGE", 3002, 62, enchanted)
F.linkLines[enchanted] = nil
expect(enchantedCard:find(ns.L.STAT_OTHER .. "\n" .. ns.Stats.Became("0", ns.Stats.UNKNOWN), 1, true),
    "the main hand's card kept open doesn't ask what an enchanted sword tried would add: " .. enchantedCard)
-- (the line's own hover, an item's window left open beside: the value as it is, its sources too)
hover(3002, 62)
local line = "KaLiHUD_Attr_MAINHAND_DAMAGE"
ns.Hub.Object(line).OnEnter(ns.HubButtons.Get(line) or UIParent)
local hovered = table.concat((ns.StatCard.Lines()), "\n")
ns.Hub.Object(line).OnLeave()
gone()
-- (nothing of it said as it would be: its sources, and its « À savoir »'s speed and damage a second, the review of
-- 2026-11-28)
expect(hovered:find("\n30 - 45\n", 1, true) and not hovered:find(ns.Stats.ARROW, 1, true),
    "the main hand's hover says what an item's window would make of it: " .. hovered)
-- worn with an enchantment's 2 more on each hit, in the base the game gives: kept for the sword tried, asked (it may
-- go with the weapon)
UnitDamage = function()
    return 32 + power, 47 + power, 0, 0, 0, 0, 1
end
hover(3002, 62)
local kept = text("MAINHAND_DAMAGE")
gone()
expect(kept == object("MAINHAND_DAMAGE").label .. " " .. BLUE .. math.floor(52 + tried) .. "-" .. math.ceil(82 + tried)
    .. "|r " .. ns.Stats.UNKNOWN, "the main hand doesn't keep, asked, what its base holds beside the weapon: " .. kept)
-- (its card kept open: the guess where it is, what else the base holds asked though it stays, the sword's own not)
local keptCard, wide = pinned("MAINHAND_DAMAGE", 3002, 62)
expect(keptCard:find(ns.L.STAT_OTHER .. "\n+2 " .. ns.Stats.UNKNOWN, 1, true)
    and keptCard:find(ns.Stats.Became("30 - 45", "50 - 80"), 1, true)
    and not keptCard:find(ns.Stats.Became("30 - 45", "50 - 80") .. " " .. ns.Stats.UNKNOWN, 1, true),
    "the main hand's card kept open doesn't ask its guess where it is: " .. keptCard)
-- (its sources' column wider for what would be beside, as every card's)
expect(wide == true, "the main hand's card kept open isn't wider for its sources' arrows")
-- a druid in a form strikes with its paws: a weapon tried changes nothing of its hits
local druid, shapeshift = UnitClass, GetShapeshiftForm
UnitClass = function()
    return "Druidesse", "DRUID", 11
end
GetShapeshiftForm = function()
    return 3
end
hover(3002, 62)
local paws = text("MAINHAND_DAMAGE")
gone()
UnitClass, GetShapeshiftForm = druid, shapeshift
UnitDamage = function()
    return 30 + power, 45 + power, 0, 0, 0, 0, 1
end
expect(not paws:find(BLUE, 1, true), "a druid in a form has a weapon tried change its hits: " .. paws)
-- a first weapon in the off hand, 20 - 30 at 1,80, none there now: no line of the off hand (Ikar 2026-11-26: Main
-- gauche with two weapons alone; no line comes under the pointer), the damage a second of both hands says it, the
-- game's half of its hits asked (its talents unknown)
F.items[3003] = { class = 2, subclass = 15, equip = "INVTYPE_WEAPONOFFHAND" }
F.linkLines[link(3003, 63)] = { { "Dégâts\194\160: 20 - 30", "Vitesse 1,80" } }
hover(3003, 63)
local both = text("MELEE_DPS")
seen()
gone()
local half = 289 * 1.8 / 14
local dps = (75 + 2 * power) / 2 / 2.6 + ((20 + half) / 2 + (30 + half) / 2) / 2 / 1.8
expect(object("OFFHAND_DAMAGE") == nil and both == object("MELEE_DPS").label .. " " .. BLUE
    .. ns.Format.Decimal(dps, 1) .. "|r " .. ns.Stats.UNKNOWN,
    "with no off-hand weapon, a first one there isn't said by the damage a second, asked, or a line of the off hand "
    .. "shows: " .. both)
-- (its card kept open: the off hand's row comes, from 0, its half asked)
local bothCard = pinned("MELEE_DPS", 3003, 63)
expect(bothCard:find(ns.Stats.Became("0", ns.Format.Decimal(12.5 / 1.8, 1)) .. " " .. ns.Stats.UNKNOWN, 1, true),
    "the damage a second's card kept open doesn't say the off hand a first weapon would come to, asked: " .. bothCard)
-- two weapons worn (a dagger in the off hand: its line), a two-handed one tried: the off hand left empty, « Aucune »
local function equipped()
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.RunTimers()
end
F.items[1017] = { class = 2, subclass = 15, equip = "INVTYPE_WEAPONOFFHAND" }
equipped()
UnitAttackSpeed = function()
    return 2.6, 1.8
end
UnitDamage = function()
    return 30 + power, 45 + power, 25, 35, 0, 0, 1
end
F.items[3004] = { class = 2, subclass = 8, equip = "INVTYPE_2HWEAPON" }
F.linkLines[link(3004, 64)] = { { "Dégâts\194\160: 90 - 140", "Vitesse 3,60" } }
hover(3004, 64)
local emptied = text("OFFHAND_DAMAGE")
seen()
gone()
expect(emptied == object("OFFHAND_DAMAGE").label .. " " .. BLUE .. ns.G("NONE", "None") .. "|r",
    "the off hand isn't left empty by a two-handed weapon tried: " .. emptied)
-- (its card kept open: the hand « Aucune », its damage down to 0)
local emptiedCard = pinned("OFFHAND_DAMAGE", 3004, 64)
expect(emptiedCard:find(ns.G("NONE", "None") .. "\n" .. ns.Stats.Became("25 - 35", "0"), 1, true),
    "the off hand's card kept open isn't emptied by a two-handed weapon tried: " .. emptiedCard)
-- a shield tried there: no weapon in it, « Aucune »
F.items[3007] = { class = 4, subclass = 6, equip = "INVTYPE_SHIELD" }
hover(3007, 67)
local shielded = text("OFFHAND_DAMAGE")
gone()
expect(shielded == object("OFFHAND_DAMAGE").label .. " " .. BLUE .. ns.G("NONE", "None") .. "|r",
    "the off hand isn't left empty by a shield tried: " .. shielded)
F.items[1017] = F.SHIELD
equipped()
-- a two-handed weapon worn, its 10 strength, a shield tried: the weapon comes off with it (the game's comparison shows
-- both; Ikar 2026-11-26: "when hovering a shield, does it also take into account the new main weapon ?"), the
-- strength without its 10, the main hand its fists, measured (Forever's 1 - 1 at 2,00: the probe, 2026-11-28)
UnitAttackSpeed = function()
    return 2.6, nil
end
UnitDamage = function()
    return 30 + power, 45 + power, 0, 0, 0, 0, 1
end
F.mainHand.equip, F.itemStats[16] = "INVTYPE_2HWEAPON", { ITEM_MOD_STRENGTH_SHORT = 10 }
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.RunTimers()
hover(3007, 67)
local bare, weaker = text("MAINHAND_DAMAGE"), text("STRENGTH")
-- (the main hand named « Deux mains » with a two-handed weapon, the game's word)
local twoHand = object("MAINHAND_DAMAGE").label
gone()
expect(twoHand == ns.G("INVTYPE_2HWEAPON", "Two-Hand"), "a two-handed weapon's line isn't named so: " .. twoHand)
-- (its card kept open: the fists' own, 1 - 1, and what the power adds at their speed, unasked, Forever's as the probe
-- measured them; the hand named by the fists' own skill, as the card's skill line)
table.insert(F.skills, { skillID = 162, name = "Mains nues", rank = 140, maxRank = 140, cat = 6 })
local fistsCard = pinned("MAINHAND_DAMAGE", 3007, 67)
table.remove(F.skills)
expect(fistsCard:find("Mains nues\n" .. ns.Stats.Became("30 - 45", "1 - 1") .. "\n", 1, true)
    and fistsCard:find(ns.Stats.Became("+54", "+38") .. "\n", 1, true)
    and not fistsCard:find(ns.Stats.UNKNOWN, 1, true),
    "the main hand's card kept open doesn't say the fists a shield tried leaves it as measured: " .. fistsCard)
-- (a one-handed weapon tried in its place: the two-handed one's strength gone with it, the main hand the sword's)
hover(3002, 62)
local swapped, swappedStrength = text("MAINHAND_DAMAGE"), text("STRENGTH")
gone()
-- (paired as the game's comparison pairs them from the bags: the sword with the shield in the off hand, the shield with
-- the sword in the main hand, named by its instance, the shield's 8 stamina on both; the second pairing where the
-- comparison shows it, Shift cycling them, another shield's 5. Ikar 2026-11-26, in game: "hovering a 1h weapon while
-- having a 2h do not update as if there is the shield. And same with the shield")
F.itemStats[67], F.items[3008], F.itemStats[68] = { ITEM_MOD_STAMINA_SHORT = 8, RESISTANCE0_NAME = 642 },
    { class = 4, subclass = 6, equip = "INVTYPE_SHIELD" }, { ITEM_MOD_STAMINA_SHORT = 5 }
F.comparisons[link(3002, 62)] = { method = Enum.TooltipComparisonMethod.WithBagOffHandItem,
    additionalItems = { { hyperlink = link(3007, 67) }, { hyperlink = link(3008, 68) } } }
F.comparisons[link(3007, 67)] = { method = Enum.TooltipComparisonMethod.WithBagMainHandItem,
    additionalItems = { { guid = "Item-3002" } } }
F.guidLinks["Item-3002"] = link(3002, 62)
hover(3002, 62)
local withShield, shieldArmor = text("STAMINA"), text("ARMOR")
gone()
hover(3007, 67)
local withSword, armed, swordArmor = text("STAMINA"), text("MAINHAND_DAMAGE"), text("ARMOR")
gone()
local comparing = TooltipComparisonManager
TooltipComparisonManager = { comparisonItem = { hyperlink = link(3002, 62) }, comparisonIndex = 2 }
hover(3002, 62)
local withSecond = text("STAMINA")
gone()
TooltipComparisonManager = comparing
F.itemStats[67], F.items[3008], F.itemStats[68], F.comparisons, F.guidLinks = nil, nil, nil, {}, {}
local function stamina(more)
    return object("STAMINA").label .. " " .. BLUE .. (select(2, UnitStat("player", 3)) + more) .. "|r"
end
-- (the armour too, as Ikar's screenshot: the shield's 642 counted with the sword hovered, as the game's « +642 Armure »)
local function armour(more)
    return object("ARMOR").label .. " " .. BLUE .. ns.Format.Number(select(2, UnitArmor("player")) + more) .. "|r"
end
expect(withShield == stamina(8) and withSword == stamina(8) and withSecond == stamina(5)
    and shieldArmor == armour(642) and swordArmor == armour(642) and armed == swapped,
    "a weapon or a shield tried over a two-handed one isn't paired as the game's comparison pairs it: " .. withShield
    .. " / " .. shieldArmor .. " / " .. withSword .. " / " .. swordArmor .. " / " .. withSecond .. " / " .. armed)
F.mainHand.equip, F.itemStats[16] = nil, nil
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.RunTimers()
-- a weapon and a shield worn (the shield's 642 armour and 8 stamina), a two-handed weapon tried: it replaces both, the
-- shield's armour and stamina gone with it, on the lines (Ikar 2026-11-26: "if I have the shield and a weapon and hover
-- a 2h, it should replace both"; the card kept open's in the smoke)
F.items[1017], F.itemStats[17] = { class = 4, subclass = 6, equip = "INVTYPE_SHIELD" },
    { RESISTANCE0_NAME = 642, ITEM_MOD_STAMINA_SHORT = 8 }
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.RunTimers()
hover(3004, 64)
local bothArmor, bothStamina = text("ARMOR"), text("STAMINA")
gone()
F.items[1017], F.itemStats[17] = F.SHIELD, nil
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.RunTimers()
expect(bothArmor == armour(-642) and bothStamina == stamina(-8),
    "a two-handed weapon tried over a weapon and a shield keeps the shield: " .. bothArmor .. " / " .. bothStamina)
expect(swapped:find(BLUE, 1, true) and swappedStrength == object("STRENGTH").label .. " " .. BLUE
    .. (select(2, UnitStat("player", 1)) - 10) .. "|r",
    "a one-handed weapon tried over a two-handed one isn't followed: " .. swapped .. " / " .. swappedStrength)
expect(bare:find(BLUE, 1, true) and bare:sub(-#ns.Stats.UNKNOWN) ~= ns.Stats.UNKNOWN
    and weaker == object("STRENGTH").label .. " " .. BLUE .. (select(2, UnitStat("player", 1)) - 10) .. "|r",
    "a shield tried doesn't take the two-handed weapon worn off with it: " .. bare .. " / " .. weaker)
UnitAttackSpeed, UnitDamage = attackSpeed, unitDamage
-- a bow worn, 20 - 30 at 3,00 (its section shows: Distance with a ranged weapon alone), another tried, 15 - 28 at
-- 2,90, the ranged attack power's 53: the ranged line and its damage a second, the same arrows
local wornRanged = 53 * 3 / 14
F.items[1018] = { class = 2, subclass = 2, equip = "INVTYPE_RANGED" }
F.itemLines[18] = { { "Dégâts\194\160: 20 - 30", "Vitesse 3,00" } }
UnitRangedDamage = function()
    return 3, 20 + wornRanged, 30 + wornRanged, 0, 0, 1
end
equipped()
F.items[3005] = { class = 2, subclass = 2, equip = "INVTYPE_RANGED" }
F.linkLines[link(3005, 65)] = { { "Dégâts\194\160: 15 - 28", "Vitesse 2,90" } }
hover(3005, 65)
local bow, bowDps = text("RANGED_DAMAGE"), text("RANGED_DPS")
seen()
gone()
local ranged = 53 * 2.9 / 14
expect(bow == object("RANGED_DAMAGE").label .. " " .. BLUE .. math.floor(15 + ranged) .. " - " .. math.ceil(28 + ranged)
    .. "|r" and bowDps == object("RANGED_DPS").label .. " " .. BLUE
    .. ns.Format.Decimal((43 + 2 * ranged) / 2 / 2.9, 1) .. "|r",
    "the ranged line or its damage a second doesn't say what another bow would hit for: " .. bow .. " / " .. bowDps)
-- the chest's ranged attack power on the bow's section
hover(3001, 61)
seen()
gone()
UnitRangedDamage, F.items[1018], F.itemLines[18] = rangedDamage, nil, nil
equipped()
-- (a line shown once keeps its object: what the folder holds says what shows)
local function inFolder(key)
    for _, e in ipairs(ns.Hub.InFolder(ns.Folders.ByRole("stats"))) do
        if e.name == "KaLiHUD_Attr_" .. key then
            return true
        end
    end
    return false
end
-- (its title kept in the folder, saying it doesn't show: Seeds.Title's `when`, the list's layout leaving it out)
local rangedTitle, rangedId
for _, e in ipairs(ns.Hub.InFolder(ns.Folders.ByRole("stats"))) do
    if e.isSeparator and ns.Separators.Name(e.name) == ns.G("STAT_CATEGORY_RANGED", "Ranged") then
        rangedTitle, rangedId = e.obj, e.name
    end
end
-- (and the open list draws no title there: Folders.Layout leaves it out)
local titleButton = rangedId and ns.HubButtons.Get(rangedId)
expect(not inFolder("RANGED_DAMAGE") and not inFolder("RANGED_DPS") and inFolder("MELEE_DPS")
    and rangedTitle and rangedTitle.available() == false and not (titleButton and titleButton:IsVisible()),
    "without a ranged weapon, its section's lines show, or its title doesn't say it doesn't, or is drawn")
-- (a first bow tried then, whose hits no line shows: the ammunition it would shoot unknown, so an estimate, read of the
-- hand itself)
do
    local Tried = ns.StatsShared.Tried
    local was = Tried.would
    Tried.would = Tried.With({ links = { [18] = link(3005, 65) } })
    local first, _, _, _, _, _, estimate = Tried.Hand(18)
    Tried.would = was
    expect(type(first) == "number" and estimate, "a first bow tried is given its hits as known, its ammunition unasked: "
        .. tostring(first))
end
F.items[1018] = { class = 2, subclass = 2, equip = "INVTYPE_RANGED" }
equipped()

-- what only an effect changes: a consumable each (Data/Effects.lua's ITEM_USES, the game's own items)
local function drunk(id)
    F.items[id] = { class = 0, subclass = 2 }
    F.Hover("Item", { hyperlink = "|cffffffff|Hitem:" .. id .. ":::::::::60:::::|h[Objet 98]|h|r" })
    F.RunTimers()
end
for _, case in ipairs({ { 941, "MOVESPEED" }, { 21670, "ARMORPEN" }, { 19344, "HEALDONE" }, { 211815, "HEALTAKEN" },
    { 4420, "HEALTAKEN" } }) do
    drunk(case[1])
    seen()
    local line = text(case[2])
    gone()
    expect(line:find(BLUE, 1, true), "the line " .. case[2] .. " doesn't follow item " .. case[1] .. ": " .. line)
end

-- the physical damage's own changes on the hands (Tried.Physical; Ikar 2026-11-26: "would degat infliger change weapon
-- DPS ?"): a share of each hit, item 211815's +5 % of all damage, and points on each, item 5206's +1 physical (till
-- 2026-12-15 item 19337, the Black Book, whose +100 % are its user's pet's)
local low, high = UnitDamage("player")
drunk(211815)
seen()
local harder = text("MAINHAND_DAMAGE")
gone()
drunk(5206)
local sharper = text("MAINHAND_DAMAGE")
gone()
expect(harder == object("MAINHAND_DAMAGE").label .. " " .. BLUE .. math.floor(low * 1.05) .. " - "
    .. math.ceil(high * 1.05) .. "|r" and sharper == object("MAINHAND_DAMAGE").label .. " " .. BLUE .. math.floor(low + 1) .. " - "
    .. math.ceil(high + 1) .. "|r", "the main hand doesn't follow the physical damage's share or points tried: "
    .. harder .. " / " .. sharper)

-- a character with mana: the chest's intellect, spirit and mana every 5 s on its mana and its regeneration
local powerType, powerMax, manaRegen = UnitPowerType, UnitPowerMax, GetManaRegen
UnitPowerType = function()
    return 0, "MANA"
end
UnitPowerMax = function(_, kind)
    return (kind == nil or kind == Enum.PowerType.Mana) and 500 or 0
end
GetManaRegen = function()
    return 8.1, 4.85
end
F.Fire("UNIT_AURA", "player")
F.RunTimers()
hover(3001, 61)
seen()
local mana, regen = text("POWER"), text("REGEN")
gone()
UnitPowerType, UnitPowerMax, GetManaRegen = powerType, powerMax, manaRegen
expect(mana:find(BLUE, 1, true) and regen:find(BLUE, 1, true), "a mana user's lines don't follow the chest: " .. mana
    .. " / " .. regen)
-- the gaps (Ikar 2026-11-26: "fix the gaps"), a ring each in the ring's slot: Forever's items' fire damage (its stat
-- 85) on the fire's spell power alone, physical damage (83) on the hands, a resistance to every school (124) on each,
-- a weapon skill (« +5 Épées », the sword worn) on the critical strike
local function ring(id, name, stats)
    F.items[id] = { class = 4, subclass = 0, equip = "INVTYPE_FINGER" }
    F.itemStats[name] = stats
    hover(id, name)
end
ring(3011, 71, { ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = 10 })
local fire, frost = text("SPELLPOWER_FIRE"), text("SPELLPOWER_FROST")
gone()
ring(3012, 72, { ITEM_MOD_PHYSICAL_DAMAGE_DONE_SHORT = 5 })
local hit = text("MAINHAND_DAMAGE")
gone()
ring(3013, 73, { ITEM_MOD_SPELL_RESISTANCE_ALL_SCHOOLS_SHORT = 10 })
local resisted = text("FIRE"):find(BLUE, 1, true) and text("SHADOW"):find(BLUE, 1, true)
gone()
ring(3014, 74, { ITEM_MOD_SWORDS_SHORT = 5 })
local skilled = text("MELEE_CRIT")
gone()
-- (ten points of it by an enchantment's spell, « Sword Specialization »: the same as by the item's own, 0.4 %)
do
    ns.ENCHANTS[999200], ns.EFFECTS[999033] = "s:999033", "1,1;98:43:0:0:10"
    ring(3014, 76, { ITEM_MOD_SWORDS_SHORT = 10 })
    local own = text("MELEE_CRIT")
    gone()
    F.itemStats[76] = {}
    F.Hover("Item", { id = 3014, hyperlink = "|cffffffff|Hitem:3014:999200:::::::60:::::|h[Objet 76]|h|r" })
    F.RunTimers()
    local enchanted = text("MELEE_CRIT")
    gone()
    expect(own:find(BLUE, 1, true) and enchanted == own, "a weapon skill an enchantment gives isn't followed as an item's: "
        .. enchanted .. ", an item's " .. own)
    ns.ENCHANTS[999200], ns.EFFECTS[999033] = nil, nil
end
local mainLow, mainHigh = UnitDamage("player")
expect(fire:find(BLUE, 1, true) and not frost:find(BLUE, 1, true)
    and hit == object("MAINHAND_DAMAGE").label .. " " .. BLUE .. math.floor(mainLow + 5) .. " - "
        .. math.ceil(mainHigh + 5) .. "|r" and resisted and skilled:find(BLUE, 1, true),
    "an item's school damage, physical damage, resistance to every school or weapon skill isn't followed: " .. fire
    .. " / " .. frost .. " / " .. hit .. " / " .. tostring(resisted) .. " / " .. skilled)
-- worn, a ring whose own +30 attack power the game shows as a buff (item 18537's), another tried in its place: the
-- buff goes with it
F.itemIDs[11], F.items[18537] = 18537, { class = 4, subclass = 0, equip = "INVTYPE_FINGER" }
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Puissance", spellId = 1318938, icon = 1, applications = 0,
    auraInstanceID = 9101 }
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.Fire("UNIT_AURA", "player")
F.RunTimers()
ring(3015, 75, {})
local stripped = text("ATTACK_AP")
gone()
F.itemIDs[11], F.auras.HELPFUL[#F.auras.HELPFUL] = nil, nil
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.Fire("UNIT_AURA", "player")
F.RunTimers()
expect(stripped:find(BLUE, 1, true), "a ring tried keeps the worn one's own buff: " .. stripped)
-- (the same of the worn ring's enchantment: 7642, whose spell, « Malédiction des éléments », 30 less of each magic
-- resistance, is an aura; the same enchantment on the ring tried, and it stays)
do
    F.enchants[11] = 7642
    F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Malédiction", spellId = 440892, icon = 1, applications = 0,
        auraInstanceID = 9102 }
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
    ring(3016, 78, {})
    local lifted = text("FIRE")
    gone()
    F.Hover("Item", { id = 3016, hyperlink = "|cffffffff|Hitem:3016:7642:::::::60:::::|h[Objet 78]|h|r" })
    F.RunTimers()
    local marked = text("FIRE")
    gone()
    F.enchants[11], F.auras.HELPFUL[#F.auras.HELPFUL] = nil, nil
    F.Fire("PLAYER_EQUIPMENT_CHANGED")
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
    expect(lifted:find(BLUE, 1, true) and not marked:find(BLUE, 1, true),
        "a ring tried keeps the buff of the worn one's enchantment, or loses its own: " .. lifted .. " / " .. marked)
end
-- a quiver worn in a bag's slot (the Light Quiver, +10 % of ranged haste with a bow), the Quickdraw Quiver tried in its
-- place (+13 %): the haste follows
local rangedHaste = GetRangedHaste
GetRangedHaste = function()
    return 10, 0
end
F.itemIDs[31] = 2101
F.items[2101] = { class = 11, subclass = 2, equip = "INVTYPE_BAG" }
F.items[8217] = { class = 11, subclass = 2, equip = "INVTYPE_BAG" }
F.items[1018] = { class = 2, subclass = 2, equip = "INVTYPE_RANGED" }
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.Fire("UNIT_AURA", "player")
F.RunTimers()
F.Hover("Item", { id = 8217, hyperlink = link(8217, 76) })
F.RunTimers()
local quick = text("RANGED_HASTE")
gone()
-- the bow's card kept open, its speed 3,00 with the 10 %: 3,00 x 110 / 113 with the 13 %
UnitRangedDamage = function()
    return 3, 20, 30, 0, 0, 1
end
ns.Hub.Object("KaLiHUD_Attr_RANGED_DAMAGE").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_RANGED_DAMAGE") or UIParent,
    "LeftButton")
F.RunTimers()
F.Hover("Item", { id = 8217, hyperlink = link(8217, 76) })
F.RunTimers()
local bowCard = table.concat((ns.StatCard.PinnedLines(nil, "RANGED_DAMAGE")), "\n")
gone()
ns.StatCard.Unpin()
F.RunTimers()
UnitRangedDamage = rangedDamage
expect(bowCard:find(ns.Stats.Became(ns.Format.Decimal(3, 2), ns.Format.Decimal(3 * 110 / 113, 2)), 1, true),
    "a quiver tried doesn't change the bow's speed on its card: " .. bowCard)
GetRangedHaste, F.itemIDs[31], F.items[1018] = rangedHaste, nil, nil
F.Fire("PLAYER_EQUIPMENT_CHANGED")
F.Fire("UNIT_AURA", "player")
F.RunTimers()
expect(quick:find(BLUE .. "13", 1, true),
    "a quiver tried in the worn one's place doesn't change the haste: " .. quick)
-- a talent whose armour ignored is a share (Serrated Blades, 280): named, what it comes to not known, asked
F.talents[#F.talents + 1] = { spell = 14171, rank = 0, ranks = 3 }
F.Hover("Spell", { id = 14171 })
F.RunTimers()
local ignored = text("ARMORPEN")
gone()
F.talents[#F.talents] = nil
expect(ignored == object("ARMORPEN").label .. " " .. ns.Stats.UNKNOWN,
    "a talent ignoring a share of the armour isn't asked on the armour penetration: " .. ignored)
-- Elemental Weapons hovered at its first rank of three, Rockbiter on the main hand (Tried.AddShares; Ikar 2026-11-28:
-- "Check talents. Some raise rockbitter values."): the attack power by the second rank's share, 13 % of Rockbiter's
-- 129 at the level's least, 24, 16 where the first's 7 % gave 9: 7 more
do
    F.weaponEnchants[0] = { { hasEnchant = true, enchantType = Enum.ItemEnchantType.Imbue, enchantID = 503 } }
    F.talents[#F.talents + 1] = { spell = 16266, rank = 1, ranks = 3 }
    F.Fire("WEAPON_ENCHANT_CHANGED")
    F.Fire("CHARACTER_POINTS_CHANGED")
    F.RunTimers()
    local base, pos, neg = UnitAttackPower("player")
    F.Hover("Spell", { id = 16266 })
    F.RunTimers()
    local raised = text("ATTACK_AP")
    gone()
    F.weaponEnchants[0], F.talents[#F.talents] = nil, nil
    F.Fire("WEAPON_ENCHANT_CHANGED")
    F.Fire("CHARACTER_POINTS_CHANGED")
    F.RunTimers()
    expect(raised == object("ATTACK_AP").label .. " " .. BLUE .. ns.Format.Number(base + pos + neg + 7) .. "|r",
        "Elemental Weapons' next rank hovered doesn't raise Rockbiter's attack power by its share: " .. raised)
end

-- the panel of 2026-11-26's lines (UI/Hub/Infos/Stats/Shares.lua's), a consumable each made for it: the threat, the
-- thorns, the damage taken's share and points; the stealth and its detection, and the creature types, shown once the
-- character has some (a buff), then followed
local function made(id, effects)
    ns.EFFECTS[900000 + id] = effects
    ns.ITEM_USES[id] = tostring(900000 + id)
end
made(3031, "1,1;10:127:0:0:-30")
made(3032, "1,1;15:8:0:0:20")
made(3033, "2,2;87:127:0:0:-10;14:127:1:1:-5")
for _, case in ipairs({ { 3031, "THREAT" }, { 3032, "THORNS" }, { 3033, "DAMAGETAKEN" } }) do
    drunk(case[1])
    seen()
    local line = text(case[2])
    gone()
    expect(line:find(BLUE, 1, true), "the line " .. case[2] .. " doesn't follow its consumable: " .. line)
end
ns.EFFECTS[900034] = "4,4;154:0:0:0:5;17:0:1:1:5;102:511:2:2:10;180:511:3:3:10"
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Sombre", spellId = 900034, icon = 1, applications = 0,
    auraInstanceID = 9201 }
F.Fire("UNIT_AURA", "player")
F.RunTimers()
local shown = object("STEALTH") and object("STEALTH_DETECT") and object("VS_AP_UNDEAD") and object("VS_AP_BEAST")
made(3035, "4,4;154:0:0:0:10;17:0:1:1:10;102:511:2:2:20;180:511:3:3:20")
drunk(3035)
seen()
local undead = shown and text("VS_AP_UNDEAD")
gone()
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
F.Fire("UNIT_AURA", "player")
F.RunTimers()
expect(shown and undead:find(BLUE, 1, true) and not inFolder("STEALTH") and not inFolder("VS_AP_UNDEAD"),
    "the stealth, its detection or a creature type isn't shown with some, followed, or hidden with none: "
    .. tostring(undead))
-- the item level: the game's average, 60 over sixteen slots; a chest of level 76 tried, 61
local levelOf, average = C_Item.GetDetailedItemLevelInfo, GetAverageItemLevel
C_Item.GetDetailedItemLevelInfo = function(item)
    return tostring(item):find("item:3001:", 1, true) and 76 or 60
end
GetAverageItemLevel = function()
    return 60, 60
end
hover(3001, 61)
seen()
local level = text("ILVL")
gone()
C_Item.GetDetailedItemLevelInfo, GetAverageItemLevel = levelOf, average
expect(level == object("ILVL").label .. " " .. BLUE .. "61|r", "the item level doesn't follow a chest tried: " .. level)

-- what the first checks of the panel left out (Ikar 2026-11-26: "why the tests gaps ?")
local function card(key)
    local name = "KaLiHUD_Attr_" .. key
    ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
    local lines = table.concat((ns.StatCard.Lines(true)), "\n")
    ns.Hub.Object(name).OnLeave()
    return lines
end
local function refresh()
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
end
-- the spells' critical strike by school on their own crit's card, where a talent sets one apart (fire 9 %, the rest
-- 1,5 %); none where all are the same (a class that casts: the fake's warrior has no line of the spells')
F.casts, ns.Stats.Casts = ns.Stats.Casts, function()
    return true
end
equipped()
local critOf = GetSpellCritChance
local same = card("SPELL_CRIT")
GetSpellCritChance = function(school)
    return school == 3 and 9 or 1.5
end
local apart = card("SPELL_CRIT")
GetSpellCritChance, ns.Stats.Casts, F.casts = critOf, F.casts, nil
equipped()
local schools = ns.L.STAT_CRIT_SCHOOLS:match("^(.-)%%s")
expect(not same:find(schools, 1, true) and apart:find(schools, 1, true)
    and apart:find(ns.G("DAMAGE_SCHOOL3", "Fire") .. " " .. ns.Format.PercentOf(9, 1), 1, true),
    "the spells' critical strike by school isn't on the card where one differs, or is where none does: " .. apart)
-- the avoidance without the block: a block chance of 10 % changes nothing of it
local blockOf, evaded = GetBlockChance, text("AVOIDANCE")
GetBlockChance = function()
    return 10
end
refresh()
local blocking = text("AVOIDANCE")
GetBlockChance = blockOf
refresh()
expect(blocking == evaded, "the avoidance counts the block: " .. evaded .. " / " .. blocking)
-- a worn ring's attack power against the undead (Forever's item stat 128): its line shows; a ring of more tried
F.itemStats[11] = { ITEM_MOD_ATTACK_POWER_VS_UNDEAD_SHORT = 30 }
equipped()
local undeadShown = inFolder("VS_AP_UNDEAD") and text("VS_AP_UNDEAD")
local undeadLabel = undeadShown and object("VS_AP_UNDEAD").label
ring(3016, 77, { ITEM_MOD_ATTACK_POWER_VS_UNDEAD_SHORT = 50 })
local undeadTried = text("VS_AP_UNDEAD")
gone()
F.itemStats[11] = nil
equipped()
expect(undeadShown == tostring(undeadLabel) .. " " .. ns.Infos.Color("+30", ns.Infos.GOOD)
    and undeadTried:find(BLUE .. "+50", 1, true) and not inFolder("VS_AP_UNDEAD"),
    "an item's attack power against the undead isn't its line's, followed, or the line stays without it: "
    .. tostring(undeadShown) .. " / " .. tostring(undeadTried))
-- the old key of a creature type, its copies on the bar kept (Ikar 2026-11-30, "fix the 6"): its attack power, or its
-- spells' bonus where it has no attack power, under the creature's name
F.itemStats[11] = { ITEM_MOD_SPELL_DAMAGE_VS_UNDEAD_SHORT = 25 }
equipped()
local spellsOnly = text("VS_UNDEAD")
F.itemStats[11] = nil
equipped()
expect(spellsOnly == ns.L.CREATURE_UNDEAD .. " " .. ns.Infos.Color("+25", ns.Infos.GOOD),
    "the old creature type's copy doesn't show its spells' bonus alone: " .. tostring(spellsOnly))
-- the old key where a build that listed it left it (0.9.2 and 0.9.3), a login with no such bonus since, then a cloak
-- against humanoids: one line of them in the folder, not the old beside the new (Ikar 2026-12-28: "why do I have
-- humanboide buff duplicated ?"); one the player has on the bar stays there
do
    local stats, old, onBar = ns.Folders.ByRole("stats"), "KaLiHUD_Attr_VS_HUMANOID", "KaLiHUD_Attr_VS_BEAST"
    ns.Hub.PlaceAt(old, "folder", 490, stats)
    ns.Hub.PlaceAt(onBar, "left", 900)
    ns.Hub.Changed()
    ns.Seeds.Run()
    F.RunTimers()
    F.itemStats[11] = { ITEM_MOD_ATTACK_POWER_VS_HUMANOID_SHORT = 4, ITEM_MOD_ATTACK_POWER_VS_BEAST_SHORT = 4 }
    equipped()
    local lines = {}
    for _, e in ipairs(ns.Hub.InFolder(stats)) do
        if not e.isSeparator and tostring(e.obj.label) == ns.L.CREATURE_HUMANOID then
            lines[#lines + 1] = e.name
        end
    end
    local bar = ns.Hub.Entry(onBar)
    expect(#lines == 1 and lines[1] == "KaLiHUD_Attr_VS_AP_HUMANOID",
        "a retired line left in the attributes' folder shows beside the one in its place: " .. table.concat(lines, ", "))
    expect(bar and bar.side == "left", "a retired line the player has on the bar is taken off it at a login")
    F.itemStats[11] = nil
    ns.Hub.Forget(old)
    ns.Hub.Forget(onBar)
    ns.Hub.Changed()
    equipped()
end
-- the item level, a two-handed weapon of 76 worn, the off hand empty: counted for both hands (the game's 62 over
-- sixteen slots); a chest of 76 tried, 63
local linkOf, levelOf, average = GetInventoryItemLink, C_Item.GetDetailedItemLevelInfo, GetAverageItemLevel
GetInventoryItemLink = function(unit, slot)
    if slot == 17 then
        return nil
    end
    return linkOf(unit, slot)
end
C_Item.GetDetailedItemLevelInfo = function(item)
    local s = tostring(item)
    return (s:find("item:1016:", 1, true) or s:find("item:3001:", 1, true)) and 76 or 60
end
GetAverageItemLevel = function()
    return 62, 62
end
F.mainHand.equip = "INVTYPE_2HWEAPON"
hover(3001, 61)
local twice = text("ILVL")
gone()
GetInventoryItemLink, C_Item.GetDetailedItemLevelInfo, GetAverageItemLevel = linkOf, levelOf, average
F.mainHand.equip = nil
expect(twice == object("ILVL").label .. " " .. BLUE .. "63|r",
    "the item level doesn't count a two-handed weapon for both hands: " .. twice)
-- the damage taken lowered in green: -10 % and 5 less a blow
ns.EFFECTS[900040] = "2,2;87:127:0:0:-10;14:127:1:1:-5"
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Aguerri", spellId = 900040, icon = 1, applications = 0,
    auraInstanceID = 9301 }
refresh()
local taken = text("DAMAGETAKEN")
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
refresh()
expect(taken == object("DAMAGETAKEN").label .. " " .. ns.Infos.Color(ns.Format.Percent(-0.1), ns.Infos.GOOD) .. " "
    .. ns.Infos.Color("- 5", ns.Infos.GOOD), "the damage taken lowered isn't green: " .. taken)

-- the auction house's refresh, five times a second: its tooltip hidden (SetOwner) and the same item shown again in the
-- same frame; the lines stay as they are (Ikar 2026-11-26, in game: "when I hover an item in the auction house. It
-- cycle back and forth")
hover(3001, 61)
local held = text("STRENGTH")
F.RunScript(GameTooltip, "OnHide")
F.Hover("Item", { id = 3001, hyperlink = link(3001, 61) })
local between = text("STRENGTH")
F.RunTimers()
local settled = text("STRENGTH")
gone()
expect(held:find(BLUE, 1, true) and between == held and settled == held,
    "the same item hidden and shown again in a frame turns the lines back and forth: " .. held .. " / " .. between
    .. " / " .. settled)

-- an item's window opened from a chat link (ItemRefTooltip, its cross shutting it), which the game compares as the
-- pointer's: tried the same while the pointer is on it alone, not while it is merely open (Ikar 2026-11-26: "It should
-- count the same when hovered", then "It should be only when hovered I said")
F.Hover("Item", { id = 3001, hyperlink = link(3001, 61) }, ItemRefTooltip)
F.RunTimers()
local linkOpen = text("STRENGTH")
F.RunScript(ItemRefTooltip, "OnEnter")
F.RunTimers()
local onLink = text("STRENGTH")
F.RunScript(ItemRefTooltip, "OnLeave")
F.RunTimers()
local offLink = text("STRENGTH")
F.RunScript(ItemRefTooltip, "OnEnter")
F.RunScript(ItemRefTooltip, "OnHide")
F.RunTimers()
local linkShut = text("STRENGTH")
-- (shut by its cross under the pointer, opened again from the chat, the pointer elsewhere: not tried)
F.Hover("Item", { id = 3001, hyperlink = link(3001, 61) }, ItemRefTooltip)
F.RunTimers()
local reopened = text("STRENGTH")
F.RunScript(ItemRefTooltip, "OnHide")
F.RunTimers()
expect(not linkOpen:find(BLUE, 1, true) and onLink:find(BLUE, 1, true) and not offLink:find(BLUE, 1, true)
    and not linkShut:find(BLUE, 1, true) and not reopened:find(BLUE, 1, true),
    "an item's window from a link isn't tried while the pointer is on it alone: " .. linkOpen .. " / " .. onLink
    .. " / " .. offLink .. " / " .. linkShut .. " / " .. reopened)

-- every lowering red (Ikar 2026-11-26: "All lowering should be red"): a debuff of 2 % of dodge and 200 armour, both
-- lines red, the armour's green where the game says it's raised (its own sheet never red); as they were once it's gone
local function plain(v)
    return (v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
local dodgeWas, armorWas, dodgeOf, armorOf = text("DODGE"), text("ARMOR"), GetDodgeChance, UnitArmor
ns.EFFECTS[900070] = "2,2;49:0:0:0:-2;22:1:1:1:-200"
F.auras.HARMFUL[#F.auras.HARMFUL + 1] = { name = "Faiblesse", spellId = 900070, icon = 1, applications = 0,
    auraInstanceID = 9601 }
GetDodgeChance = function()
    return 3.1
end
UnitArmor = function()
    return 1200, 1140, 1140, 140
end
refresh()
local dodgeLow, armorLow = text("DODGE"), text("ARMOR")
F.auras.HARMFUL[#F.auras.HARMFUL] = nil
GetDodgeChance, UnitArmor = dodgeOf, armorOf
refresh()
expect(dodgeLow == object("DODGE").label .. " " .. ns.Infos.Color(ns.Format.PercentOf(3.1, 1), ns.Infos.BAD)
    and armorLow == object("ARMOR").label .. " " .. ns.Infos.Color(ns.Format.Number(1140), ns.Infos.BAD)
    and not plain(dodgeWas):find("|", 1, true) and text("DODGE") == dodgeWas and text("ARMOR") == armorWas,
    "a lowered line isn't red, or stays so: " .. dodgeLow .. " / " .. armorLow .. " / " .. text("DODGE"))

-- which way, after the figure (Ikar 2026-11-26: "Show up or down icon, and a third for when the stat is not strictly
-- superior or inferior", "Give the arrows"): the chest's strength up, a green arrow up; with its defence, what of an
-- enemy's blows is taken down (more of them missed), better, a green arrow down (the crit taken's line had been the
-- example: a figure seen in play since 2026-11-30, which no gear changes); a consumable of +10 % of fire and 5 points
-- less, both ways, the yellow ±
hover(3001, 61)
local upStrength, downTaken = raw("STRENGTH"), raw("TAKEN_ROLL")
gone()
-- (of the 30 the game gives: at 0, 5 points less are none)
made(3037, "2,2;79:4:0:0:10;13:4:1:1:-5")
local noneOf = GetSpellBonusDamage
GetSpellBonusDamage = function()
    return 30
end
refresh()
drunk(3037)
local bothFire = raw("SPELLPOWER_FIRE")
gone()
GetSpellBonusDamage = noneOf
refresh()
local function ends(v, tail)
    return tail ~= "" and v:sub(-#tail) == tail
end
expect(ends(upStrength, ns.Stats.Arrow(1)) and ends(downTaken, ns.Stats.Arrow(-1, true))
    and ns.Stats.Arrow(-1, true) ~= ns.Stats.Arrow(-1) and ends(bothFire, ns.Stats.Arrow("mixed")),
    "a line under the pointer doesn't say which way it would go: " .. upStrength .. " / " .. downTaken .. " / "
    .. bothFire)

-- what the review of 2026-11-26 found
-- the traps' detection (17's misc 1: the rogues' Detect Traps, 70) isn't the stealth's
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Détection des pièges", spellId = 2836, icon = 1, applications = 0,
    auraInstanceID = 9401 }
refresh()
local traps = inFolder("STEALTH_DETECT")
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
refresh()
expect(not traps, "the traps' detection shown as the stealth's")
-- a talent learnt that gives stealth (Master of Deception, 5 at its first rank), no aura nor item with it: its line
-- shows once the points change, and goes with it
F.talents[#F.talents + 1] = { spell = 13958, rank = 1, ranks = 3 }
F.Fire("CHARACTER_POINTS_CHANGED")
F.RunTimers()
local learnt = inFolder("STEALTH")
-- (its card saying the game's points, 5 a level: Ikar 2026-11-26, "add a note that 1 level correspond to 5 points")
local stealthCard = learnt and card("STEALTH") or ""
F.talents[#F.talents] = nil
F.Fire("CHARACTER_POINTS_CHANGED")
F.RunTimers()
expect(learnt and not inFolder("STEALTH"), "a talent's stealth doesn't show its line once learnt, or stays once gone")
expect(stealthCard:find(ns.L.STAT_STEALTH_LEVEL, 1, true), "the stealth's card doesn't say 5 points make a level: "
    .. stealthCard)
-- a poison that lowers it by the stealth's own kind of effect, 16 (Ikar 2026-12-30: "toucher de zanzil show nothing in
-- camo stat"): its line shows, its 50 points less named on the card, alone for a character that can't take the stealth
do
    local list = F.auras.HARMFUL
    list[#list + 1] = { name = "Toucher de Zanzil", spellId = 9991, icon = 1, applications = 0, auraInstanceID = 9402,
        isHarmful = true, isFromPlayerOrPlayerPet = false }
    refresh()
    local poisoned = inFolder("STEALTH")
    local lines = poisoned and card("STEALTH") or ""
    list[#list] = nil
    refresh()
    expect(poisoned and lines:find("Toucher de Zanzil", 1, true) and lines:find(ns.StatsShared.number(-50), 1, true),
        "a poison's 50 points of stealth less aren't on the stealth's line and card: " .. lines)
    expect(not inFolder("STEALTH"), "the stealth's line stays once the poison is gone")
end
-- the whole stealth of a character that can take it (Ikar 2026-12-30: "why can't we just show total camo level ?
-- instead of just a -50"): its best rank's points at its level, whether it is on or not, never both; red once
-- something takes some off, green once something adds some; the level it comes to on the card
do
    local BAD, GOOD, number = ns.Infos.BAD, ns.Infos.GOOD, ns.StatsShared.number
    local unitLevel, level = UnitLevel, 23
    UnitLevel = function()
        return level
    end
    local function learn(...)
        F.known[1784], F.known[1785] = ...
        F.Fire("SPELLS_CHANGED")
        F.RunTimers()
    end
    local function said()
        return inFolder("STEALTH") and raw("STEALTH"):gsub("^" .. ns.L.STAT_STEALTH .. " ", "") or "no line"
    end
    local function on(list, aura)
        list[#list + 1] = aura
        aura.icon, aura.applications = 1, 0
        refresh()
        local line, lines = said(), card("STEALTH")
        list[#list] = nil
        refresh()
        return line, lines
    end
    local seen, want = {}, {}
    local function check(what, line, text)
        seen[#seen + 1], want[#want + 1] = what .. ": " .. line, what .. ": " .. text
    end
    learn(true, nil)
    check("the first rank, past its last level", said(), number(95))
    F.spellNames[1785] = "Camouflage"
    learn(true, true)
    check("the second rank", said(), number(115))
    -- (the ability said to be one, with its rank once the game has its text: "what is this camoufflage ?")
    local bare = string.format(ns.L.STAT_ABILITY, "Camouflage")
    local ranked = string.format(ns.L.STAT_ABILITY, "Camouflage (Rang 2)")
    local before = card("STEALTH")
    F.spellRanks[1785] = "Rang 2"
    refresh()
    expect(before:find(bare, 1, true) and card("STEALTH"):find(ranked, 1, true),
        "the stealth's own part isn't said to be the ability, with its rank: " .. before .. card("STEALTH"))
    local whole, kept = card("STEALTH"), table.concat(ns.Stats.ReadState().known, " ")
    local line, lines = on(F.auras.HARMFUL, { name = "Toucher de Zanzil", spellId = 9991, auraInstanceID = 9404,
        isHarmful = true, isFromPlayerOrPlayerPet = false })
    check("poisoned", line, ns.Infos.Color(number(65), BAD))
    local still, hidden = on(F.auras.HELPFUL, { name = "Camouflage", spellId = 1785, auraInstanceID = 9405,
        points = { 0, 115, -40 } })
    check("hidden", still, number(115))
    check("with a bonus", (on(F.auras.HELPFUL, { name = "Camouflage 05", spellId = 1293068, auraInstanceID = 9406 })),
        ns.Infos.Color(number(120), GOOD))
    local function reach(to)
        level = to
        F.Fire("PLAYER_LEVEL_UP", to)
        F.RunTimers()
    end
    reach(24)
    check("a level more", said(), number(120))
    -- (a druid's Feral Instinct, 2 of 3, on Prowl itself: the same total prowling, whose aura holds it, and not; and
    -- its next rank tried, 5 more either way. The review of 2026-12-30)
    learn(nil, nil)
    F.known[5215], F.talents[#F.talents + 1] = true, { spell = 16947, rank = 2, ranks = 3 }
    F.Fire("CHARACTER_POINTS_CHANGED")
    learn(nil, nil)
    local prowl = { name = "Rôder", spellId = 5215, icon = 1, applications = 0, auraInstanceID = 9408,
        points = { 130, -40 } }
    for _, what in ipairs({ "able to prowl", "prowling" }) do
        F.auras.HELPFUL[#F.auras.HELPFUL + 1] = what == "prowling" and prowl or nil
        refresh()
        check(what, said(), ns.Infos.Color(number(130), GOOD))
        local rows = card("STEALTH")
        check(what .. ", its card", tostring(rows:find(number(120), 1, true) ~= nil
            and rows:find("+" .. number(10), 1, true) ~= nil), "true")
        F.Hover("Spell", { id = 16947 })
        F.RunTimers()
        check(what .. ", a rank more", text("STEALTH"):gsub("^.- |", "|"), BLUE .. number(135) .. "|r")
        gone()
    end
    F.auras.HELPFUL[#F.auras.HELPFUL], F.talents[#F.talents], F.known[5215] = nil, nil, nil
    F.Fire("CHARACTER_POINTS_CHANGED")
    learn(nil, nil)
    check("none to take", said(), "no line")
    -- (a night elf's Shadowmeld, known then on: the changes alone, as before; Ikar: "no need for night elves.")
    F.known[20580] = true
    learn(nil, nil)
    check("an elf", said(), "no line")
    F.known[21009] = true
    learn(nil, nil)
    check("an elf's own bonus, Shadowmeld on", (on(F.auras.HELPFUL, { name = "Camouflage dans l'ombre", spellId = 20580,
        auraInstanceID = 9407, points = { 110, 0 } })), ns.Infos.Color("+" .. number(5), GOOD))
    -- (named as the spellbook shows it, icon and all, « Passif » once: 21009 is Quickness' hidden half; a rogue's own
    -- by its class, the game's name of it in no language. Ikar 2026-12-30: "the icon for elfe rapiditer is wrong, also,
    -- why it write rapiditer passif passif ?")
    local texture, passive = C_Spell.GetSpellTexture, " " .. ns.G("PASSIVE_PARENS", "(Passive)")
    C_Spell.GetSpellTexture = function(spell)
        return spell
    end
    F.spellNames[21009], F.spellNames[20582] = "Rapidité (passif)", "Rapidité"
    F.spellNames[21184], F.known[21184] = "Rogue Passive (DND)", true
    F.known[21009] = nil
    learn(nil, nil)
    F.known[21009] = true
    learn(nil, nil)
    local halves = card("STEALTH")
    local threat = card("THREAT")
    C_Spell.GetSpellTexture = texture
    expect(halves:find("|T20582:14:14|t Rapidité" .. passive, 1, true) and not halves:find("(passif)", 1, true),
        "a racial's hidden half isn't named as the spellbook has it: " .. halves)
    expect(threat:find(UnitClass("player") .. passive, 1, true) and not threat:find("DND", 1, true),
        "a class's passive is said by the game's own word for it: " .. threat)
    F.spellNames[21009], F.spellNames[20582], F.spellNames[21184], F.known[21184] = nil, nil, nil, nil
    F.known[20580], F.known[21009] = nil, nil
    learn(nil, nil)
    UnitLevel = unitLevel
    F.Fire("PLAYER_LEVEL_UP", UnitLevel("player"))
    F.RunTimers()
    expect(table.concat(seen, "; ") == table.concat(want, "; "), "the whole stealth: " .. table.concat(seen, "; ")
        .. " in place of " .. table.concat(want, "; "))
    expect(whole:find(string.format(ns.L.STAT_STEALTH_AS, number(115), number(23)), 1, true)
        and whole:find(ranked, 1, true) and hidden:find(ranked, 1, true) and lines:find("Toucher de Zanzil", 1, true)
        and lines:find(number(-50), 1, true)
        and lines:find(string.format(ns.L.STAT_STEALTH_AS, number(65), number(13)), 1, true),
        "the stealth's card doesn't name its ability, what lowers it and the level it comes to: " .. whole .. lines)
    expect(kept:find("1785", 1, true) and not kept:find("1784", 1, true),
        "a kept state doesn't say the stealth the character can take: " .. kept)
end
-- the main hand empty, 20 % of melee haste: a sword tried strikes at its speed so hastened, the game's haste (no worn
-- weapon there to compare its speed with; Ikar 2026-11-26: "Why does it ignore haste ?")
local linkOf16, meleeHaste, lines16 = GetInventoryItemLink, GetMeleeHaste, F.itemLines[16]
GetInventoryItemLink = function(unit, slot)
    if slot == 16 then
        return nil
    end
    return linkOf16(unit, slot)
end
GetMeleeHaste = function()
    return 20
end
F.itemLines[16] = nil
hover(3002, 62)
local hastened = text("MELEE_DPS")
gone()
GetInventoryItemLink, GetMeleeHaste, F.itemLines[16] = linkOf16, meleeHaste, lines16
local swordHit = 289 * 2.8 / 14
expect(hastened == object("MELEE_DPS").label .. " " .. BLUE
    .. ns.Format.Decimal((50 + 80 + 2 * swordHit) / 2 / (2.8 * 100 / 120), 1) .. "|r",
    "a weapon tried in an empty hand ignores the haste: " .. hastened)
-- the threat's card: a school's share apart where one differs (Righteous Fury's kind, +60 % on the holy alone), the
-- line the physical's (Ikar 2026-11-26: "agreed")
ns.EFFECTS[900061] = "1,1;10:2:0:0:60"
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Fureur", spellId = 900061, icon = 1, applications = 0,
    auraInstanceID = 9502 }
refresh()
local holyCard, holyLine = card("THREAT"), text("THREAT")
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
refresh()
local evenCard = card("THREAT")
local bySchool = ns.L.STAT_THREAT_SCHOOLS:match("^(.-)%%s")
expect(holyCard:find(bySchool .. ns.G("DAMAGE_SCHOOL2", "Holy") .. " +", 1, true) and not evenCard:find(bySchool, 1, true)
    and not holyLine:find("60", 1, true),
    "the threat's card doesn't give the holy's share apart, or the line takes it: " .. holyLine .. " / " .. holyCard)
-- in a fight, where the game hides the effects on the character: a spell's line its share as before the fight (+10 %
-- of fire), its points the game's live (25), the question after it (Ikar 2026-11-26: "every single stat change during
-- combat, if it is possible and permitted by blizard", then "agreed")
ns.EFFECTS[900062] = "1,1;79:4:0:0:10"
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Brasier", spellId = 900062, icon = 1, applications = 0,
    auraInstanceID = 9503 }
refresh()
local calmFire = text("SPELLPOWER_FIRE")
local spellOf = GetSpellBonusDamage
F.EnterCombat()
GetSpellBonusDamage = function(school)
    if school == 3 then
        return 25
    end
    return spellOf(school)
end
F.Fire("SPELL_POWER_CHANGED")
F.RunTimers()
local fightFire = text("SPELLPOWER_FIRE")
F.LeaveCombat()
GetSpellBonusDamage = spellOf
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
refresh()
local tenFire = ns.Infos.Color("+" .. ns.Format.Percent(0.1), ns.Infos.GOOD)
expect(calmFire == object("SPELLPOWER_FIRE").label .. " " .. tenFire
    and fightFire == object("SPELLPOWER_FIRE").label .. " " .. tenFire .. " + 25 " .. ns.Stats.UNKNOWN,
    "in a fight, a spell's line doesn't keep its share, asked, beside the game's points: " .. calmFire .. " / "
    .. fightFire)
-- an elixir of no known strength: the lines that work out their own figure ask where they stand on it, as the attack
-- power does (the main hand, the damage a second, a value's change read again from what is kept: Tried.Change)
made(3036, "1,1;29:0:0:0:")
drunk(3036)
local strongPower, strongHand, strongDps = text("ATTACK_AP"), text("MAINHAND_DAMAGE"), text("MELEE_DPS")
gone()
expect(strongPower == object("ATTACK_AP").label .. " " .. ns.Stats.UNKNOWN
    and strongHand == object("MAINHAND_DAMAGE").label .. " " .. ns.Stats.UNKNOWN
    and strongDps == object("MELEE_DPS").label .. " " .. ns.Stats.UNKNOWN,
    "a line working out its own figure doesn't ask where the strength it stands on can't be said: " .. strongPower
    .. " / " .. strongHand .. " / " .. strongDps)
-- (the hand's card kept open: its speed asked too)
ns.Hub.Object("KaLiHUD_Attr_MAINHAND_DAMAGE").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_MAINHAND_DAMAGE") or UIParent,
    "LeftButton")
F.RunTimers()
drunk(3036)
local strongCard = table.concat((ns.StatCard.PinnedLines(nil, "MAINHAND_DAMAGE")), "\n")
gone()
ns.StatCard.Unpin()
F.RunTimers()
expect(strongCard:find(string.format(ns.G("STAT_FORMAT", "%s:"), ns.G("ATTACK_SPEED_SECONDS", "Attack Speed (seconds)"))
    .. " " .. ns.Infos.Color(ns.Format.Decimal(2.6, 2), ns.Stats.WAS_HEX) .. " " .. ns.Stats.ARROW .. " "
    .. ns.Stats.UNKNOWN, 1, true),
    "a hand's card kept open says its speed where the strength it stands on can't be said: " .. strongCard)
-- a worn ring's spell damage against the undead (Forever's item stat 138): its own line, the spells' at the foot of
-- the magical offense's column (Ikar 2026-11-30: "if they are separate, separate them"), the attack power's none; its
-- card titled with its kind, the ring its source (the card had had the attack power's sources alone)
F.itemStats[11] = { ITEM_MOD_SPELL_DAMAGE_VS_UNDEAD_SHORT = 40 }
equipped()
local undeadCard = inFolder("VS_SPELLS_UNDEAD") and not inFolder("VS_AP_UNDEAD") and card("VS_SPELLS_UNDEAD") or ""
F.itemStats[11] = nil
equipped()
expect(undeadCard:find(ns.G("STAT_SPELLPOWER", "Spell Power"), 1, true) and select(2, undeadCard:gsub("%+40", "")) >= 2,
    "a creature type's spell damage isn't on its card: " .. undeadCard)
-- the retired lines in no menu of the bar's, their copies alone left (the « Attributs » of its menu had listed them)
F.RunScript(ns.InfoBar.frame, "OnMouseUp", "RightButton")
expect(F.MenuItem(object("SPELLHEALING").label) == nil and F.MenuItem(object("HEALTAKEN_FLAT").label) == nil,
    "a retired line is listed in the bar's menu")
-- a spell power its sources don't all name (« Autres », the fire's 40): its card seen, kept for the bug report as any
-- card's (UI/Hub/Infos/Stats/StatCheck.lua); kept open, « Autres » stays as it is under the pointer, as on any card
local bonusOf = GetSpellBonusDamage
GetSpellBonusDamage = function(school)
    if school == 3 then
        return 40
    end
    return bonusOf(school)
end
refresh()
KaLiHUDDevDB = KaLiHUDDevDB or {}
KaLiHUDDevDB.statChecks = nil
card("SPELLPOWER_FIRE")
local noted = false
for _, e in ipairs(KaLiHUDDevDB.statChecks and KaLiHUDDevDB.statChecks.cards or {}) do
    noted = noted or e.stat == "SPELLPOWER_FIRE"
end
ns.Hub.Object("KaLiHUD_Attr_SPELLPOWER_FIRE").OnClick(ns.HubButtons.Get("KaLiHUD_Attr_SPELLPOWER_FIRE") or UIParent,
    "LeftButton")
F.RunTimers()
ring(3011, 71, { ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = 10 })
local fireCard = table.concat((ns.StatCard.PinnedLines(nil, "SPELLPOWER_FIRE")), "\n")
gone()
ns.StatCard.Unpin()
F.RunTimers()
GetSpellBonusDamage = bonusOf
refresh()
KaLiHUDDevDB.statChecks = nil
expect(noted, "a spell power's « Autres » isn't kept for the bug report as its card is seen")
expect(fireCard:find(ns.L.STAT_OTHER, 1, true)
    and not fireCard:find(ns.Stats.ARROW .. " " .. ns.Infos.Color("0", ns.Stats.WOULD_HEX), 1, true),
    "a spell power's « Autres » goes under the pointer on its card kept open: " .. fireCard)

-- a wand worn, magic (Ikar 2026-11-28: "Can you add handling of the wand ? Magical ranged category ?", then of its
-- sketch: "Let's go B"): its section among the spells, « Baguette », its damage named by its school with the school's
-- icon, « Distance » and the ranged attack power gone with it; a wand tried says its own damage, the ranged attack
-- power nothing to it (the fake's 53 had added 6 to each shot at 1,80); the chest's ranged attack power, the ring's 5
-- points of physical damage leave its line as it is; another school's wand tried under a share of the damage (maybe
-- the worn one's school's alone), asked
do
    local lines18, ranged, frost, shadow = F.itemLines[18], UnitRangedDamage, DAMAGE_SCHOOL5, DAMAGE_SCHOOL6
    DAMAGE_SCHOOL5, DAMAGE_SCHOOL6 = "Givre", "Ombre"
    -- (its own link: the bow's, the same slot's, says no school)
    F.itemIDs[18], F.items[3018] = 3018, { class = 2, subclass = 19, equip = "INVTYPE_RANGEDRIGHT" }
    F.itemLines[18] = { { "Dégâts (Givre) : 20 - 38", "Vitesse 1,50" } }
    UnitRangedDamage = function()
        return 1.5, 20, 38, 0, 0, 1
    end
    equipped()
    -- (each title shown or not; the folder's order, a title by its name: the wand's lines under theirs, after the
    -- spells' damage)
    local titles, order = {}, {}
    for _, e in ipairs(ns.Hub.InFolder(ns.Folders.ByRole("stats"))) do
        if e.isSeparator then
            titles[ns.Separators.Name(e.name)] = e.obj.available()
            order[#order + 1] = "#" .. tostring(ns.Separators.Name(e.name))
        else
            order[#order + 1] = e.name
        end
    end
    order = " " .. table.concat(order, " ") .. " "
    local wandLine = object("WAND_DAMAGE")
    local label, icon = wandLine and wandLine.label, wandLine and wandLine.icon
    local shown = {}
    for _, key in ipairs({ "WAND_DAMAGE", "WAND_DPS", "RANGED_DAMAGE", "RANGED_DPS", "RANGED_ATTACK_AP" }) do
        if inFolder(key) then
            shown[#shown + 1] = key
        end
    end
    F.items[3017] = { class = 2, subclass = 19, equip = "INVTYPE_RANGEDRIGHT" }
    F.linkLines[link(3017, 78)] = { { "Dégâts (Ombre) : 30 - 50", "Vitesse 1,80" } }
    hover(3017, 78)
    seen()
    local wand = text("WAND_DAMAGE")
    gone()
    -- (the chest's hit rating: the wand's shots, missed less)
    hover(3001, 61)
    local powered = text("WAND_DAMAGE")
    seen()
    gone()
    ring(3012, 72, { ITEM_MOD_PHYSICAL_DAMAGE_DONE_SHORT = 5 })
    local physical = text("WAND_DAMAGE")
    gone()
    UnitRangedDamage = function()
        return 1.5, 25, 47.5, 0, 0, 1.25
    end
    F.Fire("UNIT_RANGEDDAMAGE", "player")
    F.RunTimers()
    hover(3017, 78)
    local shared = text("WAND_DAMAGE")
    gone()
    F.itemIDs[18], F.items[3018], F.itemLines[18], UnitRangedDamage, F.items[3017] = nil, nil, lines18, ranged, nil
    DAMAGE_SCHOOL5, DAMAGE_SCHOOL6 = frost, shadow
    equipped()
    expect(table.concat(shown, " ") == "WAND_DAMAGE WAND_DPS" and titles[ns.L.STAT_WAND] == true
        and order:find(" KaLiHUD_Attr_HEALDONE #" .. ns.L.STAT_WAND .. " KaLiHUD_Attr_WAND_DAMAGE "
            .. "KaLiHUD_Attr_WAND_DPS ", 1, true)
        and titles[ns.G("STAT_CATEGORY_RANGED", "Ranged")] == false
        and label == "Givre" and icon == "Interface\\PaperDollInfoFrame\\SpellSchoolIcon5",
        "a wand worn isn't among the spells, named by its school with its icon, « Distance » gone: " .. tostring(label)
        .. " / " .. tostring(icon) .. " / wand " .. tostring(titles[ns.L.STAT_WAND]) .. ", ranged "
        .. tostring(titles[ns.G("STAT_CATEGORY_RANGED", "Ranged")]) .. " / in the folder: " .. table.concat(shown, " "))
    expect(wand == label .. " " .. BLUE .. "30 - 50|r", "a wand tried takes the ranged attack power: " .. wand)
    expect(not powered:find(BLUE, 1, true) and not physical:find(BLUE, 1, true),
        "a wand worn follows the ranged attack power or the physical damage: " .. powered .. " / " .. physical)
    expect(shared:sub(-#ns.Stats.UNKNOWN) == ns.Stats.UNKNOWN,
        "another school's wand tried under a share of the damage isn't asked: " .. shared)
end

-- No block without a shield (the probe in play, 2026-11-28: none of 806 blows on a shaman without one, the sheet's
-- 5.32 % beside; Ikar: "You can hide blocks when there is no shield."): a held item in the off hand, Block's line out
-- of the folder, the enemy's blows avoided or blocked without the sheet's 5 % of blocks; the shield worn again, its
-- line and its blocks back (the Defense card's table follows no hover: what is worn alone counts)
do
    local blockChance = GetBlockChance
    GetBlockChance = function()
        return 5
    end
    local function avoided()
        local name = "KaLiHUD_Attr_DEFENSE"
        ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
        local lines = table.concat((ns.StatCard.Lines()), "\n")
        ns.Hub.Object(name).OnLeave()
        local at = lines:find(ns.L.STAT_TIER_AVOID, 1, true)
        local figure = at and lines:match("(%d+[,.]?%d*)", at + #ns.L.STAT_TIER_AVOID)
        return figure and tonumber((figure:gsub(",", "."))), lines
    end
    equipped()
    local shielded, withLine = avoided(), inFolder("BLOCK")
    F.items[1017] = { class = 4, subclass = 0, equip = "INVTYPE_HOLDABLE" }
    equipped()
    local bare, bareLines = avoided()
    local withoutLine = inFolder("BLOCK")
    F.items[1017] = F.SHIELD
    equipped()
    local back, again = inFolder("BLOCK"), avoided()
    GetBlockChance = blockChance
    equipped()
    expect(withLine and not withoutLine and back and shielded and bare and again
        and math.abs(shielded - bare - 5) < 0.05 and math.abs(again - shielded) < 0.05,
        "Block isn't hidden without a shield, or the enemy's blows count its blocks without one: line "
        .. tostring(withLine) .. " / " .. tostring(withoutLine) .. " / " .. tostring(back) .. ", avoided "
        .. tostring(shielded) .. " / " .. tostring(bare) .. " / " .. tostring(again) .. " / " .. bareLines)
end

-- the white hits' glancing blows follow a weapon of another skill tried in the main hand: a mace, its skill 80 against
-- the swords' 125 (the game's glancing calls here by the figures the probe read from them in play, 2026-11-30: 10 % and
-- 2 % a point of the enemy's defence over the skill; its cut 4 % a point less 25, 5 % at least)
do
    local chanceOf, penaltyOf = GetGlancingBlowChance, GetGlancingBlowPenalty
    GetGlancingBlowChance = function(skill, defense)
        return math.max(0, math.min(1, 0.1 + 0.02 * (defense - (skill or 125))))
    end
    GetGlancingBlowPenalty = function(skill, defense)
        return math.max(0.05, 0.04 * (defense - (skill or 125)) - 0.25)
    end
    table.insert(F.skills, { skillID = 54, name = "Masses", rank = 80, maxRank = 150, cat = 6 })
    F.Fire("SKILL_LINES_CHANGED")
    F.RunTimers()
    F.items[3099] = { class = 2, subclass = 4, equip = "INVTYPE_WEAPON" }
    F.linkLines[link(3099, 60)] = { { "Dégâts\194\160: 30 - 45", "Vitesse 2,60" } }
    hover(3099, 60)
    local glancing = text("GLANCING")
    seen()
    gone()
    table.remove(F.skills)
    F.Fire("SKILL_LINES_CHANGED")
    GetGlancingBlowChance, GetGlancingBlowPenalty = chanceOf, penaltyOf
    F.RunTimers()
    expect(glancing:find(BLUE, 1, true), "the glancing blows don't follow a weapon of another skill tried: " .. glancing)
end

-- every line, not one left (a retired one, out of the folder, aside; and one that says what was seen in play, which
-- nothing worn changes: the crit taken's)
local left = {}
for _, s in ipairs(ns.Stats.LIST) do
    if not followed[s.key] and not s.retired and not s.seen then
        left[#left + 1] = s.key
    end
end
expect(#left == 0, "lines that follow nothing under the pointer: " .. table.concat(left, " "))
expect(errors() == 0, "the lines that follow err: " .. select(2, errors()))
