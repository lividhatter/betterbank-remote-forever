-- Sort slot ranks/ordering adapted from BetterBags util/sort.lua; see notice below.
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
local _, ns = ...
local Offline = {};ns.OfflineModel = Offline
-- Owned, stateless projection of reviewed BetterBags categories/items contracts.
-- No native methods, ephemeral membership, callbacks or cache writes.
local function copy(t)
  if type(t)~='table' then return t end
  local c={};for k,v in pairs(t) do c[k]=copy(v) end;return c
end
local function tuple(...)
  local out={};for i=1,select('#',...) do local v=tostring(select(i,...));out[#out+1]=#v..':'..v end;return table.concat(out)
end
local function known(m,f)if m.known[f] then return m.values[f] end end
local function label(token)if type(token)=='string' and type(_G[token])=='string' and _G[token]~='' then return _G[token] end end
local function expansion(id)return id and _G['EXPANSION_NAME'..(id==254 and 1 or id)] end
local function recordOrder(a,b)
  if (a.priority or 10)~=(b.priority or 10) then return (a.priority or 10)<(b.priority or 10) end
  if a.name:lower()~=b.name:lower() then return a.name:lower()<b.name:lower() end;return a.name<b.name
end
-- A bounded data-only projection of Localization:G, never a native method call.
-- Presence of this typed record means Task4 verified the current locale/raw data.
local function ownedLabel(labels,key)
  if type(labels)=='table' and getmetatable(labels)==nil then
    local locale,values=rawget(labels,'locale'),rawget(labels,'values')
    if type(locale)=='string' and locale~='' and type(values)=='table' and getmetatable(values)==nil then
      local value=rawget(values,key)
      if value==nil then return key,true end -- verified native L:G key fallback
      if type(value)=='string' then return value,true end
    end
  end
  return key,false -- provisional key only; absence is not verified English parity
end
local function builtin(m,filters,labels,quest,character)
  local uncertain=not m.known.rarity
  local needed=false
  if quest and quest.enabled then
    if quest.coverage~='verified' then uncertain=true
    elseif next(quest.needed or {})~=nil then
      if not character or character~=quest.character or not m.known.name then uncertain=true
      else needed=quest.needed[m.values.name]==true end
    end
  end
  local localeMissing=false
  local function word(key)
    local value,verified=ownedLabel(labels,key)
    if not verified then uncertain=true;localeMissing=true end
    return value
  end
  if known(m,'rarity')==0 and not needed then local name=word('Junk');return name,uncertain,localeMissing end
  if filters.EquipmentLocation and not needed then
    if not m.known.equipmentlocation then uncertain=true end
    local equip=label(known(m,'equipmentlocation'));if equip then return equip,uncertain end
  end
  local parts={};local trade=false
  if filters.TradeSkill and not needed then
    if not m.known.class then uncertain=true else trade=m.values.class==7 end
  end
  local typeName
  for _,entry in ipairs({{'Type','type'},{'Subtype','subtype'}}) do
    if filters[entry[1]] and not trade then
      local v=needed and quest.className or known(m,entry[2]);if v==nil then uncertain=true elseif v~='' and v~=typeName then parts[#parts+1]=v end
      if entry[1]=='Type' then typeName=v end
    end
  end
  if trade then
    -- Public native constants map these subclass labels to profession names.
    local professions={[1]='Engineering',[5]='Tailoring',[6]='Leatherworking',[7]='Mining',[9]='Herbalism'}
    local subclass=known(m,'subclass');local v=professions[subclass] and word(professions[subclass]) or known(m,'subtype')
    if v then parts[#parts+1]=v else uncertain=true end
  end
  if filters.Expansion then local v=expansion(known(m,'expansionid'));if v then parts[#parts+1]=v else uncertain=true end end
  local name=#parts>0 and table.concat(parts,' - ') or word(uncertain and 'Unknown' or 'Everything')
  return name,uncertain,localeMissing
end
local function categorize(stack,settings,records,byName,notice,character)
  local cats,filters=settings.categories or {},settings.categoryFilters or {}
  local m=stack.metadata
  local manual=byName[(cats.manualByItemID or {})[stack.itemID]]
  local savedManual=manual and manual.enabled==true and manual.save and not(manual.ignoredItems or {})[stack.itemID]
  local quest=not savedManual and settings.questItems or nil
  if quest and quest.enabled and (quest.coverage~='verified' or (next(quest.needed or {})~=nil and character~=quest.character))then
    notice('quest-category-unavailable','Current-character quest objective metadata is unavailable; category assignment is provisional')
  end
  local name,incomplete,localeMissing=builtin(m,filters,settings.labels,quest,character)
  local function enabledOwner(category)
    local owner=byName[category]
    return owner and owner.enabled==true and owner or nil
  end
  local owner=enabledOwner(name)
  if owner and (owner.ignoredItems or {})[stack.itemID] then
    local verified;name,verified=ownedLabel(settings.labels,'Everything')
    if not verified then incomplete=true;localeMissing=true end
    owner=enabledOwner(name)
  end
  local source='builtin'
  local function eligible(r)return r and r.enabled==true and not (r.ignoredItems or {})[stack.itemID] end
  if eligible(manual) and manual.save then name=manual.name;owner=manual;source='manual';incomplete=false end
  if source~='manual' then
    -- No absence or mixed-index entry proves plugin nonmembership.
    incomplete=true
    m.known.category=nil;m.values.category=nil;m.reasons.category='plugin-origin-unavailable'
    for _,r in ipairs(records) do
      if eligible(r) and r.source=='rule' and type(r.query)=='string' and r.query~='' then
        local evaluator,err
        if r.queryVersion~=nil and r.queryVersion~=2 then err={code='unsupported-rule-version',message='Rule version is outside the compatible normalized-v2 profile contract'}
        else evaluator,err=ns.OfflineSearch.Compile(r.query,settings) end
        local match,reasons
        if evaluator then match,reasons=evaluator:Match(stack) else notice('unsupported-rule',err.message);reasons={err} end
        if match==nil then notice('category-incomplete','An earlier category rule cannot be evaluated') end
        if match==true then name=r.name;owner=r;source='rule';break end
      end
    end
  end
  if owner and (owner.groupBy or 0)>0 then
    local f=({[1]='type',[2]='subtype',[3]='expansionid'})[owner.groupBy]
    local suffix=known(m,f);if f=='expansionid' then suffix=expansion(suffix) end
    if suffix==nil then incomplete=true;notice('category-incomplete','Missing category grouping metadata')
    elseif suffix~='' then name=name..' - '..suffix end
  end
  if source=='builtin' and localeMissing then notice('localization-unavailable','Native locale labels have not been copied; category keys are provisional') end
  if source=='manual' and not incomplete then m.values.category=name;m.known.category=true;m.reasons.category=nil
  elseif source=='manual' then m.known.category=nil;m.values.category=nil;m.reasons.category='unresolved-group-suffix' end
  if incomplete then notice('category-incomplete','Category assignment is provisional') end
  return name,owner,{source=source,categoryKey=name,generation=cats.generation or 0,metadataGeneration=m.generation,
    variantKey=stack.variantKey,scope=source=='manual' and 'item-id' or 'variant',validity=incomplete and 'unknown' or 'verified',reason=incomplete and 'incomplete-category-evidence' or nil}
end
local SLOTS = {
  { "INVTYPE_HEAD" }, { "INVTYPE_NECK" }, { "INVTYPE_SHOULDER" }, { "INVTYPE_BODY" }, { "INVTYPE_CHEST", "INVTYPE_ROBE" },
  { "INVTYPE_WAIST" }, { "INVTYPE_LEGS" }, { "INVTYPE_FEET" }, { "INVTYPE_WRIST" }, { "INVTYPE_HAND" },
  { "INVTYPE_FINGER" }, { "INVTYPE_TRINKET" }, { "INVTYPE_CLOAK" }, { "INVTYPE_2HWEAPON" }, { "INVTYPE_WEAPONMAINHAND" },
  { "INVTYPE_WEAPON" }, { "INVTYPE_WEAPONOFFHAND" }, { "INVTYPE_SHIELD" }, { "INVTYPE_HOLDABLE" }, { "INVTYPE_RANGED" },
  { "INVTYPE_RANGEDRIGHT" }, { "INVTYPE_THROWN" }, { "INVTYPE_RELIC" }, { "INVTYPE_AMMO" }, { "INVTYPE_QUIVER" },
  { "INVTYPE_TABARD" }, { "INVTYPE_PROFESSION_TOOL" }, { "INVTYPE_PROFESSION_GEAR" },
  { "INVTYPE_EQUIPABLESPELL_OFFENSIVE" }, { "INVTYPE_EQUIPABLESPELL_UTILITY" }, { "INVTYPE_EQUIPABLESPELL_DEFENSIVE" },
  { "INVTYPE_EQUIPABLESPELL_WEAPON" }, { "INVTYPE_BAG" },
}

local SLOT_RANK = {}
for rank, locs in ipairs(SLOTS) do
  for _, loc in ipairs(locs) do
    SLOT_RANK[loc] = rank
  end
end

local function itemSorter(items,settings,view,notice)
  local byItem={}
  local bagOrder=(settings.itemOrderByView or {})[view] or {'quality'}
  local function val(item,key)
    local m=item.metadata
    if key=='name' then return known(m,'name')
    elseif key=='quality' then return known(m,'rarity')
    elseif key=='itemLevel' then return known(m,'level')
    elseif key=='upgradeTrack' then return known(m,'upgradeMaxItemLevel')
    elseif key=='equipmentSlot' then local loc=known(m,'equipmentlocation');if loc~=nil then return SLOT_RANK[loc] or #SLOTS+1 end
    elseif key=='itemType' then local cls,sub=known(m,'class'),known(m,'subclass');if cls and sub then return cls*100000+sub end
    elseif key=='expansion' then return known(m,'expansionid')
    elseif key=='count' then return item.count
    elseif key=='sellPriceEach' then return known(m,'price')
    elseif key=='sellPriceStack' then local p=known(m,'price');return p and p*item.count end
  end
  for _,item in ipairs(items) do
    local order=copy(item.owner and item.owner.itemOrder or bagOrder);local named=false
    for _,key in ipairs(order) do if key=='name' then named=true end end
    if not named then order[#order+1]='name' end
    local entry={own=item.owner~=nil and item.owner.itemOrder~=nil,order=order,values={}}
    for i,key in ipairs(order) do local v=val(item,key);entry.values[i]=v;if v==nil then notice('sort-incomplete','Unknown '..key..' sorts after known values') end end
    byItem[item]=entry
  end
  local descending={quality=true,itemLevel=true,upgradeTrack=true,count=true,sellPriceEach=true,sellPriceStack=true}
  return function(a,b)
    if view==4 then
      local x,y=a.locations[1],b.locations[1]
      if a.cacheTabIndex~=b.cacheTabIndex then return a.cacheTabIndex<b.cacheTabIndex end;return x.slotIndex<y.slotIndex
    end
    local x,y=byItem[a],byItem[b]
    if x.own~=y.own then return not x.own end
    if x.own and a.categoryKey~=b.categoryKey then return a.categoryKey<b.categoryKey end
    for i,key in ipairs(x.order) do
      local av,bv=x.values[i],y.values[i]
      if av~=bv then
        if av==nil then return false elseif bv==nil then return true end
        if descending[key] then return av>bv end;return av<bv
      end
    end
    local av,bv=a.metadata.values.stackcount,b.metadata.values.stackcount
    if av~=bv then return av>bv end;return a.rootStackKey<b.rootStackKey
  end
end
local function sectionSorter(settings,view,design)
  local source=(design=='classic' and settings.classic or settings.next) or {}
  local mode=(source.sectionSortByView or {})[view] or 1
  local pinned=settings.customSectionSort or {}
  return function(a,b)
    local x,y=pinned[a.title],pinned[b.title]
    if x~=nil or y~=nil then
      if x==nil then return false elseif y==nil then return true elseif x~=y then return x<y end
    end
    if a.fillWidth~=b.fillWidth then return not a.fillWidth end
    if a.kind~=b.kind and (a.kind=='free' or b.kind=='free') then return b.kind=='free' end
    if mode~=1 and a.cellCount~=b.cellCount then if mode==2 then return a.cellCount>b.cellCount end;return a.cellCount<b.cellCount end
    return a.title<b.title
  end
end
-- Presentation-only caller may sort by geometric entries (including gaps)
-- without changing current inventory/header counts or the model's pure output.
function Offline.SortSections(sections,settings,view,design,geometry)
 local compare=sectionSorter(settings,view,design)
 table.sort(sections,function(a,b)
  if not geometry then return compare(a,b)end
  local x,y={},{};for k,v in pairs(a)do x[k]=v end;for k,v in pairs(b)do y[k]=v end
  x.cellCount=#(a.layoutKeys or a.itemKeys);y.cellCount=#(b.layoutKeys or b.itemKeys)
  return compare(x,y)
 end)
end
local function mergeKey(item,opts,view,notice)
  if view==4 or not opts.mergeStacks then return nil end
  local m=item.metadata
  if not item.variantKnown or not m.known.stacksize or not m.known.isbound or not m.known.binding or not m.known.level then notice('merge-incomplete','Unknown variant, stack size, current level or saved binding prevents merging');return nil end
  if opts.dontMergeTransmog and not m.known.appearanceid then notice('merge-incomplete','Unknown saved appearance prevents merging');return nil end
  return tuple(item.variantKey,item.categoryKey,item.provenance.validity,tostring(m.values.isbound),tostring(m.values.binding),tostring(m.values.level),opts.dontMergeTransmog and tostring(m.values.appearanceid) or '')
end
local function eligible(item,opts)
  local size=known(item.metadata,'stacksize')
  return not (opts.dontMergePartial and size~=item.count) and not (opts.mergeUnstackable==false and size==1)
end
function Offline.Build(snapshot,settings,state)
  snapshot=snapshot or {};settings=settings or {}
  -- Read only the declared scalar state leaves, never copy arbitrary UI objects.
  local input=type(state)=='table' and getmetatable(state)==nil and state or {}
  local function scalar(key,kind)
    local v=rawget(input,key)
    if type(issecretvalue)=='function' and issecretvalue(v) then return end
    if type(v)==kind then return v end
  end
  state={tabKey=scalar('tabKey','string'),groupKey=scalar('groupKey','string'),search=scalar('search','string') or '',view=scalar('view','number'),tabMode=scalar('tabMode','string'),design=scalar('design','string')}
  local category=ns.Model.CategoryName(rawget(input,'category'));if category then state.category={kind='category',name=category} end
  local d={status=snapshot.status or 'missing',tabs={},groups={},sections={},items={},notices={},unknownItems={},matchedItems={},emptySlots={},
    stale=snapshot.stale==true,snapshotKey=snapshot.snapshotKey,selection={view=(state.view or settings.view)==4 and 4 or 2,design=state.design=='classic' and 'classic' or 'next',tabMode=state.tabMode=='cache-tabs' and 'cache-tabs' or 'groups'}}
  local notices={}
  local function notice(code,message)
    if not notices[code] then d.notices[#d.notices+1]={code=code,severity='warning',message=message,fields={}};notices[code]=true end
  end
  notice('plugin-origin-unavailable','Native mixed plugin membership has no verified explicit origin')
  if (settings.categoryFilters or {}).RecentItems then notice('recent-unavailable','Saved bank data has no recent timer evidence') end
  if (settings.categoryFilters or {}).GearSet then notice('gear-set-unavailable','Saved bank data has no equipment set evidence') end
  d.categoryCoverage={pluginByItemID={},pluginCoverage='unavailable-origin',callbackCoverage='unavailable'}
  local records,byName={},{}
  for _,r in pairs((settings.categories or {}).records or {}) do local v=copy(r);records[#records+1]=v;byName[v.name]=v;byName[v.key]=v end
  table.sort(records,recordOrder)
  local counts={snapshotUnits=0,snapshotPhysicalStacks=0,selectedUnits=0,selectedPhysicalStacks=0,visibleUnits=0,visiblePhysicalStacks=0,visibleVirtualStacks=0,unknownUnits=0,unknownPhysicalStacks=0,complete=snapshot.complete==true}
  d.counts=counts
  local tabMap,groupMap,defaultGroup={},{},nil
  for _,tab in ipairs(snapshot.tabs or {}) do
    local t={key=tab.key,label=tab.name,icon=tab.icon,cacheTabIndex=tab.cacheTabIndex,nativeContainerID=tab.nativeContainerID,nativeTabID=tab.nativeTabID,
      status=tab.status,units=0,physicalStacks=0,capacity=tab.capacity,selected=false}
    d.tabs[#d.tabs+1]=t;tabMap[t.key]=t
  end
  local tabs=settings.tabs or {}
  if tabs.groupsEnabled~=false then for _,group in ipairs(tabs.groups or {}) do
    local g={key=group.key,label=group.name,id=group.id,order=group.order or 0,isDefault=group.isDefault,units=0,physicalStacks=0,empty=true,selected=false}
    d.groups[#d.groups+1]=g;groupMap[g.key]=g;if g.isDefault then defaultGroup=g.key end
  end end
  local bankOrder,groupOrder={},{}
  for i,id in ipairs(tabs.bankTabOrder or {}) do bankOrder[id]=i end
  for i,id in ipairs(tabs.groupOrder or {}) do groupOrder[id]=i end
  table.sort(d.tabs,function(a,b)
    local x,y=bankOrder[a.nativeTabID] or math.huge,bankOrder[b.nativeTabID] or math.huge
    if x~=y then return x<y end;return a.cacheTabIndex<b.cacheTabIndex
  end)
  for _,g in ipairs(d.groups) do g.order=groupOrder[g.id] or (#(tabs.groupOrder or {})+g.order) end
  if state.tabKey and tabMap[state.tabKey] then d.selection.tabKey=state.tabKey;tabMap[state.tabKey].selected=true
  elseif state.tabKey then notice('selection-invalidated','Removed cache tab selection reset') end
  if state.groupKey and groupMap[state.groupKey] then d.selection.groupKey=state.groupKey;groupMap[state.groupKey].selected=true
  elseif state.groupKey then notice('selection-invalidated','Removed group selection reset') end
  -- Native CountItemTotals (items.lua:1593-1614) runs on the whole kind,
  -- before category/group/tab selection; distinct variants share an item-ID total.
  local bankTotals={}
  local totalKnown=snapshot.complete==true and not snapshot.partial
  if totalKnown then
    for _,stack in ipairs(snapshot.stacks or {}) do bankTotals[stack.itemID]=(bankTotals[stack.itemID] or 0)+stack.count end
  end
  local selected,allCategories,validity={},{},{}
  d.selectionEvidence={categoriesComplete=true}
  for _,original in ipairs(snapshot.stacks or {}) do
    local stack=copy(original)
    stack.metadata.values.total=bankTotals[stack.itemID]
    stack.metadata.known.total=totalKnown and true or nil
    stack.metadata.reasons.total=not totalKnown and 'incomplete-bank-quantity' or nil
    local name,owner,provenance=categorize(stack,settings,records,byName,notice,snapshot.character);provenance.snapshotKey=snapshot.snapshotKey
    local gkey=(tabs.categoryToGroup or {})[name] or (owner and (tabs.categoryToGroup or {})[owner.name]) or defaultGroup
    if not groupMap[gkey] then gkey=defaultGroup end
    allCategories[name]=true;validity[stack.key]=provenance.validity
    if provenance.validity~='verified' then d.selectionEvidence.categoriesComplete=false end
    counts.snapshotUnits=counts.snapshotUnits+stack.count;counts.snapshotPhysicalStacks=counts.snapshotPhysicalStacks+1
    local tab=tabMap[stack.tabKey];if tab then tab.units=tab.units+stack.count;tab.physicalStacks=tab.physicalStacks+1 end
    local hidden=owner and owner.shown==false
    if (not d.selection.tabKey or stack.tabKey==d.selection.tabKey) and hidden and provenance.validity~='verified' then
      counts.complete=false;notice('selection-incomplete','Hiding provisional categories may affect visible membership')
    end
    local group=groupMap[gkey];if group and not hidden then group.units=group.units+stack.count;group.physicalStacks=group.physicalStacks+1;group.empty=false end
    if (not d.selection.tabKey or stack.tabKey==d.selection.tabKey) and (not d.selection.groupKey or gkey==d.selection.groupKey) then
      selected[#selected+1]={stack=stack,name=name,owner=owner,provenance=provenance,groupKey=gkey,hidden=hidden}
      counts.selectedUnits=counts.selectedUnits+stack.count;counts.selectedPhysicalStacks=counts.selectedPhysicalStacks+1
    end
  end
  local category=ns.Model.CategoryName(state.category)
  if category and allCategories[category] then d.selection.category={kind='category',name=category}
  elseif category then notice('selection-invalidated','Removed category selection reset');category=nil end
  -- A provisional classification can affect membership even for excluded
  -- candidates; zero drawn cells then is not a proven empty selected universe.
  if d.selection.groupKey or category then
    for _,original in ipairs(snapshot.stacks or {}) do
      if not d.selection.tabKey or original.tabKey==d.selection.tabKey then
        if validity[original.key]~='verified' then counts.complete=false;notice('selection-incomplete','Provisional categories may affect selected membership');break end
      end
    end
  end
  local icons={};for _,row in ipairs(snapshot.items or {}) do icons[row.key]=row.icon end
  local physical={}
  for _,entry in ipairs(selected) do
    local stack,m=entry.stack,entry.stack.metadata
    if not entry.hidden and (not category or category==entry.name) then
      local item={key=stack.key,variantKey=stack.variantKey,variantKnown=stack.variantKnown,itemID=stack.itemID,link=stack.link,name=known(m,'name') or ('Item #'..stack.itemID),
        icon=icons[stack.variantKey] or 'Interface\\Icons\\INV_Misc_QuestionMark',quality=known(m,'rarity'),count=stack.count,physicalStackCount=1,members={stack.key},rootStackKey=stack.key,
        categoryKey=entry.name,sectionKey=d.selection.view==4 and stack.tabKey or entry.name,cacheTabIndex=stack.cacheTabIndex,metadata=m,provenance=entry.provenance,groupKey=entry.groupKey,
        locations={{tabKey=stack.tabKey,slotIndex=stack.slotIndex,count=stack.count}},owner=entry.owner}
      physical[#physical+1]=item;counts.visibleUnits=counts.visibleUnits+item.count;counts.visiblePhysicalStacks=counts.visiblePhysicalStacks+1
    end
  end
  local opts=settings.stacking or {};local buckets={}
  for _,item in ipairs(physical) do
    local key=mergeKey(item,opts,d.selection.view,notice) or tuple('physical',item.key)
    local bucket=buckets[key];if not bucket then bucket={};buckets[key]=bucket end;bucket[#bucket+1]=item
  end
  -- Select the physical root first; eligibility is tested only afterwards.
  for _,bucket in pairs(buckets) do
    table.sort(bucket,function(a,b)if a.count~=b.count then return a.count>b.count end;return a.key>b.key end)
    local root=bucket[1];local rootEligible=eligible(root,opts)
    for i,item in ipairs(bucket) do
      if i==1 or not eligible(item,opts) or not rootEligible then d.items[#d.items+1]=item
      else
        root.count=root.count+item.count;root.physicalStackCount=root.physicalStackCount+1
        root.members[#root.members+1]=item.key;root.locations[#root.locations+1]=item.locations[1]
      end
    end
  end
  table.sort(d.items,itemSorter(d.items,settings,d.selection.view,notice))
  local sectionMap={}
  for _,item in ipairs(d.items) do
    local name=item.sectionKey;local sec=sectionMap[name]
    if not sec then
      local tab=d.selection.view==4 and tabMap[name]
      sec={key=name,title=tab and tab.label or name,categoryKey=not tab and name or nil,groupKey=item.groupKey,kind=tab and 'cache-tab' or 'category',itemKeys={},cellCount=0,units=0,validity=item.provenance.validity,color=item.owner and copy(item.owner.color),fillWidth=false}
      sectionMap[name]=sec;d.sections[#d.sections+1]=sec
    end
    if item.provenance.validity~='verified' then sec.validity='unknown' end
    sec.itemKeys[#sec.itemKeys+1]=item.key;sec.cellCount=sec.cellCount+1;sec.units=sec.units+item.count;item.owner=nil
  end
  counts.knownEmptySlots=0
  local capacity,capacityKnown=0,d.selection.groupKey==nil and #(snapshot.tabs or {})>0
  for _,tab in ipairs(snapshot.tabs or {}) do
    if not d.selection.tabKey or d.selection.tabKey==tab.key then
      if tab.capacityKnown and tab.capacity then capacity=capacity+tab.capacity else capacityKnown=false end
    end
  end
  if capacityKnown then counts.capacity=capacity end
  for _,empty in ipairs(snapshot.emptySlots or {}) do
    if (not d.selection.tabKey or d.selection.tabKey==empty.tabKey) and not d.selection.groupKey and not category then
      if empty.knowledge=='verified-empty' then counts.knownEmptySlots=counts.knownEmptySlots+1 else notice('occupancy-incomplete','Cached empty placeholders do not prove free space') end
      if d.selection.view==4 then
        local e=copy(empty);e.sectionKey=empty.tabKey;d.emptySlots[#d.emptySlots+1]=e
        local sec=sectionMap[e.sectionKey]
        if not sec then local tab=tabMap[e.sectionKey];sec={key=e.sectionKey,title=tab and tab.label or 'Unknown',kind='cache-tab',itemKeys={},cellCount=0,units=0,validity='unknown',fillWidth=false};sectionMap[e.sectionKey]=sec;d.sections[#d.sections+1]=sec end
        sec.itemKeys[#sec.itemKeys+1]=e.key;sec.cellCount=sec.cellCount+1
      end
    end
  end
  if d.selection.view==4 then
    local positions={};for _,item in ipairs(d.items) do positions[item.key]=item.locations[1].slotIndex end
    for _,e in ipairs(d.emptySlots) do positions[e.key]=e.slotIndex end
    for _,sec in ipairs(d.sections) do table.sort(sec.itemKeys,function(a,b)return positions[a]<positions[b] end) end
  end
  counts.drawnCells=#d.items+#d.emptySlots
  counts.visibleVirtualStacks=#d.items
  if d.selection.view==4 then table.sort(d.sections,function(a,b)return tabMap[a.key].cacheTabIndex<tabMap[b.key].cacheTabIndex end)
  else table.sort(d.sections,sectionSorter(settings,d.selection.view,d.selection.design)) end
  table.sort(d.groups,function(a,b)if a.order~=b.order then return a.order<b.order end;return a.key<b.key end)
  if tabs.hideEmptyGroups then local shown={};for _,g in ipairs(d.groups) do if not g.empty or g.isDefault or g.selected then shown[#shown+1]=g end end;d.groups=shown end
  -- Search decorates the already formed root cells (frozen frames/item.lua,
  -- frames/bag.lua and next/panel.lua FrameSearch); it never changes layout.
  local evaluator,err=ns.OfflineSearch.Compile(state.search or '',settings)
  d.queryError=err
  counts.matchedRootUnits=0;counts.matchedVirtualStacks=0;counts.unknownRootUnits=0;counts.unknownVirtualStacks=0
  for _,item in ipairs(d.items) do
    local result,reasons
    if evaluator then result,reasons=evaluator:Match(item) else reasons={copy(err)} end
    item.searchState=result==true and 'match' or (result==false and 'no-match' or 'unknown')
    item.searchKnown=result~=nil;item.searchReasons=reasons or {}
    if result==true then
      counts.matchedVirtualStacks=counts.matchedVirtualStacks+1;counts.matchedRootUnits=counts.matchedRootUnits+item.metadata.values.stackcount
      d.matchedItems[#d.matchedItems+1]=copy(item)
    elseif result==nil then
      counts.unknownVirtualStacks=counts.unknownVirtualStacks+1;counts.unknownRootUnits=counts.unknownRootUnits+item.metadata.values.stackcount
      d.unknownItems[#d.unknownItems+1]={stackKey=item.rootStackKey,reasons=copy(item.searchReasons),provisionalCategoryKey=item.categoryKey}
    end
  end
  -- Deprecated draft names remain explicit root-query quantities, not drawn totals.
  counts.unknownUnits=counts.unknownRootUnits;counts.unknownPhysicalStacks=counts.unknownVirtualStacks
  if err then notice('query-error',err.message)
  elseif counts.unknownVirtualStacks>0 then notice('search-incomplete','Some displayed roots lack search metadata') end
  if d.status=='ready' then
    if snapshot.partial or not counts.complete then d.status='partial'
    elseif counts.selectedPhysicalStacks==0 then d.status='empty'
    elseif not err and counts.matchedVirtualStacks==0 and counts.unknownVirtualStacks==0 and #d.items>0 then d.status='no-matches' end
  end
  return d
end
