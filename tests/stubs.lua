-- Fakes for the few game APIs the addon uses. Reset() runs before every test.
Enum = {
  SpellBookSpellBank = { Player = 0 },
  SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 4 },
}

local function spellbook(book)
  return {
    GetNumSpellBookSkillLines = function() return #book.lines end,
    GetSpellBookSkillLineInfo = function(i) return book.lines[i] end,
    GetSpellBookItemInfo = function(slot) return book.items[slot] end,
  }
end

function SetSpellBook(lines, items)
  C_SpellBook = spellbook({ lines = lines, items = items })
end

-- Game state the tests can inspect or change.
Game = {}

function InCombatLockdown() return Game.combat end

function GetMacroIndexByName(name)
  for i, macro in ipairs(Game.macros) do
    if macro.name == name then return i end
  end
  return 0
end

function GetMacroInfo(i)
  local macro = Game.macros[i]
  if macro then return macro.name, macro.icon, macro.body end
end

function CreateMacro(name, icon, body, perChar)
  Game.calls[#Game.calls + 1] = "create"
  if Game.createFails == "error" then error("no free slots") end
  if Game.createFails == "nil" then return nil end
  Game.macros[#Game.macros + 1] = { name = name, icon = icon, body = body, perChar = perChar }
  return #Game.macros
end

function EditMacro(i, name, icon, body)
  Game.calls[#Game.calls + 1] = "edit"
  local macro = Game.macros[i]
  macro.name, macro.icon, macro.body = name, icon, body
  return i
end

function DeleteMacro(i)
  Game.calls[#Game.calls + 1] = "delete"
  table.remove(Game.macros, i)
end

-- Action bar: Game.actions[slot] = macro name.
function GetActionInfo(slot)
  if Game.actions[slot] then return "macro" end
end
function GetActionText(slot) return Game.actions[slot] end

C_Timer = { After = function(_, fn) fn() end }

-- A default action bar button that records what is drawn over it.
function ActionBarButton(name, slot)
  local texture = { shown = false }
  function texture:SetAllPoints() end
  function texture:AddMaskTexture() end
  function texture:SetTexture(t) self.file = t end
  function texture:Show() self.shown = true end
  function texture:Hide() self.shown = false end
  _G[name] = { action = slot, icon = {}, overlay = texture, CreateTexture = function() return texture end }
  return _G[name]
end

local Frame = {}
Frame.__index = Frame
function Frame:SetAttribute(k, v) self.attributes[k] = v end
function Frame:GetAttribute(k) return self.attributes[k] end
function Frame:RegisterForClicks(...) self.clicks = { ... } end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:SetScript(script, fn) self.scripts[script] = fn end
function Frame:HookScript(script, fn) self.hooks[script] = fn end

function CreateFrame(_, name, _, template)
  local frame = setmetatable({ attributes = {}, events = {}, scripts = {}, hooks = {}, template = template }, Frame)
  if name then Game.frames[name] = frame end
  Game.created[#Game.created + 1] = frame
  return frame
end

function SecureHandlerWrapScript(frame, script, _, body)
  assert(script == "OnClick" and not frame.wrapped, "wrapped twice")
  frame.wrapped = assert(loadstring("local self = ...\n" .. body))
end

-- What the secure button does on a click: run the wrapped snippet, then cast.
function Click(name)
  local frame = Game.frames[name]
  frame.wrapped(frame)
  local cast = frame.attributes.spell
  if frame.hooks.PostClick then frame.hooks.PostClick(frame) end
  return cast
end

function Fire(event)
  for _, frame in ipairs(Game.created) do
    if frame.events[event] then frame.scripts.OnEvent(frame, event) end
  end
end

UIParent = {}

function Reset()
  C_SpellBook = nil
  SpellSmithDB = nil
  Game.combat, Game.createFails = false, nil
  Game.macros, Game.calls, Game.actions = {}, {}, {}
  ActionButton1 = nil
  -- Frames made while the addon loaded stay registered between tests.
  Game.frames = Game.frames or {}
  Game.created = Game.created or {}
  if NS.Macros then NS.Macros.buttons = {} end
end
Game.frames, Game.created, Game.macros, Game.calls, Game.combat = {}, {}, {}, {}, false
Game.actions = {}
