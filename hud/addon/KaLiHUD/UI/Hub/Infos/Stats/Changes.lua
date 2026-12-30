-- KaLi HUD's attributes: where a value's changes come from: what is tried, the gear, the auras. Its head takes what it
-- uses of the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, ceil, floor = Shared.Format, Shared.Infos, Shared.L, Shared.ceil, Shared.floor
local Stats, G, SOURCES, Words = Shared.Stats, Shared.G, Shared.SOURCES, Shared.Words

-- ---------- Where a value's changes come from ----------

-- The gear's slots, the head to the tabard (Blizzard_FrameXMLBase's INVSLOT_HEAD, INVSLOT_TABARD; its
-- INVSLOT_LAST_EQUIPPED another game mode's own).
local FIRST_SLOT, LAST_SLOT = 1, 19
local FILTERS = { "HELPFUL", "HARMFUL" }

-- What is tried on the values, in one table, every file of the attributes' own: `would`, what would be, the card kept
-- open trying what is under the pointer (wouldBe, far below) by reading a value's sources a second time with it set,
-- through which the gear's links, the attributes and the talents are read (nil but during that second reading);
-- `what`, what is under the pointer now, tried on the cards kept open and on the lines that show (try, far below);
-- `leaned`, the attributes a value's readings ask for while what it would be is worked out (wouldBe): what it stands
-- on, whose change that can't be said is its own question, and no other value's (nil but then). The lines' own far
-- below.
local Tried = {}
-- An attribute's value, the one tried's change on it while what would be is read.
local function attribute(i)
    if Tried.leaned then
        Tried.leaned[i] = true
    end
    local _, effective = ns.Plain(UnitStat("player", i))
    return effective and effective + (Tried.would and Tried.would.attributes and Tried.would.attributes[i] or 0)
end
local function wornLink(slot)
    local link = Tried.would and Tried.would.links and Tried.would.links[slot]
    if link ~= nil then
        return link or nil
    end
    return GetInventoryItemLink("player", slot)
end

-- What a pass of readings asks the game, asked once (the profile of 2026-11-26: a hover's lines read the character
-- whole some 150 times, each worn item's stats, kind and name and every aura asked again each time, megabytes a
-- hover): kept by kind and key (`pass`), let go as what is tried changes and as the values are read again. What the
-- character is stands longer (`world`, the kinds of Tried.WORLD: the worn items, their links, kinds and stats, the
-- auras, the quiver; and the tallies its sources alone make, tallyWith): kept from one reading to the next, let go on
-- the events that change it, an aura's, a bag's and the inventory's only where what they may change differs
-- (Tried.Check). The profile of 2026-11-27: each of the sheet's events read all of it again, 160 KB, most of them
-- changing none of it. `make(key)` gives what is kept; nil kept as false. While what is tried is read (Tried.would),
-- the world's is read, what it hasn't kept for the pass alone (an item tried, the gear with it).
Tried.pass, Tried.world, Tried.stale, Tried.generation = {}, {}, {}, 0
-- (what each spell does, read once: Tried.EffectsOf)
Tried.parsed = {}
-- The classes whose block value is the strength's 20th less 1, with a shield or without, the whole cut (Rules.lua's
-- BLOCKERS); a figure of their own for the other classes.
Tried.BLOCKERS = ns.RULES.BLOCKERS.classes
-- A class's own share of a chance, what the game's figure leaves once all else is named (the game gives it not apart:
-- baseRows asks it), seen the same at every level read: named without its question where the leftover is it, to the
-- hundredth (Ikar 2026-11-27, of the cards' question marks: "Same for the other question marks"; Rules.lua's
-- CLASS_PART). Others asked until read (`m` the melee's channel).
Tried.CLASS_PART = ns.RULES.CLASS_PART.classes
function Tried.Confirm(rows, spec, channel, rest)
    local row = rows[1]
    local _, classFile = UnitClass("player")
    local seen = Tried.CLASS_PART[classFile]
    local v = seen and (spec == SOURCES.DODGE and seen.DODGE or spec == SOURCES.CRITCHANCE and channel and seen[channel])
    if row and row.asks and type(v) == "number" and type(rest) == "number" and math.abs(rest - v) < 0.005 then
        row.asks = nil
        row.tip = { lines = { string.format(L.STAT_CLASS_PART_TIP, row.name, Format.PercentOf(v, 1)) } }
        return
    end
    -- A skill the card can't say the share of (Tried.UnreadSkill; nothing to shoot with too, where the fists'
    -- skill doesn't leave the class's own share): what's left is the class's share and that skill's together, named so,
    -- and never the addon's mistake below 0 (`measured`; a paladin's ranged critical strike had been « Erreur de
    -- l'add-on -1.26 » at level 10, its melee's -0.22 with a fishing pole in hand: the probe, 2026-12-20).
    local unread = row and spec == SOURCES.CRITCHANCE
        and (Tried.UnreadSkill(channel) or channel == "r" and Tried.SkillLineOf(18) == nil and "ranged")
    if unread then
        local pole = unread == "pole"
        row.name = string.format(pole and L.STAT_CLASS_POLE or L.STAT_CLASS_NO_RANGED, row.name)
        local why = string.format(pole and L.STAT_WHY_POLE or L.STAT_WHY_NO_RANGED, row.name)
        row.asks, row.tip, row.measured = why, { lines = { why } }, true
    end
