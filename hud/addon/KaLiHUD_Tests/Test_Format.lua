-- Numbers as the player's language writes them.
local T = KaLiHUDTests
local ns = KaLiHUDDev.ns
local Format, L = ns.Format, ns.L

T.Add("format", "thousands, decimals and percentages", function()
    T.Eq(Format.Number(1234567), "1" .. L.THOUSANDS .. "234" .. L.THOUSANDS .. "567", "thousands")
    T.Eq(Format.Number(999), "999", "under a thousand")
    T.Eq(Format.Number(-1500), "-1" .. L.THOUSANDS .. "500", "negative")
    T.Eq(Format.Decimal(40.26, 1), "40" .. L.DECIMAL .. "3", "decimal")
    T.Eq(Format.Percent(0.423), string.format(L.PERCENT, 42), "percent")
    T.Eq(Format.Coords(0.402, 0.428), "40" .. L.DECIMAL .. "2 · 42" .. L.DECIMAL .. "8", "coordinates")
    -- the game's own French puts a no-break space there; its fonts lack the narrow one (a square, Ikar 2026-11-15)
    T.Eq(L.THOUSANDS, ns.LOCALE == "frFR" and "\194\160" or ",", "a thousands separator the game's fonts draw")
end)

-- Each language's own rules (Ikar 2026-11-21: "with each language it own rules"): Castilian groups thousands as the
-- RAE does, by a space and from five figures; English from four, by a comma.
T.Add("format", "thousands as each language writes them: Castilian from five figures, by a space", function()
    local was = ns.LOCALE
    ns.LOCALE = "esES"
    local four, five = Format.Number(1500), Format.Number(12500)
    ns.LOCALE = "enUS"
    local english = Format.Number(1500)
    ns.LOCALE = was
    T.Eq(four, "1500", "Castilian: four figures, not grouped")
    T.Eq(five, "12\194\160500", "Castilian: five, a no-break space")
    T.Eq(english, "1,500", "English: four, a comma")
end)

-- The review of 2026-12-21: a cut by bytes left half an accented letter, a broken character on the button.
T.Add("format", "a text cut by whole letters, never inside one", function()
    T.Eq(Format.Letters("abé", 3), "abé", "three letters, the third of two bytes")
    T.Eq(Format.Letters("Élite", 3), "Éli", "three letters, the first of two bytes")
    T.Eq(Format.Letters("ab", 3), "ab", "a text shorter than asked")
    T.Eq(Format.Letters("", 3), "", "no text")
    T.Eq(Format.Letters("日本語の", 3), "日本語", "three letters of three bytes")
    T.Eq(Format.Bytes("abé", 3), "ab", "three bytes ending inside a letter: back to its start")
    T.Eq(Format.Bytes("abé", 4), "abé", "what fits whole")
    T.Eq(Format.Bytes("日本語", 4), "日", "four bytes of three-byte letters: one letter")
    T.Eq(Format.Bytes("😀😀", 7), "😀", "seven bytes of four-byte letters: one letter")
    T.Eq(Format.Bytes("abc", 0), "", "no room")
    local long = string.rep("😀", 40)
    local name = ns.Hub.CleanName("  " .. long .. "  ")
    T.Eq(name, string.rep("😀", 30), "a name of forty four-byte letters: the thirty that are saved, not refused")
    T.Eq(ns.Hub.CleanName("  Élite  "), "Élite", "a name's blanks round it gone")
    T.Eq(ns.Hub.CleanName("   "), nil, "no name")
    T.Eq(ns.Hub.CleanName(string.rep("a", 119) .. "é"), string.rep("a", 119), "a name cut before a letter that doesn't fit")
end)

T.Add("format", "short numbers", function()
    T.Eq(Format.Short(950), "950", "small")
    T.Eq(Format.Short(12400), "12" .. L.DECIMAL .. "4k", "thousands")
    T.Eq(Format.Short(2500000), "2" .. L.DECIMAL .. "5M", "millions")
end)

T.Add("format", "durations, and none for a time that never comes", function()
    T.Eq(Format.Duration(45), string.format(L.SECONDS, 45), "seconds")
    T.Eq(Format.Duration(125), string.format(L.MINUTES, 2), "minutes")
    T.Eq(Format.Duration(7500), string.format(L.HOURS_MINUTES, 2, 5), "hours")
    T.Eq(Format.Duration(nil), "?", "nil")
    T.Eq(Format.Duration(0 / 0), "?", "nan")
    T.Eq(Format.Duration(math.huge), "?", "inf")
    T.Eq(Format.Duration(-3), "?", "negative")
end)
