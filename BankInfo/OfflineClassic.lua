local _,ns=...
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
-- Owned Classic passive adaptations of BetterBags Sonata (MIT).
-- Client geometry comes from the frozen Forever 1.60.1.71139 declarations;
-- no client/publisher templates, font factories or registries are constructed.
local Classic={};ns.OfflineClassic=Classic
local Style=ns.OfflineStyle
function Classic.Primitives(skin,itemFonts)
 local apply,elements={},{}
function apply:Color(color, fallback)
  local c = color or fallback or { 1, 1, 1, 1 }
  if c.r ~= nil then
    return c.r, c.g or 1, c.b or 1, c.a or 1
  end
  return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
end

function apply:Texture(texture, spec)
  local layer = spec.Layer
  if layer == nil then
    layer = texture:GetDrawLayer()
  end
  texture:SetDrawLayer(layer, spec.SubLevel or 0)
  texture:ClearTextureSlice()
  texture:SetTexCoord(0, 1, 0, 1)
  texture:SetHorizTile(false)
  texture:SetVertTile(false)
  texture:SetVertexColor(1, 1, 1, 1)
  texture:SetBlendMode("BLEND")
  texture:SetDesaturated(false)
  texture:SetAlpha(1)

  -- Tiling needs the REPEAT wrap mode on the file or atlas: with the default CLAMP, a texture
  -- tiled past its size repeats its edge pixels in streaks.
  local wrapH = spec.HorizTile and "REPEAT" or nil
  local wrapV = spec.VertTile and "REPEAT" or nil
  if spec.Atlas ~= nil then
    texture:SetAtlas(spec.Atlas, spec.UseAtlasSize == true, nil, nil, wrapH, wrapV)
  elseif spec.Color ~= nil then
    texture:SetColorTexture(self:Color(spec.Color))
  else
    texture:SetTexture(spec.Texture, wrapH, wrapV)
  end

  if spec.SliceMargins ~= nil then
    local m = spec.SliceMargins
    texture:SetTextureSliceMargins(m.Left or 0, m.Top or 0, m.Right or 0, m.Bottom or 0)
    texture:SetTextureSliceMode(Enum.UITextureSliceMode[spec.SliceMode or "Stretched"])
  end
  local coords = spec.TexCoords
  if coords ~= nil then
    texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
  end
  if spec.HorizTile ~= nil then
    texture:SetHorizTile(spec.HorizTile)
  end
  if spec.VertTile ~= nil then
    texture:SetVertTile(spec.VertTile)
  end
  -- A texture's alpha is its vertex color's (Blizzard sets a chat window's alpha with SetAlpha and
  -- reads it back from GetVertexColor, FloatingChatFrame.lua): a tint's alpha and Alpha make one
  -- alpha, their product, set once after the color.
  local tintAlpha = 1
  if spec.VertexColor ~= nil then
    local r, g, b, a = self:Color(spec.VertexColor)
    texture:SetVertexColor(r, g, b)
    tintAlpha = a
  end
  if spec.BlendMode ~= nil then
    texture:SetBlendMode(spec.BlendMode)
  end
  if spec.Desaturated ~= nil then
    texture:SetDesaturated(spec.Desaturated)
  end
  if spec.Alpha ~= nil or tintAlpha ~= 1 then
    texture:SetAlpha(tintAlpha * (spec.Alpha or 1))
  end
end

function apply:TextureAlpha(spec)
  local _, _, _, a = self:Color(spec.VertexColor)
  return a * (spec.Alpha or 1)
end

-- ResetTexture returns a texture to blank, for reuse.
---@param texture Texture
function apply:ResetTexture(texture)
  texture:Hide()
  texture:ClearAllPoints()
  texture:SetSize(0, 0)
  texture:SetTexture(nil)
  texture:ClearTextureSlice()
  texture:SetTexCoord(0, 1, 0, 1)
  texture:SetHorizTile(false)
  texture:SetVertTile(false)
  texture:SetVertexColor(1, 1, 1, 1)
  texture:SetBlendMode("BLEND")
  texture:SetDesaturated(false)
  texture:SetAlpha(1)
end

-- Points anchors region by points. resolve turns a RelativeTo name into a region; points
-- without one are relative to owner.
---@param region Region
---@param points SonataPoint[]
---@param owner Region
---@param resolve? fun(name: string): Region?
function apply:Points(region, points, owner, resolve)
  region:ClearAllPoints()
  for _, p in ipairs(points) do
    local relativeTo = owner
    if p.RelativeTo ~= nil then
      relativeTo = resolve and resolve(p.RelativeTo)
      if relativeTo == nil then
        error("unknown anchor target: " .. tostring(p.RelativeTo))
      end
    end
    region:SetPoint(p.Point, relativeTo, p.RelativePoint or p.Point, p.X or 0, p.Y or 0)
  end
end

-- Inset anchors region to fill owner, inset on each side.
---@param region Region
---@param owner Region
---@param inset? {Left?: number, Right?: number, Top?: number, Bottom?: number}
function apply:Inset(region, owner, inset)
  local i = inset or {}
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", owner, "TOPLEFT", i.Left or 0, -(i.Top or 0))
  region:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -(i.Right or 0), i.Bottom or 0)
end

local STATES = {
  { key = "Normal", setTexture = "SetNormalTexture", setAtlas = "SetNormalAtlas", get = "GetNormalTexture", clear = "ClearNormalTexture" },
  { key = "Highlight", setTexture = "SetHighlightTexture", setAtlas = "SetHighlightAtlas", get = "GetHighlightTexture", clear = "ClearHighlightTexture" },
  { key = "Pushed", setTexture = "SetPushedTexture", setAtlas = "SetPushedAtlas", get = "GetPushedTexture", clear = "ClearPushedTexture" },
  { key = "Disabled", setTexture = "SetDisabledTexture", setAtlas = "SetDisabledAtlas", get = "GetDisabledTexture", clear = "ClearDisabledTexture" },
}

-- ButtonStates applies spec.Normal, spec.Highlight, spec.Pushed and spec.Disabled to a
-- button's state textures. A state given a file, atlas or color draws it; a state with only a
-- tint, coordinates, blend mode, inset or alpha changes the art the button has; false clears
-- the state; a state left out keeps what the button has.
---@param button Button
---@param spec table<string, SonataTexture|false|nil>
function apply:ButtonStates(button, spec)
  for _, state in ipairs(STATES) do
    local s = spec[state.key]
    if s == false then
      button[state.clear](button)
    elseif type(s) == "table" then
      local art = s.Atlas ~= nil or s.Color ~= nil or s.Texture ~= nil
      if s.Atlas ~= nil then
        button[state.setAtlas](button, s.Atlas)
      elseif s.Color ~= nil then
        button[state.setTexture](button, "Interface\\Buttons\\WHITE8X8")
      elseif s.Texture ~= nil then
        button[state.setTexture](button, s.Texture)
      end
      local region = button[state.get](button)
      if region ~= nil and art then
        if s.Atlas == nil then
          region:SetTexCoord(0, 1, 0, 1)
        end
        region:SetVertexColor(1, 1, 1, 1)
        region:SetAlpha(1)
        region:ClearAllPoints()
        region:SetAllPoints(button)
      end
      if region ~= nil then
        local coords = s.TexCoords
        if coords ~= nil then
          region:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
        end
        -- One alpha: the color's times Alpha, after the color (apply:Texture).
        local tint, tintAlpha = s.Color or s.VertexColor, 1
        if tint ~= nil then
          local r, g, b, a = self:Color(tint)
          region:SetVertexColor(r, g, b)
          tintAlpha = a
        end
        if s.BlendMode ~= nil then
          region:SetBlendMode(s.BlendMode)
        end
        if s.Inset ~= nil then
          self:Inset(region, button, s.Inset)
        end
        if s.Alpha ~= nil or tintAlpha ~= 1 then
          region:SetAlpha(tintAlpha * (s.Alpha or 1))
        end
      end
    end
  end
end
local ART_KEYS = { Texture = true, Atlas = true, Color = true }

-- The item button decoration's Blizzard look (ItemButton, ContainerFrameItemButtonTemplate),
-- with the pushed art BetterBags' blank decoration clears.
local ITEM_ICON = { Inset = 0, TexCoords = { 0, 1, 0, 1 } }
local ITEM_HIGHLIGHT = { Texture = "Interface\\Buttons\\ButtonHilight-Square", BlendMode = "ADD" }
local ITEM_PUSHED = { Texture = "", BlendMode = "BLEND" }
local ITEM_UPGRADE = { Atlas = "bags-greenarrow", Scale = 1 }
local ITEM_COUNT = { Font = { Object = "NumberFontNormal" }, Points = { { Point = "BOTTOMRIGHT", X = -5, Y = 2 } } }
local ITEM_LEVEL = { Font = { Object = "NumberFontNormal" } }
-- A specialized bag's glyph in its empty slots (BetterBags' BetterBagsFamilyIcon, frames/item.lua) is white art: drawn
-- white at 0.4, a hint of the bag's type on Blizzard's dark slot.
local ITEM_FAMILY_ICON = { Color = { 1, 1, 1, 0.4 } }
local QUEST_BORDER = "Interface\\Common\\WhiteIconFrame"

-- PanelTabButtonTemplate's and BetterBags' Classic tab template's art, fonts and height, and
-- the text offsets PanelTemplates_SelectTab uses for a template without its own.
local TAB_ART = { "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive",
  "LeftHighlight", "MiddleHighlight", "RightHighlight" }
local TAB_IDLE = { "Left", "Middle", "Right" }
local TAB_ACTIVE = { "LeftActive", "MiddleActive", "RightActive" }
local TAB_STATES = { normal = true, selected = true, drop = true }
local TAB_FONT = { Object = "GameFontNormalSmall" }
local TAB_HIGHLIGHT_FONT = { Object = "GameFontHighlightSmall" }
local TAB_HEIGHT = 32

