-- KaLi HUD's attributes: a value's sources, and the questions its asterisks ask. Its head takes what it uses of the
-- files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, Stats, G = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.Stats, Shared.G
local number, baseRow, baseRows, movement = Shared.number, Shared.baseRow, Shared.baseRows, Shared.movement
local FIRST_SLOT, LAST_SLOT, Tried, iconed = Shared.FIRST_SLOT, Shared.LAST_SLOT, Shared.Tried, Shared.iconed
local spellIcon, itemName, ratingShare, WEAPONS = Shared.spellIcon, Shared.itemName, Shared.ratingShare, Shared.WEAPONS
local needsMet, ownPoints, talents = Shared.needsMet, Shared.ownPoints, Shared.talents
local knownPassives, nameOf, addSpell = Shared.knownPassives, Shared.nameOf, Shared.addSpell
local addEnchant, PERMANENT, enchanted = Shared.addEnchant, Shared.PERMANENT, Shared.enchanted
local wornSets, nextBonuses, speedOf = Shared.wornSets, Shared.nextBonuses, Shared.speedOf

-- Whether what a card names, `sum`, comes to the game's figure, nothing left to say: within the cut of a figure to a
-- whole, a share's or a fraction's part of a point lost in it (an armour of 819 by 1.1 is 900.9, the game's 900:
-- « Erreur de l'add-on -1 » till 2026-12-16, on every value with a share); a twentieth of a percent for a chance. The
-- game shows none below 0: a sum below it comes to 0, what lowers it past that no source (a shout's -140 on a mage's 30
-- attack power, « Autres +120 » till then); nor any of a chance one doesn't have, whatever would raise it (a parry's
-- rating with no weapon to parry with). `spec.most`, a value's most by its own sum. `near`: a measure among what is
-- named (Tried.Correct), taken of two figures each cut, a point more.
function Tried.Comes(figure, sum, spec, near)
    if figure == 0 and (sum < 0 or spec and spec.percent and spec.baseOf)
        or spec and spec.most and figure > spec.most - 1e-6 and sum > figure then
        return true
    end
    local gap = math.abs(figure - sum)
    return gap < (spec and spec.percent and 0.05 or (near and 2 or 1) - 1e-6)
end
-- What a figure is before the shares of the whole (the tally `t`'s); where they leave nothing of it (five stacks of a
-- debuff, -30 % of the armour each), what is named of it, `sum`.
function Tried.Before(figure, t, sum)
    return t.whole > 0 and figure / t.whole or sum + figure
end

