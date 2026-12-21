-- KaLi HUD's saved data: loading, repairs, and what goes before saving. Fresh tables only.
local T = KaLiHUDTests
local DB = KaLiHUDDev.ns.DB

T.Add("db", "no saved data: defaults read through, nothing written", function()
    local db, info = DB.Open(nil)
    T.True(info.firstRun, "first run")
    T.Eq(db.options.statusLeft, "xp", "default read")
    T.Eq(rawget(db.options, "statusLeft"), nil, "not written")
    T.Eq(db.version, DB.VERSION, "version")
end)

T.Add("db", "a newer version is refused and left as it is", function()
    local saved = { version = DB.VERSION + 1, pins = { rowL1 = "X" } }
    local db, why = DB.Open(saved)
    T.Eq(db, nil, "refused")
    T.True(tostring(why):find("version", 1, true), "says why")
    T.Eq(saved.pins.rowL1, "X", "untouched")
    T.Eq(DB.Open("nonsense"), nil, "not a table")
    T.Eq(DB.Open({ version = 0 / 0 }), nil, "no version")
end)

T.Add("db", "wrong values are put right, unknown ones kept", function()
    local saved = {
        version = 1,
        options = { statusLeft = "rainbow", plate = "yes", reach = 900, future = 3 },
        pins = { rowL1 = 5, rowR1 = "MultiBarRight" },
        items = { a = 3, b = { side = "up" }, c = { side = "left", order = 2 } },
        gold = { x = { money = 0 / 0 }, y = { money = 5 } },
    }
    local db, info = DB.Open(saved)
    T.Eq(rawget(db.options, "statusLeft"), nil, "a choice it doesn't have")
    T.Eq(db.options.statusLeft, "xp", "back to the default")
    T.Eq(rawget(db.options, "plate"), nil, "the wrong type")
    T.Eq(rawget(db.options, "reach"), nil, "a reach past the most")
    T.Eq(db.options.future, 3, "an option of a later version")
    T.Eq(db.pins.rowL1, 5, "an earlier build's pins, left unread")
    T.Eq(db.items.a, nil, "an item that isn't a table")
    T.Eq(db.items.b, nil, "an item on no side")
    T.Eq(db.items.c.order, 2, "an item")
    T.Eq(db.gold.x, nil, "gold that isn't a number")
    T.Eq(db.gold.y.money, 5, "gold")
    T.Eq(info.fixed, 6, "repairs counted")
    T.Eq(DB.Open({ version = 1 }).items ~= nil, true, "missing tables made")
end)

T.Add("db", "the reach and component margins validate against their ranges", function()
    for _, bad in ipairs({ -1, 0 / 0, 1 / 0, "40" }) do
        local db = DB.Open({ version = 1, options = { reach = bad, marginBars = -5, statusLeftTexture = "neon" } })
        T.Eq(rawget(db.options, "reach"), nil, "refused: " .. tostring(bad))
        T.Eq(rawget(db.options, "marginBars"), nil, "out-of-range margin reset")
        T.Eq(rawget(db.options, "statusLeftTexture"), nil, "unknown texture reset")
    end
    local ok = DB.Open({
        version = 1,
        options = { reach = 25, bridge = 70, marginBars = 14, minimapDielScale = 110, statusLeftTexture = "striped" },
        items = {
            a = { side = "ring", order = 10, angle = 215, show = "hover" },
            b = { side = "pocketLeft", order = 20, show = "always", slot = 3 },
            badSlot = { side = "pocketRight", slot = 2.5 },
            badAngle = { side = "ring", angle = 720 },
            badShow = { side = "ring", show = "blink" },
        },
    })
    T.Eq(ok.options.reach, 25, "reach kept")
    T.Eq(ok.options.bridge, 70, "bridge kept")
    T.Eq(ok.options.marginBars, 14, "marginBars kept")
    T.Eq(ok.options.minimapDielScale, 110, "minimapDielScale kept")
    T.Eq(ok.options.statusLeftTexture, "striped", "statusLeftTexture kept")
    T.Eq(ok.items.a and ok.items.a.angle, 215, "ring angle kept")
    T.Eq(ok.items.b and ok.items.b.side, "pocketLeft", "pocket side kept")
    T.Eq(ok.items.b and ok.items.b.slot, 3, "a pocket's place kept")
    T.True(ok.items.badSlot and ok.items.badSlot.side == "pocketRight" and ok.items.badSlot.slot == nil,
        "a pocket's place that can't be: the item kept, the place gone")
    T.Eq(ok.items.badAngle, nil, "out-of-range angle repaired")
    T.Eq(ok.items.badShow, nil, "unknown show mode repaired")
    T.Eq(DB.Open(nil).options.reach, 40, "the default")
end)

T.Add("db", "borders and backgrounds: sizes up to 100 %, materials, colours as \"rrggbb\"", function()
    local db = DB.Open({ version = 1, options = { borderSize = 150, bgAlpha = -1, bgIntensity = 101,
        borderColor = "auto", bgColor = "red", bgStyle = "brushed", cornerStyle = "chamfer" },
        items = { back = { side = "hidden", last = "left" }, lost = { side = "hidden", last = "attic" } } })
    for _, key in ipairs({ "borderSize", "bgAlpha", "bgIntensity", "borderColor", "bgColor", "bgStyle", "cornerStyle" }) do
        T.Eq(rawget(db.options, key), nil, key .. " repaired")
    end
    T.Eq(db.items.back and db.items.back.last, "left", "a hidden item's way back kept")
    T.Eq(db.items.lost, nil, "a way back to no side repaired")
    local ok = DB.Open({ version = 1, options = { borderStyle = "forever", borderSize = 50, bgAlpha = 60, bgIntensity = 0,
        borderColor = "f4a878", bgColor = "1A2b3c", bgStyle = "leather", infoFontSize = 14, cornerStyle = "bevel" } })
    T.Eq(ok.options.borderStyle, "forever", "an earlier build's option stays, unread")
    T.Eq(ok.options.borderSize, 50, "half the border kept")
    T.Eq(ok.options.cornerStyle, "bevel", "bevelled corners kept")
    T.Eq(ok.options.borderColor, "f4a878", "the border's colour kept")
    T.Eq(ok.options.bgColor, "1A2b3c", "a colour kept")
    T.Eq(ok.options.bgStyle, "leather", "material kept")
    T.Eq(ok.options.bgIntensity, 0, "no depth kept")
    T.Eq(ok.options.infoSize, 14, "the text size kept, now the info bar's size")
    T.Eq(rawget(ok.options, "infoFontSize"), nil, "the old text size gone")
    local fresh = DB.Open(nil).options
    T.Eq(fresh.borderColor, KaLiHUDDev.ns.Border.COLORS[1], "the border's colour defaults to its list's first")
    T.Eq(fresh.bgColor, KaLiHUDDev.ns.Border.BG_COLORS[1], "the background's colour defaults to its list's first")
    for _, style in ipairs(KaLiHUDDev.ns.Border.STYLES) do
        local m = KaLiHUDDev.ns.MATERIALS[style]
        T.True(DB.CHOICES.bgStyle[style] and (style == "smooth") == (m == nil), style .. ": a choice, a material unless smooth")
        T.True(m == nil or ((m.atlas or m.file) and m.lum > 0 and m.lum < 1), style .. ": a texture and its light")
    end
end)

T.Add("db", "what was tried, baked in or dropped, and the recesses' darkness: no such option, a saved one gone", function()
    local gone = { "borderProfile", "borderPolish", "borderNotches", "light", "innerShade", "innerShadeAlpha",
        "innerLine", "slotWells", "emptySlotAlpha", "slotRecess", "clock24", "clockServer" }
    local fresh, saved = DB.Open(nil).options, {}
    for _, key in ipairs(gone) do
        T.Eq(fresh[key], nil, key .. ": no default")
        saved[key] = DB.DEFAULTS[key] == nil and 1 or nil
    end
    local opened = DB.Open({ version = 1, options = saved }).options
    for _, key in ipairs(gone) do
        T.Eq(rawget(opened, key), nil, key .. ": what a game saved of it goes")
    end
end)

