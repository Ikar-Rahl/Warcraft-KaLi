-- KaLi HUD's attributes: the lines in the hub, read again on the game's events. Its head takes what it uses of the
-- files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Hub, Infos, Stats, PREFIX, LIST = Shared.Hub, Shared.Infos, Shared.Stats, Shared.PREFIX, Shared.LIST
local MOVE, read, Tried, TIER, numeral = Shared.MOVE, Shared.read, Shared.Tried, Shared.TIER, Shared.numeral
local tallyWith, plainText, showCard = Shared.tallyWith, Shared.plainText, Shared.showCard
local pinnedStat, pin, redraw = Shared.pinnedStat, Shared.pin, Shared.redraw
local hitBy, critBy, hasteBy, STAT_BY_KEY = Shared.hitBy, Shared.critBy, Shared.hasteBy, Shared.STAT_BY_KEY

-- Lines retired whose copies on the bar stay as they were (Ikar 2026-11-30, "fix the 6": nothing of the player's
-- dropped): the hit, the crit and the haste, the sheet's best of the three kinds of attack, a line each kind since;
-- a bonus against a creature type, its attack power's and its spells' a line each since. Each its own name and the
-- figure of the line `resolve` gives now, that line's card on hover and kept open; out of the folder.
Tried.ALIASES = {}
function Tried.Alias(key, name, lines, resolve, available)
    local a = { key = key, item = PREFIX .. key, name = name, resolve = resolve, available = available }
    for _, s in ipairs(lines) do
        s.aliases = s.aliases or {}
        s.aliases[#s.aliases + 1] = a
    end
    Tried.ALIASES[#Tried.ALIASES + 1] = a
end
-- (the sheet's best of the three, PaperDollFrame_SetHitChance's, _SetCritChance's and _SetHaste's: the melee's where
-- they are the same, then the ranged one's)
for _, k in ipairs({ { "HITCHANCE", hitBy }, { "CRITCHANCE", critBy }, { "HASTE", hasteBy } }) do
    local kinds = {}
    for _, s in ipairs(LIST) do
        if s.of == k[1] then
            kinds[s.channel] = s
        end
    end
    Tried.Alias(k[1], kinds.m.name, { kinds.m, kinds.r, kinds.s }, function()
        local m, r, s = k[2]()
        if type(m) ~= "number" or type(r) ~= "number" or type(s) ~= "number" or (m >= r and m >= s) then
            return kinds.m
        end
        return r >= s and kinds.r or kinds.s
    end)
end
-- (its attack power's line, or its spells' where it has none)
for _, c in ipairs(Tried.CREATURES) do
    local power, spells = STAT_BY_KEY["VS_AP_" .. c[1]], STAT_BY_KEY["VS_SPELLS_" .. c[1]]
    Tried.Alias("VS_" .. c[1], power.name, { power, spells }, function()
        return (power.had or not spells.had) and power or spells
    end, function()
        return power.available() or spells.available()
    end)
end

-- An item of the hub a line each, a retired line's too: its hover the card of the line it shows (`line()`), in place
-- of a tooltip, a left click keeping it open; whether it shows, what the hub was last told kept (Tried.Availability).
local function addItem(o, item, line, home, order)
    Hub.Add(item, {
        type = "data source", text = "", category = "stats", home = home, atlas = o.atlas, icon = o.icon,
        available = o.available and function()
            o.told = o.available() == true
            return o.told
        end,
        OnEnter = function(owner)
            local s = line()
            -- (not beside the card kept open of the same value, which says the same)
            if not (pinnedStat[s.key] and ns.StatCard.Pinned(s.key)) then
                showCard(owner, s)
            end
        end,
        OnLeave = function()
            ns.StatCard.Hide()
        end,
        OnClick = function(owner, button)
            if button == "LeftButton" then
                ns.SafeCall(pin, owner, line())
            end
        end,
    }, "hidden", order)
end
for i, s in ipairs(LIST) do
    s.item = PREFIX .. s.key
    addItem(s, s.item, function() return s end, not s.retired and "stats" or nil, 200 + i)
end
for i, a in ipairs(Tried.ALIASES) do
    addItem(a, a.item, a.resolve, nil, 200 + #LIST + i)
end

-- (a stat whose thresholds raised an error: not asked again this session, as a reading that failed)
local brokenCaps = {}
-- A line's numeral (numeral's), worked out again only when its value or what its thresholds stand on beside has
-- changed: the level, a skill, the gear, a hand's skill line (Tried.thresholds); never again for a line whose
-- thresholds count for none (`unnumbered`, the white hits'). The profile of
-- 2026-11-27: each of the sheet's events, and each line a hover drew, worked the ten lines' thresholds out again at
-- four levels, 45 KB an event. Its tail, « II » in gold after the value, made once.
-- (how many worked out, for the tests: hud/tools/lua/scenarios/kept.lua)
Stats.numerals = 0
function Tried.Numeral(s)
    Stats.numerals = Stats.numerals + 1
    local caps = s.caps(true)
    if caps and caps.unnumbered then
        s.unnumbered = true
    end
    return numeral(caps)
end
Tried.tails = {}
function Tried.Tail(mark)
    local tail = Tried.tails[mark]
    if not tail then
        tail = " " .. Infos.Color(mark, TIER)
        Tried.tails[mark] = tail
    end
    return tail
end
-- Each read again; one the game hides now keeps its last text, its name and a dash until it has one (a reload in a
-- fight).
-- The line wears, after its value, the numeral of the highest level of enemy whose thresholds it reaches (Ikar
-- 2026-11-20: "chiffre romain"), in gold; none for one that reaches none, or has none. With what is tried, its figure
-- what it would be (Tried.Line), once worked out: till then the line stays as it was (`work`: worked out now); worked
-- out again once the line reads otherwise (the speed's, read each second with no event of the game's: in the water,
-- what it would be running is no longer it). `known`: its text, read already (update's), false for none.
-- (the text of the item of `s`, `full` its name and figure; the same figure, `text` and the numeral's `tail`, after
-- their own names on the retired lines that show it now, Tried.ALIASES, written again only where it changed: the lean
-- scenario's budget)
function Tried.SetText(s, full, text, tail)
    Hub.Set(s.item, "text", full)
    for _, a in ipairs(s.aliases or Tried.NONE) do
        if a.resolve() == s and (a.text ~= text or a.tail ~= tail or a.shows ~= s) then
            a.text, a.tail, a.shows = text, tail, s
            local own = a.name()
            Hub.Set(a.item, "label", own)
            Hub.Set(a.item, "text", own .. " " .. text .. tail)
        end
    end
end
local setText = Tried.SetText
local function updateOne(s, work, known)
    local text, name = known, s.name()
    if text == nil then
        text = read(s)
    end
    Hub.Set(s.item, "label", name)
    -- (an icon that follows what is worn: the wand's school's, Tried.WandIcon)
    if s.iconOf then
        Hub.Set(s.item, "icon", s.iconOf())
    end
    if text then
        local mark
        if s.caps and not s.unnumbered and not brokenCaps[s.key] then
            if s.capsText == text and s.capsAt == Tried.thresholds then
                mark = s.capsMark
            else
                local ok, got = ns.SafeCall(Tried.Numeral, s)
                brokenCaps[s.key] = not ok or nil
                mark = ok and got or nil
                s.capsText, s.capsAt, s.capsMark = text, Tried.thresholds, mark
            end
        end
        local tail = mark and Tried.Tail(mark) or ""
        -- (the line as it is: said again once what is tried has gone, and while a fight hides the value)
        local line = name .. " " .. text .. tail
        if line ~= s.line then
            Tried.lines[s.key] = nil
        end
        s.line, s.lineText, s.lineTail = line, text, tail
        local would = Tried.Line(s, work)
        if would == Tried.WAIT then
            Tried.Queue(s)
        elseif would then
            setText(s, name .. " " .. would .. tail, would, tail)
        else
            setText(s, line, text, tail)
        end
    elseif s.line then
        setText(s, s.line, s.lineText, s.lineTail)
    else
        setText(s, name .. " —", "—", "")
    end
end
-- (each worked out in its frame, drawn together once all are, `worked`: the folder laid out once a hover, where each
-- frame's lines had laid it out again, seven times; the profile of 2026-11-26)
Tried.worked = {}
function Tried.Pass()
    for _ = 1, Tried.PER_FRAME do
        local s = table.remove(Tried.queue, 1)
        if not s then
            break
        end
        Tried.queued[s.key] = nil
        Tried.Line(s, true)
        Tried.worked[#Tried.worked + 1] = s
    end
    if Tried.queue[1] then
        ns.Later("stat lines", Tried.Pass)
        return
    end
    for _, s in ipairs(Tried.worked) do
        updateOne(s)
    end
    wipe(Tried.worked)
end

-- What the lines would say is worked out again only when a value has changed: the bags' and the auras' events come
-- often while an item is under the pointer, most of them changing none (a stack split, a buff of nothing the sheet
-- shows). Each value read once.
-- Lowered in red, every line (Ikar 2026-11-26: "All lowering should be red"): where the game splits a value, the
-- sheet's own rule (the attributes, the attack powers, the defence: `numbers`; the hands; the lines of a share and
-- points theirs); every other red where one of its sources lowers it (a debuff, a stance's or a talent's malus, an
-- item's), the game's own sheet drawing armour and resistances green when raised and never red. Which lines, worked
-- out again as the values change, out of a fight (kept in it, the auras hidden then): `lowered`.
Tried.lowered = {}
function Tried.Lowers(s)
    -- (the threat, neither better nor worse lowered, never red: Tried.NEUTRAL; the values lower is better are dual
    -- lines, their own colours DualText's)
    if not s.sources or s.dual or s.numbers or Stats.IsRegen(s) or Tried.WayOf(s.key) == "neutral" then
        return false
    end
    -- (its tally, kept; the profile of 2026-11-27, each change of a value read every line's sources anew, a hundred KB)
    for _, e in ipairs((tallyWith(s, nil))) do
        if not (e.base or e.other or e.mistake or e.idle) and type(e.points) == "number" and e.points < 0 then
            return true
        end
    end
    return false
end
function Tried.Lowering()
    local changed = false
    for _, s in ipairs(LIST) do
        local ok, lowers = pcall(Tried.Lowers, s)
        lowers = ok and lowers or nil
        changed = changed or (Tried.lowered[s.key] ~= lowers)
        Tried.lowered[s.key] = lowers
    end
    return changed
end
function Stats.Lowered(s, text)
    if type(text) == "string" and Tried.lowered[s.key] then
        return Infos.Color(plainText(text), Infos.BAD)
    end
    return text
end

-- Each line's text as last read (`texts`), and the generation the lines were drawn at (`drawn`): where no text has
-- changed and nothing they stand on, nothing is drawn again (most of the sheet's events: the profile of 2026-11-27,
-- each had drawn every line again, its numeral worked out anew, every card kept open drawn again).
Tried.texts = {}
local function update()
    -- (the values read again: what a pass kept let go, Tried.Kept)
    Tried.NewPass()
    local texts, changed = Tried.texts, Tried.drawn ~= Tried.generation
    for i, s in ipairs(LIST) do
        local text = read(s) or false
        if texts[i] ~= text then
            texts[i], changed = text, true
        end
    end
    if not changed then
        return
    end
    -- (what the game does as one thing comes or goes, held against the cards: Measure.lua)
    ns.Measure.Moved()
    Tried.Forget()
    -- (which lines a source lowers, read again: each line read again where that changed)
    if not ns.InCombat() and Tried.Lowering() then
        for i, s in ipairs(LIST) do
            texts[i] = read(s) or false
        end
    end
    for i, s in ipairs(LIST) do
        updateOne(s, nil, texts[i])
    end
    Tried.drawn = Tried.generation
    redraw()
end
-- (a spell's words arrived, which a source is held against: Words.lua)
function Shared.reread()
    Tried.Changed()
    update()
end
-- (an option changed that changes how they read, UI/Options.lua's: all of it read anew)
Stats.Refresh = function()
    Tried.NewWorld()
    update()
end

-- The movement speed changes with a mount, the water, which no event of the sheet's says: read again each second too,
-- as the sheet does while it shows (its OnUpdate).
Infos.Updates(function()
    updateOne(MOVE)
end, nil, 1)

-- All read again on each of the sheet's events (PaperDollFrame_OnLoad) that can change one: a buff or a debuff come or
-- gone (UNIT_AURA: a chance, a haste or a regeneration changes with no other event), talents, gear, the quiver's
-- arrows (BAG_UPDATE), the level; with the power's kind, the form, the skills, the fight's end; a weapon's oil or
-- stone put on or worn off (WEAPON_ENCHANT_CHANGED, WEAPON_SLOT_CHANGED: the buff frame's own, Blizzard_BuffFrame's
-- BuffFrame.lua; till 2026-11-27 its sources' lines followed it at the next event); a pet called or gone (UNIT_PET).
Infos.Updates(update, {
    "PLAYER_ENTERING_WORLD", "UNIT_STATS", "UNIT_AURA", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
    "UNIT_ATTACK_POWER", "UNIT_RANGED_ATTACK_POWER", "UNIT_DAMAGE", "UNIT_RANGEDDAMAGE", "UNIT_ATTACK_SPEED",
    "UNIT_ATTACK", "UNIT_SPELL_HASTE", "UNIT_RESISTANCES", "UNIT_LEVEL", "COMBAT_RATING_UPDATE", "SPELL_POWER_CHANGED",
    "PLAYER_DAMAGE_DONE_MODS", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
    "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_SHAPESHIFT_FORM", "SKILL_LINES_CHANGED",
    "PLAYER_REGEN_ENABLED", "WEAPON_ENCHANT_CHANGED", "WEAPON_SLOT_CHANGED", "UNIT_PET",
})
