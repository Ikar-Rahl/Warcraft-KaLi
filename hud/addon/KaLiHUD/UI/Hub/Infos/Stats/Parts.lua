-- KaLi HUD's attributes: what each attribute gives a value: the defence, the weapons' skills, each value's parts. Its
-- head takes what it uses of the files before it, in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local Format, L, floor, max, min, Stats = Shared.Format, Shared.L, Shared.floor, Shared.max, Shared.min, Shared.Stats
local G, number, ATTRIBUTE_KEYS, manaShown = Shared.G, Shared.number, Shared.ATTRIBUTE_KEYS, Shared.manaShown
local hasMana, speedRole, BASE_SPEED, LIST = Shared.hasMana, Shared.speedRole, Shared.BASE_SPEED, Shared.LIST
local TOTALS, FIRST_SLOT, LAST_SLOT, Tried = Shared.TOTALS, Shared.FIRST_SLOT, Shared.LAST_SLOT, Shared.Tried
local attribute, wornLink, itemName, itemKind = Shared.attribute, Shared.wornLink, Shared.itemName, Shared.itemKind
local needsMet, ownPoints, addSpell = Shared.needsMet, Shared.ownPoints, Shared.addSpell

-- What a value stands on before its changes, as the sheet's own tooltips work it out (PaperDollFrame_SetStatTooltip2,
-- Camelot's): what each attribute gives it at its value now; the armour, each item's own (C_Item.GetItemStats'
-- RESISTANCE0_NAME, inferred: the sheet names no item) and the agility's. Each { name, points, percent }.
-- The agility's armour, the attack power a point of damage a second takes, a point of defence's share of a percent and
-- the strength a point of block value takes: the sheet's own locals (Rules.lua).
local ARMOR_PER_AGILITY = ns.Rule("ARMOR_PER_AGILITY")
local POWER_PER_DAMAGE, PERCENT_PER_DEFENSE, STRENGTH_PER_BLOCK = ns.Rule("POWER_PER_DAMAGE"),
    ns.Rule("PERCENT_PER_DEFENSE"), ns.Rule("STRENGTH_PER_BLOCK")
-- The defence with its bonus, what is tried's change on it while what would be is read (Tried.Change); nil while the
-- game hides it.
function Tried.Defense()
    local base, mod = ns.Plain(UnitDefenseSkill("player"))
    if base == nil then
        return nil
    end
    return max(0, max(0, base + (mod or 0)) + Tried.Change("DEFENSE"))
end
-- The dodge's, the parry's or the block's chance, the sheet's (TOTALS'), what is tried's change on it with it; nil
-- while the game hides it.
function Tried.Chance(key)
    local v = TOTALS[key]()
    return type(v) == "number" and v + Tried.Change(key) or nil
end
-- What defence past the level's most adds to the dodge, the parry and the block, or takes away below it, in points
-- of a percent (0.04 a point either way: PaperDollFrameStats.lua's GetEnemyChanceToMiss, the original server's); nil
-- while the game hides it.
local function defenseShare()
    local have = Tried.Defense()
    if have == nil then
        return nil
    end
    local most = (UnitLevel("player") or 0) * 5
    return (have - most) * PERCENT_PER_DEFENSE, have, most
end
-- A part worked out of a skill against the level's most, its name with its sum (the review of 2026-11-23, Ikar's rule
-- of that day: "I told you to mark any formulas no ?"), in words since 2026-12-01, where « Défense (118 - 115) x
-- 0,04 % » left the reader to work out what each figure was: « Défense : 3 points au-dessus de 115, à 0,04 % le
-- point », or « sous 115 » (« × 0,04 % » after the « 115 » read as their product, and one point was « 1 points »:
-- the review of that day).
function Stats.PartSum(name, have, most)
    local gap = math.abs(have - most)
    return string.format(have < most and L.STAT_PART_BELOW or L.STAT_PART_ABOVE, name,
        ns.One(gap) and L.STAT_POINT or string.format(L.STAT_POINTS, number(gap)), number(most),
        Format.PercentOf(PERCENT_PER_DEFENSE, 2))
