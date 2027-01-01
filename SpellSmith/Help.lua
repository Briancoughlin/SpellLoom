-- Hover tooltips, and a tutorial that walks through making one macro.
local _, ns = ...

local Help = {}
ns.Help = Help

-- Title and explanation for every control.
local TIPS = {
  simple = { "Simple", "One spell. Tick boxes let you add Shift, mouseover or self casting." },
  priority = { "Priority", "Each press tries your spells from the top. "
    .. "Only one spell that uses the global cooldown goes off per press." },
  sequence = { "Sequence", "Each press casts the next spell in order. If one fails, it waits there "
    .. "until it works. Changing target starts it again." },
  onebutton = { "One-button", "Each press casts the next spell and moves on, even if that cast failed." },
  shiftSelf = { "Shift to self", "Hold Shift as you press to cast on yourself." },
  mouseover = { "Mouseover", "Casts on whoever your pointer is over, if they are alive. "
    .. "Otherwise it casts on your target." },
  selfCast = { "Self cast", "Always casts on you, whoever you have targeted." },
  restart = { "Start again after combat", "Ticked: starts from the first spell after each fight. "
    .. "Unticked: carries on where it stopped. A Sequence also restarts when you change target." },
  search = { "Search", "Type part of a name to filter your spells and DoT sets." },
  spellRow = { "Add to your macro", "Click to add this spell or DoT set." },
  savedRow = { "Saved macro", "Click to load it and make changes." },
  chosenRow = { "Your spells", "Spells are used in this order, top first." },
  macroName = { "Macro name", "Up to 16 characters. This is the name the game shows." },
  up = { "Move up", "Use this spell earlier." },
  down = { "Move down", "Use this spell later." },
  remove = { "Remove", "Takes this spell off the list." },
  macroTab = { "Macro", "Build and save a macro." },
  dotTab = { "DoT builder", "Work out a sequence that recasts your damage-over-time spells as they run out." },
  help = { "Tutorial", "Walks you through the tab you are on." },
  new = { "New", "Clears the window to start another macro." },
  save = { "Save", "Creates the game macro, or updates it. Not possible in combat." },
  pickUp = { "Pick up", "Puts the saved macro on your cursor, ready to drop on an action bar." },
  delete = { "Delete", "Removes the macro from SpellSmith and the game. "
    .. "One you edited by hand stays in the game. Press twice to confirm." },
  addDots = { "Add DoTs", "Spells you click on the left now go in the DoT list." },
  addFillers = { "Add fillers", "Spells you click on the left now go in the filler list." },
  seconds = { "Seconds", "How long this DoT lasts." },
  setName = { "Set name", "A name for these DoTs and fillers, so you can use them again." },
  saveSet = { "Save set", "Saves the set. It appears at the top of your spell list." },
  deleteSet = { "Delete set", "Removes the saved set. Press twice to confirm." },
  build = { "Build sequence", "Works out the casting order and puts it on the Macro tab as a Sequence." },
  skip = { "Close the tutorial", "You can start it again with the ? button." },
}

