-- The SpellSmith window.
local _, ns = ...
local Core = ns.Core

local UI = {}
ns.UI = UI

local KINDS = {
  { key = "simple", label = "Simple", help = "One spell, with optional targeting keys." },
  { key = "priority", label = "Priority", help = "Tries your spells from the top on each press." },
  { key = "sequence", label = "Sequence", help = "Steps through in order. Waits on a spell that fails." },
  { key = "onebutton", label = "One-button", help = "Casts the next spell on every press, even after a fail." },
}
local OPTIONS = {
  { key = "shiftSelf", label = "Hold Shift to cast on yourself" },
  { key = "mouseover", label = "Cast on your mouseover target" },
  { key = "selfCast", label = "Always cast on yourself" },
}

local MAX_DOTS, MAX_FILLERS = 4, 4

local function blank()
  return { name = "", kind = "priority", spells = {}, opts = {}, dots = {}, fillers = {} }
end

local draft = blank()
local filter = ""
local confirmDelete
local dotsOpen, pickFor = false, "dots"
local dotRows, fillerRows, pickButtons = {}, {}, {}
local tabs, saveButtons = {}, {}
local blockName, confirmBlock = "", nil
local blockNameBox, deleteBlockButton
-- The saved names the draft came from, so only replacing something else asks first.
local editing, editingSet
local confirmReplace, confirmReplaceSet
UI.panels = {}
local frame, nameBox, help, preview, count, status, deleteButton
local spellList, savedList, chosenRows, kindButtons, checks = nil, nil, {}, {}, {}
local restart

function UI.Draft() return draft end

