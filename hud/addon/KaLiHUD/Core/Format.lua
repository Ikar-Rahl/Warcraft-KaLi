-- Numbers as the player's language writes them: decimals, thousands, percentages, durations. No game call but the
-- locale's strings, so the tests run it as it is.
local _, ns = ...

local Format = {}
ns.Format = Format

local floor, abs = math.floor, math.abs

-- What was written, kept by what it was written from, in the player's language (ns.LOCALE, as the tests change it):
-- a number written again makes nothing, Lua keeping one string of each text, where its pieces had been made anew each
-- time (the digits, the groups, the decimal's), some forty at each of the character sheet's events (the profile of
-- 2026-11-27). MEMO texts at most each, then begun again.
local MEMO = 512
local function memoOf(m)
    if m.locale ~= ns.LOCALE or m.count >= MEMO then
        m.locale, m.count, m.texts = ns.LOCALE, 0, {}
    end
    return m.texts
end
-- (a figure kept where it is one: none for nan, which Lua can't key)
local function keep(m, texts, n, text)
    if n >= -1e15 and n <= 1e15 then
        texts[n] = text
        m.count = m.count + 1
    end
    return text
end

-- 1234567 -> "1 234 567" in French, "1,234,567" in English; grouped from the language's THOUSANDS_FROM figures
-- (Castilian's five, as the RAE writes them: 1500, 12 500). Its groups in one list of its own, emptied at each (a
-- table made for each number written, the profile of 2026-11-27: every text of the bar's).
local parts, numbers = {}, {}
function Format.Number(n)
    n = floor(n + 0.5)
    local texts = memoOf(numbers)
    local text = texts[n]
    if text then
        return text
    end
    local s = tostring(abs(n))
    if #s < (tonumber(ns.L.THOUSANDS_FROM) or 4) then
        return keep(numbers, texts, n, (n < 0 and "-" or "") .. s)
    end
    wipe(parts)
    local first = #s % 3
    if first > 0 then
        parts[1] = s:sub(1, first)
    end
    for i = first + 1, #s, 3 do
        parts[#parts + 1] = s:sub(i, i + 2)
    end
    return keep(numbers, texts, n, (n < 0 and "-" or "") .. table.concat(parts, ns.L.THOUSANDS))
end

-- 40.25 -> "40,3" in French. (By its places, their pattern made once.)
local decimals = {}
function Format.Decimal(v, places)
    places = places or 1
    local m = decimals[places]
    if not m then
        m = { pattern = "%." .. places .. "f" }
        decimals[places] = m
    end
    local texts = memoOf(m)
    local text = texts[v]
    if text then
        return text
    end
    return keep(m, texts, v, (string.format(m.pattern, v):gsub("%.", ns.L.DECIMAL)))
end

-- 12400 -> "12,4k"; 2500000 -> "2,5M"; below 1000 as it is.
function Format.Short(n)
    local a = abs(n)
    if a >= 1e6 then
        return Format.Decimal(n / 1e6, 1) .. "M"
    elseif a >= 1e4 then
        return Format.Decimal(n / 1e3, 1) .. "k"
    end
    return Format.Number(n)
end

-- 0.423 -> "42 %" in French.
local percents = {}
function Format.Percent(fraction)
    local n = floor(fraction * 100 + 0.5)
    local texts = memoOf(percents)
    return texts[n] or keep(percents, texts, n, string.format(ns.L.PERCENT, n))
end

-- A percentage given as one, with decimals: 12.46 -> "12,5 %" in French (the character sheet's one place). (By its
-- places, the language's pattern kept with them.)
local shares = {}
function Format.PercentOf(value, places)
    places = places or 1
    local m = shares[places]
    if not m then
        m = {}
        shares[places] = m
    end
    local texts = memoOf(m)
    local text = texts[value]
    if text then
        return text
    end
    if m.patternOf ~= ns.L.PERCENT then
        m.patternOf = ns.L.PERCENT
        m.pattern = (ns.L.PERCENT:gsub("%%d", "%%s"))
    end
    return keep(m, texts, value, m.pattern:format(Format.Decimal(value, places)))
end

-- Seconds as "2 h 05", "12 min", "45 s"; nil or a negative or endless time as "?".
function Format.Duration(seconds)
    if not ns.Finite(seconds) or seconds < 0 then
        return "?"
    end
    local L = ns.L
    if seconds >= 3600 then
        local h = floor(seconds / 3600)
        if h >= 100 then
            return string.format(L.HOURS, h)
        end
        return string.format(L.HOURS_MINUTES, h, floor(seconds % 3600 / 60))
    elseif seconds >= 60 then
        return string.format(L.MINUTES, floor(seconds / 60))
    end
    return string.format(L.SECONDS, floor(seconds))
end

-- Map coordinates (0..1) as the map shows them: "40,2 · 42,8".
function Format.Coords(x, y)
    return Format.Decimal(x * 100, 1) .. " · " .. Format.Decimal(y * 100, 1)
end

-- A text cut by whole letters (UTF-8), never inside one: an accented letter is two bytes, and a cut by bytes alone
-- left half of one, drawn as a broken character (the review of 2026-12-21: a round button's three letters, a name).
-- Its first `n` letters.
function Format.Letters(text, n)
    local count = 0
    for at in text:gmatch("()[%z\1-\127\194-\244][\128-\191]*") do
        count = count + 1
        if count > n then
            return text:sub(1, at - 1)
        end
    end
    return text
end

-- As much of it as `bytes` hold, what the saved data takes: back to where a letter starts.
function Format.Bytes(text, bytes)
    if #text <= bytes then
        return text
    end
    local at = bytes
    local after = text:byte(at + 1)
    while at > 0 and after >= 128 and after < 192 do
        at = at - 1
        after = text:byte(at + 1)
    end
    return text:sub(1, at)
end
