local T = KaLiRecipeTests
local ns = KaLiRecipeDev.ns
local R, I = T.R, T.ITEM

T.Add("Model", "nothing never met shows: the data alone puts nothing in the notebook", function()
    local m = T.NewBook()
    T.Eq(#m:SpellsOf(185), 0, "no cooking recipe")
    T.Eq(m:Total(), 0, "an empty notebook")
    T.Eq(#m:MadeBy(I.boarRibs), 0, "no « Fabriqué par » for an unmet recipe")
    local known, seen = m:UsedIn(I.boarMeat)
    T.Eq(#known + #seen, 0, "no « Utilisé dans » for an unmet recipe")
end)

T.Add("Model", "a recipe item gives its recipe, and the recipe its data", function()
    local m = T.NewBook()
    T.Eq(m:SpellForItem(I.ribs), R.ribs, "item 2889 teaches 2795")
    local info = m:Info(R.ribs)
    T.Eq(info.skill, 185, "cooking")
    T.Eq(info.req, 25, "the recipe item's required rank")
    T.Eq(info.product, I.boarRibs, "what it makes")
    T.Eq(#info.reagents, 2, "two reagents")
    T.Eq(info.item, I.ribs, "its recipe item")
    T.Eq(m:Info(R.steak).req, nil, "a trainer's recipe: no rank until a trainer gives it")
    T.Eq(m:Info(R.steak).item, nil, "and no item")
    T.Eq(m:Info(R.bracer).req, 1, "one the game teaches on its own: the rank its table gives")
    T.Eq(m:Info(1245250).req, 1, "Forever's « Élixir de Force mineure », taught with Alchemy: rank 1")
end)

T.Add("Model", "what a craft takes: the game's own answer, the data's till it gives one", function()
    local m, _, game = T.NewBook()
    m:Note(R.ribs, T.Vendor(), 1)
    T.Eq(#m:Reagents(R.ribs), 2, "no answer: the data's")
    m:Reagents(R.ribs)
    T.Eq(game.asked, 1, "asked once")
    game.reagents[R.ribs] = { { I.boarMeat, 3 } }
    T.Eq(#m:Reagents(R.ribs), 2, "not asked again by itself")
    m:Invalidate()
    T.Eq(m:Reagents(R.ribs)[1][2], 3, "after a change, the game's")
    game.counts[I.boarMeat] = 2
    T.Eq(m:Makeable(R.ribs), false, "two of the three it takes")
    game.counts[I.boarMeat] = 3
    T.True(m:Makeable(R.ribs), "three, and no beer any more")
    m:Invalidate()
    m:Reagents(R.ribs)
    T.Eq(game.asked, 2, "kept for the session once answered")
    T.Eq(#m:Info(R.ribs).reagents, 2, "the data's own untouched")
    T.Eq(#m:Reagents(123456789), 0, "not a recipe: nothing")
end)

T.Add("Model", "a sighting is noted once per place, with its first and last dates", function()
    local m, db = T.NewBook()
    T.True(m:Note(R.ribs, T.Vendor(), 100), "new")
    T.Eq(m:Note(R.ribs, T.Vendor(), 200), false, "the same vendor again isn't new")
    T.Eq(#db.sightings[R.ribs], 1, "one sighting")
    T.Eq(db.sightings[R.ribs][1].t0, 100, "first date kept")
    T.Eq(db.sightings[R.ribs][1].t, 200, "last date taken")
    T.True(m:Note(R.ribs, T.Vendor(9999), 300), "another vendor is new")
    T.True(m:Note(R.ribs, { k = "ah" }, 300), "the auction house is new")
    T.Eq(m:Note(R.ribs, { k = "ah" }, 400), false, "and only once")
    T.Eq(m:Note(123456789, T.Vendor(), 1), false, "not a recipe: nothing noted")
    T.Eq(m:Note(R.ribs, { k = "elsewhere" }, 1), false, "not a kind of place: nothing noted")
    T.Eq(#m:Sightings(R.ribs), 3, "three places")
end)

T.Add("Model", "a vendor: opened by this character or another, and its recipes; one known by its recipes alone, another's", function()
    local m, db = T.NewBook()
    local Tooltips, W, L = ns.Tooltips, ns.Widgets, ns.L
    T.Eq(Tooltips.VendorLine(m, 4223, false, true), nil, "never opened, no vendor's icon: nothing")
    T.Eq(Tooltips.VendorLine(m, 4223, true, true)[1], L.VENDOR_NEVER, "never opened, the vendor's icon: never visited")
    ns.DB.Visit(db, 4223, "me", 100)
    local line = Tooltips.VendorLine(m, 4223, true, true)
    T.Eq(line[1] .. (line[3] == W.GRAY and " grey" or ""), L.VENDOR_NONE .. " grey", "opened, no recipe: grey")
    m:Note(R.ribs, T.Vendor(), 100)
    m:Note(R.stew, T.Vendor(), 100)
    m:Invalidate()
    line = Tooltips.VendorLine(m, 4223, true, true)
    T.Eq(line[1] .. (line[3] == W.WHITE and " white" or ""), string.format(L.VENDOR_MANY, 2) .. " white", "with recipes: white")
    ns.DB.Visit(db, 5000, "alt", 100)
    line = Tooltips.VendorLine(m, 5000, false, true)
    T.True(line and line[1]:find("|A:" .. W.ATLAS.friend, 1, true) == 1, "another's visit: the friend icon")
    T.Eq(Tooltips.VendorLine(m, 5000, true, false)[1], L.VENDOR_NEVER, "another's, alts not shown: never visited here")
    T.Eq(Tooltips.VendorLine(m, 5000, false, false), nil, "and nothing without the vendor's icon")
    m:Note(R.ribs, T.Vendor(6000), 100)
    m:Invalidate()
    local v = m:Vendor(6000)
    T.Eq(tostring(v.mine) .. " " .. tostring(v.other) .. " " .. v.recipes, "false true 1", "known by its recipes alone: another's")
    ns.DB.Visit(db, 6000, "me", 200)
    T.Eq(tostring(m:Vendor(6000).other), "false", "until this character opens it")
end)

T.Add("Model", "a vendor's stock: the highest seen, so a limited one stays known as limited", function()
    local m, db = T.NewBook()
    local function visit(stock, t)
        local s = T.Vendor()
        s.stock = stock
        m:Note(R.ribs, s, t)
        return db.sightings[R.ribs][1].stock
    end
    T.Eq(visit(2, 100), 2, "two left at the first visit")
    T.Eq(visit(0, 200), 2, "sold out later: still two")
    T.Eq(visit(nil, 300), 2, "a visit that read none: still two")
    T.Eq(visit(5, 400), 5, "more later: five")
    local fresh = T.Vendor(9999)
    fresh.stock = -1
    m:Note(R.ribs, fresh, 500)
    fresh = T.Vendor(9999)
    fresh.stock = 1
    m:Note(R.ribs, fresh, 600)
    T.Eq(db.sightings[R.ribs][2].stock, 1, "no limit, then a limit: limited")
end)

T.Add("Model", "a quest's reward: its giver and place come with its offer, a turn-in keeps them", function()
    local m, db = T.NewBook()
    -- As an older version noted it: the quest and a zone, no giver.
    m:Note(R.ribs, { k = "quest", q = 2178, map = 1438 }, 100)
    local s = db.sightings[R.ribs][1]
    T.Eq(m:Note(R.ribs, { k = "quest", q = 2178, npc = 4223, map = 1457, x = 0.5, y = 0.4 }, 200), false,
        "its offer seen again isn't a new place")
    T.True(s.npc == 4223 and s.map == 1457 and s.x == 0.5 and s.y == 0.4, "but brings its giver and the giver's place")
    m:Note(R.ribs, { k = "quest", q = 2178 }, 300)
    T.True(s.npc == 4223 and s.map == 1457 and s.x == 0.5 and s.t == 300, "a turn-in names no place: the offer's stays")
    T.Eq(#db.sightings[R.ribs], 1, "one sighting all along")
end)

T.Add("Model", "states: known, learnable, rank too low, another profession", function()
    local m, db = T.NewBook()
    T.Eq(m:State(R.ribs, "me"), "learnable", "cook 56, requires 25")
    T.Eq(m:State(R.stew, "me"), "toolow", "requires 75")
    T.Eq(m:State(R.robe, "me"), "other", "not a tailor")
    T.Eq(m:State(R.robe, "alt"), "learnable", "Elorah sews at 70")
    db.chars.me.known[R.ribs] = true
    m:Invalidate()
    T.Eq(m:State(R.ribs, "me"), "known", "known")
    db.reqs[R.steak] = 60
    m:Invalidate()
    T.Eq(m:State(R.steak, "me"), "toolow", "a trainer's rank counts")
end)

T.Add("Model", "difficulty colours follow the professions window's thresholds", function()
    local m = T.NewBook()
    -- Côtes de sanglier à la bière: yellow 60, gray 100, green from 80.
    T.Eq(m:Difficulty(R.ribs, 56), "optimal", "56: orange")
    T.Eq(m:Difficulty(R.ribs, 70), "medium", "70: yellow")
    T.Eq(m:Difficulty(R.ribs, 85), "easy", "85: green")
    T.Eq(m:Difficulty(R.ribs, 100), "trivial", "100: gray")
    T.Eq(m:Difficulty(R.ribs, 10), "red", "10: out of reach")
    T.Eq(m:Difficulty(R.ribs, 10, true), "optimal", "known: never red")
end)

T.Add("Model", "the two counts, and the three sections", function()
    local m, db = T.NewBook()
    m:Note(R.ribs, T.Vendor(), 1)
    m:Note(R.stew, T.Vendor(), 1)
    m:Note(R.robe, T.Vendor(), 1)
    local learn, seen = m:Counts("me", 185)
    T.Eq(learn .. "/" .. seen, "1/1", "cooking: ribs to learn, stew seen")
    learn, seen = m:Counts("me", 197)
    T.Eq(learn .. "/" .. seen, "0/1", "tailoring: the robe, seen")
    learn, seen = m:Counts("alt", 197)
    T.Eq(learn .. "/" .. seen, "1/0", "for Elorah, the robe is to learn")
    db.chars.alt.known[R.robe] = true
    db.chars.me.known[R.steak] = true
    m:Invalidate()
    local split = m:Split("me", 197)
    T.Eq(#split.seen, 1, "still seen for me")
    T.List(split.known, { R.robe }, "and in « Appris », known by Elorah")
    T.List(m:Split("me", 185).known, { R.steak }, "a known recipe never seen is in « Appris »")
    T.Eq(m:Total(), 4, "four recipes in the notebook")
    db.chars.me.known[R.ribs] = true
    m:Invalidate()
    learn, seen = m:Counts("me", 185)
    T.Eq(learn .. "/" .. seen, "0/1", "a seen recipe I learned leaves both counts")
    T.List(m:Split("me", 185).known, { R.steak, R.ribs }, "and joins « Appris », by number")
end)

T.Add("Model", "other professions: seen ones, and other characters'", function()
    local m = T.NewBook()
    T.List(m:Others("me"), { 197 }, "Elorah's tailoring")
    m:Note(R.robe, T.Vendor(), 1)
    T.Eq(m:OtherSeen("me"), 1, "one seen recipe of a profession I lack")
    T.List(m:ProfsOf("me"), { 333, 185 }, "main professions first, cooking after")
end)

T.Add("Model", "who knows and who holds, the current character first", function()
    local m, db = T.NewBook()
    db.chars.me.known[R.robe] = true
    db.chars.alt.known[R.robe] = true
    db.chars.alt.bank[I.robe] = 2
    db.chars.me.bags[I.robe] = 1
    m:Invalidate()
    T.List(m:Knowers(R.robe), { "me", "alt" }, "me first")
    local pos = m:Possession(R.robe, "me")
    T.Eq(pos.mine.bags .. "/" .. pos.mine.bank, "1/0", "mine: in the bags")
    T.Eq(#pos.alts, 1, "one other character")
    T.Eq(pos.alts[1].key .. ":" .. pos.alts[1].bank, "alt:2", "Elorah's two in the bank")
    T.Eq(m:Possession(R.bracer, "me"), nil, "a trainer's recipe has no item to hold")
end)

T.Add("Model", "« Utilisé dans »: known recipes, then seen ones nobody knows", function()
    local m, db = T.NewBook()
    local known, seen = m:UsedIn(I.boarMeat)
    T.Eq(#known + #seen, 0, "unmet: nothing")
    m:Note(R.ribs, T.Vendor(), 1)
    m:Invalidate()
    known, seen = m:UsedIn(I.boarMeat)
    T.Eq(#known .. "/" .. #seen, "0/1", "seen")
    db.chars.alt.known[R.ribs] = true
    m:Invalidate()
    known, seen = m:UsedIn(I.boarMeat)
    T.Eq(#known .. "/" .. #seen, "1/0", "known by Elorah")
    T.List(known[1].who, { "alt" }, "who knows it")
    local made = m:MadeBy(I.boarRibs)
    T.Eq(#made, 1, "« Fabriqué par »: the ribs")
    T.Eq(made[1].spell, R.ribs, "the recipe")
end)

T.Add("Model", "categories in the game's order, « Divers » last, recipes by rank then name", function()
    local m = T.NewBook()
    local groups = m:ByCategory({ R.stew, R.ribs, R.steak, 818 })
    T.True(#groups >= 2, "at least two groups")
    T.Eq(groups[#groups].id, nil, "the recipe outside the tree (818, a campfire) under « Divers », last")
    T.Eq(groups[#groups].name, ns.G("MISCELLANEOUS", "Divers"), "named as the game names it")
    for _, g in ipairs(groups) do
        for i = 2, #g.spells do
            T.True((m:Info(g.spells[i - 1]).req or 0) <= (m:Info(g.spells[i]).req or 0), "ranks in order in " .. g.name)
        end
    end
end)

T.Add("Model", "search ignores case and accents, in names and reagents; filters combine", function()
    local m, db, game = T.NewBook()
    m:Note(R.ribs, T.Vendor(), 1)
    m:Note(R.stew, { k = "ah" }, 1)
    T.True(m:Passes(R.ribs, "me", "COTES"), "« COTES » finds « Côtes »")
    T.True(m:Passes(R.ribs, "me", "biere de"), "a reagent's name finds it")
    T.Eq(m:Passes(R.ribs, "me", "ragoût"), false, "another name doesn't")
    T.True(m:Passes(R.ribs, "me", "", { sources = { vendor = true } }), "seen at a vendor")
    T.Eq(m:Passes(R.stew, "me", "", { sources = { vendor = true } }), false, "only at the auction house")
    T.True(m:Passes(R.ribs, "me", "", { skillUp = true }), "can raise the skill")
    T.Eq(m:Passes(R.ribs, "me", "", { makeable = true }), false, "no reagents in the bags")
    game.counts[I.boarMeat], game.counts[I.beer] = 1, 1
    T.True(m:Passes(R.ribs, "me", "", { makeable = true }), "with the reagents")
    T.Eq(m:Passes(R.ribs, "me", "", { owned = { mine = true } }), false, "not held")
    db.chars.me.bags[I.ribs] = 1
    m:Invalidate()
    T.True(m:Passes(R.ribs, "me", "", { owned = { mine = true } }), "held")
    T.True(ns.Model.Filtered({ owned = { alt = true } }), "a filter is on")
    T.Eq(ns.Model.Filtered({ cats = {}, sources = {} }), false, "empty sets aren't a filter")
end)

T.Add("Model", "the price filter: gold, a currency, an item given in exchange; any of a recipe's prices", function()
    local m = T.NewBook()
    local vendor = T.Vendor()
    vendor.cost = 1250
    m:Note(R.ribs, vendor, 1)
    local favour = T.Vendor(4224)
    favour.costs = { { n = 3, currency = 3402, tex = 135725 } }
    m:Note(R.stew, favour, 1)
    local token = T.Vendor(4225)
    token.costs = { { n = 2, item = 20558, tex = 133784 } }
    m:Note(R.steak, token, 1)
    m:Note(R.steak, { k = "trainer", npc = 5000, map = 1453, cost = 450 }, 1)
    T.True(m:Passes(R.ribs, "me", "", { money = true }), "sold for gold")
    T.Eq(m:Passes(R.stew, "me", "", { money = true }), false, "sold for « Faveur marchande » alone: not for gold")
    T.True(m:Passes(R.stew, "me", "", { currencies = { [3402] = true } }), "for that currency")
    T.Eq(m:Passes(R.ribs, "me", "", { currencies = { [3402] = true } }), false, "the gold one isn't")
    T.True(m:Passes(R.steak, "me", "", { tokens = { [20558] = true } }), "for the item given in exchange")
    T.True(m:Passes(R.steak, "me", "", { money = true }), "and the trainer's gold counts too")
    T.Eq(m:Passes(R.stew, "me", "", { currencies = { [1792] = true } }), false, "another currency doesn't")
    T.True(ns.Model.Filtered({ money = true }) and ns.Model.Filtered({ tokens = { [20558] = true } }), "a filter is on")
    T.Eq(ns.Model.Filtered({ currencies = {}, tokens = {} }), false, "empty sets aren't a filter")
    local pays = m:PaymentsOf(m:Info(R.ribs).skill)
    T.Eq(pays.money, true, "the profession's prices: gold")
    T.Eq(pays.currencies[3402], 135725, "the currency, with the merchant window's icon")
    T.Eq(pays.tokens[20558], 133784, "the item, with its")
end)

T.Add("Model", "the category filter files a recipe where the list does, « Divers » for a category the data lacks", function()
    local m, db = T.NewBook()
    m:Note(R.ribs, T.Vendor(), 1)
    db.cats[R.ribs] = 987654 -- the window's category, a number the data doesn't hold
    m:Invalidate()
    local groups = m:ByCategory({ R.ribs })
    T.Eq(groups[1].id, nil, "listed under « Divers »")
    T.True(m:Passes(R.ribs, "me", "", { cats = { [0] = true } }), "and the « Divers » filter keeps it")
    T.Eq(m:Passes(R.ribs, "me", "", { cats = { [987654] = true } }), false, "a category the menu never offers doesn't")
end)

T.Add("Model", "a recipe noted by mistake can be forgotten", function()
    local m, db = T.NewBook()
    m:Note(R.ribs, T.Vendor(), 1)
    T.True(m:Forget(R.ribs, 5), "forgotten")
    T.Eq(db.sightings[R.ribs], nil, "gone")
    T.Eq(db.forgotten[R.ribs], 5, "with its mark, so a copy can't bring it back")
    T.Eq(m:Forget(R.ribs, 6), false, "nothing more to forget")
    T.Eq(m:Total(), 0, "out of the notebook")
end)

T.Add("Model", "a character the player no longer has can be forgotten, never the one playing", function()
    local m, db = T.NewBook()
    db.chars.alt.known[R.robe] = true
    ns.DB.Visit(db, 5000, "alt", 100)
    ns.DB.Visit(db, 4223, "alt", 100)
    ns.DB.Visit(db, 4223, "me", 100)
    m:Invalidate()
    T.List(m:Knowers(R.robe), { "alt" }, "setup: the other knows it")
    T.True(m:ForgetChar("alt", 500), "forgotten")
    T.Eq(db.chars.alt, nil, "gone")
    T.Eq(db.forgottenChars.alt, 500, "with its mark, so a copy can't bring it back")
    T.True(db.visits[5000] == nil and db.visits[4223].alt == nil and db.visits[4223].me == 100,
        "its visits with it, the others' kept")
    T.List(m:Knowers(R.robe), {}, "no longer named on a recipe")
    T.List(m:CharKeys(), { "me" }, "nor among the characters")
    T.Eq(m:ForgetChar("alt", 600), false, "nothing more to forget")
    T.Eq(m:ForgetChar("me", 600), false, "never the character playing")
    T.True(db.chars.me ~= nil and db.forgottenChars.me == nil, "which stays, unmarked")
end)

T.Add("Model", "a vendor's price is kept, and follows the last visit", function()
    local m, db = T.NewBook()
    local s = T.Vendor()
    s.cost = 1250
    m:Note(R.ribs, s, 100)
    local again = T.Vendor()
    again.cost = 1000
    T.Eq(m:Note(R.ribs, again, 200), false, "the same vendor: not new")
    T.Eq(db.sightings[R.ribs][1].cost, 1000, "the price as last seen")
    m:Note(R.ribs, T.Vendor(), 300)
    T.Eq(db.sightings[R.ribs][1].cost, 1000, "a visit that read no price leaves it")
end)

T.Add("Model", "a trainer's price is kept too, and follows the last visit", function()
    local m, db = T.NewBook()
    m:Note(R.stew, { k = "trainer", npc = 5000, map = 1453, cost = 450 }, 100)
    T.Eq(m:Note(R.stew, { k = "trainer", npc = 5000, map = 1453, cost = 400 }, 200), false, "the same trainer: not new")
    T.Eq(db.sightings[R.stew][1].cost, 400, "the price as last seen")
    m:Note(R.stew, { k = "trainer", npc = 5000, map = 1453 }, 300)
    T.Eq(db.sightings[R.stew][1].cost, 400, "a visit that read no price leaves it")
end)

T.Add("Model", "each language the addon speaks names every category and profession English names", function()
    local missing = {}
    for _, locale in ipairs({ "frFR", "deDE", "esES", "esMX" }) do
        for _, kind in ipairs({ "CATEGORY_NAMES", "PROFESSION_NAMES" }) do
            local names = ns[kind][locale] or {}
            for id in pairs(ns[kind].enUS) do
                if type(names[id]) ~= "string" or names[id] == "" then
                    missing[#missing + 1] = string.format("%s %s %d", locale, kind, id)
                end
            end
        end
    end
    table.sort(missing)
    T.Eq(table.concat(missing, ", "), "", "names missing")
end)