T.Add("db", "the folds' animation on or off, and sounds: none or the lists' own kept, anything else put right", function()
    local ns = KaLiHUDDev.ns
    local ok = DB.Open({ version = 1, options = { foldAnim = false, foldSound = "parchment", folderSound = "bag" } })
    T.Eq(ok.options.foldAnim, false, "no animation kept")
    T.Eq(ok.options.foldSound, "parchment", "a fold's sound kept")
    T.Eq(ok.options.folderSound, "bag", "a folder's sound kept")
    local wrong = DB.Open({ version = 1, options = { foldAnim = 2, foldSound = "submenu", folderSound = "tome" } })
    for _, key in ipairs({ "foldAnim", "foldSound", "folderSound" }) do
        T.Eq(rawget(wrong.options, key), nil, key .. " repaired")
    end
    -- the list it was until 2026-11-18 (Ikar: "remove the non darkening folding, replace the list with a checkbox"):
    -- none off, either blind on
    for was, now in pairs({ none = false, blind = true, shade = true }) do
        T.Eq(DB.Open({ version = 1, options = { foldAnim = was } }).options.foldAnim, now, was .. " as on or off")
    end
    T.Eq(DB.CHOICES.foldAnim, nil, "no list of animations")
    for _, list in ipairs({ { "foldSound", ns.FOLD_SOUNDS, ns.FOLD_SOUND_ORDER },
        { "folderSound", ns.FOLDER_SOUNDS, ns.FOLDER_SOUND_ORDER } }) do
        local key, sounds, order = list[1], list[2], list[3]
        local count = 0
        for _ in pairs(sounds) do
            count = count + 1
        end
        T.True(DB.CHOICES[key].none and count == #order, key .. ": none, and each sound once in the list's order")
        for _, id in ipairs(order) do
            T.True(sounds[id] and DB.CHOICES[key][id], key .. ": " .. id .. " a choice")
        end
    end
end)

T.Add("db", "Ikar's defaults, the Blizzard style's look; an automatic status bar and the info bar's three sizes from before", function()
    local o = DB.Open(nil).options
    local want = { borderSize = 65, borderAlpha = 75, borderColor = "c4977c", bgStyle = "stone", bgIntensity = 50,
        bgColor = "4a3a2a", bgAlpha = 90, foldArt = "bronze1", cornerStyle = "round", preset = "blizzard", marginBars = 7, padBars = 1, marginBags = 7, marginStatus = 7,
        minimapRing = "blizzard", infoSize = 10, infoSpacing = 10, statusLeft = "xp", statusRight = "rep",
        foldAnim = true }
    for key, v in pairs(want) do
        T.Eq(o[key], v, key)
    end
    for _, gone in ipairs({ "recessShadow", "recessLight", "collapsibleBags", "infoHeight", "infoFontSize",
        "infoIconSize" }) do
        T.Eq(DB.DEFAULTS[gone], nil, gone .. " no longer an option")
    end
    T.Eq(DB.CHOICES.statusLeft.auto, nil, "no automatic bar")
    local db, info = DB.Open({ version = 1, items = {}, gold = {}, options = { statusLeft = "auto",
        statusRight = "auto", infoHeight = 18, infoFontSize = 12, infoIconSize = 14 } })
    T.Eq(rawget(db.options, "statusLeft"), nil, "an automatic bar back to its default")
    T.Eq(db.options.infoSize, 12, "the text size the info bar had, its size")
    for _, gone in ipairs({ "infoHeight", "infoFontSize", "infoIconSize" }) do
        T.Eq(rawget(db.options, gone), nil, gone .. " gone")
    end
    T.Eq(info.fixed, 2, "the automatic bars put right, the sizes carried over")
    local kept = DB.Open({ version = 1, options = { infoSize = 8, infoFontSize = 16 } })
    T.Eq(kept.options.infoSize, 8, "a size set already wins over an old text size")
end)

T.Add("db", "the status bars' places: left or right, where they were let go and how wide", function()
    local db, info = DB.Open({ version = 1, options = {}, items = {}, gold = {},
        statusPlaces = { left = { x = 700, y = 200, w = 380 }, right = { x = 0 / 0, y = 1, w = 2 },
            middle = { x = 1, y = 1, w = 1 }, [1] = "up" } })
    T.Eq(db.statusPlaces.left and db.statusPlaces.left.w, 380, "a place kept")
    T.Eq(db.statusPlaces.right, nil, "a place that isn't a number")
    T.Eq(db.statusPlaces.middle, nil, "a bar there isn't")
    T.Eq(db.statusPlaces[1], nil, "a place that isn't a table")
    T.Eq(info.fixed, 3, "repairs counted")
    T.Eq(next(DB.Open({ version = 1 }).statusPlaces), nil, "a file from before them: none")
end)

T.Add("db", "each character's frozen plate: its screen's size and its frames, a broken frame or plate gone", function()
    local good = { key = "MainActionBar", x = 540, y = 45, w = 401, h = 39 }
    local db, info = DB.Open({ version = 1, options = {}, items = {}, gold = {}, plates = {
        ["Realm-Ikar"] = { W = 2100.5, H = 1181.5, t = 1794774089, frames = { good, { key = "ChatFrame1", x = 0 / 0, y = 1,
            w = 1, h = 1 }, "up" } },
        ["Realm-Alt"] = { W = "wide", H = 1, frames = {} },
        [7] = { W = 1, H = 1, frames = {} },
    } })
    local p = db.plates["Realm-Ikar"]
    T.True(p and #p.frames == 1 and p.frames[1].key == good.key and p.frames[1].w == good.w and p.W == 2100.5,
        "a plate kept, its good frames with it")
    T.Eq(db.plates["Realm-Alt"], nil, "a plate without a screen's size")
    T.Eq(db.plates[7], nil, "a plate under no character")
    T.Eq(info.fixed, 4, "repairs counted")
    T.Eq(next(DB.Open({ version = 1 }).plates), nil, "a file from before them: none")
end)

T.Add("db", "a setting both status bars shared before goes to each bar that has none, and is gone", function()
    local db, info = DB.Open({ version = 1, items = {}, gold = {}, options = { statusFontSize = 8,
        statusNumbers = "remaining", statusRightNumbers = "percent", statusTicks = false, statusHeight = 8 } })
    local o = db.options
    T.Eq(o.statusLeftFontSize, 8, "the left bar's size")
    T.Eq(o.statusRightFontSize, 8, "the right bar's size")
    T.Eq(o.statusLeftNumbers, "remaining", "the left bar's numbers")
    T.Eq(o.statusRightNumbers, "percent", "a bar's own kept")
    T.Eq(o.statusRightTicks, false, "no bubbles on the right bar either")
    T.Eq(rawget(o, "statusFontSize"), nil, "the shared size gone")
    T.Eq(rawget(o, "statusNumbers"), nil, "the shared numbers gone")
    T.Eq(info.fixed, 0, "nothing to put right")
    T.Eq(o.statusHeight, 8, "an earlier build's option stays, unread")
    local both = DB.Open({ version = 1, options = { statusWidth = 300, statusLeftWidth = 200, statusRightWidth = 250 } })
    T.True(both.options.statusLeftWidth == 200 and both.options.statusRightWidth == 250 and #both.setAside == 1
        and both.setAside[1].at == "options.statusWidth" and both.setAside[1].v == 300,
        "each bar with its own: the shared one set aside, not deleted")
    local wrong = { statusLeftTexture = "neon", statusRightText = "blink", statusLeftNumbers = "roman",
        statusRightTicks = "no", statusLeftWidth = 5000, statusRightWidth = -1, statusLeftFontSize = 2,
        statusRightFontSize = 40 }
    local copy = {}
    for key, v in pairs(wrong) do
        copy[key] = v
    end
    local bad, badInfo = DB.Open({ version = 1, items = {}, gold = {}, options = copy })
    for key in pairs(wrong) do
        T.Eq(rawget(bad.options, key), nil, key .. " saved wrong, put right")
    end
    T.Eq(badInfo.fixed, 8, "each repair counted")
end)

T.Add("db", "before saving, defaults and numbers a file can't hold go", function()
    local db = DB.Open(nil)
    db.options.plate = true
    db.options.statusLeftText = "always"
    db.gold.z = { money = 1, t = 0 / 0 }
    DB.BeforeSave(db)
    T.Eq(rawget(db.options, "plate"), nil, "a default")
    T.Eq(db.options.statusLeftText, "always", "a change")
    T.Eq(db.gold.z.t, nil, "nan")
    T.Eq(db.gold.z.money, 1, "the rest")
end)

T.Add("db", "folders: their settings put right, an item in a folder gone back to its default", function()
    local icon = KaLiHUDDev.ns.ICONS[2][1]
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        folders = {
            KaLiHUD_Folder1 = { name = "Outils", style = "grid", perLine = 40, dir = "upleft", opened = "yes",
                icon = icon, iconOnly = true, open = "sticky" },
            KaLiHUD_Folder2 = { name = "" },
            KaLiHUD_Folder3 = 5,
            KaLiHUD_Folder4 = { name = "Sacs", icon = "INV_Misc_Bag_08", iconOnly = 1, open = "persist" },
        },
        items = {
            a = { side = "folder", folder = "KaLiHUD_Folder1", order = 10 },
            b = { side = "folder", folder = "nowhere" },
            c = { side = "hidden", last = "folder", folder = "KaLiHUD_Folder1" },
        },
        buttonsLeft = { X = true, Y = "no" },
    })
    local f = db.folders.KaLiHUD_Folder1
    T.Eq(f and f.name, "Outils", "a folder kept")
    T.Eq(f and f.style, nil, "a style it doesn't have")
    T.Eq(f and f.perLine, nil, "too many a line")
    T.Eq(f and f.dir, "upleft", "its direction kept")
    T.Eq(f and f.opened, nil, "open, not true")
    T.Eq(f and f.icon, icon, "an icon of the library")
    T.Eq(f and f.iconOnly, true, "its icon alone")
    T.Eq(f and f.open, nil, "a way of opening it doesn't have")
    local bags = db.folders.KaLiHUD_Folder4
    T.Eq(bags and bags.icon, nil, "an icon the library hasn't")
    T.Eq(bags and bags.iconOnly, nil, "its icon alone, not true")
    T.Eq(bags and bags.open, "persist", "staying open, kept")
    T.Eq(db.folders.KaLiHUD_Folder2, nil, "a folder without a name")
    T.Eq(db.folders.KaLiHUD_Folder3, nil, "a folder that isn't a table")
    T.Eq(db.items.a and db.items.a.folder, "KaLiHUD_Folder1", "an item in a folder")
    T.Eq(db.items.b, nil, "an item in a folder that isn't")
    T.Eq(db.items.c and db.items.c.last, "folder", "a hidden item's way back into its folder")
    T.Eq(db.buttonsLeft.X, true, "a button left to its addon")
    T.Eq(db.buttonsLeft.Y, nil, "a wrong one")
    T.Eq(info.fixed, 10, "repairs counted")
