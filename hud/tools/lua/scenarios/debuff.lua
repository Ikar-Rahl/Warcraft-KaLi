-- An aura cast by another whose figure grows with its caster's level, and the colours of a value lower is better (Ikar
-- 2026-12-02, in game, the damage taken's card: « Blessure infectée +6 », in green, its total red; the game's tooltip:
-- « Les dégâts physiques subis sont augmentés de 10. »). The spell's data, 3 and a quarter a level from 15, worked out
-- at the character's level, isn't its caster's: the aura's own words hold the figure; where they say nothing, the
-- mark. What raises the damage taken red, what lowers it green, as its total.
local F = FakeWoW
login()
local Color, GOOD, BAD, UNKNOWN = ns.Infos.Color, ns.Infos.GOOD, ns.Infos.BAD, ns.StatsShared.UNKNOWN
local number = ns.StatsShared.number
-- a source's row on the card: its name, then its two cells, the share's and the points' (« - » for none)
local DASH = Color("-", "ff808080")
local function row(lines, name, share, points)
    return lines:find(name .. "\n" .. share .. "\n" .. points .. "\n", 1, true) ~= nil
end
-- a card on hover, the damage taken's unless named: its lines
local function card(key)
    local name = "KaLiHUD_Attr_" .. (key or "DAMAGETAKEN")
    ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
    local lines = table.concat((ns.StatCard.Lines()), "\n")
    ns.Hub.Object(name).OnLeave()
    return lines
end
local function refresh()
    F.Fire("UNIT_AURA", "player")
    F.RunTimers()
end
local level = UnitLevel("player")
local data = 3 + math.floor((level - 15) * 0.25)

-- cast by a creature, its words « augmentés de 10 »: 10, in red
F.auras.HARMFUL[1] = { name = "Blessure infectée", spellId = 3427, icon = 1, applications = 0, auraInstanceID = 9501,
    isHarmful = true, isFromPlayerOrPlayerPet = false, says = "Les dégâts physiques subis sont augmentés de 10." }
refresh()
local lines = card()
expect(row(lines, "Blessure infectée", DASH, Color("+" .. number(10), BAD)),
    "a creature's « Blessure infectée » isn't its tooltip's 10, in red, on the damage taken's card: " .. lines)
expect(not lines:find("+" .. number(data), 1, true),
    "a creature's aura is worked out at the character's level: " .. lines)
-- a state keeps it as the game gave it, a creature's with its own words, and the fists' skill whatever is held: played
-- again, its card says the same 10 (without them it was read at the character's level: hud/tools/measures.py's two
-- Faerie Fires and a Decayed Strength, 2026-12-21)
do
    F.skills[#F.skills + 1] = { skillID = 162, name = "Mains nues", rank = 7, maxRank = 150, cat = 6 }
    local state = ns.Stats.ReadState()
    F.skills[#F.skills] = nil
    local kept = state.auras.HARMFUL[1]
    expect(kept and kept.isFromPlayerOrPlayerPet == false and kept.isHarmful == true and kept.auraInstanceID == 9501
        and kept.says == "Les dégâts physiques subis sont augmentés de 10.",
        "a state doesn't keep a creature's aura as one, with its own words")
    expect(state.skills[162] and state.skills[162].rank == 7, "a state doesn't keep the fists' skill")
    F.auras.HARMFUL[1] = nil
    refresh()
    local ok, again = inState(state, card)
    expect(ok and row(tostring(again), "Blessure infectée", DASH, Color("+" .. number(10), BAD)),
        "a state played again doesn't say a creature's aura as its words do: " .. tostring(again))
end

-- its words hidden (a fight): the mark, no figure
F.auras.HARMFUL[1] = { name = "Blessure infectée", spellId = 3427, icon = 1, applications = 0, auraInstanceID = 9502,
    isHarmful = true, isFromPlayerOrPlayerPet = false }
refresh()
lines = card()
expect(lines:find(UNKNOWN, 1, true) ~= nil and not lines:find("+" .. number(data), 1, true),
    "a creature's aura whose tooltip says nothing isn't marked unknown: " .. lines)

-- the character's own: its level is the caster's, the data's figure, its tooltip not needed
F.auras.HARMFUL[1] = { name = "Blessure infectée", spellId = 3427, icon = 1, applications = 0, auraInstanceID = 9503,
    isHarmful = true, isFromPlayerOrPlayerPet = true }
refresh()
lines = card()
expect(row(lines, "Blessure infectée", DASH, Color("+" .. number(data), BAD)),
    "the character's own aura isn't the data's figure at its level: " .. lines)
F.auras.HARMFUL[1] = nil

-- what lowers the damage taken: green, its share and its points
ns.EFFECTS[900040] = "2,2;87:127:0:0:-10;14:127:1:1:-5"
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Aguerri", spellId = 900040, icon = 1, applications = 0,
    auraInstanceID = 9504 }
refresh()
lines = card()
expect(row(lines, "Aguerri", Color(ns.Format.Percent(-0.1), GOOD), Color(number(-5), GOOD)),
    "what lowers the damage taken isn't green on its card: " .. lines)
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
refresh()
-- The threat, neither good nor bad (more a tank's wish, less the others'; Ikar 2026-12-02: "the color rule shoudl be
-- everywhere, good = green, bad = red"): its rows and its line in neither colour, its line never red as lowered, its
-- arrow yellow
local Tried, percentText = ns.StatsShared.Tried, ns.StatsShared.percentText
ns.EFFECTS[900050] = "1,1;10:127:0:0:-30"
F.auras.HELPFUL[#F.auras.HELPFUL + 1] = { name = "Salut", spellId = 900050, icon = 1, applications = 0,
    auraInstanceID = 9505 }
refresh()
lines = card("THREAT")
local threat = tostring(ns.Hub.Object("KaLiHUD_Attr_THREAT").text)
expect(lines:find("Salut\n" .. percentText(-30) .. "\n", 1, true) ~= nil,
    "a source lowering the threat isn't in neither colour on its card: " .. lines)
expect(not threat:find(BAD, 1, true) and not threat:find(GOOD, 1, true),
    "the threat's line is green or red: " .. threat)
expect(Tried.Arrow(5, Tried.WayOf("THREAT")):find(":255:209:0|a", 1, true) ~= nil
    and Tried.Arrow(5, Tried.WayOf("DAMAGETAKEN")):find(":255:32:32|a", 1, true) ~= nil,
    "the threat's arrow isn't yellow, or the damage taken's up isn't red")
F.auras.HELPFUL[#F.auras.HELPFUL] = nil
refresh()
expect(errors() == 0, "the damage taken's card errs: " .. select(2, errors()))
