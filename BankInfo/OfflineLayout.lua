local _,ns=...
-- Owned adaptations of BetterBags next/content.lua and render/flow.lua.
-- Source algorithms operate on owned descriptors only; no native module calls.
local Layout={};ns.OfflineLayout=Layout
function Layout.Clamp(value,height,viewport)return math.max(0,math.min(value,math.max(0,height-viewport)))end
function Layout.Visible(entries,offset,height)
 local out={};for _,e in ipairs(entries)do if e.y+e.height>offset and e.y<offset+height then out[#out+1]=e end end;return out
end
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
local flow={SPACING=4}
local function columnsOf(sizes, rowLimit, columns, spacing)
  local all = {}
  for i = 1, #sizes do
    all[i] = i
  end
  if columns <= 1 then
    return { all }
  end
  local rowWidth, totalHeight, tallest = 0, 0, 0
  for i, size in ipairs(sizes) do
    local w, h = size[1], size[2]
    if i ~= 1 then
      if rowWidth + w > rowLimit then
        totalHeight = totalHeight + h + spacing
        rowWidth = w
      else
        rowWidth = rowWidth + w + spacing
      end
    else
      totalHeight = h
      rowWidth = w
    end
    if h > tallest then
      tallest = math.ceil(h)
    end
  end

  local splitAt = math.ceil(math.max((totalHeight / columns) + 20, tallest))
  local attempt = 0
  while true do
    local currentHeight, current, overshoot = 0, 1, 0
    local result = {}
    rowWidth = 0
    attempt = attempt + 1
    for i, size in ipairs(sizes) do
      local w, h = size[1], size[2]
      if i ~= 1 then
        if rowWidth + w > rowLimit then
          if currentHeight + h > splitAt then
            current = current + 1
            currentHeight = h
          else
            currentHeight = currentHeight + h + spacing
          end
          rowWidth = w
        else
          rowWidth = rowWidth + w + spacing
        end
      else
        currentHeight = h
        rowWidth = w
      end
      result[current] = result[current] or {}
      table.insert(result[current], i)
      if current > columns then
        overshoot = overshoot + h
      end
    end
    if current > columns and attempt <= 5 then
      splitAt = splitAt + math.ceil(overshoot / (2 * columns))
    else
      return result
    end
  end
end

local function packColumn(indexes, sizes, rowLimit, spacing, x, positions)
  local width, height, rowWidth, rowHeight = 0, 0, 0, 0
  for n, i in ipairs(indexes) do
    local w, h = sizes[i][1], sizes[i][2]
    local px, py
    if n ~= 1 and rowWidth + w > rowLimit then
      height = height + rowHeight + spacing
      px, py = x, -height
      rowWidth, rowHeight = w, h
    elseif n ~= 1 then
      px, py = x + rowWidth + spacing, -height
      rowWidth = rowWidth + w + spacing
      rowHeight = math.max(rowHeight, h)
    else
      px, py = x, 0
      rowWidth, rowHeight = w, h
    end
    width = math.max(width, rowWidth)
    positions[i] = { x = px, y = py }
  end
  if #indexes > 0 then
    height = height + rowHeight
  end
  return width, height
end

function flow:Pack(sizes, options)
  local spacing = options.spacing or flow.SPACING
  local rowLimit = options.rowLimit
  local positions, columnOf = {}, {}
  local width, height, x = 0, 0, 0
  for c, indexes in ipairs(columnsOf(sizes, rowLimit, options.columns or 1, spacing)) do
    local w, h = packColumn(indexes, sizes, rowLimit, spacing, x, positions)
    for _, i in ipairs(indexes) do
      columnOf[i] = c
    end
    width = width + w
    height = math.max(height, h)
    x = x + w
  end
  width = width + spacing
  if width > 4 then
    width = width - 4
  end
  return { positions = positions, columnOf = columnOf, width = width, height = height }
end

-- Classic frames/section.lua:Measure/GetItemsPerRowCap, views/views.lua:Measure,
-- frames/bagcanvas.lua:boundsOf/Plan. Only owned numbers/sections, no native caches.
function Layout.Classic(display,contract,width,textWidths)
 local options=contract.settings.classic.byView[display.selection and display.selection.view or contract.settings.view]
 local cache,caps={},{};local widest,total,cap,count=0,0,1,0
 local function measure(i,perRow)
  local s=display.sections[i];perRow=math.min(perRow,caps[i] or perRow)
  cache[i]=cache[i] or {};if cache[i][perRow] then return cache[i][perRow] end
  local boxes={};for _=1,#(s.layoutKeys or s.itemKeys) do boxes[#boxes+1]={37,37}end
  local content=flow:Pack(boxes,{rowLimit=41*perRow+16,spacing=4})
  local w=content.width;local title=(textWidths.heights and textWidths.heights[s.key]) or 18
  if s.fillWidth or contract.settings.presentation.showFullSectionNames then w=math.max(w,math.ceil(textWidths[s.key] or 0))end
  local m={content=content,width=w>0 and w+12 or 0,height=w>0 and content.height+title+6 or 0,header=title}
  cache[i][perRow]=m;return m
 end
 for i,s in ipairs(display.sections)do
  local boxes={};for _=1,#(s.layoutKeys or s.itemKeys) do boxes[#boxes+1]={37,37}end
  local oneRow=flow:Pack(boxes,{rowLimit=math.huge,spacing=4}).width
  caps[i]=math.max(1,math.ceil((oneRow-16)/41))
  local w=measure(i,caps[i]).width;cap=math.max(cap,caps[i]);widest=math.max(widest,w);total=total+w;count=count+1
 end
 local oneRow=count>0 and total+4*(count-1) or 0
 cap=math.max(cap,math.ceil((oneRow-16)/41))
 local function plan(perRow)
  local measured,sizes={},{}
  for i in ipairs(display.sections)do local m=measure(i,perRow);measured[i]=m;sizes[i]={m.width,m.height}end
  local packed=flow:Pack(sizes,{rowLimit=41*perRow+16,columns=options.columnCount,spacing=4})
  return {measured=measured,packed=packed,itemsPerRow=perRow,width=packed.width,height=packed.height}
 end
 local chosen
 if options.sizeMode~='window' or width==nil then chosen=plan(options.itemsPerRow)
 else
  local start=cap
  if oneRow>width then start=math.min(start,math.ceil((width+widest-16)/41)-1)end
  for perRow=start,1,-1 do chosen=plan(perRow);if chosen.width<=width then break end end
  chosen=chosen or plan(1)
 end
 local result={sections={},cells={},holes={},entries={},bySection={},width=chosen.width,height=chosen.height,itemsPerRow=chosen.itemsPerRow}
 local center=options.sizeMode=='window' and width and (width-chosen.width)/2 or 0
 -- Result coordinates are the centered canvas coordinates. A narrower-than-minimum
 -- viewport is handled by the presenter's uniform whole-tree fit, not by dropping cells.
 result.center=center
 for i,s in ipairs(display.sections)do
  local m,at=chosen.measured[i],chosen.packed.positions[i]
  local box={key=s.key,source=s,x=at.x,y=-at.y,width=m.width,height=m.height,header=m.header}
  result.sections[#result.sections+1]=box;result.entries[#result.entries+1]=box;result.bySection[s.key]=box
  for j,key in ipairs(s.layoutKeys or s.itemKeys)do local pos=m.content.positions[j]
   local e={key=key,sectionKey=s.key,x=box.x+6+pos.x,y=box.y+m.header-pos.y,width=37,height=37};local target=display.gaps and display.gaps[key] and result.holes or result.cells;target[#target+1]=e
  end
 end
 return result
end

-- Geometry only: no item/metadata rows survive a bind. The owner fences character
-- changes synchronously and calls Reset on hide/compatibility loss.
function Layout.Reset(state)
 state.history,state.historyTruncated=nil,nil
 state.heldCells,state.heldPlaces={},{}
 state.heldRows,state.heldPlacesFor,state.scope,state.dataScope=nil,nil,nil,nil
end
-- Whitelisted layout settings only: unrelated colors/metadata/search do not tidy
-- widths. Native ApplyStyle releases compact places, not neededCells widths.
local function layoutKey(value)
 if type(value)~='table'then return type(value)..':'..tostring(value)end
 local keys={};for k in pairs(value)do keys[#keys+1]=k end
 table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
 local parts={};for _,k in ipairs(keys)do local v=layoutKey(value[k]);parts[#parts+1]=#tostring(k)..':'..tostring(k)..#v..':'..v end
 return table.concat(parts)
end
function Layout.Begin(state,display,contract)
 local s,r,o=display.selection or {},contract.revision or {},contract.settings
 local cacheTabs={}
 for _,tab in ipairs(display.tabs or {})do cacheTabs[tab.key]={container=tab.nativeContainerID,tab=tab.nativeTabID}end
 local dataScope=layoutKey({design=contract.design,view=s.view or o.view,reset=r.layout,cacheTabs=cacheTabs,
  categories={records=o.categories and o.categories.records,manual=o.categories and o.categories.manualByItemID,filters=o.categoryFilters},stacking=o.stacking,order=o.itemOrderByView,pinned=o.customSectionSort,
  sectionSort=contract.design=='next' and o.next.sectionSortByView or o.classic.sectionSortByView,
  gaps=o.presentation.preserveItemGaps,inBagSearch=o.shared.inBagSearch})
 local scope=layoutKey({data=dataScope,tabMode=s.tabMode,group=s.groupKey,tab=s.tabKey,category=s.category and s.category.name})
 local changed=state.scope~=scope
 if changed then
  -- Bind's boundTab/boundView reset is distinct from the kind-wide data
  -- pipeline's resetLayout/wipe. A group switch must not erase data gaps.
  local history,truncated
  if state.dataScope==dataScope then history,truncated=state.history,state.historyTruncated end
  Layout.Reset(state);state.scope=scope;state.dataScope=dataScope
  state.history,state.historyTruncated=history,truncated
 end
 if state.widthRevision~=r.widths then state.heldCells,state.heldPlaces={},{};state.widthRevision=r.widths end
 local theme=contract.style.themeKey..':'..tostring(r.theme or 0)
 if state.theme~=theme then state.heldPlaces={};state.theme=theme end
 return changed
end
-- data/items.lua:1838-1966, projected onto owned geometric entries. The
-- identity below is an evidenced saved variant, NOT a fabricated native hash/GUID.
-- No previous item/link/metadata/count survives this projection. See history map.
Layout.HISTORY_LIMIT=16384
local function historyIdentity(item,contract)
 if not item.variantKnown or not item.variantKey then return end
 local traits={variant=item.variantKey};local m=item.metadata or {};local known,values=m.known or {},m.values or {}
 for _,field in ipairs({'binding','level','appearanceid'})do
  if field~='appearanceid' or contract.settings.stacking.dontMergeTransmog then
   traits[field]={known=known[field]==true,value=known[field] and values[field] or nil}
  end
 end
 return layoutKey(traits)
end
function Layout.History(state,display,contract,preview,universe)
 if display.selection.view==4 or not contract.settings.presentation.preserveItemGaps then
  if not preview then state.history,state.historyTruncated=nil,nil end
  return display
 end
 universe=universe or display
 local current,byIdentity={},{ }
 local definitions={};for _,section in ipairs(display.sections)do definitions[section.key]=section end
 for _,item in ipairs(universe.items)do
  local identity=historyIdentity(item,contract)
  local row={key=item.key,identity=identity,section=item.sectionKey,groupKey=item.groupKey,
   tabKey=item.locations and item.locations[1] and item.locations[1].tabKey}
  current[row.key]=row
  if identity then byIdentity[identity]=byIdentity[identity] or {};byIdentity[identity][row.key]=row end
 end
 local enabled=state.visible==true
 local previous=enabled and state.history or nil
 local rows,used,actions={},{},{}
 if previous then
  local buckets={}
  for _,p in ipairs(previous)do if not p.gap and p.identity then
   buckets[p.identity]=buckets[p.identity] or {};table.insert(buckets[p.identity],p)
  end end
  for identity,prevs in pairs(buckets)do
   local candidates=byIdentity[identity] or {}
   for _,p in ipairs(prevs)do if candidates[p.key] and not used[p.key]then actions[p]=candidates[p.key];used[p.key]=true end end
   local remaining={};for key in pairs(candidates)do if not used[key]then remaining[#remaining+1]=key end end;table.sort(remaining)
   local i=1
   for _,p in ipairs(prevs)do if not actions[p] and remaining[i]then local key=remaining[i];actions[p]=candidates[key];used[key]=true;i=i+1 end end
  end
  for _,p in ipairs(previous)do
   if p.gap then rows[#rows+1]=p
   elseif actions[p] then rows[#rows+1]=actions[p]
   elseif p.identity then rows[#rows+1]={gap=true,section=p.section,tabKey=p.tabKey,groupKey=p.groupKey}
   end
  end
 end
 for _,item in ipairs(universe.items)do if not used[item.key]then rows[#rows+1]=current[item.key]end end
 -- Source history lasts until close/reset. Admit finite owned bookkeeping;
 -- never drop a current row or turn a geometric hole into bank free space.
 local saturated=#rows>Layout.HISTORY_LIMIT
 if saturated then
  local bounded={};local drop=#rows-Layout.HISTORY_LIMIT
  for _,r in ipairs(rows)do if r.gap and drop>0 then drop=drop-1 else bounded[#bounded+1]=r end end
  rows=bounded
 end
 local out={};for k,v in pairs(display)do out[k]=v end
 out.sections={};out.gaps={};out.historySaturated=saturated or state.historyTruncated==true
 out.notices={};for _,notice in ipairs(display.notices or {})do out.notices[#out.notices+1]=notice end
 out.notices[#out.notices+1]={code='history-identity-incomplete',severity='warning',fields={'nativeItemHash','itemGUID','bankReadWave'},
  message='Gap history uses saved physical/full-variant evidence; native stat-hash, same-GUID rehash continuity and live bank read-wave state are unavailable.'}
 if out.historySaturated then out.notices[#out.notices+1]={code='history-saturated',severity='warning',fields={},
  message='Transient gap history reached its owned safety bound; oldest holes were reclaimed. Close and reopen to tidy.'}end

 local sections,emitted={},{ }
 local selected,selectedByIdentity={},{ }
 for _,item in ipairs(display.items)do
  selected[item.key]=item
  local identity=historyIdentity(item,contract)
  if identity then selectedByIdentity[identity]=selectedByIdentity[identity] or {};table.insert(selectedByIdentity[identity],item.key)end
 end
 local function emit(r,key)
  local section=sections[r.section]
  if not section then
   section={};local original=definitions[r.section]
   if original then for k,v in pairs(original)do section[k]=v end
   else section.key=r.section;section.title=r.section;section.kind='category';section.itemKeys={};section.cellCount=0;section.units=0;section.validity='unknown' end
   section.layoutKeys={};sections[r.section]=section;out.sections[#out.sections+1]=section
  end
  if r.gap then key={};out.gaps[key]={sectionKey=r.section} else emitted[key]=true end
  section.layoutKeys[#section.layoutKeys+1]=key
 end
 local selection=display.selection
 for _,r in ipairs(rows)do
  if r.gap then
   if (not selection.tabKey or selection.tabKey==r.tabKey) and (not selection.groupKey or selection.groupKey==r.groupKey)
    and (not selection.category or selection.category.name==r.section)then emit(r)end
  else
   local key=selected[r.key] and not emitted[r.key] and r.key
   -- Selected structural boundaries precede virtual merging in the owned
   -- model. Its root can differ from the kind-wide root: substitute only a
   -- current selected row of that evidenced identity, never a historical row.
   if not key then for _,candidate in ipairs(selectedByIdentity[r.identity] or {})do if not current[candidate] and not emitted[candidate]then key=candidate;break end end end
   if key then emit({section=selected[key].sectionKey},key)end
  end
 end
 -- Preserve all current selected rows even where native identity is unknown.
 for _,item in ipairs(display.items)do if not emitted[item.key]then emit({section=item.sectionKey},item.key)end end
 if ns.OfflineModel and ns.OfflineModel.SortSections then
  ns.OfflineModel.SortSections(out.sections,contract.settings,selection.view,contract.design,true)
 end
 if not preview then
  local stored={};for i,r in ipairs(rows)do stored[i]={key=r.key,identity=r.identity,section=r.section,gap=r.gap,tabKey=r.tabKey,groupKey=r.groupKey}end
  state.history=enabled and #stored<=Layout.HISTORY_LIMIT and stored or nil
  state.historyTruncated=enabled and out.historySaturated or nil
 end
 return out
end
function Layout.Build(display,contract,width,textWidths,layoutWidth,retained,preview)
 textWidths=textWidths or {}
 layoutWidth=layoutWidth or width
 local settings,skin=contract.settings,contract.style
 if contract.design=='classic' then return Layout.Classic(display,contract,width,textWidths or {})end
 local l=skin.layout;local unit=skin.pixel.factor/skin.pixel.effectiveScale
 local pixel={}
 function pixel:Length(_,v)if v==0 then return 0 end;return math.max(1,math.floor(v/unit+.5))*unit end
 function pixel:Snap(_,v)return math.floor(v/unit+.5)*unit end
 function pixel:Floor(_,v)return math.floor(v/unit+1e-6)*unit end
 function pixel:Lengths(f,a,b)return self:Length(f,a),self:Length(f,b)end
 local style={GAP=l.gap,SECTION_HEADER=l.sectionHeader,SECTION_SPACING=l.sectionSpacing}
 local nextContent={MIN_COLUMN_CELLS=2};local canvasProto={}
function canvasProto:PerRow(layoutWidth)
  local step = self:cellWidth() + style.GAP
  return math.max(1, math.floor((layoutWidth + style.GAP) / step + 1e-6))
end

function canvasProto:RowWidth(perRow)
  return perRow * (self:cellWidth() + style.GAP) - style.GAP
end

function canvasProto:ColumnSplit(layoutWidth)
  if self.columnSource == nil then
    return nil
  end
  local wanted, fill, wide, wideRows, compact, gap = self.columnSource()
  local apart = gap == true and 1 or 0
  local cells = self:PerRow(layoutWidth)
  local count = math.min(wanted, math.floor((cells + apart) / (nextContent.MIN_COLUMN_CELLS + apart)))
  compact = compact == true and wanted > 1 and cells > 1
  if count <= 1 and not compact then
    return nil
  end
  local shared = cells - (count - 1) * apart
  local split, base, spare = {}, math.floor(shared / count), shared % count
  for i = 1, count do
    split[i] = base + (i <= spare and 1 or 0)
  end
  return { cells = cells, count = count, split = split, down = fill == "down", wide = wide == true,
    wideRows = wideRows, compact = compact, apart = apart }
end

function canvasProto:neededCells(grid, section)
  if grid.wideRows ~= self.heldRows then
    self.heldRows = grid.wideRows
    self.heldCells = {}
  end
  local held = self.heldCells[section.name]
  if held ~= nil then
    return held
  end
  local needed = math.ceil(#section.entries / (grid.wideRows - 1))
  if self.frame:IsVisible() then
    self.heldCells[section.name] = needed
  end
  return needed
end

function canvasProto:compactLengths(grid)
  local cellWidth, gap = self:gridLengths(self.frame, grid.cells)
  local header, spacing = pixel:Lengths(self.frame, style.SECTION_HEADER, style.SECTION_SPACING)
  return { step = cellWidth + gap, gap = gap, header = header, spacing = spacing, apart = grid.apart }
end

function canvasProto:compactTextCells(grid, section, step, gap)
  return math.min(grid.cells, math.ceil((self:titleRowWidth(section) + self:compactTextEnd() + gap) / step - 1e-6))
end

function canvasProto:compactTextEnd()
  local S = style.Theme.Sections
  return pixel:Snap(self.frame, S.Compact and S.Compact.TextEnd or 0)
end

function canvasProto:compactShapes(grid, section, step, gap)
  local textCells = self:compactTextCells(grid, section, step, gap)
  local entries = #section.entries
  local most = grid.split[1]
  if grid.wide then
    most = math.max(most, math.min(math.ceil(entries / (grid.wideRows - 1)), grid.cells))
  end
  local rows = math.ceil(entries / most)
  local tallest = grid.wide and math.max(rows, grid.wideRows - 1) or entries
  local shapes = {}
  while rows <= tallest do
    local cells = math.max(textCells, math.ceil(entries / rows))
    table.insert(shapes, cells)
    if cells == textCells then
      break
    end
    rows = math.ceil(entries / (cells - 1))
  end
  return shapes
end

local function compactHeight(lengths, entries, cells)
  return lengths.header + math.ceil(entries / cells) * lengths.step - lengths.gap
end

local function compactFreeTop(taken, start, cells, height, spacing, apart)
  local top, clear = 0, false
  while not clear do
    clear = true
    for c = math.max(1, start + 1 - apart), math.min(#taken, start + cells + apart) do
      for _, block in ipairs(taken[c]) do
        if block[1] < top + height + spacing - 1e-6 and block[2] + spacing > top + 1e-6 then
          top = block[2] + spacing
          clear = false
        end
      end
    end
  end
  return top
end

local function compactFit(taken, gridCells, shapes, entries, lengths)
  local best
  for _, cells in ipairs(shapes) do
    local height = compactHeight(lengths, entries, cells)
    for start = 0, gridCells - cells do
      local top = compactFreeTop(taken, start, cells, height, lengths.spacing, lengths.apart)
      if best == nil or top + height < best.top + best.height - 1e-6 then
        best = { start = start, cells = cells, top = top, height = height }
      end
    end
  end
  return best
end

local function compactStand(taken, place)
  for c = place.start + 1, place.start + place.cells do
    table.insert(taken[c], { place.top, place.top + place.height })
  end
end

local function compactTaken(gridCells)
  local taken = {}
  for c = 1, gridCells do
    taken[c] = {}
  end
  return taken
end

function canvasProto:compactPlaces(grid, sections, held)
  local lengths = self:compactLengths(grid)
  local taken, places = compactTaken(grid.cells), {}
  for _, section in ipairs(sections) do
    local place
    if held ~= nil then
      local at = held[section.name]
      local height = compactHeight(lengths, #section.entries, at.cells)
      place = { start = at.start, cells = at.cells, height = height,
        top = compactFreeTop(taken, at.start, at.cells, height, lengths.spacing, lengths.apart) }
    else
      place = compactFit(taken, grid.cells, self:compactShapes(grid, section, lengths.step, lengths.gap), #section.entries, lengths)
    end
    place.section = section
    compactStand(taken, place)
    table.insert(places, place)
  end
  return places
end

-- v0.9.7 row-aligned compact packing (upstream MIT, source pinned in SDK).
-- The old algorithm remains authoritative for the v0.9.5 contract.
if contract.sourceVersion=='0.9.7' then
-- compactOverlaps returns whether a block occupies the cells from start, or the cell on either side of them when sections have a
-- gap between them (apart).
---@param block NextCompactBlock
---@param start number
---@param cells number
---@param apart number
---@return boolean
local function compactOverlaps(block, start, cells, apart)
  return block.start < start + cells + apart and start < block.start + block.cells + apart
end

-- compactClear returns whether a section of this height at top, in the cells from start, is at least the section spacing from
-- every block. With a gap between sections (apart) the cell on either side is checked too, so no section is closer beside it
-- than one empty cell.
---@param blocks NextCompactBlock[]
---@param start number
---@param cells number
---@param top number
---@param height number
---@param lengths NextCompactLengths
---@return boolean
local function compactClear(blocks, start, cells, top, height, lengths)
  for _, block in ipairs(blocks) do
    if compactOverlaps(block, start, cells, lengths.apart) and block.top < top + height + lengths.spacing - 1e-6
      and block.bottom + lengths.spacing > top + 1e-6 then
      return false
    end
  end
  return true
end

-- compactNested returns whether a section of this height at top nests with every section of its row: it does not start partway
-- down one and end below it, and none starts partway down it and ends below it. Asked: "sections should never be off grid", of a
-- section stacked beside a taller one past that one's bottom, and the next section stacked under it partway down the row after.
---@param row NextCompactRow
---@param top number
---@param height number
---@return boolean
local function compactNested(row, top, height)
  local bottom = top + height
  for _, block in ipairs(row.blocks) do
    if block.top < top - 1e-6 and top < block.bottom - 1e-6 and bottom > block.bottom + 1e-6 then
      return false
    end
    if top < block.top - 1e-6 and block.top < bottom - 1e-6 and block.bottom > bottom + 1e-6 then
      return false
    end
  end
  return true
end

-- compactAbsorbs returns whether a section of this height can be placed on row r's line when it ends below the row. The rows whose
-- lines are above its bottom merge into row r, so each section on one of their lines must be directly under a section in its
-- cells (or the cell on either side, apart). Its bottom must equal the bottom of the last merged row, or reach at least the bottom
-- of the bag's last row: at any other bottom, the next row's line would not be one spacing below it.
---@param packing NextCompactPacking
---@param r number
---@param start number
---@param cells number
---@param height number
---@param lengths NextCompactLengths
---@return boolean
local function compactAbsorbs(packing, r, start, cells, height, lengths)
  local rows = packing.rows
  local top = rows[r].top
  local bottom = top + height
  local last = r
  while rows[last + 1] ~= nil and rows[last + 1].top < bottom - 1e-6 do
    last = last + 1
  end
  if bottom < rows[last].bottom - 1e-6 or (last < #rows and bottom > rows[last].bottom + 1e-6) then
    return false
  end
  for k = r, last do
    if not compactClear(rows[k].blocks, start, cells, top, height, lengths) then
      return false
    end
  end
  for k = r + 1, last do
    for _, block in ipairs(rows[k].blocks) do
      if block.top < rows[k].top + 1e-6 then
        local under = false
        for _, above in ipairs(rows[k - 1].blocks) do
          under = under or (compactOverlaps(above, block.start, block.cells, lengths.apart)
            and math.abs(above.bottom + lengths.spacing - block.top) < 1e-6)
        end
        if not under then
          return false
        end
      end
    end
  end
  return true
end

-- compactInRow returns the highest top for a section of this height in row r, in the cells from start, or nil: the row's line, or
-- directly under a section in its cells (or the cell on either side, apart). A stacked section ends within the row; a section on
-- the line ends within the row too, unless the rows under it merge into its row (compactAbsorbs).
---@param packing NextCompactPacking
---@param r number
---@param start number
---@param cells number
---@param height number
---@param lengths NextCompactLengths
---@return number?
local function compactInRow(packing, r, start, cells, height, lengths)
  local row = packing.rows[r]
  -- A section taller than the row can only be placed on its line.
  if row.top + height > row.bottom + 1e-6 then
    if compactClear(row.blocks, start, cells, row.top, height, lengths)
      and compactAbsorbs(packing, r, start, cells, height, lengths) then
      return row.top
    end
    return nil
  end
  local tops = { row.top }
  for _, block in ipairs(row.blocks) do
    if compactOverlaps(block, start, cells, lengths.apart) then
      table.insert(tops, block.bottom + lengths.spacing)
    end
  end
  table.sort(tops)
  for _, top in ipairs(tops) do
    if top + height > row.bottom + 1e-6 then
      return nil
    end
    if compactClear(row.blocks, start, cells, top, height, lengths) and compactNested(row, top, height) then
      return top
    end
  end
  return nil
end

-- compactFit is where a section ends highest, of its shapes, in the rows packed so far or on a new row's line a spacing under
-- the last: for one height, its usual shape, then the leftmost place.
---@param packing NextCompactPacking
---@param gridCells number
---@param shapes number[]
---@param entries number
---@param lengths NextCompactLengths
---@return NextCompactPlace
local function compactFit(packing, gridCells, shapes, entries, lengths)
  local rows, best = packing.rows, nil
  local nextLine = #rows > 0 and rows[#rows].bottom + lengths.spacing or 0
  for _, cells in ipairs(shapes) do
    local height = compactHeight(lengths, entries, cells)
    for start = 0, gridCells - cells do
      local top, row = nextLine, #rows + 1
      for r = 1, #rows do
        -- No place in this row or under it ends higher than the best found.
        if best ~= nil and rows[r].top + height >= best.top + best.height - 1e-6 then
          break
        end
        local at = compactInRow(packing, r, start, cells, height, lengths)
        if at ~= nil then
          top, row = at, r
          break
        end
      end
      if best == nil or top + height < best.top + best.height - 1e-6 then
        best = { start = start, cells = cells, top = top, height = height, row = row,
          line = row > #rows or top < rows[row].top + 1e-6 }
      end
    end
  end
  return best
end

-- compactStand records the area a section occupies in its row: a new row when the section starts one. For a section on a row's
-- line that ends below the row, the rows whose lines are above its bottom merge into that row (compactAbsorbs).
---@param packing NextCompactPacking
---@param place NextCompactPlace
local function compactStand(packing, place)
  local rows = packing.rows
  local row = rows[place.row]
  if row == nil then
    row = { top = place.top, bottom = place.top, blocks = {} }
    rows[place.row] = row
  end
  local bottom = place.top + place.height
  while rows[place.row + 1] ~= nil and rows[place.row + 1].top < bottom - 1e-6 do
    local merged = table.remove(rows, place.row + 1)
    for _, block in ipairs(merged.blocks) do
      table.insert(row.blocks, block)
    end
    row.bottom = math.max(row.bottom, merged.bottom)
  end
  row.bottom = math.max(row.bottom, bottom)
  table.insert(row.blocks, { top = place.top, bottom = bottom, start = place.start, cells = place.cells, place = place })
end

-- compactPlaces packs compact sections onto the icon grid's cells, in their order: each where it ends highest, whatever its bag's
-- columns, beside a taller section or in a hole an earlier one left, the usual spacing from what stands above it. Asked: "try to
-- compute what the most compact layout is possible, but making sure section names are always visible". Sections are arranged in
-- rows: each is on a row's line, or stacked partway down a row and ending within it, and a row's line is one spacing below the
-- lowest section of the row before (compactInRow). With held places (compactLayout), each section retains its cells, its row and
-- whether it is on the row's line, and only its top is worked out again: row by row, in the order of their last tops, each one
-- directly under the lowest section above it in its cells, or on the line, and each row one spacing below the one before. A
-- section that grew moves the sections under it, and the rows below its row, down, never across.
---@private
---@param grid NextColumnSplit
---@param sections NextSection[]
---@param held? table<string, NextCompactHeld>
---@return NextCompactPlace[]
function canvasProto:compactPlaces(grid, sections, held)
  local lengths = self:compactLengths(grid)
  local packing, places = { rows = {} }, {}
  if held == nil then
    for _, section in ipairs(sections) do
      local place = compactFit(packing, grid.cells, self:compactShapes(grid, section, lengths.step, lengths.gap),
        #section.entries, lengths)
      place.section = section
      compactStand(packing, place)
      table.insert(places, place)
    end
    -- A merged row's sections are in the row it merged into, and those on its line are stacked.
    for r, row in ipairs(packing.rows) do
      for _, block in ipairs(row.blocks) do
        block.place.row, block.place.line = r, block.top < row.top + 1e-6
      end
    end
    return places
  end
  local byRow = {}
  for i, section in ipairs(sections) do
    local at = held[section.name]
    byRow[at.row] = byRow[at.row] or {}
    table.insert(byRow[at.row], { section = section, at = at, order = i })
  end
  local placeOf, top = {}, 0
  for r, list in ipairs(byRow) do
    table.sort(list, function(a, b)
      if a.at.top ~= b.at.top then
        return a.at.top < b.at.top
      end
      return a.order < b.order
    end)
    local row = { top = top, bottom = top, blocks = {} }
    packing.rows[r] = row
    -- Sections on the line sort first and have nothing above them in their cells, so they are placed on the line.
    for _, entry in ipairs(list) do
      local at, standsAt = entry.at, top
      for _, block in ipairs(row.blocks) do
        if compactOverlaps(block, at.start, at.cells, lengths.apart) then
          standsAt = math.max(standsAt, block.bottom + lengths.spacing)
        end
      end
      local place = { section = entry.section, start = at.start, cells = at.cells, top = standsAt, row = r, line = at.line,
        height = compactHeight(lengths, #entry.section.entries, at.cells) }
      compactStand(packing, place)
      placeOf[entry.section] = place
    end
    top = row.bottom + lengths.spacing
  end
  for _, section in ipairs(sections) do
    table.insert(places, placeOf[section])
  end
  return places
end

end

function canvasProto:columnRows(grid, sections)
  local split, count = grid.split, grid.count
  local rows = {}
  if grid.down then
    local function fillDown(run)
      local tall = math.ceil(#run / count)
      for i, section in ipairs(run) do
        if grid.wide and self:neededCells(grid, section) > split[math.floor((i - 1) / tall) + 1] then
          fillDown({ unpack(run, 1, i - 1) })
          table.insert(rows, { { section = section, column = 1, span = count } })
          fillDown({ unpack(run, i + 1) })
          return
        end
      end
      local first = #rows
      for i, section in ipairs(run) do
        local at = first + (i - 1) % tall + 1
        rows[at] = rows[at] or {}
        table.insert(rows[at], { section = section, column = math.floor((i - 1) / tall) + 1, span = 1 })
      end
    end
    fillDown(sections)
    return rows
  end
  local function spanFrom(section, column)
    if not grid.wide then
      return 1
    end
    local needed, held = self:neededCells(grid, section), 0
    for c = column, count do
      held = held + split[c] + (c > column and grid.apart or 0)
      if held >= needed then
        return c - column + 1
      end
    end
    return nil
  end
  local row, column = {}, 1
  for _, section in ipairs(sections) do
    local span = spanFrom(section, column)
    if span == nil and column > 1 then
      table.insert(rows, row)
      row, column = {}, 1
      span = spanFrom(section, 1)
    end
    span = span or count
    table.insert(row, { section = section, column = column, span = span })
    column = column + span
    if column > count then
      table.insert(rows, row)
      row, column = {}, 1
    end
  end
  if #row > 0 then
    table.insert(rows, row)
  end
  return rows
end

function canvasProto:gridLengths(grid, cells)
  local cellWidth, gap = pixel:Lengths(grid, self:cellWidth(), style.GAP)
  if cells > 1 then
    gap = math.max(0, math.min(gap, pixel:Floor(grid, (self:RowWidth(cells) - cells * cellWidth) / (cells - 1))))
  end
  return cellWidth, gap
end

function canvasProto:MeasureSection(section, grid, width, layoutWidth)
  width = pixel:Floor(grid, width)
  local perRow = self:PerRow(layoutWidth)
  local cellWidth, gap = self:gridLengths(grid, section.gridCells or perRow)
  local cellHeight, header = pixel:Lengths(grid, self:cellHeight(), style.SECTION_HEADER)
  local m = { width = width, perRow = perRow, cellWidth = cellWidth, cellHeight = cellHeight, step = cellWidth + gap,
    rowStep = cellHeight + gap }
  if section.block ~= nil then
    m.rows = 0
    m.blockHeight = pixel:Ceil(grid, section.block:Height(width))
    m.height = header + m.blockHeight
    return m
  end
  m.rows = math.max(1, math.ceil(#section.entries / perRow))
  m.height = header + m.rows * (cellHeight + gap) - gap
  return m
end

local function cellsOf(grid, cell)
  local cells = (cell.span - 1) * grid.apart
  for c = cell.column, cell.column + cell.span - 1 do
    cells = cells + grid.split[c]
  end
  return cells
end


local function compactGridKey(grid)
 return table.concat({grid.cells,grid.count,tostring(grid.wide),tostring(grid.wideRows),grid.apart},':')
end
function canvasProto:holdsPlaces(grid,sections)
 local held=0;for _ in pairs(self.heldPlaces)do held=held+1 end
 if held~=#sections then return false end
 local lengths=self:compactLengths(grid)
 for _,section in ipairs(sections)do local at=self.heldPlaces[section.name]
  if at==nil or at.cells<self:compactTextCells(grid,section,lengths.step,lengths.gap)then return false end
 end
 return true
end
function canvasProto:compactLayout(grid,sections)
 local key=compactGridKey(grid);local holding=self.frame:IsVisible()
 local keep=holding and key==self.heldPlacesFor and self:holdsPlaces(grid,sections)
 local places=self:compactPlaces(grid,sections,keep and self.heldPlaces or nil)
 self.heldPlaces,self.heldPlacesFor={},key
 if holding then for _,p in ipairs(places)do
  self.heldPlaces[p.section.name]={start=p.start,cells=p.cells}
  if contract.sourceVersion=='0.9.7' then
   local at=self.heldPlaces[p.section.name];at.row=p.row;at.line=p.line;at.top=p.top
  end
 end end
 return places
end
local function compactKey(places)
 local parts={};for _,place in ipairs(places)do
  local key=place.start..':'..place.cells
  if contract.sourceVersion=='0.9.7' then key=key..':'..place.row..':'..tostring(place.line)end
  parts[#parts+1]=key
 end
 return table.concat(parts,',')
end
function canvasProto:compactWidest(grid,sections)
 local held=compactGridKey(grid)==self.heldPlacesFor and self:holdsPlaces(grid,sections) and self.heldPlaces or nil
 local places=self:compactPlaces(grid,sections,held);local widest=0
 for _,place in ipairs(places)do widest=math.max(widest,place.start+place.cells)end
 local wanted=compactKey(places)
 for cells=widest,grid.cells-1 do
  local narrower=self:ColumnSplit(self:RowWidth(cells))
  if narrower and compactKey(self:compactPlaces(narrower,sections))==wanted then return cells end
 end
 return grid.cells
end
function canvasProto:Widest(layoutWidth)
 local grid=layoutWidth and self:ColumnSplit(layoutWidth)
 local widest,whole,columned=0,0,{}
 for _,section in ipairs(self.order)do
  local away=self.away[section]
  if (away==nil or away.returning) and not self:IsLeaving(section)then
   if grid and section.kind~='category'then whole=math.max(whole,#section.entries)
   elseif grid then columned[#columned+1]=section else widest=math.max(widest,#section.entries)end
  end
 end
 if grid and grid.compact then widest=#columned>0 and self:compactWidest(grid,columned) or 0
 elseif grid and #columned>0 then
  local column,row=nextContent.MIN_COLUMN_CELLS,0
  for _,cells in ipairs(self:columnRows(grid,columned))do
   local alone=grid.wide and #cells==1 and (not grid.down or cells[1].span>1)
   for _,cell in ipairs(cells)do
    if alone then row=math.max(row,self:neededCells(grid,cell.section))
    elseif cell.span>1 then column=math.max(column,math.ceil((self:neededCells(grid,cell.section)-(cell.span-1)*grid.apart)/cell.span))
    else column=math.max(column,#cell.section.entries)end
   end
  end
  widest=math.max(grid.count*column+(grid.count-1)*grid.apart,row)
 end
 return math.max(widest,whole)
end
function canvasProto:NameCells(layoutWidth, most, short)
  local frame = self.frame
  local sections, widths = {}, {}
  for _, section in ipairs(self.order) do
    local away = self.away[section]
    if (away == nil or away.returning) and not self:IsLeaving(section) then
      table.insert(sections, section)
      widths[section] = self:titleRowWidth(section)
    end
  end
  local textEnd = self:compactTextEnd()
  local first = self:PerRow(layoutWidth)
  for cells = first, most do
    local width = cells == first and layoutWidth or self:RowWidth(cells)
    local grid = self:ColumnSplit(width)
    local row = pixel:Floor(frame, width - (short or 0)) + 1e-6
    local fits, columned = true, {}
    for _, section in ipairs(sections) do
      if grid ~= nil and section.kind == "category" then
        table.insert(columned, section)
      elseif widths[section] > row then
        fits = false
      end
    end
    if fits and #columned > 0 then
      local cellWidth, gap = self:gridLengths(frame, grid.cells)
      local step = cellWidth + gap
      if grid.compact then
        for _, section in ipairs(columned) do
          fits = fits and math.ceil((widths[section] + textEnd + gap) / step - 1e-6) <= grid.cells
        end
      else
        for _, placed in ipairs(self:columnRows(grid, columned)) do
          for _, cell in ipairs(placed) do
            fits = fits and widths[cell.section] <= pixel:Floor(frame, cellsOf(grid, cell) * step - gap) + 1e-6
          end
        end
      end
    end
    if fits then
      return cells
    end
  end
  return nil
end


 local options=settings.next
 local heldCells={};for k,v in pairs(retained and retained.heldCells or {})do heldCells[k]=v end
 local canvas=setmetatable({frame={},heldCells=heldCells,heldPlaces=retained and retained.heldPlaces or {},heldRows=retained and retained.heldRows,heldPlacesFor=retained and retained.heldPlacesFor,columnSource=function()return display.selection and display.selection.view==4 and 1 or options.sectionColumns,options.sectionFill,options.sectionSpan,options.sectionWideRows,options.sectionCompact,options.sectionGap end},{__index=canvasProto})
 function canvas:cellWidth()return math.max(1,math.floor(l.icon*options.iconScale/100+.5))end
 canvas.cellHeight=canvas.cellWidth
 function canvas:titleRowWidth(s)return textWidths[s.name] or 60 end
 function canvas:compactTextEnd()local c=skin.next.sections.Compact;return pixel:Snap(self.frame,c and c.TextEnd or 0)end
 function canvas.frame:IsVisible()return retained~=nil and retained.visible==true end
 local grid=canvas:ColumnSplit(layoutWidth);local all={}
 for _,s in ipairs(display.sections)do all[#all+1]={name=s.key,entries=s.layoutKeys or s.itemKeys,source=s,kind=s.kind=='cache-tab' and 'category' or s.kind}end
 local seen={};for _,s in ipairs(all)do seen[s.name]=true end
 for name in pairs(canvas.heldCells)do if not seen[name]then canvas.heldCells[name]=nil end end
 canvas.order=all;canvas.away={}
 function canvas:IsLeaving() return false end
 local result={sections={},cells={},holes={},entries={},bySection={},height=0,width=width}
 function result:NameCells(at,most,short) return canvas:NameCells(at,most,short) end
 function result:Widest(at)return canvas:Widest(at)end
 function result:PerRow(at) return canvas:PerRow(at) end
 function result:RowWidth(n) return canvas:RowWidth(n) end
 function result:CellWidth() return pixel:Length(canvas.frame,canvas:cellWidth()) end
 result.CellHeight=result.CellWidth
 local function place(s,x,y,cells,givenWidth,givenLayout)
  s.gridCells=grid and grid.cells
  local cw,gap=canvas:gridLengths(canvas.frame,grid and grid.cells or cells)
  local m=canvas:MeasureSection(s,canvas.frame,givenWidth or cells*(cw+gap)-gap,givenLayout or canvas:RowWidth(cells))
  local box={key=s.name,source=s.source,x=x,y=y,width=m.width,height=m.height,cellParentHeight=m.blockHeight or m.rows*m.rowStep,header=pixel:Length(canvas.frame,l.sectionHeader)}
  result.sections[#result.sections+1]=box;result.bySection[box.key]=box;result.entries[#result.entries+1]=box
  for j,key in ipairs(s.entries)do local e={key=key,sectionKey=s.name,x=x+(j-1)%m.perRow*m.step,y=y+box.header+math.floor((j-1)/m.perRow)*m.rowStep,width=m.cellWidth,height=m.cellHeight};local target=display.gaps and display.gaps[key] and result.holes or result.cells;target[#target+1]=e end
  result.height=math.max(result.height,y+m.height);return m.height
 end
 local spacing=pixel:Length(canvas.frame,l.sectionSpacing)
 if grid and grid.compact then
  local cw,gap=canvas:gridLengths(canvas.frame,grid.cells)
  for _,p in ipairs(canvas:compactLayout(grid,all))do place(p.section,p.start*(cw+gap),p.top,p.cells)end
 elseif grid then
  local cw,gap=canvas:gridLengths(canvas.frame,grid.cells);local step=cw+gap;local y=0
  for _,row in ipairs(canvas:columnRows(grid,all))do local tallest=0
   for _,cell in ipairs(row)do local cells,start=0,0
    for i=1,cell.column-1 do start=start+grid.split[i]+grid.apart end
    for i=cell.column,cell.column+cell.span-1 do cells=cells+grid.split[i]+(i>cell.column and grid.apart or 0)end
    tallest=math.max(tallest,place(cell.section,start*step,y,cells))
   end;y=y+tallest+spacing
  end
 else local y=0;for _,s in ipairs(all)do y=y+place(s,0,y,canvas:PerRow(layoutWidth),width,layoutWidth)+spacing end end
 if not (grid and grid.compact)then canvas.heldPlaces={}end
 if retained and not preview then
  retained.heldCells,retained.heldPlaces=canvas.heldCells,canvas.heldPlaces
  retained.heldRows,retained.heldPlacesFor=canvas.heldRows,canvas.heldPlacesFor
 end
 return result
end
