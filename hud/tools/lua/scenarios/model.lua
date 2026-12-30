-- A simulated server beside the addon's cards (Ikar 2026-12-15: "With all kind of tests you may figure out, using as much
-- game file as possible to validate"). hud/tools/lua/server.lua works out, from the raw rows of the game's tables alone
-- and by the original game's sums, what a character's sheet reads and what each thing on it gives; the addon reads that
-- sheet and names its sources from its own data. Every aura, enchantment, set, talent and passive spell of the tables that
-- changes a value is dealt to some character, and an item of each kind (the same stats, the same spells). On each:
-- - every card accounts for all of the figure, each thing gives each value what the server says, none missing, none more,
--   and the class's own part of a chance is the server's (it takes the rest, so a source missing would hide in it);
-- - one thing changed, each value is what the addon said it would be (an item, an enchantment, a talent, a buff under the
--   pointer), and its judge of what the game does (Measure.lua) finds nothing wrong.
-- Then what the data keeps is read by a line, or left out here by its reason, and the generator's own list of what each
-- kind counts for is the addon's.
login()
local deal = characters()
local Server, raw, decks, dealt = deal.Server, deal.raw, deal.decks, deal.dealt
local character, CHANGES, shieldOf = deal.character, deal.CHANGES, deal.shieldOf
local Stats, Shared, Measure = ns.Stats, ns.StatsShared, ns.Measure
local Tried, tallyWith, wouldBe = Shared.Tried, Shared.tallyWith, Shared.wouldBe
local floor, abs = math.floor, math.abs