end)

-- The review of 2026-11-18: a folder saved under another key had a plain button where its code takes a secure one
-- for granted, and raised an error at every layout.
T.Add("db", "what the hub makes is saved under its kind's id: a folder, a macro or a separator under another key goes", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        folders = { KaLiHUD_Folder1 = { name = "Un" }, Outils = { name = "Outils" }, KaLiHUD_Folder = { name = "Sans numéro" },
            KaLiHUD_Macro2 = { name = "Un autre genre" } },
        macros = { KaLiHUD_Macro1 = { name = "Danse", text = "/dance" }, Danse = { name = "Danse", text = "/dance" } },
        separators = { KaLiHUD_Separator1 = true, trait = true },
        items = {
            Outils = { side = "right", order = 1 },
            dedans = { side = "folder", folder = "Outils", order = 10 },
            KaLiHUD_Separator1 = { side = "folder", folder = "KaLiHUD_Folder1", order = 10 },
            trait = { side = "folder", folder = "KaLiHUD_Folder1", order = 20 },
        },
    })
    T.Eq(db.folders.KaLiHUD_Folder1 and db.folders.KaLiHUD_Folder1.name, "Un", "a folder under its id kept")
    T.Eq(db.folders.Outils, nil, "a folder under a name")
    T.Eq(db.folders.KaLiHUD_Folder, nil, "a folder under its prefix with no number")
    T.Eq(db.folders.KaLiHUD_Macro2, nil, "a folder under a macro's id")
    T.Eq(db.items.dedans, nil, "what stood in the folder that went")
    T.Eq(db.macros.KaLiHUD_Macro1 and db.macros.KaLiHUD_Macro1.text, "/dance", "a macro under its id kept")
    T.Eq(db.macros.Danse, nil, "a macro under a name")
    T.Eq(db.separators.KaLiHUD_Separator1, true, "a separator under its id kept")
    T.Eq(db.separators.trait, nil, "a separator under a name")
    T.Eq(info.fixed, 6, "repairs counted")
end)

T.Add("db", "folders: one in another kept; one in itself, or a ring of them broken at its first, back by default", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        folders = {
            KaLiHUD_Folder1 = { name = "Un" }, KaLiHUD_Folder2 = { name = "Deux" }, KaLiHUD_Folder3 = { name = "Trois" },
            KaLiHUD_Folder4 = { name = "Quatre" }, KaLiHUD_Folder5 = { name = "Cinq" },
        },
        items = {
            KaLiHUD_Folder1 = { side = "folder", folder = "KaLiHUD_Folder2", order = 10 },
            KaLiHUD_Folder2 = { side = "folder", folder = "KaLiHUD_Folder3", order = 10 },
            KaLiHUD_Folder3 = { side = "folder", folder = "KaLiHUD_Folder1", order = 10 },
            KaLiHUD_Folder4 = { side = "folder", folder = "KaLiHUD_Folder4", order = 10 },
            KaLiHUD_Folder5 = { side = "folder", folder = "KaLiHUD_Folder2", order = 20 },
        },
    })
    T.Eq(db.items.KaLiHUD_Folder1, nil, "the first of a ring back where it goes by default")
    T.Eq(db.items.KaLiHUD_Folder2 and db.items.KaLiHUD_Folder2.folder, "KaLiHUD_Folder3", "the ring's next kept")
    T.Eq(db.items.KaLiHUD_Folder3 and db.items.KaLiHUD_Folder3.folder, "KaLiHUD_Folder1", "the ring's last kept")
    T.Eq(db.items.KaLiHUD_Folder4, nil, "a folder in itself")
    T.Eq(db.items.KaLiHUD_Folder5 and db.items.KaLiHUD_Folder5.folder, "KaLiHUD_Folder2", "a folder in another")
    T.Eq(info.fixed, 2, "repairs counted")
end)

-- The review of 2026-11-17: a key that wasn't a name reached the code that reads names and stopped the first setup.
T.Add("db", "an element's key is its name: one that isn't a text goes, the rest kept; a folder for what doesn't fit", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        folders = {
            KaLiHUD_Folder1 = { name = "Suite", role = "overflow", overflow = true },
            KaLiHUD_Folder2 = { name = "Autre", overflow = "yes" },
        },
        items = {
            [42] = { side = "right" },
            [true] = { side = "left" },
            Gold = { side = "left", order = 10 },
        },
        buttonsLeft = { [7] = true, SomeButton = true },
    })
    T.Eq(db.items[42], nil, "an item under a number")
    T.Eq(db.items[true], nil, "an item under a boolean")
    T.Eq(db.items.Gold and db.items.Gold.side, "left", "an item under its name kept")
    T.Eq(db.buttonsLeft[7], nil, "a button left under a number")
    T.Eq(db.buttonsLeft.SomeButton, true, "a button left under its name kept")
    T.Eq(db.folders.KaLiHUD_Folder1 and db.folders.KaLiHUD_Folder1.overflow, true, "the folder for what doesn't fit kept")
    T.Eq(db.folders.KaLiHUD_Folder1 and db.folders.KaLiHUD_Folder1.role, "overflow", "its role kept")
    T.Eq(db.folders.KaLiHUD_Folder2 and db.folders.KaLiHUD_Folder2.overflow, nil, "one said so otherwise than true")
    T.Eq(db.folders.KaLiHUD_Folder2 and db.folders.KaLiHUD_Folder2.name, "Autre", "that folder kept")
    T.Eq(info.fixed, 4, "repairs counted")