end
-- Its share of the sheet's dodge, parry and block, either way of the level's most: the original server adds it to the
-- value it shows, as the defence's own card says (GIVES.DEFENSE); none on a value at 0, a
-- character that can't parry or block (the full review of 2026-11-20: it had been said above the most alone).
local function defensePart(list, value)
    local v, have, most = defenseShare()
    if v and (v >= 0.005 or v <= -0.005) and type(value) == "number" and value > 0 then
        list[#list + 1] = { name = Stats.PartSum(G("DEFENSE", "Defense"), have, most), points = v, percent = true,
            match = "defense" }
    end
end
-- The skill line of the weapon in a slot, as the Skills tab's (WEAPON_SKILL_LINES), a druid in a form its feral
-- combat's, nothing in the main hand its unarmed's: its value with its bonus, the level's most (five a level), its
-- name; false with no weapon of a skill there (no ranged weapon, a fishing pole), nil when it can't be read. The
-- weapon tried in the slot while what would be is read (wornLink): an axe tried in place of a mace, the axes' skill.
-- What the items tried would change of the skill line `line`, against those worn in the slots they would take:
-- Forever's items' weapon skills (their stats 90 to 105, « +3 Dagues »; Ikar 2026-11-26, "fix the gaps"); 0 while
-- nothing is tried. The fists' the fist weapons'.
Tried.SKILL_STATS = { [43] = "ITEM_MOD_SWORDS_SHORT", [44] = "ITEM_MOD_AXES_SHORT", [45] = "ITEM_MOD_BOWS_SHORT",
    [46] = "ITEM_MOD_GUNS_SHORT", [54] = "ITEM_MOD_MACES_SHORT", [55] = "ITEM_MOD_TWOHANDED_SWORDS_SHORT",
    [136] = "ITEM_MOD_STAVES_SHORT", [160] = "ITEM_MOD_TWOHANDED_MACES_SHORT", [162] = "ITEM_MOD_FIST_WEAPONS_SHORT",
    [172] = "ITEM_MOD_TWOHANDED_AXES_SHORT", [173] = "ITEM_MOD_DAGGERS_SHORT", [176] = "ITEM_MOD_THROWN_SHORT",
    [226] = "ITEM_MOD_CROSSBOWS_SHORT", [228] = "ITEM_MOD_WANDS_SHORT", [229] = "ITEM_MOD_POLEARMS_SHORT" }
function Tried.SkillChange(line)
    local key = Tried.SKILL_STATS[line]
    local links = Tried.would and Tried.would.links
    if not (key and links) then
        return 0
    end
    local function of(link)
        local stats = Tried.Stats(link)
        return type(stats) == "table" and tonumber(stats[key]) or 0
    end
    local change = 0
    for slot, link in pairs(links) do
        change = change + of(link or nil) - of(GetInventoryItemLink("player", slot))
    end
    return change
end
-- The quiver or the ammunition pouch worn in a bag's slot (an item of the kind « Carquois », 11), its link and slot
-- (QuiverAt), kept as one (FindQuiver); the one tried in its place while what would be is read (`quiver`, itemTried).
function Tried.QuiverAt()
    for bag = 1, NUM_BAG_SLOTS or 4 do
        local slot = C_Container and C_Container.ContainerIDToInventoryID
            and ns.Call(C_Container.ContainerIDToInventoryID, bag)
        local link = type(slot) == "number" and GetInventoryItemLink("player", slot)
        local ok, _, _, _, _, _, class = pcall(C_Item.GetItemInfoInstant, link or "")
        if link and ok and class == (Enum.ItemClass and Enum.ItemClass.Quiver or 11) then
            return link, slot
        end
    end
end
function Tried.FindQuiver()
    local link, slot = Tried.QuiverAt()
    return link and { link, slot } or nil
