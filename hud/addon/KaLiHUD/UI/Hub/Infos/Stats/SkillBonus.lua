-- KaLi HUD's attributes: a skill's bonus and where it comes from. Its head takes what it uses of the files before it,
-- in the TOC's order (Base.lua's Shared).
local _, ns = ...
local Shared = ns.StatsShared
local max, min, Stats, G, SOURCES, Tried = Shared.max, Shared.min, Shared.Stats, Shared.G, Shared.SOURCES, Shared.Tried
local showSources = Shared.showSources

-- ---------- A skill's bonus, where it comes from (Ikar 2026-11-18: "for fishing, I see only bonus +5, not the source")
-- ---------- The same tally for a skill line's bonus (UI/Hub/Infos/Skills.lua): the spells whose auras change that line
-- (Data/Effects.lua's 30 and 98, their misc the line), so the buffs, the enchantments (a fishing lure for a while, the
-- gloves' « Pêche +2 »), the sets, the talents and the race's passive spells; an item's own bonus, which Forever makes
-- one of the item's stats (a fishing rod's, its stat 117) that C_Item.GetItemStats keys by no name of the game's
-- strings, read from the item's line as the game words it (TOOLTIP_ITEM_STAT_SKILL_<skill>_INCREASE, _DECREASE:
-- inferred, the strings this build's and the rods carrying the stat, unverified in game); what's left « Autres ».
-- Defence keeps its attribute's (SOURCES.DEFENSE). Each skill line's word in those strings, by SkillLine's id (checked
-- against this build's French names; jewelcrafting's line isn't in it).
local SKILL_WORDS = {
    [171] = "ALCHEMY", [44] = "AXES", [164] = "BLACKSMITHING", [45] = "BOWS", [185] = "COOKING", [226] = "CROSSBOWS",
    [173] = "DAGGERS", [118] = "DUAL_WIELDING", [333] = "ENCHANTING", [202] = "ENGINEERING", [129] = "FIRST_AID",
    [356] = "FISHING", [473] = "FIST_WEAPONS", [46] = "GUNS", [182] = "HERBALISM", [165] = "LEATHERWORKING",
    [54] = "MACES", [186] = "MINING", [229] = "POLEARMS", [393] = "SKINNING", [136] = "STAVES", [43] = "SWORDS",
    [197] = "TAILORING", [176] = "THROWN_WEAPONS", [172] = "TWO-HANDED_AXES", [160] = "TWO-HANDED_MACES",
    [55] = "TWO-HANDED_SWORDS", [228] = "WANDS",
}
Stats.SKILL_WORDS = SKILL_WORDS

-- A pattern for one of the game's strings holding one number (« %1$d » or « %d »), from its start, that number
-- caught; nil for one without it.
local function numberPattern(text)
    if type(text) ~= "string" then
        return nil
    end
    local before, after = text:match("^(.-)%%1%$d(.*)$")
    if not before then
        before, after = text:match("^(.-)%%d(.*)$")
    end
    if not before then
        return nil
    end
    local function plain(s)
        return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
    end
    return "^" .. plain(before) .. "(%d+)" .. plain(after)
end

-- What the item in `slot` gives the skill by its own line: raised by one, lowered by the other; 0 for none.
local function skillLine(word)
    local up = numberPattern(G("TOOLTIP_ITEM_STAT_SKILL_" .. word .. "_INCREASE"))
    local down = numberPattern(G("TOOLTIP_ITEM_STAT_SKILL_" .. word .. "_DECREASE"))
    if not (up or down) then
        return nil
    end
    return function(slot)
        local data = C_TooltipInfo and ns.Call(C_TooltipInfo.GetInventoryItem, "player", slot)
        local v = 0
        for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
            local text = type(line) == "table" and ns.Plain(line.leftText)
            if type(text) == "string" then
                text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                local n = up and tonumber(text:match(up))
                if n then
                    v = v + n
                else
                    n = down and tonumber(text:match(down))
                    v = v - (n or 0)
                end
            end
        end
        return v
    end
end

local SKILL_AURAS = { [30] = true, [98] = true }
local skillSpecs = {}
local function skillSpec(skill)
    if skill == 95 then
        return SOURCES.DEFENSE
    end
    local spec = skillSpecs[skill]
    if not spec then
        local word = SKILL_WORDS[skill]
        -- (an enchantment's points, the game's own stat of it: « Dépeçage avancé », ENCHANTS' SKINNING)
        spec = { gear = {}, flat = SKILL_AURAS, misc = function(misc) return misc == skill end,
            itemLine = word and skillLine(word) or nil, enchanted = word and "ITEM_MOD_" .. word .. "_SHORT" or nil }
        skillSpecs[skill] = spec
    end
    return spec
end

-- A skill's bonus as an attribute's line is: its sources, its figures (its `rank`, then with its `bonus`).
function Stats.SkillLine(skill, rank, bonus)
    return { key = "SKILL" .. tostring(skill), sources = skillSpec(skill), numbers = function()
        return rank, rank + bonus, max(bonus, 0), min(bonus, 0)
    end }
end

-- Under a skill's tooltip, where its bonus comes from, each source a line as an attribute's: `rank` its rank before
-- it, `bonus` the bonus, as the skills tab gives them. Nothing without a bonus, nor during a fight; a skill whose
-- reading failed once isn't read again this session, as an attribute's.
local brokenSkills = {}
function Stats.ShowSkillSources(tooltip, skill, rank, bonus)
    if type(bonus) ~= "number" or bonus == 0 or type(rank) ~= "number" or brokenSkills[skill] then
        return
    end
    -- (a tooltip drawn anew read anew: a pass of its own, Tried.Kept)
    Tried.NewPass()
    if not ns.SafeCall(showSources, tooltip, Stats.SkillLine(skill, rank, bonus)) then
        brokenSkills[skill] = true
    end
end
