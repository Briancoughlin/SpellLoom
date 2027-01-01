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

local made, framed = {}, {}
local function open()
  CreateFrame = function(kind, _, _, template)
    local w = widget()
    -- The framed template comes with its own X button.
    if template == "BasicFrameTemplateWithInset" then
      w.CloseButton = widget()
      framed[#framed + 1] = w
    end
    made[#made + 1] = { kind = kind, w = w }
    return w
  end
  GameTooltip = widget()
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

local function makeSet(name)
  C_Spell = { GetSpellInfo = function(id) return { castTime = id == 2 and 2000 or 0 } end }
  NS.UI.ShowDots(true)
  NS.UI.AddSpell(A)
  NS.UI.SetDuration(1, "9")
  NS.UI.PickFor("fillers")
  NS.UI.AddSpell(B)
  NS.UI.SetBlockName(name)
  local ok, err = NS.UI.SaveBlock()
  NS.UI.ShowDots(false)
  return ok, err
end
local function casts() return table.concat(NS.Core.Steps(NS.UI.Draft().spells), " ") end

test("a saved DoT set is listed and adds its casts to a macro", function()
  open()
  eq(makeSet("Moons"), true)
  NS.UI.New()
  eq(NS.UI.VisibleBlocks()[1], "Moons")
  NS.UI.AddBlock("Moons")
  NS.UI.AddSpell(B)
  eq(NS.UI.Draft().kind, "sequence")
  eq(casts(), "Alpha Beta Beta Beta Beta Beta")
end)

test("adding a DoT set keeps a one-button a one-button", function()
  open()
  makeSet("Moons")
  NS.UI.New()
  NS.UI.SetKind("onebutton")
  NS.UI.AddBlock("Moons")
  eq(NS.UI.Draft().kind, "onebutton")
  eq(#NS.UI.Draft().spells, 5)
end)

test("a DoT set that does not fit is not half added", function()
  open()
  makeSet("Moons")
  NS.UI.New()
  for _ = 1, 12 do NS.UI.AddSpell(B) end
  NS.UI.AddBlock("Moons")
  eq(#NS.UI.Draft().spells, 12)
end)

test("a DoT set needs a name and a plan that works", function()
  open()
  NS.UI.ShowDots(true)
  NS.UI.SetBlockName("Empty")
  local ok, err = NS.UI.SaveBlock()
  fails("DoT", ok, err)
  ok, err = makeSet("")
  fails("name", ok, err)
end)

test("search finds DoT sets too", function()
  open()
  makeSet("Moons")
  NS.UI.Search("moo")
  eq(#NS.UI.VisibleBlocks(), 1)
  NS.UI.Search("zzz")
  eq(#NS.UI.VisibleBlocks(), 0)
  NS.UI.Search("")
end)

test("a DoT set can be reopened, and deleted with two clicks", function()
  open()
  makeSet("Moons")
  NS.UI.New()
  NS.UI.ShowDots(true)
  NS.UI.LoadBlock("Moons")
  eq(NS.UI.Draft().dots[1].duration, 9)
  NS.UI.DeleteBlock()
  eq(#NS.UI.VisibleBlocks(), 1)
  NS.UI.DeleteBlock()
  eq(#NS.UI.VisibleBlocks(), 0)
end)

local function saveAs(name, spell)
  NS.UI.New()
  NS.UI.AddSpell(spell)
  NS.UI.SetName(name)
  return NS.UI.Save()
end

test("saving over another saved macro needs a second press", function()
  open()
  eq(saveAs("Burst", A), true)
  local ok, err = saveAs("Burst", B)
  fails("again to replace", ok, err)
  eq(SpellSmithDB.projects.Burst.spells[1].name, "Alpha")
  eq(NS.UI.Save(), true)
  eq(SpellSmithDB.projects.Burst.spells[1].name, "Beta")
end)

test("re-saving the macro being edited does not ask", function()
  open()
  saveAs("Burst", A)
  eq(NS.UI.Save(), true)
  NS.UI.New()
  NS.UI.Load("Burst")
  eq(NS.UI.Save(), true)
end)

test("changing the draft cancels a pending replace", function()
  open()
  saveAs("Burst", A)
  saveAs("Burst", B)
  NS.UI.AddSpell(A)
  fails("again to replace", NS.UI.Save())
  eq(SpellSmithDB.projects.Burst.spells[1].name, "Alpha")
end)

test("saving over another DoT set needs a second press", function()
  open()
  makeSet("Moons")
  NS.UI.New()
  local ok, err = makeSet("Moons")
  fails("again to replace", ok, err)
  NS.UI.ShowDots(true)
  NS.UI.PickFor("fillers")
  NS.UI.SetBlockName("Moons")
  NS.UI.LoadBlock("Moons")
  eq(NS.UI.SaveBlock(), true)
end)

test("restart after combat is on unless turned off, and is saved", function()
  open()
  eq(NS.UI.Draft().opts.keepPlace, nil)
  NS.UI.AddSpell(A)
  NS.UI.SetKind("onebutton")
  NS.UI.SetRestart(false)
  NS.UI.Draft().name = "Keep"
  eq(NS.UI.Save(), true)
  NS.UI.New()
  NS.UI.Load("Keep")
  eq(NS.UI.Draft().opts.keepPlace, true)
  NS.UI.SetRestart(true)
  eq(NS.UI.Draft().opts.keepPlace, nil)
end)

test("every control explains itself on hover", function()
  open()
  NS.UI.AddSpell(A)
  NS.UI.SetName("Tips")
  NS.UI.Save()
  local checked = 0
  for i, item in ipairs(made) do
    local s = item.w.scripts
    if item.kind == "CheckButton" or item.kind == "EditBox" or (item.kind == "Button" and s.OnClick) then
      checked = checked + 1
      if not s.OnEnter then error("control " .. i .. " (" .. item.kind .. " " .. item.w.text .. ") has no tooltip") end
      s.OnEnter(item.w)
      s.OnLeave(item.w)
    end
  end
  assert(checked > 20, "only " .. checked .. " controls seen")
end)

test("the tutorial starts the first time only and follows what you do", function()
  Reset()
  PickupMacro = function() end
  NS.Help.Stop()
  open()
  NS.Help.FirstOpen()
  eq(NS.Help.Step(), "kind")
  NS.UI.SetKind("priority")
  eq(NS.Help.Step(), "spell")
  NS.UI.AddSpell(A)
  eq(NS.Help.Step(), "name")
  NS.UI.SetName("Burst")
  eq(NS.Help.Step(), "save")
  eq(NS.UI.Save(), true)
  eq(NS.Help.Step(), "pickup")
  NS.UI.PickUp()
  eq(NS.Help.Step(), "done")
  NS.Help.Stop()
  NS.Help.FirstOpen()
  eq(NS.Help.Step(), nil)
  NS.Help.Start()
  eq(NS.Help.Step(), "kind")
end)

test("a refused save does not move the tutorial on", function()
  open()
  NS.Help.Start()
  NS.UI.SetKind("priority")
  NS.UI.AddSpell(A)
  NS.UI.SetName("Burst")
  Game.combat = true
  NS.UI.Save()
  eq(NS.Help.Step(), "save")
end)

local function fresh()
  Reset()
  PickupMacro = function() end
  open()
  NS.Help.Stop()
end

test("the DoT tab has its own tutorial the first time", function()
  fresh()
  NS.UI.ShowDots(true)
  eq(NS.Help.Step(), "dot")
  NS.UI.AddSpell(A)
  eq(NS.Help.Step(), "seconds")
  NS.UI.SetDuration(1, "9")
  eq(NS.Help.Step(), "filler")
  NS.UI.PickFor("fillers")
  NS.UI.AddSpell(B)
  eq(NS.Help.Step(), "build")
  eq(NS.UI.BuildDots(), true)
  eq(NS.Help.Step(), "name")
  NS.UI.SetName("Dots")
  eq(NS.UI.Save(), true)
  NS.UI.PickUp()
  eq(NS.Help.Step(), "done")
  NS.Help.Stop()
  NS.UI.ShowDots(true)
  eq(NS.Help.Step(), nil)
end)

test("the ? button runs the tutorial for the tab you are on", function()
  fresh()
  NS.UI.ShowDots(true)
  NS.UI.AddSpell(A)
  NS.UI.Tutorial()
  eq(NS.Help.Step(), "seconds")
  NS.UI.ShowDots(false)
  NS.UI.Tutorial()
  eq(NS.Help.Step(), "kind")
end)

test("opening the DoT tab does not interrupt the first tutorial", function()
  fresh()
  NS.Help.Start()
  NS.UI.ShowDots(true)
  eq(NS.Help.Step(), "kind")
  eq(SpellSmithDB.dotTutorialSeen, nil)
end)

test("the X on the tutorial box ends the tutorial", function()
  fresh()
  NS.Help.Start()
  local box = framed[#framed]
  assert(box.CloseButton.scripts.OnClick, "the X only hides the box")
  box.CloseButton.scripts.OnClick(box.CloseButton)
  eq(NS.Help.Step(), nil)
end)
