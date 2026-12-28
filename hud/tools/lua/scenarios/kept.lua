-- What the character is, kept from one reading to the next (UI/Hub/Infos/Stats/Changes.lua's Tried.world; the profile
-- of 2026-11-27: each of the sheet's events read its gear, its links, its auras and the sources of every line again,
-- 160 KB, most of them changing none of it; Ikar: "Don't let the garbage collector make you careless"), let go on the
-- events that change it, each the game's own: an aura come, renewed stronger or gone (UNIT_AURA's updateInfo), a
-- talent learnt, a stance taken, a level gained, a quiver put in a bag, an enchantment on a worn item, an item's info
-- arrived; the lines follow each. An event that changes nothing reads no source again (Stats.readings) and works no
-- numeral out (Stats.numerals), nor a stance that changes no hand's skill line.
local F = FakeWoW
local L = ns.L
login()
local Stats = ns.Stats
local STAT = {}
for _, s in ipairs(Stats.LIST) do
    STAT[s.key] = s
end
local function object(key)
    return ns.Hub.Object("KaLiHUD_Attr_" .. key)
end
local function text(key)
    return tostring(object(key).text)
end
local function fire(event, ...)
    F.Fire(event, ...)
    F.RunTimers()
end
-- what `fn` read again: the readings of sources and the numerals worked out while it ran
local function counted(fn)
    local readings, numerals = Stats.readings, Stats.numerals
    fn()
    return Stats.readings - readings, Stats.numerals - numerals