end
Tried.WORLD = { stats = true, link = true, kinds = true, auras = true, quiver = true, enchanted = true, gear = true,
    shield = true }
function Tried.NewPass()
    -- (each kind's table kept, emptied: made anew at each pass, the profile of 2026-11-27)
    for _, bucket in pairs(Tried.pass) do
        wipe(bucket)
    end
    Tried.Check()
end
function Tried.Kept(kind, key, make)
    local world = Tried.WORLD[kind]
    local bucket = world and Tried.world[kind]
    local v = bucket and bucket[key]
    if v ~= nil then
        return v
    end
    local store = (world and not Tried.would) and Tried.world or Tried.pass
    bucket = store[kind]
    if not bucket then
        bucket = {}
        store[kind] = bucket
    end
    v = bucket[key]
    if v == nil then
        v = make(key)
        if v == nil then
            v = false
        end
        bucket[key] = v
    end
    return v
end
-- What the sources stand on besides the gear and the auras changed (the talents, the spells known, the form, a fight
-- begun or ended, a weapon's oil or stone): the tallies let go, and the lines drawn again (`generation`: the update's,
-- Tried.drawn). What the lines' thresholds stand on beside their own values changed (the level, a skill, the gear, the
-- skill line a hand counts): their numerals worked out again too (`thresholds`, Tried.Numeral's).
Tried.thresholds = 0
function Tried.Changed()
    Tried.world.tallies = nil
    Tried.generation = Tried.generation + 1
end
function Tried.Rethreshold()
    Tried.thresholds = Tried.thresholds + 1
    Tried.Changed()
end
-- The gear changed, or what the game says of a worn item (its info arrived), or the world entered: all of it let go;
-- and where this instance's difficulty is another than the last's, what each spell does (Tried.EffectsOf: some have
-- figures of their own in a raid of forty).
function Tried.NewWorld()
    local difficulty = select(3, ns.Plain(GetInstanceInfo())) or 0
    if difficulty ~= Tried.difficulty then
        Tried.difficulty = difficulty
        wipe(Tried.parsed)
    end
    wipe(Tried.world)
    wipe(Tried.stale)
    wipe(Tried.updated)
    Tried.Rethreshold()
    -- (the form and the hands' skill lines the thresholds now stand on, for the form's next event: Tried.FormChanged)
    Tried.form = ns.Call(GetShapeshiftFormID) or 0
    Tried.mainLine, Tried.rangedLine = Tried.SkillLineOf(16), Tried.SkillLineOf(18)
end
-- A form taken or left (a stance, the stealth, a druid's), the game's event for others too: what it changes, the
-- thresholds where a hand's skill line changes with it (a druid's forms').
function Tried.FormChanged()
    local form = ns.Call(GetShapeshiftFormID) or 0
    if form == Tried.form then
        return
    end
    Tried.form = form
    local main, ranged = Tried.SkillLineOf(16), Tried.SkillLineOf(18)
    if main ~= Tried.mainLine or ranged ~= Tried.rangedLine then
        Tried.mainLine, Tried.rangedLine = main, ranged
        Tried.Rethreshold()
    else
        Tried.Changed()
    end
end
for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    ns.On(event, Tried.NewWorld)
end
-- What the game says of an item arrived: all of it read again where the item is a worn one. (The game sends it for
-- every item any addon asks it about, an auction house's by the hundred, and each had let all of it go, read again at
-- the next reading the same as it was.)
function Tried.InfoArrived(_, item)
    for slot = 0, LAST_SLOT do
        if GetInventoryItemID("player", slot) == item then
            Tried.NewWorld()
            return
        end
    end
end
ns.On("GET_ITEM_INFO_RECEIVED", Tried.InfoArrived)
-- (a skill's: Tried.SkillsChanged, below)
ns.On("PLAYER_LEVEL_UP", Tried.Rethreshold)
-- (a fight begun or ended changes none of it: the sources none in one, tallyWith's, what it changed checked at its
-- end, the auras', the gear's and the form's events and Tried.Check)
for _, event in ipairs({ "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
    "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED", "WEAPON_ENCHANT_CHANGED", "WEAPON_SLOT_CHANGED" }) do
    ns.On(event, Tried.Changed)
end
-- (the spells': where the passives the sources count are others alone, Tried.SamePassives, below)
ns.On("UPDATE_SHAPESHIFT_FORM", Tried.FormChanged)
-- (the character's own, the game told to send its alone: Infos.OnPlayer)
Infos.OnPlayer("UNIT_LEVEL", Tried.Rethreshold)
-- (a pet called or gone: Lone Wolf's, « p », OtherSources.lua)
Infos.OnPlayer("UNIT_PET", Tried.Changed)
-- (a house entered or left, where something worn counts outdoors alone: « o », Tried.Met, which says it was asked)
function Tried.UnderTheSky()
    if Tried.outdoors ~= nil and ns.Call(IsOutdoors) ~= Tried.outdoors then
        Tried.outdoors = nil
        Tried.Changed()
    end
end
for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
    ns.On(event, Tried.UnderTheSky)
end
-- (an aura's event: the auras it says were updated, its updateInfo's (UnitConstantsDocumentation's
-- UnitAuraUpdateInfo), compared alone, Tried.Check: a buff's time renewed reads that buff alone, as the game's own
-- aura frames read them (Blizzard_ManagedAuraContainer's ProcessUnitAuraUpdate); all of them where it says one came or
-- went, or the list anew, or where it can't be read: in a fight, or nil, the game hiding it (ns.Payload: a hidden
-- isFullUpdate tested here was a player's error, 2026-12-06))
Tried.updated = {}
Infos.OnPlayer("UNIT_AURA", function(_, _, info)
    local stale = Tried.stale
    if stale.auras then
        return
    end
    if ns.InCombat() or type(info) ~= "table" or info.isFullUpdate
        or next(info.addedAuras or Tried.NONE) or next(info.removedAuraInstanceIDs or Tried.NONE) then
        stale.auras = true
        return
    end
    for _, id in ipairs(info.updatedAuraInstanceIDs or Tried.NONE) do
        Tried.updated[id] = true
        stale.updated = true
    end
end)
Infos.OnPlayer("UNIT_INVENTORY_CHANGED", function()
    Tried.stale.gear = true
end)
ns.On("BAG_UPDATE", function()
    Tried.stale.quiver = true
end)
-- What an aura's, a bag's or the inventory's event may have changed, read again at the next reading and compared with
-- what is kept: let go where it differs (most change nothing the sources read: a buff's time, a stack moved, the
-- durability). Nothing read where nothing is kept, nor in a fight: the auras hidden there, it is checked at its end.
function Tried.Check()
    local stale, world = Tried.stale, Tried.world
    if not next(stale) or ns.InCombat() then
        return
    end
    local gear = stale.gear and world.gear and world.gear[Tried.NONE]
    if gear then
        for slot = FIRST_SLOT, LAST_SLOT do
            if (gear[slot] and gear[slot].link) ~= GetInventoryItemLink("player", slot) then
                Tried.NewWorld()
                return
            end
        end
    end
    local auras = world.auras and world.auras[1]
    if auras and (stale.auras or stale.updated and not Tried.SameUpdated(auras)) then
        local now = Tried.ReadAuras()
        if not Tried.SameAuras(auras, now) then
            world.auras[1] = now
            Tried.Changed()
        end
    end
    wipe(Tried.updated)
    -- (none kept as false: no quiver now as then is no change)
    local kept = world.quiver
    if stale.quiver and kept and kept[1] ~= nil then
        local quiver, link, slot = kept[1], Tried.QuiverAt()
        if link ~= (quiver and quiver[1] or nil) or slot ~= (quiver and quiver[2] or nil) then
            kept[1] = link and { link, slot } or false
            Tried.Changed()
        end
    end
    wipe(stale)
end
-- Whether two readings of an aura are the same for the sources: the same spell, instance, stacks and points (the
-- game's tables new at each reading); never one whose tooltip names hidden ones (Stats.HiddenParts: the camp's, its
-- text may change alone). Of the auras: each, in the same order.
function Tried.SameAura(x, y)
    if type(y) ~= "table" or x.spellId ~= y.spellId or x.auraInstanceID ~= y.auraInstanceID
        or x.applications ~= y.applications or ns.HIDDEN_PARTS and ns.HIDDEN_PARTS[x.spellId] then
        return false
    end
    local p, q = x.points, y.points
    if type(p) == "table" and type(q) == "table" then
        if #p ~= #q then
            return false
        end
        for k = 1, #p do
            if p[k] ~= q[k] then
                return false
            end
        end
        return true
    end
    return p == q
end
function Tried.SameAuras(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if not Tried.SameAura(a[i], b[i]) then
            return false
        end
    end
    return true
end
-- Whether the auras an event said were updated are each the same as kept (Tried.updated, by instance): each read
-- alone (GetAuraDataByAuraInstanceID); one not kept, or the game without the call (ns.Call's nil), no.
function Tried.SameUpdated(auras)
    local found = 0
    for _, aura in ipairs(auras) do
        local id = aura.auraInstanceID
        if id and Tried.updated[id] then
            local now = C_UnitAuras and ns.Plain(ns.Call(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id))
            if not Tried.SameAura(aura, now) then
                return false
            end
            found = found + 1
        end
    end
    local asked = 0
    for _ in pairs(Tried.updated) do
        asked = asked + 1
    end
    return found == asked
end
-- An item's stats by its link (C_Item.GetItemStats'), kept for the pass.
function Tried.Stats(link)
    return link and Tried.Kept("stats", link, C_Item.GetItemStats) or nil
end
-- What an item's link says: its id, its permanent enchantment, its own spells while worn (Data/Effects.lua's
-- ITEM_SPELLS), kept for the pass.
function Tried.ReadLink(link)
    local id = tonumber(link:match("item:(%-?%d+)"))
    local info = { id = id, enchant = tonumber(link:match("item:%-?%d+:(%d+)")), spells = {} }
    for spell in (id and ns.ITEM_SPELLS and ns.ITEM_SPELLS[id] or ""):gmatch("%d+") do
        info.spells[#info.spells + 1] = tonumber(spell)
    end
    return info
end
function Tried.LinkInfo(link)
    return Tried.Kept("link", link, Tried.ReadLink)
end
-- What each slot holds with what is tried in place (the key, Tried.would's table or Tried.NONE: Tried.would as it is
-- while read): its link, its stats, what its link says, its set; nothing for an empty slot. With what is tried, a slot
-- it leaves as it is the worn one's own (Tried.WornGear).
function Tried.Gear(key)
    local worn = key ~= Tried.NONE and Tried.WornGear() or nil
    local gear = {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local link = wornLink(slot)
        local g = worn and worn[slot]
        if g and g.link == link then
            gear[slot] = g
        elseif link then
            local _, _, set = Tried.ItemKind(link)
            gear[slot] = { link = link, stats = Tried.Stats(link), info = Tried.LinkInfo(link), set = set }
        end
    end
    return gear
end
-- The gear worn, kept while it is (Tried.world).
function Tried.WornGear()
    local was = Tried.would
    Tried.would = nil
    local ok, gear = pcall(Tried.Kept, "gear", Tried.NONE, Tried.Gear)
    Tried.would = was
    if not ok then
        error(gear, 0)
    end
    return gear
end
-- The character's auras under a filter that the game lets an addon read, in its order, one it hides passed over:
-- for i, aura in Tried.PlayerAuras, filter, 0 do. One it hides isn't asked for: the game refuses it outright, an error
-- and not a hidden value ("Auras cannot be accessed when secret while tainted": RequiresUnitAuraAccess, in Ikar's
-- error log of 2026-12-07), so it's asked first whether it would hide it (C_Secrets.ShouldUnitAuraIndexBeSecret).
-- An answer that isn't an aura, past the last or refused all the same, ends the list; so do HIDDEN_RUN hidden in a row,
-- the game maybe saying every index is, past the last too, while it hides auras: 255 asked, for each filter, at every
-- read (the review of 2026-12-07). More hidden in a row than a buff bar shows, then one readable, is passed over.
Tried.HIDDEN_RUN = 40
function Tried.PlayerAuras(filter, i)
    local hidden = 0
    while i < 255 and hidden < Tried.HIDDEN_RUN do
        i = i + 1
        local secret = C_Secrets and C_Secrets.ShouldUnitAuraIndexBeSecret
        if ns.Plain(ns.Call(secret, "player", i, filter)) ~= true then
            local aura = ns.Plain(ns.Call(C_UnitAuras.GetAuraDataByIndex, "player", i, filter))
            if type(aura) ~= "table" then
                return nil
            end
            return i, aura
        end
        hidden = hidden + 1
    end
end
-- Whether the game hides them all now, out of a fight too (an encounter, a battleground's match: its
-- RestrictedActions documentation): one hidden reads as one gone, so nothing is held against the cards meanwhile
-- (Measure.lua, StatCheck.lua).
function Tried.AurasHidden()
    return ns.Plain(ns.Call(C_Secrets and C_Secrets.ShouldAurasBeSecret)) == true
end
-- The character's buffs then its debuffs, as the game gives them, kept for the pass.
Tried.NONE = {}
function Tried.ReadAuras()
    Words.NewAuras()
    local list = {}
    for _, filter in ipairs(FILTERS) do
        for _, aura in Tried.PlayerAuras, filter, 0 do
            list[#list + 1] = aura
        end
    end
    return list
end
function Tried.Auras()
    return Tried.Kept("auras", 1, Tried.ReadAuras)
end

-- A source's name after its icon, so that what it is shows at a glance: an item's, a buff's, a talent's, a passive
-- spell's, a consumable's (a name alone read as anything: Ikar 2026-11-19, of his mace « Écrasante de défense »'s
-- +3 defence, "Unclear"; of a scroll's buff « Armure », the same).
local function iconed(icon, name)
    return (type(icon) == "number" or type(icon) == "string") and ("|T" .. icon .. ":14:14|t " .. name) or name
end
local function spellIcon(spell)
    return C_Spell and C_Spell.GetSpellTexture and ns.Plain(ns.Call(C_Spell.GetSpellTexture, spell))
end

-- An item's name in its quality's colour, as the game's tooltips write it, its icon before it; kept by the slot and the
-- link, while it is worn (Tried.world), one tried there for the pass (Tried.pass).
local function itemName(link, slot)
    -- (by slot, then link: no key made, no function, at each asking)
    local tried = Tried.would and Tried.would.links and Tried.would.links[slot] and 2 or 1
    local store = tried == 1 and Tried.world or Tried.pass
    local names = store.names
    if not names then
        names = {}
        store.names = names
    end
    local bySlot = names[slot or 0]
    if not bySlot then
        bySlot = {}
        names[slot or 0] = bySlot
    end
    local name = bySlot[link]
    if name then
        return name
    end
    name = link:match("%[(.-)%]") or link
    local rank = GetInventoryItemQuality("player", slot)
    if tried == 2 then
        -- one tried in that slot: its own quality (C_Item.GetItemInfo's third)
        rank = select(4, pcall(C_Item.GetItemInfo, link))
    end
    local quality = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[type(rank) == "number" and rank or -1]
    name = quality and quality.hex and (quality.hex .. name .. "|r") or name
    local icon = C_Item and C_Item.GetItemInfoInstant and select(6, pcall(C_Item.GetItemInfoInstant, link))
    name = iconed(icon, name)
    bySlot[link] = name
    return name
end

-- An effect's points as the game's data has them (Data/Effects.lua): a figure, or for one that grows with its
-- caster's level "<base>@<a level's>,<spell's level>,<lowest>,<highest>", worked out as the server does at the
-- character's level, held between the lowest and the highest (none: 0), less the spell's own, the product cut to a
-- whole (make_effects.py's fixed; Ikar 2026-11-19: "the description should give an answer": a druid's forms, a
-- shaman's Rockbiter, had worn the question mark); nil for none.
-- (its base and what the level adds, before it is cut: a talent's share is of the whole, Tried.AddShares)
local function levelPoints(fixed)
    local n = tonumber(fixed)
    if n or type(fixed) ~= "string" then
        return n, 0
    end
    local base, per, spellLevel, lowest, highest = fixed:match("^(%-?[%d.]+)@(%-?[%d.]+),(%d+),(%d+),(%d+)$")
    if not base then
        return nil
    end
    local lvl = UnitLevel("player") or 0
    highest, lowest = tonumber(highest), tonumber(lowest)
    if highest > 0 and lvl > highest then
        lvl = highest
    elseif lvl < lowest then
        lvl = lowest
    end
    return tonumber(base), (lvl - tonumber(spellLevel)) * tonumber(per)
end
local function fixedPoints(fixed)
    local base, add = levelPoints(fixed)
    if not base then
        return nil
    end
    return base + (add >= 0 and floor(add) or ceil(add))
end
Stats.FixedPoints = fixedPoints

-- An aura cast by another whose figure grows with its caster's level, the game giving none of it (Ikar 2026-12-02,
-- in game: « Blessure infectée », 3 and a quarter a level, said +6 at his level 30 where its tooltip says « augmentés
-- de 10 »): the caster's level isn't the character's. The data's figure at the character's level where its words state
-- it; else, for a spell of one effect whose words state one figure, that figure, as a talent's; else unknown, the mark
-- in its place, and where its words are hidden (Words.lua).
-- (one that adds up: what its stacks come to where they state it, or one stack's, `one`; never the only figure they
-- state else, one stack's or all of them not known)
local function heldAgainstWords(aura, v, count, one)
    local said = Words.OfAura(aura)
    if not said then
        return nil
    end
    return Words.Held(v, said, count == 1 and not one) or one and Words.Held(one, said) and v or nil
end

-- An aura's value for one of its spell's effects: AuraData's points, numbered by the spell's effects or by its auras
-- alone, which their count tells; when it gives none (or 0: most auras, SpellMisc's Attributes_8 0x1000 alone sends
-- them, the research of 2026-12-16), the spell's own as the game's data has them, where they are whoever casts it (an
-- elixir's, a scroll's), times its stacks for one that adds up (Data/Effects.lua's STACKS: Sunder Armor's five had
-- counted once till then), held against the aura's own words where they grow with the level of a caster the game says
-- isn't the character (heldAgainstWords); nil else.
local function pointOf(aura, count, auras, index, place, fixed)
    local points = ns.Plain(aura.points)
    local v
    if type(points) == "table" then
        if #points >= count then
            v = points[index + 1]
        elseif #points == auras then
            v = points[place + 1]
        end
        v = ns.Plain(v)
    end
    if type(v) ~= "number" or v == 0 then
        local one = fixedPoints(fixed)
        local stacks = one and ns.STACKS and ns.STACKS[ns.Plain(aura.spellId)] and ns.Plain(aura.applications) or 1
        v = one and one * (stacks > 1 and stacks or 1)
        if v and type(fixed) == "string" and fixed:find("@", 1, true)
            and ns.Plain(aura.isFromPlayerOrPlayerPet) == false then
            v = heldAgainstWords(aura, v, count, v ~= one and one or nil)
        end
    end
    return v
end

-- The share of a percent the sheet makes of a point of a rating (GetCombatRatingBonus over GetCombatRating). For a
-- rating the character has none of: none of it counts now (an item's rating of another kind: a critical strike's not
-- on the spells), and an item tried gives what the game's own call makes of it at the level
-- (GetCombatRatingBonusForCombatRatingValue); nil when the game says nothing of it. (The full review of 2026-11-20:
-- one point had been one percent, an item's 14 points of critical strike said +14 %; this build's items carry hit
-- and critical strike ratings, 184 and 522 of them.)
local function ratingShare(kind, tried)
    local rating, bonus = ns.Plain(GetCombatRating(kind)), ns.Plain(GetCombatRatingBonus(kind))
    if type(rating) == "number" and rating > 0 and type(bonus) == "number" then
        return bonus / rating
    elseif not (Tried.would or tried) then
        return 0
    end
    local convert = GetCombatRatingBonusForCombatRatingValue
    local v = type(convert) == "function" and ns.Plain(ns.Call(convert, kind, 100))
    return type(v) == "number" and v / 100 or nil
end

-- The magic schools an aura on some of them changes, by the game's names (DAMAGE_SCHOOL2, holy, to 7, arcane); nil
-- for all of them.
local SCHOOL_NAMES = { "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }
local function schoolsOf(mask)
    local names = {}
    for k = 1, 6 do
        if floor(mask / 2 ^ k) % 2 == 1 then
            names[#names + 1] = G("DAMAGE_SCHOOL" .. (k + 1), SCHOOL_NAMES[k])
        end
    end
    return #names > 0 and #names < 6 and table.concat(names, ", ") or nil
end

-- How an aura's effect of this kind changes the value, if it does: one of a kind of attack's (melee, ranged, spells)
-- only the value of that kind, `channel` the one shown; "base" by points of what the shares of the base raise (the
-- items' own armour's).
local function wayOf(spec, kind, channel)
    local flat = spec.flat and spec.flat[kind]
    if flat then
        return (flat == true or (channel ~= nil and flat:find(channel, 1, true) ~= nil)) and "flat" or nil
    elseif spec.basePoints and spec.basePoints[kind] then
        return "base"
    elseif spec.share and spec.share[kind] then
        return "share"
    elseif spec.baseShare and spec.baseShare[kind] then
        return "baseShare"
    elseif spec.ofStat and spec.ofStat[kind] then
        return "ofStat"
    elseif spec.shareOnly and spec.shareOnly[kind] then
        return "shareOnly"
    elseif spec.keep and spec.keep[kind] then
        return "keep"
    end
end

-- (for the files after this one)
Shared.Tried, Shared.attribute, Shared.fixedPoints, Shared.iconed = Tried, attribute, fixedPoints, iconed
Shared.levelPoints, Shared.pointOf, Shared.schoolsOf, Shared.spellIcon = levelPoints, pointOf, schoolsOf, spellIcon
Shared.wayOf, Shared.wornLink, Shared.FIRST_SLOT, Shared.LAST_SLOT = wayOf, wornLink, FIRST_SLOT, LAST_SLOT
Shared.itemName, Shared.ratingShare, Shared.FILTERS = itemName, ratingShare, FILTERS
