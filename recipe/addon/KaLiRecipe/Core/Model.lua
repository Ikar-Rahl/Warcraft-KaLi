-- What the notebook knows, decided here and only here: each recipe's state for a character, the two counts, the
-- lists and their categories, who knows and who holds what, « Utilisé dans » and « Fabriqué par ». Pure: it reads the
-- saved table, the generated data and a game object (names, the current character's item counts), so the tests run it
-- on fakes. Nothing never met can show: every list starts from the recipes seen or known.
local _, ns = ...

local Model = {}
ns.Model = Model

local M = {}
M.__index = M

local EMPTY = {}
-- The game's secondary professions, after the main ones, as the professions book lists them: cooking, first aid,
-- fishing.
local SECONDARY = { [185] = 1, [129] = 2, [356] = 3 }
Model.SECONDARY = SECONDARY

-- data: { recipes, items, made, categories, categoryNames }: ns.RECIPES, ns.RECIPE_ITEMS, ns.MADE, ns.CATEGORIES and
-- this language's ns.CATEGORY_NAMES. me: the current character's key.
function Model.New(db, data, game, me)
    return setmetatable({ db = db, data = data, game = game, me = me, cache = {}, index = nil }, M)
end

-- After anything noted, learned or moved between bags: lists and counts are made again on demand.
function M:Invalidate()
    self.cache = {}
end

-- An item's name that loads: only what holds names, or an order by them, is worked out again (the tooltips' lines,
-- « Utilisé dans », « Fabriqué par », the map's spots); the recipes' info, lists and counts stand on none. Each name
-- the game sent had let the whole cache go, and the notebook, open, worked every recipe out again for each (the
-- profile of 2026-11-27: 30 names loading, one a frame, 21 MB).
local NAMED = { "tips", "usedIn", "madeBy", "mapSpots" }
function M:NamesChanged()
    for _, kind in ipairs(NAMED) do
        self.cache[kind] = nil
    end
end

-- What the model worked out, kept until it's invalidated: by kind, then by what it was asked about (no key made at
-- each asking, and no function: the profile of 2026-11-27, a tooltip set again every 0.2 s while hovered made a function
-- and a list for each recipe a material goes into, 56 KB a time for one of 310). nil: not worked out yet.
local function store(self, kind)
    local t = self.cache[kind]
    if not t then
        t = {}
        self.cache[kind] = t
    end
    return t
end

