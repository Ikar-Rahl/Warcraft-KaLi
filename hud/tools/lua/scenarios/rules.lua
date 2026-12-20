-- KaLi HUD's rules of the game (UI/Hub/Infos/Stats/Rules.lua): each says what is known of it and from where, and a
-- rule of two figures gives both, asked, until a measure decides it, then the one it names alone. (That Blizzard's own
-- files hold what the « game » rules name, at their figures: hud/tools/run_tests.py's static check « rules ».)
login()
local KNOWN = { game = true, said = true, measured = true, original = true, unknown = true }
for name, rule in pairs(ns.RULES) do
    expect(KNOWN[rule.known] and type(rule.from) == "string" and rule.from ~= "",
        "the rule " .. name .. " doesn't say what is known of it or from where: " .. tostring(rule.known))
    local pair = rule.figures
    expect(not pair or (#pair == 2 and pair[1] ~= pair[2] and (rule.known == "unknown" or pair[rule.use or 0])),
        "the rule " .. name .. " of two figures hasn't two, or is decided without naming the one it uses")
    expect(pair or rule.known ~= "unknown", "the rule " .. name .. " is unknown and gives one figure as if it were known")
end
ns.RULES.TEST = { figures = { 14, 16.5 }, known = "unknown", from = "the test" }
local both, asked = ns.Rule("TEST"), ns.RuleAsked("TEST")
expect(type(both) == "table" and both[1] == 14 and both[2] == 16.5 and asked,
    "a rule of two figures isn't given as both, asked: " .. tostring(both) .. " " .. tostring(asked))
ns.RULES.TEST.known, ns.RULES.TEST.use = "said", 2
expect(ns.Rule("TEST") == 16.5 and not ns.RuleAsked("TEST"),
    "a rule decided isn't given as the one figure it names, or is asked still: " .. tostring(ns.Rule("TEST")))
ns.RULES.TEST = nil
