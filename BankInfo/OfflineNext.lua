local _, ns = ...
--[[
MIT License

Copyright (c) 2023 Antonio Lobato

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

]]
-- Owned passive Next presentation, adapted from BetterBags 0.9.5 (MIT).
-- Copyright 2023 Antonio Lobato; complete notice: OfflineLayout.lua.
-- No native constructors, widget registrations, bank events, or shared state.
local Next = {}
ns.OfflineNext = Next


-- Only bank presentation blocks consumed here are marked covered. Settings-only
-- Controls remain data for the explicit native Settings route, not copied widgets.
function Next.Unsupported(skin)
  local paths = {}
  local function pending(path, value)
    if value ~= nil and value ~= false then paths[#paths+1] = path end
  end
  local nextStyle = skin.next
  local panelKeys = {Fill=true,Feather=true,Wash=true,Washes=true,Edge=true,DropGlow=true,
    DockMargin=true,Frame=true,Ornaments=true,Corners=true,Glass=true,Rain=true,Snow=true,Threads=true,Bats=true,Glitch=true,Shatter=true,Smoke=true,Beam=true,Paper=true,Sheen=true}
  for key,value in pairs(nextStyle.panel)do
    if not panelKeys[key]then pending('style.next.panel.'..key,value)end
  end

  local known = {
    header={Title=true,TitleGlow=true,ItemDrop=true,Ribbon=true,Spark=true,Cloud=true,Buttons=true},
    search={Fill=true,FocusFill=true,Edge=true,Icon=true,HelpFont=true,TextFont=true,Template=true,
      Inset=true,Inner=true,HelpColor=true},
    tabs={Fill=true,SelectedFill=true,Fade=true,Font=true,SelectedFont=true,Edge=true,SelectedEdge=true,
      Glow=true,Indicator=true,Accents=true,Highlight=true,SelectedHighlight=true},
    sections={Title=true,CountGap=true,LineGap=true,TitleFont=true,RecentFont=true,FreeFont=true,
      CountFont=true,Header=true,Line=true,Highlight=true,Compact=true},
    footer={Line=true,Font=true,EmptyFont=true,MoneyFont=true,CoinFont=true},
    small={Grip=true,MinTitle=true,Height=true,Ribbon=true,SparkSpread=true,Slide=true,Margin=true,
      SnapReach=true,SnapRise=true,MinGap=true},
  }
  for block, fields in pairs(known)do
    for key,value in pairs(nextStyle[block])do
      if not fields[key]then pending('style.next.'..block..'.'..key,value)end
    end
  end

  local glass = nextStyle.panel.Glass
  if glass then
    for key,value in pairs(glass)do
      if key~='Tint' and key~='Grain' and key~='Reflections' and key~='Rim' and key~='Lamp' and key~='Rain' and key~='Lightning' then
        pending('style.next.panel.Glass.'..key,value)
      end
    end

  end
  -- Motion, item paint, grips and finite scrollbar fades have their own
  -- source-backed consumers. Unknown fields above still report exact paths;
  -- metadata/history and viewport exceptions remain independent notices.
  table.sort(paths)
  return paths
end

function Next.Create(view, contract)
  local primitives = ns.OfflineNextPrimitives.Create(contract)
  local style, pixel = primitives.style, primitives.pixel
  local controls, nextFrameArt = primitives.controls, primitives.frameArt
  local nextMenuButton, nextOrnaments = primitives.menu, primitives.ornaments
  local tween = view.motion.tween
  tween.Stepping=function()return style.StopMotion end
  local FOOTER_LINE, ROW_SHORT = 4, 2
  local PANEL_LEVEL, OVERLAY_LEVEL = 500, 20
  local SCROLL_OPTIONS = {Symmetric = true}
  local scrollbox = {GutterWidthFor = function() return 28 end}
  local database = {}
  function database:GetNextBagScale() return view.contract.settings.next.bagScale end
  function database:GetNextAutosize() return view.contract.settings.next.autosize end
  function database:GetNextSmallSize()
    local size = view.prefs.offline.size
    return size and size.width, size and size.height
  end
  local function isSecret(value)
    return type(issecretvalue) == 'function' and issecretvalue(value)
  end
  local PIN_CORNERS = {TOPINNER='TOPLEFT', TOPOUTER='TOPRIGHT', BOTTOMINNER='BOTTOMLEFT', BOTTOMOUTER='BOTTOMRIGHT'}
  local MIRRORED_CORNERS = {TOPLEFT='TOPRIGHT', TOPRIGHT='TOPLEFT', BOTTOMLEFT='BOTTOMRIGHT', BOTTOMRIGHT='BOTTOMLEFT'}
  local CORNER_MASKS = {}
  for _, corner in ipairs({'TOPLEFT','TOPRIGHT','BOTTOMLEFT','BOTTOMRIGHT'}) do
    CORNER_MASKS[corner] = 'Interface\\AddOns\\BetterBags\\textures\\next\\corner_' .. corner:lower() .. '.png'
  end
  local CORNER_ORDER = {'TOPINNER','BOTTOMINNER','TOPOUTER','BOTTOMOUTER'}
  local function pinnedOf(button)
    local pinned = style.Theme.Header.Buttons.Pinned
    return pinned and pinned[button.key]
  end
  local panelProto = {MAX_CORNERS=3}


local function drawIconArt(icon, art)
  icon:SetTexCoord(0, 1, 0, 1)
  if art.Atlas then
    icon:SetAtlas(art.Atlas)
  else
    icon:SetTexture(style:TexturePath(art.Texture), nil, nil, "TRILINEAR")
    if art.TexCoords then
      icon:SetTexCoord(unpack(art.TexCoords))
    end
  end
end



function panelProto:paintEdges(strength)
  local E = style.Theme.Panel.Edge
  if not E then
    return
  end
  local r, g, b, a = style:RGBA(E.Color, E.Alpha)
  for _, edge in ipairs(self.edges) do
    edge:SetVertexColor(r, g, b, a * strength)
  end
  controls:ColorOutlines(self.edgeOutlines, strength)
end

function panelProto:EdgeAlphaFor(small)
  local E = style.Theme.Panel.Edge
  return (E and (small or E.Full)) and 1 or 0
end

function panelProto:paintFeathers(inner, outer)
  local F = style.Theme.Panel.Feather
  local color = F and F.Color or "Body"
  local _, _, _, a = style:RGBA(color)
  if not F then
    a = 0
  end
  local function paint(texture, strength, solidOnLeft)
    local solid, clear = style:CreateColor(color, a * strength), style:CreateColor(color, 0)
    if solidOnLeft then
      texture:SetGradient("HORIZONTAL", solid, clear)
    else
      texture:SetGradient("HORIZONTAL", clear, solid)
    end
  end
  local left = self.side == "LEFT"
  paint(self.feather, inner, left)
  paint(self.outerFeather, outer, not left)
end

function panelProto:shapeCorners()
  local C = style.Theme.Panel.Corners
  local small = self:IsSmall()
  local mirrored = self.side == "LEFT"
  self.cornerMasks = self.cornerMasks or {}
  local parts = { self.fill, self.wash, self.dropGlow, self.rail }
  for _, edge in ipairs(self.edges) do
    table.insert(parts, edge)
  end
  for _, ring in ipairs(self.edgeOutlines.rings) do
    for _, side in ipairs({ "Top", "Bottom", "Left", "Right" }) do
      table.insert(parts, ring[side])
    end
  end
  local rounded, count = {}, 0
  for _, side in ipairs(CORNER_ORDER) do
    local radius = small and C and C[side] or 0
    if radius > 0 and count < self.MAX_CORNERS then
      rounded[side] = radius
      count = count + 1
    end
  end
  for side, mask in pairs(self.cornerMasks) do
    if rounded[side] == nil and mask.applied then
      for _, t in ipairs(parts) do
        t:RemoveMaskTexture(mask)
      end
      mask.applied = false
      mask:Hide()
    end
  end
  for _, side in ipairs(CORNER_ORDER) do
    local radius = rounded[side]
    if radius ~= nil then
      local mask = self.cornerMasks[side]
      if mask == nil then
        mask = self.frame:CreateMaskTexture()
        self.cornerMasks[side] = mask
      end
      local corner = nextOrnaments.CORNERS[side]
      if mirrored then
        corner = nextOrnaments.MIRRORED[corner]
      end
      mask:SetTexture(CORNER_MASKS[corner], "CLAMPTOWHITE", "CLAMPTOWHITE")
      mask:ClearAllPoints()
      mask:SetPoint(corner, self.body, corner, 0, 0)
      pixel:Size(mask, 2 * radius, 2 * radius)
      mask:Show()
      if not mask.applied then
        for _, t in ipairs(parts) do
          t:AddMaskTexture(mask)
        end
        mask.applied = true
      end
    end
  end
end

function panelProto:FillInsets()
  local frame = self.frame
  local F = style.Theme.Panel.Fill
  local inset = (F and F.Inset) or {}
  local inner, outer = pixel:Snap(frame, inset.Left or 0), pixel:Snap(frame, inset.Right or 0)
  local top, bottom = pixel:Snap(frame, inset.Top or 0), pixel:Snap(frame, inset.Bottom or 0)
  if self.side == "LEFT" then
    return outer, inner, top, bottom
  end
  return inner, outer, top, bottom
end

function panelProto:IsSmall()
  return self.size == "small"
end

function panelProto:PixelUnit()
  return pixel:UnitAt(UIParent:GetEffectiveScale() * self:Scale() * (pixel.fitMultiplier or 1))
end

function panelProto:Scale()
  if self:IsSmall() then
    return database:GetNextBagScale(self.kind) / 100
  end
  return 1
end

-- ContentRoom is the room a panel keeps beside its content across, in units: its padding, its side rail, and the
-- scroll box's room for its bar on both sides (the room the rend

function panelProto:ContentRoom()
  return 2 * style.PAD + style.RAIL + scrollbox:GutterWidthFor(SCROLL_OPTIONS)
end

function panelProto:ColumnsWidth(width)
  local room = self:ContentRoom()
  return self.content:RowWidth(self.content:PerRow(width - room)) + room
end

function panelProto:SnapWidth(width)
  local room=self:ContentRoom()
  local perRow=self.content:PerRow(width-room)
  local widest=self.content:Widest(width-room)
  if widest>0 then perRow=math.min(perRow,widest)end
  return self:FitWidth(self.content:RowWidth(perRow)+room)
end

function panelProto:StepWidth(width)
  local room = self:ContentRoom()
  local cells = self.content:PerRow(width - room)
  if self.content:RowWidth(cells) + room < width - 1e-6 then
    cells = cells + 1
  end
  return self.content:RowWidth(cells) + room
end

function panelProto:FitWidth(width)
  width = math.max(self:MinWidth(), width)
  local room = self:ContentRoom()
  local most = self.content:PerRow(UIParent:GetWidth() / self:Scale() - room)
  local cells = self.content:NameCells(width - room, most, ROW_SHORT * self:PixelUnit())
  if cells == nil or cells == self.content:PerRow(width - room) then
    return width
  end
  return self.content:RowWidth(cells) + room
end

function panelProto:FittedWidth()
  local w = database:GetNextSmallSize(self.kind)
  return math.min(UIParent:GetWidth() / self:Scale(), self:FitWidth(w or self:DefaultWidth()))
end

function panelProto:DefaultWidth()
  return self:ColumnsWidth(style.BODY_WIDTH)
end

function panelProto:SmallSize()
  local s, unit = self:Scale(), self:PixelUnit()
  local w = self:FittedWidth()
  -- In whole pixels at its scale, never past the screen.
  return math.min(pixel:FloorIn(unit, UIParent:GetWidth() / s), pixel:LengthIn(unit, w)), self:RestingHeight(), w
end

function panelProto:RestingHeight()
  local s, unit = self:Scale(), self:PixelUnit()
  local h
  if database:GetNextAutosize(self.kind) then
    h = self:FittedHeight()
  else
    local _, saved = database:GetNextSmallSize(self.kind)
    h = saved or math.floor(UIParent:GetHeight() * style.Small.Height)
  end
  return math.min(pixel:FloorIn(unit, UIParent:GetHeight() / s), pixel:LengthIn(unit, math.max(self:MinHeight(), h)))
end

-- FittedHeight is how tall a small panel is with Autosize Bags on (next-small-autosize.md; asked: "grows on the vertical (Y
-- axis) to hold all items + free space the user currently has"), in its own units: its header, what it shows as last laid out
-- (contentHeight, every section and Free Space), as much room as between its sections down to its footer's line (asked: the
-- room from the last section's item buttons "to the border to the currency/money section, is too small, make this a bit
-- wider"; the line sits FOOTER_LINE under the scroll area) and what is under its scroll area (ContentBottom), so nothing
-- scrolls; never shorter than its tab rail, which hangs beside it from under its header (asked: "always at least as tall as
-- tab rail"). Neither the room the rend

function panelProto:FittedHeight()
  local unit = self:PixelUnit()
  local top = math.max(style.CONTENT_TOP, pixel:SnapIn(unit, style.CONTENT_TOP))
  local below = math.max(0, style.SECTION_SPACING - FOOTER_LINE)
  local height = top + (self.contentHeight or 0) + below + self:ContentBottom()
  local rail = self.tabs.frame
  if rail:IsShown() then
    height = math.max(height, top + rail:GetHeight())
  end
  return pixel:CeilIn(unit, height)
end

function panelProto:SmallWidth()
  if self.sizing ~= nil or self.sizeGliding then
    return self.frame:GetWidth()
  end
  return self.smallWidth or style.BODY_WIDTH
end

function panelProto:SmallHeight()
  if self.sizing ~= nil or self.sizeGliding then
    return self.frame:GetHeight()
  end
  return self.smallHeight or math.floor(UIParent:GetHeight() * style.Small.Height)
end

function panelProto:shownButtons()
  local shown = 0
  for _, button in ipairs(self.headerButtons) do
    if button:IsShown() and pinnedOf(button) == nil then
      shown = shown + 1
    end
  end
  return shown
end

function panelProto:pinnedRoom()
  local room = 0
  for _, button in ipairs(self.headerButtons) do
    local pin = pinnedOf(button)
    if pin ~= nil and button:IsShown() and pin.Point:sub(1, 3) == "TOP" then
      local point, x = PIN_CORNERS[pin.Point], pin.X or 0
      if point == nil then
        point = pin.Point
      elseif self.side == "LEFT" then
        point, x = MIRRORED_CORNERS[point], -x
      end
      room = math.max(room, style.HEADER_BUTTON + (point:find("RIGHT") and -x or x))
    end
  end
  return room
end

function panelProto:RowInMenu()
  return type(style.Theme.Header.Buttons.Menu) == "table"
end

function panelProto:TitleStart()
  local inner = self.menuButton ~= nil and self.menuButton:Room() or 0
  if inner > 0 then
    return inner
  end
  return self:InnerPad() + style.TITLE_INSET
end

function panelProto:titleEnd()
  if self:RowInMenu() then
    local _, outer = self.menuButton:Room()
    local room = math.max(self:pinnedRoom(), outer)
    return room > 0 and room or style.PAD, 0
  end
  return self:headerRoom(), 12
end

function panelProto:headerButtonsWidth()
  if style.Theme.Header.Buttons.Rail then
    return 0
  end
  local shown = self:shownButtons()
  return shown * style.HEADER_BUTTON + math.max(0, shown - 1) * style.HEADER_BUTTON_GAP
end

function panelProto:headerRoom()
  local start = style.Theme.Header.Buttons.RowStart
  local row = self:headerButtonsWidth()
  if start ~= nil then
    return math.max(row > 0 and (start + row) or 0, self:pinnedRoom(), style.PAD)
  end
  return style.PAD + row + self:pinnedRoom()
end

function panelProto:RailGap()
  local rail = style.Theme.Header.Buttons.Rail
  return rail and rail.Gap or style.HEADER_BUTTON_GAP
end

function panelProto:InnerPad()
  return style.PAD + style.RAIL
end

function panelProto:SidePads()
  if self.side == "LEFT" then
    return style.PAD, self:InnerPad()
  end
  return self:InnerPad(), style.PAD
end

-- MinWidth is the narrowest a small panel goes (next.md §14g), on a grid step (StepWidth): room for its shown header
-- buttons and its whole title (titleWhole, and a pixel: its frame and the title's room each stand on the nearest whole
-- pixel, FitTitle), or Small.MinTitle of a title it may not measure (a secret, cut short past that, as ever); for its
-- footer's free slots (FooterWidth) and money; and for one column of its cells (an icon, or a card in the vend

function panelProto:MinWidth()
  local pads = style.PAD + self:InnerPad()
  local room, slack = self:titleEnd()
  local title = self.titleWhole ~= nil and self.titleWhole + self:PixelUnit() or style.Small.MinTitle
  local header = self:TitleStart() + room + slack + title
  local money = self.moneyFrame ~= nil and self.moneyFrame.frame:GetWidth() or 0
  local footer = pads + style.TITLE_INSET + self:FooterWidth() + 12 + money
  local column = pads + style.GUTTER + self.content:CellWidth()
  return self:StepWidth(math.max(header, footer, column))
end

function panelProto:FooterWidth()
  return self.freeText:GetStringWidth()
end

function panelProto:MinHeight()
  local height = style.CONTENT_TOP + self:ContentBottom() + style.SECTION_HEADER + self.content:CellHeight()
  local rail = style.Theme.Header.Buttons.Rail
  if rail then
    local shown = self:shownButtons()
    local column = shown * style.HEADER_BUTTON + math.max(0, shown - 1) * self:RailGap()
    height = math.max(height, rail.Top + column + style.PAD)
  end
  return height
end

-- ContentBottom is how far above the body's bottom the scroll area ends: the footer's height, and
-- whatever a kind puts between the two (the vend

function panelProto:ContentBottom()
  return style.FOOTER
end

function panelProto:BodyWidth()
  if self:IsSmall() then
    return self:SmallWidth()
  end
  return self.fullBodyWidth or style.BODY_WIDTH
end

function panelProto:BodyLeft()
  if self.side == "RIGHT" and not self:IsSmall() then
    return style.FEATHER
  end
  return 0
end

function panelProto:DockInsets()
  return pixel:Ceil(UIParent, self.dockTop), pixel:Ceil(UIParent, self.dockBottom)
end

function panelProto:RibbonBase()
  if self.sourceVersion=='0.9.7' then return 0 end -- retired source family
  return self:IsSmall() and style.Small.Ribbon or style.RIBBON_LENGTH
end

function panelProto:paintWash(c)
  self.washColor = { c[1], c[2], c[3], c[4] }
  self.wash:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], 0), CreateColor(c[1], c[2], c[3], c[4]))