-- InputBoxVisualTemplate's art, and SearchBoxTemplate's (InputBoxInstructionsTemplate's) text
-- font, instruction text and text insets.
local INPUT_ART = { "Left", "Middle", "Right" }
local SEARCH_CAPS = { "Left", "Right" }
local SEARCH_FONT = { Object = "GameFontHighlightSmall" }
local SEARCH_INSTRUCTIONS = { Object = "GameFontDisableSmall", Color = { 0.35, 0.35, 0.35, 1 } }
local SEARCH_INSETS = { Left = 16, Right = 20, Top = 0, Bottom = 0 }

-- The bag menu button's portrait (Interface\Containerframe\Bagslots2x), drawn at OVERLAY 7.
local BAG_PORTRAIT = { Texture = "Interface\\Containerframe\\Bagslots2x", TexCoords = { 0, 0.2, 0, 1 },
  Width = 48, Height = 60, Layer = "OVERLAY", SubLevel = 7 }
local BAG_HIGHLIGHT = { Texture = "Interface\\Containerframe\\Bagslots2x", TexCoords = { 0.2, 0.3992, 0, 1 },
  Width = 48, Height = 60, X = 2, Layer = "OVERLAY", SubLevel = 7 }

-- withDefaults returns spec with every key it leaves out taken from default. A spec that says
-- what to draw (a file, atlas or color) takes none of the default's.
---@param spec? table
---@param default table
---@return table
local function withDefaults(spec, default)
  if type(spec) ~= "table" then
    return default
  end
  local ownArt = false
  for key in pairs(ART_KEYS) do
    if spec[key] ~= nil then
      ownArt = true
    end
  end
  local merged = {}
  for k, v in pairs(default) do
    if not (ownArt and ART_KEYS[k]) then
      merged[k] = v
    end
  end
  for k, v in pairs(spec) do
    merged[k] = v
  end
  return merged
end

-- insetOf reads an inset as one number for every side or { Left, Right, Top, Bottom }.
---@param value? number|table
---@return {Left: number, Right: number, Top: number, Bottom: number}
local function insetOf(value)
  if type(value) == "number" then
    return { Left = value, Right = value, Top = value, Bottom = value }
  end
  local i = type(value) == "table" and value or {}
  return { Left = i.Left or 0, Right = i.Right or 0, Top = i.Top or 0, Bottom = i.Bottom or 0 }
end

---@param frame Frame
---@return table
local function skinOf(frame)
  local skin = frame.sonataSkin
  if skin == nil then
    skin = {}
    frame.sonataSkin = skin
  end
  return skin
end

-- strip hides the named template regions by alpha, or gives them back the alpha they had.
---@param frame Frame
---@param keys string[]
---@param on boolean
local function strip(frame, keys, on)
  local saved = frame.sonataStripped
  if saved == nil then
    saved = {}
    frame.sonataStripped = saved
  end
  for _, key in ipairs(keys) do
    local region = frame[key]
    if region ~= nil then
      if on then
        if saved[key] == nil then
          saved[key] = region:GetAlpha()
        end
        region:SetAlpha(0)
      elseif saved[key] ~= nil then
        region:SetAlpha(saved[key])
        saved[key] = nil
      end
    end
  end
end

-- fill draws spec as a texture of frame, or hides it.
---@param frame Frame
---@param spec? table
---@param key string
---@param layer DrawLayer
---@param sublevel number
---@return Texture?
local function fill(frame, spec, key, layer, sublevel)
  local skin = frame.sonataSkin
  if type(spec) ~= "table" then
    if skin ~= nil and skin[key] ~= nil then
      skin[key]:Hide()
    end
    return nil
  end
  skin = skinOf(frame)
  local texture = skin[key]
  if texture == nil then
    texture = frame:CreateTexture(nil, layer, nil, sublevel)
    skin[key] = texture
  end
  apply:Texture(texture, setmetatable({ Layer = spec.Layer or layer, SubLevel = spec.SubLevel or sublevel }, { __index = spec }))
  if spec.Points ~= nil then
    apply:Points(texture, spec.Points, frame)
  else
    apply:Inset(texture, frame, insetOf(spec.Inset))
  end
  if spec.Height ~= nil then
    texture:SetHeight(spec.Height)
  end
  texture:Show()
  return texture
end

---@param frame Frame
---@param color? SonataColor
local function setEdgeColor(frame, color)
  local skin = frame.sonataSkin
  if skin == nil or skin.edges == nil then
    return
  end
  for _, edge in ipairs(skin.edges) do
    edge:SetColorTexture(apply:Color(color, { 0, 0, 0, 1 }))
  end
end

---@param frame Frame
---@return boolean
local function hasEdges(frame)
  local skin = frame.sonataSkin
  return skin ~= nil and skin.edges ~= nil and skin.edges[1]:IsShown()
end

-- placeLines lays four lines (top, bottom, left, right) round frame, inset per side (negative is outside), size thick.
---@param frame Frame
---@param lines Texture[]
---@param size number
---@param i {Left: number, Right: number, Top: number, Bottom: number}
local function placeLines(frame, lines, size, i)
  local top, bottom, left, right = lines[1], lines[2], lines[3], lines[4]
  top:ClearAllPoints()
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", i.Left, -i.Top)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -i.Right, -i.Top)
  top:SetHeight(size)
  bottom:ClearAllPoints()
  bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", i.Left, i.Bottom)
  bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -i.Right, i.Bottom)
  bottom:SetHeight(size)
  left:ClearAllPoints()
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", i.Left, -i.Top)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", i.Left, i.Bottom)
  left:SetWidth(size)
  right:ClearAllPoints()
  right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -i.Right, -i.Top)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -i.Right, i.Bottom)
  right:SetWidth(size)
end

-- edges draws a pixel border of four textures around frame (inset per side; negative is
-- outside), or hides it.
---@param frame Frame
---@param spec? {Color?: SonataColor, EdgeSize?: number, Inset?: number|table}
local function edges(frame, spec)
  local skin = frame.sonataSkin
  if type(spec) ~= "table" then
    if skin ~= nil and skin.edges ~= nil then
      for _, edge in ipairs(skin.edges) do
        edge:Hide()
      end
    end
    return
  end
  skin = skinOf(frame)
  if skin.edges == nil then
    skin.edges = {}
    for i = 1, 4 do
      skin.edges[i] = frame:CreateTexture(nil, "BORDER", nil, 7)
    end
  end
  placeLines(frame, skin.edges, spec.EdgeSize or 1, insetOf(spec.Inset))
  for _, edge in ipairs(skin.edges) do
    edge:Show()
  end
  setEdgeColor(frame, spec.Color)
end