end
-- the names of a value's sources, one a line
local function rows(key)
    local names = {}
    for _, e in ipairs(Stats.SourcesOf(STAT[key], true) or {}) do
        names[#names + 1] = tostring(e.name)
    end
    return table.concat(names, "\n")
end
-- a line's numeral, in gold after its figure; its figure without it
local function numeralOf(line)
    return line:match("|cffffd100(%a+)|r$")
end
local function figureOf(line)
    return (line:gsub(" |cffffd100%a+|r$", ""))
end
fire("UNIT_ATTACK_POWER", "player")

-- one of the sheet's events that changes nothing: nothing read again, no numeral worked out
local quietReadings, quietNumerals = counted(function()
    fire("UNIT_ATTACK_POWER", "player")
end)
expect(quietReadings == 0 and quietNumerals == 0,
    "an event that changes nothing reads sources again or works a numeral out: " .. quietReadings .. " readings, "
    .. quietNumerals .. " numerals")

-- an aura come (the game's updateInfo names it), renewed as it was (nothing read again), renewed stronger, gone
ns.EFFECTS[990001] = "1,1;15:8:0:0:20"
local thorns = { name = "Épines", spellId = 990001, icon = 1, applications = 0, points = { 20 }, auraInstanceID = 8801 }
local function thornsLine(points)
    return object("THORNS").label .. " " .. ns.Format.Number(points)
end
local none = text("THORNS")
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = thorns
fire("UNIT_AURA", "player", { isFullUpdate = false, addedAuras = { thorns } })
local came = text("THORNS")
local renewedReadings = counted(function()
    fire("UNIT_AURA", "player", { isFullUpdate = false, updatedAuraInstanceIDs = { 8801 } })
end)
thorns.points = { 30 }
fire("UNIT_AURA", "player", { isFullUpdate = false, updatedAuraInstanceIDs = { 8801 } })
local stronger = text("THORNS")
table.remove(F.auras.HELPFUL)
fire("UNIT_AURA", "player", { isFullUpdate = false, removedAuraInstanceIDs = { 8801 } })
local gone = text("THORNS")
expect(came == thornsLine(20), "an aura come, as the game says it, isn't followed: " .. came)
expect(renewedReadings == 0, "an aura renewed as it was reads sources again: " .. renewedReadings)
expect(stronger == thornsLine(30), "an aura renewed stronger, as the game says it, isn't followed: " .. stronger)
expect(gone == none, "an aura gone, as the game says it, isn't followed: " .. gone)
-- the game hiding the update, as it does when a fight starts, before PLAYER_REGEN_DISABLED (a player's error of
-- 2026-12-06: its hidden isFullUpdate tested): the update can't be read, so the auras are read anew. The offline Lua
-- can't fail a test of a hidden value, as the game does: a hidden id stands in, which the game refuses as a table's
-- key, and the handler would keep as one.
thorns.points = { 40 }
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = thorns
local errorsBefore, hiddenBefore = errors(), ns.HiddenCounts().UNIT_AURA or 0
F.Fire("UNIT_AURA", "player", { isFullUpdate = false, updatedAuraInstanceIDs = { F.Secret("number") } })
local keptHidden = rawget(ns.StatsShared.Tried.updated, F.Secret("number")) ~= nil
expect(ns.HiddenCounts().UNIT_AURA == hiddenBefore + 1, "an aura update the game hid isn't counted for the report")
F.RunTimers()
local hiddenUpdate = text("THORNS")
expect(not keptHidden, "an aura id the game hid is kept as a table's key, an error in game")
table.remove(F.auras.HELPFUL)
fire("UNIT_AURA", "player", { isFullUpdate = false, removedAuraInstanceIDs = { 8801 } })
expect(hiddenUpdate == thornsLine(40) and errors() == errorsBefore,
    "an aura update the game hid isn't read as one that can't be: " .. hiddenUpdate)
-- an aura the game hides, before one it doesn't: the game refuses it to an addon that asks for it, an error (Ikar's
-- error log of 2026-12-07, "Auras cannot be accessed when secret while tainted"); it's passed over, the next one read
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Cachée", spellId = 990002, icon = 1, secret = true }
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = thorns
fire("UNIT_AURA", "player", { isFullUpdate = true })
local pastHidden = text("THORNS")
table.remove(F.auras.HELPFUL)
table.remove(F.auras.HELPFUL)
fire("UNIT_AURA", "player", { isFullUpdate = true })
expect(pastHidden == thornsLine(40) and errors() == errorsBefore,
    "an aura the game hides isn't passed over, the one after it read: " .. pastHidden .. ", "
    .. (errors() - errorsBefore) .. " errors")
-- the game saying every index is hidden, past the last too: the list ends after a run of them, not at 255 (the review
-- of 2026-12-07)
do
    local Tried = ns.StatsShared.Tried
    local asked, was = 0, C_Secrets.ShouldUnitAuraIndexBeSecret
    C_Secrets.ShouldUnitAuraIndexBeSecret = function()
        asked = asked + 1
        return true
    end
    for _ in Tried.PlayerAuras, "HELPFUL", 0 do
    end
    C_Secrets.ShouldUnitAuraIndexBeSecret = was
    expect(asked == Tried.HIDDEN_RUN, "the game saying every aura is hidden, each read asks " .. asked .. " of them")
end

-- a talent learnt, then a stance it asks for taken and left (Data/Effects.lua's EFFECT_NEEDS « f: »): the threat
-- follows each; the stance changes no hand's skill line, no numeral worked out
local threat = text("THREAT")
ns.EFFECTS[990002] = "1,1;10:127:0:0:-30"
F.talents[#F.talents + 1] = { spell = 990002, rank = 1, ranks = 1 }
fire("CHARACTER_POINTS_CHANGED")
local learned = text("THREAT")
F.talents[#F.talents] = nil
fire("CHARACTER_POINTS_CHANGED")
expect(learned ~= threat and text("THREAT") == threat, "a talent learnt or unlearnt isn't followed: " .. threat
    .. " / " .. learned .. " / " .. text("THREAT"))
ns.EFFECTS[990003], ns.EFFECT_NEEDS[990003] = "1,1;10:127:0:0:20", "f:2:0"
F.talents[#F.talents + 1] = { spell = 990003, rank = 1, ranks = 1 }
fire("CHARACTER_POINTS_CHANGED")
local outside = text("THREAT")
F.form = 2
local _, stanceNumerals = counted(function()
    fire("UPDATE_SHAPESHIFT_FORM")
end)
local inside = text("THREAT")
F.form = nil
fire("UPDATE_SHAPESHIFT_FORM")
local left = text("THREAT")
F.talents[#F.talents] = nil
ns.EFFECTS[990003], ns.EFFECT_NEEDS[990003] = nil, nil
fire("CHARACTER_POINTS_CHANGED")
expect(inside ~= outside and left == outside, "a stance taken or left isn't followed: " .. outside .. " / "
    .. inside .. " / " .. left)
expect(stanceNumerals == 0, "a stance that changes no hand's skill line works numerals out: " .. stanceNumerals)

-- a level gained: the lines' thresholds stand on it, a numeral worked out again where its figure stays (a fire
-- resistance of 117: « I » against an enemy of level 23, 115; none at 24, 120)
local fireResistance = F.resistances[2]
F.resistances[2] = { 102, 102, 117, 15 }
fire("UNIT_RESISTANCES", "player")
local at23 = text("FIRE")
local unitLevel = UnitLevel
UnitLevel = function(unit)
    if unit == "target" then
        return unitLevel(unit)
    end
    return 24
end
fire("PLAYER_LEVEL_UP", 24)
local at24 = text("FIRE")
UnitLevel = unitLevel
fire("PLAYER_LEVEL_UP", 23)
F.resistances[2] = fireResistance
fire("UNIT_RESISTANCES", "player")
expect(numeralOf(at23) == "I" and figureOf(at24) == figureOf(at23) and numeralOf(at24) == nil,
    "a level gained isn't followed on a numeral whose figure stays: " .. at23 .. " / " .. at24)

-- a skill risen: a profession's works no numeral out (mining); the main hand's sword skill, its thresholds again
local function skill(id)
    for _, s in ipairs(F.skills) do
        if s.skillID == id then
            return s
        end
    end
end
local swords, mining = skill(43), skill(186)
fire("SKILL_LINES_CHANGED")
mining.rank = mining.rank + 1
local _, professionNumerals = counted(function()
    fire("SKILL_LINES_CHANGED")
end)
swords.rank = swords.rank + 1
local _, weaponNumerals = counted(function()
    fire("SKILL_LINES_CHANGED")
end)
swords.rank, mining.rank = swords.rank - 1, mining.rank - 1
fire("SKILL_LINES_CHANGED")
expect(professionNumerals == 0 and weaponNumerals > 0, "a skill risen isn't followed on the numerals, or a "
    .. "profession's works them out: " .. professionNumerals .. " / " .. weaponNumerals)

-- the hit's line the melee's alone, the spells' their own since 2026-11-30 (Ikar: "if they are separate, separate
-- them"): its figure and its numeral the melee's (5 %, « I »), the spells' hit rising past it changing neither
local hitModifier, spellModifier = GetHitModifier, GetSpellHitModifier
GetHitModifier, GetSpellHitModifier = function()
    return 4
end, function()
    return 3.9999
end
fire("COMBAT_RATING_UPDATE")
local melee = text("MELEE_HIT")
GetSpellHitModifier = function()
    return 9
end
fire("COMBAT_RATING_UPDATE")
local spells = text("MELEE_HIT")
GetHitModifier, GetSpellHitModifier = hitModifier, spellModifier
fire("COMBAT_RATING_UPDATE")
expect(melee == spells and numeralOf(melee) == "III",
    "the hit's numeral isn't the kind's it shows, its figure the same: " .. melee .. " / " .. spells)

-- a bag's event, no quiver then nor now: nothing read again
local bagReadings = counted(function()
    fire("BAG_UPDATE", 1)
end)
expect(bagReadings == 0, "a bag's event, no quiver then nor now, reads sources again: " .. bagReadings)
-- a quiver put in a bag's slot (the Light Quiver, +10 % of ranged haste with a bow), the bag's event alone: the ranged
-- weapon's haste names it; taken out, no more
local rangedHaste = GetRangedHaste
GetRangedHaste = function()
    return 10, 0
end
F.items[2101] = { class = 11, subclass = 2, equip = "INVTYPE_BAG" }
local noQuiver = rows("RANGED_HASTE")
F.itemIDs[31] = 2101
fire("BAG_UPDATE", 1)
local quiver = rows("RANGED_HASTE")
F.itemIDs[31] = nil
fire("BAG_UPDATE", 1)
local outOfIt = rows("RANGED_HASTE")
GetRangedHaste, F.items[2101] = rangedHaste, nil
expect(not noQuiver:find("Objet 31", 1, true) and quiver:find("Objet 31", 1, true)
    and not outOfIt:find("Objet 31", 1, true),
    "a quiver put in a bag or taken out, the bag's event alone, isn't followed: " .. quiver)

-- an enchantment put on a worn item, its link changed, the inventory's event alone: the strength names it
local function found(pattern)
    for spell, effects in pairs(ns.ENCHANTS) do
        if effects:find(pattern) then
            return spell
        end
    end
end
local plain = rows("STRENGTH")
F.enchants[9] = found("^STRENGTH:%d+$")
fire("UNIT_INVENTORY_CHANGED", "player")
local enchanted = rows("STRENGTH")
F.enchants[9] = nil
fire("UNIT_INVENTORY_CHANGED", "player")
local word = L.STAT_ENCHANT:match("^(.-)%%s") or L.STAT_ENCHANT
expect(not plain:find(word, 1, true) and enchanted:find(word, 1, true)
    and not rows("STRENGTH"):find(word, 1, true),
    "an enchantment put on a worn item or taken off, the inventory's event alone, isn't followed: " .. enchanted)

-- what the game says of an item arrived (its set, unknown till then): the set's bonus named
ns.ITEM_SETS[997] = "2:7427;4:7427;6:7427"
F.setNames[997] = "Tenue d'essai"
local unsetDefense = rows("DEFENSE")
for _, id in ipairs({ 1001, 1003, 1007 }) do
    F.items[id] = { class = 4, subclass = 4, set = 997 }
end
fire("GET_ITEM_INFO_RECEIVED", 1001, true)
local setDefense = rows("DEFENSE")
for _, id in ipairs({ 1001, 1003, 1007 }) do
    F.items[id] = nil
end
ns.ITEM_SETS[997], F.setNames[997] = nil, nil
fire("GET_ITEM_INFO_RECEIVED", 1001, true)
expect(not unsetDefense:find("Tenue d'essai", 1, true) and setDefense:find("Tenue d'essai", 1, true),
    "an item's info arrived isn't followed: " .. setDefense)

-- what the game says of an item not worn arrived (it sends one for every item any addon asks about), and the spells'
-- event with no passive changed: nothing read again; a passive learnt, the spells' event alone: read again
-- (what the last one let go read first)
fire("UNIT_ATTACK_POWER", "player")
local otherReadings = counted(function()
    fire("GET_ITEM_INFO_RECEIVED", 5555, true)
    fire("UNIT_ATTACK_POWER", "player")
end)
expect(otherReadings == 0, "an item's info arrived, an item not worn, reads sources again: " .. otherReadings)
local spellsReadings = counted(function()
    fire("SPELLS_CHANGED")
    fire("UNIT_ATTACK_POWER", "player")
end)
expect(spellsReadings == 0, "the spells' event, no passive changed, reads sources again: " .. spellsReadings)
local passive
for _, spell in ipairs(ns.PASSIVES) do
    passive = passive or (not F.known[spell] and spell) or nil
end
F.known[passive] = true
local learntReadings = counted(function()
    fire("SPELLS_CHANGED")
    fire("UNIT_ATTACK_POWER", "player")
end)
F.known[passive] = nil
fire("SPELLS_CHANGED")
expect(learntReadings > 0, "a passive learnt, the spells' event alone, isn't read: " .. learntReadings .. " readings")

-- the health's regeneration from a share of the most health (Cannibalize's 7 % every 2 s, 20578): its gains kept from
-- one event to the next (Tried.gains), read again once the most health changes with no aura's event; a debuff's the
-- same as a buff's, what heals heals (2026-12-17; the debuffs had been left out, here too, by no rule of the game's)
do
    local most, maxHealth = 1000, UnitHealthMax
    UnitHealthMax = function()
        return most
    end
    F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Cannibalisme", spellId = 20578, icon = 1, applications = 0,
        auraInstanceID = 8901 }
    fire("UNIT_AURA", "player")
    local before = text("HEALTH_REGEN")
    most = 2000
    fire("UNIT_MAXHEALTH", "player")
    local after = text("HEALTH_REGEN")
    F.auras.HARMFUL[#F.auras.HARMFUL + 1] = { name = "Cannibalisme", spellId = 20578, icon = 1, applications = 0,
        auraInstanceID = 8902 }
    fire("UNIT_AURA", "player")
    local debuffed = text("HEALTH_REGEN")
    F.auras.HELPFUL[#F.auras.HELPFUL], F.auras.HARMFUL[#F.auras.HARMFUL] = nil, nil
    UnitHealthMax = maxHealth
    fire("UNIT_AURA", "player")
    expect(before:find(ns.Format.Number(175) .. " (" .. ns.Format.Number(175) .. ")", 1, true)
        and after:find(ns.Format.Number(350) .. " (" .. ns.Format.Number(350) .. ")", 1, true)
        and debuffed:find(ns.Format.Number(700) .. " (" .. ns.Format.Number(700) .. ")", 1, true),
        "the health's regeneration from a share of the most health doesn't follow it, or leaves a debuff out: " .. before
        .. " / " .. after .. " / " .. debuffed)
end
-- a weapon's oil put on or worn off, its event alone (the buff frame's own, WEAPON_ENCHANT_CHANGED): the lines read
-- again at once (they waited for the next of the sheet's events)
F.weaponEnchants[0] = { { hasEnchant = true, enchantType = Enum.ItemEnchantType.Temporary,
    enchantID = found("^STAMINA:%d+$"), timeLeft = 600000, charges = 0 } }
local oiled = counted(function()
    fire("WEAPON_ENCHANT_CHANGED")
end)
F.weaponEnchants[0] = nil
local unoiled = counted(function()
    fire("WEAPON_ENCHANT_CHANGED")
end)
expect(oiled > 0 and unoiled > 0, "a weapon's oil put on or worn off, its event alone, isn't read until the next of the "
    .. "sheet's events: " .. oiled .. " / " .. unoiled .. " readings")
expect(errors() == 0, "what is kept errs: " .. select(2, errors()))
