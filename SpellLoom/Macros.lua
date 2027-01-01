-- Creates and updates macros, and runs the one-button.
local _, ns = ...
local Core = ns.Core

local Macros = {}
ns.Macros = Macros
Macros.buttons = {}

local ICON = 134400 -- question mark, so #showtooltip picks the icon
local PREFIX = "SpellLoomSeq"
local OLD_PREFIX = "SpellSmithSeq" -- the addon's name up to 0.2.0

-- Runs inside the game's secure environment on each click. It casts by setting
-- "spell": macro text set here would not run when reached from a /click macro.
local ADVANCE = [[
  local step = self:GetAttribute("step")
  local count = self:GetAttribute("numsteps")
  if not count then return end
  self:SetAttribute("spell", self:GetAttribute("step" .. step))
  self:SetAttribute("step", step % count + 1)
]]

local function database()
  SpellLoomDB = SpellLoomDB or { projects = {}, nextSeq = 1 }
  return SpellLoomDB
end

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end

-- The game may add or drop trailing blank lines.
local function trimmed(body)
  return (tostring(body or ""):gsub("%s+$", ""))
end

-- The action bar overlay follows every change to a one-button's next step.
local function changed()
  if ns.Icons then ns.Icons.Refresh() end
end

local function setUpButton(project)
  local button = Macros.buttons[project.seq]
  if not button then
    button = CreateFrame("Button", PREFIX .. project.seq, UIParent,
      "SecureActionButtonTemplate,SecureHandlerBaseTemplate")
    button:RegisterForClicks("AnyUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("type", "spell")
    SecureHandlerWrapScript(button, "OnClick", button, ADVANCE)
    button:HookScript("PostClick", changed)
    Macros.buttons[project.seq] = button
  end
  local steps = Core.Steps(project.spells)
  for i, name in ipairs(steps) do button:SetAttribute("step" .. i, name) end
  button:SetAttribute("numsteps", #steps)
  button:SetAttribute("step", 1)
  button:SetAttribute("spell", nil)
end

Macros.Database = database

function Macros.Save(project)
  if InCombatLockdown() then return nil, "Cannot change macros in combat" end
  local name, err = Core.ValidateName(project.name)
  if not name then return nil, err end

  local db = database()
  local stored = db.projects[name]
  local index = GetMacroIndexByName(name) or 0
  if index > 0 then
    if not stored then
      return nil, "You already have a macro called " .. name .. " that SpellLoom did not make"
    end
    local _, _, current = GetMacroInfo(index)
    if trimmed(current) ~= trimmed(stored.body) then
      return nil, name .. " was changed outside SpellLoom. Rename or delete that macro first"
    end
  end

  local seq = stored and stored.seq
  if project.kind == "onebutton" and not seq then seq = db.nextSeq end
  local body
  body, err = Core.Build(project.kind, project.spells, project.opts, seq and (PREFIX .. seq))
  if not body then return nil, err end

  if index > 0 then
    if not pcall(EditMacro, index, name, ICON, body) then
      return nil, "The game refused to change the macro"
    end
  else
    local ok, id = pcall(CreateMacro, name, ICON, body, true)
    if not ok or not id then
      return nil, "Could not create the macro. Your character macro slots may be full"
    end
  end

  if seq == db.nextSeq then db.nextSeq = seq + 1 end
  local saved = copy(project)
  saved.name, saved.body, saved.seq = name, body, seq
  db.projects[name] = saved
  if saved.kind == "onebutton" then setUpButton(saved) end
  changed()
  return true
end

-- Forgets a saved macro. The game macro goes too, unless it was changed by hand.
function Macros.Delete(name)
  if InCombatLockdown() then return nil, "Cannot change macros in combat" end
  local db = database()
  local stored = db.projects[name]
  if not stored then return nil, "That macro is not saved in SpellLoom" end
  local index = GetMacroIndexByName(name) or 0
  if index > 0 then
    local _, _, current = GetMacroInfo(index)
    if trimmed(current) == trimmed(stored.body) then DeleteMacro(index) end
  end
  db.projects[name] = nil
  changed()
  return true
end

local function eachOneButton(fn)
  for _, project in pairs(database().projects) do
    if project.kind == "onebutton" then fn(project) end
  end
end

-- Macros saved under the old name click a button that no longer exists. Only a
-- macro that is still as we saved it gets rewritten.
local function upgrade(project)
  local body = (project.body or ""):gsub(OLD_PREFIX, PREFIX)
  if body == project.body then return end
  local index = GetMacroIndexByName(project.name) or 0
  if index == 0 then return end -- not loaded yet, or gone: try again next time
  local _, _, current = GetMacroInfo(index)
  if trimmed(current) == trimmed(project.body) and pcall(EditMacro, index, project.name, ICON, body) then
    project.body = body
  end
end

local restorePending = false

function Macros.Restore()
  if InCombatLockdown() then
    restorePending = true
    return
  end
  restorePending = false
  eachOneButton(upgrade)
  eachOneButton(setUpButton)
  changed()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" or restorePending then
    Macros.Restore()
  else
    -- Combat just ended: start sequences again from the top, unless told not to.
    eachOneButton(function(project)
      local button = Macros.buttons[project.seq]
      local keep = project.opts and project.opts.keepPlace
      if button and not keep then button:SetAttribute("step", 1) end
    end)
    changed()
  end
end)