end

function panelProto:WashColor(key)
  local washes = style.Theme.Panel.Washes
  return { style:RGBA(washes[key] or key) }
end

function panelProto:SetHeaderIcon(button, iconKey)
  local spec = style.Theme.Header.Buttons.Icons[iconKey]
  if spec == nil then
    error("the Next theme has no icon for " .. iconKey)
  end
  button.iconKey = iconKey
  button.glyph = spec.Glyph ~= false
  local icon = button.icon
  local size = style.HEADER_BUTTON * style.Theme.Header.Buttons.Scale * (spec.Scale or 1)
  -- In the middle of its button by whole pixels (docs/next-pixel-perfect.md).
  local buttonSize = pixel:Length(button, style.HEADER_BUTTON)
  icon:ClearAllPoints()
  pixel:Center(icon, button, buttonSize, buttonSize, size, size)
  local highlight = button.highlight
  highlight:ClearAllPoints()
  pixel:Center(highlight, button, buttonSize, buttonSize, size, size)
  if spec.Highlight then
    drawIconArt(highlight, spec.Highlight)
    highlight:SetBlendMode(spec.Highlight.BlendMode or "BLEND")
  end
  self:PaintHeaderIcon(button)
end

function panelProto:PaintHeaderIcon(button)
  local B = style.Theme.Header.Buttons
  local own = B.Icons[button.iconKey]
  local enabled = button:IsEnabled()
  local color
  if button.hover and enabled then
    color = own.HoverColor or (button.glyph and B.HoverColor or B.ArtHoverColor)
  else
    color = own.Color or (button.glyph and B.Color or B.ArtColor)
  end
  local r, g, b, a = style:RGBA(color)
  local art = own
  if not enabled and own.Disabled then
    art = own.Disabled
  elseif enabled and button.pressed and own.Pushed then
    art = own.Pushed
  end
  local drawnDisabled = art == own.Disabled
  if not enabled and not drawnDisabled then
    a = a * B.DisabledAlpha
  end
  local icon = button.icon
  drawIconArt(icon, art)
  icon:SetDesaturated(not enabled and not button.glyph and not drawnDisabled)
  icon:SetVertexColor(r, g, b, a)
  local H = own.Highlight
  button.highlight:SetShown(H ~= nil and button.hover and enabled)
  if H ~= nil then
    button.highlight:SetVertexColor(1, 1, 1, H.Alpha or 1)
  end
  -- Its backdrop (Backdrop, false in Default; its icon's own Backdrop wins, false for none), the edge lit under the
  -- pointer while enabled, as ElvUI lights its buttons.
  local F = own.Backdrop
  if F == nil then
    F = B.Backdrop
  end
  controls:Paint(button.fill, F and F.Fill or false)
  controls:PaintEdge(button.edge, F and ((button.hover and enabled and F.HoverEdge) or F.Edge) or false)
end

function panelProto:SetHeaderButtonEnabled(button, enabled)
  button:SetEnabled(enabled and true or false)
  self:PaintHeaderIcon(button)
end

function panelProto:TitleJoin()
  local edge = self:TitleStart()
  if self.side == "LEFT" then
    return "RIGHT", edge, -1
  end
  return "LEFT", -edge, 1
end

-- CloudSpan is how far the title's cloud reaches across, from the ribbon's end

function panelProto:CloudSpan()
  local width = self.title:GetStringWidth()
  -- Secret while the title shows a secret (a vendor's name in an instance): addon code may not do
  -- arithmetic on it. Clients without secrets have no issecretvalue.
  local C = style.Cloud
  if isSecret(width) then
    width = C and C.SecretTitleWidth or 0
  end
  return width + self:TitleStart() + (C and C.Pad or 0)
end

function panelProto:LayoutCloud()
  local C = style.Cloud
  if not C then
    return
  end
  local _, joinX, inward = self:TitleJoin()
  local span = self:CloudSpan()
  for i, puff in ipairs(self.cloud.puffs) do
    local spec = C.Puffs[i]
    puff.base = {
      x = joinX + inward * spec.F * span,
      y = spec.Y,
      w = spec.W or span * spec.Wide,
      h = spec.H,
      a = spec.A,
    }
    puff.texture:SetSize(puff.base.w, puff.base.h)
  end
  self:applyCloud()
end

function panelProto:applyCloud()
  local C, cloud = style.Cloud, self.cloud
  if not C then
    return
  end
  local point = self:TitleJoin()
  local current=self.sourceVersion=='0.9.7'
  local swell=current and 1 or (1+C.Swell*cloud.swell)
  for _, puff in ipairs(cloud.puffs) do
    local breath = 2 * math.pi * cloud.time / puff.period + puff.phase
    local base = puff.base
    puff.texture:SetPoint("CENTER", self.title, point, base.x, base.y + C.Drift * math.sin(breath))
    puff.texture:SetAlpha(base.a * (1 + C.Depth * math.sin(breath * 0.77 + 1)) * swell)
  end
  if not current then cloud.join:SetAlpha(C.Join.A+C.JoinSwell*cloud.swell)end
end


-- Header motion and emitters adapted from frozen next/panel.lua (MIT).
local sparkles=primitives.sparkles
local EMITTERS={cloudSparkles="Cloud",sparkles="Ribbon",edgeSparkles="Edge"}
function panelProto:Outward()return self.side=="LEFT" and 1 or -1 end
function panelProto:SetCloudSwell(swell)
  self.cloud.swell = swell
  self:applyCloud()
end

function panelProto:SparkSpreadBase()
  local R = style.Theme.Sparkles and style.Theme.Sparkles.Ribbon
  return self:IsSmall() and style.Small.SparkSpread or (R and R.Spread or 0)
end

function panelProto:BuildSparkles()
  local fx = CreateFrame("Frame", nil, self.frame)
  fx:SetAllPoints(self.frame)
  fx:SetFrameLevel(self.frame:GetFrameLevel() + 50)
  local out = self:Outward()
  -- Which way is in, across the cloud (the panel's side, which never changes).
  local _, _, inward = self:TitleJoin()
  -- From the panel's top left, for its size now: the title's side the join is measured from (its
  -- left edge on the backpack, its right on the bank), where the ribbon starts, and the body's inner
  -- edge.
  local function titleEdge()
    if self.side == "LEFT" then
      return self:BodyLeft() + self:BodyWidth() - self:TitleStart()
    end
    return self:BodyLeft() + self:TitleStart()
  end
  -- Where the ribbon starts, from the panel's top left: the window's hard edge, the title's join read now (a theme
  -- moves the title: its Pad and inset, a side rail).
  local function ribbonStart()
    local _, joinX = self:TitleJoin()
    return titleEdge() + joinX
  end
  local function innerEdge()
    if self.side == "LEFT" then
      return self:BodyLeft() + self:BodyWidth()
    end
    return self:BodyLeft()
  end
  local function titleMiddle()
    return -(style.TITLE_TOP + 13)
  end
  -- Born in the cloud above or below the title, never over it, most of them near the join.
  self.cloudSparkles = sparkles:Create(fx, {
    Direction = out,
    Spawn = function()
      local span = self:CloudSpan()
      local y = 14 + math.random() * 14
      if math.random() < 0.5 then
        y = -y
      end
      return ribbonStart() + inward * span * math.random() ^ 1.7, titleMiddle() + y
    end,
  })
  self.sparkSpread = self:SparkSpreadBase()
  self.sparkles = sparkles:Create(fx, {
    Direction = out,
    Spawn = function()
      return ribbonStart() + out * math.random() * self.sparkSpread, titleMiddle() + (math.random() * 2 - 1) * 8
    end,
  })
  -- Along the inner feathered edge, chained or not (asked, of an earlier version that stopped them
  -- while coupled: "let's not do that"). Coupled, they drift into the gap and die before the other
  -- bag: they travel at most 36 * 4.2 + 24 pixels, the gap is at least 192.
  self.edgeSparkles = sparkles:Create(fx, {
    Direction = out,
    Spawn = function()
      local edge = style.Theme.Sparkles.Edge
      return innerEdge() + out * math.random() * (edge and edge.Reach or 0), -math.random() * fx:GetHeight()
    end,
  })
  -- Paired knot bursts are the existing D isolation policy; no paired emitter.
  self:styleSparkles()
end

function panelProto:styleSparkles()
  local S = style.Theme.Sparkles
  for field, name in pairs(EMITTERS) do
    local emitter, spec = self[field], S and S[name]
    if spec then
      local o = emitter.options
      for _, key in ipairs({ "Rate", "Max", "Life", "Size", "Speed", "Rise", "Wobble", "Spin", "Alpha" }) do
        o[key] = spec[key]
      end
      emitter:SetEnabled(true)
    else
      emitter:SetEnabled(false)
    end
  end
  self.sparkSpread = self:SparkSpreadBase()
end

function panelProto:playShimmer()
  if not self.effectsRunning or not self.view.shown then return end
  local spark, S = self.spark, style.Theme.Header.Spark
  if not S then
    return
  end
  local out = self:Outward()
  local inner = self.side == "LEFT" and "LEFT" or "RIGHT"
  local size = S.Size
  self.headerTween:Play(spark, {
    duration = style.Time.Shimmer,
    delay = math.max(0, style.Time.ShimmerEvery - style.Time.Shimmer - style.Time.Absorb),
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(t)
      local p = self.headerTween.Ease.inOutSine(t)
      spark:ClearAllPoints()
      spark:SetPoint("CENTER", self.ribbon, inner, out * (1 - p) * self.ribbonLength, 0)
      spark:SetSize(size, size)
      spark:SetAlpha(math.sin(math.pi * t / 2))
      self:SetCloudSwell(t > 0.6 and ((t - 0.6) / 0.4) ^ 2 or 0)
    end,
    onDone = function()
      self.headerTween:Play(spark, {
        duration = style.Time.Absorb,
        from = 0,
        to = 1,
        ease = "linear",
        onUpdate = function(t)
          local grown = size + S.Growth * (1 - (1 - t) ^ 2)
          spark:SetSize(grown, grown)
          spark:SetAlpha((1 - t) ^ 1.5)
          self:SetCloudSwell((1 - t) ^ 2)
        end,
        onDone = function()
          if self.frame:IsShown() and not self.closing then
            self:playShimmer()
          end
        end,
      })
    end,
  })
end

-- Header effects have their own owned clock domain: layout movement cancellation
-- cannot silently reset the phase of an unchanged theme's infinite shimmer.
function panelProto:BuildHeaderEffects()
  self.headerMotion=ns.OfflineMotion.Create(self.frame)
  local raw=self.headerMotion.tween
  raw.Stepping=function()return style.StopMotion end
  local owner=self
  self.headerTween={Ease=raw.Ease}
  function self.headerTween:Play(key,options)
    local serial=owner.effectSerial
    owner.shimmerSerial=(owner.shimmerSerial or 0)+1
    local shimmerSerial=owner.shimmerSerial
    for _,name in ipairs({'onUpdate','onDone','onStop'})do
      local callback=options[name]
      if callback then options[name]=function(...)
        if owner.effectSerial==serial and owner.shimmerSerial==shimmerSerial and owner.effectsRunning and owner.view.shown then return callback(...)end
      end end
    end
    raw:Play(key,options)
  end
  self.cloud.driver=CreateFrame('Frame',nil,self.frame)
  self.cloud.onUpdate=function(_,elapsed)
    self.cloud.time=self.cloud.time+elapsed
    self:applyCloud()
  end
  self:BuildSparkles()
end
function panelProto:StartHeaderEffects()
  if self.effectsRunning then
    if not self.headerMotion.tween:IsPlaying(self.spark)then self:playShimmer()end
    return
  end
  self.effectSerial=(self.effectSerial or 0)+1
  self.effectsRunning=true
  for field in pairs(EMITTERS)do self[field]:Start()end
  -- Source cloud.time advances on every shown frame, even with Cloud removed;
  -- enabling a cloud later therefore retains the source phase.
  self.cloud.driver:SetScript('OnUpdate',self.cloud.onUpdate)
  self:playShimmer()
end
function panelProto:StopShimmer()
  self.shimmerSerial=(self.shimmerSerial or 0)+1
  self.headerMotion.tween:Stop(self.spark)
end
function panelProto:StopHeaderEffects()
  if not self.headerMotion then return end
  self.effectSerial=(self.effectSerial or 0)+1
  self.effectsRunning=false
  self.headerMotion:Cancel()
  self.cloud.driver:SetScript('OnUpdate',nil)
  self.spark:SetAlpha(0)
  local S=style.Theme.Header.Spark
  local size=S and S.Size or 0
  self.spark:SetSize(size,size)
  self:SetCloudSwell(0)
  for field in pairs(EMITTERS)do self[field]:Stop()end
end

function panelProto:styleHeader()
  local frame, body, title = self.frame, self.body, self.title
  local left = self.side == "LEFT"
  local H = style.Theme.Header
  style:SetFont(title, H.Title.Font)
  self:measureTitle()
  title:ClearAllPoints()
  -- Justified toward its anchor: a small panel's title has a width (FitTitle), and text is centered in
  -- its width unless justified otherwise (UI.xsd: justifyH defaults to CENTER). A theme may center it in the room
  -- the header buttons leave (Title.Justify = "CENTER"), as Blizzard centers a window's title.
  local inset, top = pixel:Snap(body, self:TitleStart()), pixel:Snap(body, style.TITLE_TOP)
  local centered = H.Title.Justify == "CENTER"
  if left then
    pixel:Point(title, "TOPRIGHT", body, "TOPRIGHT", -inset, -top)
    title:SetJustifyH(centered and "CENTER" or "RIGHT")
  else
    pixel:Point(title, "TOPLEFT", body, "TOPLEFT", inset, -top)
    title:SetJustifyH(centered and "CENTER" or "LEFT")
  end
  self:styleGhosts()

  -- The cloud: a puff per entry, out of step (each breathes at its own pace, from its own point in
  -- the breath); the ones it no longer lists are hidden.
  local cloud, C = self.cloud, H.Cloud
  cloud.puffs = {}
  if C then
    for i, spec in ipairs(C.Puffs) do
      local t = cloud.pool[i]
      if t == nil then
        t = frame:CreateTexture(nil, "ARTWORK", nil, -2)
        cloud.pool[i] = t
      end
      style:Paint(t, { Texture = C.Texture, Color = spec.Color, BlendMode = C.BlendMode })
      t:Show()
      table.insert(cloud.puffs, { texture = t, period = 4 + (i % 4) * 0.9, phase = i * 1.7 })
    end
    if self.sourceVersion=='0.9.7' then cloud.join:Hide()
    else
      style:Paint(cloud.join, { Texture = C.Texture, Color = C.Join.Color, BlendMode = C.BlendMode })
      pixel:Size(cloud.join, C.Join.Size, C.Join.Size);cloud.join:Show()
    end
  else
    cloud.join:Hide()
  end
  for i = #cloud.puffs + 1, #cloud.pool do
    cloud.pool[i]:Hide()
  end

  -- The ribbon: a line per glow entry ({ offset, alpha }), fading out toward its far end.
  local R = H.Ribbon
  self.ribbonLines = {}
  local glows = R and R.Glow or {}
  for i, glow in ipairs(glows) do
    local line = self.ribbonPool[i]
    if line == nil then
      line = frame:CreateTexture(nil, "ARTWORK", nil, 0)
      line:SetColorTexture(1, 1, 1, 1)
      self.ribbonPool[i] = line
    end
    table.insert(self.ribbonLines, line)
    line:SetSize(self.ribbonLength, pixel:Length(line, R.Thickness))
    line.raise = glow[1]
    if left then
      line:SetGradient("HORIZONTAL", style:CreateColor(R.Color, glow[2]), style:CreateColor(R.Color, 0))
    else
      line:SetGradient("HORIZONTAL", style:CreateColor(R.Color, 0), style:CreateColor(R.Color, glow[2]))
    end
    line:SetBlendMode(R.BlendMode or "ADD")
    line:Show()
  end
  for i = #glows + 1, #self.ribbonPool do
    self.ribbonPool[i]:Hide()
  end
  -- The brightest line, the spark's path; with no ribbon, an unseen one where it would start.
  if self.ribbonPool[1] == nil then
    local line = frame:CreateTexture(nil, "ARTWORK", nil, 0)
    line:SetColorTexture(1, 1, 1, 1)
    line.raise = 0
    line:Hide()
    self.ribbonPool[1] = line
  end
  self.ribbon = self.ribbonLines[1] or self.ribbonPool[1]
  for i, glow in ipairs(glows) do
    if glow[1] == 0 then
      self.ribbon = self.ribbonLines[i]
      break
    end
  end

  -- Painted, the spark and the title's glow keep the alpha they show: a texture's alpha is its vertex
  -- color's (paintEdges), and Paint colors them. Painting the glow left it lit until it was hovered
  -- (reported in game).
  local spark, S = self.spark, H.Spark
  spark:ClearAllPoints()
  spark:SetPoint("CENTER", self.ribbon, left and "LEFT" or "RIGHT", 0, 0)
  if S then
    local alpha = spark:GetAlpha()
    style:Paint(spark, { Texture = S.Texture, Color = S.Color, BlendMode = S.BlendMode or "ADD" })
    spark:SetAlpha(alpha)
    pixel:Size(spark, S.Size, S.Size)
    spark:Show()
  else
    self:StopShimmer()
    spark:SetAlpha(0)
    spark:Hide()
    -- Its shimmer swelled the cloud; with no spark, nothing would settle it. Not drawn here: the cloud's puffs, made
    -- again above, are laid out and drawn below (LayoutCloud). Drawn here they had no place yet, which failed, and
    -- the cloud stayed at full strength, added as light (reported with the shimmer turned off, next-themes.md §20).
    self.cloud.swell = 0
  end

  for _, part in ipairs({ { self.titleGlow, H.TitleGlow }, { self.itemDropGlow, self:itemDropGlowSpec() } }) do
    local glow, G = part[1], part[2]
    glow:ClearAllPoints()
    if G then
      local alpha = glow:GetAlpha()
      style:Paint(glow, { Texture = G.Texture, Color = G.Color, BlendMode = G.BlendMode or "ADD" })
      glow:SetAlpha(alpha)
      glow:Show()
    else
      tween:Stop(glow)
      glow:SetAlpha(0)
      glow:Hide()
    end
  end

  self:styleBraid()
  self:styleRail()
  for _, button in ipairs(self.headerButtons) do
    pixel:Size(button, style.HEADER_BUTTON, style.HEADER_BUTTON)
    self:SetHeaderIcon(button, button.iconKey)
  end
  self.menuButton:Style()
  self:LayoutCloud()
  self:LayoutHeader()
end

function panelProto:styleRail()
  local rail, R = self.rail, style.Theme.Header.Buttons.Rail
  rail:ClearAllPoints()
  if not (R and R.Fill) then
    rail:Hide()
    return
  end
  local mirrored = self.side == "LEFT"
  local side = mirrored and "RIGHT" or "LEFT"
  local body = self.body
  -- Outside, its edge against the body's inner edge.
  local own = side
  if R.Outside then
    own = mirrored and "LEFT" or "RIGHT"
  end
  -- Its art from Start below the body's top (GW2_UI's side panel runs from its window's top line).
  rail:SetPoint("TOP" .. own, body, "TOP" .. side, 0, -pixel:Snap(body, R.Start or 0))
  rail:SetPoint("BOTTOM" .. own, body, "BOTTOM" .. side, 0, 0)
  pixel:Width(rail, R.Width)
  style:Paint(rail, R.Fill)
  if mirrored then
    local c = R.Fill.TexCoords or { 0, 1, 0, 1 }
    rail:SetTexCoord(c[2], c[1], c[3], c[4])
  end
  rail:Show()
end

-- titleWidth is how wide the title's text is drawn: its measure, at most the width it is cut short to
-- (FitTitle). While it shows a secret (a vend

function panelProto:titleWidth()
  local title = self.title
  local width, cut = title:GetStringWidth(), title:GetWidth()
  if isSecret(width) or isSecret(cut) then
    local C = style.Cloud
    return self.titleCut or (C and C.SecretTitleWidth or 0)
  end
  if cut > 0 then
    width = math.min(width, cut)
  end
  return width
end

function panelProto:styleGhosts()
  local list = style.Theme.Header.Title.Ghosts or {}
  self.ghosts = {}
  for i, spec in ipairs(list) do
    local ghost = self.ghostPool[i]
    if ghost == nil then
      ghost = self.overlay:CreateFontString(nil, "OVERLAY", nil, -1)
      self.ghostPool[i] = ghost
    end
    style:SetFont(ghost, spec.Font)
    ghost:SetText(self.titleText or "")
    ghost:SetAlpha(spec.Alpha or 1)
    ghost:Show()
    self.ghosts[i] = ghost
  end
  for i = #list + 1, #self.ghostPool do
    self.ghostPool[i]:Hide()
  end
  self:fitGhosts()
  self:PlaceGhosts(nil)
end

function panelProto:PlaceGhosts(spread)
  local list = style.Theme.Header.Title.Ghosts or {}
  local body, title = self.body, self.title
  local left = self.side == "LEFT"
  local inset, top = pixel:Snap(body, self:TitleStart()), pixel:Snap(body, style.TITLE_TOP)
  for i, ghost in ipairs(self.ghosts) do
    -- The theme's own list: a glitch can end (at rest) after a theme with fewer ghosts is in use and before this panel
    -- restyled.
    local spec = list[i] or {}
    local x = pixel:Snap(body, spec.X or 0) + pixel:Snap(body, spread and spread[i] or 0)
    local y = pixel:Snap(body, spec.Y or 0)
    if left then
      pixel:Point(ghost, "TOPRIGHT", body, "TOPRIGHT", -inset + x, -top + y)
    else
      pixel:Point(ghost, "TOPLEFT", body, "TOPLEFT", inset + x, -top + y)
    end
    ghost:SetJustifyH(title:GetJustifyH())
  end
end

function panelProto:titleShift()
  local cut = self.titleCut
  if style.Theme.Header.Title.Justify ~= "CENTER" or cut == nil then
    return 0
  end
  local body = self.body
  return math.max(0, pixel:Floor(body, (cut - pixel:Ceil(body, self:titleWidth())) / 2))
end

-- placeTitleRow puts what is drawn about the title on whole pixels (docs/next-pixel-perfect.md), from the
-- body's corner on the title's side by whole-pixel offsets, never from the title text's middle or its far
-- edge (the client's measure of the text, between pixels): the ribbon's lines out of the window from its
-- hard edge, the cloud's join where they end

function panelProto:placeTitleRow()
  local H = style.Theme.Header
  local body, left = self.body, self.side == "LEFT"
  local corner = left and "TOPRIGHT" or "TOPLEFT"
  local _, fontHeight = self.title:GetFont()
  local top = pixel:Snap(body, style.TITLE_TOP)
  local middle = top + pixel:Floor(body, (fontHeight or 0) / 2)
  for _, line in ipairs(self.ribbonPool) do
    local thickness = line:GetHeight()
    local lineTop = middle - pixel:Snap(body, line.raise or 0) - pixel:Floor(body, thickness / 2)
    line:ClearAllPoints()
    if left then
      line:SetPoint("TOPLEFT", body, "TOPRIGHT", 0, -lineTop)
    else
      line:SetPoint("TOPRIGHT", body, "TOPLEFT", 0, -lineTop)
    end
  end
  local join = self.cloud.join
  local half = pixel:Floor(body, join:GetWidth() / 2)
  join:ClearAllPoints()
  join:SetPoint("TOPLEFT", body, corner, -half, -(middle - pixel:Floor(body, join:GetHeight() / 2)))
  -- The title's glow and the item drop's, each X past the title's text on each side and Y above and below it.
  for _, part in ipairs({ { self.titleGlow, H.TitleGlow }, { self.itemDropGlow, self:itemDropGlowSpec() } }) do
    local glow, G = part[1], part[2]
    if G then
      local gx, gy = pixel:Snap(body, G.X), pixel:Snap(body, G.Y)
      local inset = pixel:Snap(body, self:TitleStart()) + self:titleShift()
      local width = pixel:Ceil(body, self:titleWidth()) + 2 * gx
      glow:ClearAllPoints()
      if left then
        glow:SetPoint("TOPRIGHT", body, "TOPRIGHT", -(inset - gx), -(top - gy))
      else
        glow:SetPoint("TOPLEFT", body, "TOPLEFT", inset - gx, -(top - gy))
      end
      glow:SetSize(math.max(pixel:Unit(body), width), (fontHeight or 0) + 2 * gy)
    end
  end
  -- The title's button covers its text, 8 past it across and 6 above and below, hung from the body by the title's
  -- own numbers, never from the title: a title showing a secret has secret anchoring, and so would every region
  -- anchored to it, the tooltip the button owns included (warcraft.wiki.gg Secret Values, "Secret anchors").
  local button = self.titleButton
  local inset = pixel:Snap(body, self:TitleStart()) + self:titleShift()
  button:ClearAllPoints()
  if left then
    button:SetPoint("TOPRIGHT", body, "TOPRIGHT", -(inset - 8), -(top - 6))
  else
    button:SetPoint("TOPLEFT", body, "TOPLEFT", inset - 8, -(top - 6))
  end
  button:SetSize(pixel:Ceil(body, self:titleWidth()) + 16, (fontHeight or 0) + 12)
end

function panelProto:LayoutHeader()
  local left = self.side == "LEFT"
  local body = self.body
  for _, button in ipairs(self.headerButtons) do
    local pin = pinnedOf(button)
    if pin ~= nil then
      button:ClearAllPoints()
      local point, x = PIN_CORNERS[pin.Point], pin.X or 0
      if point == nil then
        point = pin.Point
      elseif left then
        -- Named by its side: drawn for the backpack (inner side on the left), mirrored on a panel on the left of
        -- the screen, whose inner side is on the right.
        point, x = MIRRORED_CORNERS[point], -x
      end
      pixel:Point(button, point, body, point, x, pin.Y or 0)
    end
  end
  -- With the row in the bag button's menu, its buttons are laid out under the hidden holder, unseen.
  self:holdRow()
  if style.Theme.Header.Buttons.Rail then
    self:layoutRail()
    self:FitTitle()
    return
  end
  local previous
  -- Corner to corner, whole pixels apart (docs/next-pixel-perfect.md).
  for _, button in ipairs(self.headerButtons) do
    if pinnedOf(button) == nil then
      button:ClearAllPoints()
    end
    if button:IsShown() and pinnedOf(button) == nil then
      if previous == nil then
        -- From the outer side: Pad in, or RowStart (past the pinned buttons, headerRoom).
        local start = style.Theme.Header.Buttons.RowStart or style.PAD
        if left then
          pixel:Point(button, "TOPLEFT", body, "TOPLEFT", start, -style.HEADER_BUTTON_TOP)
        else
          pixel:Point(button, "TOPRIGHT", body, "TOPRIGHT", -start, -style.HEADER_BUTTON_TOP)
        end
      elseif left then
        pixel:Point(button, "TOPLEFT", previous, "TOPRIGHT", style.HEADER_BUTTON_GAP, 0)
      else
        pixel:Point(button, "TOPRIGHT", previous, "TOPLEFT", -style.HEADER_BUTTON_GAP, 0)
      end
      previous = button
    end
  end
  self:FitTitle()
end

-- holdRow puts the header's row under the hidden holder while the theme puts it in the bag button's menu, and back on
-- the panel's frame after; pinned buttons stay on the panel's frame. A new parent changes a frame's level (Blizzard's
-- LFDFrame.lua: "Setting a new parent changes the frame level"), so each button gets back the level it had, over the
-- overlay and a small panel's mover, as Blizzard's FrameUtil.SetParentMaintainRend

function panelProto:holdRow()
  local inMenu = self:RowInMenu()
  for _, button in ipairs(self.headerButtons) do
    local held = inMenu and pinnedOf(button) == nil
    local parent
    if held and button:GetParent() ~= self.menuHolder then
      parent = self.menuHolder
    elseif not held and button:GetParent() == self.menuHolder then
      parent = self.frame
    end
    if parent ~= nil then
      local level = button:GetFrameLevel()
      button:SetParent(parent)
      button:SetFrameLevel(level)
    end
  end
end

function panelProto:layoutRail()
  local R = style.Theme.Header.Buttons.Rail
  local body = self.body
  local corner = self.side == "LEFT" and "TOPRIGHT" or "TOPLEFT"
  local size = pixel:Length(body, style.HEADER_BUTTON)
  local width = pixel:Length(body, R.Width)
  local x = pixel:Floor(body, (width - size) / 2)
  if R.Outside then
    x = x - width
  end
  if self.side == "LEFT" then
    x = -x
  end
  local y, step = pixel:Snap(body, R.Top), size + pixel:Snap(body, self:RailGap())
  for _, button in ipairs(self.headerButtons) do
    if pinnedOf(button) == nil then
      button:ClearAllPoints()
      if button:IsShown() then
        button:SetPoint(corner, body, corner, x, -y)
        y = y + step
      end
    end
  end
end

-- measureTitle keeps how wide the title's whole text is, in the panel's units (titleWhole): the room a small panel keeps
-- for it (MinWidth). Measured as its text or its font is set (SetTitle, styleHeader), never as it is fitted: FitTitle runs
-- every frame of a resize, and a glitch shows the title's letters corrupted for a moment, which setting its text would end.
-- A font string keeps the width it was cut to through a new text or font, and measures that: set back to none, its text set
-- again, it measures its whole text (next-themes-art.md §14); then it takes back the width it had, which FitTitle sets
-- again. Nil while it shows a secret (a vend

function panelProto:measureTitle()
  local title = self.title
  title:SetWidth(0)
  title:SetText(self.titleText)
  local width = title:GetStringWidth()
  self.titleWhole = not isSecret(width) and width or nil
  title:SetWidth(self.titleCut or 0)
end

-- FitTitle keeps the title on one line in the room the shown header buttons leave it, cut short
-- rather than over them: on every small panel, whose width the player sets (next.md §14g), at
-- either size on a panel whose title can be any length (fitsTitle: a vend

function panelProto:FitTitle()
  local title, was = self.title, self.titleCut
  if not (self.fitsTitle or self:IsSmall() or style.Theme.Header.Title.Justify == "CENTER") then
    title:SetWordWrap(true)
    title:SetWidth(0)
    self.titleCut = nil
  else
    title:SetWordWrap(false)
    -- Kept: the title's own width cannot be read back while it shows a secret (titleWidth), and only a title cut
    -- short (the vendor's, at both sizes) ever shows one.
    local room, slack = self:titleEnd()
    self.titleCut = pixel:Length(title, math.max(1, self:BodyWidth() - self:TitleStart() - room - slack))
    title:SetWidth(self.titleCut)
  end
  self:fitGhosts()
  self:placeTitleRow()
  if self.titleCut ~= was then
    self:LayoutCloud()
  end
end

-- fitGhosts gives the title's colour ghosts the width and wrapping FitTitle gave the title: cut short to titleCut, or
-- as long as it is. Never read back from the title: while it shows a secret (a vend

function panelProto:fitGhosts()
  local cut = self.titleCut
  for _, ghost in ipairs(self.ghosts or {}) do
    ghost:SetWordWrap(cut == nil)
    ghost:SetWidth(cut or 0)
  end
end

-- BuildSearch takes the panel's search box (the kind's in-bag box, whose query the data phase reads,
-- searchBox:GetSearchText; the vendor's own) out of the theme's hands and draws it in Next's look,
-- so it stands out (asked: it was "very difficult to see"): a fill lighter than the panel, a lavender
-- edge all round that brightens under the pointer and while focused, a lavender magnifier, and the
-- help text in Next's muted lavend

function panelProto:styleSearch()
  local sf, S = self.searchBox, style.Theme.Search
  local t = sf.textBox
  local body = self.body
  local leftPad, rightPad = self:SidePads()
  -- In from the body's sides by the theme's Inset (the original bags' box: 20 in, 10 from the right), its inner side's
  -- on the inner side; else the side pads.
  local inset = S.Inset
  if inset then
    leftPad, rightPad = inset.Left or 0, inset.Right or 0
    if self.side == "LEFT" then
      leftPad, rightPad = rightPad, leftPad
    end
  end
  sf.frame:ClearAllPoints()
  pixel:Point(sf.frame, "TOPLEFT", body, "TOPLEFT", leftPad, -style.SEARCH_TOP)
  pixel:Point(sf.frame, "TOPRIGHT", body, "TOPRIGHT", -rightPad, -style.SEARCH_TOP)
  pixel:Height(sf.frame, style.SEARCH_HEIGHT)
  local template = S.Template == true
  for _, key in ipairs({ "Left", "Middle", "Right" }) do
    t[key]:SetAlpha(template and 1 or 0)
  end
  self.searchFill:SetShown(not template)
  local E = not template and S.Edge
  for i, edge in ipairs(self.searchEdges) do
    if E then
      if i <= 2 then
        pixel:Height(edge, E.Size)
      else
        pixel:Width(edge, E.Size)
      end
      edge:Show()
    else
      edge:Hide()
    end
  end
  self.searchEdgeAlpha = E and E.Idle or 0
  controls:PaintOutlines(self.searchOutlines, E and E.Outlines)
  style:SetTemplateFont(t.Instructions, S.HelpFont)
  -- A theme may keep the template's own color for its help (HelpColor: InputBoxInstructionsTemplate's 0.35 gray).
  if S.HelpColor then
    t.Instructions:SetTextColor(style:RGBA(S.HelpColor))
  end
  style:SetFont(t, S.TextFont)
  self:placeSearch()
  self:UpdateSearchLook(true)
end

-- placeSearch lays the search box's insides out on whole pixels (docs/next-pixel-perfect.md), each by its
-- top left, centered in the box's height by whole pixels (the odd one below): the magnifier, the help
-- text after it (by its font's height) as wide as the box allows, what is typed from the same place, and
-- the template's clear button at the far end

function panelProto:placeSearch()
  local t = self.searchBox.textBox
  if style.Theme.Search.Inner then
    self:placeSearchInner(style.Theme.Search.Inner)
    return
  end
  local height = pixel:Length(t, style.SEARCH_HEIGHT)
  local gap, iconSize, right = pixel:Lengths(t, style.SEARCH_GAP, style.SEARCH_ICON, style.SEARCH_RIGHT)
  local icon = t.searchIcon
  icon:ClearAllPoints()
  icon:SetPoint("TOPLEFT", t, "TOPLEFT", gap, -pixel:Floor(t, (height - iconSize) / 2))
  icon:SetSize(iconSize, iconSize)
  local help = t.Instructions
  local _, helpHeight = help:GetFont()
  local helpTop = -pixel:Floor(t, (height - (helpHeight or 0)) / 2)
  help:ClearAllPoints()
  pixel:Point(help, "TOPLEFT", t, "TOPLEFT", 2 * gap + iconSize, helpTop)
  pixel:Point(help, "TOPRIGHT", t, "TOPRIGHT", -right, helpTop)
  pixel:TextInsets(t, 2 * gap + iconSize, right, 0, 0)
  local clear = t.clearButton
  if clear ~= nil then
    local size = clear:GetHeight()
    clear:ClearAllPoints()
    clear:SetPoint("TOPRIGHT", t, "TOPRIGHT", -pixel:Snap(t, 3), -pixel:Floor(t, (height - size) / 2))
    pixel:Size(clear, clear:GetWidth(), size)
    if clear.Icon ~= nil then
      clear.Icon:ClearAllPoints()
      local iconWidth = pixel:Length(clear, clear.Icon:GetWidth())
      local box = clear:GetHeight()
      pixel:Center(clear.Icon, clear, clear:GetWidth(), box, iconWidth, iconWidth)
    end
  end
end

function panelProto:placeSearchInner(I)
  local t = self.searchBox.textBox
  local icon = t.searchIcon
  icon:ClearAllPoints()
  pixel:Size(icon, I.IconSize, I.IconSize)
  pixel:Point(icon, "LEFT", t, "LEFT", I.IconX or 0, I.IconY or 0)
  local left, right = pixel:Snap(t, I.TextLeft or 0), pixel:Snap(t, I.TextRight or 0)
  local help = t.Instructions
  help:ClearAllPoints()
  pixel:Point(help, "TOPLEFT", t, "TOPLEFT", left, 0)
  pixel:Point(help, "BOTTOMRIGHT", t, "BOTTOMRIGHT", -right, 0)
  help:SetJustifyV("MIDDLE")
  pixel:TextInsets(t, left, right, 0, 0)
  local clear = t.clearButton
  if clear ~= nil then
    clear:ClearAllPoints()
    pixel:Point(clear, "RIGHT", t, "RIGHT", -(I.ClearRight or 0), 0)
  end
end

function panelProto:SearchState()
  local t = self.searchBox.textBox
  if t:HasFocus() then
    return "focus"
  end
  if self.searchHover then
    return "hover"
  end
  if t:GetText() ~= "" then
    return "active"
  end
  return "idle"
end

function panelProto:styleFooter()
  local body, line, F = self.body, self.footerLine, style.Theme.Footer
  local left = self.side == "LEFT"
  local leftPad, rightPad = self:SidePads()
  line:ClearAllPoints()
  pixel:Point(line, "BOTTOMLEFT", body, "BOTTOMLEFT", leftPad, style.FOOTER - FOOTER_LINE)
  pixel:Point(line, "BOTTOMRIGHT", body, "BOTTOMRIGHT", -rightPad, style.FOOTER - FOOTER_LINE)
  local spec = F.Line
  if spec and style:IsArt(spec) then
    -- Art, drawn for the backpack and mirrored on the panels on the other side of the screen.
    pixel:Height(line, spec.Size or 1)
    style:Paint(line, spec, spec.Alpha)
    if left then
      local c = spec.TexCoords or { 0, 1, 0, 1 }
      line:SetTexCoord(c[2], c[1], c[3], c[4])
    end
    line:Show()
  elseif spec then
    pixel:Height(line, spec.Size)
    line:SetTexCoord(0, 1, 0, 1)
    line:SetColorTexture(1, 1, 1, 1)
    local inner, outer = style:CreateColor(spec.Color, spec.Inner), style:CreateColor(spec.Color, spec.Outer)
    if left then
      line:SetGradient("HORIZONTAL", inner, outer)
    else
      line:SetGradient("HORIZONTAL", outer, inner)
    end
    line:Show()
  else
    line:Hide()
  end

  local freeText = self.freeText
  style:SetFont(freeText, F.Font)
  freeText:ClearAllPoints()
  local inset = self:InnerPad() + style.TITLE_INSET
  if left then
    pixel:Point(freeText, "BOTTOMRIGHT", body, "BOTTOMRIGHT", -inset, style.FOOTER_TEXT)
  else
    pixel:Point(freeText, "BOTTOMLEFT", body, "BOTTOMLEFT", inset, style.FOOTER_TEXT)
  end
  local m = self.moneyFrame
  if m ~= nil then
    if m.text ~= nil then
      style:SetFont(m.text, F.MoneyFont)
    end
    if m.Place ~= nil then
      coins:Style(m, F.CoinFont and style:Font(F.CoinFont) or nil)
      m.Place()
    end
    m.frame:ClearAllPoints()
    if left then
      pixel:Point(m.frame, "BOTTOMLEFT", body, "BOTTOMLEFT", style.PAD, style.FOOTER_COINS)
    else
      pixel:Point(m.frame, "BOTTOMRIGHT", body, "BOTTOMRIGHT", -style.PAD, style.FOOTER_COINS)
    end
  end
end

function panelProto:growFeather(grow)
  local feather, frame = self.feather, self.frame
  grow = pixel:Snap(frame, grow)
  if self.side == "LEFT" then
    feather:SetPoint("TOPRIGHT", frame, "TOPRIGHT", grow, 0)
    feather:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", grow, 0)
  else
    feather:SetPoint("TOPLEFT", frame, "TOPLEFT", -grow, 0)
    feather:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -grow, 0)
  end
  feather:SetWidth(pixel:Length(frame, style.FEATHER) + grow)
end

function panelProto:styleBody()
  local P = style.Theme.Panel
  style:Paint(self.fill, P.Fill)
  pixel:Width(self.outerFeather, style.Chain.OuterFeather)
  self:paintFeathers(1, 1)
  local wash = self.wash
  if P.Wash then
    pixel:Height(wash, P.Wash.Height)
    wash:SetBlendMode(P.Wash.BlendMode or "ADD")
    self:paintWash(self:WashColor(self.washKey))
    wash:Show()
  else
    wash:Hide()
  end
  local E = P.Edge
  for i, edge in ipairs(self.edges) do
    if E then
      if i <= 2 then
        pixel:Height(edge, E.Size)
      else
        pixel:Width(edge, E.Size)
      end
    end
  end
  -- A ring made now takes the corner masks already on the edges (shapeCorners puts each on only once).
  for _, line in ipairs(controls:PlaceOutlines(self.edgeOutlines, E and E.Outlines)) do
    for _, mask in pairs(self.cornerMasks or {}) do
      if mask.applied then
        line:AddMaskTexture(mask)
      end
    end
  end
  self:paintEdges(1)
  local G = P.DropGlow
  if G then
    -- A texture's alpha is its vertex color's (§ paintEdges): colored, it keeps the alpha it shows.
    local alpha = self.dropGlow:GetAlpha()
    local r, g, b = style:RGBA(G.Color)
    self.dropGlow:SetVertexColor(r, g, b)
    self.dropGlow:SetAlpha(alpha)
    self.dropGlow:SetBlendMode(G.BlendMode or "ADD")
  else
    tween:Stop(self.dropGlow)
    self.dropGlow:SetAlpha(0)
    self.dropGlow:Hide()
  end
  if self.ornamentGeneration~=self.view.contract.revision.theme then
    self.ornaments:Style();self.ornamentGeneration=self.view.contract.revision.theme
  else self.ornaments:Layout()end
  -- Mirrored, as its ornaments are, on a panel whose inner side is on the right.
  self.frameArt:Apply(P.Frame, self.side == "LEFT")
  -- How far it stands in from the screen's top and from its bottom docked (DockInsets, Panel.DockMargin): its art past its body
  -- there (its frame's pieces, and the bag button of every panel, so docked panels line up), on the client played, in whole
  -- pixels of the grid a docked panel is drawn on as its art is drawn (found by the bug review: measured off it, the gaps seen
  -- above and below were a pixel apart at some UI scales), and the margin more, so the gap seen is the margin at both (asked of
  -- the Plain theme: "equal on both sides").
  if type(P.DockMargin) == "number" then
    local unit = pixel:UnitAt(UIParent:GetEffectiveScale())
    local frameTop, frameBottom = nextFrameArt:Reach(P.Frame, unit)
    local menuTop, menuBottom = nextMenuButton:Reach(style.Theme.Header.Buttons.Menu, unit)
    self.dockTop = math.max(frameTop, menuTop) + P.DockMargin
    self.dockBottom = math.max(frameBottom, menuBottom) + P.DockMargin
  else
    self.dockTop, self.dockBottom = 0, 0
  end
end

-- The masks that round a corner (tools/textures/next_masks.py), one image for each corner, cut round at it and opaque
-- elsewhere: the client ignores a mask's texture coordinates, so one image cannot be flipped for the others (reported:
-- "lower left corner not masked. top left is perfect though", the one corner its unflipped image fitted).
local CORNER_MASKS = {}
for _, corner in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
  CORNER_MASKS[corner] = "Interface\\AddOns\\BetterBags\\textures\\next\\corner_" .. corner:lower() .. ".png"
end

function panelProto:UpdateSearchLook(now)
  local S = style.Theme.Search
  local state = self:SearchState()
  local focused = state == "focus"
  local fill = focused and S.FocusFill or S.Fill
  -- Under a theme that keeps the template's own border (styleSearch), the fill is not drawn.
  if S.Template ~= true then
    if style:IsArt(fill) then
      style:Paint(self.searchFill, fill)
    else
      self.searchFill:SetTexCoord(0, 1, 0, 1)
      self.searchFill:SetColorTexture(1, 1, 1, 1)
      self.searchFill:SetVertexColor(style:RGBA(fill))
    end
  end
  -- Holding a search: its ActiveColor when it has one (Blizzard's magnifier is white then, SearchBoxTemplate).
  local icon, I = self.searchBox.textBox.searchIcon, S.Icon
  if focused then
    icon:SetVertexColor(style:RGBA(I.FocusColor))
  elseif I.ActiveColor and self.searchBox.textBox:GetText() ~= "" then
    icon:SetVertexColor(style:RGBA(I.ActiveColor))
  else
    icon:SetVertexColor(style:RGBA(I.Color, state == "idle" and I.Idle or I.Active))
  end
  local E = S.Template ~= true and S.Edge
  if not E then
    tween:Stop(self.searchEdges)
    return
  end
  local target = focused and E.Focus or (state == "idle" and E.Idle or E.Hover)
  local function paint(alpha)
    self.searchEdgeAlpha = alpha
    local r, g, b = style:RGBA(E.Color)
    for _, edge in ipairs(self.searchEdges) do
      edge:SetVertexColor(r, g, b, alpha)
    end
  end
  if now or not self.view.shown then
    tween:Stop(self.searchEdges);paint(target);return
  end
  local from=self.searchEdgeAlpha
  tween:Play(self.searchEdges,{duration=style.Time.Hover,from=0,to=1,ease=style:Ease('Hover'),
    onUpdate=function(t)paint(t>=1 and target or from+(target-from)*t)end})
end



function panelProto:itemDropGlowSpec() return nil end
function panelProto:styleBraid() end -- shared chain/transition effects remain Task 5D

local canvasProto = {}
local fills = primitives.fills
local LINE_MIN = 12
local function titleRole(kind)
  local S = style.Theme.Sections
  if kind == "recent" then
    return S.RecentFont
  elseif kind == "free" then
    return S.FreeFont
  end
  return S.TitleFont
end

-- paintFading draws a section's line or highlight: art (a texture spec with a Texture or an Atlas, painted), or a
-- color fading across from its From alpha to its To.
---@param texture Texture
---@param spec table
local function paintFading(texture, spec)
  if style:IsArt(spec) then
    style:Paint(texture, spec, spec.Alpha)
  else
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetColorTexture(1, 1, 1, 1)
    texture:SetGradient("HORIZONTAL", style:CreateColor(spec.Color, spec.From), style:CreateColor(spec.Color, spec.To))
  end
  texture:Show()
end

-- styleSection draws a section's title row from the theme: the title and count in its roles, the line
-- after them (or none), the art behind the row (or none), the header's height and highlight (or none),
-- the cells below it, in whole pixels. Where the title row's parts go depends on its text:
-- placeTitleRow, every render.
---@private
---@param section NextSection
function canvasProto:styleSection(section)
  local S = style.Theme.Sections
  local title, count, line = section.title, section.count, section.line
  style:SetFont(title, titleRole(section.kind))
  style:SetFont(count, S.CountFont)
  if S.Line then
    paintFading(line, S.Line)
  else
    line:Hide()
  end
  -- A font string keeps the width its text took through a font change, and would cut what no longer fits (next-themes.md §14).
  if section.name ~= nil then
    title:SetWidth(0)
    title:SetText(section.name)
    section.titleCut = nil
  end
  section.rowFill:Paint(S.Header or nil)
  section.rowFillUnit = pixel:Unit(section.rowArea)
  self:placeHeader(section)
  if S.Highlight then
    paintFading(section.highlight, S.Highlight)
  else
    section.highlight:Hide()
  end
end

local function fontHeight(text)
  local _, height = text:GetFont()
  return height or 0
end

-- titleRowWidth is how much of a section's width its name and count take on the canvas's grid, as placeTitleRow lays them out:
-- the title's place (Sections.Title.X), its whole name, the gap to the count (CountGap) and the count, each in whole pixels. A
-- font string keeps the width it was cut to, and measures that: a name cut short is as wide as it was before it was cut, never
-- measured by setting it back (what reads this may lay nothing out after it to cut it again).
---@private
---@param section NextSection
---@return number
function canvasProto:titleRowWidth(section)
  local frame, S = self.frame, style.Theme.Sections
  local title = section.titleCut and section.titleWhole or section.title:GetStringWidth()
  return pixel:Snap(frame, S.Title.X) + pixel:Ceil(frame, title) + pixel:Snap(frame, S.CountGap)
    + pixel:Ceil(frame, section.count:GetStringWidth())
end

-- titleFits is whether a section's name and count fit the width it was given, on the grid that width was worked out on, its
-- canvas's. Drawn shrunk (held in a drag, in a dock card) each length rounds otherwise and its width comes up short, which
-- would cut a name that fits.
---@private
---@param section NextSection
---@return boolean
function canvasProto:titleFits(section)
  return self:titleRowWidth(section) <= pixel:Floor(self.frame, section.givenWidth) + 1e-6
end

-- placeTitleRow puts a section's title row on whole pixels (docs/next-pixel-perfect.md): the title at the
-- theme's place, the count after the title's text and the line after the count's, each by its top left,
-- the count and the line centered on the title by the fonts' heights. Anchored to a text's middle or its
-- right edge they would follow the client's measure of the text, between pixels.
---@private
---@param section NextSection
function canvasProto:placeTitleRow(section)
  local S = style.Theme.Sections
  local inner, title, count, line = section.inner, section.title, section.count, section.line
  local x, y = pixel:Snap(inner, S.Title.X), pixel:Snap(inner, S.Title.Y)
  title:ClearAllPoints()
  pixel:Point(title, "TOPLEFT", inner, "TOPLEFT", x, y)
  local titleHeight = fontHeight(title)
  -- A font string keeps the width it was cut to: set back to none, its text set again, it measures its whole text.
  if section.titleCut then
    title:SetWidth(0)
    title:SetText(section.name)
    section.titleCut = nil
  end
  local titleWidth = pixel:Ceil(inner, title:GetStringWidth())
  local countGap = pixel:Snap(inner, S.CountGap)
  local countWidth = pixel:Ceil(inner, count:GetStringWidth())
  -- Too long for its section (a column, a narrow window), it is cut short and its count kept. Its full name is
  -- on its header's tooltip.
  if section.width ~= nil then
    local room = math.max(1, pixel:Floor(inner, section.width - x - countGap - countWidth))
    if titleWidth > room and not self:titleFits(section) then
      section.titleWhole = title:GetStringWidth()
      titleWidth = room
      title:SetWidth(room)
      section.titleCut = true
    end
  end
  local countX = x + titleWidth + countGap
  count:ClearAllPoints()
  pixel:Point(count, "TOPLEFT", inner, "TOPLEFT", countX, y - pixel:Floor(inner, (titleHeight - fontHeight(count)) / 2))
  local lineX = countX + countWidth + pixel:Snap(inner, S.LineGap)
  local lineY = y - pixel:Floor(inner, (titleHeight - line:GetHeight()) / 2)
  line:ClearAllPoints()
  line:SetPoint("TOPLEFT", inner, "TOPLEFT", lineX, lineY)
  line:SetPoint("TOPRIGHT", inner, "TOPRIGHT", 0, lineY)
  -- No room left after its title and count: anchored past its section's edge, it would draw backwards.
  if S.Line then
    line:SetShown(section.width == nil or lineX + pixel:Length(inner, LINE_MIN) <= section.width)
  end
end

-- placeHeader lays a section's header out on the grid it is drawn on (docs/next-pixel-perfect.md): the line's
-- thickness, the title row, the header's height and the cells under it, all in whole pixels. Again when the
-- section is laid out (LayoutSection): seated in a dock card it is drawn at the card's scale.
---@private
---@param section NextSection
function canvasProto:placeHeader(section)
  local spec = style.Theme.Sections.Line
  if spec then
    pixel:Height(section.line, spec.Size)
  end
  self:placeTitleRow(section)
  section.cells:ClearAllPoints()
  pixel:Point(section.cells, "TOPLEFT", section.inner, "TOPLEFT", 0, -style.SECTION_HEADER)
  pixel:Height(section.header, style.SECTION_HEADER)
  -- Its art may be shorter than its row (Sections.Header.Height, from the row's top), so a bar leaves room above the
  -- cells (reported with the Make It So theme: a bar as tall as its row sat right on the first row of icons).
  local art = style.Theme.Sections.Header
  pixel:Height(section.row, art and art.Height or style.SECTION_HEADER)
  pixel:Height(section.rowArea, art and art.Height or style.SECTION_HEADER)
  -- Pieced art rounds its caps on the grid it is painted on, and a dock card draws its section on another.
  local unit = pixel:Unit(section.rowArea)
  if art ~= nil and unit ~= section.rowFillUnit then
    section.rowFillUnit = unit
    section.rowFill:Paint(art)
  end
end

function canvasProto:newSection()
  local frame = CreateFrame("Frame", nil, self.frame)
  local inner = CreateFrame("Frame", nil, frame)
  inner:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  local title = inner:CreateFontString(nil, "OVERLAY")
  local count = inner:CreateFontString(nil, "OVERLAY")
  local line = inner:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(1, 1, 1, 1)
  title:SetWordWrap(false)
  local row = inner:CreateTexture(nil, "BACKGROUND")
  local rowArea = CreateFrame("Frame", nil, inner)
  rowArea:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, 0)
  rowArea:SetPoint("TOPRIGHT", inner, "TOPRIGHT", 0, 0)
  row:Hide()
  local cells = CreateFrame("Frame", nil, inner)
  ---@type NextSection
  local section = {
    name = "", kind = "category", frame = frame, inner = inner, title = title, count = count,
    line = line, row = row, rowArea = rowArea, rowFill = fills:Wrap(row, rowArea), cells = cells, entries = {},
    isNew = true, rise = 0, y = 0, height = 0,
  }
  section.header = self:newHeader(section)
  self:styleSection(section)
  return section
end


function canvasProto:newHeader(section)
  local header = CreateFrame('Button',nil,section.inner)
  header:SetPoint('TOPLEFT',section.inner,'TOPLEFT',0,0)
  header:SetPoint('TOPRIGHT',section.inner,'TOPRIGHT',0,0)
  section.highlight = header:CreateTexture(nil,'HIGHLIGHT')
  section.highlight:SetAllPoints(header)
  section.highlight:SetColorTexture(1,1,1,1)
  return header
end


function panelProto:styleContent()
  local scroll = self.scroll
  local leftPad, rightPad = self:SidePads()
  scroll.frame:ClearAllPoints()
  pixel:Point(scroll.frame, "TOPLEFT", self.body, "TOPLEFT", leftPad, -style.CONTENT_TOP)
  pixel:Point(scroll.frame, "BOTTOMRIGHT", self.body, "BOTTOMRIGHT", -rightPad, self:ContentBottom())
  style:SetFont(self.emptyText, style.Theme.Footer.EmptyFont)
  -- Across the scroll area, centered in it (by the client): anchored by its middle it would sit between
  -- two pixels on an area an odd number of pixels wide (docs/next-pixel-perfect.md).
  local empty = self.emptyText
  empty:ClearAllPoints()
  pixel:Point(empty, "TOPLEFT", scroll.frame, "TOPLEFT", 0, -style.EMPTY_TOP)
  pixel:Point(empty, "TOPRIGHT", scroll.frame, "TOPRIGHT", 0, -style.EMPTY_TOP)
  empty:SetJustifyH("CENTER")
end


  function panelProto:BuildOwned()
    local frame = self.frame
    frame:RegisterEvent('DISPLAY_SIZE_CHANGED')
    frame:RegisterEvent('UI_SCALE_CHANGED')
    frame:SetScript('OnEvent',function()
      if self.view.shown and self.active and self.view.contract.design=='next' then
        self.view.transitions:Settle();self.view.motion:Cancel()
        self:Render(self.view.display,self.view.contract)
        self.view.transitions.rest=self.view.transitions:Capture()
      end
    end)
    frame:SetFrameStrata('HIGH')
    frame:SetFrameLevel(PANEL_LEVEL)
    self.body = CreateFrame('Frame', nil, frame)
    self.overlay = CreateFrame('Frame', nil, frame)
    self.overlay:SetAllPoints(frame)
    self.overlay:SetFrameLevel(frame:GetFrameLevel() + OVERLAY_LEVEL)
    self.overlay:EnableMouse(false)
    self.fill = frame:CreateTexture(nil, 'BACKGROUND')
    self.feather = frame:CreateTexture(nil, 'BACKGROUND')
    self.feather:SetColorTexture(1,1,1,1)
    self.outerFeather = frame:CreateTexture(nil, 'BACKGROUND')
    self.outerFeather:SetColorTexture(1,1,1,1)
    self.outerFeather:Hide()
    self.wash = frame:CreateTexture(nil, 'BORDER')
    self.wash:SetColorTexture(1,1,1,1)
    self.washKey = 'Default'
    self.edges = {}
    for index, side in ipairs({'TOP','BOTTOM','LEFT','RIGHT'}) do
      local edge = frame:CreateTexture(nil, 'BORDER', nil, 1)
      edge:SetColorTexture(1,1,1,1)
      if index <= 2 then
        edge:SetPoint(side..'LEFT', self.body, side..'LEFT', 0, 0)
        edge:SetPoint(side..'RIGHT', self.body, side..'RIGHT', 0, 0)
      else
        edge:SetPoint('TOP'..side, self.body, 'TOP'..side, 0, 0)
        edge:SetPoint('BOTTOM'..side, self.body, 'BOTTOM'..side, 0, 0)
      end
      self.edges[index] = edge
    end
    self.edgeOutlines = controls:CreateOutlines(frame, 'BORDER', 1, self.body)
    self.dropGlow = frame:CreateTexture(nil, 'BORDER')
    self.dropGlow:SetAllPoints(self.body)
    self.dropGlow:SetColorTexture(1,1,1,1)
    self.dropGlow:SetAlpha(0)
    self.dropGlow:Hide()
    self.frameArt = nextFrameArt:Create(frame, self.body, self.overlay)
    self.ornaments = nextOrnaments:Create(self)
    self.glass = primitives.glass:Create(self)
    self.rain=primitives.rain:Create(self)
    self.snow=primitives.snow:Create(self)
    self.threads=primitives.threads:Create(self)
    self.bats=primitives.bats:Create(self)
    for _,name in ipairs({'rain','snow','threads','bats','glass'})do
      local effect=self[name]
      local start,stop=effect.Start,effect.Stop
      local owner=self
      function effect:Start()
        self.ownedSerial=(self.ownedSerial or 0)+1
        local serial=self.ownedSerial
        self.onUpdate=function(_,elapsed)
          if self.ownedSerial==serial and self.running and owner.active~=false and (owner.view.shown or (name=='bats' and owner.view.closing and owner.view.transitions.exoticFamily=='bats'))then self:Step(elapsed)end
        end
        return start(self)
      end
      function effect:Stop()
        self.ownedSerial=(self.ownedSerial or 0)+1
        return stop(self)
      end
    end
    self.title = self.overlay:CreateFontString(nil, 'OVERLAY')
    self.title:SetFontObject(GameFontNormal) -- seed before early text; style remains authoritative
    self.titleText = 'Bank — Offline'
    self.title:SetText(self.titleText)
    self.legacyTitle=self.view.parityWidgets.title
    self.view.parityWidgets.title:Hide()
    self.view.parityWidgets.title = self.title
    self.ghosts, self.ghostPool = {}, {}
    self.cloud = {puffs={}, pool={}, time=0, swell=0, join=frame:CreateTexture(nil,'ARTWORK',nil,1)}
    self.ribbonLines, self.ribbonPool = {}, {}
    self.ribbonLength = style.RIBBON_LENGTH
    self.spark = frame:CreateTexture(nil,'OVERLAY')
    self.spark:SetAlpha(0)
    self:BuildHeaderEffects()
    self.titleGlow = frame:CreateTexture(nil,'ARTWORK')
    self.titleGlow:SetAlpha(0)
    self.itemDropGlow = frame:CreateTexture(nil,'ARTWORK')
    self.itemDropGlow:SetAlpha(0)
    self.titleButton = CreateFrame('Button', nil, self.overlay)
    self.titleButton:RegisterForClicks('LeftButtonUp','RightButtonUp')
    self.titleButton:SetScript('OnClick', function(_,which) if which=='RightButton'then self.view:OpenSort()else self.view:OpenControls()end end)
    self.titleButton:SetScript('OnEnter', function()if self.view.shown then self:lightTitle(true)end end)
    self.titleButton:SetScript('OnLeave', function()if self.view.shown then self:lightTitle(false)end end)
    self.rail = frame:CreateTexture(nil, 'BACKGROUND', nil, 7)
    self.menuHolder = CreateFrame('Frame', nil, frame)
    self.menuHolder:Hide()
    self.menuButton = nextMenuButton:Create(self)
    self.menuButton.frame:SetScript('OnClick', function() self.view:OpenControls() end)
    local widgets = self.view.parityWidgets
    local entries = {
      {key='closeButton', icon='closeButton', widget=widgets.close},
      {key='settingsButton', icon='settingsButton', widget=widgets.settings},
      {key='bankTabsButton', icon='bankTabsButton', widget=widgets.mode},
      {key='anchorButton', icon='anchorButtonFree'},
    }
    for _, entry in ipairs(entries) do
      local button = entry.widget or CreateFrame('Button', nil, frame)
      if button.label then button.label:Hide() end
      button.offlineLegacy=entry.widget~=nil
      button.key = entry.key
      button.iconKey = entry.icon
      button:SetFrameLevel(self.overlay:GetFrameLevel() + 3)
      button.fill = button:CreateTexture(nil, 'BACKGROUND')
      button.fill:SetAllPoints(button)
      button.edge = controls:CreateEdge(button)
      button.icon = button:CreateTexture(nil, 'ARTWORK')
      button.highlight = button:CreateTexture(nil, 'ARTWORK', nil, 1)
      button.hover = false
      button:SetScript('OnEnter', function() if self.active and self.view.shown and self.view.contract.design=='next' then button.hover=true; self:PaintHeaderIcon(button) end end)
      button:SetScript('OnLeave', function() if self.active and self.view.shown and self.view.contract.design=='next' then button.hover=false;button.pressed=false;self:PaintHeaderIcon(button) end end)
      button:SetScript('OnMouseDown', function() if self.active and self.view.shown and self.view.contract.design=='next' then button.pressed=true;self:PaintHeaderIcon(button) end end)
      button:SetScript('OnMouseUp', function() if self.active and self.view.shown and self.view.contract.design=='next' then button.pressed=false;self:PaintHeaderIcon(button) end end)
      button.offlineNextScripts={}
      for _,event in ipairs({'OnEnter','OnLeave','OnMouseDown','OnMouseUp'})do button.offlineNextScripts[event]=button:GetScript(event)end
      if entry.key=='anchorButton' then
        button:SetEnabled(true);button:SetScript('OnClick',function()self.view:CycleAnchor()end)
      end
      self.headerButtons[#self.headerButtons+1] = button
    end
    widgets.category:Hide()
    self.searchBox = {frame=CreateFrame('Frame',nil,frame), textBox=widgets.search}
    local edit = widgets.search
    edit:SetParent(self.searchBox.frame)
    edit:SetAllPoints(self.searchBox.frame)
    edit.Left = edit:CreateTexture(nil,'BACKGROUND')
    edit.Middle = edit:CreateTexture(nil,'BACKGROUND')
    edit.Right = edit:CreateTexture(nil,'BACKGROUND')
    edit.searchIcon = edit:CreateTexture(nil,'ARTWORK')
    edit.searchIcon:SetAtlas('common-search-magnifyingglass')
    edit.Instructions = edit:CreateFontString(nil,'OVERLAY')
    edit.Instructions:SetFontObject(GameFontNormal) -- BuildClientSearch applies active help font
    edit.Instructions:SetText('Search saved bank')
    self.view:BuildClientSearch()
    self.searchFill = self.searchBox.frame:CreateTexture(nil,'BACKGROUND')
    self.searchFill:SetAllPoints(self.searchBox.frame)
    self.searchEdges = {}
    local edge = controls:CreateEdge(self.searchBox.frame)
    for index,side in ipairs({'TOP','BOTTOM','LEFT','RIGHT'})do
      local texture=edge[({'Top','Bottom','Left','Right'})[index]]
      texture:SetColorTexture(1,1,1,1)
      if index<=2 then
        texture:SetPoint(side..'LEFT',self.searchBox.frame,side..'LEFT',0,0)
        texture:SetPoint(side..'RIGHT',self.searchBox.frame,side..'RIGHT',0,0)
      else
        texture:SetPoint('TOP'..side,self.searchBox.frame,'TOP'..side,0,0)
        texture:SetPoint('BOTTOM'..side,self.searchBox.frame,'BOTTOM'..side,0,0)
      end
      self.searchEdges[index]=texture
    end
    self.searchOutlines = edge.outlines
    self.templateFill = self.searchBox.frame:CreateTexture(nil,'BACKGROUND')
    self.template = primitives.fills:Wrap(self.templateFill,self.searchBox.frame)
    self:styleSearch() -- publisher initialization precedes any observable search hook
    for _, event in ipairs({'OnEnter','OnLeave','OnEditFocusGained','OnEditFocusLost','OnTextChanged'}) do
      edit:HookScript(event,function()
        if self.active~=true or not self.view.shown or self.view.contract.design~='next' then return end
        self.searchHover = event=='OnEnter' or (event~='OnLeave' and self.searchHover)
        edit.Instructions:SetShown(edit:GetText()=='')
        self:UpdateSearchLook(false)
      end)
    end
    self.scrollFrame = CreateFrame('Frame',nil,frame)
    self.scroll={frame=self.scrollFrame}
    self.emptyText=style:CreateText(frame,style.Theme.Footer.EmptyFont)
    self.emptyText:Hide()
    self.view.body:SetParent(self.scrollFrame)
    self.scrollbar = primitives.scrollbar:Create(self.scrollFrame,{AutoHide=true})
    self.scrollbar.ownerView=self.view
    local viewport = self.view
    local box = {}
    function box:GetDerivedScrollRange()return math.max(0,viewport.layout.height-viewport.body:GetHeight())end
    function box:GetDerivedScrollOffset()return viewport.offset or 0 end
    function box:GetVisibleExtent()return viewport.body:GetHeight()end
    function box:ScrollToOffset(value)viewport.offset=value;viewport:RenderVisible()end
    function box:SetScrollPercentage(value)self:ScrollToOffset(value*self:GetDerivedScrollRange())end
    function box:CalculatePanExtentPercentage()
      local step=math.max(1,math.min(viewport.body:GetHeight(),viewport.contract.style.layout.icon*3))
      return self:GetDerivedScrollRange()>0 and step/self:GetDerivedScrollRange() or 0
    end
    function box:ScrollInDirection(share,direction)
      local sign=direction==ScrollControllerMixin.Directions.Increase and 1 or -1
      self:ScrollToOffset(self:GetDerivedScrollOffset()+share*self:GetDerivedScrollRange()*sign)
    end
    self.scrollbar.box=box

    self.footerLine = frame:CreateTexture(nil,'ARTWORK')
    self.footerLine:SetColorTexture(1,1,1,1)
    self.freeText = widgets.footer
    self.legacyTabButtons=self.view.tabButtons
    self.tabs = self:BuildTabs()
    self.sectionRenderer = setmetatable({frame=self.view.body}, {__index=canvasProto})
    self.view.scroll:Hide()
  end



  local AMBIENT={'rain','snow','threads','bats'}
  -- Source-compatible geometry handoff for an owned Bats Begin. These are the
  -- actual currently painted UIParent-space bounds, including our uniform fit;
  -- no native placement/chain state or invented particle origins are read.
  function panelProto:BodyRect()
    local left,top=self.frame:GetLeft(),self.frame:GetTop()
    if left==nil or top==nil then return nil end
    local s=self.frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return (left+self:BodyLeft())*s,top*s,self.frame:GetHeight()*s,self:BodyWidth()*s,s
  end
  function panelProto:FillRect()
    local f=self.fill
    local left,top=f:GetLeft(),f:GetTop()
    if left==nil or top==nil then return nil end
    local s=self.frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return left*s,top*s,f:GetWidth()*s,f:GetHeight()*s
  end
  function panelProto:StyleAmbient(revision)
    if self.ambientGeneration~=revision then
      for _,name in ipairs(AMBIENT)do self[name]:Style()end
      self.ambientGeneration=revision
    else
      self.rain:Layout();self.snow:Layout();self.threads:Layout()
    end
  end
  function panelProto:StartAmbient()
    if self.ambientRunning then return end
    self.ambientRunning=true
    for _,name in ipairs(AMBIENT)do self[name]:Start()end
    -- Source Stop relies on its hidden parent for flakes. Semantic close is
    -- earlier than the owned finite close animation, so restore our hidden art.
    for _,f in ipairs(self.snow.flakes)do f.texture:SetShown(not f.away and not f.dormant)end
  end
  function panelProto:StopAmbient()
    if not self.rain then return end
    self.ambientRunning=false
    for _,name in ipairs(AMBIENT)do if not(name=='bats' and self.view.transitions.preparingFamily=='bats')then self[name]:Stop()end end
    for _,f in ipairs(self.snow.flakes)do f.texture:Hide()end
    if not self.view.transitions.preparingFamily then for _,t in ipairs(self.threads.threads)do for _,line in ipairs(t.lines)do line:Hide()end end end
    -- Begin/run is handed to the selected finite close; ordinary ambient
    -- teardown never creates a close run on its own.
    if not self.view.transitions.keepFinite and self.view.transitions.preparingFamily~='bats' then self.primitives.bats:Init()end
  end
  function panelProto:StopInput()
    self.widthFitEpoch=(self.widthFitEpoch or 0)+1;self.widthFitQueued=false
    self:StopHeaderEffects();self:StopAmbient()
    self.ornaments:Stop();self.glass:Stop()
    if self.viewportMessage then self.viewportMessage:Hide() end
    -- Clear passive pooled state; closed callbacks stay fenced.
    -- Reopening Style repaints, without restarting work during finite close.
    self.scrollbar.hovered=false
    self.scrollbar:StopDrag()
    self.scrollbar:StopFade(true)
    self.titleGlow:SetAlpha(0)
    if self.tabs then
      tween:Stop(self.tabs.indicator)
      for _,tab in ipairs(self.tabs.tabs)do
        tween:Stop(tab);tween:Stop(tab.widthKey);tab.widthFrom=nil;tab.slide=0;tab.hovered=false;self.tabs:place(tab);self.tabs:paint(tab)
      end
    end
    for _,button in ipairs(self.headerButtons)do
      button.hover=false
      button.pressed=false
      self:PaintHeaderIcon(button)
    end
  end

  function panelProto:Deactivate()
    if self.active == false then return end
    self.active = false
    self.fitMultiplier = 1
    pixel.fitMultiplier = 1
    self.view.viewportFit = nil
    self.frame:SetScale(1)
    self:StopInput()
    self.view:ClearTooltip()
    for _, region in ipairs({self.body,self.overlay,self.fill,self.feather,self.outerFeather,
      self.wash,self.rail,self.dropGlow,self.spark,self.titleGlow,self.itemDropGlow,
      self.footerLine,self.searchBox.frame,self.scrollFrame,self.menuButton.frame,self.emptyText}) do region:Hide() end
    for _, edge in ipairs(self.edges) do edge:Hide() end
    controls:ShowOutlines(self.edgeOutlines,false)
    self.frameArt:Apply(nil)
    self.glass:Hide()
    for _, piece in ipairs(self.ornaments.pieces) do piece.texture:Hide() end
    for _, list in ipairs({self.cloud.pool,self.ribbonPool,self.ghostPool}) do
      for _, region in ipairs(list) do region:Hide() end
    end
    self.cloud.join:Hide()
    self.view.parityWidgets.title = self.legacyTitle
    self.legacyTitle:Show()
    self.view.body:SetParent(self.frame)
    local edit=self.searchBox.textBox
    edit:SetParent(self.frame)
    for _, region in ipairs({edit.Left,edit.Middle,edit.Right,edit.Instructions,edit.searchIcon,edit.clearButton})do region:Hide()end
    for _, button in ipairs(self.headerButtons)do
      button.fill:Hide();button.icon:Hide();button.highlight:Hide();controls:PaintEdge(button.edge,nil)
      if button.offlineLegacy then button:SetParent(self.frame);button.label:Show()else button:Hide()end
    end
    self.view.parityWidgets.category:Show()
    self.view.tabButtons=self.legacyTabButtons
    self.view.rail:Show()
    for _, section in pairs(self.sections)do section.frame:Hide()end
  end

  function panelProto:Activate()
    self.active = true
    self.body:Show();self.overlay:Show();self.fill:Show();self.scrollFrame:Show()
    self.view.parityWidgets.title=self.title
    self.legacyTitle:Hide()
    self.view.body:SetParent(self.scrollFrame)
    local edit=self.searchBox.textBox
    edit:SetParent(self.searchBox.frame)
    edit:SetAllPoints(self.searchBox.frame)
    self.searchBox.frame:Show();edit.searchIcon:Show()
    self.view:ClientSearchState()
    edit.Instructions:SetShown(edit:GetText()=='')
    for _,button in ipairs(self.headerButtons)do
      button:ClearNormalTexture();button:ClearPushedTexture();button:ClearHighlightTexture();button:ClearDisabledTexture()
      for event,handler in pairs(button.offlineNextScripts)do button:SetScript(event,handler)end
      button:Show();if button.label then button.label:Hide()end
    end
    self.view.parityWidgets.category:Hide()
    self.view.rail:Hide()
  end

  function panelProto:Geometry()
    local frame, small = self.frame, self:IsSmall()
    frame:SetScale(self:Scale())
    local unit = self:PixelUnit()
    local width, height
    if small then
      if self.view.sizing then width,height=frame:GetSize();self.restingWidth=width
      else width, height, self.restingWidth = self:SmallSize()end
      self.smallWidth, self.smallHeight = width, height
    else
      local top, bottom = self:DockInsets()
      width = math.min(pixel:FloorIn(unit,UIParent:GetWidth()),pixel:LengthIn(unit,style.WIDTH))
      height = pixel:FloorIn(unit,UIParent:GetHeight()-top-bottom)
      self.fullBodyWidth = math.max(unit,width-pixel:SnapIn(unit,style.FEATHER))
      self.fitsTitle = self.fullBodyWidth < style.BODY_WIDTH - 1e-6
      frame:ClearAllPoints()
      pixel:Point(frame,'TOPLEFT',UIParent,'TOPLEFT',0,-top)
    end
    width = self.viewportWidth or width
    height = self.viewportHeight or height
    if small then
      self.smallWidth, self.smallHeight, self.restingWidth = width, height, self.viewportWidth or self.restingWidth
    else
      self.fullBodyWidth = math.max(unit,width-pixel:SnapIn(unit,style.FEATHER))
      self.fitsTitle = self.fullBodyWidth < style.BODY_WIDTH - 1e-6
    end
    frame:SetSize(width,height)
    frame:SetMovable(small)
    local left = small and 0 or self.side=='RIGHT' and pixel:SnapIn(unit,style.FEATHER) or 0
    local right = small and 0 or self.side=='LEFT' and pixel:SnapIn(unit,style.FEATHER) or 0
    self.body:ClearAllPoints()
    self.body:SetPoint('TOPLEFT',frame,'TOPLEFT',left,0)
    self.body:SetPoint('BOTTOMRIGHT',frame,'BOTTOMRIGHT',-right,0)
    frame:SetHitRectInsets(left,right,0,0)
    local a,b,c,d = self:FillInsets()
    self.fill:ClearAllPoints()
    self.fill:SetPoint('TOPLEFT',frame,'TOPLEFT',left+a,-c)
    self.fill:SetPoint('BOTTOMRIGHT',frame,'BOTTOMRIGHT',-right-b,d)
    self.wash:ClearAllPoints()
    self.wash:SetPoint('TOPLEFT',frame,'TOPLEFT',left,0)
    self.wash:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-right,0)
    if not small then
      local reach=pixel:Length(frame,style.OVERREACH)
      self.fill:SetPoint('TOPLEFT',frame,'TOPLEFT',-reach,-c)
      self.wash:SetPoint('TOPLEFT',frame,'TOPLEFT',-reach,0)
    end
    self.outerFeather:Hide() -- independent panel, never native chain/dock registration
    self.feather:SetShown(not small)
    if not small then self.feather:ClearAllPoints();self:growFeather(0) end
    local shown = self:EdgeAlphaFor(small)>0
    for _, edge in ipairs(self.edges) do edge:SetShown(shown) end
    controls:ShowOutlines(self.edgeOutlines,shown)
    self:shapeCorners()
    self.ornaments:Layout()
    local leftPad,rightPad = self:SidePads()
    self.scrollFrame:ClearAllPoints()
    pixel:Point(self.scrollFrame,'TOPLEFT',self.body,'TOPLEFT',leftPad,-style.CONTENT_TOP)
    pixel:Point(self.scrollFrame,'BOTTOMRIGHT',self.body,'BOTTOMRIGHT',-rightPad,self:ContentBottom())
    local viewport = self.view.body
    viewport:ClearAllPoints()
    pixel:Point(viewport,'TOPLEFT',self.scrollFrame,'TOPLEFT',14,0)
    pixel:Point(viewport,'BOTTOMRIGHT',self.scrollFrame,'BOTTOMRIGHT',-14,0)
    viewport:SetClipsChildren(true)
    self.scrollbar:Style()
    if small then self:ClampOwnedPosition() end
  end

function panelProto:TabReach()
  local rail = self.tabs
  local widest = rail:Width()
  if style.TAB_WIDTH_POLICY=='uniform' then
    -- Owned viewport fitting must cover the source's width glide envelope,
    -- not only its smaller destination when a retained label shrinks.
    for _,tab in ipairs(rail.tabs)do widest=math.max(widest,tab.button:GetWidth(),tab.widthFrom or 0)end
  end
  if not rail.frame:IsShown() or widest == 0 then
    return style.RAIL_OUT
  end
  return style.RAIL_OUT + widest + style.TAB_HOVER
end


  function panelProto:ClampOwnedPosition()
    local frame = self.frame
    local scale = self:Scale() * (self.fitMultiplier or 1)
    local sw,sh = UIParent:GetWidth(),UIParent:GetHeight()
    local left,top = frame:GetLeft(),frame:GetTop()
    if not left or not top then return end
    local x,y = left*scale,top*scale
    local reach = pixel:Ceil(UIParent,self:TabReach()*scale)
    local far = sw-frame:GetWidth()*scale
    x = math.max(0,math.min(far,math.min(far-reach,x)))
    y = math.max(frame:GetHeight()*scale,math.min(sh,y))
    frame:ClearAllPoints()
    if (self.fitMultiplier or 1)<1 then
      frame:SetPoint('TOPLEFT',UIParent,'BOTTOMLEFT',x/scale,y/scale)
    else
      pixel:Point(frame,'TOPLEFT',UIParent,'BOTTOMLEFT',x/scale,y/scale)
    end
  end

  function panelProto:StyleCell(button,item)
    if self.itemStyleSkin~=self.skin then
      self.itemStyleSkin=self.skin
      self.itemStyle=ns.OfflineClassic.Primitives(self.skin,self.skin.next.itemFonts)
      self.itemStyle.elements.itemSnap={
        Offset=function(region,value)return pixel:Snap(region,value)end,
        Length=function(region,value)return pixel:Length(region,value)end,
        Unit=function(region)return pixel:Unit(region)end,
        Text=function(region)return pixel:TextOffset(region)end,
      }
    end
    local known=item and item.metadata and item.metadata.known.rarity
    return ns.OfflineClassic.StyleCell(self.view,self.itemStyle,self.skin.next.itemButton,button,known and item or nil)
  end

  function panelProto:UpdateScroll()
    local view, bar = self.view, self.scrollbar
    local height,total = view.body:GetHeight(),view.layout.height
    local range = math.max(0,total-height)
    local previous=bar.percentage
    bar.visible = total>0 and math.min(1,height/total) or 1
    bar.percentage = range>0 and view.offset/range or 0
    if bar.frame:IsShown()~=(range>.5)then bar.frame:SetShown(range>.5)end
    if previous~=bar.percentage then bar:WakeFade(true)end
    bar:Raise()
    bar:Layout()
  end

  local FIT_NOTICE = '\nOwned presentation scaled to fit viewport; configured native settings are unchanged.'

  local function positive(value)
    return type(value)=='number' and value>0 and value<math.huge
  end

  function panelProto:ViewportUnavailable()
    self.viewportIncompatible = true
    self:StopInput()
    self.view.viewportFit = {incompatible=true}
    self.scrollbar:StopDrag()
    self.view:ClearTooltip()
    self.view.switching = true
    self.frame:Hide()
    self.view.switching = false
    if not self.viewportMessage then
      local frame = CreateFrame('Frame',nil,UIParent)
      frame:SetFrameStrata('DIALOG')
      frame.text = frame:CreateFontString(nil,'OVERLAY')
      style:SetFont(frame.text,style.Theme.Footer.Font)
      frame.text:SetAllPoints(frame)
      frame.text:SetText('Viewport incompatible: owned bank cannot fit safely')
      self.viewportMessage = frame
    end
    local width,height = UIParent:GetWidth(),UIParent:GetHeight()
    if positive(width) and positive(height) then
      self.viewportMessage:SetSize(math.min(240,width),math.min(50,height))
      self.viewportMessage:SetPoint('CENTER',UIParent,'CENTER')
      self.viewportMessage:Show()
    else
      self.viewportMessage:Hide()
    end
  end

  -- Exceptional owned geometry only. Do not alter the admitted contract,
  -- configured scale, font recipes, native profile, or persisted preferences.
  function panelProto:PrepareViewport()
    self.viewportWidth,self.viewportHeight = nil,nil
    local width,height,scale = UIParent:GetWidth(),UIParent:GetHeight(),self:Scale()
    local minimumWidth,minimumHeight = self:MinWidth(),self:MinHeight()
    if (minimumWidth+self:TabReach())*scale>width or minimumHeight*scale>height then
      self.viewportWidth = self:IsSmall() and minimumWidth or math.max(style.WIDTH,minimumWidth)
      self.viewportHeight = self:IsSmall() and minimumHeight or math.max(minimumHeight,height/scale)
    end
  end

  function panelProto:FitViewport()
    local frame,scale = self.frame,self:Scale()
    local width,height = frame:GetWidth()+self:TabReach(),frame:GetHeight()
    local multiplier = math.min(1,UIParent:GetWidth()/(width*scale),UIParent:GetHeight()/(height*scale))
    local effective = scale*multiplier*UIParent:GetEffectiveScale()
    local pixelFactor = PixelUtil.GetPixelToUIUnitFactor()
    local hit = math.min(style.HEADER_BUTTON,style.TAB_HEIGHT,self.content:CellWidth())
    if not positive(multiplier) or not positive(effective) or not positive(pixelFactor)
      or hit*effective/pixelFactor<1 then return self:ViewportUnavailable() end
    -- Scale the entire already-painted owned tree. Compensate pixel snapping
    -- in later owned callbacks so this remains uniform, not font/tab compression.
    self.fitMultiplier = multiplier
    pixel.fitMultiplier = multiplier
    local ok = pcall(frame.SetScale,frame,scale*multiplier)
    if not ok or not positive(frame:GetEffectiveScale()) then return self:ViewportUnavailable() end
    if self:IsSmall() or multiplier<1 then self:ClampOwnedPosition() end
    self.view.viewportFit = {multiplier=multiplier,scaled=multiplier<1}
    if multiplier<1 then
      self.view.widgets.notice:SetText(self.view.widgets.notice:GetText()..FIT_NOTICE)
    end
  end

  function panelProto:Render(display, nextContract)
    local view = self.view
    self.rendering = true
    local notice = view.widgets.notice:GetText()
    if notice:sub(-#FIT_NOTICE)==FIT_NOTICE then view.widgets.notice:SetText(notice:sub(1,-#FIT_NOTICE-1)) end
    self.fitMultiplier = 1
    pixel.fitMultiplier = 1
    self.viewportIncompatible = false
    view.viewportFit = nil
    if self.viewportMessage then self.viewportMessage:Hide() end
    if not positive(UIParent:GetWidth()) or not positive(UIParent:GetHeight()) or not positive(self:Scale()) or not positive(UIParent:GetEffectiveScale()) or not positive(PixelUtil.GetPixelToUIUnitFactor()) then
      self.rendering = false
      return self:ViewportUnavailable()
    end
    self:Activate()
    for _,button in ipairs(self.headerButtons)do if button.key=='anchorButton'then
      button:SetShown(nextContract.settings.next.size=='small')
      self:SetHeaderIcon(button,({free='anchorButtonFree',shown='anchorButtonShown',locked='anchorButtonLocked'})[view:AnchorState()])
    end end
    if view.shown then self.frame:Show() end
    self.sourceVersion=nextContract.sourceVersion
    if self.skin ~= nextContract.style then
      primitives:Update(nextContract)
      self.skin = nextContract.style
    end
    self.size = nextContract.settings.next.size
    self.frame:SetScale(self:Scale())
    self.freeText:SetText(display.status=='ready' and (display.counts.snapshotUnits .. ' saved units') or 'Saved bank units unavailable')
    self:styleBody()
    self:DrawTabs(display)
    self.title:SetWidth(0)
    style:SetFont(self.title,style.Theme.Header.Title.Font)
    self:measureTitle()
    local function measure(width, renderedWidth, commit)
      self.textWidths = {}
      for _, section in ipairs(display.sections) do
        local title = view.measure
        style:SetFont(title,style.Theme.Sections.TitleFont)
        title:SetWidth(0);title:SetText(section.title)
        local titleWidth = pixel:Ceil(view.body,title:GetStringWidth())
        style:SetFont(title,style.Theme.Sections.CountFont)
        title:SetText(tostring(section.cellCount))
        self.textWidths[section.key] = pixel:Snap(view.body,style.Theme.Sections.Title.X)+titleWidth
          +pixel:Snap(view.body,style.Theme.Sections.CountGap)+pixel:Ceil(view.body,title:GetStringWidth())
      end
      return ns.OfflineLayout.Build(display,nextContract,math.max(1,renderedWidth or width),self.textWidths,math.max(1,width),view.retainedLayout,not commit)
    end
    self.frame:SetScale(self:Scale())
    self.content = measure(style.GRID_WIDTH)
    -- FitWidth invokes actual native NameCells over the same owned sections.
    local logicalWidth = self:IsSmall() and (view.sizing and self.frame:GetWidth() or self:FittedWidth()) or style.BODY_WIDTH
    self.content = measure(logicalWidth-self:ContentRoom())
    self.contentHeight = self.content.height
    self:PrepareViewport()
    self:Geometry()
    -- Rebind the rail against the actual new logical height, not the old frame.
    self:DrawTabs(display)
    self:StyleAmbient(nextContract.revision.theme)
    if self.glassGeneration~=nextContract.revision.theme then
      self.glass:Style();self.glassGeneration=nextContract.revision.theme
    else self.glass:Layout()end
    self:styleContent()
    local emptyMessages={loading='Loading saved bank',dependency='Saved-bank provider unavailable',missing='No saved bank snapshot',error='Saved-bank data unavailable',empty='Known-empty cached selection',partial='Saved-bank data is incomplete'}
    self.emptyText:SetText(emptyMessages[display.status] or 'Nothing here yet')
    self.emptyText:SetShown(#display.sections==0)
    local sameEffects=self.effectGeneration==nextContract.revision.theme
    local pose
    if sameEffects and self.headerMotion.tween:IsPlaying(self.spark)then
      pose={self.spark:GetPoint()};pose.w,pose.h=self.spark:GetSize()
    end
    self:styleHeader()
    if pose then
      self.spark:ClearAllPoints();self.spark:SetPoint(unpack(pose));self.spark:SetSize(pose.w,pose.h)
    end
    if not sameEffects then
      self:styleSparkles();self.effectGeneration=nextContract.revision.theme
      if view.transitions.scheduleBurst and view.shown and not view.transitions.pendingOpen then view.transitions:scheduleBurst()end
      -- Original ApplyStyle restarts enabled emitters while already shown;
      -- Start only attaches the driver and does not reset particle age/debt.
      if self.effectsRunning then for field in pairs(EMITTERS)do self[field]:Start()end end
    end
    self:styleSearch()
    self.searchBox.frame:SetShown(nextContract.settings.shared.inBagSearch)
    if style.Theme.Search.Template then
      self.template:Paint(style.Theme.Controls.Input.Fill)
    else
      self.template:Paint(nil)
    end
    self:styleFooter()
    self.ribbonLength = pixel:Length(self.frame,self:RibbonBase())
    for _,line in ipairs(self.ribbonLines)do line:SetWidth(self.ribbonLength)end
    local layoutWidth = (self:IsSmall() and self.restingWidth or self:BodyWidth())-self:ContentRoom()
    view.layout = measure(layoutWidth,view.body:GetWidth(),true)
    view.contentWidth = view.body:GetWidth()
    view.display = display
    view:RenderVisible()
    self:UpdateScroll()
    local status = view.parityWidgets.status
    style:SetFont(status,style.Theme.Footer.Font)
    status:ClearAllPoints()
    pixel:Point(status,'BOTTOMRIGHT',self.body,'BOTTOMRIGHT',-style.PAD,2)
    status:SetText(display.status .. ' · Offline (?)')
    view.statusHit:SetAllPoints(status)
    local oldScale = self.lastFitScale
    view:UpdateControls()
    self:FitViewport()
    if not self.viewportIncompatible then
      for _,cell in ipairs(view.cells)do view:RefreshCellBinding(cell)end
      if view.shown then
        if not self.ornaments.running then self.ornaments:Start()end
        if not self.glass.running then self.glass:Start()end
        self:StartHeaderEffects();self:StartAmbient()
      end
    end
    self.lastFitScale = self.frame:GetEffectiveScale()
    if oldScale and oldScale~=self.lastFitScale then view:ClearTooltip() end
    if self.fitMultiplier<1 then status:SetText(display.status .. ' · scaled to fit · Offline (?)') end
    self.rendering = false
  end

local railProto={}
local function accentColor(accent)
  local T = style.Theme.Tabs
  if accent == nil then
    return style:RGBA(T.Indicator and T.Indicator.Color or "Gold")
  end
  if type(accent) == "string" then
    return style:RGBA(T.Accents[accent] or accent)
  end
  return style:RGBA(accent)
end


function railProto:styleRail()
  local frame, body = self.frame, self.body
  frame:ClearAllPoints()
  if self.side == "LEFT" then
    pixel:Point(frame, "TOPLEFT", body, "TOPRIGHT", style.RAIL_OUT, -style.CONTENT_TOP)
  else
    pixel:Point(frame, "TOPRIGHT", body, "TOPLEFT", -style.RAIL_OUT, -style.CONTENT_TOP)
  end
  if style.TAB_WIDTH_POLICY=='uniform' then pixel:Height(frame,1)
  else pixel:Size(frame, style.TAB_MAX_WIDTH, 1)end
  local bar = style.Theme.Tabs.Indicator
  pixel:Size(self.indicator, bar and bar.Width or 0, style.TAB_HEIGHT)
  -- A bar of art or of a color, tinted by the selected tab's accent as it is selected (Select).
  if style:IsArt(bar) then
    style:Paint(self.indicator, bar)
  else
    self.indicator:SetTexCoord(0, 1, 0, 1)
    self.indicator:SetColorTexture(1, 1, 1, 1)
  end
end

function railProto:styleTab(tab)
  local button, text, icon = tab.button, tab.text, tab.icon
  pixel:Height(button, style.TAB_HEIGHT)
  local glow = style.Theme.Tabs.Glow
  if glow then
    -- A texture's alpha is its vertex color's (NextPanel:paintEdges): colored, it keeps what it shows.
    local alpha = tab.glow:GetAlpha()
    local r, g, b = style:RGBA(glow.Color)
    tab.glow:SetVertexColor(r, g, b)
    tab.glow:SetAlpha(alpha)
    tab.glow:SetBlendMode(glow.BlendMode or "ADD")
  else
    tween:Stop(tab.glow)
    tab.glow:Hide()
  end
  pixel:Size(icon, style.TAB_ICON, style.TAB_ICON)
  text:SetJustifyH(self.side == "LEFT" and "LEFT" or "RIGHT")
  self:placeContent(tab)
end

function railProto:placeContent(tab)
  local button, text, icon = tab.button, tab.text, tab.icon
  -- As wide as its text in the font it has now. The client keeps the width a font string took when its text was set
  -- through a later font change and cuts text past it (Blizzard sets the width to 0 and the text again,
  -- QuestLogTitleButton_Resize; sonata.md 3c): a selected tab's font, wider by its shadow, cut "Backpack" short
  -- (reported in game).
  text:SetWidth(0)
  text:SetText(text:GetText())
  text:SetWidth(math.ceil(text:GetStringWidth()) + 1)
  local height = button:GetHeight()
  local pad, gap = pixel:Snap(button, style.TAB_PADDING), pixel:Snap(button, style.TAB_ICON_GAP)
  local _, fontHeight = text:GetFont()
  local textTop = -pixel:Floor(button, (height - (fontHeight or 0)) / 2)
  local iconTop = -pixel:Floor(button, (height - icon:GetHeight()) / 2)
  local textX = pad
  if icon:IsShown() then
    textX = pad + pixel:Length(button, style.TAB_ICON) + gap
  end
  text:ClearAllPoints()
  icon:ClearAllPoints()
  if self.side == "LEFT" then
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", pad, iconTop)
    pixel:Point(text, "TOPLEFT", button, "TOPLEFT", textX, textTop)
  else
    icon:SetPoint("TOPRIGHT", button, "TOPRIGHT", -pad, iconTop)
    pixel:Point(text, "TOPRIGHT", button, "TOPRIGHT", -textX, textTop)
  end
end

function railProto:edge()
  return self.side == "LEFT" and "TOPLEFT" or "TOPRIGHT"
end

function railProto:outward()
  return self.side == "LEFT" and 1 or -1
end

function railProto:slideTo(tab, to)
  tween:Play(tab, {
    duration = style.Time.Hover,
    from = tab.slide,
    to = to,
    ease = style:Ease("Hover"),
    onUpdate = function(v)
      tab.slide = v
      self:place(tab)
    end,
  })
end

function railProto:place(tab)
  if self.moving ~= nil and self.moving.tab == tab then
    return
  end
  tab.button:ClearAllPoints()
  -- Whole pixels from the rail's edge (docs/next-pixel-perfect.md): sliding, it steps a pixel at a time.
  pixel:Point(tab.button, self:edge(), self.frame, self:edge(), self:outward() * tab.slide, -tab.y)
end

function railProto:paint(tab)
  local T = style.Theme.Tabs
  local selected = tab.id == self.selected or tab.id == self.dropTarget
  local fill = selected and T.SelectedFill or T.Fill
  if style:IsArt(fill) then
    -- Art is drawn for the backpack's tabs, sticking out to the left, and mirrored on the other panels.
    style:Paint(tab.bg, fill)
    if self.side == "LEFT" then
      local c = fill.TexCoords or { 0, 1, 0, 1 }
      tab.bg:SetTexCoord(c[2], c[1], c[3], c[4])
    end
  else
    tab.bg:SetTexCoord(0, 1, 0, 1)
    tab.bg:SetColorTexture(1, 1, 1, 1)
    local r, g, b, a = style:RGBA(fill)
    local faint = CreateColor(r, g, b, a * T.Fade)
    local solid = CreateColor(r, g, b, a)
    if self.side == "LEFT" then
      tab.bg:SetGradient("HORIZONTAL", solid, faint)
    else
      tab.bg:SetGradient("HORIZONTAL", faint, solid)
    end
  end
  -- Art over the fill: selected, or under the pointer (Blizzard's list rows: Options_List_Active, Options_List_Hover),
  -- drawn for the backpack's tabs and mirrored on the other panels, as tab art is.
  local lit = (selected and T.SelectedHighlight) or (tab.hovered and T.Highlight) or nil
  if lit then
    style:Paint(tab.highlight, lit, lit.Alpha)
    if self.side == "LEFT" then
      local c = lit.TexCoords or { 0, 1, 0, 1 }
      tab.highlight:SetTexCoord(c[2], c[1], c[3], c[4])
    end
    tab.highlight:Show()
  else
    tab.highlight:Hide()
  end
  -- A box round it (a HUD's: the Glitch theme), the selected one's in its own (the others' when it has none).
  controls:PaintEdge(tab.edge, selected and T.SelectedEdge or T.Edge)
  style:SetFont(tab.text, selected and T.SelectedFont or T.Font)
  self:placeContent(tab)
end

function railProto:moveIndicator(y)
  self.indicatorY = y
  self.indicator:ClearAllPoints()
  pixel:Point(self.indicator, self:edge(), self.frame, self:edge(), 0, y)
end

function railProto:Select(id, animate)
  self.selected = id
  local target, accent
  for _, tab in ipairs(self.tabs) do
    self:paint(tab)
    if tab.id == id then
      target = -(tab.yTarget or tab.y)
      accent = tab.accent
    end
  end
  if target == nil or not style.Theme.Tabs.Indicator then
    tween:Stop(self.indicator)
    self.indicator:Hide()
    return
  end
  self.indicator:SetVertexColor(accentColor(accent))
  if animate and self.indicator:IsShown() then
    tween:Play(self.indicator, {
      duration = style.Time.Glide,
      from = self.indicatorY,
      to = target,
      ease = style:Ease("Glide"),
      onUpdate = function(v)
        self:moveIndicator(v)
      end,
    })
  else
    tween:Stop(self.indicator)
    self:moveIndicator(target)
  end
  self.indicator:Show()
end

-- Adapted from v0.9.7 NextTabs:sizeTab. Width targets, not intermediate
-- button geometry, own fit reach; unchanged targets retain their glide.
function railProto:sizeTab(tab,width,glide)
  local was=tab.width;tab.width=width
  if glide and was~=width then
    tab.widthFrom=tab.button:GetWidth()
    tween:Play(tab.widthKey,{duration=style.Time.Interaction,from=tab.widthFrom,to=width,
      ease=style:Ease('Glide'),onUpdate=function(v)tab.button:SetWidth(pixel:Ceil(tab.button,v))end,
      onDone=function()tab.widthFrom=nil;if self.onWidthSettled then self.onWidthSettled()end end})
  elseif not(glide and tween:IsPlaying(tab.widthKey))then
    tween:Stop(tab.widthKey);tab.widthFrom=nil;tab.button:SetWidth(width)
  end
end
function railProto:UniformWidth(entries)
  -- The owned rail virtualizes rows, so a single owned font string measures
  -- the complete admitted catalog. Offscreen labels must still set its width.
  if not self.measure then self.measure=style:CreateText(self.frame,style.Theme.Tabs.Font);self.measure:Hide()end
  local text,widest=self.measure,0
  for _,entry in ipairs(entries)do
    style:SetFont(text,entry.key==self.selected and style.Theme.Tabs.SelectedFont or style.Theme.Tabs.Font)
    text:SetWidth(0);text:SetText(entry.label);text:SetWidth(math.ceil(text:GetStringWidth())+1)
    local width=text:GetStringWidth()+style.TAB_PADDING*2
    if entry.icon~=nil then width=width+style.TAB_ICON+style.TAB_ICON_GAP end
    widest=math.max(widest,width)
  end
  return #entries>0 and pixel:Ceil(self.frame,math.max(style.TAB_MIN_WIDTH,widest))or 0
end

  function panelProto:BuildTabs()
    local body = self.body
    local rail = setmetatable({body=body,side=self.side,tabs={},pool={},selected='bankinfo:all'}, {__index=railProto})
    rail.frame = CreateFrame('Frame',nil,body)
    rail.indicator = rail.frame:CreateTexture(nil,'OVERLAY')
    rail.indicator:SetColorTexture(1,1,1,1)
    rail.indicator:Hide()
    rail.indicatorY = 0
    rail.onWidthSettled=function()
      if self.widthFitQueued or not self.view.shown or not self.active then return end
      self.widthFitQueued=true;local epoch=self.widthFitEpoch
      C_Timer.After(0,function()
        if epoch~=self.widthFitEpoch then return end
        self.widthFitQueued=false
        if self.view.shown and self.active and self.view.contract.compatible and self.view.contract.design=='next' and self.view.nextPresenter==self then
          self:Render(self.view.display,self.view.contract)
        end
      end)
    end
    rail:styleRail()
    function rail:Width()
      local width=0
      for _,tab in ipairs(self.tabs)do width=math.max(width,tab.width or 0)end
      return width
    end
    rail.frame:EnableMouseWheel(true)
    rail.frame:SetClipsChildren(true)
    rail.frame:SetScript('OnMouseWheel',function(_,delta)
      if not self.view.shown or self.active~=true or self.view.contract.design~='next' then return end
      local row=pixel:Length(rail.frame,style.TAB_HEIGHT)+pixel:Length(rail.frame,style.TAB_SPACING)
      local visible=math.max(1,math.floor(rail.frame:GetHeight()/row))
      self.tabOffset=(self.tabOffset or 0)-delta*math.min(3,visible)
      self:DrawTabs(self.view.display)
    end)
    return rail
  end

  function panelProto:NewTab()
    local rail = self.tabs
    local button=CreateFrame('Button',nil,rail.frame)
    local tab={button=button,slide=0,y=0,id='',secure=false,width=0,widthKey={}}
    tab.bg=button:CreateTexture(nil,'BACKGROUND');tab.bg:SetAllPoints(button)
    tab.highlight=button:CreateTexture(nil,'BACKGROUND',nil,1);tab.highlight:SetAllPoints(button)
    tab.glow=button:CreateTexture(nil,'ARTWORK');tab.glow:SetAllPoints(button);tab.glow:SetAlpha(0)
    tab.edge=controls:CreateEdge(button,'BORDER')
    tab.text=style:CreateText(button,style.Theme.Tabs.Font)
    tab.icon=button:CreateTexture(nil,'ARTWORK')
    button:SetScript('OnEnter',function()if self.view.shown then tab.hovered=true;rail:paint(tab);rail:slideTo(tab,style.TAB_HOVER)end end)
    button:SetScript('OnLeave',function()if self.view.shown then tab.hovered=false;rail:paint(tab);rail:slideTo(tab,0)end end)
    button:SetScript('OnClick',function()
      if not self.view.shown then return end
      local key=tab.id~='bankinfo:all' and tab.id or nil
      local callback=self.view.callbacks[self.view.prefs.offline.tabMode=='cache-tabs' and 'onTab' or 'onGroup']
      if callback then callback(key)end
    end)
    button.label=tab.text
    return tab
  end

  function panelProto:DrawTabs(display)
    if not self.rendering and self.view.display==display then
      return self:Render(display,self.view.contract)
    end
    local rail=self.tabs
    local options=self.view.prefs.offline
    local list=options.tabMode=='cache-tabs' and display.tabs or display.groups
    local entries={{key='bankinfo:all',label='All'}}
    for _,entry in ipairs(list)do entries[#entries+1]=entry end
    rail:styleRail()
    local row=pixel:Length(rail.frame,style.TAB_HEIGHT)+pixel:Length(rail.frame,style.TAB_SPACING)
    local fullHeight=math.max(1,#entries*row)
    local available=self.frame:GetHeight()-style.CONTENT_TOP
    if available<=0 then available=UIParent:GetHeight()/self:Scale()-style.CONTENT_TOP end
    local height=math.max(1,math.min(fullHeight,available))
    rail.frame:SetHeight(height)
    rail.frame:SetShown(options.tabMode=='cache-tabs' or self.view.contract.settings.tabs.groupsEnabled)
    local visible=math.max(1,math.floor(height/row))
    local offset=math.max(0,math.min(self.tabOffset or 0,math.max(0,#entries-visible)))
    self.tabOffset=offset
    rail.selected=(options.tabMode=='cache-tabs' and display.selection.tabKey or display.selection.groupKey) or 'bankinfo:all'
    local uniform=style.TAB_WIDTH_POLICY=='uniform' and rail:UniformWidth(entries)
    if uniform then rail.frame:SetWidth(math.max(uniform,1))end
    local count=0
    for index=offset+1,math.min(#entries,offset+visible)do
      count=count+1
      local tab=rail.tabs[count] or table.remove(rail.pool) or self:NewTab()
      rail.tabs[count]=tab
      local entry=entries[index]
      local retained=tab.id==entry.key
      if not retained then tween:Stop(tab);tween:Stop(tab.widthKey);tab.slide=0;tab.hovered=false end
      tab.id,tab.y=entry.key,(count-1)*row
      tab.text:SetText(entry.label)
      style:SetFont(tab.text,tab.id==rail.selected and style.Theme.Tabs.SelectedFont or style.Theme.Tabs.Font)
      tab.icon:SetShown(entry.icon~=nil)
      if entry.icon then tab.icon:SetTexture(entry.icon)end
      if uniform then
        rail:sizeTab(tab,uniform,self.view.shown and retained and tab.width>0)
      else
        tab.width=pixel:Ceil(tab.button,math.min(style.TAB_MAX_WIDTH,math.max(style.TAB_MIN_WIDTH,
          tab.text:GetStringWidth()+style.TAB_PADDING*2+(entry.icon and style.TAB_ICON+style.TAB_ICON_GAP or 0))))
        tab.button:SetWidth(tab.width)
      end
      tab.button.target=entry
      rail:styleTab(tab);rail:paint(tab);rail:place(tab);tab.button:Show()
    end
    for index=#rail.tabs,count+1,-1 do
      local tab=table.remove(rail.tabs,index)
      tween:Stop(tab);tween:Stop(tab.widthKey);tab.slide=0;tab.hovered=false
      tab.button.target=nil;tab.button:Hide();rail.pool[#rail.pool+1]=tab
    end
    if rail.lastSelected~=rail.selected or not tween:IsPlaying(rail.indicator)then
      rail:Select(rail.selected,self.view.shown and rail.lastSelected~=nil and rail.lastSelected~=rail.selected)
    end
    rail.lastSelected=rail.selected
    self.view.tabButtons={}
    for _,tab in ipairs(rail.tabs)do self.view.tabButtons[#self.view.tabButtons+1]=tab.button end
  end

  function panelProto:DrawSections(entries)
    local used={}
    for _,box in ipairs(entries)do
      local section=self.sections[box.key]
      if not section then section=table.remove(self.sectionPool) or self.sectionRenderer:newSection();self.sections[box.key]=section end
      used[box.key]=true
      section.box=box
      section.header.section=section
      section.clearTooltip=function()
        local b=self.view.tooltipButton
        if b and b.section==section then self.view:ClearTooltip(b)end
      end
      section.isNew=not (self.view.motionSectionKeys and self.view.motionSectionKeys[box.key])
      section.name=box.source.title
      section.kind=box.source.kind=='free' and 'free' or box.source.kind=='recent' and 'recent' or 'category'
      section.width,section.givenWidth=box.width,box.width
      section.count:SetText(tostring(box.source.cellCount))
      self.view.motion.motion:Place(section.frame,self.view.body,box.x,-(box.y-self.view.offset))
      section.frame:SetSize(box.width,box.height)
      section.inner:SetSize(box.width,box.height)
      section.cells:SetSize(box.width,box.cellParentHeight)
      self.sectionRenderer:styleSection(section)
      section.frame:Show()
      section.header:SetScript('OnEnter',function()
        if not self.view.shown or not section.titleCut or not self.view.tooltip then return end
        local tip=self.view.tooltip
        tip:SetOwner(section.header,'ANCHOR_TOP');tip:ClearLines();tip:AddLine(section.name);tip:Show()
        self.view.tooltipButton=section.header
      end)
      section.header:SetScript('OnLeave',function()self.view:ClearTooltip(section.header)end)
    end
    for key,section in pairs(self.sections)do
      if not used[key]then
        self.view.motion:ReleaseSection(section)
        self.view:ClearTooltip(section.header);section.frame:Hide()
        self.sections[key]=nil;self.sectionPool[#self.sectionPool+1]=section
      end
    end
    for _,label in ipairs(self.view.headers)do label:Hide()end
  end

  function panelProto:CascadeVisible()
    local order={}
    for _,box in ipairs(self.view.layout.sections)do
      local s=self.sections[box.key];if s then order[#order+1]=s end
    end
    if self.view.shown and not self.view.sizing then
      self.view.motion:Cascade(order,style,pixel,false,self.view.motionSectionKeys and 0 or style.Time.OpenCascadeDelay)
    end
    self.view.motionSectionKeys={}
    for _,box in ipairs(self.view.layout.sections)do self.view.motionSectionKeys[box.key]=true end
  end

function panelProto:lightTitle(on)
  local glow, G = self.titleGlow, style.Theme.Header.TitleGlow
  if not G then
    return
  end
  tween:Play(glow, {
    duration = style.Time.Hover,
    from = glow:GetAlpha(),
    to = on and G.Alpha or 0,
    ease = style:Ease("Hover"),
    onUpdate = function(v)
      glow:SetAlpha(v)
    end,
  })
end

  local panel = setmetatable({view=view, sourceVersion=contract.sourceVersion, primitives=primitives, frame=view.window,
    kind=1, side='LEFT', size=contract.settings.next.size, headerButtons={},
    sections={}, sectionPool={}, textWidths={}, dockTop=0, dockBottom=0}, {__index=panelProto})
  panel:BuildOwned()
  return panel
end