function Help.Tip(widget, key)
  local tip = assert(TIPS[key], key)
  widget:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(tip[1])
    GameTooltip:AddLine(tip[2], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
  return widget
end

-- Each step names the tab its control is on.
local SAVE_STEPS = {
  { key = "name", text = "Give your macro a name." },
  { key = "save", text = "Press Save." },
  { key = "pickup", text = "Press Pick up, then click a slot on your action bar." },
}
local MACRO_STEPS = {
  { key = "kind", text = "Pick a type of macro. Priority is a good one to start with. Hover to compare them." },
  { key = "spell", text = "Click a spell in your list to add it. You can add more at any point." },
}
local DOT_STEPS = {
  { key = "dot", dots = true, text = "With Add DoTs lit, click a damage-over-time spell in your list." },
  { key = "seconds", dots = true, text = "Type how many seconds that DoT lasts. Its spell tooltip says." },
  { key = "filler", dots = true, text = "Press Add fillers, then click the spell to cast between your DoTs." },
  { key = "build", dots = true, text = "Press Build sequence to work out the casting order." },
}
for _, step in ipairs(SAVE_STEPS) do
  MACRO_STEPS[#MACRO_STEPS + 1] = step
  DOT_STEPS[#DOT_STEPS + 1] = step
end

local TRACKS = {
  macro = { steps = MACRO_STEPS, seen = "tutorialSeen",
    done = "That's it: you made a macro. Hover over any button to learn more." },
  dots = { steps = DOT_STEPS, seen = "dotTutorialSeen",
    done = "Your DoT macro is ready. To reuse these DoTs, name them on the DoT builder tab and press Save set." },
}

local running, track = false, TRACKS.macro
local done = {}
local targets, callout, glow = {}, nil, nil
local onDots = false

-- The key of the step being asked for, "done" after the last one, or nil when closed.
function Help.Step()
  if not running then return nil end
  for _, step in ipairs(track.steps) do
    if not done[step.key] then return step.key end
  end
  return "done"
end

local function draw()
  if not callout then return end
  local current = Help.Step()
  callout:SetShown(current ~= nil)
  if not current then
    glow:Hide()
    return
  end

  local target, elsewhere = targets[current], false
  callout.text:SetText(track.done)
  callout.title:SetText("Tutorial")
  for i, step in ipairs(track.steps) do
    if step.key == current then
      elsewhere = (step.dots or false) ~= onDots
      callout.title:SetText("Step " .. i .. " of " .. #track.steps)
      local tab = step.dots and "DoT builder" or "Macro"
      callout.text:SetText(elsewhere and ("Go to the " .. tab .. " tab to carry on.") or step.text)
    end
  end
  glow:SetShown(target ~= nil and not elsewhere)
  callout.close:SetText(current == "done" and "Close" or "Skip")

  if target then
    glow:ClearAllPoints()
    glow:SetPoint("TOPLEFT", target[1], "TOPLEFT", -4, 4)
    glow:SetPoint("BOTTOMRIGHT", target[2], "BOTTOMRIGHT", 4, -4)
  end
end

function Help.Start(name)
  track = TRACKS[name or "macro"]
  running, done = true, {}
  ns.Macros.Database()[track.seen] = true
  draw()
end

function Help.Stop()
  running = false
  draw()
end

-- Starts a tutorial the first time, without cutting off one that is part way through.
function Help.FirstOpen(name)
  local current = Help.Step()
  if current and current ~= "done" then return end
  if not ns.Macros.Database()[TRACKS[name or "macro"].seen] then Help.Start(name) end
end

-- The window reports what the player just did.
function Help.Notify(event)
  if not running then return end
  done[event] = true
  draw()
end

-- The window says which tab is showing.
function Help.ShowingDots(value)
  onDots = value and true or false
  draw()
end

-- The area to outline for a step: from one control's top left to another's bottom right.
function Help.Target(key, first, last)
  targets[key] = { first, last or first }
end

local function edge(parent, from, to, width, height)
  local t = parent:CreateTexture(nil, "OVERLAY")
  t:SetColorTexture(1, 0.82, 0, 1)
  t:SetPoint(from)
  t:SetPoint(to)
  if width then t:SetWidth(width) end
  if height then t:SetHeight(height) end
end

-- Builds the outline and the instruction box, which sits under the window.
function Help.Attach(window)
  glow = CreateFrame("Frame", nil, window)
  glow:SetFrameStrata("DIALOG")
  edge(glow, "TOPLEFT", "TOPRIGHT", nil, 2)
  edge(glow, "BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
  edge(glow, "TOPLEFT", "BOTTOMLEFT", 2)
  edge(glow, "TOPRIGHT", "BOTTOMRIGHT", 2)

  callout = CreateFrame("Frame", nil, window, "BasicFrameTemplateWithInset")
  callout:SetSize(480, 80)
  callout:SetPoint("TOP", window, "BOTTOM", 0, -4)
  callout:SetFrameStrata("DIALOG")
  callout:SetClampedToScreen(true)
  callout:EnableMouse(true)
  -- The template's own X would only hide the box, and the next step would show it again.
  if callout.CloseButton then callout.CloseButton:SetScript("OnClick", Help.Stop) end
  callout.title = callout:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  callout.title:SetPoint("TOPLEFT", 12, -6)
  callout.text = callout:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  callout.text:SetPoint("TOPLEFT", 14, -32)
  callout.text:SetWidth(360)
  callout.text:SetJustifyH("LEFT")
  callout.close = CreateFrame("Button", nil, callout, "UIPanelButtonTemplate")
  callout.close:SetSize(70, 22)
  callout.close:SetPoint("BOTTOMRIGHT", -10, 10)
  callout.close:SetScript("OnClick", Help.Stop)
  Help.Tip(callout.close, "skip")
  draw()
end
