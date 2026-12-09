local addonName, ns = ...
if ns.launcherFrame then return end
local events=CreateFrame('Frame')
ns.launcherFrame=events
local function initialize()
  if not ns.Core or not ns.Core.initialized or not LibStub then return end
  local broker=LibStub:GetLibrary('LibDataBroker-1.1',true)
  local icons=LibStub:GetLibrary('LibDBIcon-1.0',true)
  if not broker or not icons then return end
  local attributes={type='launcher',label='BetterBank',icon='Interface\\Icons\\INV_Misc_Bag_10_Blue',
    OnClick=function(_,button)if button=='LeftButton'then ns.Core.Toggle()end end,
    OnTooltipShow=function(tooltip)
      tooltip:AddLine('BetterBank',.26,.74,.78)
      tooltip:AddLine('Left-click: view this character\'s cached bank',.8,.9,.84)
    end}
  local object=broker:GetDataObjectByName('BankInfo')
  if object then for key,value in pairs(attributes)do object[key]=value end
  else object=broker:NewDataObject('BankInfo',attributes)end
  if not icons:IsRegistered('BankInfo')then icons:Register('BankInfo',object,ns.Core.db.minimap)end
  events:UnregisterAllEvents()
end
events:RegisterEvent('ADDON_LOADED');events:RegisterEvent('PLAYER_LOGIN')
events:SetScript('OnEvent',function(_,event,name)
  if event=='PLAYER_LOGIN'or name==addonName then initialize()end
end)
-- BetterBank owns this optional button; BetterBags' windows and settings are read-only.
-- Its public design/draw messages cover late creation and Classic/Next replacement.
local bagEvents = CreateFrame('Frame')
local bagButton, bagAnchor, bagParent, glyph, normalColor, hoverColor, messageBus
local hovered = false
local watched = setmetatable({}, {__mode = 'k'})
local refreshBagButton
local receiver = {}
local messages = {'bags/DesignChanged', 'bags/Draw/Backpack/Done', 'bags/Draw/Backpack/Loaded'}
local function library(name)
  if not LibStub or type(LibStub.GetLibrary) ~= 'function' then return end
  local ok, value = pcall(LibStub.GetLibrary, LibStub, name, true)
  if ok then return value end
end
local function currentBackpack()
  local ace = library('AceAddon-3.0')
  if not ace or type(ace.GetAddon) ~= 'function' then return end
  local ok, addon = pcall(ace.GetAddon, ace, 'BetterBags', true)
  if not ok or type(addon) ~= 'table' or type(addon.Bags) ~= 'table' then return end
  local bag = addon.Bags.Backpack
  local frame = type(bag) == 'table' and bag.frame
  if (type(frame) == 'table' or type(frame) == 'userdata')
    and type(frame.IsVisible) == 'function' then return frame, bag, addon end
end
local function finite(n)
  return type(n) == 'number' and n == n and n > -math.huge and n < math.huge
end
local function module(addon, name)
  if type(addon.GetModule) ~= 'function' then return end
  local ok, value = pcall(addon.GetModule, addon, name, true)
  if ok and type(value) == 'table' then return value end
end
local function color(style, value)
  if type(value) == 'string' then value = type(style.Color) == 'table' and style.Color[value] end
  if type(value) ~= 'table' then return end
  local out = {value[1], value[2], value[3], value[4] or 1}
  for i = 1, 4 do if not finite(out[i]) or out[i] < 0 or out[i] > 1 then return end end
  return out
end
-- Read only initialized NextBag/NextStyle fields; these are source-audited internals, not a public UI API.
local function headerLayout(frame, bag, addon)
  if type(bag.headerButtons) ~= 'table' then
    -- Classic/theme-unavailable fallback: outside the frame, never over its title or controls.
    local scale, left = frame:GetEffectiveScale(), frame:GetLeft()
    if not finite(scale) or scale <= 0 or not finite(left) then return end
    local side = left >= 24 and 'LEFT' or 'RIGHT'
    if side == 'RIGHT' then
      local right, screen = frame:GetRight(), UIParent:GetWidth() * UIParent:GetEffectiveScale()
      if not finite(right) or not finite(screen) or (right + 24) * scale > screen then return end
    end
    return frame, 20, 20, 4, 16, {.3,.75,.9,1}, {.7,1,1,1}, side
  end
  local style, pixel = module(addon, 'NextStyle'), module(addon, 'NextPixel')
  local B = style and style.Theme and style.Theme.Header and style.Theme.Header.Buttons
  if type(B) ~= 'table' or B.Rail or not pixel or type(pixel.Snap) ~= 'function' then return end
  local normal, hover = color(style, B.Color), color(style, B.HoverColor)
  if not normal or not hover or not finite(style.HEADER_BUTTON_GAP) or style.HEADER_BUTTON_GAP < 0 then return end
  local anchor, leftmost
  for _, button in ipairs(bag.headerButtons) do
    if type(button.IsShown) == 'function' and button:IsShown() and not (B.Pinned and B.Pinned[button.key]) then
      local left = button:GetLeft()
      local w, h = button:GetSize()
      if finite(left) and finite(w) and finite(h) and w > 0 and h > 0 and w <= 128 and h <= 128
        and (not leftmost or left < leftmost) then anchor, leftmost = button, left end
    end
  end
  if not anchor then return end
  local w, h = anchor:GetSize()
  local gap = pixel:Snap(anchor, style.HEADER_BUTTON_GAP)
  local iconW, iconH
  if anchor.icon and type(anchor.icon.GetSize) == 'function' then iconW, iconH = anchor.icon:GetSize() end
  local size = finite(iconH) and iconH > 0 and iconH or math.min(w, h) * (B.Scale or 1)
  if not finite(gap) or gap < 0 or gap > 128 or not finite(size) or size < 1 or size > 128 then return end
  return anchor, w, h, gap, size, normal, hover
