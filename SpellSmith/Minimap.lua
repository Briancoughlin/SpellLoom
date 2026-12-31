-- The minimap button: click to open, drag to move around the minimap.
local _, ns = ...

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local DEFAULT_ANGLE = 200

function MinimapButton.Offset(angle, radius)
  local radians = math.rad(angle)
  return math.cos(radians) * radius, math.sin(radians) * radius
end

function MinimapButton.Angle(dx, dy)
  return math.deg(math.atan2(dy, dx)) % 360
end

local button

local function place()
  local x, y = MinimapButton.Offset(ns.Macros.Database().minimapAngle or DEFAULT_ANGLE, Minimap:GetWidth() / 2 + 8)
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function follow()
  local x, y = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  local cx, cy = Minimap:GetCenter()
  ns.Macros.Database().minimapAngle = MinimapButton.Angle(x / scale - cx, y / scale - cy)
  place()
end

local function texture(layer, file, size, point, x, y)
  local t = button:CreateTexture(nil, layer)
  t:SetTexture(file)
  t:SetSize(size, size)
  t:SetPoint(point, x or 0, y or 0)
  return t
end

local function create()
  if button or not Minimap then return end
  button = CreateFrame("Button", "SpellSmithMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  texture("BACKGROUND", "Interface\\Minimap\\UI-Minimap-Background", 20, "CENTER")
  texture("ARTWORK", "Interface\\Icons\\INV_Misc_Book_09", 19, "CENTER")
  texture("OVERLAY", "Interface\\Minimap\\MiniMap-TrackingBorder", 53, "TOPLEFT")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetScript("OnClick", function() ns.UI.Toggle() end)
  button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", follow) end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("SpellSmith")
    GameTooltip:AddLine("Click to open. Drag to move.", 1, 1, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", create)