end
function Tried.WornQuiver()
    -- (looked for once a pass, Tried.Kept)
    local found = Tried.Kept("quiver", 1, Tried.FindQuiver)
    if found then
        return found[1], found[2]
    end
end
function Tried.Quiver()
    if Tried.would and Tried.would.quiver then
        return Tried.would.quiver
    end
    return (Tried.WornQuiver())
end
-- The spells of what what is tried would take off (Data/Effects.lua's ITEM_SPELLS), which the game may show as auras:
-- theirs no more (the worn items replaced or emptied, the worn quiver for one tried; Ikar 2026-11-26, "fix the gaps").
function Tried.TakenOff()
    local off = {}
    local function drop(link)
        local id = link and tonumber(link:match("item:(%-?%d+)"))
        for spell in (id and ns.ITEM_SPELLS and ns.ITEM_SPELLS[id] or ""):gmatch("%d+") do
            off[tonumber(spell)] = true
        end
    end
    for slot in pairs(Tried.would and Tried.would.links or {}) do
        drop(GetInventoryItemLink("player", slot))
    end
    if Tried.would and Tried.would.quiver then
        drop((Tried.WornQuiver()))
    end
    return off
end
local SKILL_OF_WEAPON = { Sword1H = 43, Axe1H = 44, Bows = 45, Guns = 46, Mace1H = 54, Sword2H = 55, Staff = 136,
    Mace2H = 160, Axe2H = 172, Dagger = 173, Thrown = 176, Crossbow = 226, Wand = 228, Polearm = 229, Unarmed = 162 }
-- The skill line a hand counts (its weapon's kind, the fists' empty, a druid's form's), nil for none.
function Tried.SkillLineOf(slot)
    if select(2, UnitClass("player")) == "DRUID" and (ns.Call(GetShapeshiftForm) or 0) ~= 0 then
        return 3014
    end
    local link = wornLink(slot)
    if not link then
        return slot == 16 and 162 or nil
    end
    local line
    local ok, _, _, _, _, _, class, subclass = pcall(C_Item.GetItemInfoInstant, link)
    local kinds = Enum.ItemWeaponSubclass
    if ok and kinds and class == (Enum.ItemClass and Enum.ItemClass.Weapon or 2) then
        for kind, skill in pairs(SKILL_OF_WEAPON) do
            if kinds[kind] == subclass then
                line = skill
            end
        end
    end
    return line
end
local function weaponSkill(slot)
    local line = Tried.SkillLineOf(slot)
    if not line then
        return false
    end
    local info = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
        and ns.Plain(ns.Call(C_SkillInfo.GetSkillLineInfoByID, line))
    local rank = type(info) == "table" and ns.Plain(info.rank)
    if type(rank) ~= "number" then
        return nil
    end
    return rank + (ns.Plain(info.modifier) or 0) + Tried.SkillChange(line), (UnitLevel("player") or 0) * 5,
        ns.Plain(info.name) or "?", info
end
-- (the probe's too: KaLiHUD_Probe's combat measures, by the defence over it)
Stats.WeaponSkill = weaponSkill
-- A skill changed (a weapon's, rising as it is used, in a fight too; a profession's): the numerals worked out again
-- where a hand's own is another (weaponShort's thresholds), nothing else of what is kept standing on a skill (the
-- profile of 2026-11-27: each had worked every numeral out again, 45 KB a skill-up).
function Tried.SkillsChanged()
    -- (the attack tables' skills, kept till a skill changes: Tried.RollSkill)
    if Tried.world.rollskill then
        wipe(Tried.world.rollskill)
    end
    local main, ranged = weaponSkill(16), weaponSkill(18)
    if main ~= Tried.mainSkill or ranged ~= Tried.rangedSkill then
        Tried.mainSkill, Tried.rangedSkill = main, ranged
        Tried.Rethreshold()
    end
end
ns.On("SKILL_LINES_CHANGED", Tried.SkillsChanged)
-- A shield's block as its tooltip writes it (SHIELD_BLOCK_TEMPLATE, « Bloquer : %s »; Forever's data has no field of
-- it, the client working it out): the worn one's, the one tried's by its link; nil for none, an off hand that isn't a
-- shield.
function Stats.ShieldBlock(link)
    local template = G("SHIELD_BLOCK_TEMPLATE")
    if type(template) ~= "string" or not C_TooltipInfo then
        return nil
    end
    local before, after = template:match("^(.-)%%s(.*)$")
    if not before then
        return nil
    end
    local function plain(s)
        return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
    end
    local pattern = "^" .. plain(before) .. "(%d+)" .. plain(after) .. "$"
    local data
    if Tried.would and Tried.would.links and Tried.would.links[17] then
        data = ns.Call(C_TooltipInfo.GetHyperlink, link)
    else
        data = ns.Call(C_TooltipInfo.GetInventoryItem, "player", 17)
    end
    for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
        local text = type(line) == "table" and ns.Plain(line.leftText)
        if type(text) == "string" then
            local n = tonumber((text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match(pattern))
            if n then
                return n
            end
        end
    end
end
local function part(list, i, v, percent)
    if type(v) ~= "number" then
        return
    end
    if not percent then
        v = floor(v + 0.5)
    end
    if percent and (v >= 0.005 or v <= -0.005) or not percent and v ~= 0 then
        list[#list + 1] = { name = G("SPELL_STAT" .. i .. "_NAME", ATTRIBUTE_KEYS[i]), points = v, percent = percent == true }
    end
end
-- The mana the spirit gives a second (GetManaRegenFromSpirit, the game's at the spirit now), what is tried's change
-- of the spirit followed while what would be is read (Ikar 2026-11-25: "mana regen seems also to have hard time
-- showing the new values"): Forever's sum for every class (Rules.lua's SPIRIT_MANA). The game's figure by that
-- sum's ratio at the spirit tried, whatever share of it the game raises it by (Innervate's) followed too. The spirit
-- read, what it stands on (Tried.leaned): an attribute's change that can't be said is its question.
Tried.SPIRIT_MANA = { ns.RULES.SPIRIT_MANA[1], ns.RULES.SPIRIT_MANA[2] }
function Tried.ManaFromSpirit()
    local v = ns.Plain(GetManaRegenFromSpirit())
    if type(v) ~= "number" then
        return nil
    end
    if Tried.leaned then
        Tried.leaned[5] = true
    end
    local more = Tried.would and Tried.would.attributes and Tried.would.attributes[5] or 0
    local _, spirit = ns.Plain(UnitStat("player", 5))
    if more == 0 or type(spirit) ~= "number" then
        return v
    end
    local sum = Tried.SPIRIT_MANA
    return v * (sum[1] + max(0, spirit + more) * sum[2]) / (sum[1] + spirit * sum[2])
end
-- The health the spirit gives a second (GetHealthRegenFromSpirit, the game's at the spirit now), what is tried's change
-- of the spirit followed while what would be is read, an estimate (Ikar 2026-11-26: "Everything should follow, every,
-- single, line. Not a single exception"): no sum of Forever's is known (neither sim models it), and the original
-- server's isn't Ikar's dwarf shaman's (spirit x 0.28 - 3.6 a tick of 2 s, 34 in 5 s standing at 64 spirit where he
-- had 33); its slope for the class, a point of spirit's share of a tick, added to the game's figure. What it gives the
-- lines says the asterisk after it (wouldBe's `estimate`); a class the original server hasn't, the
-- spirit's question alone. The spirit read, what it stands on (Tried.leaned): an attribute's change that can't be said
-- is its question. A class whose slope the probe measured in play is Forever's own, said with no question
-- (SPIRIT_MEASURED). The slopes and which are measured: Rules.lua's SPIRIT_HEALTH.
Tried.SPIRIT_HEALTH = ns.RULES.SPIRIT_HEALTH.classes
Tried.SPIRIT_MEASURED = ns.RULES.SPIRIT_HEALTH.measured
function Tried.HealthFromSpirit()
    local v = ns.Plain(GetHealthRegenFromSpirit())
    if type(v) ~= "number" then
        return nil
    end
    if Tried.leaned then
        Tried.leaned[5] = true
    end
    local more = Tried.would and Tried.would.attributes and Tried.would.attributes[5] or 0
    if more == 0 then
        return v
    end
    local slope = Tried.SPIRIT_HEALTH[select(2, UnitClass("player")) or ""]
    return slope and max(0, v + slope / 2 * more) or v
end
-- Whether what is tried (`tried`: Tried.With's) changes the spirit, the health it gives then an estimate: "estimate",
-- "unknown" for a class the original server hasn't (no slope: its figure as it is, the question alone); nil else, and
-- for a class whose slope is measured.
function Tried.SpiritGuess(tried)
    if not (tried and tried.attributes and (tried.attributes[5] or 0) ~= 0) then
        return nil
    end
    local class = select(2, UnitClass("player")) or ""
    if Tried.SPIRIT_MEASURED[class] then
        return nil
    end
    return Tried.SPIRIT_HEALTH[class] and "estimate" or "unknown"
end
-- The dodge the agility gives, a share of one (GetDodgeChanceFromAttribute, the game's at the agility now): what is
-- tried's change of the agility followed point for point.
function Tried.DodgeFromAgility()
    local v = ns.Plain(GetDodgeChanceFromAttribute())
    local _, now = ns.Plain(UnitStat("player", 2))
    local agility = attribute(2)
    if type(v) == "number" and type(now) == "number" and now > 0 and agility and agility ~= now then
        v = v * agility / now
    end
    return type(v) == "number" and v or nil
end
local PARTS = {
    HEALTH = function()
        local list, stamina = {}, attribute(3)
        local per = ns.Plain(UnitHPPerStamina("player"))
        if stamina and per then
            local first = STAMINA_BREAK or 20
            part(list, 3, min(first, stamina) + max(0, stamina - first) * per)
        end
        return list
    end,
    POWER = function()
        local list, intellect = {}, attribute(4)
        if intellect and manaShown() then
            local first, per = INTELLECT_BREAK or 20, MANA_PER_INTELLECT or 15
            part(list, 4, min(first, intellect) + max(0, intellect - first) * per)
        end
        return list
    end,
    ATTACK_AP = function()
        local list = {}
        for _, i in ipairs({ 1, 2 }) do
            local v = attribute(i)
            part(list, i, v and ns.Plain(GetAttackPowerForStat(i, v)))
        end
        return list
    end,
    RANGED_ATTACK_AP = function()
        local list = {}
        for _, i in ipairs({ 1, 2 }) do
            local v = attribute(i)
            part(list, i, v and ns.Plain(GetRangedAttackPowerForStat(i, v)))
        end
        return list
    end,
    -- the kind of attack shown: the spells' their intellect's, the weapons' their agility's, and their weapon skill
    -- against the level's most, 0.04 % a point either way: the original server adds it to the value it shows, as
    -- Forever's Skills tab says of it (GetCriticalHitChance; the full review of
    -- 2026-11-20)
    CRITCHANCE = function(channel)
        local list = {}
        if channel == "s" then
            local intellect = attribute(4)
            local spell = intellect and ns.Plain(GetSpellCritChanceFromStat(4, intellect))
            part(list, 4, spell and spell * 100, true)
        else
            local agility = attribute(2)
            local melee = agility and ns.Plain(GetCritChanceFromStat(2, agility))
            part(list, 2, melee and melee * 100, true)
            local have, most, name = weaponSkill(channel == "r" and 18 or 16)
            local v = have and (have - most) * PERCENT_PER_DEFENSE
            if v and (v >= 0.005 or v <= -0.005) then
                list[#list + 1] = { name = Stats.PartSum(string.format(L.STAT_SKILL_PART, name), have, most),
                    points = v, percent = true, match = "skill" }
            end
        end
        return list
    end,
    DODGE = function()
        local list = {}
        local v = Tried.DodgeFromAgility()
        part(list, 2, v and v * 100, true)
        defensePart(list, TOTALS.DODGE())
        return list
    end,
    PARRY = function()
        local list = {}
        defensePart(list, TOTALS.PARRY())
        return list
    end,
    BLOCK = function()
        local list = {}
        defensePart(list, TOTALS.BLOCK())
        return list
    end,
    -- (cut to a whole as the sheet's « %d » writes the spirit's, TOTALS' too)
    REGEN = function()
        local list = {}
        if hasMana() then
            local v = Tried.ManaFromSpirit()
            part(list, 5, v and floor(v * 5 + 1e-6))
        end
        return list
    end,
    -- out of a fight, standing, as the sheet takes it: three quarters of what the spirit gives
    HEALTH_REGEN = function()
        local list = {}
        local v = Tried.HealthFromSpirit()
        part(list, 5, v and floor(v * 0.75 * 5 + 1e-6))
        return list
    end,
    -- the shield's own block, as its tooltip writes it (« Bloquer : 20 », SHIELD_BLOCK_TEMPLATE: the game's data has it
    -- not), the strength's, one point in 20 as the sheet's strength tooltip says, and for a class that blocks the point
    -- the game's figure has less than both, shield or none (Tried.BLOCKERS)
    BLOCKVALUE = function()
        local list = {}
        local link = wornLink(17)
        local block = link and Stats.ShieldBlock(link)
        if block and block > 0 then
            list[#list + 1] = { name = itemName(link, 17), points = block, item = true, slot = 17 }
        end
        local strength = attribute(1)
        if strength then
            local v = floor(strength / STRENGTH_PER_BLOCK)
            if v ~= 0 then
                list[#list + 1] = { name = G("SPELL_STAT1_NAME", "Strength"), points = v }
            end
        end
        -- (never below 0: a figure of 0 has none to lose; the gear's own block value counted in it, as the game does)
        local _, classFile = UnitClass("player")
        local named = (block and block > 0 and block or 0) + (strength and floor(strength / STRENGTH_PER_BLOCK) or 0)
        if Tried.BLOCKERS[classFile] and (named >= 1 or (ns.Plain(GetShieldBlock()) or 0) > 0) then
            list[#list + 1] = { name = L.STAT_BASE, points = -1, tip = { lines = { L.STAT_BLOCK_BASE_TIP } } }
        end
        return list
    end,
    ARMOR = function()
        local list = {}
        for slot = FIRST_SLOT, LAST_SLOT do
            local link = wornLink(slot)
            local stats = Tried.Stats(link)
            local v = type(stats) == "table" and tonumber(stats.RESISTANCE0_NAME)
            if v and v ~= 0 then
                list[#list + 1] = { name = itemName(link, slot), points = v, item = true, slot = slot }
            end
        end
        local agility = attribute(2)
        part(list, 2, agility and agility * ARMOR_PER_AGILITY)
        return list
    end,
    -- the defence's column's four, against an enemy of the character's level: each its sum (Ikar 2026-11-23: "add
    -- the 4"; "I told you to mark any formulas no ?"), the armour's the game's own figure of the armour it names
    -- (each row the same by what it is, its figures beside it changing: `match`, the card kept open's mergeRows)
    ARMORCUT = function()
        local cut, armor = Stats.ArmorCut()
        return cut and { { name = G("STAT_ARMOR", "Armor") .. " " .. number(armor), points = cut, percent = true,
            match = "armor" } } or {}
    end,
    MISSED = function()
        local t = Stats.Taken()
        if not t then
            return {}
        end
        local list = { { name = L.STAT_BASE, points = t.miss - (t.have - t.most) * PERCENT_PER_DEFENSE, percent = true } }
        if t.have ~= t.most then
            list[2] = { name = Stats.PartSum(G("DEFENSE", "Defense"), t.have, t.most),
                points = (t.have - t.most) * PERCENT_PER_DEFENSE, percent = true, match = "defense" }
        end
        return list
    end,
    -- (as seen in Forever, whatever the defence: Rules.lua's ENEMY.critSeen)
    CRITTAKEN = function()
        local t = Stats.Taken()
        return t and { { name = L.STAT_SEEN, points = t.critChance, percent = true } } or {}
    end,
    -- (the dodge, the parry and the block with what is tried's change of each: Tried.Change)
    AVOIDANCE = function()
        local t = Stats.Taken()
        if not t then
            return {}
        end
        local list = {}
        for _, r in ipairs({ { L.STAT_MISSED, t.miss }, { G("STAT_DODGE", "Dodge"), Tried.Chance("DODGE") },
            { G("STAT_PARRY", "Parry"), Tried.Chance("PARRY") } }) do
            if type(r[2]) == "number" and r[2] > 0 then
                list[#list + 1] = { name = r[1], points = r[2], percent = true }
            end
        end
        return list
    end,
}
for _, s in ipairs(LIST) do
    s.parts = PARTS[s.of or s.key]
end

-- The sets worn: how many pieces of each, and the sets in the slots' order.
local function wornSets()
    local sets, order = {}, {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local link = wornLink(slot)
        local _, _, set = itemKind(link or "")
        if link and type(set) == "number" and set > 0 then
            if not sets[set] then
                order[#order + 1] = set
            end
            sets[set] = (sets[set] or 0) + 1
        end
    end
    return sets, order
end

-- What the next pieces of the sets worn would give of the value (Ikar 2026-11-19: "do 10, 1, 2 […], 4"): each set's
-- nearest bonus not had yet that changes it, named as the game names a set with its pieces, « Tenue de bataille
-- (2/3) », the 3 the pieces that bonus takes. Not a source: a row of its own (`next`), worked out on a tally of its
-- own and counted in none of the value's sums.
local function nextBonuses(t, sets, order)
    for _, set in ipairs(order) do
        local setName = C_Item and ns.Call(C_Item.GetItemSetInfo, set)
        local best
        for pieces, spell in (ns.ITEM_SETS and ns.ITEM_SETS[set] or ""):gmatch("(%d+):(%d+)") do
            pieces, spell = tonumber(pieces), tonumber(spell)
            if pieces > sets[set] and (not best or pieces <= best.pieces) and needsMet(spell) then
                -- (a rating not had yet: what the game makes of it, as for an item tried)
                local probe = { spec = t.spec, base = t.base, list = {}, flat = 0, whole = 1, ofBase = 0, open = false,
                    shares = {}, seen = {}, gear = t.gear, channel = t.channel, perPoint = t.triedPerPoint,
                    mode = t.mode, items = 0 }
                addSpell(probe, spell, string.format(G("ITEM_SET_NAME", "%s (%d/%d)"),
                    type(setName) == "string" and setName or "?", sets[set], pieces), ownPoints)
                local e = probe.list[1]
                if e and best and best.pieces == pieces then
                    -- two bonuses of the same pieces: one row
                    best.points = (e.points or best.points) and (best.points or 0) + (e.points or 0)
                    best.share = (e.share or best.share) and (best.share or 0) + (e.share or 0)
                    best.unsure = best.unsure or e.unsure
                    best.why = best.why or e.why
                elseif e then
                    best = e
                    best.pieces, best.kind, best.next = pieces, "set", true
                    best.percent = t.spec.percent and true or false
                end
            end
        end
        if best then
            t.list[#t.list + 1] = best
        end
    end
end

-- The speed's sources as the original server works the speed out (the full review of
-- 2026-11-20, two raises of a kind had both been counted, a mount's and a swim's none): of each kind of raise for how
-- the character moves, the strongest alone, those that stack multiplied, the better of those and the non-stacking
-- one, the strongest slow; the others said not stacking (`idle`). What the named ones leave of the speed, as a share
-- of what they come to, « Autres » (a mount whose speed the game keeps on a hidden aura); swimming from its own base
-- (4.72 yards a second, the sheet's figure against the running's 7).
local SWIM_BASE = 4.722222 / BASE_SPEED
local function speedOf(s, t)
    local strongest = {}
    for _, e in ipairs(t.list) do
        for kind, v in pairs(e.speeds or {}) do
            local role = speedRole(kind, t.mode)
            local best = strongest[role]
            if (role == "slow" and v < 0 and (not best or v < best.v))
                or ((role == "main" or role == "nonstack") and v > 0 and (not best or v > best.v)) then
                strongest[role] = { v = v, entry = e, kind = kind }
            end
        end
    end
    local stack = 1
    for _, e in ipairs(t.list) do
        if e.speeds then
            local counted, any = 0, false
            for kind, v in pairs(e.speeds) do
                local role = speedRole(kind, t.mode)
                local best = strongest[role]
                if role == "stack" then
                    stack, counted, any = stack * (1 + v / 100), counted + v, true
                elseif best and best.entry == e and best.kind == kind then
                    counted, any = counted + v, true
                end
            end
            e.points, e.idle = any and counted or nil, not any or nil
        end
    end
    local function share(role)
        return strongest[role] and strongest[role].v / 100 or 0
    end
    local expected = max(stack, 1 + share("nonstack")) * (1 + share("main")) * (1 + share("slow"))
        * (t.mode == "swim" and SWIM_BASE or 1)
    t.expected = expected
    local total = s.total and s.total()
    if type(total) == "number" and expected > 0 and not t.open and not Tried.would then
        local rest = (total / 100 / expected - 1) * 100
        if rest >= 0.5 or rest <= -0.5 then
            t.list[#t.list + 1] = { name = L.STAT_OTHER, points = rest, other = true, percent = true }
        end
    end
end

-- What a value is made of, out of a fight. First what it stands on (PARTS), a base the game gives named after where
-- it comes from (baseRow: the race's, the class's, the level's). Then what changes it: each item that
-- carries some of it, by how much, in the slots' order, with its enchantment; the sets' bonuses; each buff then each
-- debuff whose spell changes it, by its points or its share (with what that share comes to when it's the one share of
-- the whole, or a share of the base); each talent at its rank, each passive spell of the race or the class known; a
-- spell met as an aura not named again as a talent's or a passive's. Then, for a value the game gives the changes' sum
-- of (`numbers`), what's left, "Others": that sum less what's named, what the shares come to set apart. None left when
-- a source's points are unknown or a share can't be worked out (the armour's), and none of a point either way beside a
-- share, the game's rounding. Nil when nothing is found. With `withNext` (the card's), what the next pieces of the sets
-- worn would give too (nextBonuses), rows that are no source. With `full`, all of it tallied though the game says
-- nothing changes the value, and the tally itself returned third: what would be is compared with it. While Tried.would
-- is set, what the game's sums leave over (the base, « Autres ») is left out: they are the value's as it is.
-- (how many readings, for the tests: hud/tools/lua/scenarios/kept.lua)
Stats.readings = 0

-- (for the files after this one)
Shared.nextBonuses, Shared.speedOf, Shared.wornSets = nextBonuses, speedOf, wornSets
Shared.ARMOR_PER_AGILITY, Shared.PERCENT_PER_DEFENSE = ARMOR_PER_AGILITY, PERCENT_PER_DEFENSE
Shared.POWER_PER_DAMAGE, Shared.STRENGTH_PER_BLOCK = POWER_PER_DAMAGE, STRENGTH_PER_BLOCK
Shared.weaponSkill, Shared.SKILL_OF_WEAPON = weaponSkill, SKILL_OF_WEAPON
