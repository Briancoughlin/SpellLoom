local A = { id = 1, name = "Alpha", icon = 11 }
local B = { id = 2, name = "Beta", icon = 22 }

local function save(kind, spells)
  assert(NS.Macros.Save({ name = "Burst", kind = kind, spells = spells, opts = {} }))
  return "SpellSmithSeq" .. tostring(SpellSmithDB.projects.Burst.seq)
end

test("shows the spell the next press will cast", function()
  local bar = ActionBarButton("ActionButton1", 5)
  local name = save("onebutton", { A, B })
  Game.actions[5] = "Burst"
  NS.Icons.Refresh()
  eq(bar.overlay.shown, true)
  eq(bar.overlay.file, 11)
  Click(name)
  eq(bar.overlay.file, 22)
  Click(name)
  eq(bar.overlay.file, 11)
end)

test("returns to the first spell after combat", function()
  local bar = ActionBarButton("ActionButton1", 5)
  local name = save("onebutton", { A, B })
  Game.actions[5] = "Burst"
  Click(name)
  Fire("PLAYER_REGEN_ENABLED")
  eq(bar.overlay.file, 11)
end)

test("clears the icon when the slot no longer holds the macro", function()
  local bar = ActionBarButton("ActionButton1", 5)
  save("onebutton", { A })
  Game.actions[5] = "Burst"
  NS.Icons.Refresh()
  Game.actions[5] = nil
  Fire("ACTIONBAR_SLOT_CHANGED")
  eq(bar.overlay.shown, false)
end)

test("leaves other macro types alone", function()
  local bar = ActionBarButton("ActionButton1", 5)
  save("priority", { A, B })
  Game.actions[5] = "Burst"
  NS.Icons.Refresh()
  eq(bar.overlay.shown, false)
end)
