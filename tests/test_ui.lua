-- Smoke test: the window is built over fakes that accept any widget call.
local function widget()
  local self = { scripts = {}, text = "", shown = true }
  return setmetatable(self, { __index = function(_, key)
    local methods = {
      SetScript = function(w, s, fn) w.scripts[s] = fn end,
      HookScript = function(w, s, fn) w.scripts[s] = fn end,
      SetText = function(w, t) w.text = t or "" end,
      GetText = function(w) return w.text end,
      SetShown = function(w, v) w.shown = v and true or false end,
      Show = function(w) w.shown = true end,
      Hide = function(w) w.shown = false end,
      IsShown = function(w) return w.shown end,
      GetChecked = function(w) return w.checked end,
      SetChecked = function(w, v) w.checked = v end,
      GetStringHeight = function() return 14 end,
      GetWidth = function() return 140 end,
      GetFrameLevel = function() return 1 end,
      CreateTexture = widget,
      CreateFontString = widget,
    }
    if methods[key] then return methods[key] end
    if type(key) == "string" and key:match("^%u") then return function() end end
    return nil
  end })
end

local A = { id = 1, name = "Alpha", icon = 11 }
local B = { id = 2, name = "Beta", icon = 22 }

local function open()
  CreateFrame = function() return widget() end
  UISpecialFrames = {}
  SetSpellBook({ { itemIndexOffset = 0, numSpellBookItems = 2 } }, {
    { itemType = 1, spellID = 1, name = "Alpha", iconID = 11 },
    { itemType = 1, spellID = 2, name = "Beta", iconID = 22 },
  })
  NS.UI.Toggle()
  NS.UI.New()
end

test("builds a macro from clicked spells and saves it", function()
  open()
  NS.UI.SetKind("priority")
  NS.UI.AddSpell(A)
  NS.UI.AddSpell(B)
  NS.UI.SetName("Burst")
  eq(NS.UI.Save(), true)
  eq(Game.macros[1].body, "#showtooltip\n/cast Alpha\n/cast Beta")
end)

test("simple keeps only the last spell clicked", function()
  open()
  NS.UI.SetKind("simple")
  NS.UI.AddSpell(A)
  NS.UI.AddSpell(B)
  eq(#NS.UI.Draft().spells, 1)
  eq(NS.UI.Draft().spells[1].name, "Beta")
end)

test("loading a saved macro edits a copy", function()
  open()
  NS.UI.SetKind("priority")
  NS.UI.AddSpell(A)
  NS.UI.SetName("Burst")
  NS.UI.Save()
  NS.UI.New()
  NS.UI.Load("Burst")
  NS.UI.AddSpell(B)
  eq(#SpellSmithDB.projects.Burst.spells, 1)
  eq(#NS.UI.Draft().spells, 2)
end)

test("delete needs a second click", function()
  open()
  NS.UI.AddSpell(A)
  NS.UI.SetName("Burst")
  NS.UI.Save()
  NS.UI.Delete()
  eq(#Game.macros, 1)
  NS.UI.Delete()
  eq(#Game.macros, 0)
end)

test("search narrows the spell list", function()
  open()
  NS.UI.Search("bet")
  eq(#NS.UI.VisibleSpells(), 1)
  NS.UI.Search("")
  eq(#NS.UI.VisibleSpells(), 2)
end)

test("slash command toggles the window", function()
  open()
  assert(SlashCmdList.SPELLSMITH, "no slash command")
  eq(SLASH_SPELLSMITH1, "/spellsmith")
  eq(SLASH_SPELLSMITH2, "/smith")
end)

test("dot builder turns picked spells into a sequence and keeps the settings", function()
  open()
  C_Spell = { GetSpellInfo = function(id) return { castTime = id == 2 and 2000 or 0 } end }
  NS.UI.ShowDots(true)
  NS.UI.PickFor("dots")
  NS.UI.AddSpell(A)
  NS.UI.SetDuration(1, "9")
  NS.UI.PickFor("fillers")
  NS.UI.AddSpell(B)
  eq(NS.UI.BuildDots(), true)
  eq(NS.UI.Draft().kind, "sequence")
  eq(table.concat(NS.Core.Steps(NS.UI.Draft().spells), " "), "Alpha Beta Beta Beta Beta")
  NS.UI.SetName("Dots")
  eq(NS.UI.Save(), true)
  NS.UI.New()
  NS.UI.Load("Dots")
  eq(NS.UI.Draft().dots[1].duration, 9)
  eq(NS.UI.Draft().fillers[1].name, "Beta")
end)

test("spells go to the macro again once the dot builder is closed", function()
  open()
  NS.UI.ShowDots(true)
  NS.UI.ShowDots(false)
  NS.UI.AddSpell(A)
  eq(#NS.UI.Draft().spells, 1)
  eq(#NS.UI.Draft().dots, 0)
end)

test("dot builder explains why it cannot build", function()
  open()
  NS.UI.ShowDots(true)
  local ok, err = NS.UI.BuildDots()
  fails("DoT", ok, err)
end)

test("the dot builder is its own tab, with the macro panels hidden", function()
  open()
  local panels = NS.UI.panels
  NS.UI.ShowDots(true)
  eq(panels.dots:IsShown(), true)
  eq(panels.macro:IsShown(), false)
  eq(panels.saved:IsShown(), false)
  eq(panels.spells:IsShown(), true)
  NS.UI.ShowDots(false)
  eq(panels.dots:IsShown(), false)
  eq(panels.macro:IsShown(), true)
  eq(panels.saved:IsShown(), true)
end)
