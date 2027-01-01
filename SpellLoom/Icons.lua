-- Draws the next spell's icon over action bar buttons that hold a one-button
-- macro. The macro cannot be edited in combat, but a texture can change.
local _, ns = ...

local Icons = {}
ns.Icons = Icons

local BARS = {
  "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
  "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button",
}
local overlays = {}

local function nextIcon(slot)
  if not slot or GetActionInfo(slot) ~= "macro" then return nil end
  local name = GetActionText(slot)
  local project = name and ns.Macros.Database().projects[name]
  if not project or project.kind ~= "onebutton" then return nil end
  local button = ns.Macros.buttons[project.seq]
  local spell = button and project.spells[button:GetAttribute("step")]
  return spell and spell.icon
end

local function draw(button, icon)
  local overlay = overlays[button]
  if not icon then
    if overlay then overlay:Hide() end
    return
  end
  if not overlay then
    -- Above the button's own icon, below its key text and cooldown swipe.
    overlay = button:CreateTexture(nil, "ARTWORK", nil, 1)
    overlay:SetAllPoints(button.icon)
    if button.IconMask then overlay:AddMaskTexture(button.IconMask) end
    overlays[button] = overlay
  end
  overlay:SetTexture(icon)
  overlay:Show()
end

function Icons.Refresh()
  for _, prefix in ipairs(BARS) do
    for i = 1, 12 do
      local button = _G[prefix .. i]
      if button then draw(button, nextIcon(button.action)) end
    end
  end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
    "UPDATE_BONUS_ACTIONBAR", "UPDATE_MACROS" }) do
  events:RegisterEvent(event)
end
-- Wait a frame so the game has finished updating the buttons.
events:SetScript("OnEvent", function() C_Timer.After(0, Icons.Refresh) end)
