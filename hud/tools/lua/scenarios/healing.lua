-- KaLi HUD's healing taken (UI/Hub/Infos/Stats/Base.lua's HealTaken; Ikar 2026-11-24: "add the healing taken"): the
-- effects on the character, a share of each heal (aura 118), the strongest raise and the strongest reduction alone,
-- one multiplying the other, and points on each heal (115), each named on its card; 0 with none. Mortal Strike's
-- -50 %, Tree of Life's +10 % with it (-45 %), a second -50 % not stacking, Amplify Magic's +45.
local F = FakeWoW
login()
local L = ns.L
local function plain(text)
    return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t%s*", ""):gsub("|A.-|a", "?"))
end
local STAT = {}
for _, s in ipairs(ns.Stats.LIST) do
    STAT[s.key] = s
end
local function value(key)
    return plain(STAT[key].value())
end
local function hover(key)
    local name = "KaLiHUD_Attr_" .. key
    ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
    local lines = {}
    for i, line in ipairs((ns.StatCard.Lines(true))) do
        lines[i] = plain(line)
    end
    ns.Hub.Object(name).OnLeave()
    return table.concat(lines, "\n")
end
local function refresh()
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
end
local P = ns.Format.Percent

-- (a « A % + B » line with neither: « 0 », Ikar 2026-11-26)
expect(value("HEALTAKEN") == "0" and value("HEALTAKEN_FLAT") == "0",
    "with nothing on the character, the healing taken isn't 0: " .. value("HEALTAKEN") .. " / " .. value("HEALTAKEN_FLAT"))

F.auras.HARMFUL[1] = { name = "Frappe mortelle", spellId = 12294 }
refresh()
local t = hover("HEALTAKEN")
expect(value("HEALTAKEN") == P(-0.5) and t:find("Frappe mortelle\n" .. P(-0.5), 1, true),
    "Mortal Strike's -50 % isn't the healing taken, or its card doesn't name it: " .. value("HEALTAKEN") .. " / " .. t)

F.auras.HELPFUL[1] = { name = "Arbre de vie", spellId = 439745 }
refresh()
expect(value("HEALTAKEN") == P(-0.45),
    "Mortal Strike's -50 % and Tree of Life's +10 % don't multiply each other: " .. value("HEALTAKEN"))

-- (2026-12-15: two had multiplied each other, -75 %; the servers count the strongest of each way alone) a second
-- reduction of the same -50 % and a weaker one, the raise still with the strongest: -45 %, both named, not stacking
F.auras.HARMFUL[2] = { name = "Malédiction des Mort-bois", spellId = 13583 }
F.auras.HARMFUL[3] = { name = "Blessure légère", spellId = 999118 }
ns.EFFECTS[999118] = "1,1;118:127:0:0:-10"
refresh()
t = hover("HEALTAKEN")
expect(value("HEALTAKEN") == P(-0.45) and t:find("Malédiction des Mort-bois\n" .. L.STAT_NOT_STACKING, 1, true)
    and t:find("Blessure légère\n" .. L.STAT_NOT_STACKING, 1, true)
    and t:find("Frappe mortelle\n" .. P(-0.5), 1, true) and t:find("Arbre de vie\n+" .. P(0.1), 1, true),
    "reductions of the healing taken stack: " .. value("HEALTAKEN") .. " / " .. t)
F.auras.HARMFUL[2], F.auras.HARMFUL[3], ns.EFFECTS[999118] = nil, nil, nil

F.auras.HARMFUL[1], F.auras.HELPFUL[1] = nil, { name = "Amplification de la magie", spellId = 1008 }
refresh()
t = hover("HEALTAKEN_FLAT")
expect(value("HEALTAKEN_FLAT") == "+45" and t:find("Amplification de la magie\n+45", 1, true),
    "Amplify Magic's +45 on each heal isn't the healing taken per heal: " .. value("HEALTAKEN_FLAT") .. " / " .. t)
F.auras.HELPFUL[1] = nil
refresh()
-- its line, off the folder since 2026-11-26, as a copy kept on the bar: it follows what is under the pointer, a potion
-- of that spell
do
    local copy = ns.Hub.NewCopy("KaLiHUD_Attr_HEALTAKEN_FLAT")
    ns.Hub.PlaceAt(copy, "left", 1)
    ns.Hub.Changed()
    F.items[3010], ns.ITEM_USES[3010] = { class = 0, subclass = 1 }, "1008"
    F.RunTimers()
    F.Hover("Item", { id = 3010, hyperlink = "|cffffffff|Hitem:3010:::::::::60:::::|h[Potion]|h|r" })
    F.RunTimers()
    local line = tostring(ns.Hub.Object("KaLiHUD_Attr_HEALTAKEN_FLAT").text)
    expect(line:find("|c" .. ns.Stats.WOULD_HEX .. "+45|r", 1, true), "a copy of the healing taken per heal doesn't follow "
        .. "what is under the pointer: " .. line)
    F.RunScript(GameTooltip, "OnHide")
    F.RunTimers()
    ns.Hub.DeleteCopy(copy)
    F.items[3010], ns.ITEM_USES[3010] = nil, nil
