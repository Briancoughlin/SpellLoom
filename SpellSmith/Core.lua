-- Macro text and draft-list logic. No game API calls here.
local _, ns = ...

local Core = {}
ns.Core = Core

Core.MAX_BODY = 255
Core.MAX_NAME = 16
Core.MAX_SPELLS = 16

function Core.ValidateName(name)
  local trimmed = tostring(name or ""):match("^%s*(.-)%s*$")
  if trimmed == "" then return nil, "Give the macro a name" end
  if #trimmed > Core.MAX_NAME then
    return nil, "Name is " .. #trimmed .. " characters; the limit is " .. Core.MAX_NAME
  end
  return trimmed
end

function Core.Steps(spells)
  local steps = {}
  for i, spell in ipairs(spells) do steps[i] = spell.name end
  return steps
end

local function simpleLine(spell, opts)
  local conditions = ""
  if opts.shiftSelf then conditions = conditions .. "[mod:shift,@player]" end
  if opts.mouseover then conditions = conditions .. "[@mouseover,exists,nodead]" end
  if opts.selfCast then
    conditions = conditions .. "[@player]"
  elseif conditions ~= "" then
    conditions = conditions .. "[]"
  end
  if conditions ~= "" then conditions = conditions .. " " end
  return "/cast " .. conditions .. spell.name
end

local builders = {}

function builders.simple(spells, opts)
  if #spells > 1 then return nil, "Simple takes one spell" end
  return "#showtooltip " .. spells[1].name .. "\n" .. simpleLine(spells[1], opts)
end

function builders.priority(spells)
  local lines = { "#showtooltip" }
  for _, spell in ipairs(spells) do lines[#lines + 1] = "/cast " .. spell.name end
  return table.concat(lines, "\n")
end

function builders.sequence(spells, opts)
  for _, spell in ipairs(spells) do
    if spell.name:find("[,;]") then
      return nil, spell.name .. ": a comma or semicolon cannot go in a sequence"
    end
  end
  local reset = opts.keepPlace and "target" or "combat/target"
  return "#showtooltip\n/castsequence reset=" .. reset .. " " .. table.concat(Core.Steps(spells), ", ")
end

function builders.onebutton(spells, _, buttonName)
  return "#showtooltip " .. spells[1].name .. "\n/click " .. buttonName
end

function Core.Build(kind, spells, opts, buttonName)
  local builder = builders[kind]
  if not builder then return nil, "Unknown macro type" end
  if #spells == 0 then return nil, "Add a spell first" end
  if #spells > Core.MAX_SPELLS then return nil, "At most " .. Core.MAX_SPELLS .. " spells" end
  local body, err = builder(spells, opts or {}, buttonName)
  if not body then return nil, err end
  if #body > Core.MAX_BODY then
    return nil, "Macro is " .. #body .. " characters; the limit is " .. Core.MAX_BODY
  end
  return body
end

local GLOBAL_COOLDOWN = 1.5

-- A cast-by-cast timeline: each DoT is cast again once its time is up, and
-- fillers fill the gaps. The cycle ends when the first round of DoTs has all
-- run out, because the sequence then starts over.
-- dots and fillers are spells with castTime (seconds); dots also have duration.
function Core.PlanDots(dots, fillers)
  if #dots == 0 then return nil, "Add at least one DoT" end
  if #fillers == 0 then return nil, "Add a filler spell" end
  for _, dot in ipairs(dots) do
    if not dot.duration or dot.duration <= 0 then
      return nil, dot.name .. ": enter how many seconds it lasts"
    end
  end

  local plan, expires = {}, {}
  local now, finish, nextFiller = 0, 0, 1
  repeat
    local due
    for i = 1, #dots do
      if not expires[i] or now >= expires[i] then
        due = i
        break
      end
    end
    local spell = due and dots[due] or fillers[nextFiller]
    if due then
      local first = not expires[due]
      expires[due] = now + (spell.castTime or 0) + spell.duration
      if first then finish = math.max(finish, expires[due]) end
    else
      nextFiller = nextFiller % #fillers + 1
    end
    if #plan == Core.MAX_SPELLS then
      return nil, "That needs more than " .. Core.MAX_SPELLS .. " casts. Use fewer or shorter DoTs"
    end
    Core.Add(plan, spell)
    now = now + math.max(spell.castTime or 0, GLOBAL_COOLDOWN)
    local waiting = false
    for i = 1, #dots do waiting = waiting or not expires[i] end
  until not waiting and now >= finish
  return plan
end

function Core.Add(list, spell)
  if #list >= Core.MAX_SPELLS then return false end
  list[#list + 1] = { id = spell.id, name = spell.name, icon = spell.icon }
  return true
end

function Core.Remove(list, i)
  if list[i] then table.remove(list, i) end
end

function Core.Move(list, i, delta)
  local j = i + delta
  if list[i] and list[j] then list[i], list[j] = list[j], list[i] end
end
