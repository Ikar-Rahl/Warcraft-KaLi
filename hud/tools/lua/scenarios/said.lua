-- What the game's own words say of a source whose figure the data alone gives (UI/Hub/Infos/Stats/Words.lua; Ikar
-- 2026-12-15: "rework then the stats with the better approaches"): real items of this build, their descriptions as the
-- client writes them, here changed as a hotfix would. The figure they state, the data's: as it was. Another, of a spell
-- that has one: that one, the report says it. Several, none of them the data's: the mark, with its answer. Their text
-- come after the first reading; another level's; a talent's and a buff's read the same way, thousands apart or not.
-- What the data never had in words (Defensive Stance's threat, another figure with Defiance) left as it is.
local F = FakeWoW
login()
local L, Stats, Words = ns.L, ns.Stats, ns.StatsShared.Words
local RING, NOTHING = 278929, 990200
local THREAT, HEALING = 1298502, 1309241
local function rowOf(key, name)
    for _, e in ipairs(Stats.SourcesOf(stat(key)) or {}) do
        if tostring(e.name):find(name, 1, true) then
            return e
        end
    end
end
local function wear(slot, item)
    F.itemIDs[slot] = item or NOTHING
    readAnew()
end
-- (a spell's words at another level may be others: asked again once one is gained, what was kept of them let go)
local function say(spell, text)
    F.spellWords[spell] = text
    F.Fire("PLAYER_LEVEL_UP")
    readAnew()
end

-- The figures of a text, as each language writes them
do
    local group = LARGE_NUMBER_SEPERATOR
    local function figures(text, seperator)
        LARGE_NUMBER_SEPERATOR = seperator
        return table.concat(Words.Figures(text), " ")
    end
    expect(figures("Augmente l'armure de 1 250 et la vitesse de 2,5 %.", " ") == "1250 2.5",
        "a French text's figures: " .. figures("Augmente l'armure de 1 250 et la vitesse de 2,5 %.", " "))
    expect(figures("Augmente l'armure de 1\194\160250.", " ") == "1250"
        and figures("Augmente l'armure de 1 250.", "\194\160") == "1250", "a no-break space between the thousands")
    expect(figures("Armor +1,250, speed 2.5%", ",") == "1250 2.5" and figures("+1.250, 2,5 %", ".") == "1250 2.5",
        "an English or a German text's figures")
    expect(figures("5, 100 et 20", ",") == "5 100 20", "two figures a comma parts are one")
    expect(figures("|cff00ff00Portée|r |T134400:14:14|t 8 m", ",") == "8", "a colour's or an icon's digits are figures")
    LARGE_NUMBER_SEPERATOR = group
end

-- A ring that lowers the threat by 2 %: no figure of the game's stands against that line. Its words say so
expect(ns.ITEM_SPELLS[RING] == tostring(THREAT) and ns.EFFECTS[THREAT] == "1,1;10:127:0:0:-2",
    "the ring of the case isn't the build's any more: " .. tostring(ns.ITEM_SPELLS[RING]))
wear(11, RING)
local function threat()
    local e = rowOf("THREAT", "Objet 11")
    return e and tostring(e.points) .. (e.unsure and " ? " .. tostring(e.why) or "") or "no row"
end
expect(threat() == "-2" and not Words.Text(), "a ring without words isn't the data's figure: " .. threat())
say(THREAT, "Réduit de 2% toute la menace générée.")
expect(threat() == "-2" and not Words.Text(), "words that state the data's figure change it: " .. threat())
-- changed since: theirs, lowered as it was; the report says it, /khstats' kept state too
say(THREAT, "Réduit de 3% toute la menace générée.")
expect(threat() == "-3", "words that state another figure aren't believed: " .. threat())
expect(tostring(Words.Text()):find("1298502 (Sort 1298502): -2 -> -3", 1, true)
    and ns.Report.Text():find("1298502 (Sort 1298502): -2 -> -3", 1, true),
    "the report doesn't say where the words and the data differ: " .. tostring(Words.Text()))
do
    local state = Stats.ReadState()
    expect(state.words and state.words[THREAT] and state.words[THREAT][1] == 3, "a state kept hasn't the words")
    F.spellWords[THREAT] = nil
    F.Fire("PLAYER_LEVEL_UP")
    local ok, points = inState(state, function()
        F.Fire("PLAYER_LEVEL_UP")
        local e = rowOf("THREAT", "Objet 11")
        return e and e.points
    end)
    expect(ok and points == -3, "a state read again doesn't give the words back: " .. tostring(points))
end
-- several, none of them the data's: unknown, marked, its question answered
say(THREAT, "Réduit de 3% toute la menace générée, de 5% dans un raid.")
expect(threat() == "nil ? " .. L.STAT_WHY_WORDS:format("Objet 11"), "words that can't be told apart aren't asked: "
    .. threat())
expect(ns.StatsShared.Tried.MoreOf(L.STAT_WHY_WORDS:format("Objet 11")) == L.STAT_WHY_WORDS_MORE,
    "the words' question has no longer answer")
expect(tostring(Words.Text()):find("-2 -> ?", 1, true), "the report says a figure the words don't tell: "
    .. tostring(Words.Text()))
-- back to the data's: nothing left to say
say(THREAT, "Réduit de 2% toute la menace générée.")
expect(threat() == "-2" and not Words.Text(), "words right again are still said to differ: " .. tostring(Words.Text()))

-- Not loaded yet at the first reading: the data's, then theirs as the game says they have come
say(THREAT, nil)
expect(threat() == "-2", "a text not loaded yet: " .. threat())
F.spellWords[THREAT] = "Réduit de 4% toute la menace générée."
readAnew()
expect(threat() == "-2", "the words are asked again at each reading")
F.Fire("SPELL_TEXT_UPDATE", THREAT)
F.RunTimers()
expect(threat() == "-4", "words that come late aren't read: " .. threat())
F.Fire("SPELL_TEXT_UPDATE", 12)
say(THREAT, nil)

-- A spell of three effects, two of them kept (healing and damage): each held apart; one other figure for two of them
-- can't be given to either
do
    wear(11, 278970)
    local function row(key)
        local e = rowOf(key, "Objet 11")
        return e and tostring(e.points) .. (e.unsure and "?" or "") or "no row"
    end
    expect(ns.EFFECTS[HEALING] == "3,3;135:126:0:0:44;13:126:1:1:15", "the trousers of the case aren't the build's")
    say(HEALING, "Augmente les soins de 44 au maximum et les dégâts de 15 au maximum, et après 3 s sans bouger...")
    expect(row("SPELLHEALING") == "44" and row("SPELLPOWER_FIRE") == "15", "figures stated beside others: "
        .. row("SPELLHEALING") .. ", " .. row("SPELLPOWER_FIRE"))
    say(HEALING, "Augmente les soins de 50 au maximum et les dégâts de 15 au maximum.")
    expect(row("SPELLHEALING") == "nil?" and row("SPELLPOWER_FIRE") == "15",
        "one figure of two changed: " .. row("SPELLHEALING") .. ", " .. row("SPELLPOWER_FIRE"))
    say(HEALING, "Augmente les soins et les dégâts de 50 au maximum.")
    expect(row("SPELLHEALING") == "nil?" and row("SPELLPOWER_FIRE") == "nil?",
        "one figure of their words is given to two effects of two: " .. row("SPELLHEALING") .. ", " .. row("SPELLPOWER_FIRE"))
    say(HEALING, nil)
    wear(11, nil)
end
-- Two effects of one figure (the hit, melee's and spells'): their words' one figure is both's
do
    local set, item = 1251990, 990201
    expect(ns.EFFECTS[set] == "2,2;54:0:0:0:1;55:0:1:1:1" and not ns.UNSTATED[set], "the bonus of the case isn't the build's: "
        .. tostring(ns.EFFECTS[set]))
    ns.ITEM_SPELLS[item] = tostring(set)
    wear(11, item)
    say(set, "Augmente vos chances de toucher de 2.0%.")
    local melee, spells = rowOf("MELEE_HIT", "Objet 11"), rowOf("SPELL_HIT", "Objet 11")
    expect(melee and melee.points == 2 and spells and spells.points == 2, "a figure two effects share: "
        .. tostring(melee and melee.points) .. ", " .. tostring(spells and spells.points))
    say(set, nil)
    wear(11, nil)
    ns.ITEM_SPELLS[item] = nil
end

-- What the build's own words don't state as it is isn't held against them: Defensive Stance's threat, « 107.0 % » for
-- who has Defiance, the stance's own 80 %
do
    local STANCE = 7376
    expect(ns.UNSTATED[STANCE], "Defensive Stance's words are held against its figures")
    F.known[STANCE], F.form = true, 18
    say(STANCE, "Réduit de 10% les dégâts subis. Réduit de 10% les dégâts infligés. Augmente de 107.0% la menace.")
    local e = rowOf("THREAT", "Sort " .. ns.PASSIVE_OF[STANCE])
    expect(e and e.points == 80 and not e.unsure, "a figure with Defiance in it is taken for the stance's: "
        .. tostring(e and e.points) .. " " .. tostring(e and e.why))
    F.known[STANCE], F.form = nil, nil
    say(STANCE, nil)
end

-- A talent's thousands, a figure that grows with the level within a point of its words
do
    expect(Words.Held(1250, Words.Said("Augmente de 1250 points."), true) == 1250, "a figure stated isn't kept")
    expect(Words.Held(169, Words.Said("Augmente de 170 points."), true, true) == 169
        and Words.Held(169, Words.Said("Augmente de 170 points."), true) == 170
        and Words.Held(169, Words.Said("Augmente de 175 points."), true, true) == 175,
        "a figure that grows with the level isn't held within a point of its words")
    expect(Words.Held(0.3, Words.Said("de 0,3 point"), true) == 0.3 and Words.Held(2.4, Words.Said("de 2 points"), true) == 2.4,
        "a figure the game writes whole is taken for another")
    expect(Words.Held(-5, nil, true) == -5 and Words.Held(nil, Words.Said("5"), true) == nil, "no words, or no figure")
end
expect(errors() == 0, "the game's words raise an error: " .. select(2, errors()))
