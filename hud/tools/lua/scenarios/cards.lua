-- KaLi HUD's check of its own stat cards (UI/Hub/Infos/Stats/StatCheck.lua; Ikar 2026-11-22: "Is there a better way to
-- do it ?", then "ok, go, and add that to the error report"). What a card can't account for is kept with what it read:
-- below 0 the addon's mistake, in red with its question; above 0 « Autres », kept too; a card that accounts for all of
-- it, nothing; the same card once, counted; /kh stats keeps every card; the bug report has them; /kh clear empties
-- them; none in a fight; a failure while keeping one leaves the card whole; the card kept open drawn again is no new
-- look; each state written as the report writes it reads back the same, without what changes from one moment to the
-- next; MAX of them, those that account for all of it going first, the last /kh stats whole. Then each card kept is
-- read again from what it kept alone, the fake's own state put out of the way first (F.Replay): the same rows, or
-- what it didn't keep shows. Then the cases met in the game (hud/tools/card_cases.py prints them from the saved
-- file), each held to what its card must say now.
local F = FakeWoW
login()
local L, Stats, StatCheck = ns.L, ns.Stats, ns.StatCheck
local Color, GOOD, BAD, Number = ns.Infos.Color, ns.Infos.GOOD, ns.Infos.BAD, ns.Format.Number
local STAT = {}
for _, s in ipairs(Stats.LIST) do
    STAT[s.key] = s
end
local function kept()
    return KaLiHUDDevDB.statChecks and KaLiHUDDevDB.statChecks.cards or {}
end
local function keptOf(key)
    local found = {}
    for _, e in ipairs(kept()) do
        if e.stat == key then
            found[#found + 1] = e
        end
    end
    return found
end
-- A card on hover, as the info bar's element draws it: its lines, its foot's with them, and the colour of the row
-- named the addon's mistake.
local function card(key)
    local name = "KaLiHUD_Attr_" .. key
    ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
    local lines, foot = table.concat((ns.StatCard.Lines()), "\n"), table.concat((ns.StatCard.Lines(true)), "\n")
    local red
    for _, text in ipairs(KaLiHUDStatCard.texts or {}) do
        if text:GetText() == L.STAT_ADDON_ERROR then
            red = text.textColor
        end
    end
    ns.Hub.Object(name).OnLeave()
    return lines, foot, red
end
local function slash(text)
    SlashCmdList.KALIHUD(text)
    F.RunTimers()
end
local function printed(text)
    for _, line in ipairs(F.printed) do
        if line:find(text, 1, true) then
            return true
        end
    end
    return false
end
-- A text cut for a failure's line, never inside a letter of several bytes.
local function cut(text, n)
    return (text:sub(1, n):gsub("[\192-\255][\128-\191]*$", ""))
end
local function found(pattern)
    for spell, effects in pairs(ns.ENCHANTS) do
        if effects:find(pattern) then
            return spell
        end
    end
end
-- (the character changed, its gear, auras, talents, spells and weapons' oils, as the game says it)
local function changed()
    for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED",
        "WEAPON_ENCHANT_CHANGED" }) do
        F.Fire(event)
    end
    F.Fire("UNIT_AURA", "player")
end

