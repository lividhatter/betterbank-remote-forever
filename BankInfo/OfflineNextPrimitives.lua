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
-- Passive adaptations of BetterBags 0.9.5, copyright 2023 Antonio Lobato (MIT).
-- The complete MIT notice is in OfflineLayout.lua and docs/THIRD-PARTY-NOTICES.md.
-- Each presenter owns this module graph. It never resolves publisher modules,
-- registers publisher widgets, constructs fonts, or reads native profiles.
local Primitives = {}
ns.OfflineNextPrimitives = Primitives

function Primitives.Create(contract)
  local modules = {}
  local addon = {}
  function addon:GetModule(name)
    assert(modules[name], 'Missing owned passive dependency: ' .. name)
    return modules[name]
  end
  function addon:NewModule(name)
    local module = {}
    modules[name] = module
    return module
  end
  function addon.SetScript(frame, event, callback)
    frame:SetScript(event, function(...) return callback({}, ...) end)
  end
  modules.Constants = {BAG_KIND = {BACKPACK=0, BANK=1, GUILD=2, UNDEFINED=-1}}
  local skin = contract.style
  local style = {Theme = {
    Panel=skin.next.panel, Header=skin.next.header, Search=skin.next.search,
    Tabs=skin.next.tabs, Sections=skin.next.sections, Footer=skin.next.footer,
    Controls=skin.next.controls, Small=skin.next.small, Motion=skin.next.motion,
    Chain=skin.next.chain, Sparkles=skin.next.sparkles, Textures=skin.textures,
  }, Color=skin.palette}
  modules.NextStyle = style

function style:RGBA(ref, alpha)
  local c = ref
  if type(ref) == "string" then
    c = self.Color[ref]
    if c == nil then
      error("the Next theme has no color named " .. ref)
    end
  end
  return c[1], c[2], c[3], alpha or c[4] or 1
end

function style:CreateColor(ref, alpha)
  return CreateColor(self:RGBA(ref, alpha))
end

function style:TexturePath(ref)
  local named = type(ref) == "string" and self.Theme.Textures[ref]
  return named or ref
end

function style:Paint(texture, spec, alpha)
  local r, g, b, a = self:RGBA(spec.Color or "White", alpha)
  texture:SetTexCoord(0, 1, 0, 1)
  texture:SetHorizTile(false)
  texture:SetVertTile(false)
  if spec.Texture ~= nil or spec.Atlas ~= nil then
    local wrapH = spec.HorizTile and "REPEAT" or nil
    local wrapV = spec.VertTile and "REPEAT" or nil
    if spec.Atlas ~= nil then
      texture:SetAtlas(spec.Atlas, false, nil, nil, wrapH, wrapV)
    else
      texture:SetTexture(self:TexturePath(spec.Texture), wrapH, wrapV)
    end
    local c = spec.TexCoords
    if c ~= nil then
      texture:SetTexCoord(c[1], c[2], c[3], c[4])
    end
    texture:SetHorizTile(spec.HorizTile == true)
    texture:SetVertTile(spec.VertTile == true)
    texture:SetVertexColor(r, g, b, a)
  else
    texture:SetColorTexture(r, g, b, a)
    texture:SetVertexColor(1, 1, 1, 1)
  end
  texture:SetBlendMode(spec.BlendMode or "BLEND")
  texture:SetDesaturated(spec.Desaturated == true)
end

function style:AtlasSize(atlas)
  local info = atlas ~= nil and C_Texture.GetAtlasInfo(atlas) or nil
  if info == nil then
    return nil, nil
  end
  return info.width, info.height
end

function style:SizeOf(spec, art, fallback)
  if spec.Size ~= "Atlas" then
    return spec.Size or fallback, spec.Size or fallback
  end
  local width, height = self:AtlasSize((art or spec).Atlas or spec.Atlas)
  return width or fallback, height or fallback
end

function style:IsArt(fill)
  return type(fill) == "table" and (fill.Texture ~= nil or fill.Atlas ~= nil)
end

  local L = skin.layout
  style.GAP = L.gap
  style.PER_ROW = L.perRow
  style.GUTTER = L.gutter
  style.PAD = L.pad
  style.FEATHER = L.feather
  style.VENDOR_COLUMNS = L.vendorColumns
  style.VENDOR_TEXT_GAP = L.vendorTextGap
  style.VENDOR_PRICE_RAISE = L.vendorPriceRaise
  style.TITLE_TOP = L.titleTop
  style.TITLE_INSET = L.titleInset
  style.SEARCH_TOP = L.searchTop
  style.SEARCH_HEIGHT = L.searchHeight
  style.SEARCH_ICON = L.searchIcon
  style.SEARCH_GAP = L.searchGap
  style.SEARCH_RIGHT = L.searchRight
  style.CONTENT_TOP = L.contentTop
  style.FOOTER = L.footer
  style.SECTION_HEADER = L.sectionHeader
  style.SECTION_SPACING = L.sectionSpacing
  style.TAB_HEIGHT = L.tabHeight
  style.TAB_SPACING = L.tabSpacing
  style.TAB_MIN_WIDTH = L.tabMinWidth
  style.TAB_MAX_WIDTH = L.tabMaxWidth
  style.TAB_WIDTH_POLICY = L.tabWidthPolicy
  style.TAB_PADDING = L.tabPadding
  style.TAB_HOVER = L.tabHover
  style.TAB_ICON = L.tabIcon
  style.TAB_ICON_GAP = L.tabIconGap
  style.TAB_GROUP_GAP = L.tabGroupGap
  style.HEADER_BUTTON = L.headerButton
  style.HEADER_BUTTON_GAP = L.headerButtonGap
  style.HEADER_BUTTON_TOP = L.headerButtonTop
  style.EMPTY_TOP = L.emptyTop
  style.FOOTER_TEXT = L.footerText
  style.FOOTER_MONEY = L.footerMoney
  style.FOOTER_COINS = L.footerCoins
  style.ICON = L.icon
  style.GRID_WIDTH = L.gridWidth
  style.BODY_WIDTH = L.bodyWidth
  style.WIDTH = L.width
  style.RAIL = L.rail
  style.RAIL_OUT = L.railOutside
  style.Small = skin.next.small
  style.Chain = skin.next.chain
  style.Cloud = skin.next.header.Cloud
  style.Time = skin.next.motion.Time
  style.RISE = skin.next.motion.Rise
  style.StopMotion = contract.settings.next.animation.stopMotion and skin.next.motion.StopMotion or nil
  function style:Ease(name)return skin.next.motion.Ease[name] or 'outCubic'end
  style.FOOTER_COINS = L.footerCoins or L.footerMoney
  local overshoot = ({outBack=.1,outBackSoft=.02})[skin.next.motion.Ease.Open] or 0
  style.OVERREACH = math.ceil(L.width*overshoot/(1-overshoot))+4
  style.RIBBON_LENGTH = skin.next.header.Ribbon and skin.next.header.Ribbon.Length or 0

  function style:SetFont(widget, role)
    local spec = assert(skin.fonts[role], 'Missing admitted font role: ' .. tostring(role))
    ns.OfflineStyle.Font(widget, spec)
  end
  style.SetTemplateFont = style.SetFont
  -- Original rain only needs Font:GetFont's size. Use the already admitted
  -- FontSpec, never construct/resolve/cache a publisher/client Font object.
  function style:FontSize(role)return assert(skin.fonts[role],'Missing admitted rain font').size end
  function style:CreateText(parent, role, layer)
    local text = parent:CreateFontString(nil, layer or 'OVERLAY')
    self:SetFont(text, role)
    return text
  end


do
local pixel = addon:NewModule("NextPixel")
local TEXT_OFFSET = 0.25

-- Round is half away from zero, as Blizzard's (Blizzard_SharedXMLBase/MathUtil.lua).
---@param value number
---@return number
local function round(value)
  if value < 0 then
    return math.ceil(value - 0.5)
  end
  return math.floor(value + 0.5)
end

-- UnitAt is one screen pixel in the units of a region drawn at an effective scale (a panel's own, before
-- it has taken it: it is worked out while the panel still switches size).
---@param effectiveScale number
---@return number
function pixel:UnitAt(effectiveScale)
  -- Keep native logical snapping when an owned post-paint viewport fit scales the tree.
  return PixelUtil.GetPixelToUIUnitFactor() / (effectiveScale / (self.fitMultiplier or 1))
end

-- Unit is one screen pixel in region's units.
---@param region ScriptRegion
---@return number
function pixel:Unit(region)
  return self:UnitAt(region:GetEffectiveScale())
end

-- SnapIn is units rounded to whole pixels of a unit (UnitAt): an offset, which may be none.
---@param unit number
---@param units number
---@return number
function pixel:SnapIn(unit, units)
  return round(units / unit) * unit
end

-- LengthIn is a length in whole pixels of a unit: rounded, never less than one pixel when it is not none.
---@param unit number
---@param units number
---@return number
function pixel:LengthIn(unit, units)
  if units == 0 then
    return 0
  end
  local n = round(units / unit)
  if n == 0 then
    n = units < 0 and -1 or 1
  end
  return n * unit
end

-- FloorIn is units rounded down to whole pixels of a unit.
---@param unit number
---@param units number
---@return number
function pixel:FloorIn(unit, units)
  return math.floor(units / unit + 1e-6) * unit
end

-- CeilIn is units rounded up to whole pixels of a unit.
---@param unit number
---@param units number
---@return number
function pixel:CeilIn(unit, units)
  return math.ceil(units / unit - 1e-6) * unit
end

-- Pixels is how many whole screen pixels units are on region's grid, rounded: an offset, which may be
-- none.
---@param region ScriptRegion
---@param units number
---@return number
function pixel:Pixels(region, units)
  return round(units / self:Unit(region))
end

-- Snap is units rounded to whole screen pixels on region's grid: an offset, which may be none.
---@param region ScriptRegion
---@param units number
---@return number
function pixel:Snap(region, units)
  return self:SnapIn(self:Unit(region), units)
end

-- Length is a length (a size, a gap, a line's thickness) in whole screen pixels on region's grid:
-- rounded, and never less than one pixel when it is not none, so a thin line always draws.
---@param region ScriptRegion
---@param units number
---@return number
function pixel:Length(region, units)
  return self:LengthIn(self:Unit(region), units)
end

-- Floor is units rounded down to whole pixels on region's grid: the room something may take (a width it
-- must not pass).
---@param region ScriptRegion
---@param units number
---@return number
function pixel:Floor(region, units)
  return self:FloorIn(self:Unit(region), units)
end

-- Ceil is units rounded up to whole pixels on region's grid: the room something needs (a text's width,
-- so what comes after it never overlaps it).
---@param region ScriptRegion
---@param units number
---@return number
function pixel:Ceil(region, units)
  local unit = self:Unit(region)
  return math.ceil(units / unit - 1e-6) * unit
end

-- Lengths is Length of each value, on region's grid.
---@param region ScriptRegion
---@param ... number
---@return number ...
function pixel:Lengths(region, ...)
  local out = { ... }
  for i = 1, select("#", ...) do
    out[i] = self:Length(region, out[i])
  end
  return unpack(out, 1, select("#", ...))
end

-- TextOffset is how far a text sits right of and above the whole pixel it is drawn in, in its own units
-- (TEXT_OFFSET); none for anything else, which stays on whole pixels.
---@param region ScriptRegion
---@return number
function pixel:TextOffset(region)
  if region:GetObjectType() ~= "FontString" then
    return 0
  end
  return TEXT_OFFSET * self:Unit(region)
end

-- Point anchors region by a point, its offsets in whole pixels on its own grid (SetPoint takes them in
-- the anchored region's units), a text a quarter pixel right and up of them (TextOffset). The relative point
-- must itself be on a whole pixel: a corner or edge of a region on the grid, or the middle of one an even
-- number of pixels across.
---@param region ScriptRegion
---@param point FramePoint
---@param relativeTo? ScriptRegion|string
---@param relativePoint? FramePoint
---@param x? number
---@param y? number
function pixel:Point(region, point, relativeTo, relativePoint, x, y)
  local q = self:TextOffset(region)
  region:SetPoint(point, relativeTo, relativePoint or point, self:Snap(region, x or 0) + q,
    self:Snap(region, y or 0) + q)
end

-- Inset anchors region inside relativeTo (its parent by default), its edges in from relativeTo's by left,
-- right, top and bottom, in whole pixels.
---@param region ScriptRegion
---@param relativeTo? ScriptRegion
---@param left? number
---@param right? number
---@param top? number
---@param bottom? number
function pixel:Inset(region, relativeTo, left, right, top, bottom)
  relativeTo = relativeTo or region:GetParent()
  region:ClearAllPoints()
  self:Point(region, "TOPLEFT", relativeTo, "TOPLEFT", left or 0, -(top or 0))
  self:Point(region, "BOTTOMRIGHT", relativeTo, "BOTTOMRIGHT", -(right or 0), bottom or 0)
end

-- Size sizes region in whole pixels on its grid (a length that is not none is at least a pixel).
---@param region ScriptRegion
---@param width number
---@param height number
function pixel:Size(region, width, height)
  region:SetSize(self:Length(region, width), self:Length(region, height))
end

---@param region ScriptRegion
---@param width number
function pixel:Width(region, width)
  region:SetWidth(self:Length(region, width))
end

---@param region ScriptRegion
---@param height number
function pixel:Height(region, height)
  region:SetHeight(self:Length(region, height))
end

-- Middle is the offset that puts a length in the middle of another on region's grid, in whole pixels (both
-- rounded first): the room left over split, the odd pixel after (below, or to the right); never negative.
-- A text or an icon is centered on a row by its top this far down, never by its middle, which lies between
-- two pixels on a row an odd number of pixels tall.
---@param region ScriptRegion
---@param outer number
---@param inner number
---@return number
function pixel:Middle(region, outer, inner)
  local left = self:Pixels(region, outer) - self:Pixels(region, inner)
  return math.max(0, math.floor(left / 2)) * self:Unit(region)
end

-- TextHeight is a font string's (or edit box's) font height in its own units: what it is centered by.
---@param text FontString|EditBox
---@return number
function pixel:TextHeight(text)
  local _, height = text:GetFont()
  return height or 0
end

-- Row anchors region by a top corner (TOPLEFT or TOPRIGHT) of relativeTo, x in from that corner's side,
-- centered on a row rowHeight tall that starts top down from relativeTo's top (none: its top), all in whole
-- pixels on region's grid. height is what is centered: region's own height when not given, a text's font
-- height (TextHeight) for a font string.
---@param region ScriptRegion
---@param corner "TOPLEFT"|"TOPRIGHT"
---@param relativeTo ScriptRegion
---@param x number
---@param rowHeight number
---@param height? number
---@param top? number
function pixel:Row(region, corner, relativeTo, x, rowHeight, height, top)
  if height == nil then
    height = region:GetObjectType() == "FontString" and self:TextHeight(region) or region:GetHeight()
  end
  local across = self:Snap(region, x)
  local down = self:Snap(region, top or 0) + self:Middle(region, rowHeight, height)
  local q = self:TextOffset(region)
  region:SetPoint(corner, relativeTo, corner, (corner == "TOPRIGHT" and -across or across) + q, -down + q)
end

-- SnapScroll keeps what a scroll box holds on whole pixels wherever it is scrolled: Blizzard's box anchors its
-- scroll target at the scroll offset in UI units (ScrollBoxBaseMixin:SetScrollTargetOffset, called by its
-- Update each time it scrolls or lays out), between pixels at rest unless rounded. For BetterBags' own boxes
-- (it replaces the box's own method, which the box's mixin copied onto it); once per box.
---@param box WowScrollBox
function pixel:SnapScroll(box)
  if box.nextSnapsScroll then
    return
  end
  box.nextSnapsScroll = true
  local set = box.SetScrollTargetOffset
  box.SetScrollTargetOffset = function(b, offset)
    return set(b, self:Snap(b, offset))
  end
end

-- Center anchors region by its top left so that it sits in the middle of relativeTo, both widthxheight
-- sized as given (in units), on whole pixels: the middle of a frame an odd number of pixels across is
-- between two pixels, so the room left over is split with the extra pixel on the right and bottom.
---@param region ScriptRegion
---@param relativeTo ScriptRegion
---@param outerWidth number
---@param outerHeight number
---@param width number
---@param height number
---@param dx? number An offset from the middle, in units.
---@param dy? number
function pixel:Center(region, relativeTo, outerWidth, outerHeight, width, height, dx, dy)
  local unit = self:Unit(region)
  local ow, oh = self:Pixels(region, outerWidth), self:Pixels(region, outerHeight)
  local w, h = math.max(1, self:Pixels(region, width)), math.max(1, self:Pixels(region, height))
  local x = math.floor((ow - w) / 2) + self:Pixels(region, dx or 0)
  local y = math.floor((oh - h) / 2) - self:Pixels(region, dy or 0)
  region:SetPoint("TOPLEFT", relativeTo, "TOPLEFT", x * unit, -y * unit)
  region:SetSize(w * unit, h * unit)
end

-- TextInsets sets an edit box's text insets in whole pixels on its grid, its text a quarter pixel right and up of
-- them (TEXT_OFFSET), as a font string's: the box itself stays on whole pixels.
---@param box EditBox
---@param left number
---@param right number
---@param top number
---@param bottom number
function pixel:TextInsets(box, left, right, top, bottom)
  local q = TEXT_OFFSET * self:Unit(box)
  box:SetTextInsets(self:Snap(box, left) + q, self:Snap(box, right) - q, self:Snap(box, top) - q,
    self:Snap(box, bottom) + q)
end

-- Key names the screen's pixel grid at UIParent: its scale and the screen's height. It changes with the
-- UI scale and the window's size (UI_SCALE_CHANGED, DISPLAY_SIZE_CHANGED), when everything is laid out
-- again (SonataNext).
---@return string
function pixel:Key()
  local _, height = GetPhysicalScreenSize()
  return string.format("%.6f@%d", UIParent:GetEffectiveScale(), height)
end

-- FontHeight is a font's height in whole screen pixels at UIParent's grid, where BetterBags Next's
-- windows are drawn (a small panel at a Bag Scale draws it scaled).
---@param size number
---@return number
function pixel:FontHeight(size)
  return self:Length(UIParent, size)
end

-- Init follows the screen's pixel grid (called once SonataNext has applied the saved theme, core/init.lua):
-- the UI scale and the window's size set it (UI_SCALE_CHANGED, DISPLAY_SIZE_CHANGED, the events
-- Blizzard's Edit Mode and the Window module follow too). Registered once however often it starts.

end

do
---@class NextStyle: AceModule
local style = addon:GetModule('NextStyle')

---@class NextPixel: AceModule
local pixel = addon:GetModule('NextPixel')

-- NextFill draws a fill as one piece, or as Blizzard draws its buttons, sliders, scroll bars and inputs: a begin
-- cap, a middle stretched between them and an end cap (next-themes.md §16). A fill wraps a texture a widget already
-- has: the texture stays the fill (the middle, when pieced), so the widget and its tests keep using it, and the fill
-- adds the caps beside it and anchors all of them inside its region, inset or reaching past it. NextControls:Paint
-- paints a wrapped texture through its fill. Asked for the Plain theme: "looks like the default UI for the version of
-- WoW we're playing on" (docs/next-plain-theme.md).
---@class NextFill: AceModule
local fills = addon:NewModule("NextFill")

-- Every wrapped texture's fill, held weakly.
fills.wrapped = setmetatable({}, { __mode = "k" }) ---@type table<Texture, NextFillSet>

---@class (exact) NextFillSet
---@field texture Texture The fill itself, its middle piece when pieced.
---@field region ScriptRegion What it fills.
---@field Begin? Texture The begin cap (left, or top), made the first time a pieced fill is drawn.
---@field End? Texture The end cap (right, or bottom).
local fillProto = {}

-- Wrap makes texture a fill of region, drawn by Paint (NextControls:Paint finds it, Of).
---@param texture Texture
---@param region ScriptRegion
---@return NextFillSet
function fills:Wrap(texture, region)
  local fill = setmetatable({ texture = texture, region = region }, { __index = fillProto })
  self.wrapped[texture] = fill
  return fill
end

-- Of returns the fill texture is, or nil.
---@param texture Texture
---@return NextFillSet?
function fills:Of(texture)
  return self.wrapped[texture]
end

-- caps returns the fill's caps, made the first time, in the texture's layer, beside it.
---@private
---@return Texture begin, Texture finish
function fillProto:caps()
  if self.Begin == nil then
    local parent = self.texture:GetParent()
    local layer, subLevel = self.texture:GetDrawLayer()
    self.Begin = parent:CreateTexture(nil, layer, nil, subLevel)
    self.End = parent:CreateTexture(nil, layer, nil, subLevel)
  end
  return self.Begin, self.End
end

-- inset returns how far in from each side of its region the fill is (negative: past it), in whole pixels.
---@param texture Texture
---@param spec table
---@return number left, number right, number top, number bottom
local function inset(texture, spec)
  local i = spec.Inset or {}
  return pixel:Snap(texture, i.Left or 0), pixel:Snap(texture, i.Right or 0), pixel:Snap(texture, i.Top or 0),
    pixel:Snap(texture, i.Bottom or 0)
end

-- piece draws one piece of a pieced fill: its own art (Atlas, or Texture with TexCoords), else the fill's, tinted by
-- the fill's Color at alpha, tiled as its atlas says (C_Texture.GetAtlasInfo) or as told (HorizTile, VertTile). It
-- returns the piece's own size along the fill (Size, else its atlas's) and its atlas's thickness across it.
---@param texture Texture
---@param spec table The fill.
---@param own table The piece.
---@param alpha? number
---@param across boolean
---@return number? length, number? thickness
local function piece(texture, spec, own, alpha, across)
  local art = { Color = spec.Color, BlendMode = spec.BlendMode, Desaturated = spec.Desaturated, TexCoords = own.TexCoords,
    HorizTile = own.HorizTile, VertTile = own.VertTile }
  if own.Atlas ~= nil then
    art.Atlas = own.Atlas
  elseif own.Texture ~= nil then
    art.Texture = own.Texture
  else
    art.Atlas, art.Texture = spec.Atlas, spec.Texture
  end
  style:Paint(texture, art, alpha or spec.Alpha)
  local size, thickness = own.Size, nil
  if art.Atlas ~= nil then
    local info = C_Texture.GetAtlasInfo(art.Atlas)
    if info ~= nil then
      texture:SetHorizTile(info.tilesHorizontally == true)
      texture:SetVertTile(info.tilesVertically == true)
      size = size or (across and info.width or info.height)
      thickness = across and info.height or info.width
    end
  end
  texture:Show()
  return size, thickness
end

-- atlasPieces places a pieced fill whose pieces are each as thick as their atlas (Thickness = "Atlas"), as
-- MinimalSliderTemplate does: the caps by their middles (LEFT and RIGHT, or TOP and BOTTOM), centered between the
-- insets, the middle hung from the caps' tops (or left edges) at its own thickness. Align = "BOTTOM" puts a horizontal
-- fill's caps by their bottom corners instead (MinimalTabTemplate).
---@private
function fillProto:atlasPieces(begin, finish, beginSize, endSize, beginThick, endThick, middleThick, across, left,
                               right, top, bottom, align)
  local texture, region = self.texture, self.region
  if across then
    if align == "BOTTOM" then
      begin:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", left, bottom)
      finish:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", -right, bottom)
    else
      local y = (bottom - top) / 2
      begin:SetPoint("LEFT", region, "LEFT", left, y)
      finish:SetPoint("RIGHT", region, "RIGHT", -right, y)
    end
    pixel:Size(begin, beginSize or 0, beginThick or 0)
    pixel:Size(finish, endSize or 0, endThick or 0)
    texture:SetPoint("TOPLEFT", begin, "TOPRIGHT", 0, 0)
    texture:SetPoint("TOPRIGHT", finish, "TOPLEFT", 0, 0)
    pixel:Height(texture, middleThick or 0)
  else
    local x = (left - right) / 2
    begin:SetPoint("TOP", region, "TOP", x, -top)
    finish:SetPoint("BOTTOM", region, "BOTTOM", x, bottom)
    pixel:Size(begin, beginThick or 0, beginSize or 0)
    pixel:Size(finish, endThick or 0, endSize or 0)
    texture:SetPoint("TOPLEFT", begin, "BOTTOMLEFT", 0, 0)
    texture:SetPoint("BOTTOMLEFT", finish, "TOPLEFT", 0, 0)
    pixel:Width(texture, middleThick or 0)
  end
end

-- Paint draws spec (false or nil: nothing): a color or texture spec filling the region (NextStyle:Paint), inset into
-- it (Inset: Left, Right, Top, Bottom; negative reaches past it), or at its atlas's own size by its Point (AtlasSize,
-- Point: CENTER when unset, X, Y); or pieced (Pieces = "Horizontal" or "Vertical"): Begin, Middle and End, each its own
-- Atlas or Texture with TexCoords (else the fill's), the caps Size long (else their atlas's), all Thickness thick and
-- centered (else the region's; "Atlas": each piece its atlas's, atlasPieces), tinted by the fill's Color and alpha.
---@param spec? table|false
---@param alpha? number
function fillProto:Paint(spec, alpha)
  local texture = self.texture
  if not spec then
    texture:Hide()
    if self.Begin ~= nil then
      self.Begin:Hide()
      self.End:Hide()
    end
    return
  end
  local left, right, top, bottom = inset(texture, spec)
  local region = self.region
  if spec.Pieces == nil then
    if self.Begin ~= nil then
      self.Begin:Hide()
      self.End:Hide()
    end
    style:Paint(texture, spec, alpha or spec.Alpha)
    texture:ClearAllPoints()
    -- AtlasSize: the atlas at its own size by its Point (Blizzard's useAtlasSize), else filling the region.
    local width, height = nil, nil
    if spec.AtlasSize then
      width, height = style:AtlasSize(spec.Atlas)
    end
    if width ~= nil then
      local point = spec.Point or "CENTER"
      pixel:Point(texture, point, region, point, spec.X or 0, spec.Y or 0)
      pixel:Size(texture, width, height)
    else
      texture:SetPoint("TOPLEFT", region, "TOPLEFT", left, -top)
      texture:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", -right, bottom)
    end
    texture:Show()
    return
  end
  if spec.Pieces ~= "Horizontal" and spec.Pieces ~= "Vertical" then
    error("a fill is pieced Horizontal or Vertical, not " .. tostring(spec.Pieces))
  end
  local across = spec.Pieces == "Horizontal"
  local begin, finish = self:caps()
  local beginSize, beginThick = piece(begin, spec, spec.Begin or {}, alpha, across)
  local endSize, endThick = piece(finish, spec, spec.End or {}, alpha, across)
  local _, middleThick = piece(texture, spec, spec.Middle or {}, alpha, across)
  begin:ClearAllPoints()
  finish:ClearAllPoints()
  texture:ClearAllPoints()
  local thickness = spec.Thickness
  if thickness == "Atlas" then
    self:atlasPieces(begin, finish, beginSize, endSize, beginThick, endThick, middleThick, across, left, right, top,
      bottom, spec.Align)
    return
  end
  if across then
    if thickness ~= nil then
      -- Centered on the region's height inside its insets, as Blizzard anchors its caps by LEFT and RIGHT.
      local y = (bottom - top) / 2
      begin:SetPoint("LEFT", region, "LEFT", left, y)
      finish:SetPoint("RIGHT", region, "RIGHT", -right, y)
      pixel:Height(begin, thickness)
      pixel:Height(finish, thickness)
    else
      begin:SetPoint("TOPLEFT", region, "TOPLEFT", left, -top)
      begin:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", left, bottom)
      finish:SetPoint("TOPRIGHT", region, "TOPRIGHT", -right, -top)
      finish:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", -right, bottom)
    end
    pixel:Width(begin, beginSize or 0)
    pixel:Width(finish, endSize or 0)
    texture:SetPoint("TOPLEFT", begin, "TOPRIGHT", 0, 0)
    texture:SetPoint("BOTTOMRIGHT", finish, "BOTTOMLEFT", 0, 0)
  else
    if thickness ~= nil then
      local x = (left - right) / 2
      begin:SetPoint("TOP", region, "TOP", x, -top)
      finish:SetPoint("BOTTOM", region, "BOTTOM", x, bottom)
      pixel:Width(begin, thickness)
      pixel:Width(finish, thickness)
    else
      begin:SetPoint("TOPLEFT", region, "TOPLEFT", left, -top)
      begin:SetPoint("TOPRIGHT", region, "TOPRIGHT", -right, -top)
      finish:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", left, bottom)
      finish:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", -right, bottom)
    end
    pixel:Height(begin, beginSize or 0)
    pixel:Height(finish, endSize or 0)
    texture:SetPoint("TOPLEFT", begin, "BOTTOMLEFT", 0, 0)
    texture:SetPoint("BOTTOMRIGHT", finish, "TOPRIGHT", 0, 0)
  end
end
end

do
---@class NextStyle: AceModule
local style = addon:GetModule('NextStyle')

---@class NextPixel: AceModule
local pixel = addon:GetModule('NextPixel')

---@class NextFill: AceModule
local fills = addon:GetModule('NextFill')

-- NextControls is what every BetterBags Next control draws with (next-settings.md §2): fills and
-- edges read from the Next theme's Controls. A control is BetterBags' own, made of plain frames and
-- textures, and restyled on every theme.
---@class NextControls: AceModule
local controls = addon:NewModule("NextControls")

-- An edge: four lines inside a frame's border, and the rings outlining it (an edge spec's Outlines).
---@class (exact) NextEdge
---@field frame Frame
---@field Top Texture
---@field Bottom Texture
---@field Left Texture
---@field Right Texture
---@field outlines? NextOutlines
---@field label? FontString The text of its control, for the render recorder.

-- Outlines: rings of four lines round a frame (ElvUI's black lines inside and outside every edge outside its pixel
-- mode, General/Toolkit.lua, SetTemplate), each its outer side Offset outside the frame (inside for less than 0), Size
-- thick, in its Color at its Alpha. Their lines are owner's, in its layer; each ring is listed with the edges.
---@class (exact) NextOutlines
---@field owner Frame
---@field frame Frame
---@field layer DrawLayer
---@field subLevel? number
---@field rings NextEdge[]
---@field specs table[] The outlines placed.

local SIDES = { "Top", "Bottom", "Left", "Right" }

-- specOf turns a fill into a texture spec: a palette color's name or a color given outright becomes
-- that color.
---@param fill string|number[]|table
---@return table
local function specOf(fill)
  if type(fill) == "string" or (type(fill) == "table" and fill[1] ~= nil) then
    return { Color = fill }
  end
  return fill
end

-- Paint draws a fill on a texture and shows it: a texture spec (Color and Alpha; or a Texture or
-- Atlas tinted by Color, NextStyle:Paint), a palette color, or a color. alpha, when given, replaces
-- the fill's. False or nil hides the texture. A texture wrapped as a NextFill is drawn by its fill: inset
-- or past its region, or in three pieces (next-themes.md §16).
---@param texture Texture
---@param fill? string|number[]|table|false
---@param alpha? number
function controls:Paint(texture, fill, alpha)
  local wrapped = fills:Of(texture)
  if wrapped ~= nil then
    wrapped:Paint(fill and specOf(fill), alpha)
    return
  end
  if not fill then
    texture:Hide()
    return
  end
  local spec = specOf(fill)
  style:Paint(texture, spec, alpha or spec.Alpha)
  texture:Show()
end

-- Every edge made, for the render recorder (render-recorder.md §2), held weakly.
controls.edges = setmetatable({}, { __mode = "k" }) ---@type table<NextEdge, boolean>

-- CreateEdge makes the four lines of an edge round frame, in layer (BORDER when unset); round around instead when
-- given, its lines still frame's (drawn among frame's own textures by their layers: a slider's thumb over its edge).
---@param frame Frame
---@param layer? DrawLayer
---@param subLevel? number
---@param around? Frame
---@return NextEdge
function controls:CreateEdge(frame, layer, subLevel, around)
  local edge = { frame = around or frame }
  for _, side in ipairs(SIDES) do
    edge[side] = frame:CreateTexture(nil, layer or "BORDER", nil, subLevel)
  end
  edge.outlines = self:CreateOutlines(frame, layer, subLevel, around)
  self.edges[edge] = true
  return edge
end

-- CreateOutlines makes a set of outlines round frame (round around when given), their lines frame's, in layer (BORDER
-- when unset). Its rings are made as outlines are placed.
---@param frame Frame
---@param layer? DrawLayer
---@param subLevel? number
---@param around? Frame
---@return NextOutlines
function controls:CreateOutlines(frame, layer, subLevel, around)
  return { owner = frame, frame = around or frame, layer = layer or "BORDER", subLevel = subLevel, rings = {}, specs = {} }
end

-- placeRing lays a ring's four lines round frame, its outer side out outside the frame (inside for less than 0), size
-- thick: the top and bottom lines across, the sides between them.
---@param ring NextEdge
---@param frame Frame
---@param out number
---@param size number
local function placeRing(ring, frame, out, size)
  ring.Top:ClearAllPoints()
  ring.Top:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out)
  ring.Top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", out, out)
  ring.Top:SetHeight(size)
  ring.Bottom:ClearAllPoints()
  ring.Bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -out, -out)
  ring.Bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out)
  ring.Bottom:SetHeight(size)
  ring.Left:ClearAllPoints()
  ring.Left:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out - size)
  ring.Left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -out, -out + size)
  ring.Left:SetWidth(size)
  ring.Right:ClearAllPoints()
  ring.Right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", out, out - size)
  ring.Right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out + size)
  ring.Right:SetWidth(size)
end

-- signedLength rounds a ring's offset as a length (NextPixel:Length): whole pixels, never fewer than one unless it is
-- none, its sign kept. Rounded as an offset it fell to nothing on a coarse grid, while its line kept its pixel, and the
-- rings fell on the edge's own row (found in review).
---@param frame Frame
---@param units number
---@return number
local function signedLength(frame, units)
  if units == 0 then
    return 0
  end
  local n = pixel:Length(frame, math.abs(units))
  return units < 0 and -n or n
end

-- EdgeDepth is how far in from a frame's sides an edge spec reaches, in whole pixels of its grid: its lines (Size) and
-- each ring inside it (a negative Offset), as PaintEdge rounds them, so what sits just inside an edge (a check box's
-- mark: KnobInset = "Edge") meets its innermost line on any grid. 0 for no edge.
---@param frame Frame
---@param spec? table|false
---@return number
function controls:EdgeDepth(frame, spec)
  if not spec then
    return 0
  end
  local depth = pixel:Length(frame, spec.Size or 1)
  for _, outline in ipairs(type(spec.Outlines) == "table" and spec.Outlines or {}) do
    local off = outline.Offset or 0
    if off < 0 then
      depth = math.max(depth, -signedLength(frame, off) + pixel:Length(frame, outline.Size or 1))
    end
  end
  return depth
end

-- PlaceOutlines lays a ring for each of outlines (a list of { Offset, Size, Color, Alpha }; nil or false: none) round
-- the set's frame, on whole pixels of its grid (docs/next-pixel-perfect.md; the offset rounded as a length), making the rings it lacks (hidden until
-- shown); rings past the list are hidden, the others keep whether they show. It returns the lines it made, so a part
-- that masks its lines (a panel's rounded corners) masks them too.
---@param set NextOutlines
---@param outlines? table[]|false
---@return Texture[]
function controls:PlaceOutlines(set, outlines)
  local list = type(outlines) == "table" and outlines or {}
  local made = {}
  set.specs = list
  for n, outline in ipairs(list) do
    local ring = set.rings[n]
    if ring == nil then
      ring = { frame = set.frame }
      for _, side in ipairs(SIDES) do
        local line = set.owner:CreateTexture(nil, set.layer, nil, set.subLevel)
        line:Hide()
        ring[side] = line
        table.insert(made, line)
      end
      set.rings[n] = ring
      self.edges[ring] = true
    end
    placeRing(ring, set.frame, signedLength(set.frame, outline.Offset or 0), pixel:Length(set.frame, outline.Size or 1))
  end
  for n = #list + 1, #set.rings do
    for _, side in ipairs(SIDES) do
      set.rings[n][side]:Hide()
    end
  end
  return made
end

-- ColorOutlines colors the rings placed, each in its Color (black unless given) at its Alpha times strength (1 when
-- unset: a part fading its edge fades them with it), keeping whether they show.
---@param set NextOutlines
---@param strength? number
function controls:ColorOutlines(set, strength)
  for n, outline in ipairs(set.specs) do
    local ring = set.rings[n]
    for _, side in ipairs(SIDES) do
      style:Paint(ring[side], { Color = outline.Color or "Black" }, (outline.Alpha or 1) * (strength or 1))
    end
  end
end

-- ShowOutlines shows the rings placed, or hides every ring.
---@param set NextOutlines
---@param shown boolean
function controls:ShowOutlines(set, shown)
  local count = #set.specs
  for n, ring in ipairs(set.rings) do
    for _, side in ipairs(SIDES) do
      ring[side]:SetShown(shown and n <= count)
    end
  end
end

-- PaintOutlines places, colors and shows outlines (PlaceOutlines, ColorOutlines, ShowOutlines): for a part whose edge
-- shows as it is painted.
---@param set NextOutlines
---@param outlines? table[]|false
---@param strength? number
function controls:PaintOutlines(set, outlines, strength)
  self:PlaceOutlines(set, outlines)
  self:ColorOutlines(set, strength)
  self:ShowOutlines(set, true)
end

-- PaintEdge draws an edge from its spec (Color, Alpha, Size: the lines' thickness; Outlines, rings round it,
-- PlaceOutlines), alpha replacing the spec's when given (an edge stronger under the pointer). False or nil hides it.
---@param edge NextEdge
---@param spec? table|false
---@param alpha? number
function controls:PaintEdge(edge, spec, alpha)
  if not spec then
    for _, side in ipairs(SIDES) do
      edge[side]:Hide()
    end
    self:PaintOutlines(edge.outlines, nil)
    return
  end
  -- Whole pixels thick on the frame's grid, never thinner than one (docs/next-pixel-perfect.md): from the
  -- frame's corners, so on whole pixels when the frame is.
  local frame = edge.frame
  local size = pixel:Length(frame, spec.Size or 1)
  local top, bottom, left, right = edge.Top, edge.Bottom, edge.Left, edge.Right
  top:ClearAllPoints()
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  top:SetHeight(size)
  bottom:ClearAllPoints()
  bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  bottom:SetHeight(size)
  left:ClearAllPoints()
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -size)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, size)
  left:SetWidth(size)
  right:ClearAllPoints()
  right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -size)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, size)
  right:SetWidth(size)
  local color = { Color = spec.Color }
  for _, side in ipairs(SIDES) do
    self:Paint(edge[side], color, alpha or spec.Alpha)
  end
  -- Its outlines at their own alpha: a strength is the edge's (a field lit under the pointer), not theirs.
  self:PaintOutlines(edge.outlines, spec.Outlines)
end


function controls:Theme(name) return style.Theme.Controls[name] end

end

do
---@class NextStyle: AceModule
local style = addon:GetModule('NextStyle')

---@class NextPixel: AceModule
local pixel = addon:GetModule('NextPixel')

-- NextFrameArt draws a nine-slice frame round a region, as Blizzard frames its windows (next-themes.md §15): from
-- one of the client's own layouts by name (NineSliceUtil.GetLayout: the client's art and offsets, Forever's own
-- adjustments included), or from a theme's pieces. Pieces are placed by the rules of Blizzard's
-- NineSliceUtil.ApplyLayout (Blizzard_SharedXML/NineSlice.lua, every client): each corner at its corner by its offsets
-- at its atlas size; each edge between its two corners, as thick as its atlas, tiled as its atlas says; the center
-- between the top left and bottom right corners. A layout that mirrors itself (mirrorLayout) flips its mirrored
-- pieces; a panel whose inner side is on the right draws the whole frame mirrored, as its ornaments are. Drawn on
-- the owner's own textures, in one layer, whole pixels at rest (docs/next-pixel-perfect.md). Asked for the Plain
-- theme: "looks like the default UI for the version of WoW we're playing on" (docs/next-plain-theme.md).
---@class NextFrameArt: AceModule
local frameArt = addon:NewModule("NextFrameArt")

-- Blizzard's piece setup (NineSlice.lua's nineSliceSetup), in its order: corners before the edges anchored to
-- them, the center last.
local SETUP = {
  { name = "TopLeftCorner", point = "TOPLEFT", corner = true },
  { name = "TopRightCorner", point = "TOPRIGHT", mirrorH = true, corner = true },
  { name = "BottomLeftCorner", point = "BOTTOMLEFT", mirrorV = true, corner = true },
  { name = "BottomRightCorner", point = "BOTTOMRIGHT", mirrorH = true, mirrorV = true, corner = true },
  { name = "TopEdge", point = "TOPLEFT", relativePoint = "TOPRIGHT", between = { "TopLeftCorner", "TopRightCorner" } },
  { name = "BottomEdge", point = "BOTTOMLEFT", relativePoint = "BOTTOMRIGHT",
    between = { "BottomLeftCorner", "BottomRightCorner" }, mirrorV = true },
  { name = "LeftEdge", point = "TOPLEFT", relativePoint = "BOTTOMLEFT", between = { "TopLeftCorner", "BottomLeftCorner" } },
  { name = "RightEdge", point = "TOPRIGHT", relativePoint = "BOTTOMRIGHT",
    between = { "TopRightCorner", "BottomRightCorner" }, mirrorH = true },
  { name = "Center" },
}
local MIRROR_NAME = {
  TopLeftCorner = "TopRightCorner", TopRightCorner = "TopLeftCorner", BottomLeftCorner = "BottomRightCorner",
  BottomRightCorner = "BottomLeftCorner", LeftEdge = "RightEdge", RightEdge = "LeftEdge", TopEdge = "TopEdge",
  BottomEdge = "BottomEdge", Center = "Center",
}
local MIRROR_POINT = {
  TOPLEFT = "TOPRIGHT", TOPRIGHT = "TOPLEFT", BOTTOMLEFT = "BOTTOMRIGHT", BOTTOMRIGHT = "BOTTOMLEFT",
  LEFT = "RIGHT", RIGHT = "LEFT", TOP = "TOP", BOTTOM = "BOTTOM", CENTER = "CENTER",
}
-- Every piece a frame has, for SonataNext:Check.
frameArt.PIECES = {}
for _, setup in ipairs(SETUP) do
  frameArt.PIECES[setup.name] = true
end

---@class (exact) NextFrameArtSet
---@field owner Frame The frame whose textures the pieces are, unless drawn above its content.
---@field region ScriptRegion What the frame is drawn round.
---@field above? Frame The frame over the owner's content the pieces are drawn on for Above.
---@field hosts table<Frame, table<string, Texture>> The pieces on each frame they have been drawn on.
---@field pieces table<string, Texture> Each piece's texture, by the place it is drawn in, on the frame drawn on last.
---@field bands Texture[] The bands across the top (Bands), under the pieces.
---@field own table<Texture, table> Each texture's own pixel snapping, given back when a layout turned it off.
local setProto = {}

-- Create gives owner the textures of a frame round region, drawn nowhere until Apply. above, when given, is a frame over
-- the owner's content the pieces are drawn on for a frame that says Above (the original bags' border, over their
-- content); without Above they are the owner's own, under everything in its child frames (Blizzard's settings window:
-- its NineSlice at the window's own level).
---@param owner Frame
---@param region ScriptRegion
---@param above? Frame
---@return NextFrameArtSet
function frameArt:Create(owner, region, above)
  local set = setmetatable({ owner = owner, region = region, above = above, hosts = {}, own = {}, bands = {} },
    { __index = setProto })
  set.pieces = set:piecesOn(owner)
  return set
end

-- piecesOn returns the frame's pieces drawn on host, made the first time.
---@private
---@param host Frame
---@return table<string, Texture>
function setProto:piecesOn(host)
  local pieces = self.hosts[host]
  if pieces == nil then
    pieces = {}
    for _, setup in ipairs(SETUP) do
      local texture = host:CreateTexture(nil, "ARTWORK", nil, 5)
      texture:Hide()
      pieces[setup.name] = texture
      self.own[texture] = { snap = texture:IsSnappingToPixelGrid(), bias = texture:GetTexelSnappingBias() }
    end
    self.hosts[host] = pieces
  end
  return pieces
end

-- layoutOf returns what a theme's Frame draws as Blizzard's layout format: one of the client's layouts by name
-- (Layout), or the theme's pieces (Pieces: Atlas, or Texture with TexCoords, Width, Height, HorizTile, VertTile; X,
-- Y and, for an edge or the center, X1, Y1).
---@param spec table
---@return table
local function layoutOf(spec)
  if spec.Layout ~= nil then
    local layout = NineSliceUtil.GetLayout(spec.Layout)
    if layout == nil then
      error("the client has no nine-slice layout named " .. tostring(spec.Layout))
    end
    if layout.setupPieceVisualsFunction ~= nil then
      error("BetterBags Next cannot draw " .. spec.Layout .. ": it sets its pieces up itself")
    end
    for _, setup in ipairs(SETUP) do
      local piece = layout[setup.name]
      if piece ~= nil and type(piece.atlas) == "string" and piece.atlas:find("%", 1, true) then
        error("BetterBags Next cannot draw " .. spec.Layout .. ": it needs a texture kit")
      end
    end
    return layout
  end
  local layout = {}
  for name, p in pairs(spec.Pieces or {}) do
    layout[name] = { atlas = p.Atlas, file = p.Texture, texCoords = p.TexCoords, width = p.Width, height = p.Height,
      horizTile = p.HorizTile, vertTile = p.VertTile, x = p.X, y = p.Y, x1 = p.X1, y1 = p.Y1, point = p.Point,
      relativePoint = p.RelativePoint }
  end
  return layout
end

-- Reach is how far a frame drawn from spec reaches past its region's top and past its bottom, in its units, as Apply places it
-- on a grid of unit (pixel:UnitAt), each offset and size in whole pixels of it as Apply rounds them: each corner by its offset
-- off the region's top or bottom (one hung by its other side reaches its size further), the top and bottom edges by their own
-- offsets off their corners (off the region in a three-slice layout), and the bands; none for no frame. A corner hung from the
-- region's middle, and the side edges, never reach past it. A docked panel keeps it clear of the screen's top and bottom
-- (Panel.DockMargin, NextPanel:DockInsets).
---@param spec? table|false
---@param unit number
---@return number top, number bottom
function frameArt:Reach(spec, unit)
  if not spec then
    return 0, 0
  end
  local layout = layoutOf(spec)
  local function snap(v)
    return pixel:SnapIn(unit, v or 0)
  end
  local function height(piece)
    local h = piece.height
    if h == nil then
      local info = piece.atlas ~= nil and C_Texture.GetAtlasInfo(piece.atlas) or nil
      h = info and info.height or 0
    end
    return pixel:LengthIn(unit, h)
  end
  -- Each corner's top and bottom off the region's edge it hangs from, up positive (an empty corner sits at its corner).
  local corners = {}
  for _, setup in ipairs(SETUP) do
    if setup.corner then
      local piece = layout[setup.name]
      local hang = setup.point:sub(1, 3)
      local at, top, bottom = hang, 0, 0
      if piece ~= nil then
        local point, h = piece.point or setup.point, height(piece)
        at = (piece.relativePoint or setup.point):sub(1, 3)
        top = snap(piece.y) + (point:sub(1, 3) == "TOP" and 0 or point:sub(1, 6) == "BOTTOM" and h or h / 2)
        bottom = top - h
      end
      corners[setup.name] = { at = at, top = top, bottom = bottom }
    end
  end
  local above, below = 0, 0
  for _, c in pairs(corners) do
    if c.at == "TOP" then
      above = math.max(above, c.top)
    elseif c.at == "BOT" then
      below = math.max(below, -c.bottom)
    end
  end
  local three = layout.threeSliceVertical or layout.threeSliceHorizontal
  local function edge(name, first, second, top)
    local piece = layout[name]
    if piece == nil then
      return
    end
    local a = three and { at = top and "TOP" or "BOT", top = 0, bottom = 0 } or corners[first]
    local b = three and a or corners[second]
    for _, tip in ipairs({ { a, snap(piece.y) }, { b, snap(piece.y1) } }) do
      local c, y = tip[1], tip[2]
      if top and c.at == "TOP" then
        above = math.max(above, c.top + y)
      elseif not top and c.at == "BOT" then
        below = math.max(below, -(c.bottom + y))
      end
    end
  end
  edge("TopEdge", "TopLeftCorner", "TopRightCorner", true)
  edge("BottomEdge", "BottomLeftCorner", "BottomRightCorner", false)
  for _, band in ipairs(spec.Bands or {}) do
    above = math.max(above, snap(-(band.Top or 0)))
  end
  return above, below
end

-- Apply draws spec round the region (false or nil: nothing), mirrored for a panel whose inner side is on the right.
-- spec: Layout (a client layout's name) or Pieces; Color and Alpha tint every piece (white when unset); Layer and
-- SubLevel are where they draw (ARTWORK 5 when unset: above the theme's ornaments, below the title); Above, on the frame
-- over the owner's content (Create's above); Bands, strips across the region's top (texture specs, each Height tall,
-- Left and Right in from its sides, Top down from its top), in the owner's BACKGROUND layer over its fills.
---@param spec? table|false
---@param mirrored? boolean
function setProto:Apply(spec, mirrored)
  if spec and spec.Above and self.above == nil then
    error("this frame cannot be drawn above its content")
  end
  for _, pieces in pairs(self.hosts) do
    for _, texture in pairs(pieces) do
      texture:Hide()
    end
  end
  if not spec then
    self:drawBands(nil, mirrored)
    return
  end
  self:drawBands(spec.Bands, mirrored)
  self.pieces = self:piecesOn(spec.Above and self.above or self.owner)
  local layout = layoutOf(spec)
  local r, g, b, a = style:RGBA(spec.Color or "White", spec.Alpha)
  local layer, subLevel = spec.Layer or "ARTWORK", spec.SubLevel or 5
  for _, setup in ipairs(SETUP) do
    local slot = mirrored and MIRROR_NAME[setup.name] or setup.name
    local texture = self.pieces[slot]
    texture:SetDrawLayer(layer, subLevel)
    self:sharpen(texture, layout.disableSharpening == true)
    local piece = layout[setup.name]
    local drawn = piece ~= nil and self:paint(texture, setup, piece, layout, mirrored)
    if piece ~= nil then
      self:place(texture, setup, piece, layout, mirrored)
    elseif setup.corner then
      -- A corner the layout lacks still holds its edges' ends, as Blizzard's empty piece does.
      texture:ClearAllPoints()
      local point = mirrored and MIRROR_POINT[setup.point] or setup.point
      texture:SetPoint(point, self.region, point, 0, 0)
      texture:SetSize(0, 0)
    end
    texture:SetVertexColor(r, g, b, a)
    texture:SetShown(drawn == true)
  end
end

-- drawBands draws the frame's bands across the top (DefaultPanelTemplate's TopTileStreaks, Classic's
-- _UI-Frame-TitleTileBg), each over the one before, in the owner's BACKGROUND layer as Blizzard's are in its frame's: over
-- the owner's fills, under the frame's pieces and everything in the owner's child frames. Those it no longer has hide.
---@private
---@param list? table[]
---@param mirrored? boolean
function setProto:drawBands(list, mirrored)
  list = list or {}
  for i, spec in ipairs(list) do
    local band = self.bands[i]
    if band == nil then
      band = self.owner:CreateTexture(nil, "BACKGROUND", nil, i)
      self.bands[i] = band
    end
    self:band(band, spec, mirrored)
  end
  for i = #list + 1, #self.bands do
    self.bands[i]:Hide()
  end
end

-- band draws one band, its sides swapped on a mirrored frame.
---@private
---@param band Texture
---@param spec table
---@param mirrored? boolean
function setProto:band(band, spec, mirrored)
  local region = self.region
  style:Paint(band, spec, spec.Alpha)
  local left, right = spec.Left or 0, spec.Right or 0
  if mirrored then
    left, right = right, left
  end
  local top = spec.Top or 0
  band:ClearAllPoints()
  pixel:Point(band, "TOPLEFT", region, "TOPLEFT", left, -top)
  pixel:Point(band, "TOPRIGHT", region, "TOPRIGHT", -right, -top)
  pixel:Height(band, spec.Height or 0)
  band:Show()
end

-- sharpen turns a texture's pixel snapping off for a layout that says so (NineSliceUtil.DisableSharpening), or gives
-- it its own back.
---@private
---@param texture Texture
---@param off boolean
function setProto:sharpen(texture, off)
  local own = self.own[texture]
  texture:SetSnapToPixelGrid(not off and own.snap)
  texture:SetTexelSnappingBias(off and 0 or own.bias)
end

-- paint draws a piece's art: an atlas the client has (C_Texture.GetAtlasInfo) at its size, tiled as it says; or a
-- file with its coordinates, size and tiling. Its coordinates flipped where the layout mirrors itself and where the
-- frame is mirrored. It returns whether there was art to draw.
---@private
---@return boolean
function setProto:paint(texture, setup, piece, layout, mirrored)
  texture:SetTexCoord(0, 1, 0, 1)
  texture:SetHorizTile(false)
  texture:SetVertTile(false)
  local width, height = piece.width, piece.height
  if piece.atlas ~= nil then
    local info = C_Texture.GetAtlasInfo(piece.atlas)
    if info == nil then
      return false
    end
    texture:SetAtlas(piece.atlas, false)
    texture:SetHorizTile(info.tilesHorizontally == true)
    texture:SetVertTile(info.tilesVertically == true)
    width, height = width or info.width, height or info.height
  elseif piece.file ~= nil then
    local wrapH = piece.horizTile and "REPEAT" or nil
    local wrapV = piece.vertTile and "REPEAT" or nil
    texture:SetTexture(style:TexturePath(piece.file), wrapH, wrapV)
    texture:SetHorizTile(piece.horizTile == true)
    texture:SetVertTile(piece.vertTile == true)
  else
    return false
  end
  if width ~= nil then
    pixel:Width(texture, width)
  end
  if height ~= nil then
    pixel:Height(texture, height)
  end
  local c = piece.texCoords or { 0, 1, 0, 1 }
  local left, right, top, bottom = c[1], c[2], c[3], c[4]
  local selfMirrored = piece.mirrorLayout
  if selfMirrored == nil then
    selfMirrored = layout.mirrorLayout
  end
  local flipH = (selfMirrored and setup.mirrorH) or false
  if mirrored then
    flipH = not flipH
  end
  if flipH then
    left, right = right, left
  end
  if selfMirrored and setup.mirrorV then
    top, bottom = bottom, top
  end
  texture:SetTexCoord(left, right, top, bottom)
  return true
end

-- place anchors a piece as Blizzard does, mirrored when the frame is: every point turned left for right, every
-- horizontal offset negated, and every piece it hangs from the mirror of its own.
---@private
function setProto:place(texture, setup, piece, layout, mirrored)
  local region = self.region
  local function point(p)
    return mirrored and MIRROR_POINT[p] or p
  end
  local function x(value)
    value = value or 0
    return mirrored and -value or value
  end
  local function slot(name)
    return self.pieces[mirrored and MIRROR_NAME[name] or name]
  end
  texture:ClearAllPoints()
  if setup.corner then
    pixel:Point(texture, point(piece.point or setup.point), region, point(piece.relativePoint or setup.point), x(piece.x),
      piece.y or 0)
  elseif setup.between ~= nil then
    if layout.threeSliceVertical or layout.threeSliceHorizontal then
      pixel:Point(texture, point(setup.point), region, point(setup.point), x(piece.x), piece.y or 0)
      pixel:Point(texture, point(setup.relativePoint), region, point(setup.relativePoint), x(piece.x1), piece.y1 or 0)
    else
      pixel:Point(texture, point(setup.point), slot(setup.between[1]), point(setup.relativePoint), x(piece.x), piece.y or 0)
      pixel:Point(texture, point(setup.relativePoint), slot(setup.between[2]), point(setup.point), x(piece.x1),
        piece.y1 or 0)
    end
  elseif layout.threeSliceVertical then
    pixel:Point(texture, point("TOPLEFT"), slot("TopEdge"), point("BOTTOMLEFT"), x(piece.x), piece.y or 0)
    pixel:Point(texture, point("BOTTOMRIGHT"), slot("BottomEdge"), point("TOPRIGHT"), x(piece.x1), piece.y1 or 0)
  elseif layout.threeSliceHorizontal then
    pixel:Point(texture, point("TOPLEFT"), slot("LeftEdge"), point("TOPRIGHT"), x(piece.x), piece.y or 0)
    pixel:Point(texture, point("BOTTOMRIGHT"), slot("RightEdge"), point("BOTTOMLEFT"), x(piece.x1), piece.y1 or 0)
  else
    pixel:Point(texture, point("TOPLEFT"), slot("TopLeftCorner"), point("BOTTOMRIGHT"), x(piece.x), piece.y or 0)
    pixel:Point(texture, point("BOTTOMRIGHT"), slot("BottomRightCorner"), point("TOPLEFT"), x(piece.x1), piece.y1 or 0)
  end
end
end

do
---@class NextStyle: AceModule
local style = addon:GetModule('NextStyle')

---@class NextPixel: AceModule
local pixel = addon:GetModule('NextPixel')

---@class Constants: AceModule
local const = addon:GetModule('Constants')

-- NextOrnaments draws a Next theme's ornaments on a panel (Panel.Ornaments, next-themes.md §12): art anchored to
-- the body's corners and edges, the roots along a druid bag's edge, a gem on a filigree, a lantern hanging by the
-- title. Asked: borders in the spirit of the classic race themes, "smaller and less large, more tasteful, and
-- animated feeling". A theme draws its ornaments for a body whose inner side (the one away from its screen edge)
-- is on the left, and they are mirrored on a panel whose inner side is on the right. Pieces at rest are on whole
-- pixels (docs/next-pixel-perfect.md); moving ones loop on the client's animation groups, which cost no Lua while
-- they run, and only while the panel shows.
---@class NextOrnaments: AceModule
local ornaments = addon:NewModule('NextOrnaments')

-- A body's corners, for an inner side on the left.
local CORNERS = { TOPINNER = "TOPLEFT", TOPOUTER = "TOPRIGHT", BOTTOMINNER = "BOTTOMLEFT", BOTTOMOUTER = "BOTTOMRIGHT" }
-- A piece's points a motion turns about, for an inner side on the left.
local ORIGINS = {
  CENTER = "CENTER", TOP = "TOP", BOTTOM = "BOTTOM", INNER = "LEFT", OUTER = "RIGHT",
  TOPINNER = "TOPLEFT", TOPOUTER = "TOPRIGHT", BOTTOMINNER = "BOTTOMLEFT", BOTTOMOUTER = "BOTTOMRIGHT",
}
local MIRRORED = {
  TOPLEFT = "TOPRIGHT", TOPRIGHT = "TOPLEFT", BOTTOMLEFT = "BOTTOMRIGHT", BOTTOMRIGHT = "BOTTOMLEFT",
  LEFT = "RIGHT", RIGHT = "LEFT", TOP = "TOP", BOTTOM = "BOTTOM", CENTER = "CENTER",
}
-- The corners by their sides, and their mirror images, for what else is placed as a corner piece is (NextMenuButton).
ornaments.CORNERS = CORNERS
ornaments.MIRRORED = MIRRORED
-- The values a theme may give, for SonataNext:Check.
ornaments.POINTS = { INNER = true, OUTER = true, TOP = true, BOTTOM = true, TOPINNER = true, TOPOUTER = true,
  BOTTOMINNER = true, BOTTOMOUTER = true, BODY = true }
ornaments.ANCHORS = CORNERS
ornaments.ORIGINS = ORIGINS
ornaments.SIZES = { Full = true, Small = true }
-- The panels a piece may be shown on (Panels), by the name of the bag kind each panel shows (const.BAG_KIND).
ornaments.PANELS = { Backpack = "BACKPACK", Bank = "BANK", Vendor = "UNDEFINED", GuildBank = "GUILD" }
ornaments.MOTIONS = { Sway = true, Spin = true, Pulse = true, Bob = true, Period = true, Delay = true, Origin = true,
  Scroll = true, Glitch = true, Blink = true, Flicker = true, Flash = true, Boil = true }
-- The keys of a Glitch motion, a Blink, a Flicker, a Flash and a Boil.
ornaments.GLITCH = { Every = true, Hold = true, Jump = true, Blink = true, Slip = true }
ornaments.BLINK = { Every = true, Time = true, Twice = true }
ornaments.FLICKER = { Low = true, Speed = true }
ornaments.FLASH = { Every = true, Time = true, First = true }
ornaments.BOIL = { FPS = true, Jiggle = true }
-- Seconds between a glitch's rolls while it lasts: each roll jumps, blinks and slips the piece anew.
ornaments.GLITCH_STEP = 0.06
-- Where Scroll, Glitch, Blink and Flicker take their randomness (a source of numbers in [0, 1)): replaced by the specs.
ornaments.Random = math.random

---@class (exact) NextOrnamentPiece
---@field texture Texture Its texture on the frame it is drawn on.
---@field host Frame The frame it is drawn on: the panel's, or its overlay for a piece that says Above.
---@field hosts table<Frame, table> Its texture, mask and motions on each frame it has been drawn on.
---@field mask? MaskTexture What cuts its art (Mask), made the first time one does.
---@field spec table The theme's entry it draws.
---@field shown boolean Shown at the panel's size.
---@field groups? table<string, AnimationGroup> Its motions' groups, made the first time it moves.
---@field phase number Where its motions start (Motion.Delay).
---@field scrollU? number How far its art has scrolled across, in tiles (Motion.Scroll), within a tile.
---@field scrollV? number And down.
---@field glitch? table Its Glitch motion's state: wait (seconds to its next glitch), left (of the one under way), roll.
---@field jx? number A glitch's jump across (units, on whole pixels).
---@field jy? number And up.
---@field blink? number A glitch's share of its alpha.
---@field slip? number A glitch's slip of its art across, in tiles.
---@field blinking? table Its Blink's state: wait (seconds to its next blink), shut (seconds left of one under way),
---second (blinking again right after one).
---@field shut? boolean Shut by a blink: drawn at no alpha.
---@field flick? table Its Flicker's state: at (its share of its alpha now), to (where it wanders), left (seconds to the
---next).
---@field flicker? number A flicker's share of its alpha.
---@field flashing? table Its Flash's state: wait (seconds to its next flash), left (seconds left of one under way).
---@field flash? number A flash's share of its alpha: none at rest.
---@field drawing? integer Which of its Frames it shows: the first when unset.
---@field boiling? table Its Boil's state: left (seconds left of this pose).

---@class (exact) NextOrnamentSet
---@field panel table The panel: its frame, its body, its side, IsSmall.
---@field pieces NextOrnamentPiece[] Every piece made; the first count are the theme's.
---@field count number
---@field mirrored boolean Drawn for an inner side on the right.
---@field running boolean Moving (the panel shows).
---@field driver? Frame Runs the pieces' Scroll, Glitch, Blink and Flicker motions while they move, made the first
---time one does.
local setProto = {}

-- Create gives a panel its ornaments, none until styled (Style). Its body's size changing repeats a span's art
-- down its new length.
---@param panel table
---@return NextOrnamentSet
function ornaments:Create(panel)
  local set = setmetatable({ panel = panel, pieces = {}, count = 0, mirrored = false, running = false },
    { __index = setProto })
  -- A plain hook: it runs on every frame of a resize, and addon.HookScript makes a Context per call.
  panel.body:HookScript("OnSizeChanged", function()
    set:Tile()
  end)
  return set
end

-- Style draws the theme's ornaments: each piece's art, its place (Layout) and its motion; pieces the theme no
-- longer has hide and stop. Moving while the panel showed, they move again (Start).
function setProto:Style()
  local running = self.running
  -- Their old theme's specs name colors this theme's palette does not have: nothing is put back with them (Stop), each
  -- piece is drawn anew below. Nor does anything its old motions did stay: how far its art had scrolled or slipped would
  -- shift the next theme's art for good, the art's last row clamping across what is left.
  for _, piece in ipairs(self.pieces) do
    piece.spec = nil
    piece.scrollU, piece.scrollV, piece.slip, piece.jx, piece.jy, piece.blink = nil, nil, nil, nil, nil, nil
  end
  self:Stop()
  local list = style.Theme.Panel.Ornaments or {}
  self.mirrored = self:Mirrored()
  for i, spec in ipairs(list) do
    local piece = self.pieces[i]
    if piece == nil then
      piece = { shown = false, phase = 0, hosts = {} }
      self.pieces[i] = piece
    end
    piece.spec = spec
    self:onHost(piece, spec.Above and self:overlay() or self.panel.frame)
    self:paint(piece)
    self:move(piece)
  end
  for i = #list + 1, #self.pieces do
    local piece = self.pieces[i]
    piece.spec, piece.shown = nil, false
    piece.texture:Hide()
  end
  self.count = #list
  self:Layout()
  if running then
    self:Start()
  end
end

-- overlay returns the panel's frame over its content (next/panel.lua), for pieces that say Above.
---@private
---@return Frame
function setProto:overlay()
  if self.panel.overlay == nil then
    error("this panel has no overlay to draw an ornament above its content on")
  end
  return self.panel.overlay
end

-- onHost puts a piece on host: the panel's frame, or its overlay for a piece that says Above (the original bags' menu
-- button, over their border and search box). A piece keeps its texture, mask and motions on each frame it has been on,
-- and hides the one it leaves.
---@private
---@param piece NextOrnamentPiece
---@param host Frame
function setProto:onHost(piece, host)
  if piece.host == host then
    return
  end
  local old = piece.host and piece.hosts[piece.host]
  if old ~= nil then
    old.mask, old.groups = piece.mask, piece.groups
    piece.texture:Hide()
  end
  local own = piece.hosts[host]
  if own == nil then
    own = { texture = host:CreateTexture(nil, "ARTWORK") }
    piece.hosts[host] = own
  end
  piece.host, piece.texture, piece.mask, piece.groups = host, own.texture, own.mask, own.groups
end

-- Mirrored says whether the panel's inner side is on the right: it belongs to the left of the screen.
---@return boolean
function setProto:Mirrored()
  return self.panel.side == "LEFT"
end

-- paint draws a piece's art: its file (a Textures name), loaded repeating along a span with a Tile and smooth
-- (TRILINEAR: art drawn smaller than it is), or its Atlas; or a unit's portrait (Unit) while there is one; in its
-- color and alpha, blend mode and layer, cut by its Mask.
---@private
---@param piece NextOrnamentPiece
function setProto:paint(piece)
  local o, t = piece.spec, piece.texture
  self:art(piece)
  local r, g, b, a = style:RGBA(o.Color or "White", o.Alpha)
  t:SetVertexColor(r, g, b, a)
  t:SetBlendMode(o.BlendMode or "BLEND")
  t:SetDesaturated(o.Desaturated == true)
  t:SetDrawLayer(o.Layer or "ARTWORK", o.SubLevel or 0)
  self:cut(piece)
  -- A piece that flashes is light, unseen at rest (its color's alpha is its texture's, next-themes.md §10).
  if o.Motion ~= nil and o.Motion.Flash ~= nil then
    self:fade(piece)
  end
end

-- DrawArt draws a piece's picture on a texture: the portrait of its Unit while the client has that unit
-- (SetPortraitTexture, as Blizzard's windows show the NPC they belong to: SetPortraitToUnit("npc")), else its Atlas or
-- its file (repeating along a span with a Tile), else nothing.
---@param t Texture
---@param o table
function ornaments:DrawArt(t, o)
  if o.Unit ~= nil and UnitExists(o.Unit) then
    SetPortraitTexture(t, o.Unit)
  elseif o.Atlas ~= nil then
    t:SetAtlas(o.Atlas)
  elseif o.Texture ~= nil then
    local tiled = o.Tile ~= nil
    local across = o.Point == "TOP" or o.Point == "BOTTOM" or o.Point == "BODY"
    local down = o.Point ~= "TOP" and o.Point ~= "BOTTOM"
    t:SetTexture(style:TexturePath(o.Texture), (tiled and across) and "REPEAT" or nil,
      (tiled and down) and "REPEAT" or nil, "TRILINEAR")
  else
    t:SetTexture(nil)
  end
end

-- Cut masks a texture's art with M (Texture: a mask file, such as Blizzard's round portrait mask; Inset: Left, Right,
-- Top, Bottom into it, mirrored when asked), the mask made on host the first time (mask, when it has one), or takes
-- the mask off for no M. Returns the texture's mask.
---@param t Texture
---@param M? table|false
---@param host Frame
---@param mask? MaskTexture
---@param mirrored? boolean
---@return MaskTexture?
function ornaments:Cut(t, M, host, mask, mirrored)
  if not M then
    if mask ~= nil then
      t:RemoveMaskTexture(mask)
      mask:Hide()
    end
    return mask
  end
  if mask == nil then
    -- On the texture's own frame.
    mask = host:CreateMaskTexture()
  end
  mask:SetTexture(style:TexturePath(M.Texture), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  local inset = M.Inset or {}
  local left, right = inset.Left or 0, inset.Right or 0
  if mirrored then
    left, right = right, left
  end
  mask:ClearAllPoints()
  mask:SetPoint("TOPLEFT", t, "TOPLEFT", pixel:Snap(t, left), -pixel:Snap(t, inset.Top or 0))
  mask:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -pixel:Snap(t, right), pixel:Snap(t, inset.Bottom or 0))
  mask:Show()
  t:AddMaskTexture(mask)
  return mask
end

-- art draws a piece's picture (DrawArt).
---@private
---@param piece NextOrnamentPiece
function setProto:art(piece)
  ornaments:DrawArt(piece.texture, piece.spec)
end

-- cut masks a piece's art with its Mask, mirrored with the panel, or takes the mask off a piece that has none now (Cut).
---@private
---@param piece NextOrnamentPiece
function setProto:cut(piece)
  piece.mask = ornaments:Cut(piece.texture, piece.spec.Mask, piece.host, piece.mask, self:Mirrored())
end

-- OnPanel says whether a piece is for this panel and this client: every panel, or those its Panels names; every locale,
-- or those its Locales names (a note written in one language).
---@private
---@param o table
---@return boolean
function setProto:OnPanel(o)
  if o.Locales ~= nil then
    local here = false
    for _, locale in ipairs(o.Locales) do
      here = here or locale == GetLocale()
    end
    if not here then
      return false
    end
  end
  if o.Panels == nil then
    return true
  end
  for _, name in ipairs(o.Panels) do
    if const.BAG_KIND[ornaments.PANELS[name]] == self.panel.kind then
      return true
    end
  end
  return false
end

-- Layout places every piece for the panel's size and side: shown at the size it is for (Sizes) on the panels it
-- is for (Panels), anchored to the body in whole pixels of the frame's grid, its art mirrored for an inner side on
-- the right. A panel's side never changes, but a panel built mirrored before it styled takes it here too.
function setProto:Layout()
  local panel = self.panel
  local small = panel:IsSmall()
  if self:Mirrored() ~= self.mirrored then
    self.mirrored = self:Mirrored()
    for i = 1, self.count do
      self:move(self.pieces[i])
    end
  end
  for i = 1, self.count do
    local piece = self.pieces[i]
    local o = piece.spec
    piece.shown = (o.Sizes == nil or (o.Sizes == "Small") == small) and self:OnPanel(o)
    if piece.shown then
      self:place(piece)
      piece.texture:Show()
      if self.running then
        self:play(piece)
      end
    else
      self:stopPiece(piece)
      piece.texture:Hide()
    end
  end
  self:Tile()
  if self.running then
    self:drive()
  end
end

-- place anchors a piece: a span between two of the body's corners (along its INNER or OUTER side, Start from
-- the top and End from the bottom; along its TOP or BOTTOM, Start from the inner end and End from the outer), X
-- toward the body's middle from its side and Y down; or a piece at a corner (Point), by its own point (Anchor,
-- the same corner when unset), X toward the middle and Y down.
---@private
---@param piece NextOrnamentPiece
function setProto:place(piece)
  local o, t, body = piece.spec, piece.texture, self.panel.body
  local mirrored = self.mirrored
  local x, y = pixel:Snap(t, o.X or 0), pixel:Snap(t, o.Y or 0)
  local start, finish = pixel:Snap(t, o.Start or 0), pixel:Snap(t, o.End or 0)
  -- A glitch's jump (Motion.Glitch), on whole pixels: right and up.
  local jx, jy = piece.jx or 0, piece.jy or 0
  t:ClearAllPoints()
  if o.Point == "BODY" then
    -- Over the whole body, Inset into it (Left on its inner side), mirrored.
    local inset = o.Inset or {}
    local left, right = pixel:Snap(t, inset.Left or 0), pixel:Snap(t, inset.Right or 0)
    if mirrored then
      left, right = right, left
    end
    t:SetPoint("TOPLEFT", body, "TOPLEFT", left + jx, -pixel:Snap(t, inset.Top or 0) + jy)
    t:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -right + jx, pixel:Snap(t, inset.Bottom or 0) + jy)
  elseif o.Point == "INNER" or o.Point == "OUTER" then
    local left = (o.Point == "INNER") ~= mirrored
    local side = left and "LEFT" or "RIGHT"
    local dx = left and x or -x
    t:SetPoint("TOP" .. side, body, "TOP" .. side, dx + jx, -start + jy)
    t:SetPoint("BOTTOM" .. side, body, "BOTTOM" .. side, dx + jx, finish + jy)
    pixel:Width(t, o.Width)
  elseif o.Point == "TOP" or o.Point == "BOTTOM" then
    local inner, outer = mirrored and "RIGHT" or "LEFT", mirrored and "LEFT" or "RIGHT"
    t:SetPoint(o.Point .. inner, body, o.Point .. inner, (mirrored and -start or start) + jx, -y + jy)
    t:SetPoint(o.Point .. outer, body, o.Point .. outer, (mirrored and finish or -finish) + jx, -y + jy)
    pixel:Height(t, o.Height)
  else
    local point = CORNERS[o.Point]
    local anchor = CORNERS[o.Anchor or o.Point]
    if mirrored then
      point, anchor = MIRRORED[point], MIRRORED[anchor]
    end
    -- Toward the middle: right from a left corner, left from a right one.
    local dx = point:find("LEFT") and x or -x
    t:SetPoint(anchor, body, point, dx + jx, -y + jy)
    pixel:Size(t, o.Width, o.Height)
  end
end

-- Tile repeats each span's art every Tile along its length, as long as the body is now, mirrored with the panel;
-- other pieces show their art once, cropped to their TexCoords (left, right, top, bottom: art that is part of
-- its file), mirrored with the panel too.
function setProto:Tile()
  for i = 1, self.count do
    self:tilePiece(self.pieces[i])
  end
end

-- tilePiece sets a piece's texture coordinates (Tile), moved by how far its art has scrolled (Motion.Scroll) and a
-- glitch's slip (Motion.Glitch). A piece over the whole body with a Tile repeats it both ways.
---@private
---@param piece NextOrnamentPiece
function setProto:tilePiece(piece)
  local body = self.panel.body
  local o, t = piece.spec, piece.texture
  -- A tiled span's TexCoords crop it across (its strip of the file: Classic's title band, _UI-Frame-TitleTileBg).
  local c = o.TexCoords or { 0, 1, 0, 1 }
  -- A strip of Frames drawings side by side shows one (Motion.Boil draws it again a pose at a time).
  if o.Frames ~= nil then
    local n, f = o.Frames, piece.drawing or 1
    c = { (f - 1) / n, f / n, c[3], c[4] }
  end
  local u0, u1, v0, v1
  if o.Tile ~= nil and o.Point == "BODY" then
    local w, h = t:GetWidth() / o.Tile, t:GetHeight() / o.Tile
    if self.mirrored then
      u0, u1 = w, 0
    else
      u0, u1 = 0, w
    end
    v0, v1 = 0, h
  elseif o.Tile ~= nil and (o.Point == "INNER" or o.Point == "OUTER") then
    local length = body:GetHeight() - pixel:Snap(t, o.Start or 0) - pixel:Snap(t, o.End or 0)
    if self.mirrored then
      u0, u1 = c[2], c[1]
    else
      u0, u1 = c[1], c[2]
    end
    v0, v1 = 0, math.max(0, length) / o.Tile
  elseif o.Tile ~= nil then
    local length = body:GetWidth() - pixel:Snap(t, o.Start or 0) - pixel:Snap(t, o.End or 0)
    local reach = math.max(0, length) / o.Tile
    u0, u1, v0, v1 = self.mirrored and reach or 0, self.mirrored and 0 or reach, c[3], c[4]
  elseif self.mirrored and o.Mirror ~= false then
    -- Mirror = false: art that must not be flipped (a portrait, an icon), placed mirrored all the same.
    u0, u1, v0, v1 = c[2], c[1], c[3], c[4]
  else
    u0, u1, v0, v1 = c[1], c[2], c[3], c[4]
  end
  local du, dv = (piece.scrollU or 0) + (piece.slip or 0), piece.scrollV or 0
  t:SetTexCoord(u0 + du, u1 + du, v0 + dv, v1 + dv)
end

-- group returns a piece's animation group for a motion, emptied: made once and kept, so a theme's motion is
-- rebuilt on the same texture (RemoveAnimations, every client).
---@param piece NextOrnamentPiece
---@param kind string
---@return AnimationGroup
local function group(piece, kind)
  piece.groups = piece.groups or {}
  local g = piece.groups[kind]
  if g == nil then
    g = piece.texture:CreateAnimationGroup()
    piece.groups[kind] = g
  end
  g:Stop()
  g:RemoveAnimations()
  return g
end

-- move builds a piece's motion (Motion), mirrored with the panel: Sway, degrees either way of its rest about
-- Origin (BOTTOM when unset), a full swing every Period; Spin, a turn every Period about its middle (1 clockwise,
-- -1 the other way); Pulse, its alpha from the first value to the second and back every Period; Bob, up that far
-- and back every Period. Delay is where in its motion it starts, so pieces do not move in step. A piece without
-- motion has no groups; one that had them keeps them empty.
---@private
---@param piece NextOrnamentPiece
function setProto:move(piece)
  if piece.groups ~= nil then
    for kind in pairs(piece.groups) do
      group(piece, kind)
    end
  end
  local M = piece.spec.Motion
  if not M then
    return
  end
  local period, mirror = M.Period or 4, self.mirrored and -1 or 1
  piece.phase = M.Delay or 0
  local function origin(name, default)
    local point = ORIGINS[name or default]
    return self.mirrored and MIRRORED[point] or point
  end
  if M.Sway then
    local g = group(piece, "Sway")
    local turn = origin(M.Origin, "BOTTOM")
    -- Eased only where it turns, so it passes rest at full speed: out of rest slowing to its first turn, across
    -- between its turns, from its last turn speeding back through rest. Eased in and out on every step, it stopped
    -- dead at rest once a cycle (reported in game: "very jerky").
    for order, step in ipairs({ { 1, 0.25, "OUT" }, { -2, 0.5, "IN_OUT" }, { 1, 0.25, "IN" } }) do
      local a = g:CreateAnimation("Rotation")
      a:SetDegrees(M.Sway * step[1] * mirror)
      a:SetDuration(period * step[2])
      a:SetOrder(order)
      a:SetOrigin(turn, 0, 0)
      a:SetSmoothing(step[3])
    end
    g:SetLooping("REPEAT")
  end
  if M.Spin then
    local g = group(piece, "Spin")
    local a = g:CreateAnimation("Rotation")
    a:SetDegrees(-360 * M.Spin * mirror)
    a:SetDuration(period)
    a:SetOrigin(origin(M.Origin, "CENTER"), 0, 0)
    a:SetSmoothing("NONE")
    g:SetLooping("REPEAT")
  end
  if M.Pulse then
    local g = group(piece, "Pulse")
    local a = g:CreateAnimation("Alpha")
    a:SetFromAlpha(M.Pulse[1])
    a:SetToAlpha(M.Pulse[2])
    a:SetDuration(period / 2)
    a:SetSmoothing("IN_OUT")
    g:SetLooping("BOUNCE")
  end
  if M.Bob then
    local g = group(piece, "Bob")
    local a = g:CreateAnimation("Translation")
    a:SetOffset(0, pixel:Snap(piece.texture, M.Bob))
    a:SetDuration(period / 2)
    a:SetSmoothing("IN_OUT")
    g:SetLooping("BOUNCE")
  end
end

-- moving says whether a piece has motion to play.
---@param piece NextOrnamentPiece
---@return boolean
local function moving(piece)
  local M = piece.spec and piece.spec.Motion
  if M and (M.Glitch or M.Blink or M.Flicker or M.Flash or M.Boil or (M.Scroll and piece.spec.Tile)) then
    return true
  end
  if piece.groups == nil then
    return false
  end
  for _, g in pairs(piece.groups) do
    if g:GetAnimations() ~= nil then
      return true
    end
  end
  return false
end

-- play starts a piece's motion from its own phase (Play's offset); a group already playing goes on.
---@private
---@param piece NextOrnamentPiece
function setProto:play(piece)
  for _, g in pairs(piece.groups or {}) do
    if g:GetAnimations() ~= nil then
      g:Play(false, piece.phase)
    end
  end
end

-- Start plays the motion of every piece shown at the panel's size; one a size switch shows later moves at once. As
-- the panel shows, a unit's portrait is drawn again: the NPC it belongs to may be another one, or none.
function setProto:Start()
  self.running = true
  for i = 1, self.count do
    local piece = self.pieces[i]
    if piece.spec.Unit ~= nil then
      self:art(piece)
    end
    if piece.shown then
      self:play(piece)
    end
  end
  self:Tile()
  self:drive()
end

-- luaMotion says whether a piece moves on the set's driver: art that scrolls (a tiled piece's Scroll), glitches, blinks
-- or flickers.
---@param piece NextOrnamentPiece
---@return boolean
local function luaMotion(piece)
  local M = piece.spec and piece.spec.Motion
  return M ~= nil and (M.Glitch ~= nil or M.Blink ~= nil or M.Flicker ~= nil or M.Flash ~= nil or M.Boil ~= nil
    or (M.Scroll ~= nil and piece.spec.Tile ~= nil))
end

-- drive runs the set's driver while a piece shown moves on it (Scroll, Glitch, Blink, Flicker), and stops it when none
-- does. A child
-- of the panel's frame: it stops while the panel hides.
---@private
function setProto:drive()
  local any = false
  for i = 1, self.count do
    local piece = self.pieces[i]
    if piece.shown and luaMotion(piece) then
      any = true
    end
  end
  if not any then
    if self.driver ~= nil then
      self.driver:SetScript("OnUpdate", nil)
    end
    return
  end
  if self.driver == nil then
    self.driver = CreateFrame("Frame", nil, self.panel.frame)
  end
  self.driver:SetScript("OnUpdate", function(_, elapsed)
    self:Step(elapsed)
  end)
end

-- Step moves the pieces on the driver elapsed seconds along: art that scrolls moves on (Motion.Scroll: X units a second
-- toward the outer side, Y down; kept within a tile), a piece that glitches waits for its next glitch, or rolls a
-- glitch under way anew every GLITCH_STEP until it ends, back at rest (Motion.Glitch), one that blinks waits for its
-- next blink or holds one shut (Motion.Blink), one that flickers wanders its alpha on (Motion.Flicker), and one that
-- boils is drawn again a pose at a time (Motion.Boil).
---@param elapsed number
function setProto:Step(elapsed)
  for i = 1, self.count do
    local piece = self.pieces[i]
    local o = piece.spec
    local M = o.Motion
    if piece.shown and M ~= nil then
      if M.Scroll ~= nil and o.Tile ~= nil then
        piece.scrollU = ((piece.scrollU or 0) - (M.Scroll.X or 0) * elapsed / o.Tile) % 1
        piece.scrollV = ((piece.scrollV or 0) - (M.Scroll.Y or 0) * elapsed / o.Tile) % 1
        self:tilePiece(piece)
      end
      if M.Glitch ~= nil then
        self:glitchStep(piece, M.Glitch, elapsed)
      end
      if M.Blink ~= nil then
        self:blinkStep(piece, M.Blink, elapsed)
      end
      if M.Flicker ~= nil then
        self:flickerStep(piece, M.Flicker, elapsed)
      end
      if M.Flash ~= nil then
        self:flashStep(piece, M.Flash, elapsed)
      end
      if M.Boil ~= nil then
        self:boilStep(piece, M.Boil, elapsed)
      end
    end
  end
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * ornaments.Random()
end

-- boilStep draws a piece again FPS times a second (asked, of the Papercraft theme's doodles: stop motion, "imperfect in
-- their placement from frame to frame"): another of its Frames, never the same one twice running, as a hand-drawn
-- animation's lines shimmer, and up to Jiggle units off its place, on whole pixels.
---@private
---@param piece NextOrnamentPiece
---@param B table
---@param elapsed number
function setProto:boilStep(piece, B, elapsed)
  local st = piece.boiling
  if st == nil then
    st = { left = 1 / B.FPS }
    piece.boiling = st
  end
  st.left = st.left - elapsed
  if st.left > 1e-9 then
    return
  end
  st.left = math.max(st.left + 1 / B.FPS, 0)
  local frames = piece.spec.Frames or 1
  if frames > 1 then
    local shift = 1 + math.floor(ornaments.Random() * (frames - 1))
    piece.drawing = ((piece.drawing or 1) - 1 + shift) % frames + 1
  end
  local jiggle = B.Jiggle or 0
  if jiggle ~= 0 then
    piece.jx = pixel:Snap(piece.texture, (2 * ornaments.Random() - 1) * jiggle)
    piece.jy = pixel:Snap(piece.texture, (2 * ornaments.Random() - 1) * jiggle)
    self:place(piece)
  end
  self:tilePiece(piece)
end

-- blinkStep blinks a piece now and then (asked, of the Halloween theme's black cat, next-themes.md §23): it waits Every
-- (soonest, latest), is shut for Time (drawn at no alpha), and now and then (Twice: the share of blinks) blinks again
-- as soon as it has been open as long as it was shut, never a third time.
---@private
---@param piece NextOrnamentPiece
---@param B table
---@param elapsed number
function setProto:blinkStep(piece, B, elapsed)
  local st = piece.blinking
  if st == nil then
    st = { wait = between(B.Every), second = false }
    piece.blinking = st
  end
  local time = B.Time or 0.12
  if st.shut ~= nil then
    st.shut = st.shut - elapsed
    if st.shut <= 0 then
      st.shut = nil
      piece.shut = nil
      if not st.second and ornaments.Random() < (B.Twice or 0) then
        st.second = true
        st.wait = time
      else
        st.second = false
        st.wait = between(B.Every)
      end
      self:fade(piece)
    end
    return
  end
  st.wait = st.wait - elapsed
  if st.wait <= 0 then
    st.shut = time
    piece.shut = true
    self:fade(piece)
  end
end

-- flickerStep flickers a piece like a candle (the Halloween theme's jack-o'-lantern): its alpha wanders, never still,
-- between Low of its own and its own, toward somewhere new every half to one and a half of a Speed'th of a second.
---@private
---@param piece NextOrnamentPiece
---@param F table
---@param elapsed number
function setProto:flickerStep(piece, F, elapsed)
  local st = piece.flick
  if st == nil then
    st = { at = 1, to = 1, left = 0 }
    piece.flick = st
  end
  local low, speed = F.Low or 0.6, F.Speed or 8
  st.left = st.left - elapsed
  if st.left <= 0 then
    st.to = low + (1 - low) * ornaments.Random()
    st.left = (0.5 + ornaments.Random()) / speed
  end
  st.at = st.at + (st.to - st.at) * math.min(1, elapsed * speed * 1.5)
  piece.flicker = st.at
  self:fade(piece)
end

-- flashStep flashes a piece now and then (asked: the Make It So theme's comm badge, next-themes.md §24): unseen at rest,
-- it waits First after the panel shows (else Every: soonest, latest), then over Time it comes up to its alpha and goes
-- out again (half a sine), and waits Every for the next.
---@private
---@param piece NextOrnamentPiece
---@param F table
---@param elapsed number
function setProto:flashStep(piece, F, elapsed)
  local st = piece.flashing
  if st == nil then
    st = { wait = F.First or between(F.Every) }
    piece.flashing = st
  end
  local time = F.Time or 0.3
  if st.left == nil then
    st.wait = st.wait - elapsed
    if st.wait > 0 then
      return
    end
    -- What it waited past is how far into its flash it is.
    st.left = time + st.wait
  else
    st.left = st.left - elapsed
  end
  if st.left <= 0 then
    st.left = nil
    st.wait = between(F.Every)
    piece.flash = 0
  else
    piece.flash = math.sin(math.pi * (1 - st.left / time))
  end
  self:fade(piece)
end

-- nextWait is how long a piece waits for its next glitch: Every on average, from 0.3 to 1.7 of it.
---@param G table
---@return number
local function nextWait(G)
  return (G.Every or 5) * (0.3 + 1.4 * ornaments.Random())
end

---@private
---@param piece NextOrnamentPiece
---@param G table
---@param elapsed number
function setProto:glitchStep(piece, G, elapsed)
  local st = piece.glitch
  if st == nil then
    st = { wait = nextWait(G) }
    piece.glitch = st
  end
  if st.left ~= nil then
    st.left = st.left - elapsed
    if st.left <= 0 then
      st.left = nil
      st.wait = nextWait(G)
      self:rest(piece)
      return
    end
    st.roll = st.roll - elapsed
    if st.roll <= 0 then
      self:roll(piece, G)
    end
    return
  end
  st.wait = st.wait - elapsed
  if st.wait <= 0 then
    st.left = G.Hold or 0.12
    self:roll(piece, G)
  end
end

-- roll jumps a piece up to Jump units either way across and up or down (on whole pixels), blinks it to Blink of its
-- alpha half the time, and slips its art up to Slip of a tile either way.
---@private
---@param piece NextOrnamentPiece
---@param G table
function setProto:roll(piece, G)
  local random, t = ornaments.Random, piece.texture
  local jump = G.Jump or 0
  piece.jx = pixel:Snap(t, (2 * random() - 1) * jump)
  piece.jy = pixel:Snap(t, (2 * random() - 1) * jump)
  piece.blink = random() < 0.5 and (G.Blink or 1) or 1
  piece.slip = (2 * random() - 1) * (G.Slip or 0)
  piece.glitch.roll = ornaments.GLITCH_STEP
  self:show(piece)
end

-- rest puts a glitched piece back: no jump, blink or slip.
---@private
---@param piece NextOrnamentPiece
function setProto:rest(piece)
  piece.jx, piece.jy, piece.blink, piece.slip = nil, nil, nil, nil
  self:show(piece)
end

-- show draws a piece as its glitch state says: placed, its art's coordinates, its alpha (fade).
---@private
---@param piece NextOrnamentPiece
function setProto:show(piece)
  self:place(piece)
  self:tilePiece(piece)
  self:fade(piece)
end

-- fade draws a piece at its alpha: its own, times a glitch's blink, a flicker's share, and none while a blink has it
-- shut.
---@private
---@param piece NextOrnamentPiece
function setProto:fade(piece)
  local _, _, _, a = style:RGBA(piece.spec.Color or "White", piece.spec.Alpha)
  local M = piece.spec.Motion
  local flash = 1
  if M ~= nil and M.Flash ~= nil then
    flash = piece.flash or 0
  end
  piece.texture:SetAlpha(piece.shut and 0 or a * (piece.blink or 1) * (piece.flicker or 1) * flash)
end

---@private
---@param piece NextOrnamentPiece
function setProto:stopPiece(piece)
  for _, g in pairs(piece.groups or {}) do
    g:Stop()
  end
end

-- Stop ends every piece's motion, back at rest (the panel hid): a glitch, a blink or a flicker under way ends.
function setProto:Stop()
  self.running = false
  if self.driver ~= nil then
    self.driver:SetScript("OnUpdate", nil)
  end
  for _, piece in ipairs(self.pieces) do
    self:stopPiece(piece)
    if piece.glitch ~= nil then
      piece.glitch = nil
      if piece.spec ~= nil then
        self:rest(piece)
      end
    end
    if piece.boiling ~= nil then
      piece.boiling, piece.drawing, piece.jx, piece.jy = nil, nil, nil, nil
      if piece.spec ~= nil then
        self:place(piece)
        self:tilePiece(piece)
      end
    end
    if piece.blinking ~= nil or piece.flick ~= nil or piece.flashing ~= nil then
      piece.blinking, piece.shut, piece.flick, piece.flicker = nil, nil, nil, nil
      piece.flashing, piece.flash = nil, nil
      if piece.spec ~= nil then
        self:fade(piece)
      end
    end
  end
end

-- MovingParts adds the pieces shown with motion to skip: they rest nowhere, so the pixel checks leave them out.
---@param skip table<table, boolean>
function setProto:MovingParts(skip)
  for i = 1, self.count do
    local piece = self.pieces[i]
    if piece.shown and moving(piece) then
      skip[piece.texture] = true
    end
  end
end
end

do
local style = modules.NextStyle
local pixel = modules.NextPixel
local ornaments = modules.NextOrnaments
local const = modules.Constants
local menuButton = addon:NewModule("NextMenuButton")
local buttonProto = {}
local function panelName(kind)
  for name, kindName in pairs(ornaments.PANELS) do
    if const.BAG_KIND[kindName] == kind then
      return name
    end
  end
  return nil
end

-- over is a bag button's spec with what a panel's own entry (its Panels) names over it.
---@param M table
---@param own? table
---@return table
local function over(M, own)
  if own == nil then
    return M
  end
  local spec = {}
  for k, v in pairs(M) do
    spec[k] = v
  end
  for k, v in pairs(own) do
    spec[k] = v
  end
  return spec
end

-- Spec returns the theme's menu button for the panel: Header.Buttons.Menu, with what its Panels entry for the panel
-- names over it (the vendor's portrait in place of the bag); nil for a theme without one.
---@return table?
function buttonProto:Spec()
  local M = style.Theme.Header.Buttons.Menu
  if type(M) ~= "table" then
    return nil
  end
  local name = panelName(self.panel.kind)
  return over(M, M.Panels and name and M.Panels[name] or nil)
end

-- Reach is how far a bag button (Header.Buttons.Menu) reaches past the body's top and past its bottom, in its units, as Style
-- places it on a grid of unit (pixel:UnitAt), each offset and size in whole pixels of it as Style rounds them: from its corner
-- by its own anchor, Y down, its height, and its art past it (its layers' and its highlight's insets, negative reaching past);
-- the most of every panel's own (Panels: the vendor's portrait); none without one. A docked panel keeps it clear of the
-- screen's top and bottom (Panel.DockMargin, NextPanel:DockInsets).
---@param M? table|false
---@param unit number
---@return number top, number bottom
function menuButton:Reach(M, unit)
  if type(M) ~= "table" then
    return 0, 0
  end
  local specs = { M }
  for _, own in pairs(M.Panels or {}) do
    table.insert(specs, over(M, own))
  end
  local above, below = 0, 0
  for _, spec in ipairs(specs) do
    local function past(side)
      local most = 0
      for _, layer in ipairs(spec.Layers or {}) do
        most = math.max(most, -pixel:SnapIn(unit, (layer.Inset or {})[side] or 0))
      end
      if spec.Highlight then
        most = math.max(most, -pixel:SnapIn(unit, (spec.Highlight.Inset or {})[side] or 0))
      end
      return most
    end
    -- Its anchor sits Y below its corner (Style: SetPoint(anchor, body, point, x, -y)).
    local y, h = -pixel:SnapIn(unit, spec.Y or 0), pixel:LengthIn(unit, spec.Height)
    local byTop = (spec.Anchor or spec.Point):sub(1, 3) == "TOP"
    if spec.Point:sub(1, 3) == "TOP" then
      above = math.max(above, y + (byTop and 0 or h) + past("Top"))
    else
      below = math.max(below, -(y - (byTop and h or 0)) + past("Bottom"))
    end
  end
  return above, below
end

-- Room says how much of the title's row the button takes from the body's inner side and from its outer side: from its
-- side to its far edge, for a button at a top corner (none for no button, or one at a bottom corner).
---@return number inner, number outer
function buttonProto:Room()
  local M = self:Spec()
  if M == nil or M.Point:sub(1, 3) ~= "TOP" then
    return 0, 0
  end
  local body = self.panel.body
  local room = math.max(0, pixel:Snap(body, M.X or 0) + pixel:Length(body, M.Width))
  if M.Point == "TOPINNER" then
    return room, 0
  end
  return 0, room
end

-- place anchors a layer or the highlight into the button by its Inset (Left, Right, Top, Bottom; negative reaches
-- past), in whole pixels (docs/next-pixel-perfect.md).
---@param t Texture
---@param inset? table
function buttonProto:place(t, inset)
  inset = inset or {}
  local frame = self.frame
  t:ClearAllPoints()
  t:SetPoint("TOPLEFT", frame, "TOPLEFT", pixel:Snap(frame, inset.Left or 0), -pixel:Snap(frame, inset.Top or 0))
  t:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -pixel:Snap(frame, inset.Right or 0), pixel:Snap(frame, inset.Bottom or 0))
end

-- draw paints a layer or the highlight: its art (NextOrnaments:DrawArt: a unit's portrait while there is one, an atlas,
-- a file), cropped to its TexCoords, in its color, alpha, blend mode and desaturation; one naming only a color, filled
-- with it (the dark disc under a portrait).
---@param t Texture
---@param spec table
local function draw(t, spec)
  local r, g, b, a = style:RGBA(spec.Color or "White", spec.Alpha)
  local c = spec.TexCoords
  if spec.Texture == nil and spec.Atlas == nil and spec.Unit == nil and spec.Color ~= nil then
    t:SetColorTexture(r, g, b, a)
    r, g, b, a = 1, 1, 1, 1
    c = nil
  else
    ornaments:DrawArt(t, spec)
  end
  if c ~= nil then
    t:SetTexCoord(c[1], c[2], c[3], c[4])
  else
    t:SetTexCoord(0, 1, 0, 1)
  end
  t:SetVertexColor(r, g, b, a)
  t:SetBlendMode(spec.BlendMode or "BLEND")
  t:SetDesaturated(spec.Desaturated == true)
end

-- Style draws the button from the theme, or hides it for a theme without one: at its corner (Point: TOPINNER,
-- TOPOUTER, BOTTOMINNER, BOTTOMOUTER, by its own Anchor, the same corner when unset), X toward the body's middle and Y
-- down, mirrored on a panel whose inner side is on the right; Width x Height; its Layers in order, each inset into it,
-- cut by its Mask, never flipped (a portrait, a bag), each a file, an atlas, a unit's portrait or only a color; its
-- Highlight over them.
function buttonProto:Style()
  local M = self:Spec()
  local frame = self.frame
  if M == nil then
    frame:Hide()
    return
  end
  local body = self.panel.body
  local point, anchor = ornaments.CORNERS[M.Point], ornaments.CORNERS[M.Anchor or M.Point]
  if self.panel.side == "LEFT" then
    point, anchor = ornaments.MIRRORED[point], ornaments.MIRRORED[anchor]
  end
  local x, y = pixel:Snap(body, M.X or 0), pixel:Snap(body, M.Y or 0)
  frame:ClearAllPoints()
  frame:SetPoint(anchor, body, point, point:find("LEFT") and x or -x, -y)
  pixel:Size(frame, M.Width, M.Height)
  local list = M.Layers or {}
  for i, spec in ipairs(list) do
    local t = self.layers[i]
    if t == nil then
      t = frame:CreateTexture(nil, "ARTWORK")
      self.layers[i] = t
    end
    t:SetDrawLayer(spec.Layer or "ARTWORK", spec.SubLevel or math.min(7, i - 1))
    self:place(t, spec.Inset)
    draw(t, spec)
    self.masks[i] = ornaments:Cut(t, spec.Mask, frame, self.masks[i], false)
    t:Show()
  end
  for i = #list + 1, #self.layers do
    self.masks[i] = ornaments:Cut(self.layers[i], nil, frame, self.masks[i], false)
    self.layers[i]:Hide()
  end
  local H = M.Highlight
  if H then
    self:place(self.highlight, H.Inset)
    -- A texture's alpha is its vertex color's: colored again, it keeps the alpha it fades through (next-themes.md §10).
    local alpha = self.highlight:GetAlpha()
    draw(self.highlight, H)
    self.glow = H.Alpha or 1
    self.highlight:SetAlpha(math.min(alpha, self.glow))
    self.highlight:SetDrawLayer(H.Layer or "OVERLAY", H.SubLevel or 7)
    self.highlight:Show()
  else
    self.highlight:Hide()
  end
  frame:Show()
end

-- Paint draws the button again: a unit's portrait, which the panel's showing may have changed (a new vendor).
function buttonProto:Paint()
  self:Style()
end


function menuButton:Create(panel)
  local frame = CreateFrame('Button', nil, panel.frame)
  frame:SetFrameLevel(panel.overlay:GetFrameLevel() + 3)
  local button = setmetatable({panel=panel, frame=frame, layers={}, masks={}, glow=1,
    highlight=frame:CreateTexture(nil, 'OVERLAY', nil, 7)}, {__index=buttonProto})
  button.highlight:SetAlpha(0)
  frame:SetScript('OnEnter', function() button.highlight:SetAlpha(button.glow) end)
  frame:SetScript('OnLeave', function() button.highlight:SetAlpha(0) end)
  return button
end

end

do
local controls=modules.NextControls
local pixel=modules.NextPixel
local fills=modules.NextFill
local scrollBar=addon:NewModule("NextScrollBar")
local barProto={}
function barProto:HideNow()
  self.idle = controls:Theme("ScrollBar").Linger
  self.frame:SetAlpha(0)
end
function barProto:UpdateFade(elapsed)
  local S = controls:Theme("ScrollBar")
  if self.frame:IsMouseOver() or self.dragging then
    self.idle = 0
  else
    self.idle = self.idle + elapsed
  end
  local alpha = self.frame:GetAlpha()
  if self.idle < S.Linger then
    alpha = math.min(1, alpha + elapsed / S.FadeIn)
  else
    alpha = math.max(0, alpha - elapsed / S.FadeOut)
  end
  if alpha ~= self.frame:GetAlpha() then
    self.frame:SetAlpha(alpha)
  end
end
function barProto:StopFade(reset)
  if self.driver then self.driver:SetScript('OnUpdate',nil)end
  if reset and self.autoHide then self:HideNow()end
end
-- Same source fade clock, scheduled only until its idle/hover endpoint. No idle polling.
function barProto:WakeFade(moved)
  if not self.autoHide or not self.frame:IsVisible() or (self.ownerView and not self.ownerView.shown)then return end
  if moved then self.idle=0 end
  local S=controls:Theme('ScrollBar')
  local over=self.frame:IsMouseOver() or self.dragging
  if (over and self.frame:GetAlpha()>=1)or(not over and self.idle>=S.Linger and self.frame:GetAlpha()<=0)then return end
  self.driver=self.driver or CreateFrame('Frame',nil,self.frame)
  self.driver:SetScript('OnUpdate',function(_,elapsed)
    if not self.frame:IsVisible() or (self.ownerView and not self.ownerView.shown)then self:StopFade(true);return end
    self:UpdateFade(elapsed)
    local active=self.frame:IsMouseOver() or self.dragging
    if (active and self.frame:GetAlpha()>=1)or(not active and self.idle>=controls:Theme('ScrollBar').Linger and self.frame:GetAlpha()<=0)then self:StopFade()end
  end)
end
function barProto:Style()
  local S = controls:Theme("ScrollBar")
  local frame, parent = self.frame, self.frame:GetParent()
  frame:ClearAllPoints()
  pixel:Point(frame, "TOPRIGHT", parent, "TOPRIGHT", -S.Inset, 0)
  pixel:Point(frame, "BOTTOMRIGHT", parent, "BOTTOMRIGHT", -S.Inset, 0)
  pixel:Width(frame, S.Width)
  pixel:Width(self.track, S.Size)
  local x = pixel:Middle(frame, frame:GetWidth(), self.track:GetWidth())
  local trackFrame = self.trackFrame
  trackFrame:ClearAllPoints()
  trackFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", x, 0)
  trackFrame:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, 0)
  pixel:Width(trackFrame, S.Size)
  controls:Paint(self.track, S.Track)
  self:Paint()
  self:Layout()
end

function barProto:Paint()
  local S = controls:Theme("ScrollBar")
  local active = self.hovered or self.dragging
  pixel:Width(self.thumb, active and S.HoverSize or S.Size)
  controls:Paint(self.thumbTexture, self.dragging and S.ThumbDrag or (self.hovered and S.ThumbHover or S.Thumb))
  self:Layout()
end

-- deepest returns the highest frame level in frame and every frame below it, skip and its frames left out.
---@param frame Frame
---@param skip Frame
---@return number
local function deepest(frame, skip)
  local level = frame:GetFrameLevel()
  for _, child in ipairs({ frame:GetChildren() }) do
    if child ~= skip then
      level = math.max(level, deepest(child, skip))
    end
  end
  return level
end

function barProto:Raise()
  local frame=self.frame
  frame:SetFrameLevel(deepest(frame:GetParent(),frame)+1)
end

function barProto:thumbHeight()
  local frame = self.frame
  local height = frame:GetHeight()
  local S = controls:Theme("ScrollBar")
  return math.min(height, math.max(pixel:Length(frame, S.MinThumb), pixel:Snap(frame, height * self.visible)))
end

function barProto:Layout()
  local frame = self.frame
  local height = frame:GetHeight()
  local thumb = self:thumbHeight()
  self.thumb:SetHeight(thumb)
  self.thumb:ClearAllPoints()
  self.thumb:SetPoint("TOPLEFT", frame, "TOPLEFT", pixel:Middle(frame, frame:GetWidth(), self.thumb:GetWidth()),
    -pixel:Snap(frame, (height - thumb) * self.percentage))
end

function barProto:cursorDown()
  local top = self.frame:GetTop()
  if top == nil then
    return nil
  end
  local _, y = GetCursorPosition()
  return top - y / self.frame:GetEffectiveScale()
end

function barProto:CanInteract()
  local owner=self.ownerView
  return owner==nil or (owner.shown==true and owner.contract.design=='next'
    and owner.nextPresenter and owner.nextPresenter.active==true)
end

function barProto:StartDrag(button)
  if not self:CanInteract() then return end
  local down = button == "LeftButton" and self:cursorDown()
  if not down then
    return
  end
  local height, thumb = self.frame:GetHeight(), self:thumbHeight()
  self.grab = down - (height - thumb) * self.percentage
  self.dragging = true
  self:Paint()
  self:WakeFade(false)
  addon.SetScript(self.thumb, "OnUpdate", function() self:UpdateDrag() end)
end

function barProto:UpdateDrag()
  if not self:CanInteract() then return end
  if not IsMouseButtonDown("LeftButton") then
    self:StopDrag()
    return
  end
  local down = self:cursorDown()
  local room = self.frame:GetHeight() - self:thumbHeight()
  if down == nil or room <= 0 or self.box == nil then
    return
  end
  local percentage = math.max(0, math.min(1, (down - self.grab) / room))
  self.box:SetScrollPercentage(percentage, true)
end

function barProto:StopDrag()
  if not self.dragging then
    return
  end
  self.dragging = false
  self.thumb:SetScript("OnUpdate", nil)
  self:Paint()
  self:WakeFade(false)
end

function barProto:OnTrackClick(button)
  if not self:CanInteract() then return end
  local down = button == "LeftButton" and self:cursorDown()
  if not down or self.box == nil then
    return
  end
  local height, thumb = self.frame:GetHeight(), self:thumbHeight()
  local top = (height - thumb) * self.percentage
  local box = self.box
  if down < top then
    box:ScrollToOffset(box:GetDerivedScrollOffset() - box:GetVisibleExtent())
  elseif down > top + thumb then
    box:ScrollToOffset(box:GetDerivedScrollOffset() + box:GetVisibleExtent())
  end
end

function barProto:OnWheel(delta)
  if not self:CanInteract() then return end
  local box = self.box
  if box == nil then
    return
  end
  local direction = delta < 0 and ScrollControllerMixin.Directions.Increase or ScrollControllerMixin.Directions.Decrease
  box:ScrollInDirection(box:CalculatePanExtentPercentage(), direction)
end

function barProto:SetHovered(hovered)
  if not self:CanInteract() then return end
  self.hovered = hovered
  self:Paint()
  self:WakeFade(false)
end
function scrollBar:Create(parent,opts)
  local frame = CreateFrame('Button', nil, parent)
  local track = frame:CreateTexture(nil, 'BACKGROUND')
  local region = CreateFrame('Frame', nil, frame)
  local thumb = CreateFrame('Frame', nil, frame)
  local picture = thumb:CreateTexture(nil, 'ARTWORK')
  fills:Wrap(track, region)
  fills:Wrap(picture, thumb)
  local bar = setmetatable({frame=frame, track=track, trackFrame=region, thumb=thumb,
    thumbTexture=picture, visible=1, percentage=0, hovered=false, dragging=false,idle=0,autoHide=opts and opts.AutoHide==true}, {__index=barProto})
  frame:EnableMouseWheel(true)
  frame:SetScript('OnMouseWheel', function(_, delta) bar:OnWheel(delta) end)
  frame:SetScript('OnMouseDown', function(_, key) bar:OnTrackClick(key) end)
  frame:SetScript('OnEnter', function() bar:SetHovered(true) end)
  frame:SetScript('OnLeave', function() bar:SetHovered(false) end)
  frame:SetScript('OnHide',function()bar:StopFade(true)end)
  frame:SetScript('OnShow',function()if bar.autoHide then bar:HideNow();bar:WakeFade(false)end end)
  thumb:EnableMouse(true)
  thumb:SetScript('OnEnter',function()bar:SetHovered(true)end)
  thumb:SetScript('OnLeave',function()bar:SetHovered(false)end)
  thumb:SetScript('OnMouseDown', function(_, key) bar:StartDrag(key) end)
  thumb:SetScript('OnMouseUp', function() bar:StopDrag() end)
  if bar.autoHide then bar:HideNow()end
  return bar
end

end


do
local style=modules.NextStyle
local pixel=modules.NextPixel
-- NextGlass draws a Next theme's body as a pane of glass (Panel.Glass, next-themes-glass.md §26; the Rainy Window
-- theme; asked: "that rainy glass pane was... chefs kiss", then of a bag's clarity, smoked glass whose tint the player
-- sets). Glass has no shader: it is blend modes, alpha and a light worked out in Lua.
--   Tint: a MOD texture over the fill multiplies the world behind by the smoke's color (it darkens, never brightens, so
--     nothing bright behind the bag washes its items out), Strength of the way from clear to the smoke (the player's
--     Glass Tint); a Veil BLENDed over it scatters light, lifting the dark and flattening detail behind the glass.
--   Grain: the glass's texture, tiled over it.
--   Reflections: bands of reflected light across the body, their art repeating along texture coordinates turned to
--     Angle, so the body's own rect cuts them; they hold Parallax of the way still on the screen as the bag moves
--     (moving only 1 - Parallax of the way with it), the glass sliding under them, as a room's reflection does in a
--     window.
--   Lamp: the pointer is a lamp. A soft light on the body under it (its art's coordinates centred there, clamped to
--     nothing past the art's edge, so it is cut at the body's edges too), glints along the body's edges near it (Rim),
--     and each drop's highlight on the side toward it and the light it focuses on the far side (the sky above, without
--     it). Reach is how far it lights.
--   Rain: drops on the body behind the content (Density of them to every 100 x 100 units), beading up one after another
--     as the panel shows (each somewhere in Appear), a few Runners swelling, then running down in fits, a slide and a
--     catch, leaving beads behind that dry; none starts again in combat.
--   Presence: a panel fading in or out (NextSheen) fades its tint's strength with it (SetPresence), so the smoke fades
--     with the panel whatever the client does with a MOD texture's alpha.
--   Lightning: now and then (Every), a flash over the body over Time, lighting its drops and edges; none in combat.
-- Everything is the panel frame's own textures, under its tabs and content. It moves only while the panel shows (its
-- driver is a child of the panel's frame).
---@class NextGlass: AceModule
local glass = addon:NewModule('NextGlass')

-- Where the glass takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
glass.Random = math.random

-- The keys of Panel.Glass and of each of its parts, for SonataNext:Check.
glass.KEYS = { Tint = true, Grain = true, Reflections = true, Lamp = true, Rim = true, Rain = true, Lightning = true }
glass.TINT_KEYS = { Color = true, Strength = true, Veil = true }
glass.VEIL_KEYS = { Color = true, Alpha = true }
glass.GRAIN_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true, Size = true }
glass.REFLECTION_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true, Angle = true, Period = true,
  Parallax = true }
glass.LAMP_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true, Size = true, Reach = true }
glass.RIM_KEYS = { Color = true, Alpha = true, Size = true, Piece = true }
glass.RAIN_KEYS = { Texture = true, Color = true, Alpha = true, Density = true, Size = true, Appear = true,
  Highlight = true, Caustic = true, Runners = true }

-- How long a drop takes to bead up once its turn comes (Rain.Appear).
local BEAD_TIME = 0.3
glass.SHINE_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true }
glass.RUNNER_KEYS = { Count = true, Size = true, Speed = true, Wait = true, Slide = true, Catch = true, Every = true,
  Beads = true, BeadSize = true, BeadLife = true }
glass.LIGHTNING_KEYS = { Every = true, Time = true, Color = true, Alpha = true }

-- Every panel's glass, so a new tint reaches them all at once (Retint).
glass.sets = setmetatable({}, { __mode = "k" })

-- The textures over the whole body or fill, made once with the panel.
local SURFACES = { "tint", "veil", "grain", "reflections", "lamp", "flash" }

---@class (exact) NextGlassDrop
---@field body Texture
---@field highlight Texture
---@field caustic Texture
---@field x number Its middle, from the panel's top left.
---@field y number Down from the panel's top.
---@field size number Across.
---@field scale number Of its size it shows (a runner swells).
---@field fade number 0 to 1.
---@field life number A bead's seconds left (0: none).
---@field max? number A bead's whole life.
---@field wait? number A runner's seconds still swelling.
---@field vy? number A runner's speed down.
---@field run? number A runner's seconds left sliding, or caught.
---@field lastBead? number Where a runner last left a bead.
---@field dormant? boolean A runner gone off the bottom in combat, waiting to start again.

---@class (exact) NextGlassRim
---@field texture Texture
---@field x number Its middle, from the panel's top left.
---@field y number
---@field nx number The way the edge faces, y down.
---@field ny number

---@class NextGlassSet
---@field panel table The panel: its frame, body, fill, BodyLeft and BodyWidth.
---@field driver Frame
---@field onUpdate fun(frame: Frame, elapsed: number)
---@field tint Texture
---@field veil Texture
---@field grain Texture
---@field reflections Texture
---@field lamp Texture
---@field flash Texture
---@field rims NextGlassRim[]
---@field drops NextGlassDrop[] Still on the glass.
---@field runners NextGlassDrop[]
---@field beads NextGlassDrop[]
---@field nextBead number
---@field pool Texture[]
---@field running boolean
---@field px? number The pointer, from the panel's top left (nil: not known).
---@field py? number
---@field near boolean The pointer was near enough to light anything.
---@field left? number The frame's left and top the reflections were laid for.
---@field top? number
---@field bright number The lightning's flash now, 0 to 1.
---@field strike? {t: number} A flash under way.
---@field untilStrike? number
local setProto = {}
-- No native profiling registration.

---@param v number
---@param lo number
---@param hi number
---@return number
local function clamp(v, lo, hi)
  return math.max(lo, math.min(hi, v))
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * glass.Random()
end

-- Spec returns the theme's Panel.Glass, nil without one.
---@return table?
function glass:Spec()
  return style.Theme.Panel.Glass or nil
end

-- Tint returns the theme's glass at its strength: the color the tint multiplies the world by, and the veil's color and
-- alpha. Clear (white, no veil) without one.
---@return number r, number g, number b, number vr, number vg, number vb, number va
function glass:Tint()
  local G = self:Spec()
  local T = G and G.Tint
  if not T then
    return 1, 1, 1, 1, 1, 1, 0
  end
  local s = clamp(T.Strength or 0, 0, 1)
  local r, g, b = style:RGBA(T.Color or "White")
  local vr, vg, vb, va = 1, 1, 1, 0
  if T.Veil then
    vr, vg, vb = style:RGBA(T.Veil.Color or "White")
    va = (T.Veil.Alpha or 0) * s
  end
  return 1 - s * (1 - r), 1 - s * (1 - g), 1 - s * (1 - b), vr, vg, vb, va
end

-- Retint draws every panel's tint again: the player changed its strength.
function glass:Retint()
  for set in pairs(self.sets) do
    set:paintTint()
  end
end

---@param frame Frame
---@param anchor ScriptRegion
---@param layer string
---@param sublevel number
---@return Texture
local function surface(frame, anchor, layer, sublevel)
  local t = frame:CreateTexture(nil, layer, nil, sublevel)
  t:SetAllPoints(anchor)
  t:Hide()
  return t
end

-- Create gives a panel its glass, none until styled (Style).
---@param panel table
---@return NextGlassSet
function glass:Create(panel)
  local frame = panel.frame
  local set = setmetatable({ panel = panel, rims = {}, drops = {}, runners = {}, beads = {}, nextBead = 1, pool = {},
    running = false, near = false, bright = 0, presence = 1, beading = false }, { __index = setProto })
  set.tint = surface(frame, panel.fill, "BACKGROUND", 1)
  set.tint:SetColorTexture(1, 1, 1, 1)
  set.veil = surface(frame, panel.fill, "BACKGROUND", 2)
  set.veil:SetColorTexture(1, 1, 1, 1)
  set.grain = surface(frame, panel.fill, "BACKGROUND", 3)
  set.reflections = surface(frame, panel.body, "BORDER", 2)
  set.lamp = surface(frame, panel.body, "BORDER", 2)
  set.flash = surface(frame, panel.body, "BORDER", 5)
  set.flash:SetColorTexture(1, 1, 1, 1)
  set.driver = CreateFrame("Frame", nil, frame)
  set.onUpdate = function(_, elapsed)
    set:Step(elapsed)
  end
  self.sets[set] = true
  return set
end

-- area returns the body on the panel's frame: its left, width and height.
---@private
---@return number left, number width, number height
function setProto:area()
  local panel = self.panel
  return panel:BodyLeft(), panel:BodyWidth(), panel.frame:GetHeight()
end

---@private
---@return Texture
function setProto:texture(layer, sublevel)
  local t = table.remove(self.pool)
  if t == nil then
    t = self.panel.frame:CreateTexture(nil, layer, nil, sublevel)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer(layer, sublevel)
  t:SetTexCoord(0, 1, 0, 1)
  return t
end

---@private
---@param t Texture
function setProto:release(t)
  t:Hide()
  t:ClearAllPoints()
  table.insert(self.pool, t)
end

-- paintArt draws a surface from a part of the theme's glass (its texture loaded with a wrap mode, its color, blend mode
-- and alpha), or hides it without one.
---@param t Texture
---@param spec? table
---@param wrap string
---@param alpha? number
local function paintArt(t, spec, wrap, alpha)
  if not spec then
    t:Hide()
    return
  end
  local r, g, b = style:RGBA(spec.Color or "White")
  t:SetTexture(style:TexturePath(spec.Texture), wrap, wrap)
  t:SetBlendMode(spec.BlendMode or "ADD")
  t:SetVertexColor(r, g, b)
  t:SetAlpha(alpha or spec.Alpha or 1)
  t:Show()
end

-- paintTint draws the tint and the veil at the theme's strength (Tint), or hides them for glass without a tint.
function setProto:paintTint()
  local G = glass:Spec()
  if not (G and G.Tint) then
    self.tint:Hide()
    self.veil:Hide()
    return
  end
  local r, g, b, vr, vg, vb, va = glass:Tint()
  local p = self.presence
  self.tint:SetBlendMode("MOD")
  self.tint:SetVertexColor(1 - p * (1 - r), 1 - p * (1 - g), 1 - p * (1 - b))
  self.tint:SetAlpha(1)
  self.tint:Show()
  self.veil:SetBlendMode("BLEND")
  self.veil:SetVertexColor(vr, vg, vb)
  self.veil:SetAlpha(va * p)
  self.veil:Show()
end

-- SetPresence fades the tint and veil with the panel, 0 to 1 (NextSheen's open and close; 1 at rest).
---@param presence number
function setProto:SetPresence(presence)
  self.presence = presence
  self:paintTint()
end

-- clear gives back every rim piece and drop.
---@private
function setProto:clear()
  for _, piece in ipairs(self.rims) do
    self:release(piece.texture)
  end
  for _, list in ipairs({ self.drops, self.runners, self.beads }) do
    for _, d in ipairs(list) do
      self:release(d.body)
      self:release(d.highlight)
      self:release(d.caustic)
    end
  end
  self.rims, self.drops, self.runners, self.beads, self.nextBead = {}, {}, {}, {}, 1
end

---@private
---@param t Texture
---@param spec table
---@param blend string
local function paintDropPart(t, spec, blend)
  local r, g, b = style:RGBA(spec.Color or "White")
  t:SetTexture(style:TexturePath(spec.Texture))
  t:SetBlendMode(spec.BlendMode or blend)
  t:SetVertexColor(r, g, b)
  t:SetAlpha(0)
end

-- newDrop makes a drop's three textures: its body, its highlight and the light it focuses (its caustic), unseen until
-- drawn.
---@private
---@return NextGlassDrop
function setProto:newDrop()
  local R = glass:Spec().Rain
  local d = { body = self:texture("BORDER", 3), highlight = self:texture("BORDER", 3),
    caustic = self:texture("BORDER", 3), x = 0, y = 0, size = 1, scale = 1, fade = 1, life = 0 }
  paintDropPart(d.body, R, "BLEND")
  paintDropPart(d.highlight, R.Highlight or { Texture = "Glow" }, "ADD")
  paintDropPart(d.caustic, R.Caustic or { Texture = "Glow" }, "ADD")
  return d
end

---@param d NextGlassDrop
---@param shown boolean
local function showDrop(d, shown)
  d.body:SetShown(shown)
  d.highlight:SetShown(shown)
  d.caustic:SetShown(shown)
end

-- Style takes the theme's glass: its tint, grain, reflections, lamp and flash, its rim and its rain made again for it,
-- laid out (Layout). Moving while the panel showed, it moves on (Start).
function setProto:Style()
  local running = self.running
  self:Stop()
  self:clear()
  local G = glass:Spec()
  if not G then
    for _, key in ipairs(SURFACES) do
      self[key]:Hide()
    end
    -- Still showing: nothing moves (no driver without glass), but a theme with glass applied again moves at once.
    if running then
      self:Start()
    end
    return
  end
  self:paintTint()
  paintArt(self.grain, G.Grain, "REPEAT")
  paintArt(self.reflections, G.Reflections, "REPEAT")
  paintArt(self.lamp, G.Lamp, "CLAMPTOBLACKADDITIVE", 0)
  local L = G.Lightning
  if L then
    local r, g, b = style:RGBA(L.Color or "White")
    self.flash:SetBlendMode("ADD")
    self.flash:SetVertexColor(r, g, b)
    self.flash:SetAlpha(0)
    self.flash:Show()
  else
    self.flash:Hide()
  end
  local R = G.Rain
  if R then
    local U = R.Runners
    for _ = 1, U and U.Count or 0 do
      table.insert(self.runners, self:newDrop())
    end
    for _ = 1, U and U.Beads or 0 do
      local b = self:newDrop()
      b.life = 0
      table.insert(self.beads, b)
    end
  end
  self:Layout(true)
  if running then
    self:Start()
  end
end

-- Layout lays the glass out for the panel's size: its grain's tiles, its reflections, its rim, as many drops as its
-- body holds (counted here: a panel styles its glass as it is built, before it has a size), kept on the body (scattered
-- anew with scatter, a new style; else only those now off it), and every light drawn again.
---@param scatter? boolean
function setProto:Layout(scatter)
  local G = glass:Spec()
  if not G then
    return
  end
  local left, width, height = self:area()
  self.laid = { left, width, height }
  if G.Grain then
    local size = G.Grain.Size or 256
    self.grain:SetTexCoord(0, width / size, 0, height / size)
  end
  self:placeReflections()
  self:layoutRims()
  local R = G.Rain
  local count = R and math.max(0, math.floor((R.Density or 0) * width * height / 10000 + 0.5)) or 0
  while #self.drops > count do
    local d = table.remove(self.drops)
    self:release(d.body)
    self:release(d.highlight)
    self:release(d.caustic)
  end
  -- Drops made for a body that grows while the glass shows bead up in their own turn (Rain.Appear), as those it showed
  -- with did (found in review: they came in at full).
  local A = R and R.Appear
  while #self.drops < count do
    local d = self:newDrop()
    -- Small drops far more often than large.
    d.size = R.Size[1] + (R.Size[2] - R.Size[1]) * glass.Random() ^ 2
    d.x, d.y = left + width * glass.Random(), height * glass.Random()
    if self.running and A then
      d.appear, d.scale, d.fade = between(A), 0.3, 0
      self.beading = true
    end
    table.insert(self.drops, d)
  end
  for _, d in ipairs(self.drops) do
    if scatter or d.x < left or d.x > left + width or d.y > height then
      d.x = left + width * glass.Random()
      d.y = height * glass.Random()
    end
    showDrop(d, true)
  end
  -- What a smaller body leaves outside it: runners start again on it, drawn there at once, or in combat wait unseen as at
  -- the body's foot; beads dry at once (found in review: left drawn over the world for the rest of their wait or life;
  -- and in the third, started again in combat and drawn where they had been).
  local combat = InCombatLockdown()
  for _, d in ipairs(self.runners) do
    if not d.dormant and (d.x < left or d.x > left + width or d.y + d.size * d.scale / 2 > height) then
      if combat then
        d.dormant = true
        showDrop(d, false)
      else
        self:launch(d)
        self:drawDrop(d)
      end
    end
  end
  for _, b in ipairs(self.beads) do
    if b.life > 0 and (b.x < left or b.x > left + width or b.y + b.size / 2 > height) then
      b.life = 0
      showDrop(b, false)
    end
  end
  self:relight()
end

-- resized says whether the body is another size, or somewhere else on the frame, than the glass was last laid out for: a
-- small panel sized by a grip, fitted or snapped, none of which lays the panel's geometry out again (found in review).
---@private
---@return boolean
function setProto:resized()
  local laid = self.laid
  if laid == nil then
    return true
  end
  local left, width, height = self:area()
  return left ~= laid[1] or width ~= laid[2] or height ~= laid[3]
end

-- placeReflections turns the reflections' art across the body to the theme's Angle, its bands repeating every Period,
-- moved by Parallax of where the panel is on the screen.
---@private
function setProto:placeReflections()
  local G = glass:Spec()
  local F = G and G.Reflections
  local frame = self.panel.frame
  self.left, self.top = frame:GetLeft(), frame:GetTop()
  if not F then
    return
  end
  local left, width, height = self:area()
  local a = math.rad(F.Angle or 0)
  local nx, ny, tx, ty = -math.sin(a), math.cos(a), math.cos(a), math.sin(a)
  local shift = (F.Parallax or 0) * ((self.left or 0) * nx + (self.top or 0) * ny)
  local period = F.Period
  local function uv(x, y)
    return (x * nx + y * ny + shift) / period, (x * tx + y * ty) / period
  end
  local ulu, ulv = uv(left, 0)
  local llu, llv = uv(left, -height)
  local uru, urv = uv(left + width, 0)
  local lru, lrv = uv(left + width, -height)
  self.reflections:SetTexCoord(ulu, ulv, llu, llv, uru, urv, lru, lrv)
end

-- layoutRims cuts the body's edges into pieces about Piece long, each a strip Size thick inside the edge, on whole pixels
-- of the panel's grid (next-pixel-perfect.md): every piece ends where the next begins.
---@private
function setProto:layoutRims()
  for _, piece in ipairs(self.rims) do
    self:release(piece.texture)
  end
  self.rims = {}
  local R = glass:Spec().Rim
  if not R then
    return
  end
  local left, width, height = self:area()
  local frame = self.panel.frame
  local size = pixel:Length(frame, R.Size or 1)
  local function snap(v)
    return pixel:Snap(frame, v)
  end
  local r, g, b = style:RGBA(R.Color or "White")
  local function add(x, y, w, h, nx, ny)
    local t = self:texture("BORDER", 4)
    t:SetColorTexture(1, 1, 1, 1)
    t:SetBlendMode("ADD")
    t:SetVertexColor(r, g, b)
    t:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:Show()
    table.insert(self.rims, { texture = t, x = x + w / 2, y = y + h / 2, nx = nx, ny = ny })
  end
  local across = math.max(1, math.floor(width / R.Piece + 0.5))
  local down = math.max(1, math.floor(height / R.Piece + 0.5))
  local bottom, right = snap(height) - size, snap(left + width) - size
  for i = 1, across do
    local x1, x2 = snap(left + width * (i - 1) / across), snap(left + width * i / across)
    if x2 > x1 then
      add(x1, 0, x2 - x1, size, 0, -1)
      add(x1, bottom, x2 - x1, size, 0, 1)
    end
  end
  for i = 1, down do
    local y1, y2 = snap(height * (i - 1) / down), snap(height * i / down)
    if y2 > y1 then
      add(snap(left), y1, size, y2 - y1, -1, 0)
      add(right, y1, size, y2 - y1, 1, 0)
    end
  end
end

-- lampAt is how strongly the pointer lights a place on the panel's frame, 0 to 1.
---@private
---@param x number
---@param y number
---@return number
function setProto:lampAt(x, y)
  local L = glass:Spec().Lamp
  if not L or self.px == nil then
    return 0
  end
  local dx, dy = x - self.px, y - self.py
  return math.exp(-(dx * dx + dy * dy) / (L.Reach * L.Reach))
end

-- readPointer reads where the pointer is on the panel's frame, and says whether it moved.
---@private
---@return boolean
function setProto:readPointer()
  local frame = self.panel.frame
  local left, top = frame:GetLeft(), frame:GetTop()
  local px, py
  if left ~= nil and top ~= nil then
    local scale = frame:GetEffectiveScale()
    local x, y = GetCursorPosition()
    px, py = x / scale - left, top - y / scale
  end
  local moved = px ~= self.px or py ~= self.py
  self.px, self.py = px, py
  return moved
end

-- nearBody says whether the pointer is near enough to the body to light any of it.
---@private
---@return boolean
function setProto:nearBody()
  local L = glass:Spec().Lamp
  if not L or self.px == nil then
    return false
  end
  local left, width, height = self:area()
  local dx = math.max(0, left - self.px, self.px - left - width)
  local dy = math.max(0, -self.py, self.py - height)
  return dx * dx + dy * dy < (3 * L.Reach) ^ 2
end

-- drawLamp centres the lamp's light on the pointer: its art's coordinates over the body, so it is cut at the body's edges,
-- fading out as the pointer goes off it, gone at Reach away.
---@private
function setProto:drawLamp()
  local L = glass:Spec().Lamp
  if not L then
    return
  end
  if self.px == nil then
    self.lamp:SetAlpha(0)
    return
  end
  local left, width, height = self:area()
  local rx, ry = self.px - left, self.py
  local size = L.Size
  self.lamp:SetTexCoord((size / 2 - rx) / size, (width + size / 2 - rx) / size, (size / 2 - ry) / size,
    (height + size / 2 - ry) / size)
  local dx = math.max(0, -rx, rx - width)
  local dy = math.max(0, -ry, ry - height)
  local away = math.sqrt(dx * dx + dy * dy)
  self.lamp:SetAlpha((L.Alpha or 1) * clamp(1 - away / L.Reach, 0, 1))
end

-- shadeRims lights each piece of the rim by the lamp (squarer to it, brighter) and the lightning.
---@private
function setProto:shadeRims()
  local R = glass:Spec().Rim
  if not R then
    return
  end
  local low, high = R.Alpha[1], R.Alpha[2]
  for _, piece in ipairs(self.rims) do
    local light = 0
    local lamp = self:lampAt(piece.x, piece.y)
    if lamp > 0 then
      local dx, dy = self.px - piece.x, self.py - piece.y
      local d = math.sqrt(dx * dx + dy * dy)
      local facing = d < 1 and 1 or 0.6 + 0.4 * math.max(0, (dx * piece.nx + dy * piece.ny) / d)
      light = lamp * facing
    end
    piece.texture:SetAlpha(low + (high - low) * clamp(light + self.bright, 0, 1))
  end
end

-- drawDrop places a drop and lights it: its highlight on the side toward the light (the lamp, else the sky above), the
-- light it focuses on the far side, both brighter with the lamp close or the lightning.
---@private
---@param d NextGlassDrop
function setProto:drawDrop(d)
  local R = glass:Spec().Rain
  local frame = self.panel.frame
  local size = d.size * (d.scale or 1)
  local lamp = self:lampAt(d.x, d.y)
  local lx, ly = 0, -(1 - lamp)
  if lamp > 0 then
    local dx, dy = self.px - d.x, self.py - d.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist > 0 then
      lx, ly = lx + dx / dist * lamp, ly + dy / dist * lamp
    end
  end
  local len = math.sqrt(lx * lx + ly * ly)
  if len > 0 then
    lx, ly = lx / len, ly / len
  else
    lx, ly = 0, -1
  end
  local strength = clamp(0.35 + 0.65 * lamp + self.bright, 0, 1)
  local H = R.Highlight or {}
  local C = R.Caustic or {}
  d.body:SetPoint("CENTER", frame, "TOPLEFT", d.x, -d.y)
  d.body:SetSize(size, size)
  d.body:SetAlpha((R.Alpha or 1) * d.fade)
  d.highlight:SetPoint("CENTER", frame, "TOPLEFT", d.x + lx * 0.22 * size, -(d.y + ly * 0.22 * size))
  d.highlight:SetSize(0.55 * size, 0.55 * size)
  d.highlight:SetAlpha((H.Alpha or 1) * strength * d.fade)
  d.caustic:SetPoint("CENTER", frame, "TOPLEFT", d.x - lx * 0.24 * size, -(d.y - ly * 0.24 * size))
  d.caustic:SetSize(0.65 * size, 0.65 * size)
  d.caustic:SetAlpha((C.Alpha or 1) * strength * d.fade)
end

-- relight draws everything the light falls on again: the lamp, the rim, the drops still on the glass.
---@private
function setProto:relight()
  self.near = self:nearBody()
  self:drawLamp()
  self:shadeRims()
  for _, d in ipairs(self.drops) do
    self:drawDrop(d)
  end
end

-- launch starts a runner swelling somewhere in the upper half of the body, unseen at first.
---@private
---@param d NextGlassDrop
function setProto:launch(d)
  local U = glass:Spec().Rain.Runners
  local left, width, height = self:area()
  d.x = left + width * glass.Random()
  d.y = height * (0.1 + 0.4 * glass.Random())
  d.size = between(U.Size)
  d.scale = 0.6
  d.wait = between(U.Wait)
  d.swell, d.fade = 0, 0
  d.vy, d.run = 0, 0
  d.lastBead = d.y
  d.dormant = false
  showDrop(d, true)
end

-- bead leaves a small drop behind a runner, drying over its life; none that would lie past the body's foot.
---@private
---@param d NextGlassDrop
function setProto:bead(d)
  local b = self.beads[self.nextBead]
  if b == nil then
    return
  end
  local U = glass:Spec().Rain.Runners
  local size = between(U.BeadSize)
  local y = d.y - d.size * d.scale * 0.45
  local _, _, height = self:area()
  if y + size / 2 > height then
    return
  end
  self.nextBead = self.nextBead % #self.beads + 1
  b.x, b.y = d.x, y
  b.size, b.scale, b.fade = size, 1, 1
  b.life = between(U.BeadLife)
  b.max = b.life
  showDrop(b, true)
  self:drawDrop(b)
end

-- runDrop moves a runner on: swelling into sight (while it waits, and on as it runs if its wait was short), then
-- sliding and catching in turn, a bead left every Every units; fading out as its foot nears the body's, where it starts
-- again (found in review: a small bag's runners slid on out below it), unless in combat (then it waits, unseen, until
-- combat ends).
---@private
---@param d NextGlassDrop
---@param elapsed number
---@param combat boolean
function setProto:runDrop(d, elapsed, combat)
  local U = glass:Spec().Rain.Runners
  if d.dormant then
    if not combat then
      self:launch(d)
      self:drawDrop(d)
    end
    return
  end
  d.swell = math.min(1, (d.swell or 1) + elapsed * 1.5)
  d.scale = math.min(1, d.scale + elapsed * 0.4)
  if d.wait > 0 then
    d.wait = d.wait - elapsed
    d.fade = d.swell
    self:drawDrop(d)
    return
  end
  d.run = d.run - elapsed
  if d.run <= 0 then
    if d.vy > 0 then
      d.vy, d.run = 0, between(U.Catch)
    else
      d.vy, d.run = between(U.Speed), between(U.Slide)
    end
  end
  if d.vy > 0 then
    d.y = d.y + d.vy * elapsed
    d.x = d.x + (glass.Random() - 0.5) * 0.15 * d.vy * elapsed
    if d.y - d.lastBead >= (U.Every or 10) - 1e-9 then
      self:bead(d)
      d.lastBead = d.y
    end
  end
  local _, _, height = self:area()
  local foot = height - d.y - d.size * d.scale / 2
  if foot <= 0 then
    if combat then
      d.dormant = true
      showDrop(d, false)
      return
    end
    self:launch(d)
  else
    d.fade = d.swell * clamp(foot / d.size, 0, 1)
  end
  self:drawDrop(d)
end

-- beadUp lets each drop still to bead up wait out its turn, then grow and fade in over BEAD_TIME; done once all have.
---@private
---@param elapsed number
function setProto:beadUp(elapsed)
  local waiting = false
  for _, d in ipairs(self.drops) do
    if d.appear ~= nil then
      d.appear = d.appear - elapsed
      local k = clamp(-d.appear / BEAD_TIME, 0, 1)
      d.scale, d.fade = 0.3 + 0.7 * k, k
      if k >= 1 then
        d.appear = nil
      else
        waiting = true
      end
      self:drawDrop(d)
    end
  end
  self.beading = waiting
end

-- dry lets each bead dry on: fading over the last 40% of its life, then gone.
---@private
---@param elapsed number
function setProto:dry(elapsed)
  for _, b in ipairs(self.beads) do
    if b.life > 0 then
      b.life = b.life - elapsed
      if b.life <= 0 then
        b.life = 0
        b.body:SetAlpha(0)
        b.highlight:SetAlpha(0)
        b.caustic:SetAlpha(0)
        showDrop(b, false)
      else
        b.fade = math.min(1, b.life / (0.4 * b.max))
        self:drawDrop(b)
      end
    end
  end
end

-- envelope is a flash p of the way through it: a bright strike, then a weaker one.
---@param p number
---@return number
local function envelope(p)
  local function bump(a, b)
    if p <= a or p >= b then
      return 0
    end
    return math.sin(math.pi * (p - a) / (b - a))
  end
  return math.max(bump(0, 0.35), 0.6 * bump(0.5, 0.9))
end

-- strikeOn lets a flash run on, and strikes when the next is due (none in combat: it is due again Every later).
---@private
---@param elapsed number
---@param combat boolean
function setProto:strikeOn(elapsed, combat)
  local L = glass:Spec().Lightning
  if not L then
    self.bright = 0
    return
  end
  if self.strike ~= nil then
    self.strike.t = self.strike.t + elapsed
    if self.strike.t >= L.Time then
      self.strike = nil
      self.bright = 0
    else
      self.bright = envelope(self.strike.t / L.Time)
    end
  end
  if self.untilStrike ~= nil then
    self.untilStrike = self.untilStrike - elapsed
    if self.untilStrike <= 0 then
      if not combat then
        self.strike = { t = -self.untilStrike }
        self.bright = envelope(self.strike.t / L.Time)
      end
      self.untilStrike = between(L.Every)
    end
  end
  self.flash:SetAlpha((L.Alpha or 1) * self.bright)
end

-- Step moves the glass on elapsed seconds: the reflections laid again once the panel has moved, everything the light
-- falls on drawn again once the pointer has moved near the body (or left it) or the lightning flashes, the runners run
-- and the beads dry.
---@param elapsed number
function setProto:Step(elapsed)
  local G = glass:Spec()
  if not G then
    self:drive()
    return
  end
  local combat = InCombatLockdown()
  local frame = self.panel.frame
  local relight = false
  if self:resized() then
    self:Layout()
  end
  if frame:GetLeft() ~= self.left or frame:GetTop() ~= self.top then
    self:placeReflections()
    relight = true
  end
  if self:readPointer() and (self.near or self:nearBody()) then
    relight = true
  end
  local bright = self.bright
  self:strikeOn(elapsed, combat)
  if self.bright ~= bright then
    relight = true
  end
  if relight then
    self:relight()
  end
  if self.beading then
    self:beadUp(elapsed)
  end
  if G.Rain then
    for _, d in ipairs(self.runners) do
      self:runDrop(d, elapsed, combat)
    end
    self:dry(elapsed)
  end
end

-- drive runs the driver while the glass shows, and stops it when it does not.
---@private
function setProto:drive()
  if self.running and glass:Spec() ~= nil then
    self.driver:SetScript("OnUpdate", self.onUpdate)
  else
    self.driver:SetScript("OnUpdate", nil)
  end
end

-- Start lets the glass move (the panel shows): its drops beading up again one after another (Rain.Appear; at once
-- without it), its runners swelling again, the next flash due, everything lit for where the pointer is.
-- Owned deactivation hides materials rather than relying on a publisher parent.
-- Restore only visibility; retain original paint, pools, phases and coordinates.
function setProto:Restore()
  local G=glass:Spec()
  if not G then return end
  self:paintTint()
  for name,key in pairs({grain='Grain',reflections='Reflections',lamp='Lamp',flash='Lightning'})do
    self[name]:SetShown(G[key]~=nil and G[key]~=false)
  end
  for _,rim in ipairs(self.rims)do rim.texture:Show()end
  for _,d in ipairs(self.drops)do showDrop(d,true)end
end
function setProto:Start()
  self:Restore()
  self.running = true
  local G = glass:Spec()
  if G then
    if self:resized() then
      self:Layout()
    end
    local A = G.Rain and G.Rain.Appear
    for _, d in ipairs(self.drops) do
      if A then
        d.appear, d.scale, d.fade = between(A), 0.3, 0
      else
        d.appear, d.scale, d.fade = nil, 1, 1
      end
    end
    self.beading = A ~= nil and #self.drops > 0
    for _, d in ipairs(self.runners) do
      self:launch(d)
      self:drawDrop(d)
    end
    self.untilStrike = G.Lightning and between(G.Lightning.Every) or nil
    self:readPointer()
    self:relight()
  end
  self:drive()
end

-- Stop ends the glass's motion (the panel hid): no flash, its beads gone.
function setProto:Stop()
  self.running = false
  self.strike, self.untilStrike, self.bright = nil, nil, 0
  self.flash:SetAlpha(0)
  for _, b in ipairs(self.beads) do
    b.life = 0
    showDrop(b, false)
  end
  self.driver:SetScript("OnUpdate", nil)
end

-- MovingParts adds every drop's textures to skip: they rest nowhere, so the pixel checks leave them out.
---@param skip table<table, boolean>
function setProto:MovingParts(skip)
  for _, list in ipairs({ self.drops, self.runners, self.beads }) do
    for _, d in ipairs(list) do
      skip[d.body] = true
      skip[d.highlight] = true
      skip[d.caustic] = true
    end
  end
end

function setProto:Hide()
 self:Stop()
 for _,name in ipairs(SURFACES)do self[name]:Hide()end
 for _,rim in ipairs(self.rims)do rim.texture:Hide()end
 for _,list in ipairs({self.drops,self.runners,self.beads})do for _,drop in ipairs(list)do showDrop(drop,false)end end
end
modules.OfflineGlass=glass

end

-- Owned NextSparkles adaptation, BetterBags next/sparkles.lua (MIT).
do
local style=modules.NextStyle
-- NextSparkles is a small particle emitter (next.md §4): star sprites born where Spawn says,
-- drifting left (or right) while they twinkle, spin, shrink and fade. Sprites are pooled. An emitter runs
-- only while started, and its driver is a child of the frame it draws on, so it also stops while
-- that frame is hidden. It spawns nothing in combat; sparkles already out finish their lives. How a
-- sparkle looks and fades, twinkles, shrinks and wobbles, and whether it turns (Upright: never), is the Next theme's (Sparkles,
-- next-themes.md), read as sparkles are born and drawn; an emitter a theme turns off (SetEnabled)
-- never starts.
---@class NextSparkles: AceModule
local sparkles = addon:NewModule('NextSparkles')

---@class (exact) NextSparklesOptions
---@field Rate number Sparkles a second.
---@field Max number The most alive at once.
---@field Life number[] { shortest, longest } in seconds.
---@field Size number[] { smallest, largest } in pixels.
---@field Speed number[] { slowest, fastest } drift, pixels a second.
---@field Direction? number The way they drift: -1 left (the default), 1 right.
---@field Rise number[] { lowest, highest } vertical drift, pixels a second (up is positive).
---@field Wobble number How far a sparkle bobs up and down, in pixels.
---@field Spin number How fast a sparkle spins, radians a second.
---@field Spawn fun(): number, number Where one is born, from the parent's top left.
---@field Colors? (string|number[])[] Palette names or colors; default the theme's (Sparkles.Colors).
---@field Texture? string|number Default the theme's (Sparkles.Texture).
---@field Alpha? number The brightest a sparkle gets; default 0.9.
---@field Random? fun(): number A source of numbers in [0, 1); default math.random.

---@class (exact) NextSparkle
---@field texture Texture
---@field x number
---@field y number
---@field vx number
---@field vy number
---@field age number
---@field life number
---@field size number
---@field angle number
---@field spin number
---@field phase number

---@class NextSparkleEmitter
---@field frame Frame The driver, and what the sprites are drawn on.
---@field anchor Frame What positions are relative to.
---@field options NextSparklesOptions
---@field alive NextSparkle[]
---@field pool Texture[]
---@field accumulated number Sparkles owed since the last spawn.
---@field disabled? boolean Turned off by the theme: it never starts (SetEnabled).
local emitterProto = {}
-- No publisher profiling registration: prototype belongs to this presenter.

---@param parent Frame
---@param options NextSparklesOptions
---@return NextSparkleEmitter
function sparkles:Create(parent, options)
  local e = setmetatable({}, { __index = emitterProto })
  e.anchor = parent
  e.options = options
  e.alive = {}
  e.pool = {}
  e.accumulated = 0
  e.frame = CreateFrame("Frame", nil, parent)
  e.frame:SetAllPoints(parent)
  return e
end

---@param random fun(): number
---@param range number[]
---@return number
local function between(random, range)
  return range[1] + (range[2] - range[1]) * random()
end

function emitterProto:Start()
  if self.disabled then
    return
  end
  self.frame:SetScript("OnUpdate", function(_, elapsed)
    -- As stop motion (next-themes.md §25), a pose at a time, with all the time it held.
    local stepping = style.StopMotion
    if stepping ~= nil then
      self.held = (self.held or 0) + elapsed
      if self.held < 1 / stepping.FPS then
        return
      end
      elapsed, self.held = self.held, 0
    end
    self:Step(elapsed)
  end)
end

-- Burst spawns up to n sparkles at once (never past Max, none in combat), and runs the driver so
-- they live out their lives.
---@param n number
function emitterProto:Burst(n)
  if InCombatLockdown() or self.disabled then
    return
  end
  for _ = 1, n do
    if #self.alive >= self.options.Max then
      break
    end
    self:spawn()
  end
  if self.frame:GetScript("OnUpdate") == nil then
    self:Start()
  end
end

-- SetEnabled turns the emitter on or off (a theme's Sparkles): off, it stops and never starts.
---@param on boolean
function emitterProto:SetEnabled(on)
  self.disabled = not on
  if self.disabled then
    self:Stop()
  end
end

-- Stop clears every sparkle and stops the driver.
function emitterProto:Stop()
  self.frame:SetScript("OnUpdate", nil)
  for i = #self.alive, 1, -1 do
    self:recycle(i)
  end
  self.accumulated = 0
end

---@private
---@param index number
function emitterProto:recycle(index)
  local p = table.remove(self.alive, index)
  p.texture:Hide()
  table.insert(self.pool, p.texture)
end

---@private
function emitterProto:spawn()
  local o = self.options
  local random = o.Random or math.random
  local S = style.Theme.Sparkles
  local texture = table.remove(self.pool) or self.frame:CreateTexture(nil, "OVERLAY")
  texture:SetTexture(style:TexturePath(o.Texture or S.Texture))
  texture:SetBlendMode(S.BlendMode or "ADD")
  local colors = o.Colors or S.Colors
  local color = colors[math.min(#colors, math.floor(random() * #colors) + 1)]
  local r, g, b = style:RGBA(color)
  texture:SetVertexColor(r, g, b, 1)
  local x, y = o.Spawn()
  local spinDirection = random() < 0.5 and -1 or 1
  -- Upright (square pixels): never turned.
  local upright = S.Upright == true
  ---@type NextSparkle
  local p = {
    texture = texture,
    x = x,
    y = y,
    vx = (o.Direction or -1) * between(random, o.Speed),
    vy = between(random, o.Rise),
    age = 0,
    life = between(random, o.Life),
    size = between(random, o.Size),
    angle = upright and 0 or random() * math.pi * 2,
    spin = upright and 0 or o.Spin * (0.5 + random()) * spinDirection,
    phase = random() * math.pi * 2,
  }
  texture:ClearAllPoints()
  table.insert(self.alive, p)
  self:draw(p)
  texture:Show()
end

---@private
---@param p NextSparkle
function emitterProto:draw(p)
  local o, S = self.options, style.Theme.Sparkles
  local f = p.age / p.life
  local fade = 1
  if f < S.FadeIn then
    fade = f / S.FadeIn
  elseif f > 1 - S.FadeOut then
    fade = (1 - f) / S.FadeOut
  end
  local twinkle = 1 - S.TwinkleDepth + S.TwinkleDepth * math.sin(p.age * S.TwinkleSpeed + p.phase)
  local wobble = (o.Wobble or 0) * math.sin(p.age * S.WobbleSpeed + p.phase)
  local size = p.size * (1 - S.Shrink * f)
  local texture = p.texture
  texture:SetPoint("CENTER", self.anchor, "TOPLEFT", p.x, p.y + wobble)
  texture:SetSize(size, size)
  texture:SetRotation(p.angle)
  texture:SetAlpha(math.max(0, (o.Alpha or 0.9) * fade * twinkle))
end

-- Step ages and moves every sparkle elapsed seconds, retires those past their life, and spawns
-- what the rate owes (none in combat, none past Max).
---@param elapsed number
function emitterProto:Step(elapsed)
  for i = #self.alive, 1, -1 do
    local p = self.alive[i]
    p.age = p.age + elapsed
    if p.age >= p.life then
      self:recycle(i)
    else
      p.x = p.x + p.vx * elapsed
      p.y = p.y + p.vy * elapsed
      p.angle = p.angle + p.spin * elapsed
      self:draw(p)
    end
  end
  if InCombatLockdown() then
    self.accumulated = 0
    return
  end
  self.accumulated = self.accumulated + elapsed * self.options.Rate
  while self.accumulated >= 1 and #self.alive < self.options.Max do
    self:spawn()
    self.accumulated = self.accumulated - 1
  end
  if #self.alive >= self.options.Max then
    self.accumulated = math.min(self.accumulated, 1)
  end
end

end

-- Owned source adaptation: next/rain.lua, BetterBags MIT.
do
local style=modules.NextStyle
local pixel=modules.NextPixel
-- NextRain draws a Next theme's data rain on a panel (Panel.Rain, next-themes.md §21; the Glitch theme): columns of
-- glyphs falling a cell at a time, as a terminal's screen rains in the films. Each column's head writes a new glyph in
-- every cell it reaches, in its own bright font, and the glyphs it wrote stay where they were written, fading behind it
-- in the column's font; now and then one changes. A theme's entry falls down the feather beside the body's inner side
-- (a full panel's) or across the body, behind the content: the glyphs are the panel frame's own font strings, in its
-- BORDER layer, over its fill and feather and under every child frame (tabs, content). A column is a ring of font
-- strings as long as its longest trail, so a column costs its trail, whatever the panel's height; each row the head
-- passes moves one of them. It falls only while the panel shows (its driver is a child of the panel's frame); in combat
-- no column starts again, so the rain thins out and stops, as sparkles do.
---@class NextRain: AceModule
local rain = addon:NewModule('NextRain')

-- Where the rain takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
rain.Random = math.random

-- The keys of a Panel.Rain entry, and the places it falls, for SonataNext:Check.
rain.KEYS = { Where = true, Font = true, HeadFont = true, Glyphs = true, Spacing = true, Speed = true, Trail = true,
  Alpha = true, Swap = true }
rain.WHERE = { Feather = true, Body = true }

---@class (exact) NextRainColumn
---@field rain table The theme's entry it falls for.
---@field glyphs FontString[] Its ring: the head first, then its trail, a row above each other.
---@field x? number Its cells' left edge, from the panel's top left (nil until placed).
---@field cell number A cell's size, in units: its font's height, on whole pixels of the panel's grid.
---@field rows number The rows the panel's frame holds.
---@field head number Where its head is, in rows from the top (fractional; negative above the top).
---@field row number The row its head last wrote in.
---@field speed number Rows a second.
---@field trail number How many glyphs follow its head.
---@field swap number Glyph changes owed.

---@class (exact) NextRainSet
---@field panel table The panel: its frame, its side, IsSmall, BodyLeft, BodyWidth.
---@field driver Frame Runs the rain while it falls; a child of the panel's frame.
---@field onUpdate fun(frame: Frame, elapsed: number) The driver's script, made once.
---@field entries table[] The theme's entries.
---@field columns NextRainColumn[]
---@field glyphs table<table, string[]> Each entry's glyphs, read as characters.
---@field pool FontString[] Font strings no column holds.
---@field running boolean Falling (the panel shows).
local setProto = {}
-- Prototype is local to this BankInfo presenter; no publisher registration.

-- Create gives a panel its rain, none until styled (Style). The panel's frame changing size (a small panel sized by a
-- grip, a size switch) lays it out again.
---@param panel table
---@return NextRainSet
function rain:Create(panel)
  local set = setmetatable({ panel = panel, entries = {}, columns = {}, glyphs = {}, pool = {}, running = false },
    { __index = setProto })
  set.driver = CreateFrame("Frame", nil, panel.frame)
  set.onUpdate = function(_, elapsed)
    set:Step(elapsed)
  end
  -- A plain hook: it runs on every frame of a resize, and addon.HookScript makes a Context per call.
  panel.frame:HookScript("OnSizeChanged", function()
    if set.running and #set.entries > 0 then
      set:Layout()
    end
  end)
  return set
end

-- characters reads a string as its characters (UTF-8), so a theme's glyphs may be any the font has.
---@param text string
---@return string[]
local function characters(text)
  local out = {}
  for c in string.gmatch(text or "", "[%z\1-\127\194-\244][\128-\191]*") do
    table.insert(out, c)
  end
  return out
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * rain.Random()
end

-- Style takes the theme's rain: its entries, their glyphs, and its columns laid out again (Layout). Falling while the
-- panel showed, it falls on (Start), every column from above.
function setProto:Style()
  local running = self.running
  self:Stop()
  local list = style.Theme.Panel.Rain or {}
  self.entries = list
  self.glyphs = {}
  for _, entry in ipairs(list) do
    self.glyphs[entry] = characters(entry.Glyphs)
  end
  for _, column in ipairs(self.columns) do
    self:release(column)
  end
  self.columns = {}
  self:Layout()
  if running then
    self:Start()
  end
end

-- release gives a column's font strings back to the pool, hidden.
---@private
---@param column NextRainColumn
function setProto:release(column)
  for _, g in ipairs(column.glyphs) do
    g:Hide()
    table.insert(self.pool, g)
  end
  column.glyphs = {}
end

-- strip returns where an entry falls, from the panel's top left: the left edge and the width. The feather is beside the
-- body's inner side (left of a panel that belongs to the right, right of one that belongs to the left), as wide as the
-- theme's feather; a small panel has none.
---@private
---@param entry table
---@return number? left, number width
function setProto:strip(entry)
  local panel = self.panel
  if entry.Where == "Body" then
    return panel:BodyLeft(), panel:BodyWidth()
  end
  if panel:IsSmall() then
    return nil, 0
  end
  if panel.side == "LEFT" then
    return panel:BodyLeft() + panel:BodyWidth(), style.FEATHER
  end
  return panel:BodyLeft() - style.FEATHER, style.FEATHER
end

-- Layout lays the columns out for the panel's size and side: each entry's columns Spacing apart across its strip,
-- centered in it, each cell its font's height square. A column already falling keeps falling (its glyphs placed again
-- in their rows); columns no longer needed give their glyphs back, new ones start from above.
function setProto:Layout()
  local frame = self.panel.frame
  local columns, n = self.columns, 0
  for _, entry in ipairs(self.entries) do
    local height = style:FontSize(entry.Font)
    local cell = pixel:Length(frame, height)
    local rows = math.max(1, math.floor(frame:GetHeight() / cell))
    local left, width = self:strip(entry)
    local spacing = entry.Spacing or cell
    local count = left ~= nil and math.floor(width / spacing) or 0
    local x0 = (left or 0) + (width - count * spacing) / 2 + (spacing - cell) / 2
    for i = 1, count do
      n = n + 1
      local column = columns[n]
      if column == nil or column.rain ~= entry then
        if column ~= nil then
          self:release(column)
        end
        column = { rain = entry, glyphs = {}, cell = 0, rows = rows, head = 0, row = 0, speed = 0, trail = 0, swap = 0 }
        columns[n] = column
        self:fill(column)
        self:drop(column)
      end
      -- Only what changed: a resize lays the rain out on each of its frames.
      local x = x0 + (i - 1) * spacing
      -- A new cell moves its cells' left edge too (x), so its glyphs are placed again below.
      if cell ~= column.cell then
        column.cell = cell
        for _, g in ipairs(column.glyphs) do
          g:SetSize(cell, cell)
        end
      end
      if x ~= column.x then
        column.x = x
        self:placeAll(column)
      end
      if rows ~= column.rows then
        column.rows = rows
        self:draw(column)
      end
    end
  end
  for i = #columns, n + 1, -1 do
    self:release(columns[i])
    columns[i] = nil
  end
  if self.running then
    self:drive()
  end
end

-- fill gives a column the font strings its longest trail needs, and its head, from the pool or made on the panel's
-- frame.
---@private
---@param column NextRainColumn
function setProto:fill(column)
  local entry = column.rain
  local frame = self.panel.frame
  for i = 1, math.floor(entry.Trail[2] + 0.5) + 1 do
    local g = table.remove(self.pool)
    if g == nil then
      g = style:CreateText(frame, entry.Font, "BORDER")
      -- Over the wash (BORDER 0) and a small panel's edge (BORDER 1).
      g:SetDrawLayer("BORDER", 2)
      g:SetJustifyH("CENTER")
      g:SetJustifyV("MIDDLE")
      g:SetWordWrap(false)
    end
    g:Hide()
    -- Its head takes the head's font as it writes (advance).
    style:SetFont(g, entry.Font)
    column.glyphs[i] = g
  end
end

-- drop starts a column again from above the top: a new speed and trail, up to half the panel's height above it.
---@private
---@param column NextRainColumn
function setProto:drop(column)
  local entry = column.rain
  column.head = -column.rows * rain.Random() * 0.5
  column.row = math.floor(column.head)
  column.speed = between(entry.Speed)
  column.trail = math.min(#column.glyphs - 1, math.floor(between(entry.Trail) + 0.5))
  column.swap = 0
end

-- glyph returns one of an entry's glyphs, at random.
---@private
---@param entry table
---@return string
function setProto:glyph(entry)
  local list = self.glyphs[entry]
  return list[math.min(#list, math.floor(rain.Random() * #list) + 1)] or ""
end

-- place anchors one of a column's glyphs in its row, on whole pixels of the frame's grid (a quarter pixel right and up:
-- text, next-pixel-perfect.md §2).
---@private
---@param column NextRainColumn
---@param g FontString
---@param row number
function setProto:place(column, g, row)
  g:ClearAllPoints()
  pixel:Point(g, "TOPLEFT", self.panel.frame, "TOPLEFT", column.x, -row * column.cell)
end

---@private
---@param column NextRainColumn
function setProto:placeAll(column)
  for i, g in ipairs(column.glyphs) do
    self:place(column, g, column.row - (i - 1))
  end
end

-- draw shows a column as it is: its head and its trail in the rows the panel holds, fading down the trail from the
-- entry's Alpha; the rest hidden. Its font first, then its alpha (a font object brings its color's).
---@private
---@param column NextRainColumn
function setProto:draw(column)
  local alpha = column.rain.Alpha or 1
  for i, g in ipairs(column.glyphs) do
    local row = column.row - (i - 1)
    if i <= column.trail + 1 and row >= 0 and row < column.rows and self.running then
      g:SetAlpha(alpha * (1 - (i - 1) / (column.trail + 1)))
      g:Show()
    else
      g:Hide()
    end
  end
end

-- advance moves a column's head down a row: the glyph at the end of its trail becomes its head in the new row, with a
-- new glyph, and the old head joins the trail.
---@private
---@param column NextRainColumn
function setProto:advance(column)
  local entry, glyphs = column.rain, column.glyphs
  column.row = column.row + 1
  local g = table.remove(glyphs)
  table.insert(glyphs, 1, g)
  style:SetFont(g, entry.HeadFont)
  g:SetText(self:glyph(entry))
  self:place(column, g, column.row)
  if glyphs[2] ~= nil then
    style:SetFont(glyphs[2], entry.Font)
  end
end

-- Step lets every column fall elapsed seconds: its head writes in each row it reaches (all of them, however long the
-- frame), Swap of its glyphs a second change, and once its trail has fallen past the bottom it starts again from
-- above, unless in combat.
---@param elapsed number
function setProto:Step(elapsed)
  local combat = InCombatLockdown()
  for _, column in ipairs(self.columns) do
    -- Its glyphs are drawn again only when it passed a row or started again: nothing else changes what shows.
    local moved = false
    if column.row - column.trail < column.rows then
      column.head = column.head + column.speed * elapsed
      local target = math.floor(column.head)
      -- More rows than the ring holds are written over anyway: only the last of them.
      if target - column.row > #column.glyphs then
        column.row = target - #column.glyphs
      end
      while column.row < target do
        self:advance(column)
        moved = true
      end
      self:swap(column, elapsed)
    end
    -- Its trail is past the bottom, nothing of it shows: it starts again above the top, out of sight.
    if column.row - column.trail >= column.rows and not combat then
      self:drop(column)
    end
    if moved then
      self:draw(column)
    end
  end
end

-- swap changes Swap of a column's shown glyphs a second, at random.
---@private
---@param column NextRainColumn
---@param elapsed number
function setProto:swap(column, elapsed)
  local rate = column.rain.Swap or 0
  if rate <= 0 then
    return
  end
  column.swap = column.swap + rate * elapsed
  local count = math.min(column.trail + 1, #column.glyphs)
  while column.swap >= 1 do
    column.swap = column.swap - 1
    local g = column.glyphs[math.min(count, math.floor(rain.Random() * count) + 1)]
    g:SetText(self:glyph(column.rain))
  end
end

-- drive runs the driver while there are columns, and stops it when none.
---@private
function setProto:drive()
  if #self.columns == 0 then
    self.driver:SetScript("OnUpdate", nil)
    return
  end
  self.driver:SetScript("OnUpdate", self.onUpdate)
end

-- Start lets the rain fall (the panel shows), every column from above.
function setProto:Start()
  self.running = true
  for _, column in ipairs(self.columns) do
    self:drop(column)
    self:placeAll(column)
    self:draw(column)
  end
  self:drive()
end

-- Stop ends the rain (the panel hid): every glyph hidden.
function setProto:Stop()
  self.running = false
  self.driver:SetScript("OnUpdate", nil)
  for _, column in ipairs(self.columns) do
    self:draw(column)
  end
end

-- MovingParts adds every glyph to skip: they rest nowhere, so the pixel checks leave them out.
---@param skip table<table, boolean>
function setProto:MovingParts(skip)
  for _, column in ipairs(self.columns) do
    for _, g in ipairs(column.glyphs) do
      skip[g] = true
    end
  end
end

end

-- Owned source adaptation: next/snow.lua, BetterBags MIT.
do
local style=modules.NextStyle
local pixel=modules.NextPixel
-- NextSnow draws a Next theme's snow on a panel (Panel.Snow, next-themes.md §22; the Frost theme; asked: "themes are
-- ice, cool breeze"): flakes drifting down across the body behind its content (Where Body) and down the feather beside
-- its inner side (Where Feather, a full panel's only), each wobbling and turning as it falls, carried toward the panel's
-- inner side, out into the world, by a breeze. Now and then the breeze gusts (Gusts): for a while the flakes are blown
-- along much faster, and streaks of wind sweep across the panel ahead of it. Now and then a shooting star flies a short
-- way across the body (Flybys): a twinkling head and its tail, toward the inner side, falling a little along its tilt.
-- Each entry is a steady number of flakes: one that falls past the bottom starts again above the top, one blown past the
-- downwind side starts again upwind; in combat none starts again and no star sets off, so the snow thins out and stops,
-- as sparkles do, and comes back after. The flakes, streaks and stars are the panel frame's own textures, under every
-- child frame (tabs, content). It falls only while the panel shows (its driver is a child of the panel's frame).
---@class NextSnow: AceModule
local snow = addon:NewModule('NextSnow')

-- Where the snow takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
snow.Random = math.random

-- The keys of Panel.Snow, of an entry of its Flakes, of its Gusts and their Streaks, of its Flybys and their Head, and
-- the places a flake falls, for SonataNext:Check.
snow.KEYS = { Flakes = true, Gusts = true, Flybys = true }
snow.FLAKE_KEYS = { Where = true, Texture = true, Count = true, Size = true, Fall = true, Drift = true, Wobble = true,
  Spin = true, Alpha = true, Colors = true, BlendMode = true, Layer = true, SubLevel = true }
snow.GUST_KEYS = { Every = true, Time = true, Strength = true, OnOpen = true, Streaks = true }
snow.STREAK_KEYS = { Texture = true, Count = true, Length = true, Thickness = true, Alpha = true, Color = true,
  BlendMode = true, Tilt = true, Layer = true, SubLevel = true }
snow.FLYBY_KEYS = { Every = true, Max = true, Travel = true, Speed = true, Length = true, Thickness = true, Tilt = true,
  Texture = true, Color = true, Alpha = true, BlendMode = true, Layer = true, SubLevel = true, Head = true }
snow.HEAD_KEYS = { Texture = true, Size = true, Color = true, Alpha = true, BlendMode = true, Twinkle = true }
snow.WHERE = { Body = true, Feather = true }

---@class (exact) NextSnowFlake
---@field entry table The theme's entry it falls for.
---@field texture Texture
---@field x number Its middle, from the panel's top left (before its wobble).
---@field y number Down from the panel's top.
---@field size number
---@field fall number Units a second down.
---@field amplitude number How far it wobbles either way.
---@field frequency number Wobbles a second.
---@field phase number
---@field spin number Radians a second.
---@field angle number
---@field alpha number
---@field dormant boolean Gone past an edge in combat, waiting to start again.
---@field turned boolean Turned since it took its texture (its rotation set at least once).
---@field away boolean Nowhere to fall: a feather flake on a small panel, hidden until the panel is full again.

---@class (exact) NextSnowStreak
---@field texture Texture
---@field x number Its middle, from the panel's top left.
---@field y number
---@field length number
---@field speed number Units a second downwind.

---@class (exact) NextSnowGust
---@field t number How long it has blown.

---@class (exact) NextSnowFlyby
---@field tail Texture
---@field head? Texture
---@field x number Its head's middle, from the panel's top left.
---@field y number Down from the panel's top.
---@field dx number Across, per unit flown (toward the inner side).
---@field dy number Down, per unit flown.
---@field speed number Units a second along its way.
---@field travel number How far it flies.
---@field flown number How far it has flown.
---@field length number Its tail's longest.
---@field thickness number
---@field phase number Where its head's twinkle starts.

---@class (exact) NextSnowSet
---@field panel table The panel: its frame, its side, IsSmall, BodyLeft, BodyWidth.
---@field driver Frame Runs the snow while it falls; a child of the panel's frame.
---@field onUpdate fun(frame: Frame, elapsed: number)
---@field flakes NextSnowFlake[]
---@field streaks NextSnowStreak[]
---@field flybys NextSnowFlyby[] The shooting stars flying.
---@field untilFlyby? number Seconds until the next sets off.
---@field pool Texture[] Textures no flake, streak or star holds.
---@field running boolean Falling (the panel shows).
---@field gust? NextSnowGust The gust blowing, if any.
---@field untilGust? number Seconds until the next gust.
---@field time number How long it has fallen (the wobbles' clock).
local setProto = {}
-- Prototype is local to this BankInfo presenter; no publisher registration.

-- Create gives a panel its snow, none until styled (Style). The panel's frame changing size (a small panel sized by a
-- grip, a size switch) lays it out again.
---@param panel table
---@return NextSnowSet
function snow:Create(panel)
  local set = setmetatable({ panel = panel, flakes = {}, streaks = {}, flybys = {}, pool = {}, running = false,
    time = 0 },
    { __index = setProto })
  set.driver = CreateFrame("Frame", nil, panel.frame)
  set.onUpdate = function(_, elapsed)
    set:Step(elapsed)
  end
  -- A plain hook: it runs on every frame of a resize, and addon.HookScript makes a Context per call.
  panel.frame:HookScript("OnSizeChanged", function()
    if set.running and #set.flakes > 0 then
      set:Layout()
    end
  end)
  return set
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * snow.Random()
end

-- Spec returns the theme's Panel.Snow, nil without one.
---@return table?
function setProto:Spec()
  return style.Theme.Panel.Snow or nil
end

-- area returns where an entry's flakes fall, from the panel's top left: the left edge and the width. The feather is
-- beside the body's inner side (left of a panel that belongs to the right, right of one that belongs to the left), as
-- wide as the theme's feather; a small panel has none.
---@private
---@param entry table
---@return number? left, number width
function setProto:area(entry)
  local panel = self.panel
  if entry.Where == "Body" then
    return panel:BodyLeft(), panel:BodyWidth()
  end
  if panel:IsSmall() then
    return nil, 0
  end
  if panel.side == "LEFT" then
    return panel:BodyLeft() + panel:BodyWidth(), style.FEATHER
  end
  return panel:BodyLeft() - style.FEATHER, style.FEATHER
end

-- wind is the way the breeze blows across the panel: toward its inner side, out into the world (left on a panel that
-- belongs to the right of the screen, right on one that belongs to the left).
---@private
---@return number
function setProto:wind()
  return self.panel.side == "LEFT" and 1 or -1
end

---@private
---@param layer? string
---@param sublevel? number
---@return Texture
function setProto:texture(layer, sublevel)
  local t = table.remove(self.pool)
  if t == nil then
    t = self.panel.frame:CreateTexture(nil, layer or "BORDER", nil, sublevel or 3)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer(layer or "BORDER", sublevel or 3)
  return t
end

---@private
---@param t Texture
function setProto:release(t)
  t:Hide()
  t:ClearAllPoints()
  table.insert(self.pool, t)
end

-- Style takes the theme's snow: its flakes made again for its entries (Count each, their look), scattered over their
-- places (Layout). Falling while the panel showed, it falls on (Start).
function setProto:Style()
  local running = self.running
  self:Stop()
  for _, f in ipairs(self.flakes) do
    self:release(f.texture)
  end
  self.flakes = {}
  local S = self:Spec()
  for _, entry in ipairs(S and S.Flakes or {}) do
    if self:area(entry) ~= nil then
      for _ = 1, entry.Count or 0 do
        local f = { entry = entry, texture = self:texture(entry.Layer, entry.SubLevel), angle = 0, dormant = false,
          away = false }
        self:look(f)
        table.insert(self.flakes, f)
      end
    end
  end
  self:Layout(true)
  if running then
    self:Start()
  end
end

-- look gives a flake its own look and way of falling, at random within its entry's: size, colour, alpha, how fast it
-- falls, wobbles and turns.
---@private
---@param f NextSnowFlake
function setProto:look(f)
  local e = f.entry
  local t = f.texture
  f.size = between(e.Size or { 4, 4 })
  f.fall = between(e.Fall or { 0, 0 })
  local wobble = e.Wobble or { 0, 0 }
  f.amplitude = wobble[1] * (0.5 + 0.5 * snow.Random())
  f.frequency = (wobble[2] or 0) * (0.6 + 0.8 * snow.Random())
  f.phase = 2 * math.pi * snow.Random()
  f.spin = math.rad((2 * snow.Random() - 1) * (e.Spin or 0))
  f.alpha = between(e.Alpha or { 1, 1 })
  local colors = e.Colors or { "White" }
  local color = colors[math.min(#colors, math.floor(snow.Random() * #colors) + 1)]
  style:Paint(t, { Texture = e.Texture, Color = color, BlendMode = e.BlendMode or "ADD" })
  t:SetAlpha(f.alpha)
  t:SetSize(f.size, f.size)
  t:ClearAllPoints()
  t:SetRotation(0)
  f.angle = 0
  f.turned = false
  t:Show()
end

-- Layout keeps every flake inside its place for the panel's size and side: scattered anew with scatter (a new style),
-- else only those now outside it, so a resize (laid out on each of its frames) leaves the rest where they are. A flake
-- with nowhere to fall (a feather's, once a size switch made the panel small) hides until it has somewhere again.
---@param scatter? boolean
function setProto:Layout(scatter)
  local height = self.panel.frame:GetHeight()
  for _, f in ipairs(self.flakes) do
    local left, width = self:area(f.entry)
    if left == nil then
      f.away = true
      f.texture:Hide()
    else
      local back = f.away
      f.away = false
      if scatter or back or f.x == nil or f.x < left - f.size or f.x > left + width + f.size or f.y > height + f.size then
        f.x = left + width * snow.Random()
        f.y = height * snow.Random()
      end
      if back and not f.dormant then
        f.texture:Show()
      end
      self:draw(f)
    end
  end
end

-- draw places a flake where it is, wobbling, turned. Its one anchor is set again each frame (SetPoint replaces a point
-- already set), and a flake that does not spin is never turned again: a full backpack's snow moves every frame.
---@private
---@param f NextSnowFlake
function setProto:draw(f)
  local t = f.texture
  local wobble = f.amplitude * math.sin(f.phase + 2 * math.pi * f.frequency * self.time)
  t:SetPoint("CENTER", self.panel.frame, "TOPLEFT", f.x + wobble, -f.y)
  if f.spin ~= 0 or f.turned then
    t:SetRotation(f.angle)
    f.turned = f.spin ~= 0
  end
end

-- strength is the gust blowing now, in units a second added to the breeze: rising and falling over its Time.
---@private
---@return number
function setProto:strength()
  local G = self:Spec() and self:Spec().Gusts
  if self.gust == nil or not G then
    return 0
  end
  local p = math.min(1, self.gust.t / G.Time)
  return G.Strength * math.sin(math.pi * p) ^ 2
end

-- Gust blows now: its streaks sweep in from the upwind side across the panel and its feather, each at its own height,
-- some further upwind than others, all across within the gust's Time, tilted down along the wind, their head (the art's
-- right end) first.
function setProto:Gust()
  local G = self:Spec() and self:Spec().Gusts
  if not G then
    return
  end
  self:endGust()
  self.gust = { t = 0 }
  local frame = self.panel.frame
  local width, height = frame:GetWidth(), frame:GetHeight()
  local S = G.Streaks
  local dir = self:wind()
  for _ = 1, S and S.Count or 0 do
    local length = between(S.Length or { 100, 100 })
    local t = self:texture(S.Layer, S.SubLevel)
    style:Paint(t, { Texture = S.Texture, Color = S.Color or "White", BlendMode = S.BlendMode or "ADD" })
    if dir < 0 then
      t:SetTexCoord(1, 0, 0, 1)
    end
    t:SetSize(length, between(S.Thickness or { 2, 2 }))
    t:SetRotation(-dir * math.rad(S.Tilt or 0))
    local lead = width * 0.6 * snow.Random()
    local start = dir < 0 and width + length / 2 + lead or -length / 2 - lead
    local s = { texture = t, x = start, y = height * (0.05 + 0.9 * snow.Random()), length = length,
      speed = (width * 1.6 + length) / G.Time }
    t:SetAlpha(0)
    t:Show()
    table.insert(self.streaks, s)
    self:drawStreak(s)
  end
  self:drive()
end

---@private
---@param s NextSnowStreak
function setProto:drawStreak(s)
  local t = s.texture
  t:ClearAllPoints()
  t:SetPoint("CENTER", self.panel.frame, "TOPLEFT", s.x, -s.y)
end

-- endGust ends the gust blowing, its streaks given back.
---@private
function setProto:endGust()
  self.gust = nil
  for _, s in ipairs(self.streaks) do
    self:release(s.texture)
  end
  self.streaks = {}
end

-- untilNext is how long until the next gust: Every on average, from 0.4 to 1.6 of it.
---@private
---@return number?
function setProto:untilNext()
  local G = self:Spec() and self:Spec().Gusts
  if not G then
    return nil
  end
  return G.Every * (0.4 + 1.2 * snow.Random())
end

-- Flyby sends a shooting star off (asked, of streaks blown across the whole body: "more golden, and A LOT less of them,
-- more like... slower, shooting star, then don't even go the full length of the bag, more like... flyby twinkles"):
-- from somewhere in the body, far enough from its inner edge to fly its Travel inside it, toward the inner side, falling
-- along its Tilt; its tail (the art's right end its head, mirrored going left) grows behind its head as it sets off.
-- Nothing while Max are flying, or without a theme's flybys.
function setProto:Flyby()
  local S = self:Spec()
  local F = S and S.Flybys
  if not F or #self.flybys >= (F.Max or 1) then
    return
  end
  local panel = self.panel
  local left, width = panel:BodyLeft(), panel:BodyWidth()
  local height = panel.frame:GetHeight()
  local dir = self:wind()
  local tilt = math.rad(F.Tilt or 0)
  local travel = between(F.Travel)
  local across, down = travel * math.cos(tilt), travel * math.sin(tilt)
  local margin = 8
  local room = math.max(0, width - across - 2 * margin)
  local x = dir < 0 and left + width - margin - room * snow.Random() or left + margin + room * snow.Random()
  local top, bottom = 0.08 * height, math.max(0.08 * height, 0.85 * height - down)
  local y = top + (bottom - top) * snow.Random()
  local tail = self:texture(F.Layer, F.SubLevel)
  style:Paint(tail, { Texture = F.Texture, Color = F.Color or "White", BlendMode = F.BlendMode or "ADD" })
  if dir < 0 then
    tail:SetTexCoord(1, 0, 0, 1)
  else
    tail:SetTexCoord(0, 1, 0, 1)
  end
  tail:SetRotation(-dir * tilt)
  local f = { tail = tail, x = x, y = y, dx = dir * math.cos(tilt), dy = math.sin(tilt), speed = between(F.Speed),
    travel = travel, flown = 0, length = between(F.Length or { 40, 40 }),
    thickness = between(F.Thickness or { 2, 2 }), phase = 2 * math.pi * snow.Random() }
  local H = F.Head
  if H then
    local head = self:texture(F.Layer, F.SubLevel)
    style:Paint(head, { Texture = H.Texture, Color = H.Color or "White", BlendMode = H.BlendMode or "ADD" })
    local size = between(H.Size or { 8, 8 })
    head:SetSize(size, size)
    f.head = head
    head:Show()
  end
  tail:Show()
  table.insert(self.flybys, f)
  self:drawFlyby(f)
end

-- drawFlyby places a shooting star where its head has got to: its tail as long as it has flown, up to its Length,
-- behind its head; both faded in as it sets off and out over the second half of its way, its head twinkling.
---@private
---@param f NextSnowFlyby
function setProto:drawFlyby(f)
  local F = self:Spec().Flybys
  local p = f.flown / f.travel
  local strength = math.min(1, p / 0.15) * math.min(1, (1 - p) / 0.45)
  local length = math.max(1, math.min(f.length, f.flown))
  local frame = self.panel.frame
  f.tail:SetSize(length, f.thickness)
  f.tail:SetPoint("CENTER", frame, "TOPLEFT", f.x - f.dx * length / 2, -(f.y - f.dy * length / 2))
  f.tail:SetAlpha((F.Alpha or 1) * strength)
  if f.head then
    local H = F.Head
    local twinkle = 0.65 + 0.35 * math.sin(f.phase + 2 * math.pi * (H.Twinkle or 0) * f.flown / f.speed)
    f.head:SetPoint("CENTER", frame, "TOPLEFT", f.x, -f.y)
    f.head:SetAlpha((H.Alpha or 1) * strength * twinkle)
  end
end

-- endFlybys gives back every shooting star's textures.
---@private
function setProto:endFlybys()
  for _, f in ipairs(self.flybys) do
    self:release(f.tail)
    if f.head then
      self:release(f.head)
    end
  end
  self.flybys = {}
end

-- untilNextFlyby is how long until the next shooting star sets off: Every, between its soonest and latest.
---@private
---@return number?
function setProto:untilNextFlyby()
  local F = self:Spec() and self:Spec().Flybys
  if not F then
    return nil
  end
  return between(F.Every)
end

-- stepFlybys flies each shooting star on (one that has flown its way is given back), then sends the next off when it is
-- due (none in combat: it is due again Every later).
---@private
---@param elapsed number
---@param combat boolean
function setProto:stepFlybys(elapsed, combat)
  if not (self:Spec() and self:Spec().Flybys) then
    return
  end
  local flying = {}
  for _, f in ipairs(self.flybys) do
    f.flown = f.flown + f.speed * elapsed
    if f.flown >= f.travel then
      self:release(f.tail)
      if f.head then
        self:release(f.head)
      end
    else
      f.x = f.x + f.dx * f.speed * elapsed
      f.y = f.y + f.dy * f.speed * elapsed
      self:drawFlyby(f)
      table.insert(flying, f)
    end
  end
  self.flybys = flying
  if self.untilFlyby ~= nil then
    self.untilFlyby = self.untilFlyby - elapsed
    if self.untilFlyby <= 0 then
      if not combat then
        self:Flyby()
      end
      self.untilFlyby = self:untilNextFlyby()
    end
  end
end

-- Step lets every flake fall elapsed seconds (down, downwind with the breeze and the gust, wobbling and turning), starts
-- again those gone past an edge (not in combat), sweeps the streaks on and blows the next gust when it is due, and flies
-- the shooting stars on, sending the next off when it is due.
---@param elapsed number
function setProto:Step(elapsed)
  self.time = self.time + elapsed
  local G = self:Spec() and self:Spec().Gusts
  if self.gust ~= nil then
    self.gust.t = self.gust.t + elapsed
    if G == nil or self.gust.t >= G.Time then
      self:endGust()
      self.untilGust = self:untilNext()
    end
  elseif self.untilGust ~= nil then
    self.untilGust = self.untilGust - elapsed
    if self.untilGust <= 0 then
      self.untilGust = nil
      self:Gust()
    end
  end
  local combat = InCombatLockdown()
  local dir = self:wind()
  local gust = self:strength()
  local height = self.panel.frame:GetHeight()
  for _, f in ipairs(self.flakes) do
    local left, width = self:area(f.entry)
    -- A flake with nowhere to fall (hidden by Layout) waits until the panel lays its snow out again.
    if f.away or left == nil then
      f.away = true
    elseif f.dormant then
      if not combat then
        f.dormant = false
        f.x = left + width * snow.Random()
        f.y = -f.size
        f.texture:Show()
        self:draw(f)
      end
    else
      f.y = f.y + f.fall * elapsed
      f.x = f.x + dir * ((f.entry.Drift or 0) + gust) * elapsed
      f.angle = f.angle + f.spin * elapsed
      local gone = f.y > height + f.size or f.x < left - f.size or f.x > left + width + f.size
      if gone and combat then
        f.dormant = true
        f.texture:Hide()
      else
        if f.y > height + f.size then
          f.y = -f.size
          f.x = left + width * snow.Random()
        elseif f.x < left - f.size then
          f.x = left + width + f.size / 2
          f.y = height * snow.Random()
        elseif f.x > left + width + f.size then
          f.x = left - f.size / 2
          f.y = height * snow.Random()
        end
        self:draw(f)
      end
    end
  end
  if self.gust ~= nil then
    local p = math.min(1, self.gust.t / G.Time)
    local S = G.Streaks
    for _, s in ipairs(self.streaks) do
      s.x = s.x + dir * s.speed * elapsed
      s.y = s.y + s.speed * math.tan(math.rad(S.Tilt or 0)) * elapsed
      s.texture:SetAlpha((S.Alpha or 1) * math.sin(math.pi * p))
      self:drawStreak(s)
    end
  end
  self:stepFlybys(elapsed, combat)
end

-- drive runs the driver while it falls with something to move (or shooting stars to send), and stops it when there is
-- nothing.
---@private
function setProto:drive()
  if self.running and (#self.flakes > 0 or self.gust ~= nil or self.untilFlyby ~= nil) then
    self.driver:SetScript("OnUpdate", self.onUpdate)
  else
    self.driver:SetScript("OnUpdate", nil)
  end
end

-- Start lets the snow fall (the panel shows): the next gust due, one now when the theme's gusts blow on opening, and the
-- first shooting star due.
function setProto:Start()
  self.running = true
  local G = self:Spec() and self:Spec().Gusts
  self.untilGust = self:untilNext()
  self.untilFlyby = self:untilNextFlyby()
  if G and G.OnOpen then
    self:Gust()
  end
  self:drive()
end

-- Stop ends the snow (the panel hid): nothing moves, a gust blowing ends, the shooting stars are gone.
function setProto:Stop()
  self.running = false
  self:endGust()
  self:endFlybys()
  self.untilGust = nil
  self.untilFlyby = nil
  self.driver:SetScript("OnUpdate", nil)
end

-- MovingParts adds every flake, streak and shooting star to skip: they rest nowhere, so the pixel checks leave them out.
---@param skip table<table, boolean>
function setProto:MovingParts(skip)
  for _, f in ipairs(self.flakes) do
    skip[f.texture] = true
  end
  for _, s in ipairs(self.streaks) do
    skip[s.texture] = true
  end
  for _, f in ipairs(self.flybys) do
    skip[f.tail] = true
    if f.head then
      skip[f.head] = true
    end
  end
end

end

-- Owned source adaptation: next/threads.lua, BetterBags MIT.
do
local style=modules.NextStyle
local pixel=modules.NextPixel
-- NextThreads draws a Next theme's threads of light on a panel (Panel.Threads, next-themes.md §22; the Frost theme's
-- gold, after the gold light wrapping round the screenshot asked for: "the shades of blue and gold should be like the
-- screenshot"). Each thread is a smooth curve (Catmull-Rom) through the theme's points round the body, drawn as Segments
-- Lines on the panel's own frame (under every child frame: its content), in a soft line art. It sways slowly (each point
-- on its own phase), a glint runs along it now and then, it draws itself in from its start as the panel opens (DrawIn,
-- its tip bright) and unravels back as it closes (Unravel). A point is { x, y }: x a share of the body's width from its
-- inner side (beyond 0 or 1: out past it), y by its Anchor: TOP units down from the body's top, BOTTOM units up from its
-- bottom, BODY a share of its height. Mirrored on a panel whose inner side is on the right. It moves only while the
-- panel shows (its driver is a child of the panel's frame).
---@class NextThreads: AceModule
local threads = addon:NewModule('NextThreads')

-- Where the threads take their randomness (a source of numbers in [0, 1)): replaced by the specs.
threads.Random = math.random

-- The keys of a Panel.Threads entry, of its Sway and its Glint, and its anchors, for SonataNext:Check.
threads.KEYS = { Anchor = true, Points = true, Segments = true, Width = true, Texture = true, Color = true,
  Alpha = true, BlendMode = true, Layer = true, SubLevel = true, Sway = true, Glint = true, Draw = true, Sizes = true }
threads.SWAY_KEYS = { Amplitude = true, Period = true }
threads.GLINT_KEYS = { Every = true, Time = true, Length = true, Color = true, Strength = true }
threads.ANCHORS = { TOP = true, BOTTOM = true, BODY = true }

-- How often a swaying thread is laid out again, at most: its points move a few units over seconds, so 20 times a second
-- shows no steps and costs a third of every frame.
local SWAY_STEP = 0.05

-- How wide the bright tip of a thread drawing itself in is, as a share of its length.
local TIP = 0.05

---@class (exact) NextThread
---@field entry table The theme's entry.
---@field lines Line[]
---@field phases number[] Each point's sway phases (two each).
---@field samples number[][] Where its curve runs now: Segments + 1 points { x, y }, from the body's top left, y down.
---@field lengths number[] How far along it each sample is, 0 to 1.
---@field glint? {t: number} The glint running along it, if any.
---@field untilGlint? number Seconds until its next glint.

---@class (exact) NextThreadSet
---@field panel table The panel: its frame, its body, its side, IsSmall.
---@field driver Frame
---@field onUpdate fun(frame: Frame, elapsed: number)
---@field threads NextThread[]
---@field pool Line[]
---@field running boolean
---@field time number The sway's clock.
---@field sinceLayout number Seconds since the threads were last laid out (the sway's).
---@field reveal number How much of each thread shows, 0 to 1.
---@field reveal0 number Where a draw-in or unravel starts.
---@field revealTo number Where it ends.
---@field revealTime? number Its length, while one runs.
---@field revealAt number How far into it, less its delay.
local setProto = {}
-- Prototype is local to this BankInfo presenter; no publisher registration.

-- Create gives a panel its threads, none until styled (Style). The panel's frame changing size lays them out again.
---@param panel table
---@return NextThreadSet
function threads:Create(panel)
  local set = setmetatable({ panel = panel, threads = {}, pool = {}, running = false, time = 0, sinceLayout = 0,
    reveal = 1, reveal0 = 1, revealTo = 1, revealAt = 0 }, { __index = setProto })
  set.driver = CreateFrame("Frame", nil, panel.frame)
  set.onUpdate = function(_, elapsed)
    set:Step(elapsed)
  end
  panel.frame:HookScript("OnSizeChanged", function()
    if set.running and #set.threads > 0 then
      set:Layout()
    end
  end)
  return set
end

-- Style takes the theme's threads: each made again with its Segments lines in its look, laid out (Layout). Moving while
-- the panel showed, they move on (Start).
function setProto:Style()
  local running = self.running
  self:Stop()
  for _, t in ipairs(self.threads) do
    for _, line in ipairs(t.lines) do
      line:Hide()
      table.insert(self.pool, line)
    end
  end
  self.threads = {}
  for _, entry in ipairs(style.Theme.Panel.Threads or {}) do
    local t = { entry = entry, lines = {}, phases = {}, samples = {}, lengths = {} }
    for k = 1, #entry.Points do
      t.phases[k] = { 2 * math.pi * threads.Random(), 2 * math.pi * threads.Random() }
    end
    for _ = 1, entry.Segments or 16 do
      local line = table.remove(self.pool)
      if line == nil then
        line = self.panel.frame:CreateLine(nil, entry.Layer or "ARTWORK", nil, entry.SubLevel or 0)
        line:SetSnapToPixelGrid(false)
        line:SetTexelSnappingBias(0)
      end
      line:SetDrawLayer(entry.Layer or "ARTWORK", entry.SubLevel or 0)
      style:Paint(line, { Texture = entry.Texture, Color = entry.Color or "White", BlendMode = entry.BlendMode })
      line:SetThickness(entry.Width or 2)
      table.insert(t.lines, line)
    end
    table.insert(self.threads, t)
  end
  self:Layout()
  if running then
    self:Start()
  end
end

-- shows says whether a thread is drawn at the panel's size (Sizes: Full or Small; both when unset).
---@private
---@param t NextThread
---@return boolean
function setProto:shows(t)
  local sizes = t.entry.Sizes
  if sizes == nil then
    return true
  end
  return (sizes == "Small") == (self.panel:IsSmall() == true)
end

-- point returns where a thread's point is now, from the body's top left (y down): swayed, mirrored on a panel whose
-- inner side is on the right.
---@private
---@param t NextThread
---@param k integer
---@param width number
---@param height number
---@return number x, number y
function setProto:point(t, k, width, height)
  local e = t.entry
  local p = e.Points[k]
  local x = p[1] * width
  if self.panel.side == "LEFT" then
    x = width - x
  end
  local y
  if e.Anchor == "BOTTOM" then
    y = height - p[2]
  elseif e.Anchor == "BODY" then
    y = p[2] * height
  else
    y = p[2]
  end
  local S = e.Sway
  if S and S.Amplitude and (S.Period or 0) > 0 then
    local w = 2 * math.pi / S.Period
    x = x + S.Amplitude * math.sin(w * self.time + t.phases[k][1])
    y = y + S.Amplitude * math.cos(0.83 * w * self.time + t.phases[k][2])
  end
  return x, y
end

-- curve samples a thread's curve: a Catmull-Rom spline through its points (its ends doubled), Segments + 1 samples
-- spread evenly over its spans, and how far along it each is.
---@private
---@param t NextThread
function setProto:curve(t)
  local body = self.panel.body
  local width, height = body:GetWidth(), body:GetHeight()
  local pts = {}
  for k = 1, #t.entry.Points do
    local x, y = self:point(t, k, width, height)
    pts[k] = { x, y }
  end
  local n = #t.lines
  local spans = math.max(1, #pts - 1)
  for i = 0, n do
    local u = i / n * spans
    local k = math.min(spans, math.floor(u) + 1)
    local f = u - (k - 1)
    local p0, p1 = pts[math.max(1, k - 1)], pts[k]
    local p2, p3 = pts[math.min(#pts, k + 1)], pts[math.min(#pts, k + 2)]
    local f2, f3 = f * f, f * f * f
    local function at(c)
      return 0.5 * ((2 * p1[c]) + (-p0[c] + p2[c]) * f + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * f2
        + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * f3)
    end
    t.samples[i + 1] = { at(1), at(2) }
  end
  local total, lengths = 0, { 0 }
  for i = 2, n + 1 do
    local a, b = t.samples[i - 1], t.samples[i]
    total = total + math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    lengths[i] = total
  end
  for i = 1, n + 1 do
    t.lengths[i] = total > 0 and lengths[i] / total or (i - 1) / n
  end
end

-- Layout lays every thread out for the body as it is now, swayed to the sway's clock, and draws it.
function setProto:Layout()
  for _, t in ipairs(self.threads) do
    self:curve(t)
    self:draw(t)
  end
end

-- draw puts a thread's lines along its curve as far as it shows (reveal; the segment it ends in cut there), each in its
-- colour: its own, brightened toward its glint's where the glint runs and at its tip while it draws itself in.
---@private
---@param t NextThread
function setProto:draw(t)
  local e = t.entry
  local body = self.panel.body
  local shown = self:shows(t)
  local r, g, b, a = style:RGBA(e.Color or "White", e.Alpha)
  local G = e.Glint
  local center, gr, gg, gb
  if t.glint ~= nil and G then
    local length = G.Length or 0.1
    center = -length + (1 + 2 * length) * math.min(1, t.glint.t / G.Time)
    gr, gg, gb = style:RGBA(G.Color or "White")
  end
  local drawing = self.revealTime ~= nil
  local reveal = self.reveal
  for i, line in ipairs(t.lines) do
    local s0, s1 = t.lengths[i], t.lengths[i + 1]
    if not shown or s0 >= reveal or reveal <= 0 then
      line:Hide()
    else
      local p0, p1 = t.samples[i], t.samples[i + 1]
      local x1, y1 = p1[1], p1[2]
      local reach = s1
      if s1 > reveal then
        local f = (reveal - s0) / (s1 - s0)
        x1, y1 = p0[1] + (p1[1] - p0[1]) * f, p0[2] + (p1[2] - p0[2]) * f
        reach = reveal
      end
      line:SetStartPoint("TOPLEFT", body, p0[1], -p0[2])
      line:SetEndPoint("TOPLEFT", body, x1, -y1)
      local light = 0
      if center ~= nil then
        light = (G.Strength or 1) * math.exp(-(((s0 + reach) / 2 - center) / (G.Length or 0.1)) ^ 2)
      end
      local tr, tg, tb = gr or 1, gg or 1, gb or 1
      if drawing and reveal < 1 then
        local tip = math.exp(-((reach - reveal) / TIP) ^ 2)
        if tip > light then
          light, tr, tg, tb = tip, 1, 1, 1
        end
      end
      line:SetVertexColor(r + (tr - r) * light, g + (tg - g) * light, b + (tb - b) * light)
      line:SetAlpha(a + (1 - a) * light)
      line:Show()
    end
  end
end

-- moves says whether anything moves on the driver: a thread that sways or glints, or a draw-in or unravel.
---@private
---@return boolean
function setProto:moves()
  if self.revealTime ~= nil then
    return true
  end
  for _, t in ipairs(self.threads) do
    if t.entry.Sway or t.entry.Glint then
      return true
    end
  end
  return false
end

---@private
function setProto:drive()
  if self.running and self:moves() then
    self.driver:SetScript("OnUpdate", self.onUpdate)
  else
    self.driver:SetScript("OnUpdate", nil)
  end
end

---@private
---@param G table
---@return number
local function untilNext(G)
  return G.Every * (0.4 + 1.2 * threads.Random())
end

-- Step moves the threads elapsed seconds on: a draw-in or unravel goes on (eased out), each thread's glint runs along
-- it and the next is due, and a swaying one is laid out again (at most every SWAY_STEP).
---@param elapsed number
function setProto:Step(elapsed)
  self.time = self.time + elapsed
  self.sinceLayout = self.sinceLayout + elapsed
  local redraw = false
  if self.revealTime ~= nil then
    self.revealAt = self.revealAt + elapsed
    local p = self.revealTime > 0 and math.max(0, math.min(1, self.revealAt / self.revealTime)) or 1
    local e = 1 - (1 - p) ^ 2
    self.reveal = self.reveal0 + (self.revealTo - self.reveal0) * e
    if p >= 1 then
      self.revealTime = nil
      self.reveal = self.revealTo
    end
    redraw = true
  end
  local sway = false
  for _, t in ipairs(self.threads) do
    local G = t.entry.Glint
    if G then
      if t.glint ~= nil then
        t.glint.t = t.glint.t + elapsed
        if t.glint.t >= G.Time then
          t.glint = nil
          t.untilGlint = untilNext(G)
        end
        redraw = true
      else
        t.untilGlint = (t.untilGlint or untilNext(G)) - elapsed
        if t.untilGlint <= 0 then
          t.untilGlint = nil
          t.glint = { t = 0 }
          redraw = true
        end
      end
    end
    sway = sway or t.entry.Sway ~= nil
  end
  if sway and self.sinceLayout >= SWAY_STEP then
    self.sinceLayout = 0
    self:Layout()
  elseif redraw then
    for _, t in ipairs(self.threads) do
      self:draw(t)
    end
  end
  if self.revealTime == nil and not self:moves() then
    self.driver:SetScript("OnUpdate", nil)
  end
end

-- runReveal runs a draw-in or an unravel: from where it is to `to` over time seconds, after delay.
---@private
---@param to number
---@param time number
---@param delay number
function setProto:runReveal(to, time, delay)
  self.reveal0 = self.reveal
  self.revealTo = to
  self.revealTime = time
  self.revealAt = -(delay or 0)
  for _, t in ipairs(self.threads) do
    self:draw(t)
  end
  self:drive()
end

-- DrawIn draws every thread in from nothing, from its start, after delay seconds, over its theme's Draw seconds (the
-- longest of the panel's threads; at once without).
---@param delay? number
function setProto:DrawIn(delay)
  local time = 0
  for _, t in ipairs(self.threads) do
    time = math.max(time, t.entry.Draw or 0)
  end
  self.reveal = 0
  self:runReveal(1, time, delay or 0)
end

-- Unravel draws every thread back to nothing over time seconds.
---@param time number
function setProto:Unravel(time)
  self:runReveal(0, time, 0)
end

-- Start moves the threads (the panel shows): whole, unless the panel's open has asked for a draw-in (DrawIn).
function setProto:Start()
  self.running = true
  if self.revealTime == nil then
    self.reveal = 1
  end
  self:Layout()
  self:drive()
end

-- Stop holds the threads still (the panel hid).
function setProto:Stop()
  self.running = false
  self.revealTime = nil
  self.driver:SetScript("OnUpdate", nil)
end

-- MovingParts adds every line to skip: curves rest on no pixel grid, so the pixel checks leave them out.
---@param skip table<table, boolean>
function setProto:MovingParts(skip)
  for _, t in ipairs(self.threads) do
    for _, line in ipairs(t.lines) do
      skip[line] = true
    end
  end
end

end

-- Owned source adaptation: next/bats.lua, BetterBags MIT.
do
local style=modules.NextStyle
local pixel=modules.NextPixel
-- NextBats breaks a closing Next panel up and turns it into bats, and sends a few fluttering out of its header now and
-- then while it shows (Panel.Bats, next-themes.md §23; the Halloween theme; asked: "make the bag 'turn into' several
-- bats, like 10-15 bats, and fly away in random directions off screen. like old school cartoon vampires turning into
-- bats", then: "no puff of smokes: how the frost theme shatters, we want the bag break up *and morph* into bats and fly
-- away. almost a surreal effect"). A bat is a flipbook: the art holds Frames pictures of it flapping side by side, shown
-- in turn FrameRate a second, each bat from its own. Closing (Close): the panel trembles (Shudder, Tremble), then
-- breaks into about Count pieces of its own art (Pieces: the fill, cut as the body lies where its BodyRect puts it, in a
-- grid of cells their inner corners moved up to Jitter of a cell, tiling it exactly; each a texture whose four corners
-- are moved onto its own, SetVertexOffset, carrying the fill where it lies), on the bats layer, a frame over the screen
-- above the panels, which carries them on after the panel has hidden. The pieces drift apart straight out from where it
-- breaks (the pointer over the body, else its middle: Gap over Break); then each in its own time (Delay, nearer where it
-- broke first) turns into a bat over Morph: it shrinks toward the bat's size, its top spreading into wings and its bottom
-- drawn in, flapping, banking, darkening toward Dark, as the bat comes out of it, and it is gone into it. The bat flies
-- away (give or take Spread degrees) faster and faster, wobbling across its way and banking toward where it goes, until
-- it is off the screen (Life at most). Fluttering (Flutter): every Every, Count bats one after another fly out of the
-- header band of the body toward its inner side, out into the world, over Travel, fading as they end it; drawn on the
-- panel's frame, under its content, only while it shows. A theme without Panel.Bats has none.
---@class NextBats: AceModule
local bats = addon:NewModule('NextBats')

-- Where the bats take their randomness (a source of numbers in [0, 1)): replaced by the specs.
bats.Random = math.random

-- The keys of Panel.Bats, of its Close and of its Flutter, for SonataNext:Check.
bats.KEYS = { Texture = true, Frames = true, FrameRate = true, Color = true, BlendMode = true, Close = true,
  Flutter = true }
bats.CLOSE_KEYS = { Count = true, Pieces = true, Jitter = true, Shudder = true, Tremble = true, Break = true, Gap = true,
  Morph = true, Dark = true, Delay = true, Size = true, Speed = true, Accel = true, Wobble = true, Tilt = true,
  Life = true, Spread = true }
bats.FLUTTER_KEYS = { Every = true, Count = true, Size = true, Speed = true, Wobble = true, Stagger = true,
  Travel = true, Band = true, Rise = true, Alpha = true, OnOpen = true, Layer = true, SubLevel = true }

-- Blizzard's vertex indices (Blizzard_FrameXMLBase/Constants.lua, every client).
local UL, LL, UR, LR = 1, 2, 3, 4

-- How fast a panel trembles before it breaks (swings a second).
local TREMBLE_RATE = 24

-- As a piece turns into its bat: how much wider its top spreads, how much its bottom is drawn in, and how high its wings
-- flap (a share of its bat's size), at the end of its morph.
local SPREAD_TOP = 0.6
local DRAW_IN = 0.7
local FLAP = 0.4

---@class (exact) NextBat
---@field texture Texture
---@field x number A flutter's start, from the panel's top left, y down.
---@field y number
---@field dx number The way it flies (1 toward the right, -1 the left).
---@field dy number
---@field speed number Units a second.
---@field size number
---@field phase number Where its flapping starts, in frames.
---@field wobble number Where its wobble starts, in radians.
---@field rise number Units a second up (y down: negative is up).
---@field age number Seconds out (negative: not yet).

---@class (exact) NextBatPiece
---@field art Texture The fill where the piece lies.
---@field bat Texture The bat it turns into.
---@field corners number[][] Where its upper left, upper right, lower right and lower left are on the layer (y up).
---@field cx number Its middle.
---@field cy number
---@field local_ number[][] Its corners from its middle.
---@field sx number Straight out from where it broke, a unit vector.
---@field sy number
---@field dx number The way its bat flies, a unit vector.
---@field dy number
---@field delay number Seconds after the break before it turns.
---@field speed number Units a second as its bat sets off.
---@field size number Its bat's size.
---@field reach number Its own size (the square root of its area).
---@field phase number Where its bat's flapping starts, in frames.
---@field wobble number Where its wobble starts, in radians.
---@field gone? boolean Off the screen.

---@class (exact) NextBatRun
---@field spec table The theme's Panel.Bats it began with.
---@field pieces NextBatPiece[]
---@field scale number
---@field elapsed number How long since it broke.
local runProto = {}
-- Prototype is local to this BankInfo presenter; no publisher registration.

---@class (exact) NextBatSet
---@field panel table The panel: its frame, its side, BodyLeft, BodyWidth.
---@field driver Frame Runs its flutters while the panel shows; a child of the panel's frame.
---@field onUpdate fun(frame: Frame, elapsed: number)
---@field flutters NextBat[]
---@field pool Texture[]
---@field running boolean
---@field untilFlutter? number Seconds until the next flutter.
local setProto = {}
-- Prototype is local to this BankInfo presenter; no publisher registration.

function bats:Init()
  for run in pairs(self.flying or {}) do
    run:Release()
  end
  self.flying = {}
  self.pool = self.pool or {}
  self.arts = self.arts or {}
  if self.layer ~= nil then
    self.layer.driver:SetScript("OnUpdate", nil)
  end
end

-- Spec returns the theme's Panel.Bats, nil without one.
---@return table?
function bats:Spec()
  return style.Theme.Panel.Bats or nil
end

-- Closes says whether the theme's panels break up into bats as they close instead of sliding out.
---@return boolean
function bats:Closes()
  local S = self:Spec()
  return S ~= nil and S.Close ~= nil
end

-- Layer returns the bats layer, made the first time: a frame over the whole screen, in the DIALOG strata (above the
-- panels, HIGH), taking no mouse, with the driver that flies them.
---@return Frame
function bats:Layer()
  if self.layer == nil then
    local layer = CreateFrame("Frame", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:SetFrameLevel(20)
    layer:EnableMouse(false)
    layer.driver = CreateFrame("Frame", nil, layer)
    self.layer = layer
  end
  return self.layer
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * bats.Random()
end

---@param e0 number
---@param e1 number
---@param x number
---@return number
local function smoothstep(e0, e1, x)
  local t = math.max(0, math.min(1, (x - e0) / (e1 - e0)))
  return t * t * (3 - 2 * t)
end

-- texture takes a bat's texture from a pool, or makes one on a frame, painted in the theme's bat: drawn without the
-- client's sharpening (texture-sharpening.md).
---@param pool Texture[]
---@param host Frame
---@param S table
---@param layer? string
---@param sublevel? number
---@return Texture
local function texture(pool, host, S, layer, sublevel)
  local t = table.remove(pool)
  if t == nil then
    t = host:CreateTexture(nil, layer or "ARTWORK", nil, sublevel or 0)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer(layer or "ARTWORK", sublevel or 0)
  style:Paint(t, { Texture = S.Texture, Color = S.Color or "White", BlendMode = S.BlendMode or "BLEND" })
  t:ClearAllPoints()
  t:SetRotation(0)
  t:Hide()
  return t
end

-- flap shows the frame of the art a bat is at, t seconds out.
---@param tex Texture
---@param phase number
---@param S table
---@param t number
local function flap(tex, phase, S, t)
  local frames = S.Frames or 1
  local f = math.floor(phase + t * (S.FrameRate or 0)) % frames
  tex:SetTexCoord(f / frames, (f + 1) / frames, 0, 1)
end

-- place moves a piece's art's corners onto four points ({ x, y } on the layer, y up: its upper left, upper right, lower
-- right and lower left); an offset is from where the corner is in the unit square at the layer's bottom left.
---@param t Texture
---@param cs number[][]
local function place(t, cs)
  t:SetVertexOffset(UL, cs[1][1], cs[1][2] - 1)
  t:SetVertexOffset(UR, cs[2][1] - 1, cs[2][2] - 1)
  t:SetVertexOffset(LR, cs[3][1] - 1, cs[3][2])
  t:SetVertexOffset(LL, cs[4][1], cs[4][2])
end

-- Begin readies a closing panel's pieces on the bats layer, unseen until it breaks: about Count of them (in a grid as
-- near square as the body allows), cut where its body is (BodyRect, at its scale), their art the fill where they lie
-- (FillRect: it can reach past the body), each to fly from where it breaks (focus: the pointer over the body; without
-- one, its middle).
---@param panel table
---@param focus? {x: number, y: number}
---@return NextBatRun
function bats:Begin(panel, focus)
  local S = self:Spec()
  local C = S.Close
  local left, top, height, width, scale = panel:BodyRect()
  scale = scale or 1
  local fl, ft, fw, fh = panel:FillRect()
  if fl == nil then
    fl, ft, fw, fh = left, top, width, height
  end
  local n = math.max(1, math.floor(between(C.Count or { 12, 12 }) + 0.5))
  local cols = math.max(1, math.floor(math.sqrt(n * width / height) + 0.5))
  local rows = math.max(1, math.floor(n / cols + 0.5))
  local cw, ch = width / cols, height / rows
  local jitter = C.Jitter or 0
  -- The grid's corners, the inner ones moved up to Jitter of a cell either way (those on an edge only along it).
  local verts = {}
  for j = 0, rows do
    verts[j] = {}
    for i = 0, cols do
      local x, y = left + i * cw, top - j * ch
      if i > 0 and i < cols then x = x + (2 * self.Random() - 1) * jitter * cw end
      if j > 0 and j < rows then y = y + (2 * self.Random() - 1) * jitter * ch end
      verts[j][i] = { x, y }
    end
  end
  local fx, fy = left + width / 2, top - height / 2
  if focus ~= nil then
    fx, fy = focus.x, focus.y
  end
  local layer = self:Layer()
  ---@type NextBatRun
  local run = setmetatable({ spec = S, pieces = {}, scale = scale, elapsed = 0 }, { __index = runProto })
  local farthest = 0
  for j = 0, rows - 1 do
    for i = 0, cols - 1 do
      local cs = { verts[j][i], verts[j][i + 1], verts[j + 1][i + 1], verts[j + 1][i] }
      local cx, cy = 0, 0
      for _, c in ipairs(cs) do
        cx, cy = cx + c[1] / 4, cy + c[2] / 4
      end
      local art = table.remove(self.arts)
      if art == nil then
        art = layer:CreateTexture(nil, "ARTWORK", nil, 0)
        art:SetPoint("BOTTOMLEFT", layer, "BOTTOMLEFT", 0, 0)
        art:SetSize(1, 1)
        art:SetSnapToPixelGrid(false)
        art:SetTexelSnappingBias(0)
      end
      style:Paint(art, C.Pieces or { Color = "White" })
      art:SetTexCoord((cs[1][1] - fl) / fw, (ft - cs[1][2]) / fh, (cs[4][1] - fl) / fw, (ft - cs[4][2]) / fh,
        (cs[2][1] - fl) / fw, (ft - cs[2][2]) / fh, (cs[3][1] - fl) / fw, (ft - cs[3][2]) / fh)
      art:Hide()
      local ox, oy = cx - fx, cy - fy
      local d = math.sqrt(ox * ox + oy * oy)
      farthest = math.max(farthest, d)
      local sx, sy
      if d > 0 then
        sx, sy = ox / d, oy / d
      else
        local a = 2 * math.pi * self.Random()
        sx, sy = math.cos(a), math.sin(a)
      end
      local away = math.atan2(sy, sx) + math.rad((2 * self.Random() - 1) * (C.Spread or 40))
      local area = 0
      for k = 1, 4 do
        local a, b = cs[k], cs[k % 4 + 1]
        area = area + a[1] * b[2] - b[1] * a[2]
      end
      local localCorners = {}
      for k = 1, 4 do
        localCorners[k] = { cs[k][1] - cx, cs[k][2] - cy }
      end
      table.insert(run.pieces, { art = art, bat = texture(self.pool, layer, S, "ARTWORK", 2), corners = cs,
        cx = cx, cy = cy, local_ = localCorners, sx = sx, sy = sy, dx = math.cos(away), dy = math.sin(away),
        delay = d, speed = between(C.Speed or { 200, 200 }) * scale, size = between(C.Size or { 40, 40 }) * scale,
        reach = math.sqrt(math.abs(area) / 2), phase = (S.Frames or 1) * self.Random(),
        wobble = 2 * math.pi * self.Random() })
    end
  end
  -- Nearer where it broke first, give or take a little.
  local delay = C.Delay or { 0, 0 }
  for _, p in ipairs(run.pieces) do
    local share = farthest > 0 and p.delay / farthest or 0
    p.delay = delay[1] + (delay[2] - delay[1]) * (0.8 * share + 0.2 * self.Random())
  end
  return run
end

-- Shudder is how far the panel stands from its place t seconds into its trembling before it breaks (across): Tremble
-- either way, dying away to nothing over Shudder.
---@param t number
---@return number
function runProto:Shudder(t)
  local C = self.spec.Close
  local time = C.Shudder or 0
  if time <= 0 or t >= time then
    return 0
  end
  return (C.Tremble or 0) * self.scale * math.sin(2 * math.pi * TREMBLE_RATE * t) * (1 - t / time)
end

-- Break shows the pieces where the body was (the panel hides as they show) and flies them on the bats layer's driver.
function runProto:Break()
  self.elapsed = 0
  for _, p in ipairs(self.pieces) do
    place(p.art, p.corners)
    p.art:SetVertexColor(1, 1, 1)
    p.art:SetAlpha(1)
    p.art:Show()
  end
  bats.flying[self] = true
  local driver = bats:Layer().driver
  if driver:GetScript("OnUpdate") == nil then
    driver:SetScript("OnUpdate", function(_, elapsed)
      bats:Step(elapsed)
    end)
  end
end

-- fly moves a run elapsed seconds on: its pieces drift apart over Break; each then turns into its bat over Morph after
-- its delay, and the bat flies away; a bat off the screen is hidden. The run is given back when every bat is, or after
-- Life.
---@param elapsed number
function runProto:fly(elapsed)
  local S = self.spec
  local C = S.Close
  self.elapsed = self.elapsed + elapsed
  local e = self.elapsed
  if e >= (C.Life or 3) then
    self:Release()
    return
  end
  local layer = bats:Layer()
  local W, H = UIParent:GetWidth(), UIParent:GetHeight()
  local breakTime = C.Break or 0
  local gap = (C.Gap or 0) * self.scale * (breakTime > 0 and smoothstep(0, breakTime, e) or 1)
  local morph = C.Morph or 0
  local wobble = C.Wobble or { 0, 0 }
  local accel = C.Accel or 0
  local tilt = math.rad(C.Tilt or 0)
  local dr, dg, db = style:RGBA(C.Dark or "Black")
  local flapRate = (S.FrameRate or 0) / (S.Frames or 1)
  local left = 0
  for _, p in ipairs(self.pieces) do
    if not p.gone then
      local t = e - breakTime - p.delay
      local ox, oy = p.cx + p.sx * gap, p.cy + p.sy * gap
      if t < 0 then
        -- Broken off and drifting apart, not turning yet.
        local cs = {}
        for k = 1, 4 do
          cs[k] = { ox + p.local_[k][1], oy + p.local_[k][2] }
        end
        place(p.art, cs)
      else
        local q = morph > 0 and math.min(1, t / morph) or 1
        local m = smoothstep(0, 1, q)
        local ramp = morph > 0 and smoothstep(0, morph, t) or 1
        local along = p.speed * (t + accel * t * t / 2) * ramp
        local across = wobble[1] * self.scale * math.sin(p.wobble + 2 * math.pi * (wobble[2] or 0) * t) * ramp
        local x = ox + p.dx * along - p.dy * across
        local y = oy + p.dy * along + p.dx * across
        local bank = -tilt * p.dx
        if q < 1 then
          -- The piece shrinks toward its bat's size, its top spreading into wings and its bottom drawn in, flapping,
          -- banking as its bat will, darkening toward Dark.
          local k = 1 + (p.size / p.reach - 1) * m
          local wing = FLAP * p.size * m * math.sin(2 * math.pi * flapRate * t)
          local c, s = math.cos(bank * m), math.sin(bank * m)
          local cs = {}
          for idx = 1, 4 do
            local lx, ly = p.local_[idx][1] * k, p.local_[idx][2] * k
            if idx <= 2 then
              lx, ly = lx * (1 + SPREAD_TOP * m), ly + wing
            else
              lx = lx * (1 - DRAW_IN * m)
            end
            cs[idx] = { x + lx * c - ly * s, y + lx * s + ly * c }
          end
          place(p.art, cs)
          local dark = smoothstep(0.1, 0.7, q)
          p.art:SetVertexColor(1 + (dr - 1) * dark, 1 + (dg - 1) * dark, 1 + (db - 1) * dark)
          p.art:SetAlpha(1 - smoothstep(0.65, 1, q))
        else
          p.art:Hide()
        end
        local alpha = smoothstep(0.45, 0.9, q)
        local bat = p.bat
        if alpha > 0 then
          local size = p.size * (0.7 + 0.3 * m) * (1 + 0.15 * math.max(0, t - morph))
          bat:SetPoint("CENTER", layer, "BOTTOMLEFT", x, y)
          bat:SetSize(size, size)
          bat:SetRotation(bank)
          bat:SetAlpha(alpha)
          flap(bat, p.phase, S, t)
          if x < -p.size or x > W + p.size or y < -p.size or y > H + p.size then
            p.gone = true
            bat:Hide()
            p.art:Hide()
          else
            bat:Show()
          end
        end
      end
    end
    if not p.gone then
      left = left + 1
    end
  end
  if left == 0 then
    self:Release()
  end
end

-- Step flies every run on, and stops the driver when none is left.
---@param elapsed number
function bats:Step(elapsed)
  for run in pairs(self.flying) do
    run:fly(elapsed)
  end
  if next(self.flying) == nil then
    self:Layer().driver:SetScript("OnUpdate", nil)
  end
end

-- Release gives the run's textures back, hidden, at once; a run released again does nothing.
function runProto:Release()
  bats.flying[self] = nil
  for _, p in ipairs(self.pieces) do
    p.art:Hide()
    p.bat:Hide()
    table.insert(bats.arts, p.art)
    table.insert(bats.pool, p.bat)
  end
  self.pieces = {}
end

-- Create gives a panel its fluttering bats, none until it shows (Start).
---@param panel table
---@return NextBatSet
function bats:Create(panel)
  local set = setmetatable({ panel = panel, flutters = {}, pool = {}, running = false }, { __index = setProto })
  set.driver = CreateFrame("Frame", nil, panel.frame)
  set.onUpdate = function(_, elapsed)
    set:Step(elapsed)
  end
  return set
end

-- Flutter returns the theme's Panel.Bats.Flutter, nil without one.
---@private
---@return table?
function setProto:Flutter()
  local S = bats:Spec()
  return S and S.Flutter or nil
end

-- Style takes the theme's bats: a flutter under way ends; fluttering while the panel showed, they flutter on (Start).
function setProto:Style()
  local running = self.running
  self:Stop()
  if running then
    self:Start()
  end
end

-- Start lets them flutter (the panel shows): the next flutter due, one now with OnOpen.
function setProto:Start()
  self.running = true
  local F = self:Flutter()
  if F == nil then
    self.driver:SetScript("OnUpdate", nil)
    return
  end
  self.untilFlutter = between(F.Every)
  if F.OnOpen then
    self:Send()
  end
  self.driver:SetScript("OnUpdate", self.onUpdate)
end

-- Stop ends them (the panel hid): every bat gone, none due.
function setProto:Stop()
  self.running = false
  self.untilFlutter = nil
  for _, b in ipairs(self.flutters) do
    b.texture:Hide()
    table.insert(self.pool, b.texture)
  end
  self.flutters = {}
  self.driver:SetScript("OnUpdate", nil)
end

-- Send sends a flutter out: Count bats, Stagger apart, each from somewhere in the header band of the body (Band: down
-- from its top), flying toward the inner side, out into the world, rising or falling a little (Rise).
function setProto:Send()
  local S = bats:Spec()
  local F = S.Flutter
  local panel = self.panel
  local left, width = panel:BodyLeft(), panel:BodyWidth()
  local dir = panel.side == "LEFT" and 1 or -1
  local count = math.floor(between(F.Count or { 1, 1 }) + 0.5)
  for i = 1, count do
    local b = { texture = texture(self.pool, panel.frame, S, F.Layer or "BORDER", F.SubLevel or 5),
      x = left + width * (0.25 + 0.75 * bats.Random()), y = between(F.Band or { 30, 60 }), dx = dir, dy = 0,
      speed = between(F.Speed or { 100, 100 }), size = between(F.Size or { 24, 24 }),
      phase = (S.Frames or 1) * bats.Random(), wobble = 2 * math.pi * bats.Random(),
      rise = between(F.Rise or { 0, 0 }), age = -((i - 1) * (F.Stagger or 0)) }
    if dir > 0 then
      b.x = left + width * 0.75 * bats.Random()
    end
    table.insert(self.flutters, b)
    self:draw(b)
  end
end

-- draw places a fluttering bat where it is: hidden until it is out; along its way at its speed, rising, wobbling up
-- and down, flapping, faded in over the first tenth of its Travel and out over the last quarter.
---@private
---@param b NextBat
function setProto:draw(b)
  local S = bats:Spec()
  local F = S.Flutter
  local t = b.age
  local tex = b.texture
  if t < 0 then
    tex:Hide()
    return
  end
  local travel = F.Travel or 300
  local p = b.speed * t / travel
  local wobble = F.Wobble or { 0, 0 }
  local y = b.y + b.rise * t + wobble[1] * math.sin(b.wobble + 2 * math.pi * (wobble[2] or 0) * t)
  tex:SetPoint("CENTER", self.panel.frame, "TOPLEFT", b.x + b.dx * b.speed * t, -y)
  tex:SetSize(b.size, b.size)
  tex:SetAlpha((F.Alpha or 1) * math.min(1, p / 0.1) * math.min(1, (1 - p) / 0.25))
  flap(tex, b.phase, S, t)
  tex:Show()
end

-- Step moves the flutters elapsed seconds on (each given back once it has flown its Travel), and sends the next when it
-- is due: none in combat (it is due again Every later).
---@param elapsed number
function setProto:Step(elapsed)
  local F = self:Flutter()
  if F == nil then
    return
  end
  local flying = {}
  for _, b in ipairs(self.flutters) do
    b.age = b.age + elapsed
    if b.age >= 0 and b.speed * b.age >= (F.Travel or 300) then
      b.texture:Hide()
      table.insert(self.pool, b.texture)
    else
      self:draw(b)
      table.insert(flying, b)
    end
  end
  self.flutters = flying
  if self.untilFlutter ~= nil then
    self.untilFlutter = self.untilFlutter - elapsed
    if self.untilFlutter <= 0 then
      if not InCombatLockdown() then
        self:Send()
      end
      self.untilFlutter = between(F.Every)
    end
  end
end

-- MovingParts adds every fluttering bat to skip: they rest nowhere, so the pixel checks leave them out.
---@param skip table<table, boolean>
function setProto:MovingParts(skip)
  for _, b in ipairs(self.flutters) do
    skip[b.texture] = true
  end
end

end
  modules.NextBats:Init()
-- Owned complete source adaptation: next/glitch.lua (BetterBags MIT).
do
local style = modules.NextStyle
local pixel=modules.NextPixel
local texels={Unsharpen=function(_,frame)
 local function visit(f) for _,t in ipairs({f:GetRegions()})do if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false);t:SetTexelSnappingBias(0)end end end
 visit(frame)
end}
-- NextGlitch draws a panel's glitches (the Glitch theme, next-themes.md §21; asked: "the bag sort of glitches into
-- existence when opening, glitches out when closing. think flickers, glitched blinking textures that wobble suddenly and
-- harshly"): a CRT's beam (opening to the panel's size as it warms up, squashing to a line and a point as it turns
-- off), and a glitch's moments, each rolled anew: bands of a frame tearing across the body, datamosh blocks, static, the
-- title's colours splitting and its letters corrupting, sections shoved sideways. The panel drives them (next/panel.lua:
-- its open, its close, its bursts while open) and applies what a moment asks of the panel itself (a jump, a flicker).
-- Everything is drawn on the panel's glitch layer: a frame over its content that takes no mouse and is drawn at its own
-- alpha, so a glitch shows while the panel flickers to nothing. A theme without Panel.Glitch has none.
---@class NextGlitch: AceModule
local glitch = addon:NewModule('NextGlitch')

-- Where a glitch takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
glitch.Random = math.random

-- The keys of Panel.Glitch, for SonataNext:Check.
glitch.KEYS = { Open = true, Close = true, Bursts = true, Step = true, Jitter = true, Flicker = true, Sections = true,
  Ghosts = true, Tears = true, Blocks = true, Noise = true, Corrupt = true, Beam = true }

-- One UTF-8 character.
local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"

-- How far above the panel's frame the layer is: over its content (sections and their item buttons are a few levels
-- deep), its overlay (20) and its sparkles (50).
local LAYER_LEVEL = 100

---@class (exact) NextGlitchLayer
---@field frame Frame Over the panel's body, drawn at its own alpha, taking no mouse.
---@field beam Texture The CRT's beam.
---@field noise Texture Static over the body.
---@field tears Texture[] Bands of a frame tearing across the body.
---@field blocks Texture[] Datamosh blocks.
---@field sections table<Frame, AnimationGroup> Each section's shove, made the first time it is shoved.
---@field corrupted boolean The title shows corrupted letters.

-- Spec returns the theme's Panel.Glitch, nil without one.
---@return table?
function glitch:Spec()
  return style.Theme.Panel.Glitch or nil
end

-- Opens says whether the theme's panels glitch open instead of sliding in; Closes, out.
---@return boolean
function glitch:Opens()
  local G = self:Spec()
  return G ~= nil and G.Open ~= nil
end

---@return boolean
function glitch:Closes()
  local G = self:Spec()
  return G ~= nil and G.Close ~= nil
end

-- Layer returns a panel's glitch layer, made the first time: a child of the panel's frame (it moves with it, and hides
-- with it), over its body, at its own alpha.
---@param panel table
---@return NextGlitchLayer
function glitch:Layer(panel)
  local L = panel.glitch
  if L ~= nil then
    return L
  end
  local frame = CreateFrame("Frame", nil, panel.frame)
  frame:SetAllPoints(panel.body)
  frame:SetFrameLevel(panel.frame:GetFrameLevel() + LAYER_LEVEL)
  frame:SetIgnoreParentAlpha(true)
  frame:EnableMouse(false)
  frame:Hide()
  L = {
    frame = frame,
    beam = frame:CreateTexture(nil, "OVERLAY"),
    noise = frame:CreateTexture(nil, "ARTWORK", nil, -1),
    tears = {},
    blocks = {},
    sections = setmetatable({}, { __mode = "k" }),
    corrupted = false,
  }
  L.beam:Hide()
  L.noise:Hide()
  -- Made after the panel's draw turned the client's sharpening off on its textures (texture-sharpening.md).
  texels:Unsharpen(frame)
  panel.glitch = L
  return L
end

-- paint draws a spec's art loaded with the REPEAT wrap mode both ways: a moment's coordinates run past its art, which
-- must repeat there (loaded clamped, the client stretches its edge texels over the rest: sonata.md §3, Slate's marble).
-- Not Paint's tiling (HorizTile, VertTile), with which the client sizes the tiles itself, over the coordinates.
---@param t Texture
---@param spec table
local function paint(t, spec)
  style:Paint(t, spec)
  if spec.Texture ~= nil then
    t:SetTexture(style:TexturePath(spec.Texture), "REPEAT", "REPEAT")
  end
end

-- between is a number in a { least, most } range.
---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * glitch.Random()
end

-- either is a number from -1 to 1.
---@return number
local function either()
  return 2 * glitch.Random() - 1
end

-- texturesOf returns the first n textures of a pool on the layer, made as needed, and hides the rest.
---@param L NextGlitchLayer
---@param pool Texture[]
---@param n number
---@param layer DrawLayer
---@return Texture[]
local function texturesOf(L, pool, n, layer)
  local made = false
  for i = 1, n do
    if pool[i] == nil then
      pool[i] = L.frame:CreateTexture(nil, layer)
      made = true
    end
  end
  if made then
    texels:Unsharpen(L.frame)
  end
  for i = n + 1, #pool do
    pool[i]:Hide()
  end
  return pool
end

-- countOf is how many of something show at strength: Count of them at full strength, fewer as it weakens, rounded at
-- random.
---@param count number
---@param strength number
---@return number
local function countOf(count, strength)
  return math.floor(count * strength + glitch.Random())
end

-- tear draws bands of a frame tearing across the body: as wide as a third of it to more than all of it, from up to a
-- fifth of it out on the inner side, Height tall, at a random height, their art slipped.
---@private
---@param L NextGlitchLayer
---@param T table
---@param strength number
function glitch:tear(L, T, strength)
  local n = countOf(T.Count or 0, strength)
  local body = L.frame
  local w, h = body:GetWidth(), body:GetHeight()
  for i, t in ipairs(texturesOf(L, L.tears, n, "OVERLAY")) do
    if i <= n then
      paint(t, { Texture = T.Texture, Color = T.Color or "White", BlendMode = T.BlendMode })
      local width = w * (0.35 + 0.9 * self.Random())
      local height = between(T.Height or { 2, 8 })
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", body, "TOPLEFT", pixel:Snap(t, w * (0.75 * self.Random() - 0.2)),
        -pixel:Snap(t, (h - height) * self.Random()))
      pixel:Size(t, width, height)
      local u = self.Random()
      t:SetTexCoord(u, u + 0.4 + 0.6 * self.Random(), 0, 1)
      t:SetAlpha((T.Alpha or 1) * (0.5 + 0.5 * self.Random()))
      t:Show()
    end
  end
end

-- block draws datamosh blocks: squares of Size, anywhere on the body, in one of their Colors.
---@private
---@param L NextGlitchLayer
---@param B table
---@param strength number
function glitch:block(L, B, strength)
  local n = countOf(B.Count or 0, strength)
  local body = L.frame
  local w, h = body:GetWidth(), body:GetHeight()
  local colors = B.Colors or { "White" }
  for i, t in ipairs(texturesOf(L, L.blocks, n, "ARTWORK")) do
    if i <= n then
      local color = colors[math.min(#colors, math.floor(self.Random() * #colors) + 1)]
      paint(t, { Texture = B.Texture, Color = color, BlendMode = B.BlendMode })
      local size = between(B.Size or { 16, 64 })
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", body, "TOPLEFT", pixel:Snap(t, (w - size) * self.Random()), -pixel:Snap(t, (h - size) * self.Random()))
      pixel:Size(t, size, size * (0.3 + 0.7 * self.Random()))
      local u, v = self.Random(), self.Random()
      t:SetTexCoord(u, u + 0.5, v, v + 0.5)
      t:SetAlpha((B.Alpha or 1) * (0.4 + 0.6 * self.Random()))
      t:Show()
    end
  end
end

-- static draws the noise over the body, its art jumping to a new place each moment, as strong as the moment.
---@private
---@param L NextGlitchLayer
---@param N table
---@param strength number
function glitch:static(L, N, strength)
  local t = L.noise
  paint(t, { Texture = N.Texture, Color = N.Color or "White", BlendMode = N.BlendMode })
  t:SetAllPoints(L.frame)
  local u, v = self.Random(), self.Random()
  local scale = 0.75 + 0.5 * self.Random()
  t:SetTexCoord(u, u + scale * L.frame:GetWidth() / 128, v, v + scale * L.frame:GetHeight() / 128)
  t:SetAlpha((N.Alpha or 0.2) * strength)
  t:Show()
end

-- corrupt swaps the letters of a text for Glyphs, each at chance, keeping spaces and the text's length (a letter, and a
-- glyph, is one UTF-8 character); a text with escape sequences stays as it is.
---@param text string
---@param glyphs string
---@param chance number
---@return string
function glitch:Corrupt(text, glyphs, chance)
  -- The client's escape sequences (a colour, a texture, a link) begin with "|": swapping their letters would show the
  -- raw codes, so such a title stays as it is.
  if text:find("|", 1, true) then
    return text
  end
  local swaps = {}
  for ch in glyphs:gmatch(CHARACTER) do
    swaps[#swaps + 1] = ch
  end
  local out = {}
  for ch in text:gmatch(CHARACTER) do
    if ch ~= " " and self.Random() < chance then
      ch = swaps[math.min(#swaps, math.floor(self.Random() * #swaps) + 1)]
    end
    out[#out + 1] = ch
  end
  return table.concat(out)
end

-- shove pushes a section's frame dx sideways at once, held until the next moment (a Translation of no time, then one
-- holding it, on the client's animations: they move what is drawn, not where the frame is laid out), or back.
---@private
---@param L NextGlitchLayer
---@param frame Frame
---@param dx number
function glitch:shove(L, frame, dx)
  local g = L.sections[frame]
  if dx == 0 then
    if g ~= nil then
      g:Stop()
    end
    return
  end
  if g == nil then
    g = frame:CreateAnimationGroup()
    local jump = g:CreateAnimation("Translation")
    jump:SetDuration(0.001)
    jump:SetOrder(1)
    local hold = g:CreateAnimation("Translation")
    hold:SetOffset(0, 0)
    hold:SetDuration(10)
    hold:SetOrder(2)
    g.jump = jump
    L.sections[frame] = g
  end
  g:Stop()
  g.jump:SetOffset(dx, 0)
  g:Play()
end

-- Roll draws one moment of a glitch at strength (0: none, 1: full): tears, blocks, static; the title's colour ghosts
-- split up to Ghosts either way and its letters corrupted (Corrupt: each at Chance times the strength; never a title the
-- panel may not read, a secret); and, with displace, a third of its sections shoved up to Sections sideways. It
-- returns how far the panel jumps sideways (up to Jitter, on whole pixels; with displace), and, with flicker, the alpha
-- it flickers to (lit, or dark at Flicker[1], seen more often as the strength falls).
---@param panel table
---@param strength number
---@param displace boolean
---@param flicker boolean
---@return number dx
---@return number alpha
function glitch:Roll(panel, strength, displace, flicker)
  local G = self:Spec()
  if G == nil then
    -- Its theme went while it glitched (another theme, Glitch Effects off): at rest from here on.
    self:Rest(panel)
    return 0, 1
  end
  local L = self:Layer(panel)
  L.frame:Show()
  L.beam:Hide()
  if G.Tears then
    self:tear(L, G.Tears, strength)
  end
  if G.Blocks then
    self:block(L, G.Blocks, strength)
  end
  if G.Noise then
    self:static(L, G.Noise, strength)
  end
  if G.Ghosts and panel.PlaceGhosts then
    local spread = {}
    for i = 1, #(panel.ghosts or {}) do
      spread[i] = either() * G.Ghosts * strength
    end
    panel:PlaceGhosts(spread)
  end
  local text = panel.titleText
  if G.Corrupt and text ~= nil and not (issecretvalue ~= nil and issecretvalue(text)) then
    panel:ShowTitle(self:Corrupt(text, G.Corrupt.Glyphs, (G.Corrupt.Chance or 0) * strength))
    L.corrupted = true
  end
  local dx = 0
  if displace then
    if G.Sections and panel.content ~= nil then
      for _, section in ipairs(panel.content.order or {}) do
        local frame = section.frame
        if self.Random() < 0.35 * strength then
          self:shove(L, frame, pixel:Snap(frame, either() * G.Sections * strength))
        else
          self:shove(L, frame, 0)
        end
      end
    end
    if G.Jitter then
      dx = pixel:Snap(panel.frame, either() * G.Jitter * strength)
    end
  end
  local alpha = 1
  if flicker and G.Flicker then
    alpha = self.Random() < 1 - 0.7 * strength and G.Flicker[2] or G.Flicker[1]
  end
  return dx, alpha
end

-- Beam draws the CRT's line over the body's middle: across of its width, down of its height (never thinner than Height),
-- at alpha of its own. The moments' parts hide while it shows.
---@param panel table
---@param across number
---@param down number
---@param alpha number
function glitch:Beam(panel, across, down, alpha)
  local G = self:Spec()
  if G == nil then
    self:Rest(panel)
    return
  end
  local L = self:Layer(panel)
  local B = G.Beam or {}
  self:quiet(L)
  if across <= 0 or alpha <= 0 then
    -- Nothing to see yet (waiting out a delay) or any more: no dot of it either.
    L.beam:Hide()
    L.frame:Hide()
    return
  end
  L.frame:Show()
  local beam = L.beam
  style:Paint(beam, { Color = B.Color or "White", BlendMode = B.BlendMode })
  local w, h = L.frame:GetWidth(), L.frame:GetHeight()
  local thin = pixel:Length(beam, B.Height or 2)
  beam:ClearAllPoints()
  beam:SetPoint("CENTER", L.frame, "CENTER", 0, 0)
  beam:SetSize(math.max(pixel:Unit(beam), w * math.max(0, math.min(1, across))), math.max(thin, h * math.max(0, math.min(1, down))))
  beam:SetAlpha((B.Alpha or 1) * alpha)
  beam:Show()
end

-- quiet hides what a moment drew on the layer.
---@private
---@param L NextGlitchLayer
function glitch:quiet(L)
  for _, t in ipairs(L.tears) do
    t:Hide()
  end
  for _, t in ipairs(L.blocks) do
    t:Hide()
  end
  L.noise:Hide()
end

-- Rest puts a panel back as it is without a glitch: its layer hidden, its sections where they belong, its title's ghosts
-- beside it and its letters as they are.
---@param panel table
function glitch:Rest(panel)
  local L = panel.glitch
  if L == nil then
    return
  end
  self:quiet(L)
  L.beam:Hide()
  L.frame:Hide()
  for frame in pairs(L.sections) do
    self:shove(L, frame, 0)
  end
  if panel.PlaceGhosts then
    panel:PlaceGhosts(nil)
  end
  if L.corrupted then
    L.corrupted = false
    panel:ShowTitle(panel.titleText)
  end
end

end

-- Owned complete source adaptation: next/shatter.lua (BetterBags MIT).
do
local style = modules.NextStyle
-- NextShatter breaks a Next panel's body into shards of ice and freezes it together from them (Panel.Shatter,
-- next-themes.md §22; the Frost theme; asked: "a cool blue and cold theme, icy in nature ... go crazy on the show and hide
-- animations"). The body is cut into triangles that tile it exactly (Mesh): a grid of cells about Shards.Size across,
-- its inner corners jittered, each cell cut along a diagonal. Each triangle is a texture whose four corners are moved
-- onto its three (SetVertexOffset, the fourth on the third), carrying the body's own fill where it lies on the body
-- (SetTexCoord's eight numbers), with a second over it carrying frost; the edges between them are the seams, Lines
-- that are its cracks. A run (Begin) is one panel's shards on the shatter layer, a frame over the screen above every
-- panel, so it shows over the panel's content and flies on once the panel has hidden. The panel drives it
-- (next/panel.lua): opening, it Assembles the shards, flying in from around the body and locking into place, the
-- seams flashing, the panel showing under them as they thaw away; closing, it Freezes (frost spreading over the panel,
-- then cracks running along the seams out from where it breaks) and Shatters (the panel gone, the shards flying apart
-- from there, turning as they fall and catching the light, fading). A theme without Panel.Shatter has none.
---@class NextShatter: AceModule
local shatter = addon:NewModule('NextShatter')

-- Where the shatter takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
shatter.Random = math.random

-- The keys of Panel.Shatter, of its Open's Storm and the storm's flakes and mist, and the corners a storm grows from, for
-- SonataNext:Check.
shatter.KEYS = { Shards = true, Frost = true, Seams = true, Open = true, Close = true }
shatter.STORM_KEYS = { From = true, Appear = true, Flakes = true, Mist = true }
shatter.FLAKE_KEYS = { Texture = true, Count = true, Size = true, Life = true, Speed = true, Swirl = true, Spin = true,
  Colors = true, Alpha = true, BlendMode = true }
shatter.MIST_KEYS = { Texture = true, Count = true, Size = true, Growth = true, Life = true, Speed = true, Color = true,
  Alpha = true, BlendMode = true }
shatter.CORNERS = { BOTTOMINNER = true, BOTTOMOUTER = true, TOPINNER = true, TOPOUTER = true }

-- Blizzard's vertex indices (Blizzard_FrameXMLBase/Constants.lua, every client).
local UL, LL, UR, LR = 1, 2, 3, 4

-- How far a vertex next to the focus may be jittered, at most, as a share of a cell: the focus sits up to half a cell
-- from its vertex's place on the grid, and its triangles must not fold over.
local NEAR_FOCUS_JITTER = 0.15

-- A frost texture's light, as a share of its alpha, when a shard faces the viewer square on: turning, it catches more.
local GLINT_LOW = 0.4

---@class (exact) NextShatterVertex
---@field x number Where it is on the screen, in UIParent's units (y up).
---@field y number
---@field u number Where it is across the body, 0 to 1 from its left.
---@field v number Where it is down the body, 0 to 1 from its top.

---@class (exact) NextShatterMesh
---@field verts NextShatterVertex[]
---@field tris integer[][] Each triangle's three vertices.
---@field edges table[] Every seam once ({ a, b, rank }), nearest the focus first: rank is how many seams from it.
---@field focus integer The vertex it breaks from.

---@class NextShatterShard
---@field a NextShatterVertex
---@field b NextShatterVertex
---@field c NextShatterVertex
---@field cx number Its middle.
---@field cy number
---@field art Texture The body's fill on it.
---@field frost Texture Frost on it.

---@class (exact) NextShatterRun
---@field spec table The theme's Panel.Shatter it began with.
---@field mesh NextShatterMesh
---@field shards NextShatterShard[]
---@field seams Line[] Each edge's seam, as mesh.edges orders them.
---@field elapsed number How long it has flown.
local runProto = {}
-- Owned prototype, deliberately no publisher registration.

function shatter:Init()
  for run in pairs(self.flying or {}) do
    run:Release()
  end
  self.flying = {}
  self.storms = self.storms or {}
  self.arts = self.arts or {}
  self.frosts = self.frosts or {}
  self.lines = self.lines or {}
  if self.layer ~= nil then
    self.layer.driver:SetScript("OnUpdate", nil)
  end
end

-- Spec returns the theme's Panel.Shatter, nil without one.
---@return table?
function shatter:Spec()
  return style.Theme.Panel.Shatter or nil
end

-- OpenLock is how long the theme's open takes until its shards have all formed (its seams flash then with Flash, its threads draw
-- in and its sections cascade from then): a storm's crossing and a shard's forming, else the stagger and a shard's
-- flight. OpenTime is the whole open: that and its Clear.
---@return number
function shatter:OpenLock()
  local O = self:Spec().Open
  if O.Storm then
    return O.Time + (O.Storm.Appear or 0)
  end
  return (O.Stagger or 0) + O.Time
end

---@return number
function shatter:OpenTime()
  return self:OpenLock() + (self:Spec().Open.Clear or 0)
end

-- Opens says whether the theme's panels freeze together from shards as they open instead of sliding in; Closes,
-- whether they shatter as they close.
---@return boolean
function shatter:Opens()
  local S = self:Spec()
  return S ~= nil and S.Open ~= nil
end

---@return boolean
function shatter:Closes()
  local S = self:Spec()
  return S ~= nil and S.Close ~= nil
end

-- Layer returns the shatter layer, made the first time: a frame over the whole screen, in the DIALOG strata (above the
-- panels, HIGH), taking no mouse, with the driver that flies shattered shards.
---@return Frame
function shatter:Layer()
  if self.layer == nil then
    local layer = CreateFrame("Frame", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:EnableMouse(false)
    layer.driver = CreateFrame("Frame", nil, layer)
    self.layer = layer
  end
  return self.layer
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * shatter.Random()
end

---@param x number
---@return number
local function clamp01(x)
  return math.max(0, math.min(1, x))
end

---@param e0 number
---@param e1 number
---@param x number
---@return number
local function smoothstep(e0, e1, x)
  local t = clamp01((x - e0) / (e1 - e0))
  return t * t * (3 - 2 * t)
end

-- Mesh cuts a rect (left and top, in UIParent's units, y up, its width and height) into triangles that tile it exactly:
-- a grid of cells about size across (at least one), its inner vertices moved up to jitter of a cell either way, those
-- on an edge only along it, its corners still; each cell cut in two along a diagonal, either one. With a focus inside
-- it (where it breaks), the inner vertex nearest it is moved onto it, its neighbours jittered less so nothing folds.
-- Every vertex knows where it lies across the rect (u, v); the seams are ordered by how many seams they are from the
-- focus vertex (the nearest the rect's middle without one).
---@param rect {left: number, top: number, width: number, height: number}
---@param size number
---@param jitter number
---@param focus? {x: number, y: number}
---@return NextShatterMesh
function shatter:Mesh(rect, size, jitter, focus)
  local cols = math.max(1, math.ceil(rect.width / size - 1e-9))
  local rows = math.max(1, math.ceil(rect.height / size - 1e-9))
  local cw, ch = rect.width / cols, rect.height / rows
  local function index(i, j)
    return j * (cols + 1) + i + 1
  end
  -- The lattice vertex nearest the focus, when it is an inner one.
  local fi, fj
  if focus ~= nil and cols > 1 and rows > 1 then
    fi = math.floor((focus.x - rect.left) / cw + 0.5)
    fj = math.floor((rect.top - focus.y) / ch + 0.5)
    if fi < 1 or fi > cols - 1 or fj < 1 or fj > rows - 1 then
      fi, fj = nil, nil
    end
  end
  local verts = {}
  for j = 0, rows do
    for i = 0, cols do
      local x, y = rect.left + i * cw, rect.top - j * ch
      local amount = jitter
      if fi ~= nil and math.abs(i - fi) <= 1 and math.abs(j - fj) <= 1 then
        amount = math.min(jitter, NEAR_FOCUS_JITTER)
      end
      local innerX, innerY = i > 0 and i < cols, j > 0 and j < rows
      if innerX then
        x = x + (2 * self.Random() - 1) * amount * cw
      end
      if innerY then
        y = y + (2 * self.Random() - 1) * amount * ch
      end
      if i == fi and j == fj then
        -- Within half a cell of its place on the grid, less a little, so its triangles keep their way round.
        local limitX, limitY = 0.45 * cw, 0.45 * ch
        local gx, gy = rect.left + i * cw, rect.top - j * ch
        x = gx + math.max(-limitX, math.min(limitX, focus.x - gx))
        y = gy + math.max(-limitY, math.min(limitY, focus.y - gy))
      end
      verts[index(i, j)] = { x = x, y = y, u = (x - rect.left) / rect.width, v = (rect.top - y) / rect.height }
    end
  end
  local tris = {}
  for j = 0, rows - 1 do
    for i = 0, cols - 1 do
      local tl, tr, bl, br = index(i, j), index(i + 1, j), index(i, j + 1), index(i + 1, j + 1)
      if self.Random() < 0.5 then
        table.insert(tris, { tl, bl, tr })
        table.insert(tris, { tr, bl, br })
      else
        table.insert(tris, { tl, bl, br })
        table.insert(tris, { tl, br, tr })
      end
    end
  end
  -- The focus vertex: the moved one, else the one nearest the focus (or the middle).
  local center = focus or { x = rect.left + rect.width / 2, y = rect.top - rect.height / 2 }
  local focusIndex = fi ~= nil and index(fi, fj) or nil
  if focusIndex == nil then
    local best
    for k, v in ipairs(verts) do
      local d = (v.x - center.x) ^ 2 + (v.y - center.y) ^ 2
      if best == nil or d < best then
        best, focusIndex = d, k
      end
    end
  end
  -- The seams: every triangle's edges once, with each vertex's neighbours.
  local edges, seen, neighbours = {}, {}, {}
  for _, tri in ipairs(tris) do
    for k = 1, 3 do
      local a, b = tri[k], tri[k % 3 + 1]
      local lo, hi = math.min(a, b), math.max(a, b)
      local key = lo * 100000 + hi
      if not seen[key] then
        seen[key] = true
        table.insert(edges, { lo, hi })
        neighbours[lo] = neighbours[lo] or {}
        neighbours[hi] = neighbours[hi] or {}
        table.insert(neighbours[lo], hi)
        table.insert(neighbours[hi], lo)
      end
    end
  end
  -- How many seams each vertex is from the focus (breadth first), an edge's rank its nearer end's.
  local hops, queue, head = { [focusIndex] = 0 }, { focusIndex }, 1
  while head <= #queue do
    local at = queue[head]
    head = head + 1
    for _, n in ipairs(neighbours[at] or {}) do
      if hops[n] == nil then
        hops[n] = hops[at] + 1
        table.insert(queue, n)
      end
    end
  end
  for _, e in ipairs(edges) do
    local a, b = verts[e[1]], verts[e[2]]
    e.rank = math.min(hops[e[1]], hops[e[2]])
    e.reach = ((a.x + b.x) / 2 - center.x) ^ 2 + ((a.y + b.y) / 2 - center.y) ^ 2
  end
  table.sort(edges, function(p, q)
    if p.rank ~= q.rank then
      return p.rank < q.rank
    end
    return p.reach < q.reach
  end)
  return { verts = verts, tris = tris, edges = edges, focus = focusIndex }
end

---@param pool table[]
---@param make fun(): table
---@return table
local function acquire(pool, make)
  local item = table.remove(pool)
  if item == nil then
    item = make()
  end
  return item
end

-- texture makes a shard's texture on the layer: drawn without the client's sharpening (texture-sharpening.md),
-- its rect a unit square at the layer's bottom left that its corners are moved off.
---@param layer Frame
---@param sublevel number
---@return Texture
local function texture(layer, sublevel)
  local t = layer:CreateTexture(nil, "ARTWORK", nil, sublevel)
  t:SetPoint("BOTTOMLEFT", layer, "BOTTOMLEFT", 0, 0)
  t:SetSize(1, 1)
  t:SetSnapToPixelGrid(false)
  t:SetTexelSnappingBias(0)
  return t
end

-- paint draws a pooled texture or seam in a spec, only when it last drew another (a theme changed): a full panel's run
-- takes about 240 textures and 300 seams from the pools, every open and close. Its alpha is set as it is drawn, its
-- texture coordinates after.
---@param t Texture|Line
---@param spec table
local function paint(t, spec)
  if t.shatterSpec ~= spec then
    style:Paint(t, spec)
    t.shatterSpec = spec
  end
end

-- place moves a shard texture's corners onto a triangle (its fourth corner on its third), each point { x, y } in the
-- layer's units: an offset is from where the corner is in the unit square, y up.
---@param t Texture
---@param a number[]
---@param b number[]
---@param c number[]
local function place(t, a, b, c)
  t:SetVertexOffset(UL, a[1], a[2] - 1)
  t:SetVertexOffset(LL, b[1], b[2])
  t:SetVertexOffset(UR, c[1] - 1, c[2] - 1)
  t:SetVertexOffset(LR, c[1] - 1, c[2])
end

-- Begin cuts a panel's body into shards on the shatter layer, unseen until the panel's open or close shows them: the
-- body where the panel's BodyRect puts it on the screen, the art over the fill's rect (FillRect: it can reach past the
-- body), the frost over the body. With a focus (where it breaks), the cracks run out from there; without, from the
-- middle.
---@param panel table
---@param focus? {x: number, y: number}
---@return NextShatterRun
function shatter:Begin(panel, focus)
  local S = self:Spec()
  local layer = self:Layer()
  local left, top, height, width = panel:BodyRect()
  local rect = { left = left, top = top, width = width, height = height }
  local fl, ft, fw, fh = panel:FillRect()
  if fl == nil then
    fl, ft, fw, fh = left, top, width, height
  end
  local mesh = self:Mesh(rect, S.Shards.Size, S.Shards.Jitter or 0, focus)
  ---@type NextShatterRun
  local run = setmetatable({ spec = S, mesh = mesh, shards = {}, seams = {}, elapsed = 0 }, { __index = runProto })
  run.center = { x = left + width / 2, y = top - height / 2 }
  run.focusPoint = focus or run.center
  local O, C = S.Open or {}, S.Close or {}
  local farthest = 0
  for _, tri in ipairs(mesh.tris) do
    local a, b, c = mesh.verts[tri[1]], mesh.verts[tri[2]], mesh.verts[tri[3]]
    local s = { a = a, b = b, c = c, cx = (a.x + b.x + c.x) / 3, cy = (a.y + b.y + c.y) / 3 }
    s.art = acquire(self.arts, function() return texture(layer, 0) end)
    s.frost = acquire(self.frosts, function() return texture(layer, 1) end)
    paint(s.art, S.Shards)
    s.art:SetTexCoord((a.x - fl) / fw, (ft - a.y) / fh, (b.x - fl) / fw, (ft - b.y) / fh, (c.x - fl) / fw,
      (ft - c.y) / fh, (c.x - fl) / fw, (ft - c.y) / fh)
    paint(s.frost, S.Frost)
    s.frost:SetTexCoord(a.u, a.v, b.u, b.v, c.u, c.v, c.u, c.v)
    -- Where it flies in from (opening): away from the middle, turned.
    local dx, dy = s.cx - run.center.x, s.cy - run.center.y
    local d = math.sqrt(dx * dx + dy * dy)
    s.fromMiddle = d
    farthest = math.max(farthest, d)
    local angle = (d > 0 and math.atan2(dy, dx) or 2 * math.pi * self.Random()) + (self.Random() - 0.5) * 0.8
    local spread = between(O.Spread or { 0, 0 })
    s.sx, s.sy = s.cx + math.cos(angle) * spread, s.cy + math.sin(angle) * spread
    s.turn = math.rad((2 * self.Random() - 1) * (O.Spin or 0))
    -- How it flies apart (closing): away from where it breaks, turning one way or the other.
    local fx, fy = s.cx - run.focusPoint.x, s.cy - run.focusPoint.y
    local fd = math.sqrt(fx * fx + fy * fy)
    local away = (fd > 0 and math.atan2(fy, fx) or 2 * math.pi * self.Random()) + (self.Random() - 0.5) * 0.5
    local speed = between(C.Speed or { 0, 0 })
    s.vx, s.vy = math.cos(away) * speed, math.sin(away) * speed + (C.Lift or 0)
    s.spin = math.rad((self.Random() < 0.5 and -1 or 1) * (0.4 + 0.6 * self.Random()) * (C.Spin or 0))
    s.art:SetAlpha(0)
    s.frost:SetAlpha(0)
    s.art:Show()
    s.frost:Show()
    place(s.art, { a.x, a.y }, { b.x, b.y }, { c.x, c.y })
    place(s.frost, { a.x, a.y }, { b.x, b.y }, { c.x, c.y })
    table.insert(run.shards, s)
  end
  -- Nearer the middle first: the ice forms from the middle out.
  for _, s in ipairs(run.shards) do
    s.delay = (O.Stagger or 0) * ((farthest > 0 and s.fromMiddle / farthest or 0) * 0.9 + 0.1 * self.Random())
  end
  if O.Storm then
    run:beginStorm(panel, rect)
  end
  for _, e in ipairs(mesh.edges) do
    local line = acquire(self.lines, function()
      local l = layer:CreateLine(nil, "OVERLAY")
      l:SetSnapToPixelGrid(false)
      l:SetTexelSnappingBias(0)
      return l
    end)
    paint(line, S.Seams)
    line:SetThickness(S.Seams.Thickness or 1)
    local a, b = mesh.verts[e[1]], mesh.verts[e[2]]
    line:SetStartPoint("BOTTOMLEFT", layer, a.x, a.y)
    line:SetEndPoint("BOTTOMLEFT", layer, b.x, b.y)
    line:Hide()
    table.insert(run.seams, line)
  end
  return run
end

-- draw puts a shard where it is now: its middle at (x, y), turned by angle (radians), at a scale of its size, each
-- texture at its alpha.
---@param s NextShatterShard
---@param x number
---@param y number
---@param angle number
---@param scale number
---@param artAlpha number
---@param frostAlpha number
local function draw(s, x, y, angle, scale, artAlpha, frostAlpha)
  local cos, sin = math.cos(angle) * scale, math.sin(angle) * scale
  local function at(v)
    local dx, dy = v.x - s.cx, v.y - s.cy
    return { x + dx * cos - dy * sin, y + dx * sin + dy * cos }
  end
  local a, b, c = at(s.a), at(s.b), at(s.c)
  place(s.art, a, b, c)
  place(s.frost, a, b, c)
  s.art:SetAlpha(artAlpha)
  s.frost:SetAlpha(frostAlpha)
end

-- glint is how much of the frost's light a shard turned by angle catches: least square on, most across a turn.
---@param angle number
---@return number
local function glint(angle)
  return GLINT_LOW + (1 - GLINT_LOW) * math.abs(math.sin(2 * angle))
end

---@param spec table
---@return number
local function alphaOf(spec)
  return spec.Alpha or 1
end

-- flash shows the seams fading over the open's Clear (f, 0 to 1) when the open says Flash; without, they never show as it
-- opens (asked, of the Frost theme: "these lines, don't need to show").
---@param f number
function runProto:flash(f)
  local S = self.spec
  for _, line in ipairs(self.seams) do
    if S.Open.Flash then
      line:SetAlpha(alphaOf(S.Seams) * (1 - f))
      line:Show()
    else
      line:Hide()
    end
  end
end

-- Assemble draws the open t seconds in, and returns the panel's alpha: out of a frost storm with Open.Storm (stormAt),
-- else each shard flies in from around the body over
-- Open.Time, starting up to Stagger later the farther from the middle it is (easing out, turning to rest, growing to
-- its size, catching the light as it turns), the panel unseen; once all have locked, over Clear, the seams flash and
-- fade (with Open.Flash), the frost thaws and the shards go as the panel shows under them.
---@param t number
---@return number alpha The panel's.
function runProto:Assemble(t)
  if self.storm ~= nil then
    return self:stormAt(t)
  end
  local S = self.spec
  local O = S.Open
  local artA, frostA = alphaOf(S.Shards), alphaOf(S.Frost)
  local lock = (O.Stagger or 0) + O.Time
  -- Locked at lock, whatever the float error in adding up its times.
  if t < lock - 1e-9 then
    for _, s in ipairs(self.shards) do
      local q = O.Time > 0 and clamp01((t - s.delay) / O.Time) or 1
      local e = 1 - (1 - q) ^ 3
      local angle = s.turn * (1 - e)
      local seen = math.min(1, q * 3)
      draw(s, s.sx + (s.cx - s.sx) * e, s.sy + (s.cy - s.sy) * e, angle, 0.5 + 0.5 * e, artA * seen,
        frostA * glint(angle) * seen)
    end
    for _, line in ipairs(self.seams) do
      line:Hide()
    end
    return 0
  end
  local f = (O.Clear or 0) > 0 and clamp01((t - lock) / O.Clear) or 1
  for _, s in ipairs(self.shards) do
    draw(s, s.cx, s.cy, 0, 1, artA * (1 - smoothstep(0.4, 1, f)), frostA * (1 - f))
  end
  self:flash(f)
  return smoothstep(0, 0.6, f)
end

-- Freeze draws the close's frost and cracks t seconds in, and returns the panel's alpha (it shows throughout): frost
-- spreads over the body over Close.Frost (the shards' frost, their art unseen), then cracks run along the seams out
-- from where it breaks over Close.Crack.
---@param t number
---@return number alpha The panel's.
function runProto:Freeze(t)
  local S = self.spec
  local C = S.Close
  local frostTime, crackTime = C.Frost or 0, C.Crack or 0
  local f = frostTime > 0 and clamp01(t / frostTime) or 1
  for _, s in ipairs(self.shards) do
    s.art:SetAlpha(0)
    s.frost:SetAlpha(alphaOf(S.Frost) * f)
  end
  -- Nothing cracks while the frost spreads: the cracks' share is nothing until it has.
  local g = crackTime > 0 and clamp01((t - frostTime) / crackTime) or (t > frostTime and 1 or 0)
  local shown = math.floor(g * #self.seams + 0.5)
  for i, line in ipairs(self.seams) do
    if i <= shown then
      line:SetAlpha(alphaOf(S.Seams))
      line:Show()
    else
      line:Hide()
    end
  end
  return 1
end

-- Shatter breaks the body apart: the shards shown whole (the panel goes as they do), the seams gone, and the run handed
-- to the layer's driver, which flies them apart from where it broke over Close.Time (thrown outward and up by Lift,
-- falling under Gravity, turning, shrinking, catching the light, fading), then gives everything back.
function runProto:Shatter()
  local S = self.spec
  for _, s in ipairs(self.shards) do
    draw(s, s.cx, s.cy, 0, 1, alphaOf(S.Shards), alphaOf(S.Frost))
  end
  for _, line in ipairs(self.seams) do
    line:Hide()
  end
  self.elapsed = 0
  shatter.flying[self] = true
  local driver = shatter:Layer().driver
  if driver:GetScript("OnUpdate") == nil then
    driver:SetScript("OnUpdate", function(_, elapsed)
      shatter:Step(elapsed)
    end)
  end
end

-- fly moves a shattered run elapsed seconds on; it gives everything back once Close.Time has passed.
---@param elapsed number
function runProto:fly(elapsed)
  local S = self.spec
  local C = S.Close
  self.elapsed = self.elapsed + elapsed
  local t = self.elapsed
  local p = (C.Time or 0) > 0 and t / C.Time or 1
  if p >= 1 then
    self:Release()
    return
  end
  local fade = 1 - smoothstep(0.3, 1, p)
  local g = C.Gravity or 0
  for _, s in ipairs(self.shards) do
    local angle = s.spin * t
    draw(s, s.cx + s.vx * t, s.cy + s.vy * t - 0.5 * g * t * t, angle, 1 - 0.35 * p, alphaOf(S.Shards) * fade,
      alphaOf(S.Frost) * glint(angle) * fade)
  end
end

-- Step flies every shattered run on, and stops the driver when none is left.
---@param elapsed number
function shatter:Step(elapsed)
  for run in pairs(self.flying) do
    run:fly(elapsed)
  end
  if next(self.flying) == nil then
    self:Layer().driver:SetScript("OnUpdate", nil)
  end
end

-- beginStorm readies the open's frost storm (Open.Storm): it grows out of the body's From corner (by the panel's sides:
-- inner is the side away from its screen edge), a quarter circle reaching the corner across as it ends its crossing, and
-- each shard forms as the storm reaches its middle.
---@param panel table
---@param rect {left: number, top: number, width: number, height: number}
function runProto:beginStorm(panel, rect)
  local W = self.spec.Open.Storm
  local from = W.From or "BOTTOMINNER"
  local innerLeft = panel.side ~= "LEFT"
  local inner = from:find("INNER", 1, true) ~= nil
  local left = inner == innerLeft
  local bottom = from:find("^BOTTOM") ~= nil
  local x = left and rect.left or rect.left + rect.width
  local y = bottom and rect.top - rect.height or rect.top
  local reach = math.sqrt(rect.width ^ 2 + rect.height ^ 2)
  self.storm = { particles = {}, flakes = 0, mist = 0, last = 0, x = x, y = y, ux = left and 1 or -1,
    uy = bottom and 1 or -1, reach = reach, rect = rect }
  for _, s in ipairs(self.shards) do
    s.arrive = math.sqrt((s.cx - x) ^ 2 + (s.cy - y) ^ 2) / reach * self.spec.Open.Time
  end
end

-- spawn sends a storm's particles of one kind (its flakes, or its mist) out at its front, as many as are due by now: Count
-- over the crossing. Each at a point of the front inside the body (a few tries; none if the front has left the body
-- there), heading out from the corner at Speed, its own size, life, turn and swirl.
---@param spec table
---@param mist boolean
---@param crossing number How far across it has grown, 0 to 1.
function runProto:spawn(spec, mist, crossing)
  local st = self.storm
  local key = mist and "mist" or "flakes"
  local due = math.floor((spec.Count or 0) * crossing)
  local rect = st.rect
  local layer = shatter:Layer()
  while st[key] < due do
    st[key] = st[key] + 1
    local radius = st.reach * crossing
    local x, y
    for _ = 1, 6 do
      local angle = math.pi / 2 * shatter.Random()
      local r = radius * (0.8 + 0.25 * shatter.Random())
      local px, py = st.x + st.ux * math.cos(angle) * r, st.y + st.uy * math.sin(angle) * r
      if px >= rect.left and px <= rect.left + rect.width and py <= rect.top and py >= rect.top - rect.height then
        x, y = px, py
        break
      end
    end
    if x ~= nil then
      local t = table.remove(shatter.storms) or texture(layer, 2)
      t:ClearAllPoints()
      local color = spec.Color
      if not mist then
        local colors = spec.Colors or { "White" }
        color = colors[math.min(#colors, math.floor(shatter.Random() * #colors) + 1)]
      end
      style:Paint(t, { Texture = spec.Texture, Color = color or "White", BlendMode = spec.BlendMode or "ADD" })
      t:SetRotation(0)
      t:SetAlpha(0)
      t:Show()
      local dx, dy = x - st.x, y - st.y
      local d = math.sqrt(dx * dx + dy * dy)
      local speed = between(spec.Speed or { 0, 0 })
      local p = { texture = t, mist = mist, x = x, y = y, age = 0, life = between(spec.Life or { 0.5, 0.5 }),
        size = between(spec.Size or { 8, 8 }), angle = 0,
        vx = (d > 0 and dx / d or st.ux) * speed, vy = (d > 0 and dy / d or st.uy) * speed,
        swirl = (shatter.Random() < 0.5 and -1 or 1) * (spec.Swirl or 0),
        spin = math.rad((2 * shatter.Random() - 1) * (spec.Spin or 0)),
        alpha = type(spec.Alpha) == "table" and between(spec.Alpha) or (spec.Alpha or 1), growth = spec.Growth or 1 }
      table.insert(st.particles, p)
    end
  end
end

-- stormAt draws the open's frost storm t seconds in, and returns the panel's alpha: its front grows across the body over
-- Open.Time, flakes curling and turning in it and mist rolling and growing with it; each shard forms where it lies over
-- Appear once the storm has reached it (from frost to its art, turning to rest); once all have formed, over Clear, the
-- seams flash and fade (with Open.Flash), the frost thaws and the shards go as the panel shows under them, and the storm blows away.
---@param t number
---@return number alpha The panel's.
function runProto:stormAt(t)
  local S = self.spec
  local O = S.Open
  local W = O.Storm
  local st = self.storm
  local dt = math.max(0, t - st.last)
  st.last = t
  local appear = W.Appear or 0
  local lock = O.Time + appear
  local locked = t >= lock - 1e-9
  local f = 0
  if locked then
    f = (O.Clear or 0) > 0 and clamp01((t - lock) / O.Clear) or 1
  end
  local crossing = O.Time > 0 and clamp01(t / O.Time) or 1
  -- Those already blowing move on; those born now are drawn where they are born, and move from the next frame.
  local blowing = #st.particles
  if W.Flakes then
    self:spawn(W.Flakes, false, crossing)
  end
  if W.Mist then
    self:spawn(W.Mist, true, crossing)
  end
  for i = #st.particles, 1, -1 do
    local p = st.particles[i]
    if i > blowing then
      p.born = true
    end
  end
  for i = #st.particles, 1, -1 do
    local p = st.particles[i]
    local step = p.born and 0 or dt
    p.born = false
    p.age = p.age + step
    if p.age >= p.life then
      p.texture:Hide()
      table.insert(shatter.storms, p.texture)
      table.remove(st.particles, i)
    else
      local turn = p.swirl * step
      local cos, sin = math.cos(turn), math.sin(turn)
      p.vx, p.vy = p.vx * cos - p.vy * sin, p.vx * sin + p.vy * cos
      p.x, p.y = p.x + p.vx * step, p.y + p.vy * step
      p.angle = p.angle + p.spin * step
      local age = p.age / p.life
      local size = p.size * (1 + (p.growth - 1) * age)
      local t2 = p.texture
      t2:SetPoint("CENTER", shatter:Layer(), "BOTTOMLEFT", p.x, p.y)
      t2:SetSize(size, size)
      t2:SetRotation(p.angle)
      t2:SetAlpha(p.alpha * math.min(1, age / 0.2) * (1 - age) * (1 - f))
    end
  end
  local artA, frostA = alphaOf(S.Shards), alphaOf(S.Frost)
  if not locked then
    for _, s in ipairs(self.shards) do
      local q
      if appear > 0 then
        q = clamp01((t - s.arrive) / appear)
      else
        q = t >= s.arrive and 1 or 0
      end
      local e = 1 - (1 - q) ^ 2
      local angle = s.turn * 0.25 * (1 - e)
      draw(s, s.cx, s.cy, angle, 0.8 + 0.2 * e, artA * e, frostA * math.min(1, q * 4) * (1 - 0.4 * e))
    end
    for _, line in ipairs(self.seams) do
      line:Hide()
    end
    return 0
  end
  for _, s in ipairs(self.shards) do
    draw(s, s.cx, s.cy, 0, 1, artA * (1 - smoothstep(0.4, 1, f)), frostA * (1 - f))
  end
  self:flash(f)
  return smoothstep(0, 0.6, f)
end

-- Release gives the run's textures and seams back, hidden, at once; a run released again does nothing.
function runProto:Release()
  shatter.flying[self] = nil
  if self.storm ~= nil then
    for _, p in ipairs(self.storm.particles) do
      p.texture:Hide()
      table.insert(shatter.storms, p.texture)
    end
    self.storm.particles = {}
  end
  for _, s in ipairs(self.shards) do
    s.art:Hide()
    s.frost:Hide()
    table.insert(shatter.arts, s.art)
    table.insert(shatter.frosts, s.frost)
  end
  for _, line in ipairs(self.seams) do
    line:Hide()
    table.insert(shatter.lines, line)
  end
  self.shards = {}
  self.seams = {}
end

end

-- Owned complete source adaptation: next/smoke.lua (BetterBags MIT).
do
local style = modules.NextStyle
-- NextSmoke brings a Next panel in out of smoke (Panel.Smoke, next-themes.md §23; the Halloween theme; asked: "the bags
-- should appear in a puff of smoke from bottom to top (get that smoke right! make it feel really good)", then, of a first
-- cartoon version: "can you make it more real-ish?"). A front rises up the body over Open.Rise, quick off the floor and
-- slowing near the top; rows of soft, wispy puffs (Puffs: translucent, each at an alpha and an angle of its own) are
-- born from it as it passes them, the bottom row bursting sideways along the floor. Each swells as it goes (from Start of
-- its size to Growth of it, quickly at first), rises faster and faster (Lift, Buoyancy: warm smoke), drifts out from the
-- body's middle (Spread) and swirls across that drift (Swirl), turns slowly (Spin), fades in quickly (FadeIn) and thins
-- slowly away over its Life; so the smoke clears from the bottom up, the first born first. The panel shows under it over
-- Open.Reveal and has shown once that ends; the smoke then lingers on its layer until it has cleared (Linger). Embers
-- (Sparks) rise through it. A run (Begin) is one panel's smoke on the smoke layer, a frame over the screen above every
-- panel; the panel drives it (next/panel.lua). A theme without Panel.Smoke has none.
---@class NextSmoke: AceModule
local smoke = addon:NewModule('NextSmoke')

-- Where the smoke takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
smoke.Random = math.random

-- The keys of Panel.Smoke, of its Puffs, its Sparks and its Open, for SonataNext:Check.
smoke.KEYS = { Puffs = true, Sparks = true, Open = true }
smoke.PUFF_KEYS = { Texture = true, Colors = true, Size = true, Alpha = true, BlendMode = true, Spin = true }
smoke.SPARK_KEYS = { Texture = true, Colors = true, Count = true, Size = true, Life = true, Rise = true, Spin = true,
  Alpha = true, BlendMode = true }
smoke.OPEN_KEYS = { Rise = true, Spacing = true, Jitter = true, Life = true, Start = true, Growth = true, FadeIn = true,
  Lift = true, Buoyancy = true, Spread = true, Burst = true, Swirl = true, Reveal = true }

---@class (exact) NextSmokePuff
---@field texture Texture
---@field x number Where it is born, on the layer (UIParent's units, y up).
---@field y number
---@field born number When, seconds into its run.
---@field life number How long it lives.
---@field size number
---@field vx number Units a second across: out from the middle.
---@field vy number Up, as it is born (Buoyancy adds to it).
---@field buoyancy number Units a second its rise gains each second.
---@field angle number Its turn as it is born, radians.
---@field spin number Radians a second.
---@field swirl number Where its swirl starts, radians.
---@field alpha number

---@class (exact) NextSmokeSpark
---@field texture Texture
---@field x number
---@field y number
---@field born number
---@field life number
---@field size number
---@field rise number Units a second up.
---@field spin number
---@field alpha number

---@class (exact) NextSmokeRun
---@field look table Its puffs' look (Panel.Smoke.Puffs).
---@field timing table Its puffs' timing (Panel.Smoke.Open).
---@field puffs NextSmokePuff[]
---@field sparks NextSmokeSpark[]
---@field reveal? number[] When the panel shows under it.
---@field clear number When its last puff or ember is gone.
---@field elapsed number How long it has lived, while it lingers.
local runProto = {}
-- Owned prototype, deliberately no publisher registration.

function smoke:Init()
  for run in pairs(self.living or {}) do
    run:Release()
  end
  self.living = {}
  self.pool = self.pool or {}
  self.sparkPool = self.sparkPool or {}
  if self.layer ~= nil then
    self.layer.driver:SetScript("OnUpdate", nil)
  end
end

-- Spec returns the theme's Panel.Smoke, nil without one.
---@return table?
function smoke:Spec()
  return style.Theme.Panel.Smoke or nil
end

-- Opens says whether the theme's panels come in out of smoke instead of sliding in.
---@return boolean
function smoke:Opens()
  local S = self:Spec()
  return S ~= nil and S.Open ~= nil
end

-- OpenLock is when the panel has shown fully under the smoke (its threads draw in and its sections cascade from then);
-- OpenTime is the panel's part of the open, until then (it says it has shown); ClearTime is when the smoke has cleared:
-- the last row is born as the front reaches the top and lives at most its Life, an ember its own.
---@return number
function smoke:OpenLock()
  local O = self:Spec().Open
  return O.Reveal and O.Reveal[2] or O.Rise
end

---@return number
function smoke:OpenTime()
  return self:OpenLock()
end

---@return number
function smoke:ClearTime()
  local S = self:Spec()
  local O = S.Open
  local life = O.Life and O.Life[2] or 0
  if S.Sparks and S.Sparks.Life then
    life = math.max(life, S.Sparks.Life[2])
  end
  return O.Rise + life
end

-- Layer returns the smoke layer, made the first time: a frame over the whole screen, in the DIALOG strata (above the
-- panels, HIGH), taking no mouse, with the driver that lets smoke linger.
---@return Frame
function smoke:Layer()
  if self.layer == nil then
    local layer = CreateFrame("Frame", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:SetFrameLevel(10)
    layer:EnableMouse(false)
    layer.driver = CreateFrame("Frame", nil, layer)
    self.layer = layer
  end
  return self.layer
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * smoke.Random()
end

---@param x number
---@return number
local function clamp01(x)
  return math.max(0, math.min(1, x))
end

---@param e0 number
---@param e1 number
---@param x number
---@return number
local function smoothstep(e0, e1, x)
  local t = clamp01((x - e0) / (e1 - e0))
  return t * t * (3 - 2 * t)
end

---@param list string[]?
---@return string
local function pick(list)
  local colors = list or { "White" }
  return colors[math.min(#colors, math.floor(smoke.Random() * #colors) + 1)]
end

-- texture takes a texture from a pool, or makes one on the layer: drawn without the client's sharpening
-- (texture-sharpening.md).
---@param pool Texture[]
---@param layer string
---@param sublevel number
---@return Texture
local function texture(pool, layer, sublevel)
  local t = table.remove(pool)
  if t == nil then
    t = smoke:Layer():CreateTexture(nil, layer, nil, sublevel)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer(layer, sublevel)
  t:ClearAllPoints()
  t:SetRotation(0)
  t:Hide()
  return t
end

-- grid lays puffs over a rect (left and top on the layer, y up; its width and height) in rows and columns about Spacing
-- apart, a column half a spacing outside each side, each moved up to Jitter of a spacing either way, each born as the
-- front reaches its row (born, by its height up the rect, 0 to 1). The bottom row drifts sideways Burst times as fast.
---@param run NextSmokeRun
---@param rect {left: number, top: number, width: number, height: number}
---@param scale number
---@param born fun(f: number): number
local function grid(run, rect, scale, born)
  local L, O = run.look, run.timing
  local spacing = O.Spacing * scale
  local cols = math.max(1, math.ceil(rect.width / spacing - 1e-9))
  local rows = math.max(1, math.ceil(rect.height / spacing - 1e-9))
  local sw, sh = rect.width / cols, rect.height / rows
  local bottom = rect.top - rect.height
  local middle = rect.left + rect.width / 2
  local jitter = O.Jitter or 0
  for k = 0, rows do
    local f = k / rows
    for i = 0, cols + 1 do
      local x = rect.left + (i - 0.5) * sw + (2 * smoke.Random() - 1) * jitter * sw
      local y = bottom + k * sh + (2 * smoke.Random() - 1) * jitter * sh
      local t = texture(smoke.pool, "ARTWORK", math.min(7, k - 8))
      style:Paint(t, { Texture = L.Texture, Color = pick(L.Colors), BlendMode = L.BlendMode or "BLEND" })
      local share = math.abs(x - middle) / (rect.width / 2)
      local side = x < middle and -1 or 1
      local burst = k == 0 and (O.Burst or 1) or 1
      local p = { texture = t, x = x, y = y, born = born(f), life = between(O.Life or { 0.6, 0.6 }),
        size = between(L.Size) * scale, vx = side * between(O.Spread or { 0, 0 }) * scale * share * burst,
        vy = between(O.Lift or { 0, 0 }) * scale, buoyancy = (O.Buoyancy or 0) * scale,
        angle = 2 * math.pi * smoke.Random(), spin = math.rad((2 * smoke.Random() - 1) * (L.Spin or 0)),
        swirl = 2 * math.pi * smoke.Random(),
        alpha = type(L.Alpha) == "table" and between(L.Alpha) or (L.Alpha or 1) }
      table.insert(run.puffs, p)
      run.clear = math.max(run.clear, p.born + p.life)
    end
  end
end

-- draw puts a puff where it is t seconds into its run, hidden until it is born and once it has lived its life: swollen
-- from Start of its size toward Growth of it (an ease out: quickly at first), risen and drifted, swirled across its
-- drift (Swirl: units either way, swings a second, growing in over the first two fifths of its life), turned, faded in
-- over FadeIn of its life and thinned away from three tenths of it on.
---@param p NextSmokePuff
---@param O table
---@param t number
local function draw(p, O, t)
  local tex = p.texture
  local age = t - p.born
  if age < 0 or age >= p.life then
    tex:Hide()
    return
  end
  local q = age / p.life
  local start, growth = O.Start or 1, O.Growth or 1
  local size = p.size * (start + (growth - start) * (1 - (1 - q) * (1 - q)))
  local fadeIn = O.FadeIn or 0
  local swirl = O.Swirl or { 0, 0 }
  local across = swirl[1] * math.sin(p.swirl + 2 * math.pi * (swirl[2] or 0) * age) * smoothstep(0, 0.4, q)
  tex:SetPoint("CENTER", smoke:Layer(), "BOTTOMLEFT", p.x + p.vx * age + across,
    p.y + p.vy * age + 0.5 * p.buoyancy * age * age)
  tex:SetSize(size, size)
  tex:SetRotation(p.angle + p.spin * age)
  tex:SetAlpha(p.alpha * (fadeIn > 0 and smoothstep(0, fadeIn, q) or 1) * (1 - smoothstep(0.3, 1, q)))
  tex:Show()
end

-- Begin readies a panel's smoke on the smoke layer, unseen until its open draws it: puffs over its body where its
-- BodyRect puts it on the screen (at its scale), each born as the front reaches its row, and the embers, each born
-- somewhere in the smoke below the front.
---@param panel table
---@return NextSmokeRun
function smoke:Begin(panel)
  local S = self:Spec()
  local O = S.Open
  local left, top, height, width, scale = panel:BodyRect()
  scale = scale or 1
  local rect = { left = left, top = top, width = width, height = height }
  ---@type NextSmokeRun
  local run = setmetatable({ look = S.Puffs, timing = O, puffs = {}, sparks = {}, reveal = O.Reveal, clear = 0,
    elapsed = 0 }, { __index = runProto })
  -- The front: 1 - (1 - u)^2 of the way up u of the way through its rise; a row f of the way up is reached then.
  grid(run, rect, scale, function(f)
    return O.Rise * (1 - math.sqrt(1 - math.min(1, f)))
  end)
  local P = S.Sparks
  for _ = 1, P and P.Count or 0 do
    local born = O.Rise * self.Random()
    local front = 1 - (1 - born / O.Rise) ^ 2
    local t = texture(self.sparkPool, "OVERLAY", 7)
    style:Paint(t, { Texture = P.Texture, Color = pick(P.Colors), BlendMode = P.BlendMode or "ADD" })
    local s = { texture = t, x = left + width * self.Random(), y = top - height + height * front * self.Random(),
      born = born, life = between(P.Life or { 0.5, 0.5 }), size = between(P.Size or { 6, 6 }) * scale,
      rise = between(P.Rise or { 0, 0 }) * scale, spin = math.rad((2 * self.Random() - 1) * (P.Spin or 0)),
      alpha = P.Alpha or 1 }
    table.insert(run.sparks, s)
    run.clear = math.max(run.clear, s.born + s.life)
  end
  return run
end

-- Open draws a panel's smoke t seconds into its open, and returns the panel's alpha: shown under the smoke over Reveal
-- (from nothing at its first to full at its second).
---@param t number
---@return number alpha The panel's.
function runProto:Open(t)
  for _, p in ipairs(self.puffs) do
    draw(p, self.timing, t)
  end
  for _, s in ipairs(self.sparks) do
    local age = t - s.born
    local tex = s.texture
    if age < 0 or age > s.life then
      tex:Hide()
    else
      local size = math.max(0.001, s.size * math.sin(math.pi * age / s.life))
      tex:SetPoint("CENTER", smoke:Layer(), "BOTTOMLEFT", s.x, s.y + s.rise * age)
      tex:SetSize(size, size)
      tex:SetRotation(s.spin * age)
      tex:SetAlpha(s.alpha)
      tex:Show()
    end
  end
  local R = self.reveal
  if R == nil then
    return 1
  end
  return smoothstep(R[1], R[2], t)
end

-- Linger lets the run live on by itself on the smoke layer's driver from t seconds into it (the panel has shown), until
-- its last puff and ember are gone.
---@param t number
function runProto:Linger(t)
  self.elapsed = t
  smoke.living[self] = true
  local driver = smoke:Layer().driver
  if driver:GetScript("OnUpdate") == nil then
    driver:SetScript("OnUpdate", function(_, elapsed)
      smoke:Step(elapsed)
    end)
  end
end

-- Step lives every lingering run on elapsed seconds, giving back those that have cleared, and stops the driver when none
-- is left.
---@param elapsed number
function smoke:Step(elapsed)
  for run in pairs(self.living) do
    run.elapsed = run.elapsed + elapsed
    if run.elapsed >= run.clear then
      run:Release()
    else
      run:Open(run.elapsed)
    end
  end
  if next(self.living) == nil then
    self:Layer().driver:SetScript("OnUpdate", nil)
  end
end

-- Release gives the run's textures back, hidden, at once; a run released again does nothing.
function runProto:Release()
  smoke.living[self] = nil
  for _, p in ipairs(self.puffs) do
    p.texture:Hide()
    table.insert(smoke.pool, p.texture)
  end
  for _, s in ipairs(self.sparks) do
    s.texture:Hide()
    table.insert(smoke.sparkPool, s.texture)
  end
  self.puffs = {}
  self.sparks = {}
end

end

-- Owned complete source adaptation: next/beam.lua (BetterBags MIT).
do
local style = modules.NextStyle
-- NextBeam beams a Next panel in and out as a starship's transporter does (Panel.Beam, next-themes.md §24; the Make It So
-- theme; asked: "the bags obviously need the star trek beam down, and beam up animation for appearing and closing ...
-- most important part is beam down/beam up"). A run is one panel's beam on the beam layer, a frame over the screen
-- above every panel; the panel drives it (next/panel.lua). It has three parts:
--   Sparkles: flecks of light laid over the body (Density of them to every 100 x 100 units of it, Spread past its
--     sides), each twinkling (Twinkle flashes a second, Sharpness making them brief), swelling as it flashes, drawn out
--     up and down (Stretch), drifting up or down (Drift) round the body, as the transporter's shimmer ripples.
--   Column: a column of light over the body and Spread past its sides, shimmering (Shimmer: how deep, how fast) and its
--     art flowing up (Scroll, of its height a second).
--   Glow: the body lit as it materializes or dematerializes.
-- It covers the body and Margin past it all round, and runs Ends past that above and below, where its column and its
-- sparkles fade out to nothing and its glow's art softens, so it has no hard top or bottom.
-- Each part grows in and out over an envelope of its own ({ in, full, out, gone } seconds): a beam down's (Open), the
-- panel shown under it over its Reveal; a beam up's (Close), the panel fading out of it over its Fade. The run lingers
-- on its own layer after the panel's part, until its last part has gone out (Linger). A theme without Panel.Beam has none.
---@class NextBeam: AceModule
local beam = addon:NewModule('NextBeam')

-- Where the beam takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
beam.Random = math.random

-- The keys of Panel.Beam, of its Sparkles, its Column, its Glow, its Open and its Close, for SonataNext:Check.
beam.KEYS = { Sparkles = true, Column = true, Glow = true, Open = true, Close = true, Margin = true, Ends = true }
beam.SPARKLE_KEYS = { Texture = true, Colors = true, Density = true, Size = true, Stretch = true, Alpha = true,
  BlendMode = true, Twinkle = true, Sharpness = true, Drift = true, Spread = true }
beam.COLUMN_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true, Spread = true, Shimmer = true,
  Scroll = true }
beam.GLOW_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true }
beam.OPEN_KEYS = { Reveal = true, Sparkles = true, Column = true, Glow = true }
beam.CLOSE_KEYS = { Fade = true, Sparkles = true, Column = true, Glow = true }
-- The parts with an envelope.
beam.ENVELOPES = { "Sparkles", "Column", "Glow" }
-- The masks that fade the column's ends (tools/textures/next_masks.py), one image for each: nothing at the end it is for,
-- all at the other. Two images, as the client ignores a mask's texture coordinates (so one could not be turned over).
beam.END_MASKS = {
  TOP = "Interface\\AddOns\\BetterBags\\textures\\next\\beam_end_top.png",
  BOTTOM = "Interface\\AddOns\\BetterBags\\textures\\next\\beam_end_bottom.png",
}

---@class (exact) NextBeamSparkle
---@field texture Texture
---@field x number Its middle, on the layer (UIParent's units, y up).
---@field y number Where it is as the run starts.
---@field drift number Units a second up (down, negative).
---@field size number
---@field twinkle number Flashes a second.
---@field phase number Where its twinkle starts, radians.
---@field alpha number

---@class (exact) NextBeamRun
---@field spec table The theme's Panel.Beam it began with.
---@field timing table Its phase's: Panel.Beam.Open or Close.
---@field phase string "Open" or "Close".
---@field sparkles NextBeamSparkle[]
---@field column? Texture
---@field glow? Texture
---@field masks MaskTexture[] The column's, fading its ends.
---@field bottom number The bottom of where it runs on the layer, its ends included.
---@field height number Of where it runs, its ends included.
---@field ends number How far it runs past what it covers, above and below, on the layer.
---@field clear number When its last part has gone out.
---@field elapsed number How long it has lived, while it lingers.
local runProto = {}
-- Owned prototype, deliberately no publisher registration.

function beam:Init()
  for run in pairs(self.living or {}) do
    run:Release()
  end
  self.living = {}
  self.pool = self.pool or {}
  self.maskPool = self.maskPool or {}
  if self.layer ~= nil then
    self.layer.driver:SetScript("OnUpdate", nil)
  end
end

-- Spec returns the theme's Panel.Beam, nil without one.
---@return table?
function beam:Spec()
  return style.Theme.Panel.Beam or nil
end

-- Opens says whether the theme's panels beam down instead of sliding in.
---@return boolean
function beam:Opens()
  local S = self:Spec()
  return S ~= nil and S.Open ~= nil
end

-- Closes says whether the theme's panels beam up instead of sliding out.
---@return boolean
function beam:Closes()
  local S = self:Spec()
  return S ~= nil and S.Close ~= nil
end

-- OpenLock is when the panel has materialized (its threads draw in and its sections cascade from then); OpenTime is the
-- panel's part of the beam down, until then (it says it has shown); CloseTime the panel's part of the beam up, until it
-- has gone; ClearTime when a phase's last part has gone out (the latest end of its envelopes; none without one).
---@return number
function beam:OpenLock()
  return self:Spec().Open.Reveal[2]
end

---@return number
function beam:OpenTime()
  return self:OpenLock()
end

---@return number
function beam:CloseTime()
  return self:Spec().Close.Fade[2]
end

---@param phase string "Open" or "Close".
---@return number
function beam:ClearTime(phase)
  local O = self:Spec()[phase]
  local clear = 0
  for _, part in ipairs(self.ENVELOPES) do
    if O[part] ~= nil then
      clear = math.max(clear, O[part][4])
    end
  end
  return clear
end

-- Layer returns the beam layer, made the first time: a frame over the whole screen, in the DIALOG strata (above the
-- panels, HIGH), taking no mouse, with the driver that lets a beam linger.
---@return Frame
function beam:Layer()
  if self.layer == nil then
    local layer = CreateFrame("Frame", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:SetFrameLevel(15)
    layer:EnableMouse(false)
    layer.driver = CreateFrame("Frame", nil, layer)
    self.layer = layer
  end
  return self.layer
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * beam.Random()
end

---@param e0 number
---@param e1 number
---@param x number
---@return number
local function smoothstep(e0, e1, x)
  local t = math.max(0, math.min(1, (x - e0) / (e1 - e0)))
  return t * t * (3 - 2 * t)
end

-- envelope is how strong a part is t seconds in: in over its first two numbers, out over its last two.
---@param e number[]
---@param t number
---@return number
local function envelope(e, t)
  return smoothstep(e[1], e[2], t) * (1 - smoothstep(e[3], e[4], t))
end

---@param list string[]?
---@return string
local function pick(list)
  local colors = list or { "White" }
  return colors[math.min(#colors, math.floor(beam.Random() * #colors) + 1)]
end

-- texture takes a texture from the pool, or makes one on the layer: drawn without the client's sharpening
-- (texture-sharpening.md).
---@param layer string
---@param sublevel number
---@return Texture
local function texture(layer, sublevel)
  local t = table.remove(beam.pool)
  if t == nil then
    t = beam:Layer():CreateTexture(nil, layer, nil, sublevel)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer(layer, sublevel)
  t:ClearAllPoints()
  t:Hide()
  return t
end

-- over hangs a texture from the layer by its top left at a rect's (y up) and sizes it to the rect.
---@param t Texture
---@param left number
---@param top number
---@param width number
---@param height number
local function over(t, left, top, width, height)
  t:SetPoint("TOPLEFT", beam:Layer(), "BOTTOMLEFT", left, top)
  t:SetSize(width, height)
end

-- endMask takes a mask from the pool, or makes one on the layer, drawn with an end's art ("TOP" or "BOTTOM").
---@param edge string
---@return MaskTexture
local function endMask(edge)
  local m = table.remove(beam.maskPool)
  if m == nil then
    m = beam:Layer():CreateMaskTexture()
  end
  m:SetTexture(beam.END_MASKS[edge], "CLAMPTOWHITE", "CLAMPTOWHITE")
  m:ClearAllPoints()
  m:Show()
  return m
end

-- Reach is the rect a panel's beam covers, on the screen: its body where its BodyRect puts it and Margin past it evenly
-- all round, at its scale (asked: "make sure it covers the window + it's decoration fully", then "too far to the left
-- (leave tabs out) and not enough on the right": its tabs, sticking out of its inner side, are left out). Its left and
-- top, its height and width, its scale.
---@param panel table
---@return number left, number top, number height, number width, number scale
function beam:Reach(panel)
  local left, top, height, width, scale = panel:BodyRect()
  scale = scale or 1
  local margin = (self:Spec().Margin or 0) * scale
  return left - margin, top + margin, height + 2 * margin, width + 2 * margin, scale
end

-- Begin readies a panel's beam on the beam layer, unseen until it draws: its phase ("Open", a beam down; "Close", a
-- beam up), its sparkles over what it covers (Reach) and its ends, its column and glow. Asked of the ends: "the top and
-- bottom beam are cut off extremely clean on the horizontal plane, almost like it's clipped at the top and bottom".
---@param panel table
---@param phase string
---@return NextBeamRun
function beam:Begin(panel, phase)
  local S = self:Spec()
  local left, top, height, width, scale = self:Reach(panel)
  local ends = (S.Ends or 0) * scale
  top, height = top + ends, height + 2 * ends
  ---@type NextBeamRun
  local run = setmetatable({ spec = S, timing = S[phase], phase = phase, sparkles = {}, masks = {},
    bottom = top - height, height = height, ends = ends, clear = self:ClearTime(phase), elapsed = 0 },
    { __index = runProto })
  local C = S.Column
  if C ~= nil then
    local t = texture("ARTWORK", 0)
    style:Paint(t, { Texture = C.Texture, Color = C.Color or "White", BlendMode = C.BlendMode or "ADD" })
    -- Loaded repeating down its length, so its coordinates scroll its art round (not tiled by the client).
    t:SetTexture(style:TexturePath(C.Texture), nil, "REPEAT", "TRILINEAR")
    local spread = (C.Spread or 0) * scale
    over(t, left - spread, top, width + 2 * spread, height)
    run.column = t
    -- Its ends fade to nothing: a mask over each, the art's own coordinates left to scroll.
    if ends > 0 then
      for _, edge in ipairs({ "TOP", "BOTTOM" }) do
        local m = endMask(edge)
        m:SetPoint(edge .. "LEFT", t, edge .. "LEFT", 0, 0)
        m:SetPoint(edge .. "RIGHT", t, edge .. "RIGHT", 0, 0)
        m:SetHeight(ends)
        t:AddMaskTexture(m)
        table.insert(run.masks, m)
      end
    end
  end
  local G = S.Glow
  if G ~= nil then
    local t = texture("ARTWORK", 1)
    style:Paint(t, { Texture = G.Texture, Color = G.Color or "White", BlendMode = G.BlendMode or "ADD" })
    over(t, left, top, width, height)
    run.glow = t
  end
  local P = S.Sparkles
  local count = math.max(1, math.floor(P.Density * (width / scale) * (height / scale) / 10000 + 0.5))
  local spread = (P.Spread or 0) * scale
  for _ = 1, count do
    local t = texture("OVERLAY", 0)
    style:Paint(t, { Texture = P.Texture, Color = pick(P.Colors), BlendMode = P.BlendMode or "ADD" })
    local drift = between(P.Drift or { 0, 0 }) * scale
    if self.Random() < 0.5 then
      drift = -drift
    end
    table.insert(run.sparkles, { texture = t, x = left - spread + (width + 2 * spread) * self.Random(),
      y = top - height * self.Random(), drift = drift, size = between(P.Size) * scale,
      twinkle = between(P.Twinkle or { 4, 4 }), phase = 2 * math.pi * self.Random(),
      alpha = type(P.Alpha) == "table" and between(P.Alpha) or (P.Alpha or 1) })
  end
  return run
end

-- Draw draws the beam t seconds into its phase, and returns the panel's alpha: shown over its Reveal as it beams down
-- (from nothing at its first to full at its second), faded over its Fade as it beams up.
---@param t number
---@return number alpha The panel's.
function runProto:Draw(t)
  local S, O = self.spec, self.timing
  local P = S.Sparkles
  local stretch, sharpness = P.Stretch or 1, P.Sharpness or 1
  local env = O.Sparkles and envelope(O.Sparkles, t) or 0
  local bottom, top, ends = self.bottom, self.bottom + self.height, self.ends
  for _, s in ipairs(self.sparkles) do
    local tex = s.texture
    local tw = ((1 + math.sin(2 * math.pi * s.twinkle * t + s.phase)) / 2) ^ sharpness
    if env <= 0 then
      tex:Hide()
    else
      local size = s.size * (0.5 + 0.5 * tw)
      local y = bottom + (s.y - bottom + s.drift * t) % self.height
      -- Fading out over its ends, as the column does.
      local fade = ends > 0 and smoothstep(bottom, bottom + ends, y) * (1 - smoothstep(top - ends, top, y)) or 1
      tex:SetPoint("CENTER", beam:Layer(), "BOTTOMLEFT", s.x, y)
      tex:SetSize(size, size * stretch)
      tex:SetAlpha(env * tw * s.alpha * fade)
      tex:Show()
    end
  end
  local C = S.Column
  if self.column ~= nil then
    local strength = O.Column and envelope(O.Column, t) or 0
    if strength <= 0 then
      self.column:Hide()
    else
      local shimmer = C.Shimmer or { 0, 0 }
      local depth = shimmer[1]
      local a = strength * (C.Alpha or 1) * (1 - depth + depth * (0.5 + 0.5 * math.sin(2 * math.pi * shimmer[2] * t)))
      local v = ((C.Scroll or 0) * t) % 1
      self.column:SetTexCoord(0, 1, v, v + 1)
      self.column:SetAlpha(a)
      self.column:Show()
    end
  end
  if self.glow ~= nil then
    local strength = O.Glow and envelope(O.Glow, t) or 0
    if strength <= 0 then
      self.glow:Hide()
    else
      self.glow:SetAlpha(strength * (S.Glow.Alpha or 1))
      self.glow:Show()
    end
  end
  if self.phase == "Open" then
    return smoothstep(O.Reveal[1], O.Reveal[2], t)
  end
  return 1 - smoothstep(O.Fade[1], O.Fade[2], t)
end

-- Linger lets the run live on by itself on the beam layer's driver from t seconds into it (the panel's part is done),
-- until its last part has gone out.
---@param t number
function runProto:Linger(t)
  self.elapsed = t
  beam.living[self] = true
  local driver = beam:Layer().driver
  if driver:GetScript("OnUpdate") == nil then
    driver:SetScript("OnUpdate", function(_, elapsed)
      beam:Step(elapsed)
    end)
  end
end

-- Step lives every lingering run on elapsed seconds, giving back those that have gone out, and stops the driver when
-- none is left.
---@param elapsed number
function beam:Step(elapsed)
  for run in pairs(self.living) do
    run.elapsed = run.elapsed + elapsed
    if run.elapsed >= run.clear then
      run:Release()
    else
      run:Draw(run.elapsed)
    end
  end
  if next(self.living) == nil then
    self:Layer().driver:SetScript("OnUpdate", nil)
  end
end

-- Release gives the run's textures and masks back, hidden, at once (the masks off its column first, so a texture used
-- again is not cut); a run released again does nothing.
function runProto:Release()
  beam.living[self] = nil
  for _, m in ipairs(self.masks) do
    self.column:RemoveMaskTexture(m)
    m:Hide()
    table.insert(beam.maskPool, m)
  end
  self.masks = {}
  for _, s in ipairs(self.sparkles) do
    s.texture:Hide()
    table.insert(beam.pool, s.texture)
  end
  self.sparkles = {}
  for _, key in ipairs({ "column", "glow" }) do
    local t = self[key]
    if t ~= nil then
      t:Hide()
      table.insert(beam.pool, t)
      self[key] = nil
    end
  end
end

end

-- Owned complete source adaptation: next/paper.lua (BetterBags MIT).
do
local style = modules.NextStyle
local shatter=modules.NextShatter
local stopMotion={Spec=function()return style.StopMotion end,Frame=function(_,t,fps)return math.floor(t*fps+1e-6)end,Noise=function(_,frame,key)return 2*((math.sin(frame*12.9898+key*78.233+1.7)*43758.5453)%1)-1 end}
-- NextPaper makes a Next panel a sheet of paper (Panel.Paper, next-themes.md §25; the Papercraft theme; asked: "the open
-- animation should be the bags 'unfolding' in two parts (1/4th square, unfold into half, unfold into full), and the close
-- animation should it being crumbled up like a paper ball and being tossed up slightly, then falling off the screen").
-- The client cannot draw a frame's content into a texture, so a run draws the sheet itself on the paper layer, a frame
-- over the screen above every panel, carrying the body's own art; the panel drives it (next/panel.lua).
--
-- Opening, the sheet is a lattice of cells whose corners a fold moves (SetVertexOffset, as the shatter's shards). A sheet
-- folded in four has two hinges, and a real one's layers show as a real one's would: folded, the outside of one quarter
-- shows; the first fold's flap swings across its hinge, and the half it leaves shows the paper's back; then the second
-- fold's flap swings down, its back to the viewer until it passes upright, and the front of the sheet shows under it
-- and on it. Each flap is strips turning about its hinge, bent by Curl and nearer the viewer by Depth, shaded as it
-- turns from the light. The panel shows once the sheet lies flat; the sheet then goes, a pose at a time, over it (Reveal).
--
-- Closing, the panel trembles a moment (Grab), then it is gone and the sheet takes its place, the panel's items printed
-- on it: triangles of the shatter's mesh, each corner going from where it lies to a place on a lumpy ball (Warp), its
-- edges first, facets shaded as they turn, wrinkling on the way. The ball is tossed up a little, tumbling, and falls off
-- the screen on the layer's driver.
--
-- Both are drawn a pose at a time (Open's and Close's lists, Rate a second). Under a theme's stop motion
-- (NextStopMotion) a pose is held for its whole frame and placed imperfectly: the sheet moved and turned, each corner of
-- it its own way, its angle off its pose (Wobble); without one it runs between its poses every frame, exactly.
---@class NextPaper: AceModule
local paper = addon:NewModule('NextPaper')

-- Where the paper takes its randomness (a source of numbers in [0, 1)): replaced by the specs.
paper.Random = math.random

-- The keys of Panel.Paper and its parts, the corners a sheet unfolds from, for SonataNext:Check.
paper.KEYS = { Front = true, Back = true, Edge = true, Shadow = true, Rate = true, Wobble = true, Open = true,
  Close = true }
paper.EDGE_KEYS = { Texture = true, Width = true, Inside = true, Tile = true, Color = true, Alpha = true }
paper.SHADOW_KEYS = { Texture = true, Color = true, Alpha = true, Spread = true, X = true, Y = true }
paper.WOBBLE_KEYS = { Move = true, Turn = true, Vertex = true, Pose = true }
paper.OPEN_KEYS = { From = true, Cells = true, Curl = true, Depth = true, Lit = true, Reveal = true, Quarter = true,
  Half = true, Full = true, Note = true }
paper.NOTE_KEYS = { Texture = true, Color = true, Alpha = true, Width = true, Height = true, X = true, Y = true,
  Frames = true }
paper.CLOSE_KEYS = { Grab = true, Tremble = true, Cell = true, Jitter = true, Ball = true, Lump = true, Wrinkle = true,
  Wrap = true, Lag = true, Lit = true, Twist = true, Facet = true, Jag = true, Poses = true, Toss = true, Mount = true,
  Crop = true }
paper.TOSS_KEYS = { Up = true, Gravity = true, Drift = true, Tumble = true, Life = true }
paper.CORNERS = { BOTTOMINNER = true, BOTTOMOUTER = true, TOPINNER = true, TOPOUTER = true }

-- Blizzard's vertex indices (Blizzard_FrameXMLBase/Constants.lua, every client).
local UL, LL, UR, LR = 1, 2, 3, 4

-- How much of a flap's angle Curl bends across its length, at most, in degrees: its far end lags behind its hinge.
local CURL = 60
-- Where a crumpled ball's light comes from: up and to the left of the viewer. A sheet lying flat faces it by its z, so
-- that is what full light is.
local LIGHT_X, LIGHT_Y, LIGHT_Z = -0.37, 0.52, 0.77
-- What is printed on the sheet shows until the sheet has drawn in on itself (PRINT_FROM), then only on the ball's near
-- side: how far toward the viewer, as a share of the ball, rising from PRINT_BEHIND to past the ball by PRINT_TO. Printed
-- items on a finished ball read as a beach ball's stripes.
local PRINT_FROM, PRINT_TO = 0.55, 0.97
local PRINT_BEHIND, PRINT_AHEAD = -0.5, 1.1
-- How much of a Jag stays on the finished ball, against half way in.
local JAG_REST = 0.3
-- How far below the screen a ball goes before it is given back, as a share of the ball: a lump may reach past it.
local OFF_SCREEN = 1.4
local SQRT2 = math.sqrt(2)

---@class (exact) NextPaperCorner
---@field x number Where it is on the layer (UIParent's units, y up).
---@field y number
---@field u number Where it is on its art.
---@field v number

---@class NextPaperRun
---@field spec table The theme's Panel.Paper it began with.
---@field phase string "Open" or "Close".
---@field stepped boolean Drawn as stop motion: a theme's Motion.StopMotion when it began.
---@field seed number Its own noise.
---@field frame? integer The frame it holds.
---@field elapsed number How long it has lived on its own.
---@field cells table[] An unfolding sheet's cells.
---@field tris table[] A crumpling sheet's triangles.
---@field edges table[] The torn edge along each side of it.
---@field notes table[] What is drawn on the outside of the folded sheet.
---@field decals table[] What is printed on a crumpling sheet.
local runProto = {}
-- Owned prototype, deliberately no publisher registration.

function paper:Init()
  for run in pairs(self.living or {}) do
    run:Release()
  end
  self.living = {}
  self.pool = self.pool or {}
  if self.layer ~= nil then
    self.layer.driver:SetScript("OnUpdate", nil)
  end
end

-- Spec returns the theme's Panel.Paper, nil without one.
---@return table?
function paper:Spec()
  return style.Theme.Panel.Paper or nil
end

-- Opens says whether the theme's panels unfold instead of sliding in.
---@return boolean
function paper:Opens()
  local S = self:Spec()
  return S ~= nil and S.Open ~= nil
end

-- Closes says whether the theme's panels crumple instead of sliding out.
---@return boolean
function paper:Closes()
  local S = self:Spec()
  return S ~= nil and S.Close ~= nil
end

-- OpenLock is when the sheet lies flat and the panel shows (its sections cascade from then, and it says it has shown);
-- OpenTime is the panel's part of the open, until then.
---@return number
function paper:OpenLock()
  local S = self:Spec()
  local O = S.Open
  return (#(O.Quarter or {}) + #O.Half + #O.Full) / S.Rate
end

---@return number
function paper:OpenTime()
  return self:OpenLock()
end

-- GrabTime is how long the panel trembles before the sheet takes its place.
---@return number
function paper:GrabTime()
  local S = self:Spec()
  return (S.Close.Grab or 0) / S.Rate
end

-- Layer returns the paper layer, made the first time: a frame over the whole screen, in the DIALOG strata (above the
-- panels, HIGH), taking no mouse, with the driver that carries a sheet on once the panel's part is done.
---@return Frame
function paper:Layer()
  if self.layer == nil then
    local layer = CreateFrame("Frame", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:SetFrameLevel(20)
    layer:EnableMouse(false)
    layer.driver = CreateFrame("Frame", nil, layer)
    self.layer = layer
  end
  return self.layer
end

---@param x number
---@return number
local function clamp01(x)
  return math.max(0, math.min(1, x))
end

---@param range number[]
---@return number
local function between(range)
  return range[1] + (range[2] - range[1]) * paper.Random()
end

-- take gets a texture from the pool, or makes one: a unit square at the layer's bottom left that its corners are moved
-- off, drawn without the client's sharpening (texture-sharpening.md), hidden until it is drawn.
---@param drawLayer string
---@param sublevel number
---@return Texture
local function take(drawLayer, sublevel)
  local t = table.remove(paper.pool)
  if t == nil then
    local layer = paper:Layer()
    t = layer:CreateTexture(nil, "ARTWORK")
    t:SetPoint("BOTTOMLEFT", layer, "BOTTOMLEFT", 0, 0)
    t:SetSize(1, 1)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer(drawLayer, sublevel)
  t.paperArt = nil
  t:Hide()
  return t
end

-- art draws a texture's picture when it last drew another: a pooled texture turning from a sheet's back to its front
-- every few frames need not load it again. wrap repeats it along its width (a torn edge).
---@param t Texture
---@param file string|number
---@param wrap? boolean
---@param blend? string
local function art(t, file, wrap, blend)
  if t.paperArt ~= file then
    t:SetTexture(file, wrap and "REPEAT" or nil, nil)
    t:SetBlendMode(blend or "BLEND")
    t.paperArt = file
  end
end

-- quad moves a texture's corners, each { x, y, u, v } (upper left, lower left, upper right, lower right). A sheet that
-- has flipped over would turn them the other way round, which the client may not draw: left and right swap, each corner
-- taking its place on the art along, so the art still lies where it lay.
---@param t Texture
---@param a NextPaperCorner
---@param b NextPaperCorner
---@param c NextPaperCorner
---@param d NextPaperCorner
local function quad(t, a, b, c, d)
  if (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) < 0 then
    a, b, c, d = c, d, a, b
  end
  t:SetVertexOffset(UL, a.x, a.y - 1)
  t:SetVertexOffset(LL, b.x, b.y)
  t:SetVertexOffset(UR, c.x - 1, c.y - 1)
  t:SetVertexOffset(LR, d.x - 1, d.y)
  t:SetTexCoord(a.u, a.v, b.u, b.v, c.u, c.v, d.u, d.v)
end

-- tri moves a texture's corners onto a triangle, its fourth on its third, the right way round.
---@param t Texture
---@param a NextPaperCorner
---@param b NextPaperCorner
---@param c NextPaperCorner
local function tri(t, a, b, c)
  if (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) < 0 then
    b, c = c, b
  end
  t:SetVertexOffset(UL, a.x, a.y - 1)
  t:SetVertexOffset(LL, b.x, b.y)
  t:SetVertexOffset(UR, c.x - 1, c.y - 1)
  t:SetVertexOffset(LR, c.x - 1, c.y)
  t:SetTexCoord(a.u, a.v, b.u, b.v, c.u, c.v, c.u, c.v)
end

-- rgb reads a part's color now, so a theme going under a sheet in flight is no error.
---@param spec table
---@return number[]
local function rgba(spec)
  return { style:RGBA(spec.Color or "White", spec.Alpha) }
end

---@param spec table
---@return string
local function path(spec)
  return style:TexturePath(spec.Texture)
end

-- Begin lays a panel's sheet on the paper layer, unseen until it is drawn: its phase, "Open" to unfold, "Close" to crumple.
---@param panel table
---@param phase string
---@return NextPaperRun
function paper:Begin(panel, phase)
  local S = self:Spec()
  local left, top, height, width, scale = panel:BodyRect()
  scale = scale or 1
  local fl, ft, fw, fh = panel:FillRect()
  if fl == nil then
    fl, ft, fw, fh = left, top, width, height
  end
  ---@type NextPaperRun
  local run = setmetatable({
    spec = S, phase = phase, stepped = stopMotion:Spec() ~= nil, seed = self.Random() * 1000, elapsed = 0,
    cells = {}, tris = {}, edges = {}, notes = {}, decals = {},
    left = left, top = top, w = width, h = height, scale = scale,
    fl = fl, ft = ft, fw = fw, fh = fh,
    front = path(S.Front), back = path(S.Back), frontColor = rgba(S.Front), backColor = rgba(S.Back),
    wobble = S.Wobble or {},
    edgeFile = S.Edge and path(S.Edge) or nil, edgeColor = S.Edge and rgba(S.Edge) or nil,
    innerRight = panel.side ~= "LEFT",
  }, { __index = runProto })
  if S.Shadow then
    run.shadow = take("BACKGROUND", 0)
    art(run.shadow, path(S.Shadow), false)
    run.shadowColor = rgba(S.Shadow)
  end
  if phase == "Open" then
    run:beginFold()
  else
    run:beginCrumple(panel)
  end
  return run
end

-- Noise is the run's own noise for a frame and a key.
---@private
---@param frame number
---@param key number
---@return number
function runProto:noise(frame, key)
  return stopMotion:Noise(frame, key + self.seed)
end

-- beginFold lays out an unfolding sheet: Cells a half of it each way. a runs across it from its From corner and b down
-- or up it from there; each corner of the lattice knows where it lies on the front's art (the panel's fill) and on the back's.
---@private
function runProto:beginFold()
  local S = self.spec
  local O = S.Open
  local n = O.Cells or 4
  self.halves = n
  local from = O.From or "TOPOUTER"
  -- The panel's inner side is away from its screen edge: on the left of a panel belonging to the right of the screen.
  local inner = from:find("INNER", 1, true) ~= nil
  local atLeft = inner == self.innerRight
  local atBottom = from:find("^BOTTOM") ~= nil
  self.x0 = atLeft and self.left or self.left + self.w
  self.y0 = atBottom and self.top - self.h or self.top
  self.dirA = atLeft and 1 or -1
  self.dirB = atBottom and 1 or -1
  self.corners = {}
  for i = 0, 2 * n do
    local a = i * self.w / (2 * n)
    self.corners[i] = {}
    for j = 0, 2 * n do
      local b = j * self.h / (2 * n)
      local x, y = self.x0 + self.dirA * a, self.y0 + self.dirB * b
      self.corners[i][j] = { fu = (x - self.fl) / self.fw, fv = (self.ft - y) / self.fh, bu = a / self.w, bv = b / self.h }
    end
  end
  for i = 0, 2 * n - 1 do
    for j = 0, 2 * n - 1 do
      table.insert(self.cells, { i = i, j = j, texture = take("ARTWORK", 0) })
    end
  end
  if S.Edge then
    self:foldEdges(n)
  end
  -- The poses: the sheet folded in four is the first flap lying over, 180 degrees from flat.
  self.poses = {}
  for _, q in ipairs(O.Quarter or {}) do
    table.insert(self.poses, { phase = "half", angle = 180, scale = q.Scale or 1, turn = q.Turn or 0 })
  end
  for _, angle in ipairs(O.Half) do
    table.insert(self.poses, { phase = "half", angle = angle, scale = 1, turn = 0 })
  end
  for _, angle in ipairs(O.Full) do
    table.insert(self.poses, { phase = "full", angle = angle, scale = 1, turn = 0 })
  end
  for _, note in ipairs(O.Note or {}) do
    local t = take("ARTWORK", 5)
    art(t, path(note), false)
    table.insert(self.notes, { spec = note, texture = t, color = rgba(note) })
  end
  self.flapShadow = S.Shadow and take("ARTWORK", 2) or nil
  if self.flapShadow then
    art(self.flapShadow, path(S.Shadow), false)
  end
end

-- foldEdges readies a torn edge along each cell on the sheet's sides, repeating along its length in the art's Tile.
---@private
---@param n integer
function runProto:foldEdges(n)
  local E = self.spec.Edge
  local tile = (E.Tile or 128) * self.scale
  local function add(i, j, p, q, along0, along1)
    table.insert(self.edges, { cell = i .. "," .. j, p = p, q = q, u0 = along0 / tile, u1 = along1 / tile,
      texture = take("ARTWORK", 1) })
  end
  local cw, ch = self.w / (2 * n), self.h / (2 * n)
  for i = 0, 2 * n - 1 do
    add(i, 0, { i, 0 }, { i + 1, 0 }, i * cw, (i + 1) * cw)
    add(i, 2 * n - 1, { i, 2 * n }, { i + 1, 2 * n }, i * cw, (i + 1) * cw)
  end
  for j = 0, 2 * n - 1 do
    add(0, j, { 0, j }, { 0, j + 1 }, j * ch, (j + 1) * ch)
    add(2 * n - 1, j, { 2 * n, j }, { 2 * n, j + 1 }, j * ch, (j + 1) * ch)
  end
  for _, edge in ipairs(self.edges) do
    art(edge.texture, self.edgeFile, true)
  end
end

-- PoseAngle is a frame's angle, a little off its pose under a stop motion; a flap lying flat or folded right over lies
-- exactly so.
---@param frame integer
---@return number
function runProto:PoseAngle(frame)
  local pose = self.poses[frame + 1]
  local angle = pose.angle
  if angle == 0 or angle == 180 then
    return angle
  end
  if self.stepped then
    angle = angle + (self.wobble.Pose or 0) * self:noise(frame, 1)
  end
  return angle
end

-- flap works out a flap's strips at an angle (degrees from lying flat), turning about its hinge, length long: how far
-- out from the hinge each strip's edge lies, and how far above the sheet. Each strip lags behind the one before it by
-- Curl while the flap is up.
---@private
---@param angle number
---@param length number
---@return table
function runProto:flap(angle, length)
  local n = self.halves
  local curl = (self.spec.Open.Curl or 0) * CURL * math.sin(math.rad(angle))
  local out = { x = { [0] = 0 }, z = { [0] = 0 }, theta = {} }
  local ds = length / n
  for k = 1, n do
    local theta = math.max(-180, math.min(180, angle + curl * (k - 0.5) / n))
    local r = math.rad(theta)
    out.theta[k] = theta
    out.x[k] = out.x[k - 1] + ds * math.cos(r)
    out.z[k] = out.z[k - 1] + ds * math.sin(r)
  end
  return out
end

-- along is where a flap lies at a distance from its hinge, between its strips' edges.
---@param F table
---@param d number
---@param ds number
---@param n integer
---@return number x, number z
local function along(F, d, ds, n)
  local k = math.max(0, math.min(n - 1, math.floor(d / ds)))
  local f = (d - k * ds) / ds
  return F.x[k] + (F.x[k + 1] - F.x[k]) * f, F.z[k] + (F.z[k + 1] - F.z[k]) * f
end

-- placer returns what moves a point of the sheet where it is drawn this frame: nearer the viewer by how far it is off
-- the sheet (about mx, my), scaled about the middle of what shows, and as stop motion, moved and turned a little.
---@private
---@param frame integer
---@param mx number The flap's hinge's middle.
---@param my number
---@param scale number
---@param turn number
---@param cx number The middle of what shows.
---@param cy number
---@return fun(x: number, y: number, z: number, i?: integer, j?: integer): number, number
function runProto:placer(frame, mx, my, scale, turn, cx, cy)
  local O = self.spec.Open
  local depth = (O.Depth or 0) * math.max(self.w, self.h)
  local W = self.stepped and self.wobble or {}
  local unit = self.scale
  local dx, dy = (W.Move or 0) * unit * self:noise(frame, 2), (W.Move or 0) * unit * self:noise(frame, 3)
  local angle = math.rad(turn + (W.Turn or 0) * self:noise(frame, 4))
  local cos, sin = math.cos(angle), math.sin(angle)
  local vertex = (W.Vertex or 0) * unit
  return function(x, y, z, i, j)
    if depth > 0 and z ~= 0 then
      local s = depth / (depth - z)
      x, y = mx + (x - mx) * s, my + (y - my) * s
    end
    x, y = cx + (x - cx) * scale, cy + (y - cy) * scale
    local rx, ry = x - cx, y - cy
    x, y = cx + rx * cos - ry * sin + dx, cy + rx * sin + ry * cos + dy
    if vertex ~= 0 and i ~= nil then
      local key = i * 37 + j * 101
      x = x + vertex * self:noise(frame, key)
      y = y + vertex * self:noise(frame, key + 17)
    end
    return x, y
  end
end

-- drawCell draws a cell of the unfolding sheet: its corners, its art (front or back), its shade.
---@private
---@param cell table
---@param p table[][] Where each corner of the lattice is drawn.
---@param front boolean
---@param shade number
---@param sublevel integer
function runProto:drawCell(cell, p, front, shade, sublevel)
  local t = cell.texture
  local i, j = cell.i, cell.j
  local function corner(ci, cj)
    local c = self.corners[ci][cj]
    local at = p[ci][cj]
    return { x = at[1], y = at[2], u = front and c.fu or c.bu, v = front and c.fv or c.bv }
  end
  art(t, front and self.front or self.back, false)
  quad(t, corner(i, j), corner(i, j + 1), corner(i + 1, j), corner(i + 1, j + 1))
  local color = front and self.frontColor or self.backColor
  t:SetVertexColor(color[1] * shade, color[2] * shade, color[3] * shade, color[4])
  t:SetDrawLayer("ARTWORK", sublevel)
  t:Show()
  cell.shown, cell.shade = true, shade
  cell.at = { (p[i][j][1] + p[i + 1][j + 1][1]) / 2, (p[i][j][2] + p[i + 1][j + 1][2]) / 2 }
end

-- drawEdges draws the torn edge along each side of a shown cell: out from its side, away from its middle, as thick
-- whichever way the sheet is turned.
---@private
---@param p table[][]
---@param byCell table<string, table>
function runProto:drawEdges(p, byCell)
  local E = self.spec.Edge
  if E == nil then
    return
  end
  local width, inside = (E.Width or 0) * self.scale, (E.Inside or 0) * self.scale
  for _, edge in ipairs(self.edges) do
    local cell = byCell[edge.cell]
    local t = edge.texture
    if cell ~= nil and cell.shown then
      local a, b = p[edge.p[1]][edge.p[2]], p[edge.q[1]][edge.q[2]]
      self:drawEdge(t, a[1], a[2], b[1], b[2], cell.at[1], cell.at[2], width, inside, edge.u0, edge.u1)
      local c = self.edgeColor
      t:SetVertexColor(c[1] * cell.shade, c[2] * cell.shade, c[3] * cell.shade, c[4])
      t:SetDrawLayer("ARTWORK", cell.flap and 4 or 1)
      t:Show()
    else
      t:Hide()
    end
  end
end

-- drawEdge draws one length of torn edge, from (ax, ay) to (bx, by), out away from (cx, cy): the art's top is its outside.
---@private
function runProto:drawEdge(t, ax, ay, bx, by, cx, cy, width, inside, u0, u1)
  local dx, dy = bx - ax, by - ay
  local length = math.sqrt(dx * dx + dy * dy)
  if length < 1e-3 then
    t:Hide()
    return
  end
  local nx, ny = -dy / length, dx / length
  if nx * ((ax + bx) / 2 - cx) + ny * ((ay + by) / 2 - cy) < 0 then
    nx, ny = -nx, -ny
  end
  quad(t, { x = ax + nx * width, y = ay + ny * width, u = u0, v = 0 },
    { x = ax - nx * inside, y = ay - ny * inside, u = u0, v = 1 },
    { x = bx + nx * width, y = by + ny * width, u = u1, v = 0 },
    { x = bx - nx * inside, y = by - ny * inside, u = u1, v = 1 })
end

-- drawFold draws the sheet in a phase at an angle: "half", the first fold's flap swinging across its hinge, the second
-- fold still folded; "full", the second's flap swinging across its, the first lying flat; "flat", the whole sheet.
---@private
---@param phase string
---@param angle number
---@param scale number
---@param turn number
---@param frame integer
function runProto:drawFold(phase, angle, scale, turn, frame)
  local O = self.spec.Open
  local n = self.halves
  local w, h = self.w, self.h
  local x0, y0, dirA, dirB = self.x0, self.y0, self.dirA, self.dirB
  local cellA, cellB = w / (2 * n), h / (2 * n)
  local halfHinge = phase == "half"
  local F = phase ~= "flat" and self:flap(angle, halfHinge and w / 2 or h / 2) or nil
  -- The hinge's middle, and the middle of what shows (what it is scaled and turned about).
  local mx, my, cx, cy
  if halfHinge then
    mx, my = x0 + dirA * w / 2, y0 + dirB * h / 4
    cx, cy = x0 + dirA * w / 4, y0 + dirB * h / 4
  else
    mx, my = x0 + dirA * w / 2, y0 + dirB * h / 2
    cx, cy = mx, my
  end
  local place = self:placer(frame, mx, my, scale, turn, cx, cy)
  local still = phase == "flat"
  if still then
    place = function(x, y)
      return x, y
    end
  end
  local p = {}
  for i = 0, 2 * n do
    p[i] = {}
    for j = 0, 2 * n do
      local a, b, z = i * cellA, j * cellB, 0
      if halfHinge then
        -- The second fold is still folded: its half lies over the first.
        if j > n then
          b = (2 * n - j) * cellB
        end
        if i > n then
          a = w / 2 + F.x[i - n]
          z = F.z[i - n]
        end
      elseif phase == "full" and j > n then
        b = h / 2 + F.x[j - n]
        z = F.z[j - n]
      end
      local x, y = place(x0 + dirA * a, y0 + dirB * b, z, i, (halfHinge and j > n) and 2 * n - j or j)
      p[i][j] = { x, y }
    end
  end
  local lit = O.Lit or 0.6
  local byCell = {}
  for _, cell in ipairs(self.cells) do
    local i, j = cell.i, cell.j
    byCell[i .. "," .. j] = cell
    cell.shown, cell.flap = false, false
    if still then
      self:drawCell(cell, p, true, 1, 0)
    elseif halfHinge then
      local lower = j >= n
      if i < n then
        -- The second fold's half, its back to the viewer, over the first's; the first's is hidden under it.
        if lower then
          self:drawCell(cell, p, false, 1, 0)
        end
      else
        -- Past upright the flap's other face shows: the outside of the first's half.
        local theta = F.theta[i - n + 1]
        if (theta < 90) == lower then
          cell.flap = true
          self:drawCell(cell, p, false, lit + (1 - lit) * math.abs(math.cos(math.rad(theta))), 3)
        end
      end
    elseif j < n then
      self:drawCell(cell, p, true, 1, 0)
    else
      local theta = F.theta[j - n + 1]
      cell.flap = true
      self:drawCell(cell, p, theta < 90, lit + (1 - lit) * math.abs(math.cos(math.rad(theta))), 3)
    end
    if not cell.shown then
      cell.texture:Hide()
    end
  end
  self:drawEdges(p, byCell)
  self:drawShadows(phase, angle, F, place)
  self:drawNotes(phase, F, place, frame)
end

-- drawShadows draws the shadow under what shows, on the world, and the shadow a flap casts as it lifts.
---@private
---@param phase string
---@param angle number
---@param F? table
---@param place fun(x: number, y: number, z: number): number, number
function runProto:drawShadows(phase, angle, F, place)
  local S = self.spec.Shadow
  if S == nil then
    return
  end
  local left, right, bottom, top = math.huge, -math.huge, math.huge, -math.huge
  for _, cell in ipairs(self.cells) do
    if cell.shown then
      local c = { cell.texture:GetVertexOffset(UL) }
      local d = { cell.texture:GetVertexOffset(LR) }
      left = math.min(left, c[1], d[1] + 1)
      right = math.max(right, c[1], d[1] + 1)
      top = math.max(top, c[2] + 1, d[2])
      bottom = math.min(bottom, c[2] + 1, d[2])
    end
  end
  local unit = self.scale
  local spread = (S.Spread or 0) * unit
  local sx, sy = (S.X or 0) * unit, (S.Y or 0) * unit
  local t = self.shadow
  quad(t, { x = left - spread + sx, y = top + spread + sy, u = 0, v = 0 },
    { x = left - spread + sx, y = bottom - spread + sy, u = 0, v = 1 },
    { x = right + spread + sx, y = top + spread + sy, u = 1, v = 0 },
    { x = right + spread + sx, y = bottom - spread + sy, u = 1, v = 1 })
  local c = self.shadowColor
  t:SetVertexColor(c[1], c[2], c[3], c[4] * (self.fade or 1))
  t:Show()
  local flapShadow = self.flapShadow
  if flapShadow == nil then
    return
  end
  local strength = (F ~= nil) and math.abs(math.sin(math.rad(angle))) or 0
  flapShadow:SetVertexColor(c[1], c[2], c[3], c[4] * strength)
  if strength <= 0.001 or F == nil then
    flapShadow:Hide()
    return
  end
  -- From the hinge to under the flap's far end, a little past it, across the flap's width.
  local n = self.halves
  local reach, a0, b0
  if phase == "half" then
    reach, a0, b0 = F.x[n], self.w / 2, 0
    local a1 = a0 + reach * 1.15
    local x0, x1 = self.x0 + self.dirA * a0, self.x0 + self.dirA * a1
    local y0, y1 = self.y0 + self.dirB * b0, self.y0 + self.dirB * self.h / 2
    self:shadowQuad(flapShadow, place, x0, y0, x1, y1, spread)
  else
    reach, b0 = F.x[n], self.h / 2
    local b1 = b0 + reach * 1.15
    local x0, x1 = self.x0, self.x0 + self.dirA * self.w
    local y0, y1 = self.y0 + self.dirB * b0, self.y0 + self.dirB * b1
    self:shadowQuad(flapShadow, place, x0, y0, x1, y1, spread)
  end
  flapShadow:Show()
end

-- shadowQuad draws a flap's shadow over a rect of the sheet.
---@private
function runProto:shadowQuad(t, place, x0, y0, x1, y1, spread)
  local left, right = math.min(x0, x1) - spread, math.max(x0, x1) + spread
  local bottom, top = math.min(y0, y1) - spread, math.max(y0, y1) + spread
  local ax, ay = place(left, top, 0)
  local bx, by = place(left, bottom, 0)
  local cx, cy = place(right, top, 0)
  local dx, dy = place(right, bottom, 0)
  quad(t, { x = ax, y = ay, u = 0, v = 0 }, { x = bx, y = by, u = 0, v = 1 }, { x = cx, y = cy, u = 1, v = 0 },
    { x = dx, y = dy, u = 1, v = 1 })
end

-- drawNotes draws what is on the outside of the folded sheet (Open.Note: X across from the middle of the quarter, Y down
-- from it, both as it lies folded), upright as it lies folded, turning with the flap until it swings past upright.
---@private
---@param phase string
---@param F? table
---@param place fun(x: number, y: number, z: number, i?: integer, j?: integer): number, number
---@param frame integer
function runProto:drawNotes(phase, F, place, frame)
  local n = self.halves
  for _, note in ipairs(self.notes) do
    local t = note.texture
    if phase ~= "half" or F == nil or F.theta[n] < 90 then
      t:Hide()
    else
      local o = note.spec
      local unit = self.scale
      local length = self.w / 2
      -- Where it lies folded: the flap over the quarter, away from the hinge.
      local hinge = self.x0 + self.dirA * length
      local cx = self.x0 + self.dirA * length / 2 + (o.X or 0) * unit
      local cy = self.y0 + self.dirB * self.h / 4 - (o.Y or 0) * unit
      local hw, hh = (o.Width or 0) * unit / 2, (o.Height or 0) * unit / 2
      local ds = length / n
      local function corner(x, y, u, v)
        -- How far from the hinge it lies folded, and where the flap has that now.
        local d = (hinge - x) * self.dirA
        local fx, fz = along(F, d, ds, n)
        local px, py = place(self.x0 + self.dirA * (length + fx), y, fz)
        return { x = px, y = py, u = u, v = v }
      end
      local frames = o.Frames or 1
      local index = frame % frames
      local u0, u1 = index / frames, (index + 1) / frames
      quad(t, corner(cx - hw, cy + hh, u0, 0), corner(cx - hw, cy - hh, u0, 1), corner(cx + hw, cy + hh, u1, 0),
        corner(cx + hw, cy - hh, u1, 1))
      local c = note.color
      local theta = F.theta[n]
      local lit = self.spec.Open.Lit or 0.6
      local shade = lit + (1 - lit) * math.abs(math.cos(math.rad(theta)))
      t:SetVertexColor(c[1] * shade, c[2] * shade, c[3] * shade, c[4])
      t:Show()
    end
  end
end

-- Unfold draws the open t seconds in, and returns the panel's alpha: none until the sheet lies flat, then all of it. As
-- stop motion it draws a frame's pose once and holds it; without, it runs between its poses every call.
---@param t number
---@return number alpha The panel's.
function runProto:Unfold(t)
  local rate = self.spec.Rate
  local count = #self.poses
  local at = t * rate
  if at >= count - 1e-6 then
    if self.frame ~= count then
      self.frame = count
      self:drawFold("flat", 0, 1, 0, count)
    end
    return 1
  end
  local frame = math.max(0, math.floor(at + 1e-6))
  local pose = self.poses[frame + 1]
  if self.stepped then
    if self.frame ~= frame then
      self.frame = frame
      self:drawFold(pose.phase, self:PoseAngle(frame), pose.scale, pose.turn, frame)
    end
    return 0
  end
  local nextPose = self.poses[frame + 2] or pose
  local f = at - frame
  local from, phase = pose.angle, pose.phase
  -- Turning from the first fold to the second: the second's flap starts folded right over.
  if nextPose.phase ~= pose.phase then
    from, phase = 180, nextPose.phase
  end
  self:drawFold(phase, from + (nextPose.angle - from) * f, pose.scale + (nextPose.scale - pose.scale) * f,
    pose.turn + (nextPose.turn - pose.turn) * f, frame)
  return 0
end

-- Linger lets the flat sheet go by itself on the layer's driver, a pose at a time, over its Reveal: the panel shows
-- under it.
function runProto:Linger()
  self.elapsed = 0
  self.frame = nil
  paper:run(self)
end

-- setStrength draws the flat sheet at a share of its strength as it goes.
---@private
---@param strength number
function runProto:setStrength(strength)
  self.fade = strength
  local function fade(t, color, shade)
    t:SetVertexColor(color[1] * shade, color[2] * shade, color[3] * shade, color[4] * strength)
  end
  for _, cell in ipairs(self.cells) do
    if cell.shown then
      fade(cell.texture, self.frontColor, 1)
    end
  end
  for _, edge in ipairs(self.edges) do
    fade(edge.texture, self.edgeColor, 1)
  end
  if self.shadow ~= nil then
    local c = self.shadowColor
    self.shadow:SetVertexColor(c[1], c[2], c[3], c[4] * strength)
  end
end

-- live lives a run on elapsed seconds on the driver: an unfolded sheet going, or a crumpled ball flying.
---@private
---@param elapsed number
function runProto:live(elapsed)
  self.elapsed = self.elapsed + elapsed
  if self.phase == "Open" then
    local rate, frames = self.spec.Rate, self.spec.Open.Reveal or 0
    local at = self.elapsed * rate
    if at >= frames - 1e-6 then
      self:Release()
    elseif self.stepped then
      local frame = math.floor(at + 1e-6)
      if frame ~= self.frame then
        self.frame = frame
        self:setStrength(1 - frame / frames)
      end
    else
      self:setStrength(1 - at / frames)
    end
    return
  end
  self:flyOn()
end

-- run hands a run to the layer's driver.
---@private
---@param run NextPaperRun
function paper:run(run)
  self.living[run] = true
  local driver = self:Layer().driver
  if driver:GetScript("OnUpdate") == nil then
    driver:SetScript("OnUpdate", function(_, elapsed)
      self:Step(elapsed)
    end)
  end
end

-- Step lives every run on the driver on elapsed seconds, and stops the driver when none is left.
---@param elapsed number
function paper:Step(elapsed)
  for run in pairs(self.living) do
    run:live(elapsed)
  end
  if next(self.living) == nil then
    self:Layer().driver:SetScript("OnUpdate", nil)
  end
end

-- beginCrumple lays out a crumpling sheet: the shatter's mesh over the body, with where each corner goes (Warp), its
-- torn edge along the sheet's sides, and what is printed on it.
---@private
---@param panel table
function runProto:beginCrumple(panel)
  local S = self.spec
  local C = S.Close
  local unit = self.scale
  self.cx, self.cy = self.left + self.w / 2, self.top - self.h / 2
  local rect = { left = self.left, top = self.top, width = self.w, height = self.h }
  local mesh = shatter:Mesh(rect, (C.Cell or 64) * unit, C.Jitter or 0)
  self.mesh = mesh
  self.ball = (C.Ball or 40) * unit
  -- The sines its lumps and wrinkles are made of: a sheet's own, each run's.
  self.lumps = {}
  for k = 1, 4 do
    self.lumps[k] = {}
    for w = 1, 4 do
      self.lumps[k][w] = { fu = 2 + paper.Random() * 9, fv = 2 + paper.Random() * 9, p = paper.Random() * 6.283 }
    end
  end
  for _, vert in ipairs(mesh.verts) do
    vert.jx, vert.jy, vert.jz = 2 * paper.Random() - 1, 2 * paper.Random() - 1, 2 * paper.Random() - 1
  end
  for _, tr in ipairs(mesh.tris) do
    local t = take("ARTWORK", 0)
    table.insert(self.tris, { texture = t, a = tr[1], b = tr[2], c = tr[3], fleck = paper.Random() - 0.5 })
  end
  if S.Edge then
    local tile = (S.Edge.Tile or 128) * unit
    local eps = 1e-6
    local reach = (S.Edge.Width or 0) * unit
    for _, e in ipairs(mesh.edges) do
      local a, b = mesh.verts[e[1]], mesh.verts[e[2]]
      local du, dv
      if a.u < eps and b.u < eps then
        du, dv = -reach / self.w, 0
      elseif a.u > 1 - eps and b.u > 1 - eps then
        du, dv = reach / self.w, 0
      elseif a.v < eps and b.v < eps then
        du, dv = 0, -reach / self.h
      elseif a.v > 1 - eps and b.v > 1 - eps then
        du, dv = 0, reach / self.h
      end
      if du ~= nil then
        local t = take("ARTWORK", 0)
        art(t, self.edgeFile, true)
        local along0 = (a.u * self.w + a.v * self.h) / tile
        local along1 = (b.u * self.w + b.v * self.h) / tile
        table.insert(self.edges, { a = e[1], b = e[2], du = du, dv = dv, u0 = along0, u1 = along1, texture = t })
      end
    end
  end
  -- Each item printed on the sheet: its mount under it, and its icon.
  local crop = C.Crop or 0
  for _, d in ipairs(panel.PaperDecals and panel:PaperDecals() or {}) do
    local decal = {
      u0 = (d.left - self.left) / self.w, v0 = (self.top - d.top) / self.h,
      u1 = (d.left + d.width - self.left) / self.w, v1 = (self.top - d.top + d.height) / self.h,
      texture = take("OVERLAY", 1), crop = crop,
    }
    art(decal.texture, d.texture, false)
    decal.texture:SetVertexColor(1, 1, 1, 1)
    if C.Mount then
      decal.mount = take("OVERLAY", 0)
      art(decal.mount, path(C.Mount), false)
      decal.mountColor = rgba(C.Mount)
    end
    table.insert(self.decals, decal)
  end
  local T = C.Toss or {}
  local drift = between(T.Drift or { 0, 0 }) * unit
  self.vx = self.innerRight and -drift or drift
  self.vy = (T.Up or 0) * unit
  self.gravity = (T.Gravity or 0) * unit
  local tumble = T.Tumble or { 0, 0 }
  self.spinX = (paper.Random() < 0.5 and -1 or 1) * tumble[1]
  self.spinY = (paper.Random() < 0.5 and -1 or 1) * tumble[2]
end

-- wave is a smooth wander over the sheet, -1 to 1: lump k, its sines.
---@private
---@param k integer
---@param u number
---@param v number
---@return number
function runProto:wave(k, u, v)
  local sum = 0
  for _, s in ipairs(self.lumps[k]) do
    sum = sum + math.sin(s.fu * u + s.fv * v + s.p)
  end
  return sum / 4
end

-- Warp is where a point of the sheet (u, v: 0 to 1 across and down it) lies at a crumple's progress c (0 flat, 1 a ball),
-- from the sheet's middle, z toward the viewer. Wrapped round a ball from its middle out: its middle stays toward the
-- viewer and its edges gather behind. Its edges start first (Lag), lumps make the ball no sphere (Lump), and wrinkles
-- rise and sink on the way (Wrinkle).
---@param u number
---@param v number
---@param c number
---@return number x, number y, number z
function runProto:Warp(u, v, c)
  local C = self.spec.Close
  local nx, ny = 2 * u - 1, 2 * v - 1
  local r = math.min(1, math.sqrt(nx * nx + ny * ny) / SQRT2)
  local phi = math.atan2(-ny, nx) + (C.Twist or 0) * c
  local lag = (C.Lag or 0) * (1 - r)
  local q = clamp01((c - lag) / (1 - lag))
  local e = q * q * (3 - 2 * q)
  local alpha = r * math.pi * (C.Wrap or 0.92)
  local radius = self.ball * (1 + (C.Lump or 0) * self:wave(1, u, v))
  local sinA = math.sin(alpha)
  local fx, fy = (u - 0.5) * self.w, (0.5 - v) * self.h
  local wrinkle = (C.Wrinkle or 0) * self.scale * math.sin(math.pi * q)
  local x = fx + (radius * sinA * math.cos(phi) - fx) * e + wrinkle * self:wave(2, u, v)
  local y = fy + (radius * sinA * math.sin(phi) - fy) * e + wrinkle * self:wave(3, u, v)
  local z = radius * math.cos(alpha) * e + wrinkle * self:wave(4, u, v)
  return x, y, z
end

-- Grab is how far across the panel is shaken t seconds into being grabbed: less and less, a new way each frame.
---@param t number
---@return number
function runProto:Grab(t)
  local C = self.spec.Close
  local rate = self.spec.Rate
  local frame = stopMotion:Frame(t, rate)
  local time = paper:GrabTime()
  local left = time > 0 and clamp01(1 - frame / rate / time) or 0
  return (C.Tremble or 0) * self.scale * self:noise(frame, 5) * left
end

-- Crumple takes the panel's place: the sheet draws its first pose, and lives on by itself on the layer's driver.
function runProto:Crumple()
  self.elapsed = 0
  self.frame = nil
  self:flyOn()
  paper:run(self)
end

-- flyOn draws the crumple and the toss as far as the run has lived: its Poses, then the ball tossed up and falling. It
-- gives everything back once the ball is off the bottom of the screen, or at its Life. As stop motion it draws each
-- frame once and holds it.
---@private
function runProto:flyOn()
  local S = self.spec
  local C = S.Close
  local rate = S.Rate
  local poses = C.Poses
  local at = self.elapsed * rate
  local frame = math.floor(at + 1e-6)
  if self.elapsed >= ((C.Toss and C.Toss.Life) or 3) then
    self:Release()
    return
  end
  if self.stepped and frame == self.frame then
    return
  end
  self.frame = frame
  local last = #poses - 1
  local toss, c = 0, 1
  if frame >= last then
    toss = (self.stepped and frame / rate or self.elapsed) - last / rate
  elseif self.stepped then
    c = poses[frame + 1]
  else
    local f = at - frame
    c = poses[frame + 1] + (poses[frame + 2] - poses[frame + 1]) * f
  end
  local y = self.cy + self.vy * toss - 0.5 * self.gravity * toss * toss
  if y + self.ball * OFF_SCREEN < 0 then
    self:Release()
    return
  end
  self:DrawCrumple(c, toss)
end

-- DrawCrumple draws the sheet at a crumple's progress c, toss seconds after it was tossed: each corner where Warp puts
-- it, tumbled, carried along the toss's arc, placed imperfectly as stop motion; nearer facets over farther ones, shaded
-- by how they face the light, those facing away showing the paper's back.
---@param c number
---@param toss number
function runProto:DrawCrumple(c, toss)
  local S = self.spec
  local C = S.Close
  local frame = self.frame or 0
  local W = self.stepped and self.wobble or {}
  local unit = self.scale
  local ox = self.cx + self.vx * toss + (W.Move or 0) * unit * self:noise(frame, 6)
  local oy = self.cy + self.vy * toss - 0.5 * self.gravity * toss * toss + (W.Move or 0) * unit * self:noise(frame, 7)
  local ax, ay = self.spinX * toss, self.spinY * toss
  local cax, sax, cay, say = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay)
  local turn = math.rad((W.Turn or 0) * self:noise(frame, 8))
  local ct, st = math.cos(turn), math.sin(turn)
  local vertex = (W.Vertex or 0) * unit
  local mesh = self.mesh
  local function place(u, v, key)
    local x, y, z = self:Warp(u, v, c)
    -- Tumbled about across and up.
    local y1, z1 = y * cax - z * sax, y * sax + z * cax
    local x2, z2 = x * cay + z1 * say, -x * say + z1 * cay
    local x3, y3 = x2 * ct - y1 * st, x2 * st + y1 * ct
    if vertex ~= 0 and key ~= nil then
      x3 = x3 + vertex * self:noise(frame, key)
      y3 = y3 + vertex * self:noise(frame, key + 13)
    end
    return ox + x3, oy + y3, z2
  end
  -- Each corner its own way, as a sheet's corners fold every which way: most on the way, a little left on the ball.
  local jag = (C.Jag or 0) * unit * (math.sin(math.pi * c) + JAG_REST * c)
  local at = {}
  for k, vert in ipairs(mesh.verts) do
    local x, y, z = place(vert.u, vert.v, k * 7)
    at[k] = { x = x + jag * vert.jx, y = y + jag * vert.jy, z = z + jag * vert.jz, fu = (vert.x - self.fl) / self.fw,
      fv = (self.ft - vert.y) / self.fh, bu = vert.u, bv = vert.v }
  end
  self.lastAt = at
  local lit, facet = C.Lit or 0.55, (C.Facet or 0) * c
  local depth = math.max(self.ball, 1)
  local function sublevel(z)
    return math.max(-8, math.min(7, math.floor((z / depth + 1) * 8) - 8))
  end
  for _, t in ipairs(self.tris) do
    local a, b, d = at[t.a], at[t.b], at[t.c]
    local ux, uy, uz = b.x - a.x, b.y - a.y, b.z - a.z
    local vx, vy, vz = d.x - a.x, d.y - a.y, d.z - a.z
    -- Its normal: the sheet's front faces the viewer as it lies flat.
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    local len = math.sqrt(nx * nx + ny * ny + nz * nz)
    if len < 1e-6 then
      t.texture:Hide()
    else
      nx, ny, nz = nx / len, ny / len, nz / len
      local front = nz >= 0
      if not front then
        nx, ny, nz = -nx, -ny, -nz
      end
      local facing = (nx * LIGHT_X + ny * LIGHT_Y + nz * LIGHT_Z) / LIGHT_Z
      local shade = math.max(0, math.min(1, lit + (1 - lit) * math.max(0, math.min(1, facing)) + facet * t.fleck))
      local tex = t.texture
      art(tex, front and self.front or self.back, false)
      local function corner(p)
        return { x = p.x, y = p.y, u = front and p.fu or p.bu, v = front and p.fv or p.bv }
      end
      tri(tex, corner(a), corner(b), corner(d))
      local color = front and self.frontColor or self.backColor
      tex:SetVertexColor(color[1] * shade, color[2] * shade, color[3] * shade, color[4])
      tex:SetDrawLayer("ARTWORK", sublevel((a.z + b.z + d.z) / 3))
      tex:Show()
    end
  end
  self:drawCrumpleEdges(place, at, c, sublevel, jag)
  self:drawDecals(place, c)
  self:drawCrumpleShadow(ox, oy, c)
end

-- drawCrumpleShadow draws the shadow a crumpling sheet casts, drawing in with it, and gone by the time it is a ball: a ball
-- in the air casts none on the screen.
---@private
---@param ox number The sheet's middle.
---@param oy number
---@param c number
function runProto:drawCrumpleShadow(ox, oy, c)
  local t = self.shadow
  if t == nil then
    return
  end
  local left = 1 - c
  if left <= 0.02 then
    t:Hide()
    return
  end
  local S = self.spec.Shadow
  local unit = self.scale
  local spread = (S.Spread or 0) * unit
  local sx, sy = (S.X or 0) * unit, (S.Y or 0) * unit
  local width = self.ball + (self.w / 2 - self.ball) * left + spread
  local height = self.ball + (self.h / 2 - self.ball) * left + spread
  quad(t, { x = ox - width + sx, y = oy + height + sy, u = 0, v = 0 }, { x = ox - width + sx, y = oy - height + sy, u = 0, v = 1 },
    { x = ox + width + sx, y = oy + height + sy, u = 1, v = 0 }, { x = ox + width + sx, y = oy - height + sy, u = 1, v = 1 })
  local color = self.shadowColor
  t:SetVertexColor(color[1], color[2], color[3], color[4] * left)
  t:Show()
end

-- drawCrumpleEdges draws the torn edge along the sheet's sides, crumpling with it.
---@private
function runProto:drawCrumpleEdges(place, at, c, sublevel, jag)
  local color = self.edgeColor
  for _, edge in ipairs(self.edges) do
    local a, b = at[edge.a], at[edge.b]
    local va, vb = self.mesh.verts[edge.a], self.mesh.verts[edge.b]
    local ox0, oy0 = place(va.u + edge.du, va.v + edge.dv)
    local ox1, oy1 = place(vb.u + edge.du, vb.v + edge.dv)
    ox0, oy0 = ox0 + jag * va.jx, oy0 + jag * va.jy
    ox1, oy1 = ox1 + jag * vb.jx, oy1 + jag * vb.jy
    local t = edge.texture
    quad(t, { x = ox0, y = oy0, u = edge.u0, v = 0 }, { x = a.x, y = a.y, u = edge.u0, v = 1 },
      { x = ox1, y = oy1, u = edge.u1, v = 0 }, { x = b.x, y = b.y, u = edge.u1, v = 1 })
    local shade = 1 - 0.3 * c
    t:SetVertexColor(color[1] * shade, color[2] * shade, color[3] * shade, color[4])
    t:SetDrawLayer("ARTWORK", sublevel((a.z + b.z) / 2))
    t:Show()
  end
end

-- drawDecals draws what is printed on the sheet, each corner where Warp puts it, hidden once it has turned from the
-- viewer or gone round the ball's side (it draws over the paper, so paper cannot hide it).
---@private
function runProto:drawDecals(place, c)
  -- Nothing overlaps until the sheet has drawn in on itself; then only the ball's near side shows them.
  local front = -math.huge
  if c > PRINT_FROM then
    front = self.ball * (PRINT_BEHIND + clamp01((c - PRINT_FROM) / (PRINT_TO - PRINT_FROM)) * (PRINT_AHEAD - PRINT_BEHIND))
  end
  for _, d in ipairs(self.decals) do
    local ax, ay, az = place(d.u0, d.v0)
    local bx, by, bz = place(d.u0, d.v1)
    local cx, cy, cz = place(d.u1, d.v0)
    local ex, ey, ez = place(d.u1, d.v1)
    local facing = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
    local near = (az + bz + cz + ez) / 4
    local shown = facing > 0 and near >= front
    if shown then
      local crop = d.crop
      quad(d.texture, { x = ax, y = ay, u = crop, v = crop }, { x = bx, y = by, u = crop, v = 1 - crop },
        { x = cx, y = cy, u = 1 - crop, v = crop }, { x = ex, y = ey, u = 1 - crop, v = 1 - crop })
      d.texture:Show()
      if d.mount ~= nil then
        quad(d.mount, { x = ax, y = ay, u = 0, v = 0 }, { x = bx, y = by, u = 0, v = 1 }, { x = cx, y = cy, u = 1, v = 0 },
          { x = ex, y = ey, u = 1, v = 1 })
        local m = d.mountColor
        d.mount:SetVertexColor(m[1], m[2], m[3], m[4])
        d.mount:Show()
      end
    else
      d.texture:Hide()
      if d.mount ~= nil then
        d.mount:Hide()
      end
    end
  end
end

-- Release gives the run's textures back, hidden, at once; a run released again does nothing.
function runProto:Release()
  paper.living[self] = nil
  local function give(t)
    if t ~= nil then
      t:Hide()
      table.insert(paper.pool, t)
    end
  end
  for _, list in ipairs({ self.cells, self.tris, self.edges, self.notes }) do
    for _, item in ipairs(list) do
      give(item.texture)
    end
  end
  for _, d in ipairs(self.decals) do
    give(d.texture)
    give(d.mount)
  end
  give(self.shadow)
  give(self.flapShadow)
  self.cells, self.tris, self.edges, self.notes, self.decals = {}, {}, {}, {}, {}
  self.shadow, self.flapShadow = nil, nil
end

end

-- Owned complete source adaptation: next/sheen.lua (BetterBags MIT).
do
local style = modules.NextStyle
-- NextSheen opens and closes a Next panel as a pane of glass catching the light (Panel.Sheen, next-themes-glass.md §26;
-- the Rainy Window theme; asked, of a fog and a wash first tried: "kind of lame -- something more... elegant?"). A run is
-- one panel's on the sheen layer, a frame over the screen above every panel; the panel drives it (next/panel.lua).
--   Band: a soft band of light Width across sweeps over the body from its inner side out, tilted down Angle degrees, as
--     a sheet of glass turned toward you catches the light; closing, it sweeps back the other way. Its art (a profile
--     across it) is laid over the body by its texture coordinates, clamped to nothing past the art, so the body's edges
--     cut it and it needs no clipping frame. It starts past the body's first corner and ends past its last, over Time.
--   Glow: the whole pane lit faintly as the band crosses, most at its middle.
--   The panel fades in over Open.Reveal (the panel's part of the open) and out over Close.Fade (of the close); the panel
--     fades its glass's tint with it (NextGlass:SetPresence). The run lingers on its own layer after the panel's part,
--     until the band has crossed (Linger). A theme without Panel.Sheen has none.
---@class NextSheen: AceModule
local sheen = addon:NewModule('NextSheen')

-- The keys of Panel.Sheen and of its parts, for SonataNext:Check.
sheen.KEYS = { Band = true, Glow = true, Open = true, Close = true }
sheen.BAND_KEYS = { Texture = true, Color = true, Alpha = true, BlendMode = true, Width = true, Angle = true }
sheen.GLOW_KEYS = { Color = true, Alpha = true, BlendMode = true }
sheen.OPEN_KEYS = { Time = true, Reveal = true }
sheen.CLOSE_KEYS = { Time = true, Fade = true }

---@class NextSheenRun
---@field panel table Whose it is.
---@field strength number How strongly its band and glow are drawn, 0 to 1.
---@field spec table The theme's Panel.Sheen it began with.
---@field timing table Its phase's: Panel.Sheen.Open or Close.
---@field phase string "Open" or "Close".
---@field band Texture
---@field glow? Texture
---@field ds number[] How far along the band's way each corner of the body is from its middle: UL, LL, UR, LR.
---@field low number The nearest corner's.
---@field high number The farthest's.
---@field width number The band's, on the layer.
---@field clear number When the band has crossed.
---@field elapsed number How long it has lived, while it lingers.
local runProto = {}
-- Owned prototype, deliberately no publisher registration.

function sheen:Init()
  for run in pairs(self.living or {}) do
    run:Release()
  end
  self.living = {}
  self.pool = self.pool or {}
  if self.layer ~= nil then
    self.layer.driver:SetScript("OnUpdate", nil)
  end
end

-- Spec returns the theme's Panel.Sheen, nil without one.
---@return table?
function sheen:Spec()
  return style.Theme.Panel.Sheen or nil
end

-- Opens says whether the theme's panels catch the light as they open instead of sliding in.
---@return boolean
function sheen:Opens()
  local S = self:Spec()
  return S ~= nil and S.Open ~= nil
end

-- Closes says whether the theme's panels catch the light as they close instead of sliding out.
---@return boolean
function sheen:Closes()
  local S = self:Spec()
  return S ~= nil and S.Close ~= nil
end

-- OpenLock is when the panel has faded in (its threads draw in and its sections cascade from then); OpenTime the
-- panel's part of the open, the same (it says it has shown); CloseTime the panel's part of the close, until it has faded
-- out. The band crosses on after both, over its phase's Time.
---@return number
function sheen:OpenLock()
  return self:Spec().Open.Reveal
end

---@return number
function sheen:OpenTime()
  return self:OpenLock()
end

---@return number
function sheen:CloseTime()
  return self:Spec().Close.Fade
end

-- unsmooth is the x in 0 to 1 whose smoothstep is y.
---@param y number
---@return number
local function unsmooth(y)
  if y <= 0 then
    return 0
  elseif y >= 1 then
    return 1
  end
  return 0.5 - math.sin(math.asin(1 - 2 * y) / 3)
end

-- OpenAt is how far into an open a panel at an alpha is, and CloseAt how far into a close: a panel turned back part way
-- (closed as it opened, opened again as it closed) goes on from where it is (found in review: it jumped to full, or to
-- nothing, and faded from there).
---@param alpha number
---@return number
function sheen:OpenAt(alpha)
  return self:Spec().Open.Reveal * unsmooth(alpha)
end

---@param alpha number
---@return number
function sheen:CloseAt(alpha)
  return self:Spec().Close.Fade * unsmooth(1 - alpha)
end

-- Layer returns the sheen layer, made the first time: a frame over the whole screen, in the DIALOG strata (above the
-- panels, HIGH), taking no mouse, with the driver that lets a band cross on after the panel's part.
---@return Frame
function sheen:Layer()
  if self.layer == nil then
    local layer = CreateFrame("Frame", nil, UIParent)
    layer:SetAllPoints(UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:SetFrameLevel(15)
    layer:EnableMouse(false)
    layer.driver = CreateFrame("Frame", nil, layer)
    self.layer = layer
  end
  return self.layer
end

---@param e0 number
---@param e1 number
---@param x number
---@return number
local function smoothstep(e0, e1, x)
  local t = math.max(0, math.min(1, (x - e0) / (e1 - e0)))
  return t * t * (3 - 2 * t)
end

-- texture takes a texture from the pool, or makes one on the layer, drawn without the client's sharpening
-- (texture-sharpening.md), unseen, hung from the layer over a rect (its top left, y up).
---@param sublevel number
---@param left number
---@param top number
---@param width number
---@param height number
---@return Texture
local function texture(sublevel, left, top, width, height)
  local t = table.remove(sheen.pool)
  if t == nil then
    t = sheen:Layer():CreateTexture(nil, "ARTWORK", nil, sublevel)
    t:SetSnapToPixelGrid(false)
    t:SetTexelSnappingBias(0)
  end
  t:SetDrawLayer("ARTWORK", sublevel)
  t:SetTexCoord(0, 1, 0, 1)
  t:ClearAllPoints()
  t:SetPoint("TOPLEFT", sheen:Layer(), "BOTTOMLEFT", left, top)
  t:SetSize(width, height)
  t:Hide()
  return t
end

-- Begin readies a panel's run on the sheen layer, unseen until it draws: its phase ("Open" or "Close") over its body
-- where its BodyRect puts it on the screen, the band's way from the panel's inner side out (back again as it closes). A
-- band the panel's last run still has crossing goes at once (found in review: a bag closed as its open's band crossed
-- showed two, going opposite ways). Its band and glow are drawn at strength (1 unless said: a close from a bag barely
-- shown draws them that faintly).
---@param panel table
---@param phase string
---@param strength? number 0 to 1.
---@return NextSheenRun
function sheen:Begin(panel, phase, strength)
  for other in pairs(self.living) do
    if other.panel == panel then
      other:Release()
    end
  end
  local S = self:Spec()
  local B = S.Band
  local left, top, height, width, scale = panel:BodyRect()
  scale = scale or 1
  local O = S[phase]
  local a = math.rad(B.Angle or 0)
  -- A panel on the right of the screen has its inner side on the left.
  local out = panel.side == "LEFT" and -1 or 1
  local dx, dy = out * math.cos(a), -math.sin(a)
  if phase == "Close" then
    dx, dy = -dx, -dy
  end
  local cx, cy = left + width / 2, top - height / 2
  local function along(x, y)
    return (x - cx) * dx + (y - cy) * dy
  end
  local ds = { along(left, top), along(left, top - height), along(left + width, top), along(left + width, top - height) }
  ---@type NextSheenRun
  local run = setmetatable({ panel = panel, strength = strength or 1, spec = S, timing = O, phase = phase, ds = ds,
    low = math.min(unpack(ds)), high = math.max(unpack(ds)), width = (B.Width or 1) * scale, clear = O.Time,
    elapsed = 0 }, { __index = runProto })
  local r, g, b = style:RGBA(B.Color or "White")
  run.band = texture(1, left, top, width, height)
  run.band:SetTexture(style:TexturePath(B.Texture), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  run.band:SetBlendMode(B.BlendMode or "ADD")
  run.band:SetVertexColor(r, g, b)
  local G = S.Glow
  if G ~= nil then
    local gr, gg, gb = style:RGBA(G.Color or "White")
    run.glow = texture(0, left, top, width, height)
    run.glow:SetColorTexture(1, 1, 1, 1)
    run.glow:SetBlendMode(G.BlendMode or "ADD")
    run.glow:SetVertexColor(gr, gg, gb)
  end
  return run
end

-- Draw draws the run t seconds into its phase, and returns the panel's alpha: an open's, faded in over its Reveal; a
-- close's, faded out over its Fade.
---@param t number
---@return number alpha The panel's.
function runProto:Draw(t)
  local S, O = self.spec, self.timing
  local p = math.max(0, math.min(1, t / O.Time))
  if p >= 1 then
    self.band:Hide()
    if self.glow then self.glow:Hide() end
  else
    local w = self.width
    local s = self.low - w / 2 + smoothstep(0, 1, p) * (self.high - self.low + w)
    local ds = self.ds
    self.band:SetTexCoord((ds[1] - s) / w + 0.5, 0, (ds[2] - s) / w + 0.5, 1, (ds[3] - s) / w + 0.5, 0,
      (ds[4] - s) / w + 0.5, 1)
    self.band:SetAlpha((S.Band.Alpha or 1) * self.strength)
    self.band:Show()
    if self.glow then
      self.glow:SetAlpha((S.Glow.Alpha or 0) * self.strength * math.sin(math.pi * p))
      self.glow:Show()
    end
  end
  if self.phase == "Open" then
    return smoothstep(0, O.Reveal, t)
  end
  return 1 - smoothstep(0, O.Fade, t)
end

-- Linger lets the run live on by itself on the sheen layer's driver from t seconds into it (the panel's part is done),
-- until the band has crossed.
---@param t number
function runProto:Linger(t)
  self.elapsed = t
  sheen.living[self] = true
  local driver = sheen:Layer().driver
  if driver:GetScript("OnUpdate") == nil then
    driver:SetScript("OnUpdate", function(_, elapsed)
      sheen:Step(elapsed)
    end)
  end
end

-- Step lives every lingering run on elapsed seconds, giving back those whose band has crossed, and stops the driver when
-- none is left.
---@param elapsed number
function sheen:Step(elapsed)
  for run in pairs(self.living) do
    run.elapsed = run.elapsed + elapsed
    if run.elapsed >= run.clear then
      run:Release()
    else
      run:Draw(run.elapsed)
    end
  end
  if next(self.living) == nil then
    self:Layer().driver:SetScript("OnUpdate", nil)
  end
end

-- Release gives the run's textures back, hidden, at once; a run released again does nothing.
function runProto:Release()
  sheen.living[self] = nil
  for _, key in ipairs({ "band", "glow" }) do
    local t = self[key]
    if t ~= nil then
      t:Hide()
      t:ClearAllPoints()
      table.insert(sheen.pool, t)
      self[key] = nil
    end
  end
end

end

  local exoticNames={'shatter','smoke','beam','paper','sheen','bats'}
  -- Every module and pool is private to this presenter. Driver closures have
  -- an epoch fence, including saved callbacks delivered after cancellation.
  for _,name in ipairs(exoticNames)do
    local m=modules['Next'..name:sub(1,1):upper()..name:sub(2)]
    m:Init()
    local layer=m.Layer
    function m:Layer()
      local f=layer(self)
      if not f.ownedDriver then
        f.ownedDriver=true
        local set=f.driver.SetScript
        function f.driver:SetScript(event,callback)
          if event=='OnUpdate' and callback then
            local epoch=m.epoch
            local run=callback
            callback=function(...)if m.epoch==epoch then return run(...)end end
          end
          return set(self,event,callback)
        end
      end
      return f
    end
  end
  local api = {
    style = style, pixel = modules.NextPixel, fills = modules.NextFill,
    controls = modules.NextControls, frameArt = modules.NextFrameArt,
    ornaments = modules.NextOrnaments, menu = modules.NextMenuButton, sparkles = modules.NextSparkles,
    scrollbar = modules.NextScrollBar, glass = modules.OfflineGlass,
    rain=modules.NextRain, snow=modules.NextSnow, threads=modules.NextThreads, bats=modules.NextBats,
    glitch=modules.NextGlitch,shatter=modules.NextShatter,smoke=modules.NextSmoke,beam=modules.NextBeam,paper=modules.NextPaper,sheen=modules.NextSheen,
  }
  function api:StopExotic(panel)
    self.glitch:Rest(panel)
    for _,name in ipairs(exoticNames)do local m=self[name];m.epoch=(m.epoch or 0)+1;m:Init()end
  end
  function api:Update(nextContract)
    local fresh = Primitives.Create(nextContract).style
    for key in pairs(style) do if fresh[key] == nil then style[key] = nil end end
    for key, value in pairs(fresh) do style[key] = value end
  end
  return api
end
