local _, ns = ...
local Model = {}
ns.Model = Model

local function plain(value)
  return not (type(issecretvalue) == 'function' and issecretvalue(value))
end
local function number(value)
  return plain(value) and type(value) == 'number' and value == value and value > 0 and value < math.huge and value % 1 == 0
end
local function text(value)
  return plain(value) and type(value) == 'string' and value ~= ''
end
local function tabular(value)
  return plain(value) and type(value) == 'table' and getmetatable(value)==nil
end
local function itemLink(value)
  if not text(value) then return nil end
  local payload = value:match('|H(item:[^|]+)|h') or value:match('^(item:[^|%s]+)$')
  if payload and payload:match('^item:%d+') then return value, payload end
end
-- The physical projection validates the complete supplied item payload. Keep the
-- historical aggregate parser above permissive. Numeric fields may be empty or
-- signed; do not normalize them or discard any trailing fields. The optional
-- crafter GUID follows the counted lists in frozen BetterBags ParseItemLink
-- (data/items.lua:4502-4556); Syndicator also recognizes its Player- marker.
local function physicalItemLink(value)
  local link,payload=itemLink(value)
  if not payload or not (payload:match('^item:%d+$') or payload:match('^item:%d+:')) then return end
  local fields,guidIndex={}
  for field in (payload:sub(6)..':'):gmatch('(.-):') do
    fields[#fields+1]=field
    if field~='' and not field:match('^%-?%d+$') then
      if guidIndex or not field:match('^Player%-%d+%-%x+$') then return end
      guidIndex=#fields
    end
  end
  if guidIndex then
    local position=13 -- first count after itemContext
    for _,width in ipairs({1,2,1,1,1}) do -- bonuses, modifiers, three relic lists
      local count=fields[position]
      if not count or (count~='' and not count:match('^%d+$')) then return end
      count=count=='' and 0 or tonumber(count)
      if not count or count>#fields then return end
      position=position+1+count*width
    end
    if guidIndex~=position then return end
  end
  return link,payload
end
local categories = {Materials=true, Consumables=true, Equipment=true, Other=true}

local generation = 0
local function tuple(...)
  local parts={}
  for i=1,select('#',...) do
    local value=select(i,...)
    local v=type(value)=='number' and string.format('%.17g',value) or value
    parts[#parts+1]=#v..':'..v
  end
  return table.concat(parts)
end
local function indexes(t)
  local keys,valid={},true
  for k in next,t do if number(k) then keys[#keys+1]=k else valid=false end end
  table.sort(keys);return keys,valid
end
-- Closed static resolver projection. Saved-slot evidence wins for saved state.
local staticFields={name='name',type='itemType',subtype='itemSubType',category='category',
  equipmentlocation='itemEquipLoc',expansionid='expacID',class='classID',subclass='subclassID',
  level='level',bindtype='bindtype',minlevel='minlevel',stacksize='stacksize',price='price',
  reagent='reagent',equipment='equipment',hasuse='hasuse',cosmetic='cosmetic',pet='pet',
  scrappable='scrappable',quality='craftingQuality',track='track',upgradelevel='upgradelevel',
  upgrademax='upgrademax',maxlevel='maxlevel',transmoggable='transmoggable',expansion='expansion'}
local booleanFields={reagent=true,equipment=true,hasuse=true,cosmetic=true,pet=true,scrappable=true,transmoggable=true}
local textFields={name=true,type=true,subtype=true,category=true,equipmentlocation=true,track=true,expansion=true}
local unknownFields={'guid','equipmentset','binding','bound','tooltip','quest','activequest','inset',
  'upgrade','toy','known','usable','equippable','collectable','petcount','petlimit','slotequipped',
  'slotbest','appearance','source','auctionable','total','bagid','stat','bonusid','upgradeable'}
local function finite(v)
  return plain(v) and type(v)=='number' and v==v and v>=0 and v<math.huge
end
local function metadata(stack,tab,slot,resolve,nameKnown)
  local m=stack.metadata
  local function set(field,value)
    m.values[field]=value;m.known[field]=true;m.reasons[field]=nil
  end
  for _,field in ipairs(unknownFields) do m.reasons[field]='unavailable-snapshot-metadata' end
  local ok,info=pcall(resolve or function()return{}end,stack.itemID,stack.link)
  info=ok and tabular(info) and info or {}
  for field,source in pairs(staticFields) do
    local value=rawget(info,source)
    if plain(value) and ((booleanFields[field] and type(value)=='boolean') or
      (textFields[field] and type(value)=='string' and (value~='' or field=='equipmentlocation')) or
      (not booleanFields[field] and not textFields[field] and finite(value))) then set(field,value)
    else m.reasons[field]=plain(value) and value==nil and 'unresolved' or 'invalid-metadata' end
  end
  if not m.known.name and stack.link then
    local name=stack.link:match('|h%[(.-)%]|h');if text(name) then set('name',name) end
  end
  set('id',stack.itemID);set('stackcount',stack.count);set('slotid',stack.slotIndex)
  if nameKnown then set('bagname',tab.name) else m.reasons.bagname='unavailable-cache-metadata' end
  if tab.nativeContainerID~=nil then set('bagid',tab.nativeContainerID) end
  for field,source in pairs({isbound='isBound',lootable='hasLoot'}) do
    local value=rawget(slot,source)
    if plain(value) and type(value)=='boolean' then set(field,value) else m.reasons[field]='unavailable-cache-metadata' end
  end
  local rarity=rawget(slot,'quality')
  if not (finite(rarity) and rarity%1==0 and rarity<=8) then rarity=rawget(info,'quality') end
  if finite(rarity) and rarity%1==0 and rarity<=8 then set('rarity',rarity) else m.reasons.rarity='unresolved' end
end
-- Match the frozen Syndicator IsForever build contract, never a bank API.
local function containerID(index,section)
  if index>9 or type(GetBuildInfo)~='function' then return end
  local ok,_,_,_,build=pcall(GetBuildInfo)
  if not ok or not number(build) or build<16000 or build>=20000 then return end
  if not tabular(Enum) or not tabular(rawget(Enum,'BagIndex')) then return end
  local id=rawget(Enum.BagIndex,'CharacterBankTab_'..index)
  if not plain(id) or type(id)~='number' or id~=id or math.abs(id)==math.huge or id%1~=0 then return end
  for _,field in ipairs({'nativeContainerID','bagID'}) do
    local value=rawget(section,field)
    if not plain(value) or (value~=nil and value~=id) then return end
  end
  for _,field in ipairs({'nativeTabID','tabID'}) do
    local value=rawget(section,field)
    if not plain(value) or value~=nil then return end
  end
  return id
end
local function owned(result,data,resolve)
  generation=generation+1
  result.snapshotKey=tuple('snapshot',generation)
  result.tabs={};result.stacks={};result.emptySlots={}
  result.schema=tabular(data) and tabular(rawget(data,'bankTabs')) and next(data.bankTabs)~=nil and 'bankTabs' or 'legacy'
  result.stale=true;result.complete=false;result.capacityKnown=false
  if not tabular(data) then return end
  local sections=rawget(data,result.schema=='bankTabs' and 'bankTabs' or 'bank')
  if not tabular(sections) then return end
  local sectionKeys,validSections=indexes(sections)
  local allComplete,totalCapacity=#sectionKeys>0 and validSections,0
  local allCapacity=#sectionKeys>0 and validSections
  for _,index in ipairs(sectionKeys) do
    local section=rawget(sections,index)
    local tab={key=tuple(result.schema,index),cacheTabIndex=index,schema=result.schema,
      name='Bank section '..index,status='unknown',capacityKnown=false,stackKeys={},emptySlotKeys={}}
    result.tabs[#result.tabs+1]=tab
    if tabular(section) then
      if result.schema=='bankTabs' then
        if text(rawget(section,'name')) then tab.name=section.name end
        local icon=rawget(section,'icon')
        if text(icon) or number(icon) then tab.icon=icon end
        tab.nativeContainerID=containerID(index,section)
        if tab.nativeContainerID~=nil then tab.identityEvidence='syndicator-forever-enum-v1' end
      end
      local slots
      if result.schema=='bankTabs' then slots=rawget(section,'slots') else slots=section end
      if tabular(slots) then
        local keys,validKeys=indexes(slots)
        local contiguous,valid=#keys>0 and validKeys,#keys>0 and validKeys
        for position,slotIndex in ipairs(keys) do
          if slotIndex~=position then contiguous=false end
          local slot=rawget(slots,slotIndex)
          if tabular(slot) then
            local link,payload=physicalItemLink(rawget(slot,'itemLink'))
            local id=number(rawget(slot,'itemID')) and slot.itemID or (payload and tonumber(payload:match('^item:(%d+)')))
            if number(id) and number(rawget(slot,'itemCount')) then
              if payload and tonumber(payload:match('^item:(%d+)'))~=id then link,payload=nil,nil end
              local key=tuple(tab.key,slotIndex)
              local stack={key=key,tabKey=tab.key,cacheTabIndex=index,slotIndex=slotIndex,
                itemID=id,count=slot.itemCount,link=link,variantKey=payload or tuple('unknown',key),variantKnown=payload~=nil,nativeContainerID=tab.nativeContainerID,
                metadata={values={},known={},reasons={},generation=generation}}
              metadata(stack,tab,slot,resolve,result.schema=='bankTabs' and text(rawget(section,'name')))
              result.stacks[#result.stacks+1]=stack;tab.stackKeys[#tab.stackKeys+1]=key
              local sourceLink=rawget(slot,'itemLink')
              if not payload and (not plain(sourceLink) or sourceLink~=nil) then valid=false end
            elseif next(slot)==nil then
              valid=false
              local empty={key=tuple(tab.key,slotIndex),tabKey=tab.key,slotIndex=slotIndex,explicit=true,knowledge='cache-empty'}
              result.emptySlots[#result.emptySlots+1]=empty;tab.emptySlotKeys[#tab.emptySlotKeys+1]=empty.key
            else valid=false end
          else valid=false;contiguous=false end
        end
        if contiguous then tab.capacityKnown=true;tab.capacity=#keys end
        if #keys>0 then tab.status=valid and contiguous and 'complete' or 'partial' end
      end
    end
    if tab.status~='complete' then allComplete=false end
    if tab.capacityKnown then totalCapacity=totalCapacity+tab.capacity else allCapacity=false end
  end
  result.complete=allComplete and not result.partial
  result.capacityKnown=allCapacity
  if allCapacity then result.capacity=totalCapacity end
end

function Model.Build(data, resolve, observed)
  -- Resolve once per exact identity in this build, never retain borrowed metadata
  -- across generations or character switches. Both projections see the same facts.
  local resolver,cache=resolve,{}
  resolve=function(id,link)
    local key=tuple(id,link or '')
    if not cache[key] then
      local ok,info=pcall(resolver or function()return{}end,id,link)
      cache[key]=ok and tabular(info) and info or {}
    end
    return cache[key]
  end
  local result = {status='missing',items={},total=0,partial=false,metadataPending=false}
  if not tabular(data) then owned(result,data,resolve);return result end
  local bankTabs = tabular(data.bankTabs) and data.bankTabs or nil
  local useTabs = bankTabs and next(bankTabs) ~= nil
  local sections = useTabs and bankTabs or (tabular(data.bank) and data.bank or {})
  local byKey, recorded = {}, observed == true
  for sectionIndex, section in pairs(sections) do
    if number(sectionIndex) then
      if not tabular(section) then
        result.partial = true
      else
        local slots
        if useTabs then slots=section.slots else slots=section end
        if tabular(slots) then
          if useTabs and next(slots)==nil then result.partial=true end
          local sectionName = useTabs and text(section.name) and section.name or ('Bank section '..sectionIndex)
          for slotIndex, slot in pairs(slots) do
            if number(slotIndex) then
              if not tabular(slot) then
                result.partial = true
              else
                recorded = true
                local link, payload = itemLink(slot.itemLink)
                local id = number(slot.itemID) and slot.itemID or (payload and tonumber(payload:match('^item:(%d+)')))
                if id then
                  if not number(id) or not number(slot.itemCount) then
                    result.partial = true
                  else
                    if payload and tonumber(payload:match('^item:(%d+)')) ~= id then
                      link, payload = nil, nil
                      result.partial = true
                    end
                    local key = payload or ('item:'..id)
                    local row = byKey[key]
                    if not row then
                      local ok, info = pcall(resolve or function() return {} end, id, link)
                      info = ok and tabular(info) and info or {}
                      local cachedName = link and link:match('|h%[(.-)%]|h')
                      local name = text(info.name) and info.name or cachedName or ('Item #'..id)
                      local icon = (text(info.icon) or number(info.icon)) and info.icon
                        or ((text(slot.iconTexture) or number(slot.iconTexture)) and slot.iconTexture)
                        or 'Interface\\Icons\\INV_Misc_QuestionMark'
                      local quality = plain(info.quality) and type(info.quality)=='number' and info.quality
                        or (plain(slot.quality) and type(slot.quality)=='number' and slot.quality) or 1
                      if quality ~= quality or quality < 0 or quality > 8 then quality=1 end
                      local category = text(info.category) and categories[info.category] and info.category or 'Other'
                      row = {key=key,itemID=id,link=link,count=0,name=name,icon=icon,quality=quality,category=category,locations={}}
                      row.itemInfo={itemID=id}
                      for _,field in ipairs({'itemType','itemSubType','itemEquipLoc','classID','subclassID','expacID'})do
                        local value=info[field]
                        if plain(value)and(text(value)or(type(value)=='number'and value==value and value>=0 and value<math.huge))then row.itemInfo[field]=value end
                      end
                      byKey[key]=row; result.items[#result.items+1]=row
                      if not text(info.name) then result.metadataPending=true end
                    end
                    row.count=row.count+slot.itemCount
                    result.total=result.total+slot.itemCount
                    row.locations[#row.locations+1]={section=sectionName,slot=slotIndex,count=slot.itemCount}
                  end
                elseif next(slot) ~= nil then
                  result.partial = true
                end
              end
            end
          end
        elseif useTabs then
          result.partial = true
        end
      end
    end
  end
  table.sort(result.items, function(a,b)return a.key<b.key end)
  result.status=recorded and 'ready' or 'missing'
  owned(result,data,resolve)
  return result
end

-- Legacy strings remain readable: 'all' is the historical no-filter value.
-- New menu selections use a tagged SavedVariables table, never a string prefix.
function Model.CategoryName(selection)
  if tabular(selection)then
    if plain(selection.kind)and selection.kind=='category'and text(selection.name)then return selection.name end
  elseif text(selection)and selection~='all'then return selection end
end
function Model.CategorySelection(name)return {kind='category',name=name}end
function Model.CategoryLabel(selection)return Model.CategoryName(selection)or 'All items'end

function Model.Query(snapshot, search, category, sort)
  local rows, total = {}, 0
  search = text(search) and search:lower() or ''
  local selected=Model.CategoryName(category)
  for _, row in ipairs(snapshot.items or {}) do
    if (selected == nil or row.category == selected)
      and (search == '' or row.name:lower():find(search, 1, true)) then
      rows[#rows+1]=row
      total=total+row.count
    end
  end
  table.sort(rows, function(a,b)
    if sort == 'count' and a.count ~= b.count then return a.count > b.count end
    local left,right=a.name:lower(),b.name:lower()
    if left ~= right then return left < right end
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
  end)
  return rows,total
end