-- ---------- The addon's cards ----------
local LINES = {}
for _, s in ipairs(Stats.LIST) do
    if s.sources then
        LINES[#LINES + 1] = { name = s.key == "PHYSICAL" and "PHYSICAL_SHARE" or s.key, s = s }
    end
    local share = s.dual and s.dual.share
    if share and share.key:find("^SHARE_") then
        LINES[#LINES + 1] = { name = share.key, s = share }
    elseif s.key == "DAMAGETAKEN" then
        LINES[#LINES + 1] = { name = "DAMAGETAKEN_POINTS", s = s.dual.points }
    end
end
LINES[#LINES + 1] = { name = "PHYSICAL_POINTS", s = Tried.PHYSICAL }
LINES[#LINES + 1] = { name = "SHOTS_SHARE", s = Tried.SHOTS_SHARE }
local shown, nameOf = {}, {}
for _, l in ipairs(LINES) do
    shown[l.name], nameOf[l.s.key] = true, l.name
end
local KIND = { "aura", "enchant", "item", "talent", "form" }
local function thingOf(row, c)
    if row.base and row.item and row.slot then
        return "item:" .. c.gear[row.slot].item
    elseif row.key then
        return KIND[floor(row.key / 1e11)] .. ":" .. floor(row.key / 1000) % 1e8
    end
    return row.kind == "gear" and "quiver" or "spell:" .. tostring(row.tip and row.tip.spell)
end
local CHANCES = { MELEE_CRIT = true, RANGED_CRIT = true, SPELL_CRIT = true, DODGE = true, PARRY = true, BLOCK = true }
-- What the addon says and the server doesn't, a line each; the things found the same on some card; the lines of the
-- server's that no card has.
local said, counted, unseen = {}, {}, {}
local function differ(c, line, what, ...)
    said[#said + 1] = { c = c, line = line, what = what, text = string.format(...) }
end
local function figureOf(s, t)
    if s.numbers then
        return (select(2, s.numbers()))
    end
    return s.total and s.total(t)
end
local function compareLine(c, run, name, s)
    local list, t = tallyWith(s, nil)
    local want, got, unsure, base = run.rows[name] or {}, {}, false, 0
    for _, e in ipairs(list) do
        if (not e.base or e.key or e.item or e.stands) and not e.other and not e.idle then
            local thing = thingOf(e, c)
            thing = name == "MOVESPEED" and run.same[thing] or thing
            local r = got[thing] or { points = 0, share = 0, keep = 0 }
            got[thing] = r
            r.points, r.share = r.points + (e.points or 0), r.share + (e.share or 0) * 100
            r.keep, r.unsure = r.keep + (e.keep or 0) * 100, r.unsure or e.unsure
            unsure = unsure or e.unsure or e.schools ~= nil
        elseif e.origin then
            base = base + (type(e.points) == "number" and e.points or 0)
        end
    end
    for thing, r in pairs(got) do
        if not want[thing] and not (name == "MOVESPEED" and run.idle[thing] and r.unsure) then
            differ(c, name, "more", "%s gives %s / %s, nothing by the server", thing, r.points, r.share)
        end
    end
    for thing, w in pairs(want) do
        local r = got[thing]
        local points, share, keep = w.points or 0, w.share or 0, w.keep or 0
        if points ~= 0 or share ~= 0 or keep ~= 0 or w.unsure then
            if not r then
                differ(c, name, "missing", "%s gives %s / %s / %s by the server, missing", thing, points, share, keep)
            elseif (w.unsure or false) ~= (r.unsure or false) then
                differ(c, name, "asked", "%s gives %s by the server%s, %s%s by the addon", thing, points,
                    w.unsure and ", not known" or "", r.points, r.unsure and ", asked" or "")
            elseif not w.unsure and (abs(r.points - points) > 0.01 or abs(r.share - share) > 0.01
                or abs(r.keep - keep) > 0.01) then
                differ(c, name, "other", "%s gives %s / %s / %s, by the server %s / %s / %s", thing, r.points, r.share,
                    r.keep, points, share, keep)
            else
                counted[thing] = true
            end
        end
    end
    for _, g in ipairs(not unsure and ns.StatCheck.Gaps(list) or {}) do
        differ(c, name, "gap", "« %s » %s", g.name, g.points)
    end
    -- (but with a skill the card can't say the share of, left with the class's own: Tried.UnreadSkill)
    local unread = Tried.UnreadSkill(name == "MELEE_CRIT" and "m" or name == "RANGED_CRIT" and "r")
    if CHANCES[name] and not unsure and not unread and figureOf(s, t) ~= 0 and abs(base - run.own) > 0.005 then
        differ(c, name, "base", "the class's part %s, the server's %s", base, run.own)
    end
    -- (a regeneration's other state, casting or in a fight: what is kept of the spirit's part, and what is named there)
    local r = s.sources.keep and Stats.RegenTable(s, list)
    local rest = r and r.game[r.states[#r.states]] - r.named - r.keptSum
    if rest and abs(rest) >= 1 then
        differ(c, name, "kept", "%s left of %s in a fight or casting", rest, r.game[r.states[#r.states]])
    end
end
local function compare(c, run)
    for _, l in ipairs(LINES) do
        compareLine(c, run, l.name, l.s)
    end
    for line, v in pairs(run.skills) do
        compareLine(c, run, "SKILL" .. line, Stats.SkillLine(line, 150, v))
    end
    for name in pairs(run.rows) do
        unseen[name] = not shown[name] and not name:find("^SKILL") or nil
    end
end

-- ---------- What would be, and the judge ----------
-- The figure of each line that has one (the judge's, and the speed's), as it is or with `what`: nil where it can't be
-- said.
local function figures(what)
    local out, loose, tried = {}, {}, what and Tried.With(what)
    local function read(s)
        local _, t = tallyWith(s, nil)
        local would = what and wouldBe(s, what, tried)
        -- (a source unknown: what it gives is what the figure leaves, cut to a whole with it; a share that lowers it:
        -- two bases, a class's health, come to the same figure)
        loose[s.key] = t ~= nil and (t.open or t.whole < 1)
        if would then
            out[s.key] = not would.unsure and would.value or nil
        else
            out[s.key] = figureOf(s, t)
        end
    end
    for _, s in ipairs(Measure.Lines()) do
        read(s)
    end
    read(stat("MOVESPEED"))
    -- (the regenerations', in each state, as their lines write them; nothing of one that can't be said)
    for _, key in ipairs({ "REGEN", "HEALTH_REGEN" }) do
        local s = stat(key)
        local text = what and Stats.RegenLineWould(s, tried, wouldBe(s, what, tried)) or Stats.RegenLine(key)
        out[key .. " (text)"] = text and text ~= Stats.UNKNOWN
            and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|A.-|a", ""):gsub("%s+$", "") or nil
    end
    return out, loose
end
-- Whether a thing gives a line an amount the game tells nobody, with it or without.
local function untold(key, thing, ...)
    for _, run in ipairs({ ... }) do
        local rows = run.rows[nameOf[key] or key]
        if rows and rows[thing] and rows[thing].unsure then
            return true
        end
    end
end
local judged = 0
local function play(n)
    local c = character(n)
    local c2, what, inBags = CHANGES[1 + n % #CHANGES](c, n)
    c2.shield = shieldOf(c2, n)
    local run, run2 = Server.Run(c), Server.Run(c2)
    run.state.bags = { inBags and Server.Item(inBags) }
    -- (in whatever order the game has them)
    local auras = run2.state.auras.HELPFUL
    for i = 1, floor(#auras / 2) do
        auras[i], auras[#auras + 1 - i] = auras[#auras + 1 - i], auras[i]
    end
    local would, loose
    local none = {}
    Measure.Forget()
    local ok, problem = inState(run.state, function()
        Measure.Check()
        compare(c, run)
        would, loose = figures(what)
        -- (what the addon has no way to say: the dodge of an agility of 0 and what a spirit of 0 would give back, which
        -- no character has; a chance that a lowered defence alone holds at 0, as one that isn't had reads; what a block
        -- value at 0 is below it, by a strength under 20, a gnome's of level 1 to 3, with no shield; with a fishing
        -- pole in hand, the fishing of an item tried, which the game's stats name not)
        if select(2, UnitStat("player", 2)) == 0 then
            would.DODGE = nil
        end
        for _, key in ipairs(select(2, UnitStat("player", 5)) == 0 and { "REGEN", "HEALTH_REGEN" } or {}) do
            would[key], would[key .. " (text)"] = nil, nil
        end
        for key, chance in pairs({ DODGE = GetDodgeChance, PARRY = GetParryChance, BLOCK = GetBlockChance }) do
            none[key] = chance() == 0
        end
        if GetShieldBlock() == 0 then
            would.BLOCKVALUE = nil
        end
        if Tried.SkillLineOf(16) == 356 then
            would.MELEE_CRIT = nil
        end
    end)
    expect(ok, "character " .. n .. ": " .. tostring(problem))
    local learned
    Measure.heard = function(change, off, held)
        judged = judged + (change and held > 0 and 1 or 0)
        for key, d in pairs(off or {}) do
            -- (an amount the card said it didn't know: the judge's to learn)
            if untold(key, change.kind .. ":" .. change.id, run, run2) then
                learned = true
            else
                differ(c2, key, "judged", "%s: %s more than said", change.label, d)
            end
        end
    end
    ok, problem = inState(run2.state, function()
        Measure.Check()
        compare(c2, run2)
        for key, v in pairs(figures()) do
            local said_ = not (none[key] and v > 0) and would[key]
            -- (a regeneration's figure the sheet's, cut to a whole: its text's are the exact ones)
            local most = (loose[key] or key:find("REGEN")) and 1 or 0.02
            if said_ and (type(v) == "string" and said_ ~= v or type(v) == "number" and abs(said_ - v) > most) then
                differ(c2, key, "would", "%s: it would be %s, it is %s", next(what), said_, v)
            end
        end
    end)
    Measure.heard = nil
    if learned then
        Measure.Clear()
    end
    expect(ok, "character " .. n .. " changed: " .. tostring(problem))
end
-- (as many as it takes for each thing to be dealt, the main hand's weapons the most)
for n = 1, DEAL or 200 do
    play(n)
end

-- ---------- What it comes to ----------
local first = {}
for i = 1, math.min(#said, 12) do
    local d = said[i]
    first[i] = string.format("character %d, %s %d%s, %s, %s: %s", d.c.name, d.c.class[2], d.c.level,
        d.c.form and " form " .. d.c.form or "", d.line, d.what, d.text)
end
expect(#said == 0, #said .. " differences between the simulated server and the cards: " .. table.concat(first, "\n    "))
for name, deck in pairs(decks) do
    expect((dealt[name] or 0) >= #deck, "not all dealt: " .. tostring(dealt[name]) .. " of the " .. #deck .. " " .. name)
end
-- (it sees: so many things of each kind found the same on a card, the others beaten by a stronger speed, of a power not
-- shown, of nothing, or never of themselves)
local found = {}
for thing in pairs(counted) do
    local kind = thing:match("^%a+")
    found[kind] = (found[kind] or 0) + 1
end
for kind, least in pairs({ aura = 2500, enchant = 1450, item = 825, talent = 70, spell = 170 }) do
    expect((found[kind] or 0) >= least, (found[kind] or 0) .. " of a kind found the same on a card, not " .. least .. ": "
        .. kind)
end
expect(judged >= 150, "the judge has held " .. judged .. " changes against the cards")
expect(Measure.Count() == 0, "the judge has learned something of a game the cards say whole: " .. Measure.Text())
-- (no line of these: the holy resistance, the off hand's own hit, the ranged attack power against a creature type)
for name in pairs(unseen) do
    expect(name == "HOLY" or name == "OFFHAND_HIT" or name:find("^VS_RANGED_"), "no card has the server's " .. name)
end

-- ---------- What the data keeps ----------
-- Each kind of effect with its misc, in Data/Effects.lua, is read by a line, or by none on purpose.
local function ofMagic(misc)
    return misc % 2 == 0
end
local power = select(1, UnitPowerType("player"))
local function ofAnother(misc)
    return misc ~= power
end
local function ofTheGame(misc)
    return misc <= 1
end
local NO_LINE = {
    [10] = ofMagic, -- (a school's own threat: the threat's card has it apart, Extras.lua's THREAT_SCHOOLS)
    [14] = ofMagic, [87] = ofMagic, -- (the magic damage taken: the line is the blows')
    [131] = function() return true end, -- (the ranged attack power against a creature type)
    [17] = function(misc) return misc ~= 0 end, -- (the traps' detection)
    [22] = function(misc) return misc == 2 end, -- (the holy resistance)
    [35] = ofAnother, [178] = ofAnother, [418] = ofAnother, -- (a power that isn't the one shown)
    [580] = ofTheGame, [598] = ofTheGame, -- (of the strength and the agility: in the game's own figure of them)
}
local SKILLS = { [30] = true, [98] = true, [189] = true }
local pairsSeen, nobody, attacksOf, shareOf = {}, {}, {}, {}
for _, table_ in ipairs({ ns.EFFECTS, ns.IN_DIFFICULTY }) do
    for spell, text in pairs(table_) do
        for part in text:gsub("^[^;]*;?", ""):gmatch("[^;]+") do
            local kind, misc = part:match("^(%d+):(%-?%d+):")
            kind, misc = tonumber(kind), tonumber(misc)
            if not pairsSeen[kind .. ":" .. misc] then
                pairsSeen[kind .. ":" .. misc] = true
                local read = SKILLS[kind]
                for _, l in ipairs(LINES) do
                    local spec, channel = l.s.sources, l.s.channel
                    local way = Shared.wayOf(spec, kind, channel)
                    if way and (not spec.misc or spec.misc(misc, kind, spell)) then
                        read = true
                        channel = channel or ({ ATTACK_AP = "m", RANGED_ATTACK_AP = "r" })[l.name]
                        if channel then
                            attacksOf[kind] = attacksOf[kind] or {}
                            attacksOf[kind][channel] = true
                        end
                        shareOf[kind] = spec.percent == true or way ~= "flat" and way ~= "base"
                    end
                end
                if not read and not (NO_LINE[kind] and NO_LINE[kind](misc)) then
                    nobody[#nobody + 1] = kind .. ":" .. misc .. " (" .. spell .. ")"
                end
            end
        end
    end
end
expect(#nobody == 0, "effects kept that no line reads: " .. table.concat(nobody, ", "))
-- (the generator holds the game's words against the kinds by its own lists: hud/tools/effects_words.py)
local attacks, shares = generatorKinds()
for kind, of in pairs(attacksOf) do
    local mine = (of.m and "m" or "") .. (of.r and "r" or "") .. (of.s and "s" or "")
    expect(attacks[kind] == mine, "the attacks of the kind " .. kind .. ": the addon's " .. mine .. ", effects_words.py's "
        .. tostring(attacks[kind]))
end
for kind, share in pairs(shareOf) do
    expect((shares[kind] or false) == share, "whether the kind " .. kind .. " is a share: the addon's " .. tostring(share)
        .. ", effects_words.py's " .. tostring(shares[kind]))
end