-- lengthOf rounds a length (a line's thickness) with BetterBags Next's rounding when it is in use (whole pixels, never
-- fewer than one); signedLengthOf rounds a ring's offset the same way, its sign kept: rounded as an offset it fell to
-- nothing on a coarse grid while its line kept its pixel, all three lines on one row (found in review).
---@param region ScriptRegion
---@param units number
---@param snap? SonataItemSnap
---@return number
local function lengthOf(region, units, snap)
  return snap ~= nil and snap.Length(region, units) or units
end

---@param region ScriptRegion
---@param units number
---@param snap? SonataItemSnap
---@return number
local function signedLengthOf(region, units, snap)
  if units == 0 then
    return 0
  end
  local n = lengthOf(region, math.abs(units), snap)
  return units < 0 and -n or n
end

-- insideEdge is how far in from a decoration's sides its backdrop's border and every ring inside it reach (an Inset of
-- "Edge": the icon, the hover and pushed fills just inside them, as ElvUI's SetInside puts them), from the same rounded
-- lines the border and its outlines are drawn with, so no pixel's gap or overlap shows at any pixel ratio. No border: 0.
---@param decoration Frame
---@param backdrop? table
---@param snap? SonataItemSnap
---@return {Left: number, Right: number, Top: number, Bottom: number}
local function insideEdge(decoration, backdrop, snap)
  if backdrop == nil or (backdrop.BorderColor == nil and backdrop.EdgeSize == nil) then
    return insetOf(0)
  end
  local depth = lengthOf(decoration, backdrop.EdgeSize or 1, snap)
  for _, outline in ipairs(type(backdrop.Outlines) == "table" and backdrop.Outlines or {}) do
    local off = outline.Offset or 0
    if off < 0 then
      depth = math.max(depth, -signedLengthOf(decoration, off, snap) + lengthOf(decoration, outline.EdgeSize or 1, snap))
    end
  end
  local base = insetOf(backdrop.BorderInset)
  local function at(units)
    return (snap ~= nil and snap.Offset(decoration, units) or units) + depth
  end
  return { Left = at(base.Left), Right = at(base.Right), Top = at(base.Top), Bottom = at(base.Bottom) }
end

-- outlines draws a backdrop's Outlines round its border: for each, a ring of four lines, its outer side Offset outside
-- the border (inside for less than 0), EdgeSize thick, in its Color (black unless given), as a window backdrop's
-- (sonata/decoration.lua); the rings a style no longer has are hidden. ElvUI's black lines inside and outside every edge
-- outside its pixel mode (General/Toolkit.lua, SetTemplate).
---@param frame Frame
---@param list? table[]
---@param borderInset? number|table The border's own Inset, which the rings are measured from.
---@param snap? SonataItemSnap BetterBags Next's rounding: offsets and sizes rounded as lengths, the base as an offset.
local function outlines(frame, list, borderInset, snap)
  local skin = frame.sonataSkin
  local count = type(list) == "table" and #list or 0
  if count == 0 and (skin == nil or skin.outlines == nil) then
    return
  end
  skin = skinOf(frame)
  skin.outlines = skin.outlines or {}
  local base = insetOf(borderInset)
  for n = 1, count do
    local outline = list[n]
    local ring = skin.outlines[n]
    if ring == nil then
      ring = {}
      for i = 1, 4 do
        ring[i] = frame:CreateTexture(nil, "BORDER", nil, 7)
      end
      skin.outlines[n] = ring
    end
    local off = signedLengthOf(frame, outline.Offset or 0, snap)
    local function at(units)
      return (snap ~= nil and snap.Offset(frame, units) or units) - off
    end
    placeLines(frame, ring, lengthOf(frame, outline.EdgeSize or 1, snap),
      { Left = at(base.Left), Right = at(base.Right), Top = at(base.Top), Bottom = at(base.Bottom) })
    for _, line in ipairs(ring) do
      line:SetColorTexture(apply:Color(outline.Color, { 0, 0, 0, 1 }))
      line:Show()
    end
  end
  for n = count + 1, #skin.outlines do
    for _, line in ipairs(skin.outlines[n]) do
      line:Hide()
    end
  end
end


-- captureRegion records everything a style can change on a template region.
---@param region Texture
---@return table
local function captureRegion(region)
  local points = {}
  for i = 1, region:GetNumPoints() do
    points[i] = { region:GetPoint(i) }
  end
  local layer, sublevel = region:GetDrawLayer()
  return {
    texture = region:GetTexture(),
    atlas = region:GetAtlas(),
    coords = { region:GetTexCoord() },
    color = { region:GetVertexColor() },
    blend = region:GetBlendMode(),
    alpha = region:GetAlpha(),
    layer = layer,
    sublevel = sublevel,
    desaturated = region:IsDesaturated(),
    horizTile = region:GetHorizTile(),
    vertTile = region:GetVertTile(),
    width = region:GetWidth(),
    height = region:GetHeight(),
    points = points,
  }
end

-- restoreRegion puts back what captureRegion recorded. An atlas is set after the coordinates
-- are reset and keeps its own (Blizzard's FrameCloneManager does the same).
---@param region Texture
---@param saved table
local function restoreRegion(region, saved)
  region:ClearTextureSlice()
  region:SetTexCoord(0, 1, 0, 1)
  if saved.atlas ~= nil then
    region:SetAtlas(saved.atlas)
  else
    region:SetTexture(saved.texture)
    region:SetTexCoord(unpack(saved.coords))
  end
  region:SetVertexColor(unpack(saved.color))
  region:SetBlendMode(saved.blend)
  region:SetAlpha(saved.alpha)
  region:SetDrawLayer(saved.layer, saved.sublevel)
  region:SetDesaturated(saved.desaturated)
  region:SetHorizTile(saved.horizTile)
  region:SetVertTile(saved.vertTile)
  region:SetSize(saved.width, saved.height)
  region:ClearAllPoints()
  for _, p in ipairs(saved.points) do
    region:SetPoint(p[1], p[2], p[3], p[4], p[5])
  end
end

-- styleRegion applies spec to a template region (recording it the first time), or puts the
-- region back when spec is nil.
---@param owner table
---@param key string
---@param region? Texture
---@param spec? table
---@param anchor Region
local function styleRegion(owner, key, region, spec, anchor)
  if region == nil then
    return
  end
  owner.sonataRegions = owner.sonataRegions or {}
  local saved = owner.sonataRegions[key]
  if type(spec) == "table" then
    if saved == nil then
      owner.sonataRegions[key] = captureRegion(region)
    end
    apply:Texture(region, spec)
    if spec.Points ~= nil then
      apply:Points(region, spec.Points, anchor)
    end
    if spec.Width ~= nil and spec.Height ~= nil then
      region:SetSize(spec.Width, spec.Height)
    elseif spec.Height ~= nil then
      region:SetHeight(spec.Height)
    end
  elseif saved ~= nil then
    restoreRegion(region, saved)
    owner.sonataRegions[key] = nil
  end
end


 local function itemText(text)Style.Font(text,(itemFonts or skin.classic.fonts)[text.offlineFontRole or 'itemCount'])end
 local function styleCountdown()end -- no unverified/live cooldown control exists offline
 local function drawFamilyIcon()end -- bank cache has no evidenced specialization glyph
 local function snapAnchors(region)
  local snap = elements.itemSnap
  local points = {}
  for i = 1, region:GetNumPoints() do
    points[i] = { region:GetPoint(i) }
  end
  region:ClearAllPoints()
  local q = snap.Text(region)
  for _, p in ipairs(points) do
    region:SetPoint(p[1], p[2], p[3], snap.Offset(region, p[4] or 0) + q, snap.Offset(region, p[5] or 0) + q)
  end
end
 elements.itemSnap=nil
function elements:StyleItemButton(decoration, style)
  decoration.sonataItemStyle = style
  local snap = self.itemSnap
  decoration.sonataSnapUnit = snap ~= nil and snap.Unit(decoration) or nil
  local backdrop = type(style.Backdrop) == "table" and style.Backdrop or nil
  local icon = decoration.icon or decoration.IconTexture
  if icon ~= nil then
    local iconStyle = withDefaults(style.Icon, ITEM_ICON)
    icon:ClearAllPoints()
    if iconStyle.Inset == "Edge" then
      local i = insideEdge(decoration, backdrop, snap)
      icon:SetPoint("TOPLEFT", decoration, "TOPLEFT", i.Left, -i.Top)
      icon:SetPoint("BOTTOMRIGHT", decoration, "BOTTOMRIGHT", -i.Right, i.Bottom)
    else
      local inset = iconStyle.Inset or 0
      if snap ~= nil then
        inset = snap.Offset(icon, inset)
      end
      if inset == 0 then
        icon:SetAllPoints(decoration)
      else
        icon:SetPoint("TOPLEFT", decoration, "TOPLEFT", inset, -inset)
        icon:SetPoint("BOTTOMRIGHT", decoration, "BOTTOMRIGHT", -inset, inset)
      end
    end
    local coords = iconStyle.TexCoords
    icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
  end

  -- A state fill inset "Edge" sits just inside the border and its inner rings, as the icon does.
  local states = { Highlight = withDefaults(style.Highlight, ITEM_HIGHLIGHT), Pushed = withDefaults(style.Pushed, ITEM_PUSHED) }
  for key, state in pairs(states) do
    if type(state) == "table" and state.Inset == "Edge" then
      local copy = {}
      for k, v in pairs(state) do
        copy[k] = v
      end
      copy.Inset = insideEdge(decoration, backdrop, snap)
      states[key] = copy
    end
  end
  apply:ButtonStates(decoration, states)

  -- A fill of a color, or of art (an atlas or a file, tinted by VertexColor).
  local drawn = backdrop ~= nil and (backdrop.Color ~= nil or backdrop.Texture ~= nil or backdrop.Atlas ~= nil)
  fill(decoration, drawn and { Color = backdrop.Color, Texture = backdrop.Texture, Atlas = backdrop.Atlas,
    TexCoords = backdrop.TexCoords, VertexColor = backdrop.VertexColor, Alpha = backdrop.Alpha,
    BlendMode = backdrop.BlendMode, Inset = backdrop.Inset } or nil, "fill", "BACKGROUND", -8)
  local bordered = backdrop ~= nil and (backdrop.BorderColor ~= nil or backdrop.EdgeSize ~= nil)
  edges(decoration, bordered and { Color = backdrop.BorderColor, EdgeSize = backdrop.EdgeSize, Inset = backdrop.BorderInset } or nil)
  outlines(decoration, bordered and backdrop.Outlines or nil, bordered and backdrop.BorderInset or nil, snap)
  -- What its last draw put on the edge is its draw's: a style applied without a draw must leave it (BetterBags Next styles
  -- a button again on a new pixel grid, right after its first draw).
  if style.QualityBorder == "Backdrop" and decoration.sonataEdgeDrawn ~= nil then
    setEdgeColor(decoration, decoration.sonataEdgeDrawn)
  end
  local skin = decoration.sonataSkin
  if snap ~= nil and skin ~= nil then
    if skin.fill ~= nil and skin.fill:IsShown() then
      snapAnchors(skin.fill)
    end
    local function snapLines(lines)
      for i, edge in ipairs(lines) do
        if edge:IsShown() then
          snapAnchors(edge)
          if i <= 2 then
            edge:SetHeight(snap.Length(edge, edge:GetHeight()))
          else
            edge:SetWidth(snap.Length(edge, edge:GetWidth()))
          end
        end
      end
    end
    snapLines(skin.edges or {})
    for _, ring in ipairs(skin.outlines or {}) do
      snapLines(ring)
    end
  end

  -- An empty slot's own art (retail's: Classic's is drawn as its icon, EmptySlotArt); Blizzard's when the style has none.
  styleRegion(decoration, "EmptySlot", decoration.ItemSlotBackground, style.EmptySlot, decoration)
  drawFamilyIcon(decoration, style)

  local upgrade = decoration.UpgradeIcon
  if upgrade ~= nil then
    local spec = withDefaults(style.UpgradeIcon, ITEM_UPGRADE)
    if spec.Atlas ~= nil then
      upgrade:SetAtlas(spec.Atlas, true)
    else
      upgrade:SetTexture(spec.Texture)
    end
    upgrade:SetScale(spec.Scale or 1)
    if snap ~= nil then
      -- On its own grid, its scale included.
      upgrade:SetSize(snap.Length(upgrade, upgrade:GetWidth()), snap.Length(upgrade, upgrade:GetHeight()))
    end
  end

  local count = decoration.Count
  if count ~= nil then
    local spec = withDefaults(style.Count, ITEM_COUNT)
    itemText(count, spec.Font)
    apply:Points(count, spec.Points, decoration)
    if snap ~= nil then
      snapAnchors(count)
    end
  end

  -- Its color is its draw's (the item level colors), and a style applied without a draw must leave it.
  local level = decoration.ItemLevelText
  if level ~= nil then
    local r, g, b, a = level:GetTextColor()
    itemText(level, withDefaults(style.ItemLevel, ITEM_LEVEL).Font)
    level:SetTextColor(r, g, b, a)
  end

  styleCountdown(decoration, style.Countdown)
end

local function artBorder(border, spec, color)
  if spec.Atlas ~= nil then
    border:SetAtlas(spec.Atlas)
  else
    border:SetTexture(spec.Texture)
  end
  border:SetBlendMode(spec.BlendMode or "BLEND")
  border:SetTexCoord(0, 1, 0, 1)
  local r, g, b, a = apply:Color(color)
  border:SetVertexColor(r, g, b, a * (spec.Alpha or 1))
  border:Show()
end

-- DrawItemQuality shows an item's quality on a decoration whose style draws it (on its
-- backdrop border, or on the icon's border in the style's art) and returns true; it returns false for
-- BetterBags' own quality glow.
---@param decoration ItemButton
---@param color? SonataColor The quality color, nil for none.
---@param quality? number The item's quality, for colors the style overrides.
---@return boolean
function elements:DrawItemQuality(decoration, color, quality)
  local style = decoration.sonataItemStyle
  if style == nil then
    return false
  end
  decoration.sonataEdgeDrawn = nil
  local override = quality ~= nil and style.QualityColors ~= nil and style.QualityColors[quality] or nil
  if type(style.QualityBorder) == "table" then
    local border = decoration.IconBorder
    if border == nil then
      return false
    end
    if override or color then
      artBorder(border, style.QualityBorder, override or color)
    else
      border:Hide()
    end
    return true
  end
  if style.QualityBorder ~= "Backdrop" or not hasEdges(decoration) then
    return false
  end
  if decoration.IconBorder ~= nil then
    decoration.IconBorder:Hide()
  end
  local backdrop = type(style.Backdrop) == "table" and style.Backdrop or {}
  decoration.sonataEdgeDrawn = override or color
  setEdgeColor(decoration, override or color or backdrop.BorderColor)
  return true
end

local function bagArt(texture, spec, owner)
  apply:Texture(texture, spec)
  texture:SetSize(spec.Width, spec.Height)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", owner, "CENTER", spec.X or 0, spec.Y or 0)
end

-- StyleBagButton sizes the bag menu button (Size, or Width and Height), draws its portrait
-- and hover art (false hides either), and gives the button its own state art (States: Normal,
-- Highlight, Pushed, Disabled; a state left out is cleared).
---@param button Button
---@param style table
function elements:StyleBagButton(button, style)
  local size = style.Size or 40
  button:SetSize(style.Width or size, style.Height or size)
  if button.portrait ~= nil then
    if style.Portrait == false then
      button.portrait:Hide()
    else
      bagArt(button.portrait, withDefaults(style.Portrait, BAG_PORTRAIT), button)
      button.portrait:Show()
    end
  end
  if button.highlightTex ~= nil then
    if style.Highlight == false then
      button.highlightTex:Hide()
    else
      local alpha = button.highlightTex:GetAlpha()
      bagArt(button.highlightTex, withDefaults(style.Highlight, BAG_HIGHLIGHT), button)
      button.highlightTex:SetAlpha(alpha)
      button.highlightTex:Show()
    end
  end
  local states = type(style.States) == "table" and style.States or {}
  apply:ButtonStates(button, {
    Normal = states.Normal or false,
    Highlight = states.Highlight or false,
    Pushed = states.Pushed or false,
    Disabled = states.Disabled or false,
  })
end



 function apply:Font(widget)Style.Font(widget,skin.classic.fonts[widget.offlineFontRole])end
 local function tabFonts(button)
  Style.Font(button.Text,skin.classic.fonts[button.sonataTabState=='selected' and 'tabSelected' or 'tab'])
 end
function elements:StyleTab(decoration, style)
  decoration.sonataTabStyle = style
  local flat = style.Art == "Flat"
  strip(decoration, TAB_ART, flat)
  fill(decoration, flat and style.Background or nil, "fill", "BACKGROUND", -8)
  edges(decoration, flat and style.Border or nil)
  local selected = flat and type(style.Selected) == "table" and style.Selected or nil
  fill(decoration, selected and selected.Background or nil, "selectedFill", "BACKGROUND", -7)
  local bar = selected and selected.Bar
  if type(bar) == "table" then
    fill(decoration, setmetatable({
      Points = bar.Points or { { Point = "TOPLEFT", X = 1, Y = -2 }, { Point = "TOPRIGHT", X = -1, Y = -2 } },
    }, { __index = bar }), "bar", "OVERLAY", 6)
  else
    fill(decoration, nil, "bar", "OVERLAY", 6)
  end
  fill(decoration, flat and style.Hover or nil, "hover", "HIGHLIGHT", 0)
  decoration:SetHeight(style.Height or TAB_HEIGHT)
  self:SetTabState(decoration, decoration.sonataTabState or "normal")
end

-- SetTabState shows a tab as normal, selected, or a drop target (a section dragged over it,
-- which can be the selected tab).
---@param decoration Button
---@param state "normal"|"selected"|"drop"
function elements:SetTabState(decoration, state)
  if not TAB_STATES[state] then
    error("unknown tab state: " .. tostring(state))
  end
  local style = decoration.sonataTabStyle or {}
  local stored = decoration.sonataTabState or "normal"
  local selected = state == "selected" or (state == "drop" and stored == "selected")
  local active = state ~= "normal"
  for _, key in ipairs(TAB_IDLE) do
    if decoration[key] ~= nil then
      decoration[key]:SetShown(not selected)
    end
  end
  for _, key in ipairs(TAB_ACTIVE) do
    if decoration[key] ~= nil then
      decoration[key]:SetShown(active)
    end
  end

  local skin = decoration.sonataSkin
  if skin ~= nil then
    local selectedStyle = style.Art == "Flat" and type(style.Selected) == "table" and style.Selected or nil
    if skin.selectedFill ~= nil then
      skin.selectedFill:SetShown(active and selectedStyle ~= nil and selectedStyle.Background ~= nil)
    end
    if skin.bar ~= nil then
      skin.bar:SetShown(active and selectedStyle ~= nil and selectedStyle.Bar ~= nil)
    end
    local border = style.Art == "Flat" and type(style.Border) == "table" and style.Border or nil
    if border ~= nil then
      local selectedBorder = active and selectedStyle ~= nil and type(selectedStyle.Border) == "table"
        and selectedStyle.Border or nil
      setEdgeColor(decoration, (selectedBorder or border).Color)
    end
  end

  if state == "drop" then
    return
  end
  decoration.sonataTabState = state
  local offset
  local font = style.Font or TAB_FONT
  if state == "selected" then
    offset = style.SelectedTextOffset or { X = decoration.selectedTextX or 0, Y = decoration.selectedTextY or -3 }
    tabFonts(decoration, style.SelectedFont or font, style.SelectedFont or style.HighlightFont or (style.Font == nil and TAB_HIGHLIGHT_FONT or nil))
  else
    offset = style.TextOffset or { X = decoration.deselectedTextX or 0, Y = decoration.deselectedTextY or 2 }
    decoration:Enable()
    tabFonts(decoration, font, style.HighlightFont or (style.Font == nil and TAB_HIGHLIGHT_FONT or nil))
  end
  if decoration.Text ~= nil then
    decoration.Text:ClearAllPoints()
    decoration.Text:SetPoint("CENTER", decoration, "CENTER", offset.X or 0, offset.Y or 0)
  end
end


function elements:StyleSearchBox(box, style)
  strip(box, INPUT_ART, style.Strip == true)
  if style.Strip ~= true then
    strip(box, SEARCH_CAPS, style.HideCaps == true)
  end
  styleRegion(box, "Middle", box.Middle, style.Middle, box)

  local icon = box.searchIcon
  if icon ~= nil then
    strip(box, { "searchIcon" }, style.SearchIcon == false)
    styleRegion(box, "searchIcon", icon, style.SearchIcon, box)
  end
  local clear = box.clearButton
  if clear ~= nil and clear.Icon ~= nil then
    local clearStyle = type(style.ClearButton) == "table" and style.ClearButton or nil
    styleRegion(clear, "Icon", clear.Icon, clearStyle and clearStyle.Icon, clear)
  end

  fill(box, style.Background, "fill", "BACKGROUND", -8)
  edges(box, style.Border)
  apply:Font(box, style.Font or SEARCH_FONT)
  local instructions = box.Instructions
  if instructions ~= nil then
    apply:Font(instructions, style.Instructions or SEARCH_INSTRUCTIONS)
    if style.InstructionsPoints ~= nil then
      if box.sonataInstructionPoints == nil then
        local points = {}
        for i = 1, instructions:GetNumPoints() do
          points[i] = { instructions:GetPoint(i) }
        end
        box.sonataInstructionPoints = points
      end
      apply:Points(instructions, style.InstructionsPoints, box)
    elseif box.sonataInstructionPoints ~= nil then
      instructions:ClearAllPoints()
      for _, p in ipairs(box.sonataInstructionPoints) do
        instructions:SetPoint(p[1], p[2], p[3], p[4], p[5])
      end
      box.sonataInstructionPoints = nil
    end
  end
  local insets = insetOf(style.TextInsets or SEARCH_INSETS)
  box:SetTextInsets(insets.Left, insets.Right, insets.Top, insets.Bottom)
end


 return {apply=apply,elements=elements,fill=fill,edges=edges,withDefaults=withDefaults}
end

local pieces={
 {'TopLeftCorner','TOPLEFT'}, {'TopRightCorner','TOPRIGHT',true},
 {'BottomLeftCorner','BOTTOMLEFT',false,true}, {'BottomRightCorner','BOTTOMRIGHT',true,true},
 {'TopEdge','TOPLEFT','TOPRIGHT','TopLeftCorner','TopRightCorner'},
 {'BottomEdge','BOTTOMLEFT','BOTTOMRIGHT','BottomLeftCorner','BottomRightCorner'},
 {'LeftEdge','TOPLEFT','BOTTOMLEFT','TopLeftCorner','BottomLeftCorner'},
 {'RightEdge','TOPRIGHT','BOTTOMRIGHT','TopRightCorner','BottomRightCorner'}, {'Center'}
}
-- Independent owned placement from the extracted NineSlice declarations/rules.
-- It receives admitted plain data, never calls a named layout getter or callbacks.
function Classic.NineSlice(owner,layout)
 for i,p in ipairs(pieces)do
  local spec=layout[p[1]]
  if spec then
   local t=owner[p[1]]
   if not t then t=owner:CreateTexture(nil,spec.layer or 'BORDER',nil,spec.subLevel);owner[p[1]]=t end
   t:ClearAllPoints()
   if i<=4 then t:SetPoint(spec.point or p[2],owner,spec.relativePoint or p[2],spec.x or 0,spec.y or 0)
   elseif i<=8 then
    t:SetPoint(p[2],owner[p[4]],p[3],spec.x or 0,spec.y or 0)
    t:SetPoint(p[3],owner[p[5]],p[2],spec.x1 or 0,spec.y1 or 0)
   else
    t:SetPoint('TOPLEFT',owner.TopLeftCorner,'BOTTOMRIGHT',spec.x or 0,spec.y or 0)
    t:SetPoint('BOTTOMRIGHT',owner.BottomRightCorner,'TOPLEFT',spec.x1 or 0,spec.y1 or 0)
   end
   local mirror=spec.mirrorLayout;if mirror==nil then mirror=layout.mirrorLayout end
   local h=mirror and (i==2 or i==4 or i==8);local v=mirror and (i==3 or i==4 or i==6)
   t:SetTexCoord(h and 1 or 0,h and 0 or 1,v and 1 or 0,v and 0 or 1)
   local info=spec.atlas and C_Texture.GetAtlasInfo(spec.atlas)
   t:SetHorizTile(info and info.tilesHorizontally or false);t:SetVertTile(info and info.tilesVertically or false)
   if info then t:SetAtlas(spec.atlas,true);t:SetSize(info.width,info.height)end
   t:SetVertexColor(1,1,1,1);t:SetAlpha(1);t:Show()
  end
 end
 if layout.disableSharpening then
  for _,p in ipairs(pieces)do local t=owner[p[1]];if not t then t=owner:CreateTexture();owner[p[1]]=t end;t:SetSnapToPixelGrid(false);t:SetTexelSnappingBias(0)end
 end
end

local function frame(parent)local f=CreateFrame('Frame',nil,parent);f:EnableMouse(false);return f end
local function inset(t,owner,left,right,top,bottom)
 t:ClearAllPoints();t:SetPoint('TOPLEFT',owner,'TOPLEFT',left or 0,-(top or 0));t:SetPoint('BOTTOMRIGHT',owner,'BOTTOMRIGHT',-(right or 0),bottom or 0)
end
local function texture(parent,layer,sub)return parent:CreateTexture(nil,layer or 'ARTWORK',nil,sub)end
-- Backdrop's legacy edge-file UV format, expressed independently as an eight-column
-- strip. No BackdropTemplateMixin/global callbacks or native template construction.
function Classic.Backdrop(owner,spec,opacity)
 owner.parts=owner.parts or {}
 for _,t in pairs(owner.parts)do t:Hide()end
 if not spec then return end
 local edge=spec.EdgeSize and spec.EdgeSize>0 and spec.EdgeSize or 39
 local scale=owner:GetEffectiveScale();local w,h=owner:GetWidth(),owner:GetHeight()
 local rx=math.max(0,w/edge*scale-2-.0625);local ry=math.max(0,h/edge*scale-2-.0625)
 local function part(name,layer)
  local t=owner.parts[name];if not t then t=texture(owner,layer);owner.parts[name]=t end
  t:ClearAllPoints();t:SetSize(edge,edge);t:SetBlendMode('BLEND');t:SetAlpha(1);return t
 end
 if spec.EdgeFile or spec.BgFile then
  for i,p in ipairs(pieces)do if i<=8 then
   local t=part(p[1],'BORDER');t:SetTexture(spec.EdgeFile,spec.TileEdge~=false,spec.TileEdge~=false)
   if i<=4 then
    t:SetPoint(p[2],owner,p[2],0,0)
    local x=(i+3+.0625)/8;local x1=(i+3+.9375)/8;t:SetTexCoord(x,.0625,x,.9375,x1,.0625,x1,.9375)
   else
    t:SetPoint(p[2],owner.parts[p[4]],p[3],0,0);t:SetPoint(p[3],owner.parts[p[5]],p[2],0,0)
    if i<=6 then local x=(i-3+.0625)/8;local x1=(i-3+.9375)/8;t:SetTexCoord(x,rx,x1,rx,x,.0625,x1,.0625)
    else local x=(i-7+.0625)/8;local x1=(i-7+.9375)/8;t:SetTexCoord(x,.0625,x,ry,x1,.0625,x1,ry)end
   end
   local c=spec.BorderColor or {1,1,1,1};t:SetVertexColor(c[1],c[2],c[3],(c[4] or 1)*(spec.BorderOpacity and opacity or 1));t:Show()
  end end
 end
 if spec.BgFile or spec.EdgeFile then
  local t=part('Center','BACKGROUND');local i=spec.Insets or {}
  -- Backdrop anchors its center between its corner pieces, not to the owner.
  local x,y,x1,y1=0,0,0,0
  if spec.BgFile then x=-edge+(i.Left or 0);y=edge-(i.Top or 0);x1=edge-(i.Right or 0);y1=-edge+(i.Bottom or 0)end
  t:ClearAllPoints();t:SetPoint('TOPLEFT',owner.parts.TopLeftCorner,'BOTTOMRIGHT',x,y);t:SetPoint('BOTTOMRIGHT',owner.parts.BottomRightCorner,'TOPLEFT',x1,y1)
  local divisor=spec.TileSize and spec.TileSize~=0 and spec.TileSize or edge
  local x,y=spec.Tile and w/divisor*scale or 1,spec.Tile and h/divisor*scale or 1
  t:SetTexture(spec.BgFile,spec.Tile,spec.Tile);t:SetTexCoord(0,0,0,y,x,0,x,y)
  local c=spec.Color or {1,1,1,1};t:SetVertexColor(c[1],c[2],c[3],(c[4] or 1)*(spec.Opacity~=false and opacity or 1));t:Show()
 end
end


-- Exact wowf SimplePanelTemplate passive graph (5B frozen client); no template
-- inheritance, frame scripts, globals or stock search/index lifecycle is reused.
local SIMPLE_SEARCH_LAYOUT={mirrorLayout=true,
 TopLeftCorner={atlas='UI-Frame-SimpleMetal-CornerTopLeft',x=-5,y=0},TopRightCorner={atlas='UI-Frame-SimpleMetal-CornerTopLeft',x=2,y=0},
 BottomLeftCorner={atlas='UI-Frame-SimpleMetal-CornerTopLeft',x=-5,y=-3},BottomRightCorner={atlas='UI-Frame-SimpleMetal-CornerTopLeft',x=2,y=-3},
 TopEdge={atlas='_UI-Frame-SimpleMetal-EdgeTop'},BottomEdge={atlas='_UI-Frame-SimpleMetal-EdgeTop'},LeftEdge={atlas='!UI-Frame-SimpleMetal-EdgeLeft'},RightEdge={atlas='!UI-Frame-SimpleMetal-EdgeLeft'}}
function Classic.PaintSearchOverlay(owner,skin)
 local spec=skin.classic.search;local p=Classic.Primitives(skin);owner.overlayArt=owner.overlayArt or {}
 for _,t in pairs(owner.overlayArt)do t:Hide()end
 if owner.offlineFill then owner.offlineFill:Hide()end
 if owner.nineSlice then owner.nineSlice:Hide()end
 owner.fill:Hide()
 local template=type(spec.Template)=='table' and spec.Template
 if template and template.Name=='BetterBagsSearchPanelTemplate'then
  owner.fill:SetDrawLayer('BACKGROUND',-6);owner.fill:SetTexture('Interface\\FrameGeneral\\UI-Background-Rock','REPEAT','REPEAT');owner.fill:SetHorizTile(true);owner.fill:SetVertTile(true);inset(owner.fill,owner,0,2,6,3);owner.fill:Show()
  owner.nineSlice=owner.nineSlice or frame(owner);owner.nineSlice:SetAllPoints(owner);Classic.NineSlice(owner.nineSlice,SIMPLE_SEARCH_LAYOUT);owner.nineSlice:Show()
 end
 owner.searchBackdrop=owner.searchBackdrop or frame(owner);owner.searchBackdrop:SetAllPoints(owner);Classic.Backdrop(owner.searchBackdrop,spec.Backdrop,1)
 local function art(index,value,layer,all)
  if type(value)~='table'then return end
  local t=owner.overlayArt[index];if not t then t=texture(owner,layer);owner.overlayArt[index]=t end
  p.apply:Texture(t,value);t:ClearAllPoints()
  if value.Points then p.apply:Points(t,value.Points,owner)elseif all then t:SetAllPoints(owner)end
  t:Show()
 end
 art(1,spec.Background,'BACKGROUND',true);art(2,spec.Border,'BORDER',true)
 for i,t in ipairs(spec.Textures or {})do art(i+2,t,'ARTWORK',false)end
end
function Classic.Unsupported(skin)
 local result={}
 local function scan(value,allowed,path)
  if type(value)~='table'then return end
  for key,v in pairs(value)do if not allowed[key] and v~=nil and v~=false then result[#result+1]=path..'.'..tostring(key)end end
 end
 local c=skin.classic;local bag=c.bag
 scan(bag,{Insets=true,Template=true,Backdrop=true,Background=true,Border=true,Textures=true,Title=true,CloseButton=true,Resize=true,Animations=true,Layout=true},'style.classic.bag')
 scan(bag.Layout,{Search=true,Footer=true,MenuButton=true,Actions=true,Tabs=true},'style.classic.bag.Layout')
 scan(c.sectionHeader,{Font=true},'style.classic.sectionHeader')
 scan(c.itemButton,{Icon=true,Highlight=true,Pushed=true,Backdrop=true,QualityBorder=true,QualityColors=true,EmptySlot=true,EmptySlotArt=true,FamilyIcon=true,UpgradeIcon=true,Count=true,ItemLevel=true,Countdown=true,QuestIcon=true,QuestStarterIcon=true,QuestBorderColor=true,QuestActiveBorderColor=true,QuestStarterBorderColor=true},'style.classic.itemButton')
 scan(c.bagButton,{Size=true,Width=true,Height=true,Portrait=true,Highlight=true,States=true},'style.classic.bagButton')
 scan(c.searchBox,{Strip=true,HideCaps=true,Middle=true,SearchIcon=true,ClearButton=true,Background=true,Border=true,Font=true,Instructions=true,InstructionsPoints=true,TextInsets=true},'style.classic.searchBox')
 scan(c.tab,{Art=true,Background=true,Border=true,Selected=true,Hover=true,Height=true,Font=true,HighlightFont=true,SelectedFont=true,TextOffset=true,SelectedTextOffset=true},'style.classic.tab')
 if type(bag.Template)=='table' and bag.Template.Name~='DefaultPanelTemplate'then result[#result+1]='style.classic.bag.Template.Name'end
 scan(c.panelLayout,{TopLeftCorner=true,TopRightCorner=true,BottomLeftCorner=true,BottomRightCorner=true,TopEdge=true,BottomEdge=true,LeftEdge=true,RightEdge=true,Center=true,mirrorLayout=true,disableSharpening=true},'style.classic.panelLayout')
 table.sort(result);return result
end

local Presenter={};Presenter.__index=Presenter
local function box(t,parent,x,y,w,h)t:ClearAllPoints();t:SetPoint('TOPLEFT',parent,'TOPLEFT',x,-y);t:SetSize(math.max(1,w),math.max(1,h))end
-- Seed owned labels before early SetText; admitted Classic fonts replace it.
local function font(parent)local t=parent:CreateFontString(nil,'OVERLAY');t:SetFontObject(GameFontNormal);t:SetWordWrap(false);return t end
function Presenter:Art(key,owner,spec,layer,fillDefault)
 local id=key..(owner==self.overlay and ':over' or ':under')
 local t=self.art[id]
 if not t then t=texture(owner,layer);self.art[id]=t end
 local a=self.primitives.apply
 t:SetDrawLayer(spec.Layer or layer,spec.SubLevel or 0)
 a:Texture(t,spec)
 if spec.Points then a:Points(t,spec.Points,self.view.window,function(name)return name=='Window' and self.view.window or name=='Title' and self.view.widgets.title or self.named[name]end)
 elseif spec.Inset or fillDefault then a:Inset(t,self.view.window,spec.Inset)end
 local s=spec.Size
 if s then if s.Width then t:SetWidth(s.Width)end;if s.MaxWidth then t:SetWidth(math.max(0,math.min(s.MaxWidth,self.view.window:GetWidth()+(s.WidthOffset or 0))))end;if s.Height then t:SetHeight(s.Height)end end
 if spec.Opacity==true or (key=='Background' and spec.Opacity~=false)then t:SetAlpha(a:TextureAlpha(spec)*self.opacity)end
 t:Show();self.named[key]=t;self.surfaces[#self.surfaces+1]=t;return t
end
function Presenter:Paint()
 local v=self.view;local skin=self.skin;local s=skin.classic.bag;local a=self.primitives.apply
 for _,t in pairs(self.art)do t:Hide()end
 self.named={};self.surfaces={v.window};self.overlay:SetFrameLevel(v.window:GetFrameLevel()+500);self.overlay:Show()
 self.backdrop:Show();self.backdrop:SetFrameLevel(v.window:GetFrameLevel());self.backdrop:SetAllPoints(v.window)
 Classic.Backdrop(self.backdrop,s.Backdrop,self.opacity)
 for _,f in ipairs(self.outlines)do f:Hide()end
 for i,outline in ipairs(s.Backdrop and s.Backdrop.Outlines or {})do
  local f=self.outlines[i];if not f then f=frame(v.window);self.outlines[i]=f end
  local o=outline.Offset or 0;inset(f,v.window,-o,-o,-o,-o);f:SetFrameLevel(v.window:GetFrameLevel())
  Classic.Backdrop(f,{EdgeFile=outline.EdgeFile or 'Interface\\Buttons\\WHITE8X8',EdgeSize=outline.EdgeSize or 1,BorderColor=outline.Color or {0,0,0,1}},1);f:Show();self.surfaces[#self.surfaces+1]=f
 end
 self.template:Hide();local templ=type(s.Template)=='table' and s.Template
 if templ and templ.Name=='DefaultPanelTemplate' then
  self.template:SetAllPoints(v.window);self.template:SetFrameLevel(math.max(0,v.window:GetFrameLevel()+(templ.Level or -1)));self.template:Show()
  self.template.FrameGlow:SetFrameLevel(self.template:GetFrameLevel()+505)
  for _,name in ipairs({'LeftJumpHint','RightJumpHint','FocusJumpHint'})do self.template[name]:SetFrameLevel(self.template:GetFrameLevel()+515)end
  local nine=self.nineSlice;nine:SetAllPoints(self.template);nine:SetFrameLevel(math.max(0,v.window:GetFrameLevel()+((templ.Levels or {}).NineSlice or 499)));Classic.NineSlice(nine,skin.classic.panelLayout)
  for _,piece in ipairs(pieces)do if nine[piece[1]]then self.surfaces[#self.surfaces+1]=nine[piece[1]]end end
  local bg=self.bg;bg:SetTexture('Interface\\FrameGeneral\\UI-Background-Rock','REPEAT','REPEAT');bg:SetHorizTile(true);bg:SetVertTile(true);inset(bg,self.template,6,2,21,2);bg:SetAlpha(templ.Opacity=='Bg' and self.opacity or 1);bg:Show()
  local streak=self.streak;streak:SetAtlas('_UI-Frame-TopTileStreaks');streak:SetHorizTile(true);streak:ClearAllPoints();streak:SetPoint('TOPLEFT',self.template,'TOPLEFT',6,-21);streak:SetPoint('TOPRIGHT',self.template,'TOPRIGHT',-2,-21);streak:SetHeight(43);streak:Show()
  self.titleContainer:SetFrameLevel(v.window:GetFrameLevel()+((templ.Levels or {}).TitleContainer or 509));self.titleContainer:ClearAllPoints();self.titleContainer:SetPoint('TOPLEFT',self.template,'TOPLEFT',30,-1);self.titleContainer:SetPoint('TOPRIGHT',self.template,'TOPRIGHT',-24,-1);self.titleContainer:SetHeight(20)
  v.widgets.title:SetParent(self.titleContainer);v.widgets.title:ClearAllPoints();v.widgets.title:SetPoint('TOP',self.titleContainer,'TOP',0,-5);v.widgets.title:SetPoint('LEFT',self.titleContainer,'LEFT');v.widgets.title:SetPoint('RIGHT',self.titleContainer,'RIGHT')
 else
  v.widgets.title:SetParent(self.overlay)
 end
 if s.Background then self:Art('Background',v.window,s.Background,'BACKGROUND',true)end
 if s.Border then self:Art('Border',s.Border.Above and self.overlay or v.window,s.Border,'BORDER',true)end
 for i,t in ipairs(s.Textures or {})do self:Art(t.Name or 'Texture'..i,t.Above and self.overlay or v.window,t,'ARTWORK',false)end
 Style.Font(v.widgets.title,skin.classic.fonts.title);v.widgets.title:SetJustifyH('CENTER')
 if s.Title then
  local title=s.Title;v.widgets.title:SetParent(self.overlay);a:Points(v.widgets.title,title.Points or {{Point='TOP',Y=-5}},v.window,function(name)return self.named[name]end)
  if title.Height then v.widgets.title:SetHeight(title.Height)end
  v.widgets.title:SetJustifyH(title.Justify or (title.Font and title.Font.Justify) or 'CENTER')
  if title.Color then v.widgets.title:SetTextColor(a:Color(title.Color))end
 end
 v.widgets.title:SetText('BetterBank — Offline saved snapshot');v.widgets.title:Show()
 self:PaintClose(s.CloseButton)
end
function Presenter:PaintClose(spec)
 local b=self.view.widgets.close;b.label:Hide()
 b:ClearNormalTexture();b:ClearHighlightTexture();b:ClearPushedTexture();b:ClearDisabledTexture()
 if type(spec)~='table'then b:Hide();return end
 local a=self.primitives.apply
 b:SetHitRectInsets(0,0,0,0)
 b:SetParent(self.overlay);b:SetFrameLevel(self.overlay:GetFrameLevel()+1)
 if spec.Template then
  -- Exact Camelot override and client red-button declarations, no inherited scripts.
  if spec.Template=='UIPanelCloseButtonDefaultAnchors' then b:SetSize(28,28);b:ClearAllPoints();b:SetPoint('TOPRIGHT',self.view.window,'TOPRIGHT',0,3)else b:SetSize(24,24);b:ClearAllPoints()end
  a:ButtonStates(b,{Normal={Atlas='RedButton-Exit'},Pushed={Atlas='RedButton-exit-pressed'},Disabled={Atlas='RedButton-Exit-Disabled'},Highlight={Atlas='RedButton-Highlight',BlendMode='ADD'}})
 else b:SetSize(24,24);b:ClearAllPoints();b:SetPoint('TOPRIGHT',self.view.window,'TOPRIGHT',-4,-4)end
 if type(spec.Size)=='number'then b:SetSize(spec.Size,spec.Size)elseif type(spec.Size)=='table'then b:SetSize(spec.Size.Width,spec.Size.Height)end
 if spec.Points then a:Points(b,spec.Points,self.view.window,function(name)return self.named[name]end)end
 a:ButtonStates(b,spec)
 if spec.HitRectInsets then b:SetHitRectInsets(unpack(spec.HitRectInsets))end
 b:SetScript('OnEnter',function()if spec.HoverColor and b:GetNormalTexture()then b:GetNormalTexture():SetVertexColor(a:Color(spec.HoverColor))end end)
 b:SetScript('OnLeave',function()if b:GetNormalTexture()then local normal=spec.Normal or {};b:GetNormalTexture():SetVertexColor(a:Color(normal.Color or normal.VertexColor))end end)
 b:Show();self.surfaces[#self.surfaces+1]=b
end
function Presenter:Parts()
 local v=self.view;local s=self.skin.classic;local l=s.bag.Layout or {};local a=self.primitives.apply
 local search=l.Search;self.searchHost:SetShown(v.contract.settings.shared.inBagSearch and type(search)=='table')
 local edit=v.widgets.search;edit:SetParent(self.searchHost);edit:SetAllPoints(self.searchHost);edit:Show();edit.offlineFontRole='search';edit.Instructions.offlineFontRole='instructions'
 if type(search)=='table'then a:Points(self.searchHost,search.Points or {},v.window)end
 self.searchHost:SetFrameLevel(self.overlay:GetFrameLevel()+2)
 for _,t in ipairs({edit.Left,edit.Middle,edit.Right,edit.searchIcon,edit.Instructions})do t:Show()end
 edit.Instructions:SetText('Search Bank');edit.Instructions:SetShown(edit:GetText()=='')
 v:BuildClientSearch()
 self.primitives.elements:StyleSearchBox(edit,s.searchBox)
 local footer=l.Footer;self.bottomBar:SetShown(type(footer)=='table')
 if type(footer)=='table'then
  self.bottomBar:ClearAllPoints();self.bottomBar:SetPoint('BOTTOMLEFT',v.window,'BOTTOMLEFT',footer.Left or 0,footer.Bottom or 0);self.bottomBar:SetPoint('BOTTOMRIGHT',v.window,'BOTTOMRIGHT',-(footer.Right or 0),footer.Bottom or 0);self.bottomBar:SetHeight(footer.Height or 20)
 end
 local f=v.widgets.footer;f:SetParent(self.bottomBar);f:ClearAllPoints();f:SetPoint('BOTTOMLEFT',self.bottomBar,'BOTTOMLEFT',0,3);f:SetHeight(16);f:SetWidth(math.max(1,v.window:GetWidth()/2));Style.Font(f,self.skin.fonts.Count or self.skin.fonts.Body);f:SetText(v.display.status=='ready' and (v.display.counts.snapshotUnits..' recorded bank units') or 'Saved bank units unavailable');f:Show()
 local status=v.widgets.status;status:SetParent(self.bottomBar);status:ClearAllPoints();status:SetPoint('BOTTOMRIGHT',self.bottomBar,'BOTTOMRIGHT',-4,3);status:SetHeight(16);status:SetWidth(math.max(1,v.window:GetWidth()/2));status:SetJustifyH('RIGHT');Style.Font(status,self.skin.fonts.Count or self.skin.fonts.Body);status:Show()
 local menu=v.widgets.category;menu.label:Hide();self.primitives.elements:StyleBagButton(menu,s.bagButton)
 if type(l.MenuButton)=='table'then a:Points(menu,l.MenuButton.Points or {{Point='TOPLEFT',X=-10,Y=7}},v.window);menu:SetFrameLevel(self.overlay:GetFrameLevel()+3);menu:SetFrameStrata('HIGH');menu:Show();self.surfaces[#self.surfaces+1]=menu;self.surfaces[#self.surfaces+1]=menu.portrait;self.surfaces[#self.surfaces+1]=menu.highlightTex else menu:Hide()end
 menu:SetScript('OnEnter',function()menu.highlightTex:SetAlpha(1)end);menu:SetScript('OnLeave',function()menu.highlightTex:SetAlpha(0)end)
 for _,key in ipairs({'settings','mode'})do v.widgets[key]:Hide()end
 for _,b in ipairs(self.actions)do b.action=nil;b:Hide()end
 local actions=type(l.Actions)=='table' and l.Actions
 for i,entry in ipairs(actions and actions.Buttons or {})do
  local b=self.actions[i]
  if not b then b=CreateFrame('Button',nil,v.window);self.actions[i]=b;b:SetScript('OnClick',function()end)end
  b:SetSize(actions.Size or 32,actions.Size or 32);b:SetFrameLevel(self.overlay:GetFrameLevel()+3)
  if i==1 then a:Points(b,actions.Points or {{Point='TOPLEFT'}},v.window)else b:ClearAllPoints();b:SetPoint('TOP',self.actions[i-1],'BOTTOM',0,-(actions.Spacing or 5))end
  a:ButtonStates(b,{Normal=entry.Normal or false,Highlight=entry.Highlight or false,Pushed=entry.Pushed or false})
  b.action=({Settings='settings',ShowBags='mode',Menu='controls'})[entry.Action]
  b:SetEnabled(b.action~=nil)
  b:SetScript('OnClick',function(button)if button.action and button:IsEnabled() and button:IsShown()then v:MenuAction({action=button.action})end end)
  b:SetScript('OnEnter',function(button)
   local tip=v.tooltip;if not tip then return end
   tip:SetOwner(button,'ANCHOR_RIGHT');tip:ClearLines();tip:AddLine(button.action and ('Offline '..entry.Action) or 'Offline: physical inventory actions unavailable');tip:Show();v.tooltipButton=button
  end)
  b:SetScript('OnLeave',function(button)v:ClearTooltip(button)end)
  b:Show();self.surfaces[#self.surfaces+1]=b
 end
end
function Presenter:DrawTabs()
 local v=self.view;local d=v.display;local p=v.prefs.offline
 local choices={{label='All',key=false}};for _,entry in ipairs(p.tabMode=='cache-tabs' and d.tabs or d.groups)do choices[#choices+1]=entry end
 v.tabChoices=choices;v.tabButtons=self.tabs;local tabStyle=self.skin.classic.tab
 local shown=p.tabMode=='cache-tabs' or v.contract.settings.tabs.groupsEnabled
 v.rail:SetShown(shown);self.tabWidth=0
 local offset=(self.skin.classic.bag.Layout or {}).Tabs;offset=type(offset)=='table' and offset.Offset or {}
 v.rail:ClearAllPoints();v.rail:SetPoint('TOPLEFT',v.window,'BOTTOMLEFT',offset.X or 0,offset.Y or 2);v.rail:SetPoint('TOPRIGHT',v.window,'BOTTOMRIGHT',offset.X or 0,offset.Y or 2);v.rail:SetHeight(tabStyle.Height or 32)
 for i,entry in ipairs(choices)do
  local b=self.tabs[i]
  if not b then
   b=CreateFrame('Button',nil,v.rail);b.Text=font(b);b.label=b.Text;self.tabs[i]=b
   for _,state in ipairs({'','Active','Highlight'})do
    for _,part in ipairs({'Left','Right','Middle'})do
     local key=part..state;local t=texture(b,state=='Highlight' and 'HIGHLIGHT' or 'BACKGROUND');b[key]=t
     local atlas=(part=='Middle' and '_' or '')..'uiframe-'..(state=='Active' and 'activetab-' or 'tab-')..(part=='Middle' and 'center' or part:lower())
     t:SetAtlas(atlas,true);local info=C_Texture.GetAtlasInfo(atlas);if info then t:SetSize(info.width,info.height)end
     if part=='Middle'then t:SetPoint('TOPLEFT',b['Left'..state],'TOPRIGHT');t:SetPoint('TOPRIGHT',b['Right'..state],'TOPLEFT');t:SetHorizTile(true)
     elseif part=='Left'then t:SetPoint('TOPLEFT',b,'TOPLEFT',state=='Active' and -1 or -3,0)
     else t:SetPoint('TOPRIGHT',b,'TOPRIGHT',state=='Active' and 8 or 7,0)end
     if state=='Highlight'then t:SetBlendMode('ADD');t:SetAlpha(.4)end
    end
   end
   b:SetScript('OnClick',function(button)
    local key=button.target and button.target.key or nil
    local callback=v.callbacks[p.tabMode=='cache-tabs' and 'onTab' or 'onGroup'];if callback then callback(key)end
   end)
   b:SetScript('OnEnter',function()Style.Font(b.Text,self.skin.classic.fonts.tabHover)end)
   b:SetScript('OnLeave',function()Style.Font(b.Text,self.skin.classic.fonts[b.sonataTabState=='selected' and 'tabSelected' or 'tab'])end)
  end
  b.target=entry;b.Text:SetText(entry.label)
  self.primitives.elements:StyleTab(b,tabStyle)
  local selected=(p.tabMode=='cache-tabs' and d.selection.tabKey or d.selection.groupKey)==(entry.key or nil)
  self.primitives.elements:SetTabState(b,selected and 'selected' or 'normal')
  b:SetWidth(math.max(b.Left:GetWidth()+b.Right:GetWidth(),b.Text:GetStringWidth()+20))
  b:ClearAllPoints();b:SetPoint('TOPLEFT',v.rail,'TOPLEFT',self.tabWidth,0);self.tabWidth=self.tabWidth+b:GetWidth()+5;b:Show()
 end
 for i=#choices+1,#self.tabs do self.tabs[i].target=nil;self.tabs[i]:Hide()end
 if shown then self.surfaces[#self.surfaces+1]=v.rail;for _,b in ipairs(self.tabs)do if b:IsShown()then self.surfaces[#self.surfaces+1]=b;self.surfaces[#self.surfaces+1]=b.RightActive end end else self.tabWidth=0 end
end
function Presenter:DrawSections(headers)
 for i,s in ipairs(headers)do
  local section=self.sections[i]
  if not section then section={frame=frame(self.view.body)};section.title=font(section.frame);self.sections[i]=section end
  box(section.frame,self.view.body,s.x,s.y-self.view.offset,s.width,s.height)
  section.title:ClearAllPoints();section.title:SetPoint('TOPLEFT',section.frame,'TOPLEFT',6,0);section.title:SetPoint('TOPRIGHT',section.frame,'TOPRIGHT',-6,0);section.title:SetHeight(18)
  Style.Font(section.title,self.skin.classic.fonts.sectionHeader);section.title:SetJustifyH('LEFT');section.title:SetText(s.source.title)
  if s.source.color then local c=s.source.color;section.title:SetTextColor(c[1],c[2],c[3],1)end
  section.frame:Show()
 end
 for i=#headers+1,#self.sections do self.sections[i].frame:Hide()end
end
function Classic.StyleCell(view,primitives,recipe,b,item)
 b.Count=b.count;b.count.offlineFontRole='itemCount'
 if not b.IconBorder then b.IconBorder=texture(b,'OVERLAY');b.IconBorder:SetAllPoints(b)end
 primitives.elements:StyleItemButton(b,recipe or {})
 b.border:Hide();local color=item and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
 local rgba=color and {color.r,color.g,color.b,1}
 if not primitives.elements:DrawItemQuality(b,rgba,item and item.quality)then
  local t=b.IconBorder;local intensity=view.contract.settings.presentation.glowIntensity
  if item and item.quality and item.quality>1 and color and intensity>0 then
   if intensity<=60 then t:SetTexture('Interface\\Common\\WhiteIconFrame');t:SetBlendMode('BLEND');t:SetTexCoord(0,1,0,1);t:SetVertexColor(color.r,color.g,color.b,intensity/60)
   else t:SetTexture('Interface\\Buttons\\UI-ActionButton-Border');t:SetBlendMode('ADD');t:SetTexCoord(14/64,49/64,15/64,50/64);t:SetVertexColor(color.r,color.g,color.b,.4+.6*(intensity-60)/40)end
   t:Show()
  else t:Hide()end
 end
end
function Presenter:StyleCell(b,item)
 return Classic.StyleCell(self.view,self.primitives,self.skin.classic.itemButton,b,item)
end
local function triple(owner,atlases)
 for _,key in ipairs({'Begin','End','Middle'})do
  local t=owner[key]
  if not t then t=texture(owner,'ARTWORK');owner[key]=t end
  t:SetAtlas(atlases[key],true);local info=C_Texture.GetAtlasInfo(atlases[key]);if info then t:SetSize(info.width,info.height)end
  t:ClearAllPoints()
  if key=='Begin'then t:SetPoint('TOPLEFT',owner,'TOPLEFT')elseif key=='End'then t:SetPoint('BOTTOMLEFT',owner,'BOTTOMLEFT')
  else t:SetPoint('TOPLEFT',owner.Begin,'BOTTOMLEFT');t:SetPoint('BOTTOMRIGHT',owner.End,'TOPRIGHT')end
 end
end
function Presenter:ScrollThumbState(state)
 local suffix=state=='hover' and '-over' or state=='pressed' and '-down' or ''
 triple(self.scrollThumb,{Begin='minimal-scrollbar-small-thumb-top'..suffix,Middle='minimal-scrollbar-small-thumb-middle'..suffix,End='minimal-scrollbar-small-thumb-bottom'..suffix})
end
function Presenter:BuildScroll()
 local v=self.view
 self.scrollArt=frame(v.window);self.scrollArt:SetAllPoints(v.scroll)
 self.scrollTrack=frame(self.scrollArt);self.scrollTrack:SetWidth(8);self.scrollTrack:SetPoint('TOP',self.scrollArt,'TOP',0,-19);self.scrollTrack:SetPoint('BOTTOM',self.scrollArt,'BOTTOM',0,19)
 triple(self.scrollTrack,{Begin='minimal-scrollbar-track-top',Middle='!minimal-scrollbar-track-middle',End='minimal-scrollbar-track-bottom'})
 self.scrollThumb=CreateFrame('Button',nil,self.scrollTrack);self.scrollThumb:SetWidth(8);self.scrollThumb:SetHitRectInsets(-4,-4,-4,-4);self:ScrollThumbState('idle')
 self.scrollThumb:SetScript('OnEnter',function()self:ScrollThumbState(self.dragging and 'pressed' or 'hover')end)
 self.scrollThumb:SetScript('OnLeave',function()self:ScrollThumbState(self.dragging and 'pressed' or 'idle')end)
 self.scrollThumb:SetScript('OnMouseDown',function(_,which)
  if which~='LeftButton'then return end
  local _,y=GetCursorPosition();self.dragging={cursor=y,offset=v.offset};self:ScrollThumbState('pressed')
  self.scrollThumb:SetScript('OnUpdate',function()
   local _,at=GetCursorPosition();local room=math.max(1,self.scrollTrack:GetHeight()-self.scrollThumb:GetHeight())
   local max=math.max(0,v.layout.height-v.body:GetHeight());v.offset=self.dragging.offset+(self.dragging.cursor-at)/self.scrollThumb:GetEffectiveScale()/room*max;v:RenderVisible()
  end)
 end)
 self.scrollThumb:SetScript('OnMouseUp',function()self.dragging=nil;self.scrollThumb:SetScript('OnUpdate',nil);self:ScrollThumbState('idle')end)
 self.scrollTrack:EnableMouse(true)
 self.scrollTrack:SetScript('OnMouseDown',function(_,which)
  if which~='LeftButton'then return end
  local _,y=GetCursorPosition();local relative=self.scrollTrack:GetTop()-y/self.scrollTrack:GetEffectiveScale()
  v.offset=(relative/math.max(1,self.scrollTrack:GetHeight()))*math.max(0,v.layout.height-v.body:GetHeight());v:RenderVisible()
 end)
 self.scrollArt:EnableMouseWheel(true);self.scrollArt:SetScript('OnMouseWheel',function(_,delta)v.body:GetScript('OnMouseWheel')(v.body,delta)end)
 self.arrows={}
 for i,direction in ipairs({'top','bottom'})do
  local b=CreateFrame('Button',nil,self.scrollArt);b:SetSize(17,11);b:SetPoint(i==1 and 'TOP' or 'BOTTOM',self.scrollArt,i==1 and 'TOP' or 'BOTTOM')
  b.Texture=texture(b,'BACKGROUND');b.Texture:SetAllPoints(b);b.Texture:SetAtlas('minimal-scrollbar-arrow-'..direction)
  b:SetScript('OnClick',function()v.offset=v.offset+(i==1 and -1 or 1)*math.max(1,math.min(37,v.body:GetHeight()));v:RenderVisible()end)
  b:SetScript('OnEnter',function()if b:IsEnabled()then b.Texture:SetAtlas('minimal-scrollbar-arrow-'..direction..'-over')end end)
  b:SetScript('OnLeave',function()b.Texture:SetAtlas('minimal-scrollbar-arrow-'..direction)end)
  b:SetScript('OnMouseDown',function()if b:IsEnabled()then b.Texture:SetAtlas('minimal-scrollbar-arrow-'..direction..'-down')end end)
  b:SetScript('OnMouseUp',function()b.Texture:SetAtlas('minimal-scrollbar-arrow-'..direction)end)
  self.arrows[i]=b
 end
end
function Presenter:UpdateScroll()
 local v=self.view;local max=math.max(0,v.layout.height-v.body:GetHeight())
 v.scroll:SetShown(max>0);v.scroll:ClearAllPoints();v.scroll:SetPoint('TOPLEFT',v.window,'TOPRIGHT',-self.right-12,-self.top);v.scroll:SetPoint('BOTTOMLEFT',v.window,'BOTTOMRIGHT',-self.right-12,self.bottom);v.scroll:SetWidth(8)
 if not self.scrollArt then self:BuildScroll()end
 if v.scroll:GetThumbTexture()then v.scroll:GetThumbTexture():Hide()end
 self.scrollArt:SetShown(max>0)
 local track=math.max(1,self.scrollTrack:GetHeight())
 local height=math.min(track,math.max(23,track*v.body:GetHeight()/math.max(1,v.layout.height)))
 self.scrollThumb:SetHeight(height);self.scrollThumb:ClearAllPoints();self.scrollThumb:SetPoint('TOP',self.scrollTrack,'TOP',0,-(max>0 and (track-height)*v.offset/max or 0))
 self.arrows[1]:SetEnabled(v.offset>0);self.arrows[2]:SetEnabled(v.offset<max)
 self.arrows[1].Texture:SetAtlas('minimal-scrollbar-arrow-top')
 self.arrows[2].Texture:SetAtlas(v.offset<max and 'minimal-scrollbar-arrow-bottom' or 'minimal-scrollbar-bottom-top')
end

function Presenter:Fit(scale)
 local v=self.view;local minx,miny,maxx,maxy=0,0,v.window:GetWidth(),v.window:GetHeight()
 local left,top=v.window:GetLeft(),v.window:GetTop()
 for _,t in ipairs(self.surfaces)do if t:IsVisible()then
  local x,y=t:GetLeft()-left,top-t:GetTop();local w,h=t:GetWidth(),t:GetHeight()
  if x==x and y==y and w==w and h==h then minx=math.min(minx,x);miny=math.min(miny,y);maxx=math.max(maxx,x+w);maxy=math.max(maxy,y+h)end
 end end
 local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
 local fit=math.min(1,sw/((maxx-minx)*scale),sh/((maxy-miny)*scale))
 if fit~=fit or fit<=0 or fit==math.huge then return false end
 -- Uniform fitting may not leave required click/typing targets below one pixel.
 -- Region effective scales already include the configured tree and UIParent.
 local required={v.widgets.close,v.widgets.category,v.widgets.search,self.scrollThumb,self.scrollTrack}
 for _,b in ipairs(self.tabs)do required[#required+1]=b end
 for _,target in ipairs(required)do
  if target:IsVisible() and math.min(target:GetWidth(),target:GetHeight())*target:GetEffectiveScale()*fit<1 then return false end
 end
 local ok=pcall(v.window.SetScale,v.window,scale*fit);if not ok then return false end
 self.fitMultiplier=fit;v.viewportFit=fit<1 and 'scaled-to-fit' or nil
 local actual=scale*fit
 local x=math.max(-minx*actual,math.min((v.window:GetLeft() or 0)*actual,sw-maxx*actual))
 local y=math.max(-miny*actual,math.min(sh-(v.window:GetTop() or 0)*actual,sh-maxy*actual))
 v.window:ClearAllPoints();v.window:SetPoint('TOPLEFT',UIParent,'TOPLEFT',x/actual,-y/actual)
 return true
end
function Presenter:Incompatible(message)
 local v=self.view;self:Deactivate();self.viewportIncompatible=true;v.viewportFit='incompatible'
 v:ClearTooltip();v.menu:Hide();v.body:Hide();v.rail:Hide();v.scroll:Hide()
 v.switching=true;v.window:Hide();v.switching=false
 if not self.viewportNotice then
  self.viewportNotice=frame(UIParent);self.viewportNotice:SetFrameStrata('DIALOG');self.viewportNotice:SetClipsChildren(true)
  self.viewportNotice.text=font(self.viewportNotice);self.viewportNotice.text:SetAllPoints(self.viewportNotice)
 end
 local f=self.viewportNotice;f:ClearAllPoints();f:SetPoint('CENTER',UIParent,'CENTER');f:SetSize(math.max(1,math.min(500,UIParent:GetWidth()-20)),math.max(1,math.min(60,UIParent:GetHeight()-20)))
 f.text:SetFont(self.skin.classic.fonts.title.file,12,'');f.text:SetTextColor(1,1,1,1);f.text:SetText('Viewport incompatible — '..message..'. Close with /betterbank.');f:Show()
end

function Presenter:Render(d,c)
 local v=self.view;self.active=true;self.rendering=true;self.skin=c.style;self.primitives=Classic.Primitives(self.skin)
 self.opacity=c.settings.classic.byView[d.selection.view].opacity/100
 local options=c.settings.classic.byView[d.selection.view];local scale=options.scale/100
 local ok=pcall(v.window.SetScale,v.window,scale)
 if not ok then self:Incompatible('owned Classic scale rejected');return end
 self:Paint();self:Parts();self:DrawTabs()
 local i=self.skin.classic.bag.Insets or {};local l=self.skin.classic.bag.Layout or {}
 self.top=(i.Top or 0)+(c.settings.shared.inBagSearch and type(l.Search)=='table' and (l.Search.Reserve or 0) or 0)
 self.bottom=(i.Bottom or 0)+(type(l.Footer)=='table' and (l.Footer.Reserve or 0) or 0);self.right=i.Right or 0
 local left=i.Left or 0;local horizontal=left+self.right+28
 local widths={heights={}};Style.Font(v.measure,self.skin.classic.fonts.sectionHeader)
 for _,s in ipairs(d.sections)do v.measure:SetText(s.title);widths[s.key]=v.measure:GetStringWidth();widths.heights[s.key]=18 end
 local width=math.max(horizontal+math.max(260,self.tabWidth),(v.resizeSize or v.prefs.offline.size) and (v.resizeSize or v.prefs.offline.size).width or options.width)
 if options.sizeMode=='content'then width=nil end
 local layout=ns.OfflineLayout.Build(d,c,width and width-horizontal or nil,widths)
 width=width or math.max(horizontal+math.max(260,self.tabWidth),layout.width+horizontal)
 -- If the source's narrowest candidate cannot fit, expand the owned logical tree
 -- and uniformly fit it instead of leaving clipped interactive cells unreachable.
 local overflow=layout.width>width-horizontal
 if overflow then width=layout.width+horizontal end
 local height
 if options.sizeMode=='content'then height=math.max(self.top+self.bottom+100,math.min(layout.height+self.top+self.bottom,UIParent:GetHeight()/scale*.9))
 else height=math.max(self.top+self.bottom+100,(v.resizeSize or v.prefs.offline.size) and (v.resizeSize or v.prefs.offline.size).height or options.height)end
 v.window:SetSize(width,height)
 local contentWidth=width-horizontal;local center=(contentWidth-layout.width)/2
 for _,entry in ipairs(layout.sections)do entry.x=entry.x+center end
 for _,entry in ipairs(layout.cells)do entry.x=entry.x+center end
 v.layout=layout;v.contentWidth=contentWidth
 v.body:SetParent(v.window);box(v.body,v.window,left+14,self.top,contentWidth,math.max(1,height-self.top-self.bottom));v.body:SetClipsChildren(true);v.body:Show()
 self:Paint();self:Parts();self:DrawTabs();v:RenderVisible();self:UpdateScroll()
 v:UpdateControls()
 local fitted=self:Fit(scale);self.rendering=false
 if not fitted then self:Incompatible('owned Classic surface cannot fit');return end
 self.viewportIncompatible=nil;if self.viewportNotice then self.viewportNotice:Hide()end
 if v:IsShown()then v.window:Show()end
 for _,b in ipairs(v.cells)do if b:IsShown()then v:RefreshCellBinding(b)end end
 local counts=d.counts;local messages={}
 for _,notice in ipairs(d.notices)do messages[#messages+1]=notice.message end
 messages[#messages+1]=string.format('Saved bank: %d units · %d selected · %d drawn / %d cells · %d matched roots / %d unknown.',counts.snapshotUnits,counts.selectedUnits,counts.visibleUnits,counts.drawnCells,counts.matchedVirtualStacks,counts.unknownVirtualStacks)
 messages[#messages+1]='Offline: no transfers, physical sort, live overlays, native category edits or money. Money is unavailable from this bank-only cache.'
 messages[#messages+1]='Source-derived owned presentation; native visual/client acceptance remains unverified.'
 messages[#messages+1]='Free space/capacity unavailable from cache placeholders; no binding, gear, upgrade or recency overlay is fabricated.'
 for _,path in ipairs(Classic.Unsupported(self.skin))do messages[#messages+1]='Unsupported presentation: '..path end
 if self.fitMultiplier<1 or overflow then messages[#messages+1]='Scaled-to-fit owned presentation: exceptional viewport/source-minimum adjustment; not configured-pixel parity.'end
 if not c.settings.shared.inBagSearch then messages[#messages+1]='In-bag search disabled: Search in the owned menu opens an offline-only overlay.'end
 v.widgets.notice:SetText(table.concat(messages,'\n'));Style.Font(v.widgets.notice,self.skin.fonts.Muted or self.skin.fonts.Body)
 v.widgets.status:SetText((self.fitMultiplier<1 and 'Scaled-to-fit · ' or '')..'Offline · '..d.status..' (?)')
end
function Presenter:Deactivate()
 self.viewportIncompatible=nil;if self.viewportNotice then self.viewportNotice:Hide()end
 if self.active==false then return end
 self.active=false;self.rendering=false;self.view.viewportFit=nil
 self.dragging=nil;if self.scrollThumb then self.scrollThumb:SetScript('OnUpdate',nil)end
 if self.scrollArt then self.scrollArt:Hide()end;self.view.scroll:Hide()
 for _,t in pairs(self.art)do t:Hide()end
 for _,f in ipairs({self.template,self.overlay,self.backdrop,self.bottomBar,self.searchHost})do f:Hide()end
 for _,f in ipairs(self.outlines)do f:Hide()end
 for _,s in ipairs(self.sections)do s.frame:Hide()end
 for _,b in ipairs(self.actions)do b.action=nil;b:Hide()end
 local function hideSkin(value)
  if type(value)~='table' and type(value)~='userdata' then return end
  if value.Hide then value:Hide()else for _,child in pairs(value)do hideSkin(child)end end
 end
 for _,b in ipairs(self.view.cells)do
  if b.IconBorder then b.IconBorder:Hide()end;b:ClearHighlightTexture();b:ClearPushedTexture()
  if b.sonataSkin then hideSkin(b.sonataSkin)end
 end
 self.view.widgets.search:SetParent(self.view.window)
 for _,key in ipairs({'title','footer','status','close','category','settings','mode'})do local t=self.view.parityWidgets[key];if t then t:SetParent(self.view.window)end end
end
function Classic.Create(view,c)
 local self=setmetatable({view=view,skin=c.style,art={},named={},sections={},tabs={},actions={},outlines={},surfaces={}},Presenter)
 self.overlay=frame(view.window);self.overlay:SetAllPoints(view.window)
 self.backdrop=frame(view.window);self.template=frame(view.window);self.nineSlice=frame(self.template);self.titleContainer=frame(self.template)
 self.template.NineSlice=self.nineSlice;self.template.TitleContainer=self.titleContainer
 self.template.FrameGlow=frame(self.template);self.template.FrameGlow:Hide()
 self.template.FrameGlow:SetPoint('TOPLEFT',self.nineSlice,'TOPLEFT',-10,14);self.template.FrameGlow:SetPoint('BOTTOMRIGHT',self.nineSlice,'BOTTOMRIGHT',14,-14)
 self.template.FrameGlow.GlowTexture=texture(self.template.FrameGlow,'BACKGROUND');self.template.FrameGlow.GlowTexture:SetAtlas('gamepad-uiframemetal-focus');self.template.FrameGlow.GlowTexture:SetScale(.5)
 for _,name in ipairs({'LeftJumpHint','RightJumpHint','FocusJumpHint'})do local hint=frame(self.template);hint:SetSize(32,32);hint:SetPoint('CENTER',self.template,'BOTTOM',0,4);hint:SetFrameStrata('HIGH');hint:Hide();self.template[name]=hint end
 self.bg=texture(self.template,'BACKGROUND',-6);self.streak=texture(self.template,'BACKGROUND',-5);self.template.Bg=self.bg;self.template.TopTileStreaks=self.streak
 self.bottomBar=frame(view.window);self.searchHost=frame(view.window)
 local edit=view.parityWidgets.search
 for _,key in ipairs({'Left','Middle','Right','searchIcon'})do if not edit[key]then edit[key]=texture(edit,key=='searchIcon' and 'OVERLAY' or 'BACKGROUND')end end
 edit.Left:SetAtlas('common-search-border-left');edit.Left:SetSize(8,20);edit.Left:ClearAllPoints();edit.Left:SetPoint('LEFT',edit,'LEFT',-5,0)
 edit.Right:SetAtlas('common-search-border-right');edit.Right:SetSize(8,20);edit.Right:ClearAllPoints();edit.Right:SetPoint('RIGHT',edit,'RIGHT',0,0)
 edit.Middle:SetAtlas('common-search-border-middle');edit.Middle:SetHeight(20);edit.Middle:ClearAllPoints();edit.Middle:SetPoint('LEFT',edit.Left,'RIGHT');edit.Middle:SetPoint('RIGHT',edit.Right,'LEFT')
 edit.searchIcon:SetAtlas('common-search-magnifyingglass');edit.searchIcon:SetSize(10,10);edit.searchIcon:ClearAllPoints();edit.searchIcon:SetPoint('LEFT',edit,'LEFT',1,-1)
 if not edit.Instructions then edit.Instructions=font(edit)end
 edit.Instructions:ClearAllPoints();edit.Instructions:SetPoint('CENTER',edit,'CENTER')
 local menu=view.widgets.category
 menu.portrait=menu.portrait or texture(menu,'OVERLAY',7);menu.highlightTex=menu.highlightTex or texture(menu,'OVERLAY',7);menu.highlightTex:SetAlpha(0)
 self.driver=CreateFrame('Frame',nil,view.window);self.driver:RegisterEvent('DISPLAY_SIZE_CHANGED');self.driver:RegisterEvent('UI_SCALE_CHANGED')
 self.driver:SetScript('OnEvent',function()if (self.active or self.viewportIncompatible) and view:IsShown() and view.contract.compatible and view.contract.design=='classic' then self:Render(view.display,view.contract)end end)
 return self
end