end)

-- The review of 2026-12-21: « Suite », made while the player's own folder for it stood hidden, was flagged beside it.
T.Add("db", "one folder at the most takes what doesn't fit: « Suite » of several, else the first by its id", function()
    -- (what a file with nothing but a folder has put right: the tables it lacks)
    local _, bare = DB.Open({ version = DB.VERSION, options = {}, folders = { KaLiHUD_Folder3 = { name = "Essai" } } })
    local db, info = DB.Open({
        version = DB.VERSION,
        options = {},
        folders = {
            KaLiHUD_Folder3 = { name = "Essai", overflow = true },
            KaLiHUD_Folder7 = { name = "Suite", role = "overflow", overflow = true },
            KaLiHUD_Folder9 = { name = "Autre", overflow = true },
        },
    })
    T.Eq(db.folders.KaLiHUD_Folder7.overflow, true, "« Suite » keeps it")
    T.Eq(db.folders.KaLiHUD_Folder3.overflow, nil, "the player's own gives it up")
    T.Eq(db.folders.KaLiHUD_Folder9.overflow, nil, "a third gives it up")
    T.Eq(info.fixed - bare.fixed, 2, "repairs counted")
    db, info = DB.Open({
        version = DB.VERSION,
        options = {},
        folders = {
            KaLiHUD_Folder9 = { name = "Autre", overflow = true },
            KaLiHUD_Folder3 = { name = "Essai", overflow = true },
        },
    })
    T.Eq(db.folders.KaLiHUD_Folder3.overflow, true, "without « Suite », the first by its id keeps it")
    T.Eq(db.folders.KaLiHUD_Folder9.overflow, nil, "the other gives it up")
    T.Eq(info.fixed - bare.fixed, 1, "one repair counted")
    db, info = DB.Open({ version = DB.VERSION, options = {}, folders = { KaLiHUD_Folder3 = { name = "Essai", overflow = true } } })
    T.Eq(db.folders.KaLiHUD_Folder3.overflow, true, "one alone keeps it")
    T.Eq(info.fixed - bare.fixed, 0, "nothing repaired with one alone")
end)

T.Add("db", "an element's look on the bar: its icon and its text, its icon alone or its text alone; any other gone, the element kept", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        items = {
            Gold = { side = "left", order = 10, look = "text" },
            Bags = { side = "left", order = 20, look = "icon" },
            Launcher = { side = "right", order = 10, look = "both" },
            Odd = { side = "right", order = 20, look = "wide" },
            Truthy = { side = "right", order = 30, look = true },
        },
    })
    T.Eq(db.items.Gold.look, "text", "its text alone kept")
    T.Eq(db.items.Bags.look, "icon", "its icon alone kept")
    T.Eq(db.items.Launcher.look, "both", "both kept")
    T.Eq(db.items.Odd and db.items.Odd.look, nil, "a look that isn't one goes")
    T.Eq(db.items.Odd and db.items.Odd.order, 20, "that element kept where it stands")
    T.Eq(db.items.Truthy and db.items.Truthy.look, nil, "nor is true one")
    T.Eq(info.fixed, 2, "repairs counted")
end)

T.Add("db", "an element's name and icon of the player's, its name, its icon and its value shown or not; any that can't be gone, the element kept", function()
    local icon = next(DB.FOLDER_CHOICES.icon)
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        items = {
            Gold = { side = "left", order = 10, label = "Mes sous", icon = icon, showName = true, showIcon = false,
                showValue = false },
            Bags = { label = "Sacs" },
            Odd = { side = "right", order = 10, label = "", icon = "no such icon", showName = "yes", showIcon = 0,
                showValue = "no" },
            Long = { side = "right", order = 20, label = string.rep("a", DB.NAME_BYTES + 1) },
        },
    })
    T.Eq(db.items.Gold.label, "Mes sous", "its name kept")
    T.Eq(db.items.Gold.icon, icon, "its icon, one of the library's, kept")
    T.Eq(db.items.Gold.showName, true, "its name shown kept")
    T.Eq(db.items.Gold.showIcon, false, "its icon hidden kept")
    T.Eq(db.items.Gold.showValue, false, "its value hidden kept")
    T.Eq(db.items.Bags and db.items.Bags.label, "Sacs", "how it shows kept with no place saved")
    T.Eq(db.items.Odd and db.items.Odd.label, nil, "an empty name goes")
    T.Eq(db.items.Odd and db.items.Odd.icon, nil, "an icon not the library's goes")
    T.Eq(db.items.Odd and db.items.Odd.showName, nil, "a choice that isn't true or false goes")
    T.Eq(db.items.Odd and db.items.Odd.showIcon, nil, "nor is a number one")
    T.Eq(db.items.Odd and db.items.Odd.showValue, nil, "nor a text")
    T.Eq(db.items.Odd and db.items.Odd.order, 10, "that element kept where it stands")
    T.Eq(db.items.Long and db.items.Long.label, nil, "a name too long goes")
    T.Eq(info.fixed, 6, "repairs counted")
end)

T.Add("db", "a folder's and a macro's look: its icon alone or its name alone, true, never both", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        folders = {
            KaLiHUD_Folder1 = { name = "Un", nameOnly = true },
            KaLiHUD_Folder2 = { name = "Deux", iconOnly = true, nameOnly = true },
        },
        macros = {
            KaLiHUD_Macro1 = { name = "Salut", text = "/wave", nameOnly = true },
            KaLiHUD_Macro2 = { name = "Danse", text = "/dance", iconOnly = 1, nameOnly = "yes" },
            KaLiHUD_Macro3 = { name = "Rire", text = "/lol", iconOnly = true, nameOnly = true },
        },
    })
    T.Eq(db.folders.KaLiHUD_Folder1.nameOnly, true, "a folder's name alone")
    T.Eq(db.folders.KaLiHUD_Folder2.iconOnly, true, "both: its icon alone kept")
    T.Eq(db.folders.KaLiHUD_Folder2.nameOnly, nil, "both: its name alone gone")
    T.Eq(db.macros.KaLiHUD_Macro1.nameOnly, true, "a macro's name alone")
    T.Eq(db.macros.KaLiHUD_Macro2.iconOnly, nil, "not true: gone")
    T.Eq(db.macros.KaLiHUD_Macro2.nameOnly, nil, "not true: gone")
    T.Eq(db.macros.KaLiHUD_Macro3.nameOnly, nil, "a macro's both: its name alone gone")
    T.Eq(info.fixed, 4, "repairs counted")
end)