-- An entry of the index: its one value alone, or a list of its values once it has several. Most items teach one
-- recipe and are made by one: a list for each had been most of what the index weighs (some 400 KB of 860, every recipe
-- of the data's indexed at login and kept, the profile of 2026-11-27).
local function addTo(t, key, value)
    local v = t[key]
    if v == nil then
        t[key] = value
    elseif type(v) == "table" then
        v[#v + 1] = value
    else
        t[key] = { v, value }
    end
end

-- The data's reverse links, made once: which items teach a spell, which recipes make or use an item; and the lists
-- of the entries holding one value, made the first time one is asked for and kept (listOf, below).
local function index(self)
    if self.index then
        return self.index
    end
    local teach, product, reagent = {}, {}, {}
    for item, spell in pairs(self.data.items) do
        addTo(teach, spell, item)
    end
    for _, list in pairs(teach) do
        if type(list) == "table" then
            table.sort(list)
        end
    end
    for spell, row in pairs(self.data.recipes) do
        if row[6] and row[6] ~= 0 then
            addTo(product, row[6], spell)
        end
        for i = 7, #row, 2 do
            addTo(reagent, row[i], spell)
        end
    end
    self.index = { teach = teach, product = product, reagent = reagent, lists = { teach = {}, product = {}, reagent = {} } }
    return self.index
end

-- An entry of the index as a list, or nil when it has none: read, not changed.
local function listOf(self, kind, key)
    local idx = index(self)
    local v = idx[kind][key]
    if v == nil or type(v) == "table" then
        return v
    end
    local lists = idx.lists[kind]
    local list = lists[key]
    if not list then
        list = { v }
        lists[key] = list
    end
    return list
end

-- Whether the data names an item: a recipe's own, what one makes, what one uses. Only such an item's name, as it
-- loads, changes anything the notebook shows or keeps.
function M:HasItem(item)
    local idx = index(self)
    return self.data.items[item] ~= nil or idx.product[item] ~= nil or idx.reagent[item] ~= nil
end

-- ---------- Recipes ----------

function M:IsRecipe(spell)
    return self.data.recipes[spell] ~= nil
end

function M:SpellForItem(item)
    return self.data.items[item]
end

-- The items that teach a recipe, lowest number first; empty for a trainer's.
function M:ItemsForSpell(spell)
    return listOf(self, "teach", spell) or EMPTY
end

-- The lowest of them, or nil: no list made for it.
local function firstItem(self, spell)
    local v = index(self).teach[spell]
    if type(v) == "table" then
        return v[1]
    end
    return v
end

-- { spell, skill, req, yellow, gray, cat, product, reagents = { { item, count } }, item }. The required rank a trainer
-- gave wins over the recipe item's, as the trainer's is the server's own; nil when neither is known. Kept past the
-- notebook's changes (Invalidate), none of which changes it: it stands on the data, and on the rank and the category
-- noted for the recipe, read again where either is another than it was made with. (Each change had let every one go,
-- about 1 KB a recipe, and an open notebook made its profession's all again.)
function M:Info(spell)
    local all = self.infos
    if not all then
        all = {}
        self.infos = all
    end
    local info = all[spell]
    local noted, filed = self.db.reqs[spell], self.db.cats[spell]
    if info and info.noted == noted and info.filed == filed then
        return info
    end
    local row = self.data.recipes[spell]
    if not row then
        return nil
    end
    if not info then
        info = { spell = spell, skill = row[1], yellow = row[3], gray = row[4], reagents = {} }
        info.product = row[6] ~= 0 and row[6] or nil
        info.made = (self.data.made or EMPTY)[spell] or 1
        for i = 7, #row, 2 do
            info.reagents[#info.reagents + 1] = { row[i], row[i + 1] }
        end
        info.item = firstItem(self, spell)
        all[spell] = info
    end
    info.noted, info.filed = noted, filed
    info.req = noted or (row[2] > 0 and row[2] or nil)
    info.cat = filed or (row[5] ~= 0 and row[5] or nil)
    return info
end

-- What a craft takes, { { item, count } }: the game's own answer, kept for the session; the data's (info.reagents) till
-- it gives one, asked again after a change. Read, not changed. What finds recipes (the search, « Utilisé dans ») reads
-- the data's: a call of the game's for each recipe, at each search, for an item in twenty-six swapped.
function M:Reagents(spell)
    local info = self:Info(spell)
    if not info then
        return EMPTY
    end
    if info.live then
        return info.live
    end
    local asked = store(self, "reagents")
    if not asked[spell] then
        asked[spell] = true
        info.live = self.game:Reagents(spell)
    end
    return info.live or info.reagents
end

-- The recipe's name as the professions window gives it, or what it makes, or its number. One the game gave is kept
-- (a list sorted by name asks for each name at each comparison); its number alone isn't, so a name that loads later
-- is read then.
function M:Name(spell)
    local names = store(self, "names")
    local name = names[spell]
    if name then
        return name
    end
    name = self.game:SpellName(spell)
    if not (name and name ~= "") then
        local info = self:Info(spell)
        local item = info and (info.product or info.item)
        name = item and self.game:ItemName(item)
    end
    if name and name ~= "" then
        names[spell] = name
        return name
    end
    return "#" .. tostring(spell)
end

-- ---------- Characters ----------

function M:Char(key)
    return self.db.chars[key]
end

function M:CharName(key)
    local c = self.db.chars[key]
    return c and c.name or "?"
end

-- Every character the addon has seen log in: the current one first, then by name.
function M:CharKeys()
    local keys = self.cache.chars
    if keys then
        return keys
    end
    keys = {}
    for key in pairs(self.db.chars) do
        if key ~= self.me then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys, function(a, b)
        return ns.TextLess(self:CharName(a), self:CharName(b))
    end)
    if self.db.chars[self.me] then
        table.insert(keys, 1, self.me)
    end
    self.cache.chars = keys
    return keys
end

function M:Knows(key, spell)
    local c = self.db.chars[key]
    return c ~= nil and c.known[spell] == true
end

function M:HasProf(key, skill)
    local c = self.db.chars[key]
    return c ~= nil and c.profs[skill] ~= nil
end

function M:Rank(key, skill)
    local c = self.db.chars[key]
    return c and c.profs[skill] or 0
end

function M:MaxRank(key, skill)
    local c = self.db.chars[key]
    return c and c.maxRanks[skill] or 0
end

-- A character's professions as the game lists them: main ones first, then cooking, first aid and fishing.
function M:ProfsOf(key)
    local c = self.db.chars[key]
    local list = {}
    for skill in pairs(c and c.profs or EMPTY) do
        list[#list + 1] = skill
    end
    table.sort(list, function(a, b)
        local sa, sb = SECONDARY[a] or 0, SECONDARY[b] or 0
        if sa ~= sb then
            return sa < sb
        end
        return a < b
    end)
    return list
end

-- The characters who know a recipe, the current one first. The list is the model's, kept: read, not changed.
function M:Knowers(spell)
    local knowers = store(self, "knowers")
    local out = knowers[spell]
    if out then
        return out
    end
    out = EMPTY
    for _, key in ipairs(self:CharKeys()) do
        if self:Knows(key, spell) then
            out = out == EMPTY and {} or out
            out[#out + 1] = key
        end
    end
    knowers[spell] = out
    return out
end

-- How many of an item a character holds: bags, bank, total. The addon keeps recipe items only.
function M:Holds(key, item)
    local c = self.db.chars[key]
    local bags = c and c.bags[item] or 0
    local bank = c and c.bank[item] or 0
    return bags, bank, bags + bank
end

-- Who holds a recipe's items, the current character apart: mine = { bags, bank, total } or nil, alts = { { key,
-- bags, bank, total } }. Nil when nobody does. Kept, by the character asking: read, not changed.
local NOBODY = false
function M:Possession(spell, key)
    key = key or self.me
    local held = store(self, "held")
    local byKey = held[key]
    if not byKey then
        byKey = {}
        held[key] = byKey
    end
    local p = byKey[spell]
    if p == nil then
        p = self:Holders(spell, key) or NOBODY
        byKey[spell] = p
    end
    return p or nil
end

-- Possession's answer, worked out.
function M:Holders(spell, key)
    local items = self:ItemsForSpell(spell)
    if #items == 0 then
        return nil
    end
    local mine, alts = nil, {}
    for _, k in ipairs(self:CharKeys()) do
        local bags, bank = 0, 0
        for _, item in ipairs(items) do
            local b, k2 = self:Holds(k, item)
            bags, bank = bags + b, bank + k2
        end
        if bags + bank > 0 then
            local h = { key = k, bags = bags, bank = bank, total = bags + bank }
            if k == key then
                mine = h
            else
                alts[#alts + 1] = h
            end
        end
    end
    if mine or #alts > 0 then
        return { mine = mine, alts = alts }
    end
    return nil
end

-- ---------- Sightings ----------

-- A recipe's sightings of the kinds this version knows. One of a kind a later version added stays in the saved data,
-- untouched, and is left out here (docs/saved-data.md).
function M:Sightings(spell)
    local list = self.db.sightings[spell]
    if not list then
        return EMPTY
    end
    local usable = self.cache.usable
    if not usable then
        usable = {}
        self.cache.usable = usable
    end
    local out = usable[spell]
    if out then
        return out
    end
    out = list
    for _, s in ipairs(list) do
        if not ns.DB.KINDS[s.k] then
            out = {}
            for _, s2 in ipairs(list) do
                if ns.DB.KINDS[s2.k] then
                    out[#out + 1] = s2
                end
            end
            break
        end
    end
    usable[spell] = out
    return out
end

function M:Seen(spell)
    return #self:Sightings(spell) > 0
end

-- A vendor as the notebook knows it (Ikar 2026-11-21): whether this character opened it, whether another did, and how
-- many recipes were seen there. One known by its recipes alone was opened before visits were kept: by another, as far
-- as can be told, until this character opens it.
function M:Vendor(npc)
    local counts = self.cache.vendorRecipes
    if not counts then
        counts = {}
        for _, list in pairs(self.db.sightings) do
            for _, s in ipairs(list) do
                if s.k == "vendor" and s.npc then
                    counts[s.npc] = (counts[s.npc] or 0) + 1
                end
            end
        end
        self.cache.vendorRecipes = counts
    end
    local by = self.db.visits[npc]
    local other = by == nil and counts[npc] ~= nil
    for key in pairs(by or EMPTY) do
        other = other or key ~= self.me
    end
    return { mine = by ~= nil and by[self.me] ~= nil, other = other, recipes = counts[npc] or 0 }
end

-- One sighting per place (DB.PlaceKey): seen again, it keeps its first date and takes the new one.
-- s = { k, npc, map, x, y, q, item, and at a vendor cost (copper), costs ({ n, item or currency, tex }) and stock (how
-- many it had left, -1 for no limit) }; a quest reward's npc and place are its giver's, when its offer was seen. Returns
-- true when it's new, and what was new: "recipe" when the notebook didn't hold it at all (never seen, known by none of
-- the characters), "place" when it did and this is a new place for it.
function M:Note(spell, s, now)
    if not (self.data.recipes[spell] and ns.DB.KINDS[s.k]) then
        return false
    end
    local what = (self:Seen(spell) or #self:Knowers(spell) > 0) and "place" or "recipe"
    local list = self.db.sightings[spell]
    if not list then
        list = {}
        self.db.sightings[spell] = list
    end
    local key = ns.DB.PlaceKey(s)
    for _, old in ipairs(list) do
        if ns.DB.PlaceKey(old) == key then
            old.t = now
            -- The place, and with it a quest's giver, which an older version didn't note. A quest's turn-in names no
            -- place: its offer's stays.
            if s.map then
                old.map, old.x, old.y = s.map, s.x, s.y
                old.npc = s.npc or old.npc
            end
            -- A vendor's or trainer's price as last seen: a reputation's discount changes it. None read: the old one
            -- stays.
            if s.cost or s.costs then
                old.cost, old.costs = s.cost, s.costs
            end
            -- A vendor's stock: the highest seen, so a limited one stays known as limited (Ikar, 2026-11-13: "store the
            -- higher number in case of update ... the moment to moment has no value").
            old.stock = ns.DB.MaxStock(old.stock, s.stock)
            return false
        end
    end
    s.t, s.t0 = now, now
    list[#list + 1] = s
    self:Invalidate()
    return true, what
end

-- A recipe noted by mistake. Its mark (forgotten) keeps a copy of the notebook from bringing back what was seen before
-- now; seen again later, it's noted again. Returns whether there was anything to forget.
function M:Forget(spell, now)
    if not self.db.sightings[spell] then
        return false
    end
    self.db.sightings[spell] = nil
    now = now or time()
    self.db.forgotten[spell] = math.max(now, self.db.forgotten[spell] or 0)
    self:Invalidate()
    return true
end

-- A character taken out of the notebook: one deleted, whose recipes and bags still showed on the others' lists with
-- nothing to take them off (the review of 2026-12-21). What it knows, holds and visited goes, with a mark so that no
-- character's copy of the notebook brings it back; logging in again, it is noted anew. Never the current one. Returns
-- whether it was there.
function M:ForgetChar(key, now)
    local db = self.db
    if key == self.me or type(db.chars[key]) ~= "table" then
        return false
    end
    now = now or time()
    db.chars[key] = nil
    db.forgottenChars[key] = math.max(now, db.forgottenChars[key] or 0)
    for npc, by in pairs(db.visits) do
        by[key] = nil
        if next(by) == nil then
            db.visits[npc] = nil
        end
    end
    self:Invalidate()
    return true
end

function M:Sources(spell)
    local set = {}
    for _, s in ipairs(self:Sightings(spell)) do
        set[s.k] = true
    end
    return set
end

-- What a vendor or trainer asked for it, as last seen (Ikar 2026-12-02: a filter by currency, « gold, merchant,
-- honor »): gold, a currency (« Faveur marchande », « Points d'honneur »), an item given in exchange. Whether one
-- sighting's price takes any of those checked.
local function paidWith(s, money, currencies, tokens)
    if money and type(s.cost) == "number" and s.cost > 0 then
        return true
    end
    if type(s.costs) == "table" then
        for _, c in ipairs(s.costs) do
            if (c.currency and currencies[c.currency]) or (c.item and tokens[c.item]) then
                return true
            end
        end
    end
    return false
end

-- What the recipes of a profession were seen asking, for the filter: { money = true, currencies = { [id] = icon },
-- tokens = { [item] = icon } } (an icon false when the merchant window gave none).
function M:PaymentsOf(skill)
    local out = { money = false, currencies = {}, tokens = {} }
    for _, spell in ipairs(self:SpellsOf(skill)) do
        for _, s in ipairs(self:Sightings(spell)) do
            out.money = out.money or (type(s.cost) == "number" and s.cost > 0)
            for _, c in ipairs(type(s.costs) == "table" and s.costs or EMPTY) do
                if c.currency then
                    out.currencies[c.currency] = out.currencies[c.currency] or c.tex or false
                elseif c.item then
                    out.tokens[c.item] = out.tokens[c.item] or c.tex or false
                end
            end
        end
    end
    return out
end

-- ---------- States and counts ----------

-- "known", "learnable" (this character's rank is enough), "toolow", or "other" (a profession it doesn't have).
function M:State(spell, key)
    key = key or self.me
    if self:Knows(key, spell) then
        return "known"
    end
    local info = self:Info(spell)
    if not info or not self:HasProf(key, info.skill) then
        return "other"
    end
    return self:Rank(key, info.skill) >= (info.req or 0) and "learnable" or "toolow"
end

-- The professions window's colours for a rank: "red" (rank too low), "optimal", "medium", "easy", "trivial".
function M:Difficulty(spell, rank, known)
    local info = self:Info(spell)
    if not info then
        return "trivial"
    end
    if not known and rank < (info.req or 0) then
        return "red"
    end
    local yellow, gray = info.yellow or 0, info.gray or 0
    if gray <= 0 or rank < yellow then
        return "optimal"
    elseif rank < math.floor((yellow + gray) / 2 + 0.5) then
        return "medium"
    elseif rank < gray then
        return "easy"
    end
    return "trivial"
end

-- Every recipe the notebook holds for a profession: seen somewhere, or known by one of the characters.
function M:SpellsOf(skill)
    local of = store(self, "of")
    if of[skill] then
        return of[skill]
    end
    local set, list = {}, {}
    local function add(spell)
        local info = not set[spell] and self:Info(spell)
        if info and info.skill == skill then
            set[spell] = true
            list[#list + 1] = spell
        end
    end
    for spell in pairs(self.db.sightings) do
        if self:Seen(spell) then
            add(spell)
        end
    end
    for _, c in pairs(self.db.chars) do
        for spell in pairs(c.known) do
            add(spell)
        end
    end
    table.sort(list)
    of[skill] = list
    return list
end

-- The notebook's three sections for a character: « À apprendre » (seen, not known, learnable now), « Vues » (seen,
-- not known, rank too low or another profession) and « Appris » (known by any character).
function M:Split(key, skill)
    key = key or self.me
    local split = store(self, "split")
    local byKey = split[key]
    if not byKey then
        byKey = {}
        split[key] = byKey
    end
    if byKey[skill] then
        return byKey[skill]
    end
    local learn, seen, known = {}, {}, {}
    for _, spell in ipairs(self:SpellsOf(skill)) do
        if self:Seen(spell) and not self:Knows(key, spell) then
            if self:State(spell, key) == "learnable" then
                learn[#learn + 1] = spell
            else
                seen[#seen + 1] = spell
            end
        end
        if #self:Knowers(spell) > 0 then
            known[#known + 1] = spell
        end
    end
    byKey[skill] = { learn = learn, seen = seen, known = known }
    return byKey[skill]
end

-- « 7 à apprendre · 4 vues »: the two numbers, for a profession.
function M:Counts(key, skill)
    local s = self:Split(key, skill)
    return #s.learn, #s.seen
end

-- Professions this character lacks with something in the notebook: seen recipes, or another character's.
function M:Others(key)
    key = key or self.me
    local mine, set, list = {}, {}, {}
    for _, skill in ipairs(self:ProfsOf(key)) do
        mine[skill] = true
    end
    local function add(skill)
        if skill and not mine[skill] and not set[skill] then
            set[skill] = true
            list[#list + 1] = skill
        end
    end
    for spell in pairs(self.db.sightings) do
        local info = self:Seen(spell) and self:Info(spell)
        add(info and info.skill)
    end
    for k, c in pairs(self.db.chars) do
        if k ~= key then
            for skill in pairs(c.profs) do
                add(skill)
            end
        end
    end
    table.sort(list)
    return list
end

-- Seen recipes this character doesn't know, of professions it lacks: the « Autres métiers » line.
function M:OtherSeen(key)
    local n = 0
    for _, skill in ipairs(self:Others(key)) do
        local _, seen = self:Counts(key, skill)
        n = n + seen
    end
    return n
end

-- Everything in the notebook, for its footer.
function M:Total()
    if self.cache.total then
        return self.cache.total
    end
    local set, n = {}, 0
    local function add(spell)
        if not set[spell] and self:IsRecipe(spell) then
            set[spell] = true
            n = n + 1
        end
    end
    for spell in pairs(self.db.sightings) do
        if self:Seen(spell) then
            add(spell)
        end
    end
    for _, c in pairs(self.db.chars) do
        for spell in pairs(c.known) do
            add(spell)
        end
    end
    self.cache.total = n
    return n
end

-- ---------- Categories ----------

-- The category's name: the game's when it gives one, else the data's for this language, else « Divers ».
function M:CategoryName(cat)
    if not cat then
        return ns.G("MISCELLANEOUS", "Divers")
    end
    return self.game:CategoryName(cat) or (self.data.categoryNames or EMPTY)[cat] or ns.G("MISCELLANEOUS", "Divers")
end

-- The professions window's order: the parent's place, then the category's own. « Divers » last.
local function categoryRank(self, cat)
    local c = cat and self.data.categories[cat]
    if not c then
        return 1e9, 1e9
    end
    local parent = self.data.categories[c[1]]
    return parent and parent[2] or 0, c[2]
end

-- (the comparisons, made once: the groups in the game's order, then by name; a group's recipes by required rank, then
-- name, the names the model keeps, M:Name. A list of names and two functions for each group, at each drawing of the
-- notebook, had been made before.)
local function byPlace(a, b)
    if a.p ~= b.p then
        return a.p < b.p
    elseif a.o ~= b.o then
        return a.o < b.o
    end
    return ns.TextLess(a.name, b.name)
end
local grouping
local function byRankThenName(a, b)
    local m = grouping
    local ra, rb = m:Info(a).req or 0, m:Info(b).req or 0
    if ra ~= rb then
        return ra < rb
    end
    local na, nb = m:Name(a), m:Name(b)
    if na ~= nb then
        return ns.TextLess(na, nb)
    end
    return a < b
end

-- Recipes grouped by category in the game's order, each group's recipes by required rank, then name:
-- { { id, name, spells } }.
function M:ByCategory(spells)
    local groups, order = {}, {}
    for _, spell in ipairs(spells) do
        local info = self:Info(spell)
        local cat = info and info.cat and self.data.categories[info.cat] and info.cat or false
        local g = groups[cat]
        if not g then
            local p, o = categoryRank(self, cat or nil)
            g = { id = cat or nil, name = self:CategoryName(cat or nil), spells = {}, p = p, o = o }
            groups[cat] = g
            order[#order + 1] = g
        end
        g.spells[#g.spells + 1] = spell
    end
    table.sort(order, byPlace)
    grouping = self
    for _, g in ipairs(order) do
        table.sort(g.spells, byRankThenName)
    end
    grouping = nil
    return order
end

-- The categories a profession's recipes in the notebook fall into, for the filter menu.
function M:CategoriesOf(skill)
    local groups = self:ByCategory(self:SpellsOf(skill))
    local out = {}
    for _, g in ipairs(groups) do
        out[#out + 1] = { id = g.id, name = g.name }
    end
    return out
end

-- ---------- Materials ----------

-- (one comparison for each model, made once: by name, the names kept, M:Name)
local function byName(self)
    local sort = self.byName
    if not sort then
        sort = function(a, b)
            local na, nb = self:Name(a.spell), self:Name(b.spell)
            if na ~= nb then
                return ns.TextLess(na, nb)
            end
            return a.spell < b.spell
        end
        self.byName = sort
    end
    return sort
end

-- « Utilisé dans » for a material: recipes a character knows, then recipes seen that none knows. Never another. Kept,
-- by the item: read, not changed.
function M:UsedIn(item)
    local usedIn = store(self, "usedIn")
    local both = usedIn[item]
    if both then
        return both[1], both[2]
    end
    local known, seen = EMPTY, EMPTY
    for _, spell in ipairs(listOf(self, "reagent", item) or EMPTY) do
        local who = self:Knowers(spell)
        if #who > 0 then
            known = known == EMPTY and {} or known
            known[#known + 1] = { spell = spell, who = who }
        elseif self:Seen(spell) then
            seen = seen == EMPTY and {} or seen
            seen[#seen + 1] = { spell = spell }
        end
    end
    if #known > 1 then
        table.sort(known, byName(self))
    end
    if #seen > 1 then
        table.sort(seen, byName(self))
    end
    usedIn[item] = { known, seen }
    return known, seen
end

-- Every recipe in the data that makes an item, met or not: only to recognise a trainer's recipe by its item.
function M:SpellsMaking(item)
    return listOf(self, "product", item)
end

-- « Fabriqué par » for an item: the recipes that make it that a character knows or that were seen. Kept, by the item:
-- read, not changed.
function M:MadeBy(item)
    local madeBy = store(self, "madeBy")
    local out = madeBy[item]
    if out then
        return out
    end
    out = EMPTY
    for _, spell in ipairs(listOf(self, "product", item) or EMPTY) do
        local who = self:Knowers(spell)
        local seen = self:Seen(spell)
        if #who > 0 or seen then
            out = out == EMPTY and {} or out
            out[#out + 1] = { spell = spell, who = who, seen = seen }
        end
    end
    if #out > 1 then
        table.sort(out, byName(self))
    end
    madeBy[item] = out
    return out
end

-- ---------- The game's filters, and the notebook's ----------

function M:SkillUp(spell, key)
    local info = self:Info(spell)
    return info ~= nil and self:HasProf(key, info.skill) and info.gray > 0 and self:Rank(key, info.skill) < info.gray
end

-- Every reagent in the current character's bags and bank, as the game counts them.
function M:Makeable(spell)
    local reagents = self:Reagents(spell)
    if #reagents == 0 then
        return false
    end
    for _, r in ipairs(reagents) do
        if (self.game:ItemCount(r[1]) or 0) < r[2] then
            return false
        end
    end
    return true
end

local function contains(text, folded)
    return text ~= nil and ns.Fold(text):find(folded, 1, true) ~= nil
end

-- search: text, matched in the recipe's name, what it makes and its reagents, ignoring case and accents.
-- filter: { skillUp, makeable, cats = { [id or 0] = true }, sources = { [kind] = true }, owned = { mine, alt }, and what
-- a price takes: money, currencies = { [id] = true }, tokens = { [item] = true } }.
function M:Passes(spell, key, search, filter)
    local info = self:Info(spell)
    if not info then
        return false
    end
    if search and search ~= "" then
        local q = ns.Fold(search)
        local hit = contains(self:Name(spell), q) or (info.product and contains(self.game:ItemName(info.product), q))
        for _, r in ipairs(info.reagents) do
            hit = hit or contains(self.game:ItemName(r[1]), q)
        end
        if not hit then
            return false
        end
    end
    filter = filter or EMPTY
    if filter.skillUp and not self:SkillUp(spell, key) then
        return false
    end
    if filter.makeable and not self:Makeable(spell) then
        return false
    end
    -- The category as the list files it: one the data doesn't know goes under « Divers » (0), as in ByCategory.
    local cat = info.cat and self.data.categories[info.cat] and info.cat or 0
    if filter.cats and next(filter.cats) and not filter.cats[cat] then
        return false
    end
    if filter.sources and next(filter.sources) then
        local any = false
        for kind in pairs(self:Sources(spell)) do
            any = any or filter.sources[kind] == true
        end
        if not any then
            return false
        end
    end
    local currencies, tokens = filter.currencies or EMPTY, filter.tokens or EMPTY
    if filter.money or next(currencies) or next(tokens) then
        local any = false
        for _, s in ipairs(self:Sightings(spell)) do
            any = any or paidWith(s, filter.money, currencies, tokens)
        end
        if not any then
            return false
        end
    end
    if filter.owned and (filter.owned.mine or filter.owned.alt) then
        local p = self:Possession(spell, key)
        if not (p and (filter.owned.mine and p.mine or filter.owned.alt and #p.alts > 0)) then
            return false
        end
    end
    return true
end

function Model.Filtered(filter)
    if type(filter) ~= "table" then
        return false
    end
    return filter.skillUp or filter.makeable or (filter.cats and next(filter.cats) ~= nil) or
        (filter.sources and next(filter.sources) ~= nil) or (filter.owned and (filter.owned.mine or filter.owned.alt)) or
        filter.money or (filter.currencies and next(filter.currencies) ~= nil) or
        (filter.tokens and next(filter.tokens) ~= nil) or false
end
