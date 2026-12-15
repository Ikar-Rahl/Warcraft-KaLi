-- KaLi HUD's attributes: the weapons' lines and what they would be. Its head takes what it uses of the files before it,
-- in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, Infos, L, floor, max, min = Shared.Format, Shared.Infos, Shared.L, Shared.floor, Shared.max, Shared.min
local Stats, G, number, hasteBy, damage = Shared.Stats, Shared.G, Shared.number, Shared.hasteBy, Shared.damage
local read, Tried, itemName, POWER_PER_DAMAGE = Shared.read, Shared.Tried, Shared.itemName, Shared.POWER_PER_DAMAGE
local SKILL_OF_WEAPON, weaponSkill, UNKNOWN = Shared.SKILL_OF_WEAPON, Shared.weaponSkill, Shared.UNKNOWN
local say, WOULD_HEX, STAT_BY_KEY, tallyWith = Shared.say, Shared.WOULD_HEX, Shared.STAT_BY_KEY, Shared.tallyWith
local plainText, ARROW, hasBit = Shared.plainText, Shared.ARROW, Shared.hasBit

-- ---------- The weapons' lines, what they would be ----------
-- (Ikar 2026-11-26: "Everything should follow, every, single, line. Not a single exception. Under no cisrcumstances";
-- of the damage's share, "would degat infliger change weapon DPS ?") A hand's hits as the sheet takes them, the game's
-- figures (UnitDamage, UnitRangedDamage) changed by what is tried: its attack power's change (Tried.Change), a point a
-- second for 14 a hit at the weapon's speed (the sheet's ATTACK_POWER_MAGIC_NUMBER, POWER_PER_DAMAGE); a weapon tried
-- in the hand, its damage and its speed for the worn one's, what the base holds beside them kept (an enchantment's
-- damage, the ammunition's: the game's question after the figure, it may go with the weapon); the off hand by the
-- share of the hits the game gives it now (a first weapon there, the game's half: asked, its talents unknown). The off
-- hand or the ranged left empty, or given what is no weapon (a shield, a relic): « Aucune »; the main hand emptied, a
-- two-handed weapon taken off with what goes in the off hand, its fists (Tried.FISTS, measured). A druid in a form
-- strikes with its paws, its weapon nothing to them.

-- A weapon's damage and speed as its tooltip writes them, the one worn in `slot` or the item `link`: the line whose
-- right says its speed (« Vitesse 2,60 », SPEED) and whose left its damage (« Dégâts : 32 - 45 », DAMAGE_TEMPLATE, or
-- with its school); nil where none says them (no weapon, not read yet).
function Tried.WeaponOf(slot, link)
    if not C_TooltipInfo then
        return nil
    end
    local data
    if link then
        data = ns.Call(C_TooltipInfo.GetHyperlink, link)
    else
        data = ns.Call(C_TooltipInfo.GetInventoryItem, "player", slot)
    end
    local word = G("SPEED", "Speed")
    for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
        local left = type(line) == "table" and ns.Plain(line.leftText)
        local right = type(line) == "table" and ns.Plain(line.rightText)
        if type(left) == "string" and type(right) == "string" and right:find(word, 1, true) then
            local low, high = left:match("(%d+)[%s\194\160]*%-[%s\194\160]*(%d+)")
            local speed = tonumber(((right:match("(%d+[%.,]?%d*)") or ""):gsub(",", ".")))
            if low and speed and speed > 0 then
                return { low = tonumber(low), high = tonumber(high), speed = speed }
            end
        end
    end
end
-- A main hand emptied, its fists (Rules.lua's FISTS, measured by the probe in play).
Tried.FISTS = { low = ns.RULES.FISTS.low, high = ns.RULES.FISTS.high, speed = ns.RULES.FISTS.speed }

-- What a hand's weapon skill does to its blows against an enemy of the character's level (Ikar 2026-11-27: "How
-- weapon skills affect damage ? Unclear."): a blow's damage the same, the skill changes how many land, are dodged or
-- parried, strike critically or glance off. Its figures the attack tables' own sums at that defence (Stats.SkillRows:
-- Rolls.WeaponBase, Rolls.CritTaken, the game's glancing calls; the Skills tab's sentences, 0.04 % a point, till
-- 2026-11-30); a ranged weapon's, its misses and its critical strike alone.
function Tried.SkillLines(lines, slot)
    local _, _, _, info = weaponSkill(slot)
    local rank = type(info) == "table" and ns.Plain(info.rank)
    local level = ns.Plain(UnitLevel("player"))
    if type(rank) ~= "number" or type(level) ~= "number" or level <= 0 then
        return
    end
    lines[#lines + 1] = L.STAT_SKILL_DAMAGE
    lines[#lines + 1] = string.format(L.STAT_TIER_LEVEL, level)
    for _, row in ipairs(Stats.SkillRows(rank + (ns.Plain(info.modifier) or 0), level, level, false, slot == 18)) do
        lines[#lines + 1] = row
    end
    -- (what the crit's row is compared with: said once, under the rows)
    lines[#lines + 1] = L.STAT_SKILL_CRIT_NOTE
end

-- A hand's damage taken apart as the game's sheet adds it up (PaperDollFrame_GetDamage, UnitDamage, UnitRangedDamage):
-- the weapon's own as its tooltip writes it (Tried.WeaponOf), what the attack power adds to each blow (a 14th of it by
-- the weapon's own speed, ATTACK_POWER_MAGIC_NUMBER), the off hand's share of both (the game's half, its talents'),
-- what else its base holds (an enchantment's, the ammunition's) with the flat bonuses, then the damage's share; the
-- ranged's its share alone, as its line (GetRangedDamage leaves the bonuses out). The weapon's own unread (no line of
-- its tooltip says it), its base whole, nothing taken apart; a druid in a form strikes with its paws, its weapon
-- nothing to them, the same; a wand's its own, the ranged attack power nothing to it (the original server's: its
-- damage magic), the same. With what is tried (Tried.would), the hand as Tried.Hand says it would hit, the weapon tried
-- there its own, the attack power's change with it, what of it is a guess where it is an estimate. Nil where the game
-- hides its figures or the hand has none, with Tried.Hand's "none" or "unknown" beside where what is tried says so.
function Tried.HandParts(slot)
    local low, high, speed, pos, neg, pct, power, asked
    if Tried.would then
        local a, b, c, d, e, f, g = Tried.Hand(slot)
        if type(a) ~= "number" then
            return nil, a
        end
        low, high, speed, pos, neg, pct, asked = a, b, c, d or 0, e or 0, f, g == true
    elseif slot == 18 then
        speed, low, high, pos, neg, pct = Tried.Shots()
        pos, neg = 0, 0
    else
        local mainLow, mainHigh, offLow, offHigh, p, n, q = ns.Plain(UnitDamage("player"))
        local mainSpeed, offSpeed = ns.Plain(UnitAttackSpeed("player"))
        if slot == 16 then
            low, high, speed = mainLow, mainHigh, mainSpeed
        else
            low, high, speed = offLow, offHigh, offSpeed
        end
        pos, neg, pct = p or 0, n or 0, q
    end
    if slot == 18 then
        power = { ns.Plain(UnitRangedAttackPower("player")) }
    else
        power = { ns.Plain(UnitAttackPower("player")) }
    end
    if not (type(low) == "number" and type(high) == "number" and high > 0 and type(speed) == "number" and speed > 0
        and type(pct) == "number" and pct > 0 and type(power[1]) == "number") then
        return nil
    end
    local ap = power[1] + (power[2] or 0) + (power[3] or 0)
        + (Tried.would and Tried.Change(slot == 18 and "RANGED_ATTACK_AP" or "ATTACK_AP") or 0)
    local own
    local tried = Tried.would and Tried.would.links and Tried.would.links[slot]
    if Tried.Paws(slot) or Tried.Wand(slot, tried) then
        own = nil
    elseif tried ~= nil then
        own = tried and Tried.WeaponOf(nil, tried) or (slot == 16 and Tried.FISTS or nil)
    else
        own = Tried.WeaponOf(slot)
    end
    -- (what of an estimate is a guess, as Tried.Hand makes it: what else its base holds, every time (`asked`); the
    -- weapon's own and the power's too (`unsure`) for an off hand's half with no weapon worn there to read it from)
    local unsure = asked and slot == 17 and not (tried == nil and own or Tried.WeaponOf(17))
    local baseLow, baseHigh = low / pct - pos - neg, high / pct - pos - neg
    local shared = (baseLow + baseHigh) / 2 + pos + neg
    if not own then
        return { low = low, high = high, speed = speed, ap = ap, own = false, weaponLow = baseLow, weaponHigh = baseHigh,
            power = 0, rest = pos + neg, pct = pct, shared = shared, asked = asked, unsure = unsure }
    end
    local blow = ap * own.speed / POWER_PER_DAMAGE
    local share = 1
    if slot == 17 then
        share = (baseLow + baseHigh) / (own.low + own.high + 2 * blow)
    end
    local weaponLow, weaponHigh = own.low * share, own.high * share
    local rest = (baseLow + baseHigh) / 2 - (weaponLow + weaponHigh) / 2 - blow * share + pos + neg
    return { low = low, high = high, speed = speed, ap = ap, own = true, weaponLow = weaponLow, weaponHigh = weaponHigh,
        power = blow * share, rest = rest, pct = pct, shared = shared, asked = asked, unsure = unsure }
end
-- A druid in a form: its paws strike, not its weapon (as Tried.Hand).
function Tried.Paws(slot)
    return slot ~= 18 and select(2, UnitClass("player")) == "DRUID" and (ns.Call(GetShapeshiftForm) or 0) ~= 0
end
-- A wand in the ranged slot, the one tried there (`link`) or the one worn (by its number: the line asks it at each
-- update, a link a text made each time).
function Tried.Wand(slot, link)
    if slot ~= 18 then
        return false
    end
    local ok, _, _, _, _, _, _, subclass = pcall(C_Item.GetItemInfoInstant, link or GetInventoryItemID("player", 18) or "")
    return ok and subclass ~= nil and subclass == (Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Wand or 19)
end
-- A wand's school, the one worn in `slot` or the item `link`: the word of the game's its tooltip's damage line holds
-- (« Dégâts (Givre) : 20 - 38 », DAMAGE_TEMPLATE_WITH_SCHOOL; DAMAGE_SCHOOL2 to 7), and that word; nil where none
-- says it. Kept by its link once its tooltip has said it, or said a damage line with none (a bow's, false): the wand's
-- line asks it at each update (its name, its icon), every player's, a wand worn or not.
Tried.wandSchools = {}
function Tried.WandSchool(slot, link)
    local key = link or (slot and GetInventoryItemLink("player", slot))
    if not key then
        return nil
    end
    local school = Tried.wandSchools[key]
    if school == nil then
        school = Tried.ReadWandSchool(slot, link)
        Tried.wandSchools[key] = school
    end
    if school then
        return school, G("DAMAGE_SCHOOL" .. school)
    end
end
-- (its tooltip read: the school, false for a damage line with none, nil where no damage line is read yet)
function Tried.ReadWandSchool(slot, link)
    if not C_TooltipInfo then
        return nil
    end
    local data
    if link then
        data = ns.Call(C_TooltipInfo.GetHyperlink, link)
    else
        data = ns.Call(C_TooltipInfo.GetInventoryItem, "player", slot)
    end
    local word = G("SPEED", "Speed")
    for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
        local left = type(line) == "table" and ns.Plain(line.leftText)
        local right = type(line) == "table" and ns.Plain(line.rightText)
        if type(left) == "string" and type(right) == "string" and right:find(word, 1, true) then
            for school = 2, 7 do
                local name = G("DAMAGE_SCHOOL" .. school)
                if name and left:find(name, 1, true) then
                    return school
                end
            end
            return false
        end
    end
end
-- What strikes with the hand: the weapon worn there, or tried there, its form's name for a druid's paws, the fists'
-- skill for a main hand with none (its own name, as the card's skill line says it: « Mains nues »), « Aucune » for
-- another hand with none.
function Tried.HandName(slot)
    if Tried.Paws(slot) then
        -- (its fourth value, its spell: pcall itself, ns.Call giving back three)
        local ok, _, _, _, spell = pcall(GetShapeshiftFormInfo, ns.Call(GetShapeshiftForm))
        spell = ok and ns.Plain(spell) or nil
        local name = spell and ns.Plain(ns.Call(C_Spell.GetSpellName, spell))
        return name or G("NONE", "None"), nil
    end
    local tried = Tried.would and Tried.would.links and Tried.would.links[slot]
    local link = tried == nil and GetInventoryItemLink("player", slot) or tried or nil
    if not link and slot == 16 then
        local info = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
            and ns.Plain(ns.Call(C_SkillInfo.GetSkillLineInfoByID, SKILL_OF_WEAPON.Unarmed))
        local name = type(info) == "table" and ns.Plain(info.name)
        return type(name) == "string" and name ~= "" and name or G("NONE", "None"), nil
    end
    return link and itemName(link, slot) or G("NONE", "None"), link and tried == nil and { slot = slot } or nil
end
-- A hand's parts' texts, by what they are: the weapon's own (low - high), the attack power's, what else, the damage's
-- share; nil for one it hasn't.
function Tried.PartTexts(h)
    local low, high = max(floor(h.weaponLow + 0.5), 0), max(floor(h.weaponHigh + 0.5), 0)
    return {
        weapon = number(low) .. ((low < 100 and high < 100) and " - " or "-") .. number(high),
        power = h.own and h.ap ~= 0 and Tried.SignedFigure(h.power) or nil,
        rest = (h.rest >= 0.5 or h.rest <= -0.5) and Tried.SignedFigure(h.rest) or nil,
        share = (h.pct >= 1.0005 or h.pct <= 0.9995)
            and ((h.pct > 1 and "+" or "-") .. Format.PercentOf(math.abs(h.pct - 1) * 100, 1)) or nil,
    }
end
-- What fn(...) says with what is tried in place (the card kept open, an item under the pointer: Tried.what), its
-- first two values; nil without one, in a fight, or where it fails.
function Tried.Tried(fn, ...)
    if not Tried.what or ns.InCombat() then
        return nil
    end
    local was = Tried.would
    Tried.would = Tried.Full()
    local ok, v, why = pcall(fn, ...)
    Tried.would = was
    if not ok then
        return nil
    end
    return v, why
end
-- A row's figure as it is, then as it would be where it would change (greyed, the arrow, the blue: Stats.Became),
-- « 0 » for one that comes or goes; a guess of an estimate asked after, the same or not (as the line's head,
-- Tried.HandLine).
function Tried.Then(now, tried, triedOne, asked)
    if not triedOne then
        return now
    elseif now == tried then
        return (asked and now) and (now .. " " .. UNKNOWN) or now
    end
    return Stats.Became(now or "0", tried or "0") .. (asked and " " .. UNKNOWN or "")
end
-- The attack power's row's name, its figure after it.
function Tried.PowerName(slot, ap)
    local name = slot == 18 and G("RANGED_ATTACK_POWER", "Ranged Attack Power") or G("STAT_ATTACK_POWER", "Attack Power")
    return name .. " (" .. number(ap) .. ")"
end
-- A signed figure, as the sources write theirs (Tried.Signed, below, is the stealth's: whole and coloured).
function Tried.SignedFigure(v, places)
    local text = places and Format.Decimal(math.abs(v), places) or number(math.abs(v))
    return (v < 0 and "-" or "+") .. text
end
-- A weapon's damage's card's sources (Ikar 2026-11-27, of its « À savoir » on the left: "source on the left"): the
-- weapon's own damage, what the attack power adds to each blow, what else, the damage's share; their sum the game's.
-- A hand that hits for nothing: « Aucune », its sources first all the same; nil in a fight (the game may hide its
-- figures there: never « Aucune » for what it couldn't know, as cardSources).
Tried.NO_ROWS = { { left = G("NONE", "None"), right = "", color = Infos.GREY } }
function Tried.NoRows()
    if ns.InCombat() then
        return nil
    end
    return Tried.NO_ROWS
end
function Tried.WeaponRows(slot, keep)
    local h = Tried.HandParts(slot)
    if not h then
        return Tried.NoRows()
    end
    -- (with what is tried, on the card kept open, each row as it would be beside: Ikar 2026-11-26, "Everything should
    -- follow, every, single, line"; the hand emptied, each down to 0; the weapon tried saying no damage yet, each
    -- asked; an estimate's guesses asked after)
    local t, why
    if keep then
        t, why = Tried.Tried(Tried.HandParts, slot)
    end
    local trying = t ~= nil or why == "none" or why == "unknown"
    local now, tried, guess = Tried.PartTexts(h), t and Tried.PartTexts(t) or {}, t or {}
    if why == "unknown" then
        for part in pairs(now) do
            tried[part] = UNKNOWN
        end
    end
    local name, tip = Tried.HandName(slot)
    if trying then
        name, tip = Tried.Tried(Tried.HandName, slot) or name, nil
    end
    local rows = { { left = name, right = Tried.Then(now.weapon, tried.weapon, trying, guess.unsure), tip = tip } }
    if now.power or tried.power then
        rows[#rows + 1] = { left = Tried.PowerName(slot, t and t.ap or h.ap),
            right = Tried.Then(now.power, tried.power, trying, guess.unsure) }
    end
    Tried.RestRow(rows, now.rest, tried.rest, trying, guess)
    if now.share or tried.share then
        local left, shareTip = Tried.ShareName(slot, h.pct)
        local right = Tried.Then(now.share, tried.share, trying)
        rows[#rows + 1] = { left = left, right = right, tip = shareTip }
    end
    return Tried.Wide(rows)
end
-- The rows, their column wider where one says what would be beside what is (as mergeRows' cards: StatCard's `wide`).
function Tried.Wide(rows)
    for _, row in ipairs(rows) do
        if type(row.right) == "string" and row.right:find(ARROW, 1, true) then
            rows.wide = true
            break
        end
    end
    return rows
end
-- What else the base holds, as it is and would be, asked where it is a guess; for an estimate whose guess has no row of
-- its own (a weapon tried with its enchantment's damage unread, one worn unread), « 0 → ? » all the same: the head's
-- question where it lies (the weapon's own and the power's asked already where they are the guess, `unsure`).
function Tried.RestRow(rows, now, tried, trying, guess)
    if now or tried then
        rows[#rows + 1] = { left = L.STAT_OTHER, right = Tried.Then(now, tried, trying, guess.asked), color = Infos.GREY }
    elseif trying and guess.asked and not guess.unsure then
        rows[#rows + 1] = { left = L.STAT_OTHER, right = Tried.Then(nil, UNKNOWN, true), color = Infos.GREY }
    end
end
-- The damage a second's card's sources: each hand's weapon's own, what the attack power adds, what else, the
-- damage's share, a second's each; their sum the line's, as the sheet's (PaperDollFrame_CalculateDPS).
-- (each hand's a second by its slot, and the sums of the attack power's, of what else, of the share's, what of them is
-- a guess; nil with no hand, "unknown" beside where a weapon tried says no damage yet, as the line's, Tried.DpsSum)
function Tried.DpsParts(slots)
    local hands, power, rest, share, ap, apart, any, unsure, asked = {}, 0, 0, 0, nil, false, false, false, false
    local pct
    for _, slot in ipairs(slots) do
        local h, why = Tried.HandParts(slot)
        if why == "unknown" then
            return nil, why
        elseif h then
            local name, tip = Tried.HandName(slot)
            hands[slot] = { name = name, tip = tip, unsure = h.unsure,
                text = Format.Decimal((h.weaponLow + h.weaponHigh) / 2 / h.speed, 1) }
            power, ap, apart, any, pct = power + h.power / h.speed, h.ap, apart or h.own, true, h.pct
            rest = rest + h.rest / h.speed
            share = share + h.shared * (h.pct - 1) / h.speed
            unsure, asked = unsure or h.unsure, asked or h.asked
        end
    end
    if not any then
        return nil
    end
    return { hands = hands, ap = ap, pct = pct, unsure = unsure, asked = asked,
        power = apart and ap ~= 0 and Tried.SignedFigure(power, 1) or nil,
        rest = (rest >= 0.05 or rest <= -0.05) and Tried.SignedFigure(rest, 1) or nil,
        share = (share >= 0.05 or share <= -0.05) and Tried.SignedFigure(share, 1) or nil }
end
function Tried.DpsRows(slots, keep)
    local d = Tried.DpsParts(slots)
    if not d then
        return Tried.NoRows()
    end
    -- (with what is tried, on the card kept open, as a weapon's card's (Tried.WeaponRows): a hand that would come or go
    -- too, from or down to 0)
    local t, why
    if keep then
        t, why = Tried.Tried(Tried.DpsParts, slots)
    end
    local trying, unknown, guess = t ~= nil or why == "unknown", why == "unknown", t or {}
    local function tried(now, would)
        if unknown then
            return now and UNKNOWN
        end
        return would
    end
    local rows = {}
    for _, slot in ipairs(slots) do
        local hand, other = d.hands[slot], guess.hands and guess.hands[slot]
        if hand or other then
            rows[#rows + 1] = { left = (other or hand).name, tip = not trying and hand.tip or nil,
                right = Tried.Then(hand and hand.text, tried(hand and hand.text, other and other.text), trying,
                    other and other.unsure) }
        end
    end
    if d.power or guess.power then
        rows[#rows + 1] = { left = Tried.PowerName(slots[1], t and t.ap or d.ap),
            right = Tried.Then(d.power, tried(d.power, guess.power), trying, guess.unsure) }
    end
    Tried.RestRow(rows, d.rest, tried(d.rest, guess.rest), trying, guess)
    if d.share or guess.share then
        local left, shareTip = Tried.ShareName(slots[1], d.pct)
        local right = Tried.Then(d.share, tried(d.share, guess.share), trying)
        rows[#rows + 1] = { left = left, right = right, tip = shareTip }
    end
    return Tried.Wide(rows)
end
-- The ammunition a ranged weapon shoots, by its kind: arrows, bullets, none (thrown, a wand).
function Tried.Ammo(link)
    local ok, _, _, _, _, _, _, subclass = pcall(C_Item.GetItemInfoInstant, link or "")
    local kinds = Enum.ItemWeaponSubclass or {}
    if not ok then
        return nil
    elseif subclass == kinds.Bows or subclass == kinds.Crossbow then
        return "arrow"
    elseif subclass == kinds.Guns then
        return "bullet"
    end
    return "none"
end

-- The physical damage's own changes (Data/Effects.lua's 13 by points and 79 by a share, on the physical school; Ikar
-- 2026-11-26: "would degat infliger change weapon DPS ?"): what is tried would make of them beside what they make now,
-- the share of each hit a product (they multiply each other), the points a sum; and whether one tried has no figure.
function Tried.IsPhysical(misc)
    return misc % 2 == 1
end
Tried.PHYSICAL = { key = "PHYSICAL", sources = { gear = { "ITEM_MOD_PHYSICAL_DAMAGE_DONE_SHORT" }, flat = { [13] = true },
    noBase = true,
    misc = Tried.IsPhysical } }
-- (its share the melee's, as the game's figure of it, UnitDamage's; the shots' apart, a ranged weapon's talents in it
-- and a melee one's not: Tried.CountsFor)
function Tried.ShareBy(key, channel)
    return { key = key, sources = { gear = {}, flat = { [79] = true }, percent = true, noBase = true, multiplies = true,
        misc = function(misc, _, spell) return Tried.IsPhysical(misc) and Tried.CountsFor(spell, channel) end } }
end
Tried.PHYSICAL_SHARE, Tried.SHOTS_SHARE = Tried.ShareBy("PHYSICAL_SHARE", "m"), Tried.ShareBy("SHOTS_SHARE", "r")

-- A wand's shots (Ikar 2026-12-15, of a mage's Wand Specialization: "why I don't see it in my wand damage ?"). The
-- game's figure of the ranged slot is the sheet's, made for bows: whether it holds what raises the magic schools and
-- not the physical damage (that talent, +13 %; Power Infusion) it says nowhere. It is held against the wand's own
-- damage, and what it lacks of them added: to its hits, to its multiplier, each by itself.
Tried.wandMagic, Tried.wandWhole, Tried.wandOwn, Tried.wandHeld = {}, {}, {}, {}
-- The shares on a school's wand, the physical damage's too (`whole`: « all damage ») or the magic's alone.
function Tried.WandShare(school, whole)
    local of = whole and Tried.wandWhole or Tried.wandMagic
    if not of[school] then
        of[school] = { key = (whole and "WAND_WHOLE_" or "WAND_MAGIC_") .. school, sources = { gear = {},
            flat = { [79] = true }, percent = true, noBase = true, multiplies = true, misc = function(misc, _, spell)
                return hasBit(misc, school - 1) and (whole or not Tried.IsPhysical(misc))
                    and Tried.CountsFor(spell, "r")
            end } }
    end
    return of[school]
end
-- What a holder's shares multiply by, with what is tried or as it is (nil); and how many say no figure.
function Tried.Times(holder, what)
    local share, _, unknown = Tried.Tally(holder, what)
    return 1 + share / 100, unknown
end
-- The worn wand's own average hit: its damage a second by its speed (its tooltip's whole numbers, a tenth off on a
-- first wand, where it has none); nil till its tooltip is there.
function Tried.WandOwn(link)
    local v = Tried.wandOwn[link]
    if not v then
        local own, stats = Tried.WeaponOf(18), Tried.Stats(link)
        local second = type(stats) == "table" and tonumber(stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT) or 0
        v = own and (second > 0 and second * own.speed or (own.low + own.high) / 2) or nil
        Tried.wandOwn[link] = v
    end
    return v
end
-- What a figure of the game's lacks of the magic's shares: them all where it is nearer to what it would be without.
function Tried.Lacking(v, without, magic)
    return math.abs(v - without * magic) > math.abs(v - without) and magic or 1
end
-- The ranged slot's figures, UnitRangedDamage's, a wand's with all that raises it (in a fight, where the sources are
-- hidden, by what it lacked before).
function Tried.Shots()
    local speed, low, high, pos, neg, pct = ns.Plain(UnitRangedDamage("player"))
    if type(low) ~= "number" or type(high) ~= "number" or type(pct) ~= "number" or not Tried.Wand(18) then
        return speed, low, high, pos, neg, pct
    end
    local link, held = GetInventoryItemLink("player", 18), Tried.wandHeld
    if not ns.InCombat() then
        held.link, held.hits, held.pct = link, 1, 1
        local school = Tried.WandSchool(18)
        local magic = school and Tried.Times(Tried.WandShare(school), nil) or 1
        local own = magic ~= 1 and Tried.WandOwn(link)
        if own and own > 0 then
            local without = Tried.Times(Tried.SHOTS_SHARE, nil)
            held.hits = Tried.Lacking((low + high) / 2 / own, without, magic)
            held.pct = Tried.Lacking(pct, without, magic)
        end
    end
    if held.link ~= link then
        return speed, low, high, pos, neg, pct
    end
    return speed, low * held.hits, high * held.hits, pos, neg, pct * held.pct
end
-- What is tried's change of a wand's shots, the wand `tried` in its place or the one worn (nil); whether one has no
-- figure. With no wand worn, the game's multiplier is the physical damage's.
function Tried.WandChange(tried)
    local worn = Tried.Wand(18) and Tried.WandSchool(18)
    local school = tried and Tried.WandSchool(nil, tried) or worn
    if not school then
        return 1, false
    end
    local now, nowUnknown = Tried.Times(worn and Tried.WandShare(worn, true) or Tried.SHOTS_SHARE, nil)
    local would, wouldUnknown = Tried.Times(Tried.WandShare(school, true), Tried.would)
    return would / now, wouldUnknown > nowUnknown
end
-- Whether the worn wand's multiplier holds a share no source here makes: maybe its school's alone.
function Tried.WandUnsaid(pct)
    local school = Tried.WandSchool(18)
    local rest = pct / (school and Tried.Times(Tried.WandShare(school, true), nil) or 1)
    return rest >= 1.0005 or rest <= 0.9995
end
-- The damage's share's row: the one source that makes a wand's, by its name, with its tooltip; « Dégâts » else.
function Tried.ShareName(slot, pct)
    local school = slot == 18 and pct and Tried.Wand(18) and Tried.WandSchool(18)
    local only, n
    for _, e in ipairs(school and (tallyWith(Tried.WandShare(school, true), nil)) or Tried.NONE) do
        if type(e.points) == "number" then
            only, n = e, (n or 0) + 1
        end
    end
    if n == 1 and math.abs(1 + only.points / 100 - pct) < 0.0005 then
        return only.name, only.tip
    end
    return G("DAMAGE", "Damage"), nil
end

-- What is tried's change of the physical damage, the blows' or the shots': its share, its points, one with no figure.
function Tried.Physical(what, shots)
    local sharesOf = shots and Tried.SHOTS_SHARE or Tried.PHYSICAL_SHARE
    local function tally(s, with)
        local share, points, unknown = 1, 0, 0
        for _, e in ipairs((tallyWith(s, with))) do
            if type(e.points) == "number" then
                share, points = share * (1 + e.points / 100), points + e.points
            elseif not e.next then
                unknown = unknown + 1
            end
        end
        return share, points, unknown
    end
    local nowShare, _, nowUnknown = tally(sharesOf, nil)
    local wouldShare, _, wouldUnknown = tally(sharesOf, what)
    local _, nowPoints, nowMissing = tally(Tried.PHYSICAL, nil)
    local _, wouldPoints, wouldMissing = tally(Tried.PHYSICAL, what)
    return wouldShare / nowShare, wouldPoints - nowPoints, wouldUnknown > nowUnknown or wouldMissing > nowMissing
end

-- What the hand `slot` (16, 17, 18) would hit for with what is tried in place (Tried.would): its low, its high, its
-- speed, the line's bonuses and multiplier (damage()), and whether it is an estimate; "none" where it would hold no
-- weapon, "unknown" where the weapon tried says no damage yet; nil where the game hides its figures or the hand has
-- none and gets none. The physical damage's changes tried on every hit (Tried.Physical).
function Tried.Hand(slot)
    local low, high, speed, pos, neg, pct
    if slot == 18 then
        -- (as the line: its multiplier only, GetRangedDamage leaving the bonuses out)
        speed, low, high, pos, neg, pct = Tried.Shots()
        pos, neg = 0, 0
    else
        local mainLow, mainHigh, offLow, offHigh, p, n, q = ns.Plain(UnitDamage("player"))
        local mainSpeed, offSpeed = ns.Plain(UnitAttackSpeed("player"))
        if slot == 16 then
            low, high, speed = mainLow, mainHigh, mainSpeed
        else
            low, high, speed = offLow, offHigh, offSpeed
        end
        pos, neg, pct = p or 0, n or 0, q
    end
    if type(pct) ~= "number" or pct <= 0 then
        return nil
    end
    local has = type(low) == "number" and type(high) == "number" and type(speed) == "number" and speed > 0 and high > 0
    local tried = Tried.would and Tried.would.links and Tried.would.links[slot]
    -- (the main hand emptied, a two-handed weapon taken off with what goes in the off hand: its fists, measured)
    local fists = slot == 16 and tried == false
    if tried == false and not fists then
        return "none"
    elseif tried and not fists then
        local ok, _, _, _, _, _, class = pcall(C_Item.GetItemInfoInstant, tried)
        if not ok or class ~= (Enum.ItemClass and Enum.ItemClass.Weapon or 2) then
            return "none"
        end
    end
    local power
    if slot == 18 then
        power = { ns.Plain(UnitRangedAttackPower("player")) }
    else
        power = { ns.Plain(UnitAttackPower("player")) }
    end
    if type(power[1]) ~= "number" then
        return nil
    end
    local ap = power[1] + (power[2] or 0) + (power[3] or 0)
    local more = Tried.Change(slot == 18 and "RANGED_ATTACK_AP" or "ATTACK_AP")
    -- (a wand's damage magic, its own: the ranged attack power adds nothing to it, worn or tried, the original
    -- server's; the classes that wield one have none of their own in Forever, one from their gear none to it either;
    -- nor what changes the physical damage, its share or its points: `magic`, the wand that would shoot)
    local wornWand = slot == 18 and Tried.Wand(18)
    local triedWand = slot == 18 and type(tried) == "string" and Tried.Wand(18, tried)
    local magic = triedWand or (wornWand and tried == nil)
    local factor, points, asked = 1, 0, false
    -- (its speed by what is tried's change of that kind's haste, a quiver's, an elixir's: the game's sum of its shares)
    local quick = 1
    if Tried.would then
        if magic then
            factor, asked = Tried.WandChange(triedWand and tried or nil)
        else
            factor, points, asked = Tried.Physical(Tried.would, slot == 18)
        end
        local melee, ranged = hasteBy()
        local now = slot == 18 and ranged or melee
        local faster = Tried.Change(slot == 18 and "RANGED_HASTE" or "MELEE_HASTE")
        if type(now) == "number" and faster ~= 0 then
            quick = (100 + now) / (100 + now + faster)
        end
    end
    -- (the line's bonuses with the points tried, the ranged line's none, as its own; the multiplier with the share's)
    local plus = slot == 18 and 0 or max(points, 0)
    local minus = slot == 18 and 0 or min(points, 0)
    local after = pct * factor
    local paws = slot ~= 18 and select(2, UnitClass("player")) == "DRUID" and (ns.Call(GetShapeshiftForm) or 0) ~= 0
    local old = has and not paws and Tried.WeaponOf(slot)
    local baseLow, baseHigh = has and low / pct - pos - neg, has and high / pct - pos - neg
    -- the off hand's share of its weapon's hits and of the power's, the game's now
    local share = 1
    if slot == 17 and old then
        share = (baseLow + baseHigh) / (old.low + old.high + 2 * ap * old.speed / POWER_PER_DAMAGE)
    end
    if (not tried and not fists) or paws then
        if not has then
            return nil
        end
        local hit = wornWand and 0 or more / POWER_PER_DAMAGE * (old and old.speed or speed)
            * (slot == 17 and old and share or 1)
        return (baseLow + hit + pos + neg + points) * after, (baseHigh + hit + pos + neg + points) * after,
            speed * quick, pos + plus, neg + minus, after, asked or (slot == 17 and not old and more ~= 0)
    end
    local new = fists and Tried.FISTS or Tried.WeaponOf(nil, tried)
    if not new then
        return "unknown"
    end
    local enchanted = not fists and tried:match("item:%d+:(%d*)") or ""
    local estimate = enchanted ~= "" and enchanted ~= "0"
    local restLow, restHigh, hasted = 0, 0, 1
    if has and old then
        local part = wornWand and 0 or ap * old.speed / POWER_PER_DAMAGE
        restLow, restHigh = baseLow - (old.low + part) * share, baseHigh - (old.high + part) * share
        hasted = speed / old.speed
        if slot == 18 then
            -- (the ammunition's by the speed, as the game adds it; another kind's unknown)
            local kept = Tried.Ammo(GetInventoryItemLink("player", 18)) == Tried.Ammo(tried)
            estimate = estimate or (not kept and (restLow >= 0.5 or restLow <= -0.5))
            restLow, restHigh = restLow * new.speed / old.speed, restHigh * new.speed / old.speed
        else
            estimate = estimate or restLow >= 0.5 or restLow <= -0.5 or restHigh >= 0.5 or restHigh <= -0.5
        end
    elseif slot == 17 then
        share, estimate = 0.5, true
    elseif slot == 18 and Tried.Ammo(tried) ~= "none" then
        -- (a first bow or gun: the ammunition it would shoot unknown)
        estimate = true
    elseif has and GetInventoryItemLink("player", slot) then
        estimate = true
    end
    -- (a wand of another school than the one worn, a share on the damage now that no source here makes: maybe the worn
    -- one's school's alone; asked)
    if wornWand and triedWand and Tried.WandUnsaid(pct) and Tried.WandSchool(18) ~= Tried.WandSchool(nil, tried) then
        estimate = true
    end
    -- (no worn weapon there to compare its speed with, the hand empty: the game's own haste of that kind now; the
    -- review of 2026-11-26, Ikar: "Why does it ignore haste ?")
    if not (has and old) then
        local melee, ranged = hasteBy()
        local now = slot == 18 and ranged or melee
        hasted = type(now) == "number" and now > -100 and 100 / (100 + now) or 1
    end
    local part = triedWand and 0 or (ap + more) * new.speed / POWER_PER_DAMAGE
    return ((new.low + part) * share + restLow + pos + neg + points) * after,
        ((new.high + part) * share + restHigh + pos + neg + points) * after, new.speed * hasted * quick, pos + plus,
        neg + minus, after, estimate or asked
end
-- The line of a hand as Tried.Hand would make it: in the blue, the game's question after an estimate; nil where it
-- wouldn't change.
function Tried.HandLine(s, slot, tried)
    local was = Tried.would
    Tried.would = tried
    local ok, low, high, _, pos, neg, pct, estimate = pcall(Tried.Hand, slot)
    Tried.would = was
    if not ok then
        error(low, 0)
    end
    local figure
    if low == "none" then
        figure = G("NONE", "None")
    elseif low == "unknown" then
        return UNKNOWN
    elseif type(low) == "number" then
        figure = damage(low, high, pos, neg, pct)
    end
    if not figure or plainText(figure) == plainText((read(s))) then
        return nil
    end
    -- (which way: its average hit against the one now, the game's)
    Tried.would = nil
    local nowOk, nowLow, nowHigh = pcall(Tried.Hand, slot)
    Tried.would = was
    local now = nowOk and type(nowLow) == "number" and type(nowHigh) == "number" and nowLow + nowHigh or 0
    local change = (type(low) == "number" and low + high or 0) - now
    return Tried.WithArrow(Infos.Color(plainText(figure), WOULD_HEX), change)
        .. (estimate and " " .. UNKNOWN or "")
end
STAT_BY_KEY.MAINHAND_DAMAGE.would = function(tried) return Tried.HandLine(STAT_BY_KEY.MAINHAND_DAMAGE, 16, tried) end
STAT_BY_KEY.OFFHAND_DAMAGE.would = function(tried) return Tried.HandLine(STAT_BY_KEY.OFFHAND_DAMAGE, 17, tried) end
STAT_BY_KEY.RANGED_DAMAGE.would = function(tried) return Tried.HandLine(STAT_BY_KEY.RANGED_DAMAGE, 18, tried) end