T.Add("db", "macros: a name, a library icon, their own commands or a game macro's name; what was made once kept", function()
    local icon = KaLiHUDDev.ns.ICONS[2][1]
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        macros = {
            KaLiHUD_Macro1 = { name = "Salut", icon = icon, text = "/wave" },
            KaLiHUD_Macro2 = { name = "Monture", macro = "Monture", icon = "INV_Misc_Bag_08" },
            KaLiHUD_Macro3 = { name = "" },
            KaLiHUD_Macro4 = { name = "Longue", text = string.rep("a", DB.MACRO_BYTES + 1), macro = 7 },
            KaLiHUD_Macro5 = "x",
        },
        seeds = { emote = true, other = "yes" },
    })
    local m1, m2, m4 = db.macros.KaLiHUD_Macro1, db.macros.KaLiHUD_Macro2, db.macros.KaLiHUD_Macro4
    T.Eq(m1 and m1.text, "/wave", "its own commands")
    T.Eq(m1 and m1.icon, icon, "an icon of the library")
    T.Eq(m2 and m2.macro, "Monture", "a game macro's name")
    T.Eq(m2 and m2.icon, nil, "an icon the library hasn't")
    T.Eq(db.macros.KaLiHUD_Macro3, nil, "a macro without a name")
    T.Eq(db.macros.KaLiHUD_Macro5, nil, "a macro that isn't a table")
    T.Eq(m4 and m4.name, "Longue", "a macro kept with its fields put right")
    T.Eq(m4 and m4.text, nil, "commands longer than the game's macros")
    T.Eq(m4 and m4.macro, nil, "a game macro's name that isn't text")
    T.Eq(db.seeds.emote, true, "what was made once")
    T.Eq(db.seeds.other, nil, "a seed that isn't true")
    T.Eq(info.fixed, 6, "repairs counted")
    local fresh = DB.Open(nil)
    T.True(type(fresh.macros) == "table" and type(fresh.seeds) == "table", "a first run: no macros, nothing made yet")
    local older = DB.Open({ version = 1 })
    T.True(type(older.macros) == "table" and next(older.macros) == nil, "a file from before macros: none")
end)

-- An action (Ikar 2026-12-09, UI/Hub/Actions.lua): a name and one thing of the game's, a spell, an item or a toy by its
-- id, or one of the game's macros by name, the first of them kept; one with none of them, or no name, goes. Its icon
-- the game's, none of its own ("no change icon or rename on them"); its count hidden or not.
T.Add("db", "actions: a name and one thing of the game's, the first kept; none, or no name, the action gone", function()
    local icon = KaLiHUDDev.ns.ICONS[2][1]
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        actions = {
            KaLiHUD_Action1 = { name = "Désenchanter", spell = 13262, iconOnly = true, icon = icon },
            KaLiHUD_Action2 = { name = "Pierre de foyer", item = 6948, hideValue = true },
            KaLiHUD_Action9 = { name = "Potion", item = 118, hideValue = "yes" },
            KaLiHUD_Action10 = { name = "Potion de soins", item = 118, iconOnly = true, nameOnly = true },
            KaLiHUD_Action3 = { name = "Deux", spell = 13262, toy = 64488, macro = "Monture" },
            KaLiHUD_Action4 = { name = "Faux", spell = 1.5, toy = 64488, iconOnly = "yes" },
            KaLiHUD_Action5 = { name = "Rien", spell = "13262" },
            KaLiHUD_Action6 = { spell = 13262 },
            KaLiHUD_Action7 = { name = "Monture", macro = "Monture" },
            KaLiHUD_Action8 = "x",
            KaLiHUD_Macro1 = { name = "Ailleurs", spell = 13262 },
        },
    })
    local a = db.actions
    local spell = a.KaLiHUD_Action1
    T.True(spell and spell.spell == 13262 and spell.iconOnly == true and spell.icon == nil,
        "a spell by its id, its icon alone, an icon of its own gone")
    local hearth, potion = a.KaLiHUD_Action2, a.KaLiHUD_Action9
    T.True(hearth and hearth.item == 6948 and hearth.hideValue == true and potion and potion.hideValue == nil,
        "an item by its id, its count hidden; hidden by anything but true, shown")
    local count = a.KaLiHUD_Action10
    T.True(count and count.iconOnly == true and count.nameOnly == true,
        "an item's count shown alone, neither its name nor its icon: kept (a folder's, a macro's, its icon)")
    local two = a.KaLiHUD_Action3
    T.True(two and two.spell == 13262 and two.toy == nil and two.macro == nil,
        "a spell with a toy and a game's macro: the spell alone")
    local bad = a.KaLiHUD_Action4
    T.True(bad and bad.spell == nil and bad.toy == 64488 and bad.iconOnly == nil,
        "an id that isn't a whole number gone, the toy after it kept")
    T.True(a.KaLiHUD_Action5 == nil and a.KaLiHUD_Action6 == nil and a.KaLiHUD_Action8 == nil
        and a.KaLiHUD_Macro1 == nil, "an action with nothing of the game's, or no name, or not one, gone")
    T.Eq(a.KaLiHUD_Action7 and a.KaLiHUD_Action7.macro, "Monture", "a game's macro by name")
    T.Eq(info.fixed, 10, "repairs counted")
    local fresh, older = DB.Open(nil), DB.Open({ version = 1 })
    T.True(type(fresh.actions) == "table" and type(older.actions) == "table" and next(older.actions) == nil,
        "a first run, a file from before actions: none")
end)

-- A macro's own right-click and its own tooltip (Ikar 2026-11-17): text, the right-click as long as its commands, the
-- tooltip as a note's; one that can't be goes, the macro kept.
T.Add("db", "macros: a right-click's commands and a tooltip of its own; one that can't be gone, the macro kept", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        macros = {
            KaLiHUD_Macro1 = { name = "Danse", text = "/dance", right = "/sit", tip = "S'asseoir" },
            KaLiHUD_Macro2 = { name = "Trop", text = "/dance", right = string.rep("a", DB.MACRO_BYTES + 1),
                tip = string.rep("b", DB.NOTE_BYTES + 1) },
            KaLiHUD_Macro3 = { name = "Faux", right = 7, tip = "" },
        },
    })
    local m1, m2, m3 = db.macros.KaLiHUD_Macro1, db.macros.KaLiHUD_Macro2, db.macros.KaLiHUD_Macro3
    T.Eq(m1 and m1.right, "/sit", "a right-click's commands")
    T.Eq(m1 and m1.tip, "S'asseoir", "a tooltip of its own")
    T.Eq(m2 and m2.right, nil, "a right-click longer than a macro's commands")
    T.Eq(m2 and m2.tip, nil, "a tooltip longer than a note's text")
    T.Eq(m2 and m2.text, "/dance", "the macro kept, its commands too")
    T.Eq(m3 and m3.right, nil, "a right-click that isn't text")
    T.Eq(m3 and m3.tip, nil, "an empty tooltip")
    T.Eq(info.fixed, 4, "repairs counted")
end)

-- A description for each of its buttons (Ikar 2026-11-18: "Add Description to the macro right and left button...
-- Single line enty, short"): a line of text, as short as DB.DESC_BYTES; one that can't be goes, the macro kept.
T.Add("db", "macros: each button's description, one short line; one that can't be gone, the macro kept", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        macros = {
            KaLiHUD_Macro1 = { name = "Danse", text = "/dance", leftDesc = "Danser", rightDesc = "S'asseoir" },
            KaLiHUD_Macro2 = { name = "Faux", text = "/wave", leftDesc = "Deux\nlignes",
                rightDesc = string.rep("a", DB.DESC_BYTES + 1) },
            KaLiHUD_Macro3 = { name = "Vide", leftDesc = " ", rightDesc = 7 },
        },
    })
    local m1, m2, m3 = db.macros.KaLiHUD_Macro1, db.macros.KaLiHUD_Macro2, db.macros.KaLiHUD_Macro3
    T.Eq(m1 and m1.leftDesc, "Danser", "the left button's description")
    T.Eq(m1 and m1.rightDesc, "S'asseoir", "the right button's description")
    T.Eq(m2 and m2.leftDesc, nil, "a description over two lines")
    T.Eq(m2 and m2.rightDesc, nil, "a description too long")
    T.Eq(m2 and m2.text, "/wave", "the macro kept, its commands too")
    T.Eq(m3 and m3.leftDesc, nil, "a description of blanks")
    T.Eq(m3 and m3.rightDesc, nil, "a description that isn't text")
    T.Eq(info.fixed, 4, "repairs counted")
end)