function UI.VisibleSpells()
  local out = {}
  for _, spell in ipairs(ns.Spells.List()) do
    if filter == "" or spell.name:lower():find(filter, 1, true) then out[#out + 1] = spell end
  end
  return out
end

local function blocks()
  local db = ns.Macros.Database()
  db.blocks = db.blocks or {}
  return db.blocks
end

-- Names of the saved DoT sets that match the search.
function UI.VisibleBlocks()
  local out = {}
  for name in pairs(blocks()) do
    if filter == "" or name:lower():find(filter, 1, true) then out[#out + 1] = name end
  end
  table.sort(out)
  return out
end

local function copyEntries(list)
  local out = {}
  for i, entry in ipairs(list or {}) do
    out[i] = { id = entry.id, name = entry.name, icon = entry.icon,
      castTime = entry.castTime, duration = entry.duration }
  end
  return out
end

local function say(text, good)
  if not status then return end
  status:SetText(text or "")
  if good then status:SetTextColor(0.3, 1, 0.3) else status:SetTextColor(1, 0.35, 0.35) end
end

local function label(parent, text, x, y, font)
  local s = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
  s:SetPoint("TOPLEFT", x, y)
  s:SetJustifyH("LEFT")
  s:SetText(text)
  return s
end

local function button(parent, text, x, y, width, onClick, tip)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:SetPoint("TOPLEFT", x, y)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  ns.Help.Tip(b, tip)
  return b
end

local function row(parent, width, height, y)
  local r = CreateFrame("Button", nil, parent)
  r:SetSize(width, height)
  r:SetPoint("TOPLEFT", 0, y)
  r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(height - 2, height - 2)
  r.icon:SetPoint("LEFT", 1, 0)
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.text:SetPoint("LEFT", height + 4, 0)
  return r
end

-- A scrolling list whose rows are made as they are first needed.
local function scrollList(parent, x, y, width, height, rowHeight, tip)
  local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", x, y)
  scroll:SetSize(width, height)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(width, height)
  scroll:SetScrollChild(content)
  local rows = {}
  return function(items, render)
    for i, item in ipairs(items) do
      rows[i] = rows[i] or ns.Help.Tip(row(content, width, rowHeight, -(i - 1) * rowHeight), tip)
      render(rows[i], item)
      rows[i]:Show()
    end
    for i = #items + 1, #rows do rows[i]:Hide() end
    content:SetSize(width, math.max(1, #items * rowHeight))
  end
end

local function savedNames()
  local names = {}
  for name in pairs(ns.Macros.Database().projects) do names[#names + 1] = name end
  table.sort(names)
  return names
end

local function refreshDots()
  UI.panels.dots:SetShown(dotsOpen)
  UI.panels.macro:SetShown(not dotsOpen)
  UI.panels.saved:SetShown(not dotsOpen)
  for _, b in ipairs(saveButtons) do b:SetShown(not dotsOpen) end
  tabs[dotsOpen]:LockHighlight()
  tabs[not dotsOpen]:UnlockHighlight()
  for i, widgets in ipairs(dotRows) do
    local dot = draft.dots[i]
    widgets.row:SetShown(dot ~= nil)
    widgets.seconds:SetShown(dot ~= nil)
    widgets.remove:SetShown(dot ~= nil)
    if dot then
      widgets.row.icon:SetTexture(dot.icon)
      widgets.row.text:SetText(dot.name)
      -- Leave the box alone while it already says this, so typing is not disturbed.
      if tonumber(widgets.seconds:GetText()) ~= dot.duration then
        widgets.seconds:SetText(dot.duration and tostring(dot.duration) or "")
      end
    end
  end
  for i, widgets in ipairs(fillerRows) do
    local spell = draft.fillers[i]
    widgets.row:SetShown(spell ~= nil)
    widgets.remove:SetShown(spell ~= nil)
    if spell then
      widgets.row.icon:SetTexture(spell.icon)
      widgets.row.text:SetText(spell.name)
    end
  end
  for key, b in pairs(pickButtons) do
    if key == pickFor then b:LockHighlight() else b:UnlockHighlight() end
  end
end

function UI.Refresh()
  if not frame then return end
  refreshDots()
  ns.Help.ShowingDots(dotsOpen)

  local known = {}
  for _, spell in ipairs(ns.Spells.List()) do known[spell.name] = true end

  -- Saved DoT sets first, then the spellbook.
  local entries = {}
  for _, name in ipairs(UI.VisibleBlocks()) do entries[#entries + 1] = { block = name } end
  for _, spell in ipairs(UI.VisibleSpells()) do entries[#entries + 1] = spell end
  spellList(entries, function(r, entry)
    if entry.block then
      local first = blocks()[entry.block].dots[1]
      r.icon:SetTexture(first and first.icon)
      r.text:SetText("|cffffd100DoT set:|r " .. entry.block)
      r:SetScript("OnClick", function()
        if dotsOpen then UI.LoadBlock(entry.block) else UI.AddBlock(entry.block) end
      end)
    else
      r.icon:SetTexture(entry.icon)
      r.text:SetText(entry.name)
      r:SetScript("OnClick", function() UI.AddSpell(entry) end)
    end
  end)
  deleteBlockButton:SetText(confirmBlock and "Confirm?" or "Delete set")

  savedList(savedNames(), function(r, name)
    local project = ns.Macros.Database().projects[name]
    r.icon:SetTexture(project.spells[1] and project.spells[1].icon)
    r.text:SetText(name)
    r:SetScript("OnClick", function() UI.Load(name) end)
  end)

  for i, widgets in ipairs(chosenRows) do
    local spell = draft.spells[i]
    widgets.row:SetShown(spell ~= nil)
    widgets.up:SetShown(spell ~= nil and i > 1)
    widgets.down:SetShown(spell ~= nil and draft.spells[i + 1] ~= nil)
    widgets.remove:SetShown(spell ~= nil)
    if spell then
      widgets.row.icon:SetTexture(spell.icon)
      local missing = next(known) and not known[spell.name]
      widgets.row.text:SetText(missing and ("|cff888888" .. spell.name .. " (not known)|r") or spell.name)
    end
  end

  for _, kind in ipairs(KINDS) do
    if kind.key == draft.kind then
      kindButtons[kind.key]:LockHighlight()
      help:SetText(kind.help)
    else
      kindButtons[kind.key]:UnlockHighlight()
    end
  end

  for _, option in ipairs(OPTIONS) do
    local check = checks[option.key]
    check.box:SetShown(draft.kind == "simple")
    check.text:SetShown(draft.kind == "simple")
    check.box:SetChecked(draft.opts[option.key] and true or false)
  end

  local steps = draft.kind == "sequence" or draft.kind == "onebutton"
  restart.box:SetShown(steps)
  restart.text:SetShown(steps)
  restart.box:SetChecked(not draft.opts.keepPlace)

  local stored = ns.Macros.Database().projects[draft.name]
  local seq = stored and stored.seq or ns.Macros.Database().nextSeq
  local body, err = Core.Build(draft.kind, draft.spells, draft.opts, "SpellSmithSeq" .. seq)
  preview:SetText(body or ("|cffff6060" .. err .. "|r"))
  count:SetText(body and (#body .. " / " .. Core.MAX_BODY .. " characters") or "")
  deleteButton:SetText(confirmDelete and "Confirm?" or "Delete")
end

local function edited()
  confirmDelete, confirmBlock, confirmReplace, confirmReplaceSet = nil, nil, nil, nil
  say("")
  UI.Refresh()
end

local function castSeconds(spell)
  local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spell.id)
  return (info and info.castTime or 0) / 1000
end

local function addToDots(spell)
  local list = pickFor == "dots" and draft.dots or draft.fillers
  local limit = pickFor == "dots" and MAX_DOTS or MAX_FILLERS
  if #list >= limit then return say("At most " .. limit .. " " .. pickFor) end
  list[#list + 1] = { id = spell.id, name = spell.name, icon = spell.icon, castTime = castSeconds(spell) }
  edited()
  ns.Help.Notify(list == draft.dots and "dot" or "filler")
end

function UI.ShowDots(show)
  dotsOpen = show
  pickFor = "dots"
  edited()
  if show then ns.Help.FirstOpen("dots") end
end

-- The ? button: the tutorial for the tab in view, skipping what the draft already has.
function UI.Tutorial()
  if not dotsOpen then return ns.Help.Start() end
  ns.Help.Start("dots")
  if #draft.dots > 0 then ns.Help.Notify("dot") end
  for _, dot in ipairs(draft.dots) do
    if dot.duration then ns.Help.Notify("seconds") end
  end
  if #draft.fillers > 0 then ns.Help.Notify("filler") end
end

function UI.SetRestart(on)
  draft.opts.keepPlace = not on or nil
  edited()
end

function UI.PickFor(which)
  pickFor = which
  UI.Refresh()
end

function UI.SetDuration(i, text)
  if not draft.dots[i] then return end
  draft.dots[i].duration = tonumber(text)
  if (draft.dots[i].duration or 0) > 0 then ns.Help.Notify("seconds") end
end

function UI.BuildDots()
  local plan, err = Core.PlanDots(draft.dots, draft.fillers)
  if not plan then
    say(err)
    return nil, err
  end
  draft.kind, draft.spells = "sequence", plan
  dotsOpen = false
  edited()
  ns.Help.Notify("build")
  say("Built " .. #plan .. " casts. Name it and press Save.", true)
  return true
end

local function setBlockName(name)
  blockName = name
  if blockNameBox then blockNameBox:SetText(name) end
end

function UI.SetBlockName(name)
  setBlockName(name)
  confirmBlock, confirmReplaceSet = nil, nil
end

function UI.SaveBlock()
  local name, err = Core.ValidateName(blockName)
  if name then
    local plan
    plan, err = Core.PlanDots(draft.dots, draft.fillers)
    if not plan then name = nil end
  end
  if not name then
    say(err)
    return nil, err
  end
  if name ~= editingSet and blocks()[name] and confirmReplaceSet ~= name then
    confirmReplaceSet = name
    err = "Press Save set again to replace " .. name
    say(err)
    return nil, err
  end
  editingSet, confirmReplaceSet = name, nil
  blocks()[name] = { dots = copyEntries(draft.dots), fillers = copyEntries(draft.fillers) }
  edited()
  say("Saved DoT set " .. name .. ". It is now at the top of your spell list.", true)
  return true
end

function UI.LoadBlock(name)
  local block = blocks()[name]
  if not block then return end
  draft.dots, draft.fillers = copyEntries(block.dots), copyEntries(block.fillers)
  setBlockName(name)
  editingSet = name
  edited()
end

function UI.DeleteBlock()
  local name = Core.ValidateName(blockName)
  if not name or not blocks()[name] then return say("Click a saved DoT set in the list first") end
  if confirmBlock ~= name then
    confirmBlock = name
    UI.Refresh()
    return say("Press Confirm to delete the set " .. name)
  end
  blocks()[name] = nil
  editingSet = nil
  draft.dots, draft.fillers = {}, {}
  setBlockName("")
  edited()
  say("Deleted the set " .. name, true)
end

-- Adds all of a set's casts to the macro, or none of them.
function UI.AddBlock(name)
  local block = blocks()[name]
  if not block then return end
  local plan, err = Core.PlanDots(block.dots, block.fillers)
  if not plan then return say(err) end
  if draft.kind == "simple" or draft.kind == "priority" then
    if draft.kind == "simple" then draft.spells = {} end
    draft.kind = "sequence"
  end
  if #draft.spells + #plan > Core.MAX_SPELLS then
    edited()
    return say(name .. " needs " .. #plan .. " casts; there is room for " .. (Core.MAX_SPELLS - #draft.spells))
  end
  for _, spell in ipairs(plan) do Core.Add(draft.spells, spell) end
  edited()
  ns.Help.Notify("spell")
  if draft.kind == "onebutton" then
    say("Added. One-button moves on every press, so DoT timing will drift; Sequence holds it better.")
  else
    say("Added " .. #plan .. " casts from " .. name, true)
  end
end

function UI.AddSpell(spell)
  if dotsOpen then return addToDots(spell) end
  if draft.kind == "simple" then draft.spells = {} end
  if not Core.Add(draft.spells, spell) then
    say("At most " .. Core.MAX_SPELLS .. " spells")
    return
  end
  edited()
  ns.Help.Notify("spell")
end

function UI.SetKind(kind)
  draft.kind = kind
  edited()
  ns.Help.Notify("kind")
end

function UI.SetName(name)
  draft.name = name
  if nameBox then nameBox:SetText(name) end
  edited()
  if name ~= "" then ns.Help.Notify("name") end
end

function UI.Search(text)
  filter = (text or ""):lower()
  UI.Refresh()
end

function UI.New()
  draft = blank()
  dotsOpen = false
  editing, editingSet = nil, nil
  setBlockName("")
  if nameBox then nameBox:SetText("") end
  edited()
end

function UI.Load(name)
  local stored = ns.Macros.Database().projects[name]
  if not stored then return end
  draft = blank()
  draft.name, draft.kind = name, stored.kind
  editing, editingSet = name, nil
  dotsOpen = false
  draft.dots, draft.fillers = copyEntries(stored.dots), copyEntries(stored.fillers)
  setBlockName("")
  for _, spell in ipairs(stored.spells) do Core.Add(draft.spells, spell) end
  for key, value in pairs(stored.opts or {}) do draft.opts[key] = value end
  if nameBox then nameBox:SetText(name) end
  edited()
end

function UI.Save()
  confirmDelete = nil
  local name = Core.ValidateName(draft.name)
  if name and name ~= editing and ns.Macros.Database().projects[name] and confirmReplace ~= name then
    confirmReplace = name
    local ask = "Press Save again to replace " .. name
    UI.Refresh()
    say(ask)
    return nil, ask
  end
  confirmReplace = nil
  local ok, err = ns.Macros.Save(draft)
  if ok then editing = name end
  UI.Refresh()
  if ok then
    say("Saved. Press Pick up and drop it on your action bar.", true)
    ns.Help.Notify("save")
  else
    say(err)
  end
  return ok, err
end

function UI.PickUp()
  if InCombatLockdown() then return say("Cannot pick up macros in combat") end
  local name = Core.ValidateName(draft.name)
  if not name or not ns.Macros.Database().projects[name] then return say("Save the macro first") end
  PickupMacro(name)
  ns.Help.Notify("pickup")
end

function UI.Delete()
  local name = Core.ValidateName(draft.name)
  if not name or not ns.Macros.Database().projects[name] then return say("Pick a saved macro first") end
  if confirmDelete ~= name then
    confirmDelete = name
    UI.Refresh()
    return say("Press Confirm to delete " .. name)
  end
  confirmDelete = nil
  local ok, err = ns.Macros.Delete(name)
  if not ok then
    UI.Refresh()
    return say(err)
  end
  UI.New()
  say("Deleted " .. name, true)
end

local function panel(x, width, title)
  local p = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
  p:SetPoint("TOPLEFT", x, -58)
  p:SetSize(width, 456)
  label(p, title, 10, -10)
  return p
end

-- The second tab: takes the place of the macro and saved-macro panels.
local function buildDotPanel()
  local dotPanel = panel(246, 524, "DoT builder")
  UI.panels.dots = dotPanel
  local intro = label(dotPanel, "Choose where clicked spells go, then click them on the left. "
    .. "Type how many seconds each DoT lasts.", 12, -30, "GameFontDisableSmall")
  intro:SetWidth(500)
  pickButtons.dots = button(dotPanel, "Add DoTs", 12, -62, 120, function() UI.PickFor("dots") end,
    "addDots")
  pickButtons.fillers = button(dotPanel, "Add fillers", 136, -62, 120, function() UI.PickFor("fillers") end,
    "addFillers")

  label(dotPanel, "DoTs (top one first)", 12, -96)
  label(dotPanel, "Seconds", 222, -96)
  for i = 1, MAX_DOTS do
    local y = -116 - (i - 1) * 26
    local holder = CreateFrame("Frame", nil, dotPanel)
    holder:SetPoint("TOPLEFT", 12, y)
    holder:SetSize(200, 22)
    local seconds = CreateFrame("EditBox", nil, dotPanel, "InputBoxTemplate")
    seconds:SetPoint("TOPLEFT", 228, y - 1)
    seconds:SetSize(46, 20)
    seconds:SetAutoFocus(false)
    seconds:SetMaxLetters(4)
    seconds:SetScript("OnTextChanged", function(self) UI.SetDuration(i, self:GetText()) end)
    seconds:SetScript("OnEnterPressed", seconds.ClearFocus)
    seconds:SetScript("OnEscapePressed", seconds.ClearFocus)
    ns.Help.Tip(seconds, "seconds")
    dotRows[i] = {
      row = row(holder, 200, 22, 0),
      seconds = seconds,
      remove = button(dotPanel, "x", 284, y, 22, function() Core.Remove(draft.dots, i); edited() end, "remove"),
    }
  end
  ns.Help.Target("seconds", dotRows[1].seconds)
  ns.Help.Target("filler", pickButtons.fillers)

  label(dotPanel, "Fillers (used in turn)", 12, -232)
  for i = 1, MAX_FILLERS do
    local y = -252 - (i - 1) * 26
    local holder = CreateFrame("Frame", nil, dotPanel)
    holder:SetPoint("TOPLEFT", 12, y)
    holder:SetSize(200, 22)
    fillerRows[i] = {
      row = row(holder, 200, 22, 0),
      remove = button(dotPanel, "x", 222, y, 22, function() Core.Remove(draft.fillers, i); edited() end, "remove"),
    }
  end

  local note = label(dotPanel, "This counts casts; it cannot see the target. If a DoT is resisted, "
    .. "you pause, or you switch targets, the timing drifts.", 12, -364, "GameFontDisableSmall")
  note:SetWidth(500)
  label(dotPanel, "Save as a DoT set", 320, -96)
  blockNameBox = CreateFrame("EditBox", nil, dotPanel, "InputBoxTemplate")
  blockNameBox:SetPoint("TOPLEFT", 326, -116)
  blockNameBox:SetSize(180, 20)
  blockNameBox:SetAutoFocus(false)
  blockNameBox:SetMaxLetters(Core.MAX_NAME)
  blockNameBox:SetScript("OnTextChanged", function(self) blockName = self:GetText() end)
  blockNameBox:SetScript("OnEnterPressed", blockNameBox.ClearFocus)
  blockNameBox:SetScript("OnEscapePressed", blockNameBox.ClearFocus)
  ns.Help.Tip(blockNameBox, "setName")
  button(dotPanel, "Save set", 320, -144, 90, function() UI.SaveBlock() end, "saveSet")
  deleteBlockButton = button(dotPanel, "Delete set", 414, -144, 96, function() UI.DeleteBlock() end,
    "deleteSet")
  local hint = label(dotPanel, "Saved sets appear at the top of your spell list. Click one on the "
    .. "Macro tab to add its casts, or here to change it.", 320, -174, "GameFontDisableSmall")
  hint:SetWidth(190)

  ns.Help.Target("build", button(dotPanel, "Build sequence", 12, -420, 130, function() UI.BuildDots() end, "build"))
end

local function build()
  frame = CreateFrame("Frame", "SpellSmithFrame", UIParent, "BasicFrameTemplateWithInset")
  frame:SetSize(780, 556)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetScript("OnShow", function() UI.Refresh() end)
  frame:RegisterEvent("SPELLS_CHANGED")
  frame:SetScript("OnEvent", function() if frame:IsShown() then UI.Refresh() end end)
  table.insert(UISpecialFrames, "SpellSmithFrame") -- closes on Escape
  label(frame, "SpellSmith", 14, -6)

  local left = panel(10, 230, "Your spells")
  UI.panels.spells = left
  local search = CreateFrame("EditBox", nil, left, "InputBoxTemplate")
  search:SetPoint("TOPLEFT", 16, -30)
  search:SetSize(204, 20)
  search:SetAutoFocus(false)
  search:SetScript("OnTextChanged", function(self) UI.Search(self:GetText()) end)
  search:SetScript("OnEscapePressed", search.ClearFocus)
  ns.Help.Tip(search, "search")
  label(left, "Type to search, click to add", 10, -54, "GameFontDisableSmall")
  spellList = scrollList(left, 8, -72, 192, 376, 24, "spellRow")
  ns.Help.Target("spell", left)
  ns.Help.Target("dot", left)

  local middle = panel(246, 290, "Macro name")
  UI.panels.macro = middle
  nameBox = CreateFrame("EditBox", nil, middle, "InputBoxTemplate")
  nameBox:SetPoint("TOPLEFT", 16, -28)
  nameBox:SetSize(200, 20)
  nameBox:SetAutoFocus(false)
  nameBox:SetMaxLetters(Core.MAX_NAME)
  nameBox:SetScript("OnTextChanged", function(self)
    draft.name = self:GetText()
    confirmDelete, confirmReplace = nil, nil
    UI.Refresh()
    if draft.name ~= "" then ns.Help.Notify("name") end
  end)
  nameBox:SetScript("OnEscapePressed", nameBox.ClearFocus)
  nameBox:SetScript("OnEnterPressed", nameBox.ClearFocus)
  ns.Help.Tip(nameBox, "macroName")
  ns.Help.Target("name", nameBox)
  for i, kind in ipairs(KINDS) do
    kindButtons[kind.key] = button(middle, kind.label, 10 + ((i - 1) % 2) * 136, -54 - math.floor((i - 1) / 2) * 24,
      134, function() UI.SetKind(kind.key) end, kind.key)
  end
  ns.Help.Target("kind", kindButtons.simple, kindButtons.onebutton)
  help = label(middle, "", 10, -106, "GameFontDisableSmall")
  help:SetWidth(270)
  for i = 1, Core.MAX_SPELLS do
    local y = -138 - (i - 1) * 18
    local holder = CreateFrame("Frame", nil, middle)
    holder:SetPoint("TOPLEFT", 10, y)
    holder:SetSize(196, 18)
    local r = ns.Help.Tip(row(holder, 196, 18, 0), "chosenRow")
    chosenRows[i] = {
      row = r,
      up = button(middle, "^", 210, y + 2, 22, function() Core.Move(draft.spells, i, -1); edited() end, "up"),
      down = button(middle, "v", 233, y + 2, 22, function() Core.Move(draft.spells, i, 1); edited() end, "down"),
      remove = button(middle, "x", 256, y + 2, 22, function() Core.Remove(draft.spells, i); edited() end, "remove"),
    }
  end
  for i, option in ipairs(OPTIONS) do
    local y = -168 - (i - 1) * 24
    local box = CreateFrame("CheckButton", nil, middle, "UICheckButtonTemplate")
    box:SetPoint("TOPLEFT", 8, y)
    box:SetSize(22, 22)
    box:SetScript("OnClick", function(self)
      draft.opts[option.key] = self:GetChecked() and true or nil
      edited()
    end)
    ns.Help.Tip(box, option.key)
    checks[option.key] = { box = box, text = label(middle, option.label, 34, y - 5, "GameFontHighlightSmall") }
  end
  local box = CreateFrame("CheckButton", nil, middle, "UICheckButtonTemplate")
  box:SetPoint("TOPLEFT", 8, -430)
  box:SetSize(22, 22)
  box:SetScript("OnClick", function(self) UI.SetRestart(self:GetChecked() and true or false) end)
  ns.Help.Tip(box, "restart")
  restart = { box = box, text = label(middle, "Start again after combat", 34, -435, "GameFontHighlightSmall") }

  local right = panel(542, 228, "Saved macros")
  UI.panels.saved = right
  savedList = scrollList(right, 8, -30, 190, 200, 22, "savedRow")
  label(right, "What the macro will say", 10, -242)
  preview = label(right, "", 10, -262, "GameFontHighlightSmall")
  preview:SetWidth(208)
  preview:SetHeight(164)
  preview:SetJustifyV("TOP")
  count = label(right, "", 10, -434, "GameFontDisableSmall")

  buildDotPanel()
  tabs[false] = button(frame, "Macro", 246, -30, 120, function() UI.ShowDots(false) end, "macroTab")
  tabs[true] = button(frame, "DoT builder", 370, -30, 120, function() UI.ShowDots(true) end, "dotTab")
  button(frame, "?", 496, -30, 26, UI.Tutorial, "help")

  status = label(frame, "", 14, -528, "GameFontHighlightSmall")
  status:SetWidth(390)
  deleteButton = button(frame, "Delete", 680, -524, 90, UI.Delete, "delete")
  saveButtons = {
    button(frame, "New", 418, -524, 70, UI.New, "new"),
    button(frame, "Save", 492, -524, 90, UI.Save, "save"),
    button(frame, "Pick up", 586, -524, 90, UI.PickUp, "pickUp"),
    deleteButton,
  }
  ns.Help.Target("save", saveButtons[2])
  ns.Help.Target("pickup", saveButtons[3])
  ns.Help.Attach(frame)
  frame:Hide()
end

function UI.Toggle()
  if not frame then build() end
  if frame:IsShown() then
    frame:Hide()
  else
    frame:Show()
    UI.Refresh()
    ns.Help.FirstOpen()
  end
end

SLASH_SPELLSMITH1 = "/spellsmith"
SLASH_SPELLSMITH2 = "/smith"
SlashCmdList = SlashCmdList or {}
SlashCmdList.SPELLSMITH = function() UI.Toggle() end