end

-- The healing done (Ikar 2026-11-24: "heal power should count only when it affect all spels. Or the main spells at
-- least"): Purification, +10 % on every shaman's main heal, counts; Improved Renew, Renew's alone, doesn't; Power
-- Infusion's +20 % multiplies with it, +32 %.
expect(value("HEALDONE") == "0", "with nothing, the healing done isn't 0: " .. value("HEALDONE"))
F.talents = { { spell = 16178, rank = 5, ranks = 5 }, { spell = 14908, rank = 3, ranks = 3 } }
F.spellNames[16178], F.spellNames[14908] = "Purification", "Rénovation améliorée"
F.Fire("PLAYER_TALENT_UPDATE")
refresh()
t = hover("HEALDONE")
expect(value("HEALDONE") == "+" .. P(0.1) and t:find("Purification", 1, true) and not t:find("Rénovation", 1, true),
    "Purification isn't the healing done, or a talent of one heal counts: " .. value("HEALDONE") .. " / " .. t)
F.auras.HELPFUL[1] = { name = "Infusion de puissance", spellId = 10060 }
refresh()
expect(value("HEALDONE") == "+" .. P(0.32),
    "Purification's +10 % and Power Infusion's +20 % don't multiply each other: " .. value("HEALDONE"))
F.auras.HELPFUL[1], F.talents = nil, {}
F.Fire("PLAYER_TALENT_UPDATE")
refresh()

-- Each school's damage by a share: a wand's talent (the mage's Wand Specialization, +13 % « with Wands ») isn't the
-- spells', a wand worn (Ikar 2026-12-15: "I see +13% damage to all school spells, why ?"), nor the hunter's for the
-- ranged weapons, a bow worn; Power Infusion's +20 % is, alone; the paladin's two-handed +2 % is the Holy's, its text's,
-- with the weapon, and no other school's.
local SCHOOLS = { "ARCANE", "FIRE", "FROST", "NATURE", "SHADOW", "HOLY" }
local function wear(slot, subclass, talent, rank, ranks, name)
    F.itemIDs[slot], F.items[3100 + slot] = 3100 + slot, { class = 2, subclass = subclass }
    F.talents, F.spellNames[talent] = { { spell = talent, rank = rank, ranks = ranks } }, name
    F.Fire("PLAYER_EQUIPMENT_CHANGED", slot, false)
    F.Fire("PLAYER_TALENT_UPDATE")
    refresh()
end
local function bare(slot)
    F.itemIDs[slot], F.items[3100 + slot], F.talents = nil, nil, {}
    F.Fire("PLAYER_EQUIPMENT_CHANGED", slot, true)
    F.Fire("PLAYER_TALENT_UPDATE")
    refresh()
end
local without = {}
for _, school in ipairs(SCHOOLS) do
    without[school] = value("SPELLPOWER_" .. school)
end
for _, w in ipairs({ { 19, 6057, 1, 2, "Spécialisation Baguette" },
    { 2, 19507, 1, 5, "Spécialisation Armes à distance" } }) do
    wear(18, w[1], w[2], w[3], w[4], w[5])
    for _, school in ipairs(SCHOOLS) do
        local card = hover("SPELLPOWER_" .. school)
        expect(value("SPELLPOWER_" .. school) == without[school] and not card:find(w[5], 1, true),
            w[5] .. " counts for the " .. school .. " spells: " .. value("SPELLPOWER_" .. school) .. " / " .. card)
    end
end
wear(18, 19, 6057, 1, 2, "Spécialisation Baguette")
F.auras.HELPFUL[1] = { name = "Infusion de puissance", spellId = 10060 }
refresh()
t = hover("SPELLPOWER_FROST")
expect(value("SPELLPOWER_FROST"):find("+" .. P(0.2), 1, true) and t:find("Infusion de puissance", 1, true),
    "Power Infusion's +20 % isn't the frost spells' alone, a wand's talent beside it: " .. value("SPELLPOWER_FROST")
    .. " / " .. t)
F.auras.HELPFUL[1] = nil
bare(18)
local main, mainItem = F.itemIDs[16], F.items[3116]
wear(16, 8, 20111, 1, 3, "Spécialisation Arme 2M")
expect(value("SPELLPOWER_HOLY"):find("+" .. P(0.02), 1, true) and value("SPELLPOWER_FIRE") == without.FIRE,
    "the paladin's two-handed weapon's +2 % isn't the Holy's alone: " .. value("SPELLPOWER_HOLY") .. " / "
    .. value("SPELLPOWER_FIRE"))
bare(16)
F.itemIDs[16], F.items[3116] = main, mainItem