-- Each button a toggle (Ikar 2026-12-07: "Right and left click could be marked as toggle, they then get 2 macro, and an
-- icon when on"): its commands to switch off as long as its own, its icon once on the library's, which one is on saved
-- ("Remember it"); a field that can't be goes, the macro kept.
T.Add("db", "macros: a toggle's fields and which is on kept; one that can't be gone, the macro kept", function()
    local icon = next(DB.FOLDER_CHOICES.icon)
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        macros = {
            KaLiHUD_Macro1 = { name = "Bascule", text = "/sit", leftToggle = true, leftOff = "/stand", leftIcon = icon,
                right = "/dance", rightToggle = true, rightOff = "/wave", on = "right" },
            KaLiHUD_Macro2 = { name = "Faux", text = "/sit", leftToggle = 1, leftOff = string.rep("a", DB.MACRO_BYTES + 1),
                rightToggle = true, rightIcon = "not-an-icon", on = "left" },
            KaLiHUD_Macro3 = { name = "Rien", text = "/sit", on = "middle" },
            KaLiHUD_Macro4 = { name = "Jeu", macro = "Monture", leftToggle = true, leftOff = "/stand", leftIcon = icon,
                right = "/dance", rightToggle = true, on = "left" },
            KaLiHUD_Macro5 = { name = "Note", note = true, text = "Lire", rightToggle = true },
        },
    })
    local m1, m2, m3 = db.macros.KaLiHUD_Macro1, db.macros.KaLiHUD_Macro2, db.macros.KaLiHUD_Macro3
    T.True(m1 and m1.leftToggle and m1.rightToggle, "both buttons toggles")
    T.Eq(m1 and m1.leftOff, "/stand", "the left's commands to switch off")
    T.Eq(m1 and m1.rightOff, "/wave", "the right's commands to switch off")
    T.Eq(m1 and m1.leftIcon, icon, "the left's icon once on")
    T.Eq(m1 and m1.on, "right", "which one is on")
    T.Eq(m2 and m2.leftToggle, nil, "a toggle that isn't true")
    T.Eq(m2 and m2.leftOff, nil, "commands to switch off too long")
    T.Eq(m2 and m2.rightIcon, nil, "an icon not of the library")
    T.Eq(m2 and m2.on, nil, "on, a button that isn't a toggle")
    T.True(m2 and m2.rightToggle, "the right still a toggle")
    T.Eq(m3 and m3.on, nil, "on, no button of its")
    T.Eq(m3 and m3.text, "/sit", "the macro kept, its commands too")
    -- (the review of 2026-12-07: a left button running a game's macro armed as a toggle, its commands never run)
    local m4, m5 = db.macros.KaLiHUD_Macro4, db.macros.KaLiHUD_Macro5
    T.True(m4 and m4.macro == "Monture" and m4.leftToggle == nil and m4.leftOff == nil and m4.leftIcon == nil
        and m4.on == nil and m4.rightToggle, "a left button running a game's macro no toggle, nor on; the right still one")
    T.True(m5 and m5.note and m5.rightToggle == nil, "a note no toggle")
    T.Eq(info.fixed, 10, "repairs counted")
end)

-- One made by KaLi HUD for a folder (UI/Hub/Seeds.lua): its seed, "<role>:<key>", up to a name's length.
T.Add("db", "macros: one made for a folder kept as such; a seed that can't be gone, the macro kept", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        items = {},
        gold = {},
        macros = {
            KaLiHUD_Macro1 = { name = "/salut", text = "/salut", seed = "emotes:emote-WAVE" },
            KaLiHUD_Macro2 = { name = "Sans rôle", seed = "reload" },
            KaLiHUD_Macro3 = { name = "Nombre", seed = 3 },
            KaLiHUD_Macro4 = { name = "Long", seed = "x:" .. string.rep("a", DB.NAME_BYTES) },
        },
    })
    local m = db.macros
    T.Eq(m.KaLiHUD_Macro1 and m.KaLiHUD_Macro1.seed, "emotes:emote-WAVE", "a seed with its role")
    T.Eq(m.KaLiHUD_Macro2 and m.KaLiHUD_Macro2.seed, nil, "a seed without its role")
    T.Eq(m.KaLiHUD_Macro3 and m.KaLiHUD_Macro3.seed, nil, "a seed that isn't text")
    T.Eq(m.KaLiHUD_Macro4 and m.KaLiHUD_Macro4.seed, nil, "a seed longer than a name")
    T.Eq(m.KaLiHUD_Macro4 and m.KaLiHUD_Macro4.name, "Long", "the macro kept, its seed gone")
    T.Eq(info.fixed, 3, "repairs counted")
end)