end
local function hideBagTooltip()
  if bagButton and GameTooltip and GameTooltip:IsOwned(bagButton) then GameTooltip:Hide() end
end
local function currentButton(self)
  return self == bagButton and bagAnchor and currentBackpack() == bagAnchor
    and self:GetParent() == bagParent and self:IsVisible()
    and (bagParent == bagAnchor or bagParent:GetParent() == bagAnchor)
end
local function paint(hover)
  if glyph and normalColor then glyph:SetTextColor(unpack(hover and hoverColor or normalColor)) end
end
local function watch(frame, owner)
  if watched[frame] or type(frame.HookScript) ~= 'function' then return end
  watched[frame] = true
  local changed = function()
    if bagAnchor == owner and currentBackpack() == owner then refreshBagButton() end
  end
  -- Once per observed frame; no callback replacement, method hooks or polling.
  frame:HookScript('OnShow', changed)
  frame:HookScript('OnHide', changed)
  frame:HookScript('OnSizeChanged', changed)
end
refreshBagButton = function()
  local frame, bag, addon = currentBackpack()
  local ok, parent, w, h, gap, size, normal, hover, fallback
  if frame then ok, parent, w, h, gap, size, normal, hover, fallback = pcall(headerLayout, frame, bag, addon) end
  if not ok or not parent then
    hideBagTooltip()
    if not frame then bagAnchor, bagParent = nil, nil end
    if bagButton then bagButton:Hide() end
    return
  end
  if not bagButton then
    bagButton = CreateFrame('Button', nil, frame)
    glyph = bagButton:CreateFontString(nil, 'ARTWORK')
    glyph:SetPoint('CENTER', bagButton, 'CENTER', 0, 0)
    glyph:SetShadowOffset(0, 0)
    bagButton:RegisterForClicks('LeftButtonUp')
    bagButton:SetScript('OnClick', function(self, button)
      if button == 'LeftButton' and currentButton(self)
        and ns.Core and type(ns.Core.Toggle) == 'function' then ns.Core.Toggle() end
    end)
    bagButton:SetScript('OnEnter', function(self)
      if not currentButton(self) then hideBagTooltip(); return end
      hovered = true
      paint(true)
      if not GameTooltip then return end
      GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
      GameTooltip:AddLine('BetterBank', .26, .74, .78)
      GameTooltip:AddLine("Open this character's cached bank", .8, .9, .84)
      GameTooltip:Show()
    end)
    bagButton:SetScript('OnLeave', function() hovered = false; hideBagTooltip(); paint(false) end)
    bagButton:SetScript('OnHide', function() hovered = false; hideBagTooltip(); paint(false) end)
  end
  if bagAnchor ~= frame or bagParent ~= parent then
    hideBagTooltip()
    bagButton:Hide()
    bagAnchor, bagParent = frame, parent
    bagButton:SetParent(parent)
  end
  -- Use an initialized client font (normally Arial numerals) before ever assigning '$'.
  local font = NumberFontNormal or GameFontNormal
  local valid, path
  if font and type(font.GetFont) == 'function' then valid, path = pcall(font.GetFont, font) end
  if not valid or type(path) ~= 'string' or path == '' then hideBagTooltip(); bagButton:Hide(); return end
  local set, accepted = pcall(glyph.SetFont, glyph, path, size, '')
  local assigned = glyph:GetFont()
  local level = parent:GetFrameLevel()
  if not set or accepted == false or not assigned or not finite(level) or level < 0 then hideBagTooltip(); bagButton:Hide(); return end
  glyph:SetText('$')
  normalColor, hoverColor = normal, hover
  paint(hovered)
  bagButton:SetSize(w, h)
  bagButton:SetFrameLevel(level + 1)
  bagButton:ClearAllPoints()
  if fallback then
    bagButton:SetPoint(fallback == 'LEFT' and 'RIGHT' or 'LEFT', frame,
      fallback == 'LEFT' and 'TOPLEFT' or 'TOPRIGHT', fallback == 'LEFT' and -gap or gap, -h / 2)
  else
    bagButton:SetPoint('RIGHT', parent, 'LEFT', -gap, 0)
  end
  watch(frame, frame)
  if type(bag.headerButtons) == 'table' then for _, button in ipairs(bag.headerButtons) do watch(button, frame) end end
  bagButton:Show()
end
local function observeBags()
  local bus = library('AceEvent-3.0')
  if bus and type(bus.RegisterMessage) == 'function' and type(bus.UnregisterAllMessages) == 'function'
    and bus ~= messageBus then
    if messageBus then messageBus.UnregisterAllMessages(receiver) end
    messageBus = bus
    -- Public receiver API, not Embed: no native embed registry retains this owner.
    for _, message in ipairs(messages) do bus.RegisterMessage(receiver, message, refreshBagButton) end
  end
  refreshBagButton()
end
-- Independent of the existing minimap launcher's one-time event teardown.
bagEvents:RegisterEvent('ADDON_LOADED')
bagEvents:RegisterEvent('PLAYER_LOGIN')
bagEvents:SetScript('OnEvent', observeBags)
observeBags()