local function sourcesOf(s, withNext, full)
    local spec = s.sources
    Stats.readings = Stats.readings + 1
    if ns.InCombat() or (spec.when and not spec.when()) then
        return nil
    end
    local base, effective, pos, neg
    if s.numbers then
        base, effective, pos, neg = s.numbers()
        if base == nil then
            return nil
        end
    end
    -- the kind of attack the value is, its line's (`channel`)
    local channel
    if spec.channel then
        channel = s.channel
        if not channel then
            return nil
        end
    end
    -- (the gear's stats for it: a list, or what gives the list now, the power's)
    local gearKeys = type(spec.gear) == "function" and spec.gear() or spec.gear
    -- (kept on the spec where its list is one: read alone)
    local gear = type(spec.gear) ~= "function" and spec.gearSet
    if not gear then
        gear = {}
        for _, key in ipairs(gearKeys) do
            gear[key] = true
        end
        if type(spec.gear) ~= "function" then
            spec.gearSet = gear
        end
    end
    -- what a point of its rating gives now (ratingShare); how the character moves, for the speed (speedRole); `items`,
    -- the items' own stats, which the shares of the base raise (the original server's base value, its enchantments' and
    -- its buffs' added after)
    local perPoint = 1
    if spec.rating then
        perPoint = ratingShare(spec.rating(channel))
    end
    local mode = spec.speed and select(5, movement()) or nil
    local t = { spec = spec, base = base, list = {}, flat = 0, whole = 1, ofBase = 0, open = false, shares = {},
        seen = {}, gear = gear, channel = channel, perPoint = perPoint, mode = mode, items = 0 }
    -- (what one value or another alone needs, set for it alone: the tally's fields past sixteen double it, 47 KB a
    -- reading of the sheet)
    if spec.multiplies then
        -- (the haste's: the effects' raises one by the other, what the ratings give one sum)
        t.product, t.rated = 1, 0
    end
    if spec.ofItems then
        -- (the armour's and the resistances': the points their base's shares raise)
        t.basePoints = 0
    end
    local list = t.list
    local parts = s.parts and s.parts(channel)
    -- (the game's base beside them, the attack powers': their level's rows, named after it, set below: levelPart)
    if parts and #parts > 0 then
        for _, p in ipairs(parts) do
            list[#list + 1] = { name = p.name, points = p.points, percent = p.percent == true, base = true,
                item = p.item, slot = p.slot, asks = p.asks, tip = p.tip, match = p.match }
        end
    end
    -- nothing changes it: what it stands on alone, its base where nothing is named of it (Ikar 2026-11-19: "defense
    -- has no source"), and what a set's next pieces would give. (An attribute is always tallied: a share of it may be
    -- in the game's base alone, nothing in its bonus, sourcesOf's end; the attack power too, for a share of an
    -- attribute, 598's.)
    local changes = full or not s.numbers or pos ~= 0 or neg ~= 0 or spec.stat or spec.ofStat ~= nil
    if not changes and #list == 0 and base and base ~= 0 and not Tried.would then
        for i, row in ipairs((baseRows(spec, base))) do
            list[i] = row
        end
    end
    if withNext and not changes then
        nextBonuses(t, wornSets())
    end
    if not changes then
        return (#list > 0 or list.nexts) and list or nil, channel
    end
    -- the auras first, so that a spell met as one isn't named again as a talent's or a passive's; not those of what is
    -- tried takes off (Tried.TakenOff)
    -- (the auras as kept, copied only where what is tried takes some off; the sets' lists made for a set worn: none
    -- made at each reading for nothing, the profile of 2026-11-27)
    local auraList, off = Tried.Auras(), Tried.would and Tried.Kept("off", Tried.would, Tried.TakenOff) or Tried.NONE
    if next(off) then
        local left = {}
        for _, aura in ipairs(auraList) do
            local spell = ns.Plain(aura.spellId)
            if not off[spell] then
                left[#left + 1] = aura
                if spell then
                    t.seen[spell] = true
                end
            end
        end
        auraList = left
    else
        -- (their spells met: the set kept with them, Tried.SeenOf)
        setmetatable(t.seen, Tried.SeenOf(auraList))
    end
    -- what the game was seen to do with a thing otherwise than the data says, by the thing (`key`, each row's too:
    -- Measure.lua), counted as it is met (Tried.Correct)
    local measured = Tried.MeasuredOf(s) or Tried.NONE
    local sets, setOrder = Tried.NONE, Tried.NONE
    t.kind = "gear"
    -- (what each slot holds, read once a pass for what is tried: Tried.Gear)
    local worn = Tried.Kept("gear", Tried.would or Tried.NONE, Tried.Gear)
    for slot = FIRST_SLOT, LAST_SLOT do
        t.slot = slot
        local g = worn[slot]
        local link, stats = g and g.link, g and g.stats
        local v, unrated = 0, false
        if type(stats) == "table" then
            for _, key in ipairs(gearKeys) do
                local n = tonumber(stats[key])
                if n and n ~= 0 and not t.perPoint then
                    unrated = true
                elseif n then
                    v = v + n * t.perPoint
                end
            end
        end
        t.items = t.items + v
        if spec.ofItems == "stats" then
            -- (the resistances': what the shares of their base raise)
            t.basePoints = t.basePoints + v
        end
        -- a skill's, which the game's stats name not: the item's own line (itemLine)
        if link and spec.itemLine then
            v = v + (spec.itemLine(slot) or 0)
        end
        local info = g and g.info
        local open = t.open
        t.key = info and info.id and Tried.Thing(Tried.ITEM, info.id) or nil
        if link then
            -- one row an item: its stats, and its own spells while it's worn, its « Équipé : » lines, which the game's
            -- stats don't hold (Data/Effects.lua's ITEM_SPELLS; Ikar 2026-11-19: "They shoudl show"); one met as an
            -- aura left to the aura. A rating the game says nothing of: its row, without a figure. None made for an
            -- item that gives the value nothing (most of them, at each reading: the profile of 2026-11-26)
            t.flat = t.flat + v
            if t.rated then
                t.rated = t.rated + v
            end
            local touching = false
            for _, spell in ipairs(info.spells) do
                if not t.seen[spell] and Tried.Touches(t, spell) and needsMet(spell) then
                    touching = true
                    break
                end
            end
            if v ~= 0 or unrated or touching then
                local row = { name = itemName(link, slot), points = v ~= 0 and v or nil, kind = "gear", slot = slot,
                    item = true, unsure = unrated or nil, key = t.key }
                if unrated then
                    t.open = true
                    row.why = string.format(L.STAT_WHY_RATING, nameOf(row.name))
                end
                for _, spell in ipairs(info.spells) do
                    if not t.seen[spell] and Tried.Touches(t, spell) and needsMet(spell) then
                        addSpell(t, spell, row.name, ownPoints, row)
                    end
                end
                if row.points or row.share or row.keep or row.unsure then
                    list[#list + 1] = row
                end
            end
            if measured[t.key] then
                Tried.Correct(t, measured[t.key], open, Tried.ItemRowName)
            end
        end
        local enchant = info and info.enchant
        if enchant and enchant > 0 then
            open, t.key = t.open, Tried.Thing(Tried.ENCHANT, enchant)
            addEnchant(t, enchant, Tried.Kept("enchanted", slot, enchanted))
            if measured[t.key] then
                Tried.Correct(t, measured[t.key], open, Tried.EnchantRowName)
            end
        end
        local set = g and g.set
        if link and type(set) == "number" and set > 0 then
            if sets == Tried.NONE then
                sets, setOrder = {}, {}
            end
            if not sets[set] then
                setOrder[#setOrder + 1] = set
            end
            sets[set] = (sets[set] or 0) + 1
        end
    end
    -- the quiver's or the ammunition pouch's own spells, in a bag's slot (its arrows' « Hâte », 557), the one tried in
    -- its place (Tried.Quiver; Ikar 2026-11-26, "fix the gaps"): one row, as an item's
    local quiver = Tried.Quiver()
    local quiverId = quiver and tonumber(quiver:match("item:(%-?%d+)"))
    if quiverId then
        t.slot, t.key = nil, nil
        local row = { name = itemName(quiver, select(2, Tried.WornQuiver())), kind = "gear", item = true }
        for spell in (ns.ITEM_SPELLS and ns.ITEM_SPELLS[quiverId] or ""):gmatch("%d+") do
            spell = tonumber(spell)
            if not t.seen[spell] and Tried.Touches(t, spell) and needsMet(spell) then
                addSpell(t, spell, row.name, ownPoints, row)
            end
        end
        if row.points or row.share or row.unsure then
            list[#list + 1] = row
        end
    end
    -- the weapons' oils and stones, theirs for a while (the permanent ones are the items' links')
    for _, w in ipairs(WEAPONS) do
        t.slot = w[2]
        -- (not a weapon's that would be another: its oil is on the one held)
        local tried = Tried.would and Tried.would.links and Tried.would.links[w[2]] ~= nil
        local enchants = C_Item and not tried and ns.Call(C_Item.GetWeaponEnchantInfo, w[1])
        for _, e in pairs(type(enchants) == "table" and enchants or Tried.NONE) do
            local link = GetInventoryItemLink("player", w[2])
            if type(e) == "table" and e.hasEnchant and e.enchantType ~= PERMANENT and e.enchantID and link then
                local open = t.open
                t.key = Tried.Thing(Tried.ENCHANT, e.enchantID)
                addEnchant(t, e.enchantID, enchanted(w[2]))
                if measured[t.key] then
                    Tried.Correct(t, measured[t.key], open, Tried.EnchantRowName)
                end
            end
        end
    end
    -- each set's bonuses, from so many pieces worn (Data/Effects.lua's ITEM_SETS), in the game's « (2) Ensemble : »
    t.kind, t.slot, t.key = "set", nil, nil
    for _, set in ipairs(setOrder) do
        local setName = C_Item and ns.Call(C_Item.GetItemSetInfo, set)
        for pieces, spell in (Tried.SetMet(set) and ns.ITEM_SETS and ns.ITEM_SETS[set] or ""):gmatch("(%d+):(%d+)") do
            pieces, spell = tonumber(pieces), tonumber(spell)
            if sets[set] >= pieces and not t.seen[spell] and Tried.Touches(t, spell) and needsMet(spell) then
                addSpell(t, spell, string.format(G("ITEM_SET_BONUS_GRAY", "(%d) Set: %s"), pieces,
                    type(setName) == "string" and setName or "?"), ownPoints)
            end
        end
    end
    if withNext then
        nextBonuses(t, sets, setOrder)
    end
    t.kind = nil
    for _, aura in ipairs(auraList) do
        local spell = ns.Plain(aura.spellId)
        local touches = spell and Tried.Touches(t, spell)
        local hidden = spell and Stats.HiddenParts(aura)
        -- (a world buff's: its effects the hidden spell's a script gives them by, its points the buff's:
        -- Tried.ScriptOf)
        local script = spell and Tried.ScriptOf(spell)
        if script and (t.seen[script.spell] or not (Tried.Touches(t, script.spell) and needsMet(script.spell))) then
            script = nil
        end
        local open = t.open
        t.key = spell and Tried.Thing(Tried.AURA, spell, ns.Plain(aura.applications)) or nil
        local seen = t.key and measured[t.key]
        -- (its rows' tooltip the buff's own, with its time left; the camp's items' the camp's buff's: Tried.TipFor)
        t.aura = (touches or hidden or script or seen) and aura or nil
        if touches then
            addSpell(t, spell, Tried.AuraName, Tried.AuraValue)
        end
        if script then
            t.seen[script.spell], t.script = true, script
            addSpell(t, script.spell, Tried.AuraName, Tried.ScriptValue)
            t.script = nil
        end
        if hidden then
            -- the hidden auras its tooltip names (the camp's benefits): a row each, « Camp : » and the item's name with
            -- its icon (Ikar 2026-11-22: "camp: name of the item"), its figures the tooltip's, else the data's
            for _, part in ipairs(hidden) do
                if not t.seen[part.spell] then
                    t.seen[part.spell] = true
                    t.part = part
                    addSpell(t, part.spell, iconed(spellIcon(part.spell), string.format(L.STAT_CAMP_PART, part.name)),
                        Tried.PartValue)
                end
            end
            t.part = nil
        end
        if seen then
            Tried.Correct(t, seen, open, Tried.AuraName)
        end
    end
    t.aura = nil
    -- what would be drunk or eaten: its spells as auras more, unless they are on already. Their amounts are the
    -- game's data's, of a buff not had yet, given only where they are the buff's own whoever has it (make_effects.py's
    -- fixed: none that grows with a level, a class or a power; no buff's is random, its Variance 0): unmarked, an
    -- elixir's as a meal's (Ikar 2026-11-19, of an elixir's « +50 ? »: "and what is the questio namrk for here ?",
    -- then of the meals' kept marked: "never seen a random buff are you sure about that ?"); the asterisk
    -- where the data gives no figure
    for _, spell in ipairs(Tried.would and Tried.would.uses or Tried.NONE) do
        if not t.seen[spell] then
            local open = t.open
            t.key = Tried.Thing(Tried.AURA, spell)
            if Tried.Touches(t, spell) and Tried.UseMet(spell) then
                t.use = true
                addSpell(t, spell, iconed(Tried.would.icon, Tried.would.name), ownPoints)
                t.use = nil
            end
            if measured[t.key] then
                Tried.Correct(t, measured[t.key], open, Tried.UseRowName)
            end
        end
    end
    -- (all those taken where one was measured: the data knows nothing of some)
    local taken = next(measured) and not (Tried.would and Tried.would.talents) and Tried.Taken() or talents()
    for _, talent in ipairs(taken) do
        -- (its row's tooltip the talent's own, at its rank, as the talents' frame shows it: Tried.TipFor)
        t.talent, t.key = talent, Tried.Thing(Tried.TALENT, talent.spell, talent.rank)
        local open = t.open
        if not t.seen[talent.spell] and Tried.Touches(t, talent.spell) and needsMet(talent.spell) then
            addSpell(t, talent.spell, Tried.TalentName, Tried.TalentValue, nil, L.STAT_WHY_TALENT)
        end
        if measured[t.key] then
            Tried.Correct(t, measured[t.key], open, Tried.TalentName)
        end
    end
    -- (a form, what it gives its auras': the data has none of its own)
    t.talent, t.key = nil, next(measured) and Tried.Thing(Tried.FORM, ns.Call(GetShapeshiftFormID) or 0) or nil
    if measured[t.key] then
        Tried.Correct(t, measured[t.key], t.open, Tried.FormRowName)
    end
    t.talent, t.key = nil, nil
    for _, spell in ipairs(knownPassives()) do
        if not t.seen[spell] and Tried.Touches(t, spell) and needsMet(spell) then
            addSpell(t, spell, Tried.PassiveName, ownPoints)
        end
    end
    if spec.stands and Tried.Stealth() then
        Tried.AddStealth(t)
    end
    -- (what a value's own rule makes of all that is named, once it is: the block value's point less, Parts.lua)
    if spec.settle then
        spec.settle(list, t)
    end
    -- A value the game gives the base of (`numbers`): its base and its items' own stats, raised by the shares of the
    -- base, then its other flat changes and what's left, the whole by the shares of the whole (the original server's
    -- GetTotalStatValue: ((base + items) x base shares + the rest) x whole shares). The game's base is what the race,
    -- the class and the level give, none of its shares in it (measured under Blessing of Kings, a mage at 10 and a
    -- shaman at 28, twenty attributes of twenty; the original server's would hold the 10 % of it, TrinityCore's
    -- UpdateStatBuffMod, and the card had read it either way till then, 2026-12-16). What each share comes to then;
    -- what's left, « Autres », none where the sum comes to the game's figure once cut (Tried.Comes).
    if s.numbers then
        local shown = base
        -- The game's base, the attack power's (Ikar 2026-11-21: "you know the base ... The base shoudl now always
        -- match"): what the level and the class give (spec.levelPart, LEVEL_AP), the attributes' parts, and the shares
        -- of an attribute (598, Mental Dexterity's of the intellect: in the base, as Forever counts it, seen the same
        -- day). The level's part named after it (levelAP), no longer what's left; what the card can't account for of
        -- the game's base, « Erreur de l'addon » in red, to be reported ("add a addon mistake: and show the
        -- difference, to be reported, in red"). The bonus's rest stays « Autres ».
        if spec.levelPart and not Tried.would then
            local inBase, named = t.ofStat or 0, 0
            shown = shown - inBase
            for i = #list, 1, -1 do
                local e = list[i]
                if e.ofStat then
                    e.base = true
                end
                if e.base and e.other then
                    table.remove(list, i)
                elseif e.base and not e.item and not e.percent and type(e.points) == "number" then
                    named = named + e.points
                end
            end
            local own, parts = spec.levelPart()
            local mistake = own and base - own - named or 0
            if own then
                -- (LEVEL_AP's own figures are no rest: « Base » below 0 stays itself, never « Erreur de l'add-on »;
                -- Ikar's druid, issue #5 of 2026-11-24: its -20 had read as a mistake, as every mage's, priest's and
                -- warlock's -10)
                for i = #parts, 1, -1 do
                    local row = baseRow(spec, parts[i].points)
                    row.name, row.measured = parts[i].name, true
                    table.insert(list, 1, row)
                end
            else
                own = floor(base - named + 0.5)
                if own ~= 0 then
                    table.insert(list, 1, baseRow(spec, own))
                end
            end
            if own and not Tried.Comes(base, own + named, nil, t.near) then
                list[#list + 1] = { name = L.STAT_ADDON_ERROR, points = floor(mistake + 0.5), percent = false,
                    base = true, other = true, mistake = true }
            elseif own then
                -- (the game's cut to a whole, what it is made of isn't: 121.6 of an intellect)
                shown = own + named - inBase
            end
        end
        t.shownBase = shown
        Tried.BaseWorths(list, shown + t.items)
        local sum = shown + t.flat + (shown + t.items) * t.ofBase
        local before = Tried.Before(effective, t, sum)
        if #t.shares == 1 then
            t.shares[1].worth = (t.shares[1].worth or 0) + effective - before
        end
        if spec.stat and not Tried.would then
            local rows = baseRows(spec, shown)
            for i = #rows, 1, -1 do
                table.insert(list, 1, rows[i])
            end
        end
        if not t.open and not Tried.would and not Tried.Comes(effective, sum * t.whole, nil, t.near) then
            list[#list + 1] = { name = L.STAT_OTHER, points = floor(before - sum + 0.5), other = true }
        end
    end
    if spec.speed then
        speedOf(s, t)
    elseif spec.strongest then
        Tried.Strongest(t)
    end
    -- a value the game gives no base of (`total`): what its named sources leave of it, so that its rows come to it
    -- (the review of 2026-11-19: a health of its stamina and gear alone, short of the class's and the level's). First,
    -- for one that has a base (health, mana, a chance), that base, named after where it comes from (baseRow: « Chaman »
    -- for the shaman's own 1.7 % of critical strike, Ikar 2026-11-21: "base et autres 1.7 ?", once « Base et
    -- autres »); « Autres » among its changes for one that has none (the hit, the haste, the armour).
    -- None while a source's points are unknown or a share can't be worked out, nor beside a source of some schools
    -- alone (a spell power is the least school's). A share of the whole (Blood Fury's of the spell power) raises all
    -- the rest: what's left of the whole without it, and what one such share comes to.
    if not s.numbers and s.total and not spec.multiplies and not t.open and (t.ofBase == 0 or spec.ofItems)
        and not Tried.would then
        local total, named, partial = s.total(t), t.flat, false
        -- (the items' own and the points added to them, which the shares of them raise: the armour's)
        local own = t.basePoints or 0
        for _, e in ipairs(list) do
            if e.base and type(e.points) == "number" then
                named = named + e.points
                own = own + (e.item and e.points or 0)
            end
            partial = partial or e.schools ~= nil
        end
        Tried.BaseWorths(list, own)
        named = named + own * t.ofBase
        local before = type(total) == "number" and Tried.Before(total, t, named)
        if before and #t.shares == 1 and not partial then
            t.shares[1].worth = (t.shares[1].worth or 0) + total - before
        end
        local rest = before and before - named
        if rest and not partial and not Tried.Comes(total, named * t.whole, spec, t.near) then
            rest = spec.percent and rest or floor(rest + 0.5)
            if spec.noBase then
                list[#list + 1] = { name = L.STAT_OTHER, points = rest, other = true, percent = spec.percent == true }
            else
                local rows, left = baseRows(spec, rest, spec.percent, true)
                Tried.Confirm(rows, spec, t.channel, rest)
                for i = #rows, 1, -1 do
                    table.insert(list, 1, rows[i])
                end
                if left ~= 0 and not Tried.Comes(total, (named + rest - left) * t.whole, spec, t.near) then
                    list[#list + 1] = { name = L.STAT_OTHER, points = left, other = true }
                end
            end
        end
    end
    for _, e in ipairs(list) do
        if e.percent == nil then
            e.percent = spec.percent and not e.other
        end
        -- What's left below 0, the card counting more than the game gives: the addon's own mistake most likely, in red
        -- with its question (Ikar 2026-11-22: "Autre should be Addon error with a question mark"), a base's as the
        -- attack power's is; what's left above 0 stays « Autres », a source the game may hide (the camp's). Both kept
        -- for the bug report (StatCheck.lua; the same day: "ok, go, and add that to the error report").
        if e.other and not e.mistake and not e.measured and type(e.points) == "number" and e.points < 0 then
            e.name, e.mistake, e.why = L.STAT_ADDON_ERROR, true, not e.origin and L.STAT_ADDON_ERROR_LESS or nil
        end
    end
    return (#list > 0 or list.nexts) and list or nil, channel, t
end

-- Green what makes the value better, red what makes it worse (Ikar 2026-12-02: "the color rule shoudl be everywhere,
-- good = green, bad = red"). lower: Tried.WayOf's: true where lower is better (the damage taken's, the critical
-- strikes taken's: what raises it red, « Blessure infectée »'s +6 had been green, its total red), "neutral" where it is
-- neither (the threat: no colour).
local function signed(v, text, lower)
    if lower == "neutral" then
        return (v > 0 and "+" or "") .. text
    end
    return Infos.Color((v > 0 and "+" or "") .. text, (v > 0) ~= (lower == true) and Infos.GOOD or Infos.BAD)
end

-- Points of a percent as the sheet writes a chance: whole, else to one decimal; below a tenth to two, which one would
-- have made 0.1 or 0 (a defence 2 points short of its most, -0.08 %).
local function percentText(v)
    if v == floor(v) then
        return Format.Percent(v / 100)
    end
    return Format.PercentOf(v, (v < 0.095 and v > -0.095) and 2 or 1)
end

-- Each source a line: its name (an item in its quality's colour, what's left grey), how much on the right; what the
-- value stands on unsigned, as a sum's terms, its changes signed.
-- A figure the game doesn't give, or that nothing has checked yet (Ikar 2026-11-19: "Put questio nmark icon to the
-- characteristic currently unknown, no lying"): a mark in its place or after it, never a blank
-- nor a figure passed off as sure; its panel says what it asks (the card's foot said it before 2026-11-30).
-- An asterisk since 2026-11-30 (Ikar: "The question mark is a bit too oblivious. Let's have a asterisk. Then, when
-- the asterisk is cliked (hoverable), a separate panel with all the details, extensive alternative cases and rational
-- in it."), in the titles' bronze: after 2026-11-19's ready check mark (UI-LFG-PendingMark, which had followed the
-- map's QuestionMarkContinent-Icon, Ikar: "she is ugly, isn't there a betetr one ?").
local UNKNOWN = "|cffc9a359*|r"
Stats.UNKNOWN = UNKNOWN
-- The questions of the card or the tooltip being made (`Tried.questions`), each once, in the order met: the mark stands
-- only where the game leaves one open (Ikar 2026-11-19: "questio nmark shoudl be present only when there is a question.
-- And the description should give an answer"). On a card, each mark is a link to its question (`linked`: StatCard.lua's
-- panel shows it, its title `why` and what more it says, `more`, or Tried.MORE's for that title); under a tooltip,
-- which the pointer can't reach, the foot says each. Nil but while one is made. `lead`: what its panel says first,
-- the sum with the figures of the row or the level asking it (Tried.Lead): the same question of another row, with
-- other figures, is another panel. `why` a list of the two, { title, lead }, as a threshold's row hands it.
local function ask(why, more, lead)
    if type(why) == "table" then
        why, lead = why[1], why[2]
    end
    if not (Tried.questions and why) then
        return UNKNOWN
    end
    local id = lead and (why .. "\n" .. lead) or why
    local n = Tried.questions[id]
    if not n then
        Tried.questions[#Tried.questions + 1] = why
        n = #Tried.questions
        Tried.questions[id] = n
        more = more or Tried.MoreOf(why)
        Tried.questions.more[n] = lead and (lead .. (more and ("\n" .. more) or "")) or more
    end
    if Tried.questions.linked then
        return "|Hkalihud:ask:" .. n .. "|h" .. UNKNOWN .. "|h"
    end
    return UNKNOWN
end
-- What more a question says, by its title: what is known, the possibilities, the cases, what the card shows, filled
-- in at load from the language's `_MORE` of each (Tried.MORE_NAMES, Tried.MoreOf: far below).
Tried.MORE = {}

local function rightOf(e, lower)
    local right = {}
    -- a speed's raise the strongest of its kind leaves out (speedOf)
    if e.idle then
        return Infos.Color(L.STAT_NOT_STACKING, "ff808080")
    end
    -- a source named without what it gives: a buff growing with its caster's level, an enchantment following the
    -- item's, a talent the data has no value of
    if e.points == nil and e.share == nil and e.keep == nil and not e.base then
        return ask(e.why)
    end
    if e.base then
        right[1] = e.percent and percentText(e.points) or number(e.points)
    elseif e.points and e.points ~= 0 then
        right[#right + 1] = signed(e.points, e.percent and percentText(e.points) or number(e.points), lower)
    end
    if e.share and e.share ~= 0 then
        right[#right + 1] = signed(e.share, Format.Percent(e.share), lower)
        local worth = e.worth and floor(e.worth + 0.5)
        if worth and worth ~= 0 then
            right[#right + 1] = "(" .. signed(worth, number(worth), lower) .. ")"
        end
    end
    -- known in part (one of a spell's effects, an enchantment's stats, without an amount): the figure isn't the whole
    -- of it, and wears the mark too (the review of 2026-11-19); what's left below 0, the addon's mistake, its question;
    -- a base the card works out from what the game doesn't give (`asks`: baseRows)
    if e.unsure or (e.mistake and e.why) then
        right[#right + 1] = ask(e.why)
    elseif e.asks then
        right[#right + 1] = ask(e.asks)
    end
    return table.concat(right, " ")
end
-- A row's figure without its colours, for a row that is grey whole.
local function bare(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
-- In a tooltip itself, after its lines (a skill's); under them, what each mark asks.
local function showSources(tooltip, s)
    Tried.questions = { more = {} }
    for _, e in ipairs(sourcesOf(s) or {}) do
        -- (the addon's mistake in the card's red, MISTAKE's)
        local color = e.mistake and { 1, 0.125, 0.125 } or e.other and not e.origin and Infos.GREY or Infos.WHITE
        tooltip:AddDoubleLine(e.name, rightOf(e), color[1], color[2], color[3], 1, 1, 1)
    end
    local asked = Tried.questions
    Tried.questions = nil
    for _, why in ipairs(asked) do
        Infos.Hint(tooltip, UNKNOWN .. " " .. why)
    end
end
local brokenSources, brokenTexts = {}, {}

-- (for the files after this one)
Shared.ask, Shared.percentText, Shared.bare, Shared.rightOf, Shared.signed = ask, percentText, bare, rightOf, signed
Shared.UNKNOWN, Shared.sourcesOf, Shared.brokenSources = UNKNOWN, sourcesOf, brokenSources
Shared.brokenTexts, Shared.showSources = brokenTexts, showSources
