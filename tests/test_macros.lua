local A = { id = 1, name = "Alpha", icon = 1 }
local B = { id = 2, name = "Beta", icon = 2 }
local C = { id = 3, name = "Gamma", icon = 3 }

local function project(kind, spells, name)
  return { name = name or "Burst", kind = kind, spells = spells, opts = {} }
end
local function Save(p) return NS.Macros.Save(p) end

test("new save creates a character macro and remembers it", function()
  eq(Save(project("simple", { A })), true)
  eq(Game.macros[1].body, "#showtooltip Alpha\n/cast Alpha")
  eq(Game.macros[1].icon, 134400)
  eq(Game.macros[1].perChar, true)
  eq(SpellLoomDB.projects.Burst.kind, "simple")
end)

test("saving again edits the same macro and keeps its button", function()
  Save(project("onebutton", { A }))
  local seq = SpellLoomDB.projects.Burst.seq
  eq(Save(project("onebutton", { B })), true)
  eq(table.concat(Game.calls, ","), "create,edit")
  eq(SpellLoomDB.projects.Burst.seq, seq)
  eq(Click("SpellLoomSeq" .. seq), "Beta")
end)

test("a hand-made macro of the same name is left alone", function()
  Game.macros[1] = { name = "Burst", body = "/dance" }
  fails("did not make", Save(project("simple", { A })))
  eq(Game.macros[1].body, "/dance")
  eq(#Game.calls, 0)
end)

test("a macro edited by hand since saving is left alone", function()
  Save(project("simple", { A }))
  Game.macros[1].body = "/dance"
  fails("changed outside", Save(project("simple", { B })))
  eq(Game.macros[1].body, "/dance")
end)

test("a trailing newline added by the game is not a hand edit", function()
  Save(project("simple", { A }))
  Game.macros[1].body = Game.macros[1].body .. "\n"
  eq(Save(project("simple", { B })), true)
end)

test("a deleted macro is created again", function()
  Save(project("simple", { A }))
  Game.macros = {}
  eq(Save(project("simple", { A })), true)
  eq(table.concat(Game.calls, ","), "create,create")
end)

test("save in combat does nothing", function()
  Game.combat = true
  fails("combat", Save(project("simple", { A })))
  eq(#Game.calls, 0)
end)

test("a refused body creates nothing", function()
  fails("Add a spell", Save(project("simple", {})))
  eq(#Game.calls, 0)
end)

test("full macro slots are reported and nothing is stored", function()
  for _, how in ipairs({ "error", "nil" }) do
    Game.createFails = how
    fails("slots", Save(project("simple", { A })))
    eq(SpellLoomDB.projects.Burst, nil)
  end
end)

test("one-button casts the next spell on each click and wraps around", function()
  Save(project("onebutton", { A, B, C }))
  local name = "SpellLoomSeq" .. SpellLoomDB.projects.Burst.seq
  eq(Game.macros[1].body, "#showtooltip Alpha\n/click " .. name)
  eq(Game.frames[name]:GetAttribute("type"), "spell")
  eq(Game.frames[name]:GetAttribute("useOnKeyDown"), false)
  eq(Click(name) .. Click(name) .. Click(name) .. Click(name), "AlphaBetaGammaAlpha")
end)

test("two one-buttons get separate buttons", function()
  Save(project("onebutton", { A }))
  Save(project("onebutton", { B }, "Other"))
  assert(SpellLoomDB.projects.Burst.seq ~= SpellLoomDB.projects.Other.seq)
end)

test("a shorter re-save never casts the old spells", function()
  Save(project("onebutton", { A, B, C }))
  local name = "SpellLoomSeq" .. SpellLoomDB.projects.Burst.seq
  Click(name); Click(name)
  Save(project("onebutton", { B }))
  eq(Click(name) .. Click(name), "BetaBeta")
end)

test("leaving combat restarts the sequence", function()
  Save(project("onebutton", { A, B }))
  local name = "SpellLoomSeq" .. SpellLoomDB.projects.Burst.seq
  Click(name)
  Fire("PLAYER_REGEN_ENABLED")
  eq(Click(name), "Alpha")
end)

test("login rebuilds saved one-buttons", function()
  SpellLoomDB = { nextSeq = 8, projects = { Burst = { name = "Burst", kind = "onebutton", seq = 7, spells = { A, B }, opts = {} } } }
  Fire("PLAYER_LOGIN")
  eq(Click("SpellLoomSeq7"), "Alpha")
end)

test("a reload in combat rebuilds once combat ends", function()
  SpellLoomDB = { nextSeq = 10, projects = { Burst = { name = "Burst", kind = "onebutton", seq = 9, spells = { A }, opts = {} } } }
  Game.combat = true
  Fire("PLAYER_LOGIN")
  eq(Game.frames.SpellLoomSeq9, nil)
  Game.combat = false
  Fire("PLAYER_REGEN_ENABLED")
  eq(Click("SpellLoomSeq9"), "Alpha")
end)

test("saved spells are a copy of what was passed", function()
  local spells = { A }
  Save(project("simple", spells))
  spells[1] = B
  eq(SpellLoomDB.projects.Burst.spells[1].name, "Alpha")
end)

test("delete removes our macro and forgets it", function()
  Save(project("simple", { A }))
  eq(NS.Macros.Delete("Burst"), true)
  eq(#Game.macros, 0)
  eq(SpellLoomDB.projects.Burst, nil)
end)

test("delete leaves a hand-edited macro in the game", function()
  Save(project("simple", { A }))
  Game.macros[1].body = "/dance"
  eq(NS.Macros.Delete("Burst"), true)
  eq(Game.macros[1].body, "/dance")
  eq(SpellLoomDB.projects.Burst, nil)
end)

test("delete does nothing in combat or for an unknown name", function()
  Save(project("simple", { A }))
  Game.combat = true
  fails("combat", NS.Macros.Delete("Burst"))
  Game.combat = false
  fails("not saved", NS.Macros.Delete("Nope"))
  eq(#Game.macros, 1)
end)

test("a one-button can keep its place after combat", function()
  local p = project("onebutton", { A, B })
  p.opts.keepPlace = true
  Save(p)
  local name = "SpellLoomSeq" .. SpellLoomDB.projects.Burst.seq
  Click(name)
  Fire("PLAYER_REGEN_ENABLED")
  eq(Click(name), "Beta")
end)

local function renamed(body)
  return { nextSeq = 3, projects = { Burst = { name = "Burst", kind = "onebutton", seq = 2,
    spells = { A, B }, opts = {}, body = body } } }
end

test("a macro saved before the rename is pointed at the new button", function()
  local old = "#showtooltip Alpha\n/click SpellSmithSeq2"
  CreateMacro("Burst", 134400, old, true)
  SpellLoomDB = renamed(old)
  Fire("PLAYER_LOGIN")
  local _, _, body = GetMacroInfo(GetMacroIndexByName("Burst"))
  eq(body, "#showtooltip Alpha\n/click SpellLoomSeq2")
  eq(SpellLoomDB.projects.Burst.body, body)
end)

test("a renamed macro edited by hand is left alone", function()
  CreateMacro("Burst", 134400, "/click SpellSmithSeq2\n/dance", true)
  SpellLoomDB = renamed("/click SpellSmithSeq2")
  Fire("PLAYER_LOGIN")
  local _, _, body = GetMacroInfo(GetMacroIndexByName("Burst"))
  eq(body, "/click SpellSmithSeq2\n/dance")
end)