T.Add("db", "separators in folders, a folder's role, a note's longer text", function()
    local db, info = DB.Open({
        version = 1,
        options = {},
        gold = {},
        folders = {
            KaLiHUD_Folder1 = { name = "Armes", role = "weapons" },
            KaLiHUD_Folder2 = { name = "Autre", role = 12 },
        },
        items = {
            KaLiHUD_Separator1 = { side = "folder", folder = "KaLiHUD_Folder1", order = 20 },
            KaLiHUD_Separator2 = { side = "right", order = 5 },
        },
        separators = { KaLiHUD_Separator1 = true, KaLiHUD_Separator2 = true, KaLiHUD_Separator3 = true,
            KaLiHUD_Separator4 = "yes" },
        macros = {
            KaLiHUD_Macro1 = { name = "Courses", note = true, text = string.rep("a", DB.MACRO_BYTES + 10) },
            KaLiHUD_Macro2 = { name = "Bizarre", note = 1, text = "/wave" },
            KaLiHUD_Macro3 = { name = "Trop longue", note = true, text = string.rep("a", DB.NOTE_BYTES + 1) },
        },
    })
    T.Eq(db.folders.KaLiHUD_Folder1.role, "weapons", "a folder's role")
    T.Eq(db.folders.KaLiHUD_Folder2.role, nil, "a role that isn't text")
    T.Eq(db.separators.KaLiHUD_Separator1, true, "a separator in a folder")
    T.Eq(db.separators.KaLiHUD_Separator2, nil, "a separator on the bar")
    T.Eq(db.separators.KaLiHUD_Separator3, nil, "a separator standing nowhere")
    T.Eq(db.separators.KaLiHUD_Separator4, nil, "a separator that isn't true")
    T.Eq(db.macros.KaLiHUD_Macro1 and #db.macros.KaLiHUD_Macro1.text, DB.MACRO_BYTES + 10, "a note longer than a macro")
    T.Eq(db.macros.KaLiHUD_Macro2 and db.macros.KaLiHUD_Macro2.note, nil, "a note's mark that isn't true")
    T.Eq(db.macros.KaLiHUD_Macro3 and db.macros.KaLiHUD_Macro3.text, nil, "a note's text too long")
    T.Eq(info.fixed, 6, "repairs counted")
    local older = DB.Open({ version = 1 })
    T.True(type(older.separators) == "table" and next(older.separators) == nil, "a file from before separators: none")
end)

T.Add("db", "the game's settings the HUD turned off: the player's value kept, anything else dropped", function()
    local db, info = DB.Open({ version = 1, cvars = { minimapShowPlayerCoords = "1", rotateMinimap = "1", other = 2 } })
    T.Eq(db.cvars.minimapShowPlayerCoords, "1", "the coordinates' setting as the player had it")
    T.Eq(db.cvars.rotateMinimap, nil, "a setting the HUD doesn't turn off")
    local _, base = DB.Open({ version = 1, cvars = {} })
    T.Eq(info.fixed - base.fixed, 2, "repairs counted")
    local older = DB.Open({ version = 1 })
    T.True(type(older.cvars) == "table" and next(older.cvars) == nil, "a file from before: none kept")
end)

-- ---------- Versions, and what is set aside (2026-12-07) ----------

-- Version 1 as the builds up to 0.9.6 wrote it, with what they rewrote at each load: never edited (DB.STEPS' rule).
local function v1()
    return {
        version = 1,
        options = { statusText = "always", statusFontSize = 9, statusLeftFontSize = 12, foldArt = "complex1",
            minimapRing = "steampunk1", foldAnim = "shade", infoFontSize = 12, infoHeight = 20, light = 50,
            clock24 = true, foldArtSize = 150, reach = 55, future = "kept" },
        items = { Clock = { side = "right", order = 2 } },
        folders = { KaLiHUD_Folder1 = { name = "Armes", style = "icons" } },
        macros = { KaLiHUD_Macro1 = { name = "Danse", text = "/dance" } },
        gold = { ["Realm-Ikar"] = { money = 12345 } },
        chars = { ["Realm-Alt"] = { own = true, settings = { options = { foldAnim = "none", statusTicks = false,
            minimapRing = "steampunk2" }, items = {} } } },
        presets = { { name = "Ancien", at = 1794000000, settings = { options = { foldArt = "complex2", innerLine = true } } } },
    }
end

T.Add("db", "version 1 brought to version 2 once, on a copy: the file's settings, a character's own, a kept set", function()
    local saved = v1()
    local before = T.Saved("KaLiHUDDB", saved)
    local db, info = DB.Open(saved)
    T.Eq(T.Saved("KaLiHUDDB", saved), before, "the saved table left as it was")
    T.Eq(db.version, 2, "the version")
    T.Eq(info.fixed, 0, "nothing put right: what changed is the step's")
    local o = db.options
    T.True(o.statusLeftText == "always" and o.statusRightText == "always" and rawget(o, "statusText") == nil,
        "a setting both status bars shared, to each")
    T.True(o.statusLeftFontSize == 12 and o.statusRightFontSize == 9, "a bar's own kept, the other's from the shared")
    T.True(o.foldArt == "complex1darkgold" and o.minimapRing == "steampunk", "a cartouche and a ring no longer made")
    T.True(o.foldAnim == true and o.infoSize == 12, "the fold's animation on, the info bar's size its text's")
    for _, key in ipairs({ "infoFontSize", "infoHeight", "light", "clock24", "foldArtSize" }) do
        T.Eq(rawget(o, key), nil, "gone: " .. key)
    end
    T.True(o.reach == 55 and o.future == "kept", "a value of the player's, an option of a later version")
    local at = {}
    for _, e in ipairs(db.setAside) do
        at[e.at] = e.v
    end
    T.True(at["options.light"] == 50 and at["options.foldArtSize"] == 150 and at["options.infoHeight"] == 20
        and at["presets.1.settings.options.innerLine"] == true and at["options.statusFontSize"] == nil,
        "what the step took out set aside, where it was; what went to a bar not")
    local own = db.chars["Realm-Alt"].settings.options
    T.True(own.foldAnim == false and own.statusLeftTicks == false and own.statusRightTicks == false
        and own.minimapRing == "steampunk", "a character's own settings brought up to date")
    local set = db.presets[1].settings.options
    T.True(set.foldArt == "complex2silver" and set.innerLine == nil, "a kept set brought up to date")
    T.True(db.items.Clock.order == 2 and db.folders.KaLiHUD_Folder1.name == "Armes" and db.gold["Realm-Ikar"].money == 12345,
        "what needs no step, as it was")
    local again, info2 = DB.Open(db)
    T.Eq(info2.fixed, 0, "opened again: nothing put right")
    T.Eq(T.Saved("KaLiHUDDB", again), T.Saved("KaLiHUDDB", db), "opened again: the same")
end)

T.Add("db", "a step or a repair that fails, or a version that can't be one: refused, the file as it was", function()
    local step = DB.STEPS[2]
    DB.STEPS[2] = function()
        error("broken step")
    end
    local saved = v1()
    local before = T.Saved("KaLiHUDDB", saved)
    local db, why = DB.Open(saved)
    DB.STEPS[2] = step
    T.Eq(db, nil, "a step that fails")
    T.True(tostring(why):find("step 2", 1, true), "says which step: " .. tostring(why))
    T.Eq(T.Saved("KaLiHUDDB", saved), before, "the file as it was")
    local look = DB.RepairLook
    DB.RepairLook = function()
        error("broken repair")
    end
    db, why = DB.Open(saved)
    DB.RepairLook = look
    T.Eq(db, nil, "a repair that fails")
    T.True(tostring(why):find("repair", 1, true), "says so: " .. tostring(why))
    T.Eq(T.Saved("KaLiHUDDB", saved), before, "the file as it was, again")
    for _, bad in ipairs({ 0, -1, 1.5, "2" }) do
        T.Eq(DB.Open({ version = bad }), nil, "a version that can't be one: " .. tostring(bad))
    end
end)

T.Add("db", "what can't be used is set aside, where it was and why, once; the file's own copy untouched", function()
    local saved = {
        version = 2,
        items = {},
        gold = {},
        options = { reach = 900, statusLeft = "rainbow" },
        folders = { KaLiHUD_Folder1 = { name = "" }, KaLiHUD_Folder2 = { name = "Sacs", flow = "spiral" } },
        macros = { KaLiHUD_Macro1 = { name = "Danse", text = "/dance", icon = "nope" } },
        chatWords = { ["Realm-Ikar"] = string.rep("a", DB.WORDS_BYTES + 1) },
    }
    local db, info = DB.Open(saved, 1000)
    local at = {}
    for _, e in ipairs(db.setAside) do
        at[e.at] = e
    end
    T.Eq(#db.setAside, info.fixed, "each value put right set aside")
    T.True(at["options.reach"] and at["options.reach"].v == 900 and at["options.reach"].why == "out of range"
        and at["options.reach"].t == 1000, "an option out of range: its value, why, when")
    T.True(at["options.statusLeft"] and at["options.statusLeft"].v == "rainbow", "an option's choice this version hasn't")
    T.True(at["folders.KaLiHUD_Folder1"] and type(at["folders.KaLiHUD_Folder1"].v) == "table", "a folder, whole")
    T.True(at["folders.KaLiHUD_Folder2.flow"] and db.folders.KaLiHUD_Folder2.name == "Sacs", "a folder's field, the folder kept")
    T.True(at["macros.KaLiHUD_Macro1.icon"] and db.macros.KaLiHUD_Macro1.text == "/dance", "a macro's icon, its commands kept")
    T.True(at["chatWords.Realm-Ikar"] and #at["chatWords.Realm-Ikar"].v == DB.WORDS_BYTES + 1, "a character's words, whole")
    T.True(saved.options.reach == 900 and saved.folders.KaLiHUD_Folder1 ~= nil and saved.setAside == nil,
        "the saved table untouched")
    local again, info2 = DB.Open(db)
    T.True(info2.fixed == 0 and #again.setAside == #db.setAside, "opened again: nothing set aside twice")
end)

T.Add("db", "what is set aside: kept to its most, the oldest going first, counted; a list that isn't one kept in it", function()
    local list = {}
    for i = 1, DB.SET_ASIDE_MAX do
        list[i] = { t = i, at = "options.x" .. i, why = "test", v = i }
    end
    local db = DB.Open({ version = 2, options = { reach = -1, bridge = -1 }, setAside = list })
    T.Eq(#db.setAside, DB.SET_ASIDE_MAX, "no more than its most")
    T.Eq(db.setAside[1].v, 3, "the two oldest gone")
    T.Eq(db.setAside[#db.setAside].why, "out of range", "the latest last")
    T.Eq(db.setAsideDropped, 2, "how many went, counted")
    local odd = DB.Open({ version = 2, setAside = "broken" })
    T.True(#odd.setAside == 1 and odd.setAside[1].at == "setAside" and odd.setAside[1].v == "broken",
        "a list that isn't one, set aside in the new list")
    local mixed = DB.Open({ version = 2, setAside = { { t = 1, at = "a", why = "w", v = 1 }, 7, x = { at = "b" } } })
    T.True(#mixed.setAside == 3 and mixed.setAside[1].at == "a" and mixed.setAside[2].v == 7
        and mixed.setAside[3].v.at == "b", "entries in order, what else it held after them")
end)

T.Add("db", "an option's value set aside comes back once a version can use it; one chosen since stays", function()
    local rings = DB.CHOICES.minimapRing
    -- a version gone back to: a ring it hasn't, set aside
    local db = DB.Open({ version = 2, options = { minimapRing = "future", reach = 70 } })
    T.True(rawget(db.options, "minimapRing") == nil and #db.setAside == 1, "a ring this version hasn't, set aside")
    -- then left: the version that has it opens the file (taken back from the live addon before anything is asserted:
    -- `/kh test` runs in game, the review of 2026-12-07)
    rings.future = true
    local back, info = DB.Open(db)
    -- one chosen in between stays, the value set aside with it
    db.options.minimapRing = "kali"
    local chosen = DB.Open(db)
    rings.future = nil
    T.True(rawget(back.options, "minimapRing") == "future" and #back.setAside == 0 and info.fixed == 0,
        "back once the version has it, out of the list")
    T.True(chosen.options.minimapRing == "kali" and #chosen.setAside == 1, "a ring chosen since stays")
    -- one that can't be used in its place: aside, and the older that can back at once, not at the next load
    local now = DB.Open({ version = 2, options = { reach = 900 }, setAside = { { t = 1, at = "options.reach", why = "w",
        v = 50 } } })
    T.True(rawget(now.options, "reach") == 50 and #now.setAside == 1 and now.setAside[1].v == 900,
        "the value that can't be used aside, the older that can back at the same load")
    -- the latest of two set aside for one option
    local two = DB.Open({ version = 2, setAside = { { t = 1, at = "options.reach", why = "w", v = 50 },
        { t = 2, at = "options.reach", why = "w", v = 60 }, { t = 3, at = "options.reach", why = "w", v = 900 } } })
    T.True(rawget(two.options, "reach") == 60 and #two.setAside == 2 and two.setAside[1].v == 50
        and two.setAside[2].v == 900, "the latest that can be used, the others still aside")
end)

T.Add("db", "a character's own settings: what can't be used set aside under its name, what can comes back", function()
    local db = DB.Open({ version = 2, chars = { ["Realm-Alt"] = { own = true, settings = { options = { reach = 900,
        bridge = 50 } } } }, setAside = { { t = 1, at = "chars.Realm-Alt.settings.options.corner", why = "w", v = 12 },
        { t = 1, at = "options.corner", why = "w", v = 99 } } })
    T.True(DB.Enter(db, "Realm-Alt"), "plays on its own")
    T.True(db.options.bridge == 50 and rawget(db.options, "reach") == nil and db.options.corner == 12,
        "its own, its value set aside back, the one that can't be gone")
    local at = {}
    for _, e in ipairs(db.setAside) do
        at[e.at] = e
    end
    T.True(at["chars.Realm-Alt.settings.options.reach"] and at["chars.Realm-Alt.settings.options.reach"].v == 900,
        "what can't be used, under its name")
    T.True(at["options.corner"] and not at["chars.Realm-Alt.settings.options.corner"], "the account's left aside")
end)

T.Add("db", "a character under another key, its realm's name changed: what was its own comes under today's", function()
    local db = DB.Open({ version = 2,
        gold = { ["Old Realm-Alt"] = { money = 5, name = "Alt", realm = "Old Realm", t = 10, guid = "Player-1-0A" },
            ["Old Realm-Other"] = { money = 7, name = "Other", realm = "Old Realm", t = 10, guid = "Player-1-0B" },
            ["Old Realm-Ghost"] = { money = 9, name = "Alt", realm = "Old Realm", t = 5 } },
        chatWords = { ["Old Realm-Alt"] = "alt, tank", ["Old Realm-Other"] = "other" },
        chars = { ["Old Realm-Alt"] = { own = true, settings = { options = { bridge = 50 } } },
            ["-Alt"] = { own = false }, ["Old Realm-Ghost"] = { own = false } },
        setAside = { { t = 1, at = "chars.Old Realm-Alt.settings.options.corner", why = "w", v = 12 } } })
    local olds = DB.Adopt(db, "-Alt", "Player-1-0A", 20)
    T.True(#olds == 1 and olds[1] == "Old Realm-Alt", "the key with its GUID, and no other")
    T.True(db.gold["-Alt"] and db.gold["-Alt"].money == 5 and db.gold["Old Realm-Alt"] == nil, "its gold, once")
    T.True(db.chatWords["-Alt"] == "alt, tank" and db.chatWords["Old Realm-Alt"] == nil, "its words")
    T.True(db.chars["-Alt"].own == true and db.chars["Old Realm-Alt"] == nil, "its own settings, where today's had none")
    T.True(db.gold["Old Realm-Other"] and db.chatWords["Old Realm-Other"] == "other", "another character's left")
    T.True(db.gold["Old Realm-Ghost"] and db.chars["Old Realm-Ghost"], "one without a GUID is nobody's to take")
    T.Eq(db.setAside[1].at, "chars.-Alt.settings.options.corner", "what was set aside of its own follows it")
    T.True(DB.Enter(db, "-Alt") and db.options.bridge == 50 and db.options.corner == 12, "and it plays on its own")
    T.Eq(#DB.Adopt(db, "-Alt", nil), 0, "no GUID, nothing taken")
    T.Eq(#DB.Adopt(db, "-Alt", ""), 0, "an empty one neither")
    T.Eq(#DB.Adopt(db, "-Alt", "Player-1-0A"), 0, "nothing left to take")
end)

T.Add("db", "a character under two keys, each with its own: today's stay, the other's words and settings set aside", function()
    local db = DB.Open({ version = 2,
        gold = { ["-Alt"] = { money = 3, t = 30, guid = "Player-1-0A" }, ["Old-Alt"] = { money = 5, t = 10, guid = "Player-1-0A" },
            ["Older-Alt"] = { money = 6, t = 2, guid = "Player-1-0A" } },
        chatWords = { ["-Alt"] = "now", ["Old-Alt"] = "then" },
        chars = { ["-Alt"] = { own = true, settings = { options = { bridge = 40 } } },
            ["Old-Alt"] = { own = true, settings = { options = { bridge = 50 } } }, ["Older-Alt"] = { own = false } } })
    local olds = DB.Adopt(db, "-Alt", "Player-1-0A", 40)
    T.True(#olds == 2 and olds[1] == "Old-Alt" and olds[2] == "Older-Alt", "both, the one seen last first")
    T.True(db.gold["-Alt"].money == 3 and db.chatWords["-Alt"] == "now" and db.chars["-Alt"].settings.options.bridge == 40,
        "today's stay")
    T.True(db.gold["Old-Alt"] == nil and db.gold["Older-Alt"] == nil and db.chars["Old-Alt"] == nil
        and db.chars["Older-Alt"] == nil and db.chatWords["Old-Alt"] == nil, "nothing left under the other keys")
    local at = {}
    for _, e in ipairs(db.setAside) do
        at[e.at] = e
    end
    T.True(at["chatWords.Old-Alt"] and at["chatWords.Old-Alt"].v == "then" and at["chatWords.Old-Alt"].t == 40,
        "the other's words set aside")
    T.True(at["chars.Old-Alt"] and at["chars.Old-Alt"].v.settings.options.bridge == 50, "its own settings too")
    T.Eq(at["chars.Older-Alt"], nil, "not an entry with no settings of its own")
end)

T.Add("db", "settings from before a text said their format: brought up to date; this version's taken as they are", function()
    local old = DB.Repaired({ options = { foldAnim = "none", statusText = "always" } }, 1)
    T.True(old and old.options.foldAnim == false and old.options.statusLeftText == "always", "a text of version 1")
    local now, aside = DB.Repaired({ options = { foldAnim = "none" } })
    T.True(now and now.options.foldAnim == nil and aside[1].at == "options.foldAnim", "this version's: no step")
    T.Eq(DB.Repaired({ options = {} }, DB.VERSION + 1), nil, "a newer version's refused")
end)

T.Add("db", "a file written while a character played on its own settings: stepped up as saved, no default written", function()
    local db = DB.Open({ version = 1, live = "Realm-Alt", account = { options = { foldArt = "complex1" } },
        options = { reach = 70 }, chars = {} })
    T.True(db.options.foldArt == "complex1darkgold" and db.chars["Realm-Alt"].settings.options.reach == 70,
        "the account's back in place, both brought up")
    T.True(rawget(db.options, "minimapRing") == nil and rawget(db.chars["Realm-Alt"].settings.options, "foldArt") == nil,
        "no default written as a saved value")
end)
