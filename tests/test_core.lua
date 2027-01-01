local A = { id = 1, name = "Alpha", icon = 1 }
local B = { id = 2, name = "Beta", icon = 2 }
local function Build(...) return NS.Core.Build(...) end

local function many(count, width)
  local list = {}
  for i = 1, count do
    local name = "Spell" .. i
    list[i] = { id = i, name = name .. string.rep("x", width - #name), icon = 1 }
  end
  return list
end

test("simple macro", function()
  eq(Build("simple", { A }, {}), "#showtooltip Alpha\n/cast Alpha")
end)
test("simple with shift-self and mouseover", function()
  eq(Build("simple", { A }, { shiftSelf = true, mouseover = true }),
    "#showtooltip Alpha\n/cast [mod:shift,@player][@mouseover,exists,nodead][] Alpha")
end)
test("simple always on self", function()
  eq(Build("simple", { A }, { selfCast = true }), "#showtooltip Alpha\n/cast [@player] Alpha")
end)
test("priority", function()
  eq(Build("priority", { A, B }, {}), "#showtooltip\n/cast Alpha\n/cast Beta")
end)
test("sequence", function()
  eq(Build("sequence", { A, B }, {}), "#showtooltip\n/castsequence reset=combat/target Alpha, Beta")
end)
test("one-button", function()
  eq(Build("onebutton", { A, B }, {}, "SpellSmithSeq1"), "#showtooltip Alpha\n/click SpellSmithSeq1")
end)
test("refuses an empty list", function()
  fails("Add a spell first", Build("simple", {}, {}))
end)
test("refuses two spells for simple", function()
  fails("Simple takes one spell", Build("simple", { A, B }, {}))
end)
test("refuses a comma or semicolon in a sequence", function()
  fails("A, B", Build("sequence", { { id = 3, name = "A, B" } }, {}))
  fails("A; B", Build("sequence", { { id = 4, name = "A; B" } }, {}))
end)
test("refuses an over-long body and says how long", function()
  local body, err = Build("priority", many(16, 20), {})
  fails("255", body, err)
  assert(err:find("%d%d%d characters"), err)
end)
test("refuses more than sixteen spells", function()
  fails("16 spells", Build("onebutton", many(17, 8), {}, "SpellSmithSeq1"))
end)
test("steps are spell names", function()
  local steps = NS.Core.Steps({ A, B })
  eq(table.concat(steps, "|"), "Alpha|Beta")
end)
test("names are trimmed and limited", function()
  eq(NS.Core.ValidateName("  Burst "), "Burst")
  fails("name", NS.Core.ValidateName(""))
  fails("16", NS.Core.ValidateName(string.rep("x", 17)))
end)
test("add refuses a seventeenth spell", function()
  local list = many(16, 8)
  eq(NS.Core.Add(list, A), false)
  eq(#list, 16)
end)
test("add copies the spell in", function()
  local list = {}
  eq(NS.Core.Add(list, A), true)
  eq(list[1].name, "Alpha")
end)
test("move and remove", function()
  local list = { A, B }
  NS.Core.Move(list, 1, -1)
  NS.Core.Move(list, 2, 1)
  eq(list[1].name .. list[2].name, "AlphaBeta")
  NS.Core.Move(list, 2, -1)
  eq(list[1].name .. list[2].name, "BetaAlpha")
  NS.Core.Remove(list, 1)
  eq(list[1].name, "Alpha")
  eq(#list, 1)
end)

local function dot(name, duration, castTime) return { id = 1, name = name, icon = 1, duration = duration, castTime = castTime or 0 } end
local function filler(name, castTime) return { id = 2, name = name, icon = 2, castTime = castTime or 2 } end
local function planned(dots, fillers)
  local spells, err = NS.Core.PlanDots(dots, fillers)
  if not spells then return nil, err end
  return table.concat(NS.Core.Steps(spells), " ")
end

test("recasts a dot only after it has run out", function()
  -- Moon at 0s, then fillers at 1.5, 3.5, 5.5, 7.5; it expires at 9 so the cycle ends at 9.5.
  eq(planned({ dot("Moon", 9) }, { filler("W") }), "Moon W W W W")
end)
test("renews each dot on its own timer", function()
  -- Short lasts 6s, Long 15s from 1.5s. Short is due again at 6s and 12s.
  eq(planned({ dot("Short", 6), dot("Long", 15) }, { filler("F", 1.5) }),
    "Short Long F F Short F F F Short F F")
end)
test("a dot's cast time delays when it runs out", function()
  -- Applied at 2s, so it lasts until 8s: casts at 0, then fillers at 2, 4, 6.
  eq(planned({ dot("Immo", 6, 2) }, { filler("F") }), "Immo F F F")
end)
test("takes fillers in turn", function()
  eq(planned({ dot("Moon", 8) }, { filler("A"), filler("B") }), "Moon A B A B")
end)
test("instant fillers still take the global cooldown", function()
  eq(planned({ dot("Moon", 6) }, { filler("I", 0) }), "Moon I I I")
end)
test("dot plan refusals", function()
  fails("DoT", planned({}, { filler("F") }))
  fails("filler", planned({ dot("Moon", 9) }, {}))
  fails("Moon", planned({ dot("Moon", 0) }, { filler("F") }))
  fails("16 casts", planned({ dot("Moon", 60) }, { filler("F") }))
end)

test("a sequence can keep its place after combat", function()
  local body = NS.Core.Build("sequence", { A, B }, { keepPlace = true })
  eq(body, "#showtooltip\n/castsequence reset=target Alpha, Beta")
end)
