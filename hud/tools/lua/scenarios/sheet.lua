-- Blizzard's own character sheet for Forever (its PaperDollFrame.lua, PaperDollFrameStats.lua and their constants, as
-- its addon loads them, the reference copy's) run beside the addon's lines, on every character kept from play
-- (hud/tools/lua/corpus.lua) and on the fake's own, with its weapons: each value the sheet writes, the addon writes;
-- what each attribute gives by the sheet's tooltip, the addon's card says. A build that changes the sheet's sums shows
-- here once its source is taken.
-- (Ikar 2026-12-15: "With all kind of tests you may figure out, using as much game file as possible to validate.")
local F = FakeWoW
login()
local corpus, words = corpus(), gameWords()

-- The sheet's game: the fake's, the short names Blizzard's code has, the build's own strings; what none of them has is
-- counted (`missing`).
local env, missing, unsaid, figures = {}, {}, nil, {}
env._G = env
-- (the game's format takes « %.1F » too. The figures it writes are kept, `figures`: a sentence's own numbers, « toutes
-- les 5 s », aren't the character's)
env.format = function(text, ...)
    text = text:gsub("(%%%d*%.?%d*)F", "%1f")
    local at = 0
    for code in text:gsub("%%%%", ""):gmatch("%%[%d%.]*%a") do
        at = at + 1
        local ok, written = pcall(string.format, code, (select(at, ...)))
        figures[#figures + 1] = ok and tonumber(written) or nil
    end
    return string.format(text, ...)
end
env.string = setmetatable({ format = env.format }, { __index = string })
env.floor, env.ceil, env.max, env.min = math.floor, math.ceil, math.max, math.min
env.HIGHLIGHT_FONT_COLOR_CODE, env.FONT_COLOR_CODE_CLOSE = "|cffffffff", "|r"
env.RED_FONT_COLOR_CODE, env.GREEN_FONT_COLOR_CODE = "|cffff2020", "|cff20ff20"
env.strupper, env.INVSLOT_MAINHAND, env.INVSLOT_OFFHAND, env.INVSLOT_RANGED = string.upper, 16, 17, 18
env.LE_UNIT_STAT_STRENGTH, env.LE_UNIT_STAT_AGILITY, env.LE_UNIT_STAT_STAMINA = 1, 2, 3
env.LE_UNIT_STAT_INTELLECT, env.LE_UNIT_STAT_SPIRIT, env.MAX_SPELL_SCHOOLS = 4, 5, 7
env.GREEN_FONT_COLOR = { WrapTextInColorCode = function(_, text) return text end }
env.BreakUpLargeNumbers = function(v)
    return v == math.floor(v) and tostring(v) or ("%.2f"):format(v)
end
env.CreateFromMixins = function(...)
    local out = {}
    for i = 1, select("#", ...) do
        for k, v in pairs((select(i, ...)) or {}) do
            out[k] = v
        end
    end
    return out
end
env.Enum = setmetatable({}, { __index = function(_, kind)
    return Enum[kind] or setmetatable({}, { __index = function(_, name) return name end })
end })
local function none()
    return nil
end
env.GetPVPGearStatRules, env.GetOverrideSpellPowerByAP, env.UnitIsPlayer = none, function() return 0 end, function()
    return true
end
env.IsRangedWeapon = function()
    return (ns.Plain(UnitRangedDamage("player")) or 0) > 0
end
env.IsDualWielding = function()
    return select(2, UnitAttackSpeed("player")) ~= nil
end
env.UnitEffectiveLevel = UnitLevel
-- (a class's own sentence, which the build has or hasn't: the sheet says the common one then)
local OWN_WORDS = "^[A-Z]+_[A-Z_]+_TOOLTIP$"
-- (the fake's functions before a character is played again, and Lua's own)
local atRest, LUA = {}, { pairs = true, ipairs = true, select = true, tonumber = true, tostring = true, unpack = true,
    type = true, next = true, pcall = true, setmetatable = true }
for name, v in pairs(_G) do
    atRest[name] = type(v) == "function" and v or nil
end
setmetatable(env, { __index = function(_, name)
    local v = rawget(_G, name)
    if type(v) == "function" and v == atRest[name] and not LUA[name] then
        -- (the fake's own answer, not the character's: what its record hasn't; the line that asks it isn't compared)
        unsaid = unsaid or name
    elseif v == nil and words[name] then
        v = words[name]:gsub("(%%%d*%.?%d*)F", "%1f")
    end
    if v == nil and type(name) == "string" and not name:find(OWN_WORDS) then
        missing[name] = true
    end
    return v
end })
for _, file in ipairs(sheetFiles()) do
    local run = assert(loadstring(file[2], file[1]))
    setfenv(run, env)
    run()
end
missing = {}

-- The numbers a text writes, in their order, its colours and icons out, its decimals' and thousands' marks either
-- language's.
local function numbers(text)
    text = tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
    text = text:gsub("(%d)[ \194\160\226\128\175]+(%d%d%d)%f[%D]", "%1%2"):gsub("(%d),(%d)", "%1.%2")
    local out = {}
    for n in text:gmatch("%d+%.?%d*") do
        out[#out + 1] = tonumber(n)
    end
    return out
end
local function holds(list, n)
    for _, m in ipairs(list) do
        if math.abs(m - n) < 1e-6 then
            return true
        end
    end
    return false
end
local function sheet(key)
    local frame, written = CreateFrame("Frame"), ""
    frame.Value = { SetText = function(_, text) written = text end }
    unsaid, figures = nil, {}
    local ok, err = pcall(env.PAPERDOLL_STATINFO[key].updateFunc, frame, "player")
    return ok, ok and written or err, frame, unsaid
end

-- The sheet's lines, each with the addon's: the sheet's figure in one of them, where it writes the best of several the
-- addon writes apart (Ikar 2026-11-30: "if they are separate, separate them") or the spells' least.
local OURS = { HITCHANCE = { "MELEE_HIT", "RANGED_HIT", "SPELL_HIT" }, CRITCHANCE = { "MELEE_CRIT", "RANGED_CRIT", "SPELL_CRIT" },
    HASTE = { "MELEE_HASTE", "RANGED_HASTE", "SPELL_HASTE" }, SPELLPOWER = { "SPELLPOWER_HOLY", "SPELLPOWER_FIRE",
    "SPELLPOWER_NATURE", "SPELLPOWER_FROST", "SPELLPOWER_SHADOW", "SPELLPOWER_ARCANE" }, FIRE_RESIST = { "FIRE" },
    NATURE_RESIST = { "NATURE" }, FROST_RESIST = { "FROST" }, SHADOW_RESIST = { "SHADOW" }, ARCANE_RESIST = { "ARCANE" } }
local LINES, KEYS = {}, {}
for _, s in ipairs(ns.Stats.LIST) do
    KEYS[s.key] = s
end
for _, category in ipairs(env.PAPERDOLL_STATCATEGORIES) do
    for _, line in ipairs(category.unit == "player" and category.stats or {}) do
        LINES[#LINES + 1] = line.stat
    end
end
for _, school in ipairs({ "FIRE_RESIST", "NATURE_RESIST", "FROST_RESIST", "SHADOW_RESIST", "ARCANE_RESIST" }) do
    LINES[#LINES + 1] = school
end
for _, line in ipairs(LINES) do
    for _, key in ipairs(OURS[line] or { line }) do
        expect(KEYS[key], "the sheet's line " .. line .. " has none of the addon's (" .. key .. ")")
    end
end

-- What an attribute gives by the sheet's tooltip, each of its figures on the addon's card of it. (`first`: the first
-- alone. The sheet's block value for the strength is a point above the game's own figure: Rules.lua's BLOCKERS,
-- measured on nineteen strengths.)
local ATTRIBUTES = { { "STRENGTH", first = true }, { "AGILITY" }, { "STAMINA" }, { "INTELLECT" }, { "SPIRIT" } }
local function card(key)
    local name = "KaLiHUD_Attr_" .. key
    ns.Hub.Object(name).OnEnter(ns.HubButtons.Get(name) or UIParent)
    local text = table.concat((ns.StatCard.Lines()), "\n")
    ns.Hub.Object(name).OnLeave()
    return text
end

local names, said, read, compared = {}, {}, {}, 0
for name in pairs(corpus.states) do
    names[#names + 1] = name
end
table.sort(names)
local function wrong(what)
    if not said[what] then
        said[what] = true
        expect(false, what)
    end
end
local function compare(name, whole)
    for _, line in ipairs(LINES) do
        local ok, written, frame, unread = sheet(line)
        if unread and not whole then
            read[line] = read[line] or 0
        elseif not ok then
            wrong("the sheet's " .. line .. " raises: " .. tostring(written))
        else
            read[line] = (read[line] or 0) + 1
            local mine = {}
            for _, key in ipairs(OURS[line] or { line }) do
                for _, n in ipairs(numbers(KEYS[key].value() or "")) do
                    mine[#mine + 1] = n
                end
            end
            -- (a chance cut to a whole on the sheet, its own figure whole: to the addon's tenth)
            local theirs = written:find("^%d+%%$") and frame.numericValue and { math.floor(frame.numericValue * 10 + 0.5) / 10 }
                or numbers(written)
            for _, n in ipairs(theirs) do
                compared = compared + 1
                -- (none of it, and the addon writes nothing)
                if not holds(mine, n) and not (n == 0 and #mine == 0) then
                    wrong(line .. " of " .. name .. ": the sheet's " .. written .. ", the addon's "
                        .. table.concat(mine, " "))
                end
            end
        end
    end
    for _, attribute in ipairs(ATTRIBUTES) do
        local key = attribute[1]
        local ok, _, frame, unread = sheet(key)
        local gives, shown = ok and (whole or not unread) and figures or {}, numbers(card(key))
        for i = 1, attribute.first and math.min(1, #gives) or #gives do
            compared = compared + 1
            if not holds(shown, gives[i]) and gives[i] ~= 0 then
                wrong(key .. " of " .. name .. " gives by the sheet « " .. frame.tooltip2 .. " », " .. gives[i]
                    .. " not on the card: " .. table.concat(shown, " "))
            end
        end
    end
end
compare("the fake's warrior", true)
-- (what the first records kept no answer of: none of it, 0)
local NONE_KEPT = { "GetOverrideAPBySpellPower", "GetArmorPenetration", "GetSpellPenetration", "GetExpertise",
    "GetMeleeHaste", "GetRangedHaste", "UnitSpellHaste player" }
for _, name in ipairs(names) do
    local state, zeros = stateOf(corpus, name), {}
    for _, call in ipairs(state.calls and NONE_KEPT or {}) do
        zeros[call] = (state.calls[call] or {})[1] == nil and { 0, 0, 0 } or nil
    end
    inState(stateOver(state, { calls = state.calls and zeros }), function()
        compare(name)
    end)
end
for name in pairs(missing) do
    wrong("the sheet asks for " .. name .. ", which the fake game hasn't")
end
for _, line in ipairs(LINES) do
    expect((read[line] or 0) > 0, "the sheet's " .. line .. " is compared on no character")
end
expect(compared > 1000, "the sheet's figures aren't compared: " .. compared)
