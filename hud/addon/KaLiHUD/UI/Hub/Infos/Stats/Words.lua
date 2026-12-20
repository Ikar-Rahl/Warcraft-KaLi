-- KaLi HUD's attributes: what the game's own words say of a source. The data (Data/Effects.lua) is a build's, taken
-- once; the words are the game's now, with what is changed while people play (the research of 2026-12-15: five values
-- had moved since the build; and a share no total of the game's corrects, the threat's, the healing taken's, has
-- nothing else to be held against). So each figure that comes from the data alone is held against them: a talent's at
-- its rank, a buff's from a caster of another level, and a set's, an enchantment's, an item's, a passive spell's.
local _, ns = ...
local Shared = ns.StatsShared

local Words = {}
Shared.Words = Words

-- The figures of a text of the game's, in its order, as the client's language writes them: « 2,5 », « 1 250 » or
-- « 1,250 » (its LARGE_NUMBER_SEPERATOR, a no-break space as a space); its colours and icons left out.
local function spaced(text)
    return (text:gsub("\194\160", " "):gsub("\226\128\175", " "))
end
function Words.Figures(text)
    local list, group = {}, LARGE_NUMBER_SEPERATOR
    text = spaced(text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|T.-|t", ""))
    if type(group) == "string" and group ~= "" then
        text = text:gsub("(%d)%" .. spaced(group) .. "(%d%d%d)%f[%D]", "%1%2")
    end
    for figure in text:gmatch("%d+[.,]?%d*") do
        list[#list + 1] = tonumber((figure:gsub(",", ".")))
    end
    return list
end
-- The same by figure, { found = { [figure] = true }, n = how many }; nil for a text that states none.
function Words.Said(text)
    local found, n = {}, 0
    for _, v in ipairs(Words.Figures(text)) do
        if not found[v] then
            found[v], n = true, n + 1
        end
    end
    return n > 0 and { found = found, n = n } or nil
end

-- Whether they state a figure of the data's: itself, or the whole the game writes it as; of one that grows with the
-- level (`grows`), one a point off, its words rounded where the server cuts it.
local function stated(said, v, grows)
    v = math.abs(v)
    local off = grows and 1 or v % 1 ~= 0 and 0.5
    if said.found[v] or not off then
        return said.found[v] == true
    end
    for w in pairs(said.found) do
        if math.abs(w - v) <= off then
            return true
        end
    end
    return false
end
-- The data's figure, held against them: itself where they state it, or say nothing; where they state one other, of a
-- spell that has only one (`alone`), that one, the game's now; else nil, theirs not known among several.
function Words.Held(v, said, alone, grows)
    if v == nil or not said or stated(said, v, grows) then
        return v
    end
    local only = alone and said.n == 1 and next(said.found)
    return only and (v < 0 and -only or only) or nil
end

-- A buff's or a debuff's, of its own tooltip's text (its second line), by its auraInstanceID while the auras kept
-- stand (Tried.ReadAuras); nil where the game gives none of it (hidden in a fight).
local auras = {}
function Words.NewAuras()
    auras = {}
end
function Words.OfAura(aura)
    local instance = ns.Plain(aura.auraInstanceID)
    if not instance or not C_TooltipInfo then
        return nil
    end
    local said = auras[instance]
    if said == nil then
        local data
        if ns.Plain(aura.isHarmful) then
            data = ns.Plain(ns.Call(C_TooltipInfo.GetUnitDebuffByAuraInstanceID, "player", instance))
        else
            data = ns.Plain(ns.Call(C_TooltipInfo.GetUnitBuffByAuraInstanceID, "player", instance))
        end
        local lines = type(data) == "table" and ns.Plain(data.lines)
        local line = type(lines) == "table" and ns.Plain(lines[2])
        local text = type(line) == "table" and ns.Plain(line.leftText)
        if type(text) ~= "string" then
            return nil
        end
        said = Words.Said(text) or { found = {}, n = 0 }
        auras[instance] = said
    end
    return said
end

-- A learned talent's at its rank (C_TooltipInfo.GetTraitEntry, the talent frame's tooltip), its « 3/5 » left out; nil
-- where it says none (its text not loaded yet: asked again next time). Ikar 2026-11-21, "review all talent, all
-- similar assumption, can't you test them ?": the probe (/khprobe talents, hud/tools/check_talents.py) found Mental
-- Dexterity's 33, 66 and 100 % in the game's words, where the data's values by rank say 50, 100 and 150; the game
-- counts the first (its base, to the point).
function Words.OfTalent(talent)
    if talent.says == nil and talent.entryID and C_TooltipInfo then
        local data, texts = ns.Call(C_TooltipInfo.GetTraitEntry, talent.entryID, talent.rank), {}
        for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
            local text = ns.Plain(line.leftText)
            texts[#texts + 1] = type(text) == "string" and text:gsub("%d+%s*/%s*%d+", "") or nil
        end
        talent.says = Words.Said(table.concat(texts, "\n"))
    end
    return talent.says
end

-- A spell's, of its description (C_Spell.GetSpellDescription), read once and kept: at another level it may say another
-- figure; its text not loaded yet, the game says when it is, and the lines are read again. `false` for none.
local spells = {}
function Words.OfSpell(spell)
    local said = spells[spell]
    if said == nil then
        local text = C_Spell and ns.Plain(ns.Call(C_Spell.GetSpellDescription, spell))
        said = type(text) == "string" and Words.Said(text) or false
        spells[spell] = said
    end
    return said
end
ns.On("SPELL_TEXT_UPDATE", function(_, spell)
    if spells[spell] == false then
        spells[spell] = nil
        ns.Later("stat words", Shared.reread)
    end
end)
ns.On("PLAYER_LEVEL_UP", function()
    wipe(spells)
end)

-- Where they say otherwise than the data, kept for the bug report: a table to be taken anew (hud/tools/make_effects.py
-- --hotfixes). { [spell] = { the data's figure, theirs or false } }.
Words.others = {}
function Words.Note(spell, v, held)
    local kept = Words.others[spell]
    if held == v then
        Words.others[spell] = nil
    elseif not kept or kept[1] ~= v or kept[2] ~= (held or false) then
        Words.others[spell] = { v, held or false }
    end
end
function Words.Text()
    local out = {}
    for spell, o in pairs(Words.others) do
        out[#out + 1] = string.format("%d (%s): %.4g -> %s", spell, Shared.spellName(spell), o[1],
            o[2] and string.format("%.4g", o[2]) or "?")
    end
    table.sort(out)
    return #out > 0 and "the game's words otherwise than its data: " .. table.concat(out, ", ") or nil
end