-- A human warrior of 23 (the fake's): strength 110 (105 + 5), an item's +3 and Strength of Earth's +2, all of it
-- accounted for; stamina 100 (95 + 5) whose item gives +10 and a weapon's oil some more, counted more than the game
-- gives; intellect 40 (32 + 8) with nothing that gives it.
KaLiHUDDevDB.statChecks = nil
local unitStat = UnitStat
local stats = { [3] = { 100, 100, 5, 0 }, [4] = { 40, 40, 8, 0 } }
UnitStat = function(unit, i)
    if stats[i] then
        return unpack(stats[i])
    end
    return unitStat(unit, i)
end
F.itemStats[1], F.itemQuality[1] = { ITEM_MOD_STRENGTH_SHORT = 3, ITEM_MOD_STAMINA_SHORT = 10 }, 2
F.auras.HELPFUL[1] = { name = "Force de la Terre", spellId = 8076, points = { 2 } }
changed()
local lines = card("STRENGTH")
expect(#kept() == 0 and lines:find("Force de la Terre", 1, true) and not lines:find(L.STAT_OTHER, 1, true),
    "a card that accounts for all of the game's figure is kept, or isn't the one meant: " .. lines)
local foot, red
lines, foot, red = card("STAMINA")
local mistake = L.STAT_ADDON_ERROR .. "\n" .. Color(Number(-5), BAD) .. " " .. Stats.UNKNOWN
expect(lines:find(mistake, 1, true) and foot:find(L.STAT_ADDON_ERROR_LESS, 1, true)
    and not lines:find(L.STAT_OTHER, 1, true) and red and red[1] == 1 and red[2] < 0.2,
    "what a card counts more than the game gives isn't the addon's mistake in red with its question: " .. foot)
local stamina = keptOf("STAMINA")[1]
expect(#kept() == 1 and stamina and stamina.count == 1 and #stamina.gaps == 1 and stamina.gaps[1].mistake
    and stamina.gaps[1].points == -5 and stamina.value.numbers[2] == 100 and stamina.state
    and KaLiHUDDevDB.statChecks.states[stamina.state], "the card's mistake isn't kept with what it read")
lines = card("INTELLECT")
expect(lines:find(L.STAT_OTHER .. "\n" .. Color("+" .. Number(8), GOOD), 1, true)
    and not lines:find(L.STAT_ADDON_ERROR, 1, true) and #keptOf("INTELLECT") == 1
    and not keptOf("INTELLECT")[1].gaps[1].mistake,
    "what's left above 0 isn't « Autres », kept, or is taken for a mistake: " .. lines)
card("STAMINA")
expect(#keptOf("STAMINA") == 1 and keptOf("STAMINA")[1].count == 2, "the same card seen again is kept twice")

-- The card kept open drawn again (its values read again, the pointer over something to try) is no new look, nor the
-- click keeping open the card its hover showed (the review of 2026-11-23: each redraw counted one).
do
    local name = "KaLiHUD_Attr_STAMINA"
    local obj, owner = ns.Hub.Object(name), ns.HubButtons.Get(name) or UIParent
    obj.OnEnter(owner)
    obj.OnClick(owner, "LeftButton")
    obj.OnLeave()
    for _ = 1, 3 do
        F.Fire("UNIT_STATS", "player")
        F.RunTimers()
    end
    local count = (keptOf("STAMINA")[1] or {}).count
    expect(ns.StatCard.Pinned() and #keptOf("STAMINA") == 1 and count == 3,
        "the card kept open counts a look each time it's drawn again: " .. tostring(count))
    ns.StatCard.Unpin()
end

-- A failure while keeping it leaves the card whole, the error kept as any other.
do
    local read = Stats.ReadState
    Stats.ReadState = function()
        error("broken on purpose: the cards' state")
    end
    stats[3] = { 101, 101, 5, 0 }
    lines = card("STAMINA")
    Stats.ReadState, stats[3] = read, { 100, 100, 5, 0 }
    expect(lines:find(L.STAT_ADDON_ERROR, 1, true) and times("broken on purpose: the cards' state") == 1,
        "a failure while keeping a card takes its sources, or isn't kept as an error: " .. lines)
    forget()
end

-- The rest of what a card reads, for the cards kept on /kh stats to be read again from: the camp's hidden auras named
-- by its text, a talent whose words state another figure than the data's (66 % at rank 2 since 71037), a passive
-- spell, a rating of the kind of attack the hit shows (the spells': 4.5 %) and an item of it, an oil on the weapon, an
-- enchantment on an item.
F.auras.HELPFUL[2] = { name = "Avantages du camp", spellId = 1229741, auraInstanceID = 41,
    says = "Obtention des avantages de camp suivants\194\160:\r\n\r\nBocal à poisson\194\160: augmentation de toutes "
        .. "les caractéristiques de 8 %.\r\n\r\n" }
F.talents, F.spellNames[415140] = { { spell = 415140, rank = 2, ranks = 3,
    says = "Augmente votre puissance d'attaque d'un montant égal à 50 % de votre intelligence." } }, "Dextérité mentale"
local endurance
for _, spell in ipairs(ns.PASSIVES) do
    if (ns.EFFECTS[spell] or ""):find(";133:") then
        endurance = spell
    end
end
F.known[endurance or 0] = true
F.ratings[CR_HIT_SPELL], F.itemStats[3] = 10, { ITEM_MOD_HIT_RATING_SHORT = 10 }
local oil = found("^STAMINA:%d+$")
F.weaponEnchants[0] = { { hasEnchant = true, enchantType = Enum.ItemEnchantType.Temporary, enchantID = oil,
    timeLeft = 600000, charges = 0 } }
F.enchants[9] = found("^INTELLECT:%d+$")
changed()
slash("stats")
-- (every card that has sources now: one with none at 0 has nothing to keep)
local all, asked, askedGaps = 0, 0, 0
for _, s in ipairs(Stats.LIST) do
    all = all + (s.sources and Stats.SourcesOf(s, true) and 1 or 0)
end
for _, e in ipairs(kept()) do
    asked, askedGaps = asked + (e.asked and 1 or 0), askedGaps + (e.asked and #e.gaps > 0 and 1 or 0)
end
local cards = StatCheck.Count()
expect(endurance and oil and F.enchants[9] and all > 10 and asked == all and askedGaps > 0
    and printed(string.format(L.STAT_CHECK_SAVED, all, askedGaps)) and keptOf("STRENGTH")[1]
    and ns.Count(KaLiHUDDevDB.statChecks.states) == 2,
    "/kh stats doesn't keep every card as it is, in one state: " .. asked .. " / " .. all .. ", " .. askedGaps)

-- Each state kept, written as the bug report writes it, reads back the same, the camp's text whole: its lines joined
-- by line breaks, its last starting with a figure (« 60 minutes restantes »), which a line break's code in fewer than
-- three figures took into it (the review of 2026-11-23: "\10" then "60" read back as "j0").
do
    local wrong, camp = {}, nil
    for id, state in pairs(KaLiHUDDevDB.statChecks.states) do
        local text = StatCheck.Literal(state)
        local read = loadstring("return " .. text)
        local back = read and read()
        if not back or StatCheck.Literal(back) ~= text then
            wrong[#wrong + 1] = id
        end
        for i, aura in ipairs(state.auras.HELPFUL or {}) do
            if aura.says then
                camp = { aura.says, back and back.auras.HELPFUL[i].says }
            end
        end
    end
    expect(#wrong == 0 and camp and camp[1]:find("\r\n60", 1, true) and camp[1] == camp[2],
        "a state kept doesn't read back as it was written: " .. table.concat(wrong, ", ") .. " "
        .. cut(string.format("%q", tostring(camp and camp[2])), 200))
end

-- What changes from one moment to the next isn't kept, which no source reads (the review of 2026-11-23: no state read
-- twice was the same, each card kept with a whole one of its own): the oil's time left, the speed the character goes
-- at and an aura's instance changed between two readings, they are one state.
do
    local first = StatCheck.Literal(Stats.ReadState())
    F.weaponEnchants[0][1].timeLeft, F.speed, F.auras.HELPFUL[1].auraInstanceID = 590000, 14, 77
    local second = StatCheck.Literal(Stats.ReadState())
    F.speed, F.auras.HELPFUL[1].auraInstanceID = nil, nil
    expect(first == second, "what changes from one moment to the next is kept in a card's state: " .. cut(first, 300)
        .. " / " .. cut(second, 300))
end

-- The bug report: a line a card, those with a gap first, and their cases.
local report = ns.Report.Text()
local section = report:match("== stat cards ==\n(.-)\n\n") or ""
expect(section:find("STAMINA", 1, true) and section:find(L.STAT_ADDON_ERROR .. " -5", 1, true)
    and section:find("case 1 = {", 1, true) and not section:find("|", 1, true)
    and section:find(string.format("%d cards kept", cards), 1, true),
    "the bug report hasn't what the cards couldn't account for: " .. cut(section, 400))

-- Each card kept, read again from what it kept alone, in a fake that is another character in all of it.
local function replay(case)
    local s = STAT[case.stat]
    local undo = F.Replay(case.state)
    local locale, v = ns.LOCALE, case.value
    ns.LOCALE = case.state.locale or locale
    local numbers, total, parts = s.numbers, s.total, s.parts
    local spec = s.sources
    local channel = spec.channel
    if numbers then
        s.numbers = function()
            return unpack(v.numbers or {})
        end
    end
    if total then
        s.total = function()
            return v.total
        end
    end
    -- (the parts kept, unless the case asks them worked out again from its state: those the card makes of what it
    -- read, the shield's and the strength's of the block value, where the fix is)
    if parts and not case.freshParts then
        s.parts = function()
            return ns.DeepCopy(v.parts or {})
        end
    end
    if channel then
        spec.channel = function()
            return v.channel
        end
    end
    changed()
    local ok, list = pcall(Stats.SourcesOf, s, true)
    s.numbers, s.total, s.parts, spec.channel = numbers, total, parts, channel
    ns.LOCALE = locale
    undo()
    changed()
    return ok, ok and (list or {}) or list
end
local OTHER = {
    level = 60, race = { "Gnome", "Gnome", 7 }, class = { "Mage", "MAGE", 8 }, form = 5, power = { 0, "MANA" },
    mana = 5000, stats = { { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 }, { 50, 50, 0, 0 } },
    auras = { HELPFUL = { { name = "Bénédiction des rois", spellId = 20217, points = { 10 } } }, HARMFUL = {} },
    items = { [5] = { item = "item:2000:0", name = "Robe", quality = 4,
        stats = { ITEM_MOD_STAMINA_SHORT = 30, ITEM_MOD_INTELLECT_SHORT = 20, ITEM_MOD_HIT_RATING_SHORT = 7 } } },
    enchants = {}, talents = { { spell = 415140, rank = 3, ranks = 3, says = { 100 } } }, known = {},
    ratings = { [6] = { 70, 7 } }, move = { 0, 14, 0, 4.72 }, moving = { swimming = true },
}
local undoOther = F.Replay(OTHER)
changed()
local replayed, differ = 0, {}
for _, e in ipairs(kept()) do
    local ok, list = replay(StatCheck.Case(e))
    replayed = replayed + 1
    local now = ok and StatCheck.Literal(StatCheck.Rows(list)) or ("error: " .. tostring(list))
    if now ~= StatCheck.Literal(e.rows) then
        differ[#differ + 1] = e.stat .. ": " .. now .. " instead of " .. StatCheck.Literal(e.rows)
    end
end
undoOther()
changed()
expect(replayed >= all + 1 and #differ == 0, "a card kept, read again from what it kept, isn't the same: "
    .. cut(table.concat(differ, " / "), 1500))

-- The cases met in the game, each with what its card must leave now (expect.gaps, none unless said): printed by
-- hud/tools/card_cases.py from the saved file, kept here once their card says it right.
local CASES = {
    {name="issue #5: a druid's attack power, its class's -20 no mistake",expect={gaps={}},build="71037",gaps={{mistake=true,name="Erreur de l’add-on",points=-20,},},rows={{base=true,mistake=true,name="Erreur de l’add-on",origin=true,other=true,points=-20,},{base=true,name="Force",points=66,},},stat="ATTACK_AP",state={auras={HARMFUL={},HELPFUL={{applications=0,icon=133939,name="Découverte d'herbes",points={},spellId=2383,},{applications=3,icon=132802,name="Bien reposé",points={},spellId=429959,},},},class={"Druidesse","DRUID",11,},enchants={[0]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},[2]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},},items={nil,{class=4,item="item:281290::::::::26:1484::11:::::::",name="Réplique de collier à croissant de lune",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_SPIRIT_SHORT=3,},subclass=0,},{class=4,item="item:4251::::::::26:1484::::::::Player-6842-00727D41:",name="Epaulières d'homme des collines",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=3,ITEM_MOD_STAMINA_SHORT=5,RESISTANCE0_NAME=65,},subclass=2,},nil,{class=4,item="item:15018:843:::::::26:1484:::1:12720::::::",name="Gilet lupine de la chouette",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPIRIT_SHORT=4,RESISTANCE0_NAME=78,},subclass=2,},{class=4,item="item:6600::::::::26:1484:::1:12729::::::",name="Ceinture de derviche d’intelligence",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=7,RESISTANCE0_NAME=50,},subclass=2,},{class=4,item="item:9808::::::::26:1484::1:1:12746:1:28:4549:::::",name="Jambières excellentes d’ancienneté",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=7,ITEM_MOD_SPELL_POWER_SHORT=4,ITEM_MOD_SPIRIT_SHORT=4,RESISTANCE0_NAME=79,},subclass=2,},{class=4,item="item:252424::::::::26:1484::::::::Player-6842-00727D41:",name="Mules de dragonnet noir",quality=3,stats={ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=3,ITEM_MOD_SPELL_HEALING_DONE_SHORT=9,RESISTANCE0_NAME=53,},subclass=2,},{class=4,item="item:15112:8203:::::::26:1484:::1:12720::::::",name="Bracelets rigides de la chouette",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=2,ITEM_MOD_SPIRIT_SHORT=2,RESISTANCE0_NAME=34,},subclass=2,},{class=4,item="item:4247::::::::26:1484::::::::Player-6842-01EB728D:",name="Gants d'homme des collines en cuir",quality=2,stats={ITEM_MOD_SPELL_POWER_SHORT=5,ITEM_MOD_STAMINA_SHORT=6,RESISTANCE0_NAME=57,},subclass=2,},{class=4,item="item:6678::::::::26:1484::11:::::::",name="Anneau de grâce elfique",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=4,ITEM_MOD_STAMINA_SHORT=3,},subclass=0,},nil,nil,nil,{class=4,item="item:6614::::::::26:1484:::1:12749::::::",name="Cape de sage de prophétie",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=1,ITEM_MOD_SPELL_HEALING_DONE_SHORT=4,ITEM_MOD_SPIRIT_SHORT=2,RESISTANCE0_NAME=21,},subclass=1,},{class=2,item="item:5613:723:::::::26:1484::11:::::::",name="Bâton du purificateur",quality=2,stats={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=11.216216087341,ITEM_MOD_SPELL_POWER_SHORT=16,ITEM_MOD_SPIRIT_SHORT=8,},subclass=10,},[18]={class=4,item="item:263411::::::::26:1484::11:::::::",name="Idole des flots changeants",quality=2,stats={},subclass=8,},},known={20582,},level=26,locale="frFR",mana=1624,move={0,7.1399998664856,7,4.7222218513489,},moving={falling=false,flying=false,mounted=false,swimming=false,},power={0,"MANA",},race={"Elfe de la nuit","NightElf",4,},ratings={},stats={{33,33,0,0,},{41,41,3,0,},{50,50,14,0,},{93,93,45,0,},{85,85,34,0,},},talents={{name="Renvoi",rank=3,ranks=3,says={50,},spell=17106,},{name="Allonge de la Nature",rank=2,ranks=2,says={4,20,},spell=16819,},{name="Cœur de fauve",rank=5,ranks=5,says={10,20,},spell=17003,},},},value={key="ATTACK_AP",numbers={46,46,0,0,},parts={{name="Force",points=66,},},},version="0.9.0"},
    {name="issue #5: a druid's block value without a shield, the strength's point alone",expect={gaps={}},freshParts=true,build="71037",gaps={{name="Autres",points=1,},},rows={{base=true,name="Force",points=1,},{base=true,name="Base",points=-1,},{name="Autres",other=true,points=1,},},stat="BLOCKVALUE",state={auras={HARMFUL={},HELPFUL={{applications=0,icon=133939,name="Découverte d'herbes",points={},spellId=2383,},{applications=3,icon=132802,name="Bien reposé",points={},spellId=429959,},},},class={"Druidesse","DRUID",11,},enchants={[0]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},[2]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},},items={nil,{class=4,item="item:281290::::::::26:1484::11:::::::",name="Réplique de collier à croissant de lune",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_SPIRIT_SHORT=3,},subclass=0,},{class=4,item="item:4251::::::::26:1484::::::::Player-6842-00727D41:",name="Epaulières d'homme des collines",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=3,ITEM_MOD_STAMINA_SHORT=5,RESISTANCE0_NAME=65,},subclass=2,},nil,{class=4,item="item:15018:843:::::::26:1484:::1:12720::::::",name="Gilet lupine de la chouette",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPIRIT_SHORT=4,RESISTANCE0_NAME=78,},subclass=2,},{class=4,item="item:6600::::::::26:1484:::1:12729::::::",name="Ceinture de derviche d’intelligence",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=7,RESISTANCE0_NAME=50,},subclass=2,},{class=4,item="item:9808::::::::26:1484::1:1:12746:1:28:4549:::::",name="Jambières excellentes d’ancienneté",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=7,ITEM_MOD_SPELL_POWER_SHORT=4,ITEM_MOD_SPIRIT_SHORT=4,RESISTANCE0_NAME=79,},subclass=2,},{class=4,item="item:252424::::::::26:1484::::::::Player-6842-00727D41:",name="Mules de dragonnet noir",quality=3,stats={ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=3,ITEM_MOD_SPELL_HEALING_DONE_SHORT=9,RESISTANCE0_NAME=53,},subclass=2,},{class=4,item="item:15112:8203:::::::26:1484:::1:12720::::::",name="Bracelets rigides de la chouette",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=2,ITEM_MOD_SPIRIT_SHORT=2,RESISTANCE0_NAME=34,},subclass=2,},{class=4,item="item:4247::::::::26:1484::::::::Player-6842-01EB728D:",name="Gants d'homme des collines en cuir",quality=2,stats={ITEM_MOD_SPELL_POWER_SHORT=5,ITEM_MOD_STAMINA_SHORT=6,RESISTANCE0_NAME=57,},subclass=2,},{class=4,item="item:6678::::::::26:1484::11:::::::",name="Anneau de grâce elfique",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=4,ITEM_MOD_STAMINA_SHORT=3,},subclass=0,},nil,nil,nil,{class=4,item="item:6614::::::::26:1484:::1:12749::::::",name="Cape de sage de prophétie",quality=2,stats={ITEM_MOD_INTELLECT_SHORT=4,ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=1,ITEM_MOD_SPELL_HEALING_DONE_SHORT=4,ITEM_MOD_SPIRIT_SHORT=2,RESISTANCE0_NAME=21,},subclass=1,},{class=2,item="item:5613:723:::::::26:1484::11:::::::",name="Bâton du purificateur",quality=2,stats={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=11.216216087341,ITEM_MOD_SPELL_POWER_SHORT=16,ITEM_MOD_SPIRIT_SHORT=8,},subclass=10,},[18]={class=4,item="item:263411::::::::26:1484::11:::::::",name="Idole des flots changeants",quality=2,stats={},subclass=8,},},known={20582,},level=26,locale="frFR",mana=1624,move={0,7.1399998664856,7,4.7222218513489,},moving={falling=false,flying=false,mounted=false,swimming=false,},power={0,"MANA",},race={"Elfe de la nuit","NightElf",4,},ratings={},stats={{33,33,0,0,},{41,41,3,0,},{50,50,14,0,},{93,93,45,0,},{85,85,34,0,},},talents={{name="Renvoi",rank=3,ranks=3,says={50,},spell=17106,},{name="Allonge de la Nature",rank=2,ranks=2,says={4,20,},spell=16819,},{name="Cœur de fauve",rank=5,ranks=5,says={10,20,},spell=17003,},},},value={key="BLOCKVALUE",parts={{name="Force",points=1,},{name="Base",points=-1,},},total=1,},version="0.9.0"},
    {build="71139",expect={gaps={},},gaps={{mistake=true,name="Erreur de l’add-on",points=-1,},},name="Ikar's shaman 2026-11-27: a block value without a shield, the point taken off (a class that blocks)",freshParts=true,rows={{base=true,name="Force",points=3,},{mistake=true,name="Erreur de l’add-on",other=true,points=-1,},},stat="BLOCKVALUE",state={auras={HARMFUL={},HELPFUL={{applications=3,icon=136051,name="Bouclier de foudre",points={},spellId=905,},{applications=0,icon=135987,name="Mot de pouvoir : Robustesse",points={26,},spellId=1245,},{applications=0,icon=136078,name="Marque du fauve",points={},spellId=6756,},{applications=0,icon=136104,name="Epines",points={11,},spellId=1075,},},},class={"Chaman","SHAMAN",7,},enchants={[0]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=2,enchantType=3,hasEnchant=true,},},[2]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},},items={nil,{class=4,item="item:281290::::::::28:1489::11:::::::",name="Réplique de collier à croissant de lune",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_SPIRIT_SHORT=3,},subclass=0,},{class=4,item="item:15116::::::::28:1489::1:1:12732:1:28:5237:::::",name="Epaulières rigides de force",quality=2,stats={ITEM_MOD_STRENGTH_SHORT=7,RESISTANCE0_NAME=65,},subclass=2,},{class=4,item="item:154::::::::28:1489::75:::::::",name="Mantelet primitif",quality=1,stats={},subclass=0,},{class=4,item="item:9809:254:::::::28:1489::1:1:12736:1:28:6874:::::",name="Tunique excellente de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=90,},subclass=2,},{class=4,item="item:7000::::::::28:1489::11:::::::",name="Ceinturon de coeur du bois",quality=2,stats={ITEM_MOD_SPELL_POWER_SHORT=6,ITEM_MOD_STAMINA_SHORT=5,RESISTANCE0_NAME=50,},subclass=2,},{class=4,item="item:9808::::::::28:1489:::1:12736::::::",name="Jambières excellentes de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=79,},subclass=2,},{class=4,item="item:14568::::::::28:1489::1::1:28:5237:::::",name="Bottes de rêche-écorce",quality=2,stats={ITEM_MOD_AGILITY_SHORT=5,ITEM_MOD_STAMINA_SHORT=3,RESISTANCE0_NAME=57,},subclass=2,},{class=4,item="item:6902::::::::28:1489::1::1:28:5237:::::",name="Poignets de Serra'kis",quality=3,stats={ITEM_MOD_STAMINA_SHORT=3,ITEM_MOD_STRENGTH_SHORT=6,RESISTANCE0_NAME=43,},subclass=2,},{class=4,item="item:5629::::::::28:1489::11:::::::",name="Gants poing-de-marteau",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_STRENGTH_SHORT=3,RESISTANCE0_NAME=48,},subclass=2,},{class=4,item="item:11969::::::::28:1489:::1:12733::::::",name="Anneau de jacinthe de puissance",quality=2,stats={ITEM_MOD_ATTACK_POWER_SHORT=12,},subclass=0,},{class=4,item="item:6678::::::::28:1489::11:::::::",name="Anneau de grâce elfique",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=4,ITEM_MOD_STAMINA_SHORT=3,},subclass=0,},nil,nil,{class=4,item="item:7004::::::::28:1489::11:::::::",name="Cape de prélat",quality=2,stats={ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=2,ITEM_MOD_SPELL_HEALING_DONE_SHORT=7,ITEM_MOD_SPIRIT_SHORT=3,RESISTANCE0_NAME=20,},subclass=1,},{class=2,item="item:273841::::::::28:1489::1::1:28:5237:::::",name="Maillet du Crépuscule",quality=3,stats={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=22.878787994385,ITEM_MOD_SPELL_POWER_SHORT=12,},subclass=5,},[18]={class=4,item="item:263412::::::::28:1489::11:::::::",name="Totem des flammes chargées",quality=2,stats={},subclass=9,},},known={1259719,},level=28,locale="frFR",mana=1053,move={0,7,7,4.7222218513489,},moving={falling=false,flying=false,mounted=false,swimming=false,},power={0,"MANA",},race={"Nain","Dwarf",3,},ratings={},stats={{68,68,21,0,},{44,44,16,0,},{100,100,49,0,},{49,49,5,0,},{64,64,15,0,},},talents={{name="Focalisation des flots",rank=5,ranks=5,says={5,},spell=16179,},{name="Frappe foudroyante",rank=5,ranks=5,says={5,},spell=16255,},{name="Dextérité mentale",rank=3,ranks=3,says={100,},spell=415140,},},},value={key="BLOCKVALUE",parts={{name="Force",points=3,},},total=2,},version="0.9.2",},
    {build="71139",expect={gaps={},},gaps={{name="Autres",points=32,},},name="Ikar's shaman 2026-11-28: Rockbiter raised by Elemental Weapons 3/3, the attack power's « Autres 32 » (the talent put in its state by hand, kept before the HUD read such a talent; the probe measured 193, 161.4 by 1.2)",rows={{base=true,name="Base",origin=true,other=true,points=-20,},{base=true,name="Niveau 28 (x2)",origin=true,other=true,points=56,},{base=true,name="Force",points=166,},{item=true,name="Anneau de jacinthe de puissance",points=12,},{name="Enchantement (Main droite)",points=161,},{base=true,name="Dextérité mentale (Rang 3/3)",points=53,},{name="Autres",other=true,points=32,},},stat="ATTACK_AP",state={auras={HARMFUL={},HELPFUL={{applications=3,icon=132802,name="Bien reposé",points={},spellId=429959,},{applications=0,icon=134837,name="Force",points={},spellId=3164,},{applications=0,icon=134843,name="Élixir de défense mineure",points={},spellId=673,},{applications=0,icon=136078,name="Marque du fauve",points={},spellId=6756,},{applications=0,icon=136104,name="Epines",points={12,},spellId=1075,},{applications=0,icon=135995,name="Bénédiction des rois",points={},spellId=20217,},{applications=0,icon=7808147,name="Feu de camp proche",points={},spellId=1283391,},},},class={"Chaman","SHAMAN",7,},enchants={[0]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=503,enchantType=3,hasEnchant=true,},},[2]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},},items={nil,{class=4,item="item:281290::::::::28:1489::11:::::::",name="Réplique de collier à croissant de lune",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_SPIRIT_SHORT=3,},subclass=0,},{class=4,item="item:15116::::::::28:1489::1:1:12732:1:28:5237:::::",name="Epaulières rigides de force",quality=2,stats={ITEM_MOD_STRENGTH_SHORT=7,RESISTANCE0_NAME=65,},subclass=2,},{class=4,item="item:154::::::::28:1489::75:::::::",name="Mantelet primitif",quality=1,stats={},subclass=0,},{class=4,item="item:9809:254:::::::28:1489::1:1:12736:1:28:6874:::::",name="Tunique excellente de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=90,},subclass=2,},{class=4,item="item:7000::::::::28:1489::11:::::::",name="Ceinturon de coeur du bois",quality=2,stats={ITEM_MOD_SPELL_POWER_SHORT=6,ITEM_MOD_STAMINA_SHORT=5,RESISTANCE0_NAME=50,},subclass=2,},{class=4,item="item:9808::::::::28:1489:::1:12736::::::",name="Jambières excellentes de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=79,},subclass=2,},{class=4,item="item:14568::::::::28:1489::1::1:28:5237:::::",name="Bottes de rêche-écorce",quality=2,stats={ITEM_MOD_AGILITY_SHORT=5,ITEM_MOD_STAMINA_SHORT=3,RESISTANCE0_NAME=57,},subclass=2,},{class=4,item="item:6902::::::::28:1489::1::1:28:5237:::::",name="Poignets de Serra'kis",quality=3,stats={ITEM_MOD_STAMINA_SHORT=3,ITEM_MOD_STRENGTH_SHORT=6,RESISTANCE0_NAME=43,},subclass=2,},{class=4,item="item:5629::::::::28:1489::11:::::::",name="Gants poing-de-marteau",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_STRENGTH_SHORT=3,RESISTANCE0_NAME=48,},subclass=2,},{class=4,item="item:11969::::::::28:1489:::1:12733::::::",name="Anneau de jacinthe de puissance",quality=2,stats={ITEM_MOD_ATTACK_POWER_SHORT=12,},subclass=0,},{class=4,item="item:6678::::::::28:1489::11:::::::",name="Anneau de grâce elfique",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=4,ITEM_MOD_STAMINA_SHORT=3,},subclass=0,},nil,nil,{class=4,item="item:7004::::::::28:1489::11:::::::",name="Cape de prélat",quality=2,stats={ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=2,ITEM_MOD_SPELL_HEALING_DONE_SHORT=7,ITEM_MOD_SPIRIT_SHORT=3,RESISTANCE0_NAME=20,},subclass=1,},{class=2,item="item:273841::::::::28:1489::1::1:28:5237:::::",name="Maillet du Crépuscule",quality=3,stats={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=22.878787994385,ITEM_MOD_SPELL_POWER_SHORT=12,},subclass=5,},[18]={class=4,item="item:263412::::::::28:1489::11:::::::",name="Totem des flammes chargées",quality=2,stats={},subclass=9,},},known={1259719,},level=28,locale="frFR",mana=1113,move={0,7,7,4.7222218513489,},moving={falling=false,flying=false,mounted=false,swimming=false,},power={0,"MANA",},race={"Nain","Dwarf",3,},ratings={},stats={{83,83,36,0,},{48,48,20,0,},{81,81,30,0,},{53,53,9,0,},{70,70,21,0,},},talents={{name="Focalisation des flots",rank=5,ranks=5,says={5,},spell=16179,},{name="Frappe foudroyante",rank=5,ranks=5,says={5,},spell=16255,},{name="Dextérité mentale",rank=3,ranks=3,says={100,},spell=415140,},{name="Armes élémentaires",rank=3,ranks=3,spell=16266,},},},value={key="ATTACK_AP",numbers={255,460,205,0,},parts={{name="Force",points=166,},},},version="0.9.2",},
}
local function gapsText(list)
    local out = {}
    for _, g in ipairs(list or {}) do
        out[#out + 1] = tostring(g.name) .. " " .. string.format("%.2f", g.points or 0)
    end
    return table.concat(out, ", ")
end
for i, case in ipairs(CASES) do
    local ok, list = replay(case)
    local left = ok and gapsText(StatCheck.Gaps(list)) or ("error: " .. tostring(list))
    local want = gapsText(case.expect and case.expect.gaps)
    expect(left == want, "case " .. i .. " (" .. tostring(case.name) .. ") leaves " .. left .. " instead of " .. want)
end

-- Rockbiter raised by Elemental Weapons (Tried.AddShares; Ikar 2026-11-28: "Check talents. Some raise rockbitter
-- values."): at level 29 the talent's row is its share of the points before they are cut, 169.5 by 1.2 less the 169
-- shown, 34 (the probe in play: the game's 203; 169 by 1.2 would leave 33); none at rank 0
do
    local rockbiter = ns.DeepCopy(CASES[#CASES])
    rockbiter.state.level = 29
    local function rows(case)
        local ok, list = replay(case)
        local enchant, talent
        for _, e in ipairs(ok and list or {}) do
            if tostring(e.name):find("Armes élémentaires", 1, true) then
                talent = e.points
            elseif tostring(e.name):find(L.STAT_ENCHANT:match("^[^%%]+"), 1, true) then
                enchant = e.points
            end
        end
        return enchant, talent
    end
    local enchant, talent = rows(rockbiter)
    rockbiter.state.talents[#rockbiter.state.talents].rank = 0
    local _, none = rows(rockbiter)
    expect(enchant == 169 and talent == 34 and none == nil, "Rockbiter at level 29 with Elemental Weapons 3/3 isn't 169 "
        .. "and 34, nor without it 169 alone: " .. tostring(enchant) .. " / " .. tostring(talent) .. " / " .. tostring(none))
end

-- The class's own share of a chance, the same at every level read (Tried.CLASS_PART): the shaman's dodge and melee
-- critical strike, Ikar's cards of 2026-11-23 (level 26), named without the question; the same card leaving 0.3 more,
-- asked still
do
    local seenCases = {
        {build="71037",expect={gaps={},},gaps={},name="DODGE, level 26, 2026-11-23 13:47:15 (build 71037)",rows={{base=true,name="Chaman",origin=true,other=true,percent=true,points=1.6999999475479,},{base=true,name="Agilité",percent=true,points=3.8662999868393,},{base=true,name="Défense",percent=true,points=0.48,},},stat="DODGE",state={auras={HARMFUL={},HELPFUL={{applications=2,icon=132802,name="Bien reposé",points={},spellId=429959,},{applications=0,icon=236296,name="Flammes pourpres",points={},spellId=1328375,},{applications=0,auraInstanceID=47,icon=7808144,name="Avantages du camp",points={32,0,0,},says="Avantages du camp\013\010Obtention des avantages de camp suivants :\013\010\013\010Puits de mana : rend 15 points de mana toutes les 5 s.\013\010\013\010Chaise du camp : chances de coup critique des sorts et attaques augmentées de 2 %.\013\010\013\010\013\0102 \1244heure restante:heures restantes;",spellId=1229741,},{applications=0,icon=135805,name="Feu de camp accueillant",points={},spellId=1229739,},{applications=0,icon=7808147,name="Feu de camp proche",points={},spellId=1283391,},},},class={"Chaman","SHAMAN",7,},enchants={{{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},{{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},[0]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},},items={nil,{class=4,item="item:281290::::::::26:1489::11:::::::",name="Réplique de collier à croissant de lune",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_SPIRIT_SHORT=3,},subclass=0,},{class=4,item="item:4251::::::::26:1489::::::::Player-6842-00727D41:",name="Epaulières d'homme des collines",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=3,ITEM_MOD_STAMINA_SHORT=5,RESISTANCE0_NAME=65,},subclass=2,},{class=4,item="item:154::::::::26:1489::75:::::::",name="Mantelet primitif",quality=1,stats={},subclass=0,},{class=4,item="item:9809:254:::::::26:1489::1:1:12736:1:28:6874:::::",name="Tunique excellente de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=90,},subclass=2,},{class=4,item="item:5609::::::::26:1489::11:::::::",name="Cordelière inébranlable",quality=2,stats={ITEM_MOD_STAMINA_SHORT=3,ITEM_MOD_STRENGTH_SHORT=4,RESISTANCE0_NAME=45,},subclass=2,},{class=4,item="item:9808::::::::26:1489:::1:12736::::::",name="Jambières excellentes de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=79,},subclass=2,},{class=4,item="item:15305::::::::26:1489:::1:12721::::::",name="Chaussures farouches du singe",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_STAMINA_SHORT=3,RESISTANCE0_NAME=51,},subclass=2,},{class=4,item="item:15112:823:::::::26:1489:::1:12733::::::",name="Bracelets rigides de puissance",quality=2,stats={ITEM_MOD_ATTACK_POWER_SHORT=6,RESISTANCE0_NAME=34,},subclass=2,},{class=4,item="item:5629::::::::26:1489::11:::::::",name="Gants poing-de-marteau",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_STRENGTH_SHORT=3,RESISTANCE0_NAME=48,},subclass=2,},{class=4,item="item:11969::::::::26:1489:::1:12733::::::",name="Anneau de jacinthe de puissance",quality=2,stats={ITEM_MOD_ATTACK_POWER_SHORT=12,},subclass=0,},{class=4,item="item:6678::::::::26:1489::11:::::::",name="Anneau de grâce elfique",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=4,ITEM_MOD_STAMINA_SHORT=3,},subclass=0,},nil,nil,{class=4,item="item:5751::::::::26:1489:::::::::",name="Cape d'aile de toile",quality=2,stats={ITEM_MOD_AGILITY_SHORT=5,RESISTANCE0_NAME=20,},subclass=1,},{class=2,item="item:15224::::::::26:1489:::1:12736::::::",name="Ecrasante de défense",quality=2,stats={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=12.777777671814,ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=3,},subclass=4,},{class=4,item="item:15207:255:::::::26:1489::11:::::::",name="Bouclier de renforcement",quality=2,stats={ITEM_MOD_STAMINA_SHORT=2,ITEM_MOD_STRENGTH_SHORT=2,RESISTANCE0_NAME=411,},subclass=6,},{class=4,item="item:263412::::::::26:1489::11:::::::",name="Totem des flammes chargées",quality=2,stats={},subclass=9,},},known={1259719,},level=26,locale="frFR",mana=885,move={0,7,7,4.7222218513489,},moving={falling=false,flying=false,mounted=false,swimming=false,},power={0,"MANA",},race={"Nain","Dwarf",3,},ratings={},stats={{58,58,13,0,},{41,41,14,0,},{69,69,20,0,},{42,42,0,0,},{60,60,13,0,},},talents={{name="Focalisation des flots",rank=5,ranks=5,says={5,},spell=16179,},{name="Frappe foudroyante",rank=5,ranks=5,says={5,},spell=16255,},{name="Dextérité mentale",rank=3,ranks=3,says={100,},spell=415140,},},},value={key="DODGE",parts={{name="Agilité",percent=true,points=3.8662999868393,},{name="Défense",percent=true,points=0.48,},},total=6.0462999343872,},version="0.1.0-dev",},
        {build="71037",expect={gaps={},},gaps={},name="CRITCHANCE, level 26, 2026-11-23 13:47:15 (build 71037)",rows={{base=true,name="Chaman",origin=true,other=true,percent=true,points=1.6999996423721,},{base=true,name="Agilité",percent=true,points=3.8662999868393,},{base=true,name="Compétence (Masse)",percent=true,points=-0.2,},{name="Camp : Chaise du camp",percent=true,points=2,},{name="Frappe foudroyante (Rang 5/5)",percent=true,points=5,},},stat="MELEE_CRIT",state={auras={HARMFUL={},HELPFUL={{applications=2,icon=132802,name="Bien reposé",points={},spellId=429959,},{applications=0,icon=236296,name="Flammes pourpres",points={},spellId=1328375,},{applications=0,auraInstanceID=47,icon=7808144,name="Avantages du camp",points={32,0,0,},says="Avantages du camp\013\010Obtention des avantages de camp suivants :\013\010\013\010Puits de mana : rend 15 points de mana toutes les 5 s.\013\010\013\010Chaise du camp : chances de coup critique des sorts et attaques augmentées de 2 %.\013\010\013\010\013\0102 \1244heure restante:heures restantes;",spellId=1229741,},{applications=0,icon=135805,name="Feu de camp accueillant",points={},spellId=1229739,},{applications=0,icon=7808147,name="Feu de camp proche",points={},spellId=1283391,},},},class={"Chaman","SHAMAN",7,},enchants={{{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},{{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},[0]={{enchantID=0,enchantType=0,hasEnchant=false,},{enchantID=0,enchantType=0,hasEnchant=false,},},},items={nil,{class=4,item="item:281290::::::::26:1489::11:::::::",name="Réplique de collier à croissant de lune",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_SPIRIT_SHORT=3,},subclass=0,},{class=4,item="item:4251::::::::26:1489::::::::Player-6842-00727D41:",name="Epaulières d'homme des collines",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=3,ITEM_MOD_STAMINA_SHORT=5,RESISTANCE0_NAME=65,},subclass=2,},{class=4,item="item:154::::::::26:1489::75:::::::",name="Mantelet primitif",quality=1,stats={},subclass=0,},{class=4,item="item:9809:254:::::::26:1489::1:1:12736:1:28:6874:::::",name="Tunique excellente de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=90,},subclass=2,},{class=4,item="item:5609::::::::26:1489::11:::::::",name="Cordelière inébranlable",quality=2,stats={ITEM_MOD_STAMINA_SHORT=3,ITEM_MOD_STRENGTH_SHORT=4,RESISTANCE0_NAME=45,},subclass=2,},{class=4,item="item:9808::::::::26:1489:::1:12736::::::",name="Jambières excellentes de défense",quality=2,stats={ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=7,RESISTANCE0_NAME=79,},subclass=2,},{class=4,item="item:15305::::::::26:1489:::1:12721::::::",name="Chaussures farouches du singe",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_STAMINA_SHORT=3,RESISTANCE0_NAME=51,},subclass=2,},{class=4,item="item:15112:823:::::::26:1489:::1:12733::::::",name="Bracelets rigides de puissance",quality=2,stats={ITEM_MOD_ATTACK_POWER_SHORT=6,RESISTANCE0_NAME=34,},subclass=2,},{class=4,item="item:5629::::::::26:1489::11:::::::",name="Gants poing-de-marteau",quality=2,stats={ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_STRENGTH_SHORT=3,RESISTANCE0_NAME=48,},subclass=2,},{class=4,item="item:11969::::::::26:1489:::1:12733::::::",name="Anneau de jacinthe de puissance",quality=2,stats={ITEM_MOD_ATTACK_POWER_SHORT=12,},subclass=0,},{class=4,item="item:6678::::::::26:1489::11:::::::",name="Anneau de grâce elfique",quality=2,stats={ITEM_MOD_SPIRIT_SHORT=4,ITEM_MOD_STAMINA_SHORT=3,},subclass=0,},nil,nil,{class=4,item="item:5751::::::::26:1489:::::::::",name="Cape d'aile de toile",quality=2,stats={ITEM_MOD_AGILITY_SHORT=5,RESISTANCE0_NAME=20,},subclass=1,},{class=2,item="item:15224::::::::26:1489:::1:12736::::::",name="Ecrasante de défense",quality=2,stats={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=12.777777671814,ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=3,},subclass=4,},{class=4,item="item:15207:255:::::::26:1489::11:::::::",name="Bouclier de renforcement",quality=2,stats={ITEM_MOD_STAMINA_SHORT=2,ITEM_MOD_STRENGTH_SHORT=2,RESISTANCE0_NAME=411,},subclass=6,},{class=4,item="item:263412::::::::26:1489::11:::::::",name="Totem des flammes chargées",quality=2,stats={},subclass=9,},},known={1259719,},level=26,locale="frFR",mana=885,move={0,7,7,4.7222218513489,},moving={falling=false,flying=false,mounted=false,swimming=false,},power={0,"MANA",},race={"Nain","Dwarf",3,},ratings={},stats={{58,58,13,0,},{41,41,14,0,},{69,69,20,0,},{42,42,0,0,},{60,60,13,0,},},talents={{name="Focalisation des flots",rank=5,ranks=5,says={5,},spell=16179,},{name="Frappe foudroyante",rank=5,ranks=5,says={5,},spell=16255,},{name="Dextérité mentale",rank=3,ranks=3,says={100,},spell=415140,},},},value={channel="m",key="MELEE_CRIT",parts={{name="Agilité",percent=true,points=3.8662999868393,},{name="Compétence (Masse)",percent=true,points=-0.2,},},total=12.366299629211,},version="0.1.0-dev",},
    }
    local function classRow(case)
        local ok, list = replay(case)
        for _, e in ipairs(ok and list or {}) do
            if e.origin then
                return e
            end
        end
    end
    for _, case in ipairs(seenCases) do
        local named = classRow(case)
        local other = ns.DeepCopy(case)
        other.value.total = other.value.total + 0.3
        local asked = classRow(other)
        expect(named and not named.asks and named.tip and asked and asked.asks,
            case.stat .. ": the shaman's share of 1.7 % is asked, or one of 2.0 % named: " .. tostring(named and named.asks)
            .. " / " .. tostring(asked and asked.asks))
    end
end

-- A class that blocks, with too little strength for a point and no shield: no point taken off (the game's 0 has none
-- to lose; Tried.BLOCKERS)
do
    local weak = ns.DeepCopy(OTHER)
    weak.class, weak.stats[1] = { "Chaman", "SHAMAN", 7 }, { 15, 15, 0, 0 }
    local undo = F.Replay(weak)
    changed()
    local ok, rows = pcall(Stats.SourcesOf, STAT.BLOCKVALUE, true)
    undo()
    changed()
    local based = not ok
    for _, e in ipairs(ok and rows or {}) do
        based = based or e.name == L.STAT_BASE
    end
    expect(not based, "a shaman of 15 strength and no shield has a point taken off its block value: " .. tostring(rows))
    -- the same, the gear's own block value giving the game's figure some: the point taken off (the game's 4 of 5)
    local shieldBlock = GetShieldBlock
    GetShieldBlock = function()
        return 4
    end
    undo = F.Replay(weak)
    changed()
    ok, rows = pcall(Stats.SourcesOf, STAT.BLOCKVALUE, true)
    undo()
    changed()
    GetShieldBlock = shieldBlock
    based = false
    for _, e in ipairs(ok and rows or {}) do
        based = based or e.name == L.STAT_BASE
    end
    expect(based, "a shaman of 15 strength whose gear alone gives a block value keeps its point: " .. tostring(rows))
end

-- None kept in a fight: the game hides the values, and the line says so.
F.combat = true
local before = #kept()
slash("stats")
F.combat = false
expect(#kept() == before and printed(L.HIDDEN_IN_FIGHT), "/kh stats keeps cards in a fight, or doesn't say why not")

-- The newest MAX alone, and the states they're read in (stamina counted 5 more than the game gives, each time with
-- another base), no /kh stats among them.
F.auras.HELPFUL, F.weaponEnchants, F.talents, F.known, F.enchants[9] = {}, {}, {}, {}, nil
changed()
KaLiHUDDevDB.statChecks = nil
for k = 1, StatCheck.MAX + 3 do
    stats[3] = { 100 + k, 100 + k, 5, 0 }
    card("STAMINA")
end
local last = 0
for _, e in ipairs(kept()) do
    last = math.max(last, (e.value and e.value.numbers or {})[2] or 0)
end
expect(#kept() == StatCheck.MAX and #keptOf("STAMINA") == StatCheck.MAX and last == 103 + StatCheck.MAX
    and ns.Count(KaLiHUDDevDB.statChecks.states) == StatCheck.MAX,
    "more cards kept than the newest " .. StatCheck.MAX .. ": " .. #kept())

-- Past MAX, the cards that account for all of it go first, the last /kh stats' staying whole (the review of
-- 2026-11-23: each /kh stats kept a card a value, and the third pushed out the first card that couldn't account for
-- its figure). One that can't, then three /kh stats of twenty cards that can, each of another moment: it stays, with
-- the last twenty, and the newest of the others.
KaLiHUDDevDB.statChecks = nil
stats[3] = { 100, 100, 5, 0 }
card("STAMINA")
local gap, store = kept()[1], KaLiHUDDevDB.statChecks
for batch = 1, store and 3 or 0 do
    store.asks = batch
    for i = 1, 20 do
        StatCheck.Note(STAT.STRENGTH, { { name = "Pierre " .. batch .. "-" .. i, points = i, base = true } }, nil, batch,
            { level = batch })
    end
end
local lastAsked, stillThere = 0, false
for _, e in ipairs(kept()) do
    lastAsked, stillThere = lastAsked + (e.asked == 3 and 1 or 0), stillThere or e == gap
end
expect(gap and #kept() == StatCheck.MAX and stillThere and lastAsked == 20,
    "a card that can't account for its figure is pushed out by cards that can, or the last /kh stats isn't whole: "
    .. #kept() .. " kept, the gap " .. tostring(stillThere) .. ", " .. lastAsked .. " of the last /kh stats")
-- More cards that can't account for it than MAX: a /kh stats after them is kept whole all the same.
for k = 1, StatCheck.MAX + 5 do
    stats[3] = { 200 + k, 200 + k, 5, 0 }
    card("STAMINA")
end
local values = 0
for _, s in ipairs(Stats.LIST) do
    values = values + (s.sources and Stats.SourcesOf(s, true) and 1 or 0)
end
slash("stats")
local latest, ofLatest = KaLiHUDDevDB.statChecks.asks, 0
for _, e in ipairs(kept()) do
    ofLatest = ofLatest + (e.asked == latest and 1 or 0)
end
expect(#kept() == StatCheck.MAX and values > 10 and ofLatest == values,
    "a /kh stats past MAX cards that can't account for their figure isn't kept whole: " .. ofLatest .. " / " .. values)

-- /kh clear empties them, with the errors.
slash("clear")
expect(KaLiHUDDevDB.statChecks == nil and StatCheck.Count() == 0, "/kh clear leaves the cards kept")
UnitStat = unitStat
