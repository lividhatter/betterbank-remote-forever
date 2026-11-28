local _, ns = ...
-- Read-only compatibility adapter for the inspected BetterBags 0.9.5 contracts.
local Bridge={};ns.Bridge=Bridge
local function plain(v)return not(type(issecretvalue)=='function'and issecretvalue(v))end
local function tab(v)return plain(v)and type(v)=='table'end
local function text(v)return plain(v)and type(v)=='string'and v~=''end
local function num(v)return plain(v)and type(v)=='number'and v==v and v>0 and v<math.huge end
local function call(o,m,...)
  if tab(o)and type(o[m])=='function'then local ok,v=pcall(o[m],o,...);if ok and plain(v)then return v end end
end
local function mod(a,m)return call(a,'GetModule',m,true)end
function Bridge.Get()
  if type(LibStub)~='function'and type(LibStub)~='table'then return end
  local ok,ace=pcall(LibStub,'AceAddon-3.0',true);if not ok then return end
  local addon=call(ace,'GetAddon','BetterBags',true)
  if not addon or call(addon,'IsEnabled')==false then return end
  return addon
end
function Bridge.Metrics(content)
  local fallback={icon=56,cell=62,gap=10,pitch=72,source='standalone'}
  local a=Bridge.Get();if not a then return fallback end
  local db=mod(a,'Database');local design=call(mod(a,'BagSystem'),'ActiveDesign')
  if not db or (design~='classic'and design~='next')then return fallback end
  local own=call(content,'GetEffectiveScale');local parent=call(UIParent,'GetEffectiveScale')
  if not num(own)or not num(parent)then return fallback end
  local bank=call(a,'GetBagFromKind',1)
  local scale=call(tab(bank)and bank.frame,'GetEffectiveScale')
  local icon,gap=37,4
  if not num(scale)then
    if design=='classic'then
      local size=call(db,'GetBagSizeInfo',1,call(db,'GetBagView',1));local percent=tab(size)and size.scale
      if not num(percent)then return fallback end;scale=parent*percent/100
    else
      local size=call(db,'GetNextSize');if size~='full'and size~='small'then return fallback end
      local percent=size=='small'and call(db,'GetNextBagScale',1)or 100
      if not num(percent)then return fallback end;scale=parent*percent/100
    end
  end
  if design=='next'then
    local style=mod(a,'NextStyle');local percent=call(db,'GetNextIconScale',1)
    if not num(percent)then return fallback end
    icon=call(style,'IconAt',percent);gap=style and style.GAP
    if not num(icon)or not plain(gap)or type(gap)~='number'or gap<0 or gap>=math.huge then return fallback end
    if not PixelUtil or type(PixelUtil.GetPixelToUIUnitFactor)~='function'then return fallback end
    local ok,factor=pcall(PixelUtil.GetPixelToUIUnitFactor)
    if not ok or not num(factor)then return fallback end
    local unit=factor/scale
    icon=math.max(1,math.floor(icon/unit+.5))*unit
    gap=gap==0 and 0 or math.max(1,math.floor(gap/unit+.5))*unit
  end
  icon,gap=icon*scale/own,gap*scale/own
  return {icon=icon,cell=icon,gap=gap,pitch=icon+gap,source=design}
end
function Bridge.Generation()return call(mod(Bridge.Get(),'Categories'),'GetGeneration')end
local function eligible(f,id)
  return tab(f)and text(f.name)and tab(f.enabled)and f.enabled[1]==true
    and not(tab(f.ignoredItems)and f.ignoredItems[id])
end
local function candidate(f)
  local group=plain(f.groupBy)and f.groupBy
  return {name=f.name,priority=plain(f.priority)and type(f.priority)=='number'and f.priority==f.priority and math.abs(f.priority)<math.huge and f.priority or 10,groupBy=plain(group)and group or 0}
end
local function before(a,b)
  if a.priority~=b.priority then return a.priority<b.priority end
  if a.name:lower()~=b.name:lower()then return a.name:lower()<b.name:lower()end
  return a.name<b.name
end
local function ownedData(row)
  local info={itemID=row.itemID}
  for _,k in ipairs({'itemEquipLoc','itemType','itemSubType','classID','subclassID','expacID'})do
    local v=tab(row.itemInfo)and row.itemInfo[k]
    if plain(v)and(type(v)=='string'or type(v)=='number')then info[k]=v end
  end
  return {kind=1,itemInfo=info,containerInfo={quality=row.quality},isItemEmpty=false}
end
function Bridge.Enrich(snapshot)
  local addon=Bridge.Get();local db=mod(addon,'Database');local cats=mod(addon,'Categories');local items=mod(addon,'Items')
  if not db or not cats or not items or type(items.BuiltInCategory)~='function'then return snapshot end
  local out={};for k,v in pairs(snapshot)do out[k]=v end;out.items={}
  out.categoryNotice='BetterBags categories: read-only subset (rules/recent/uncached plugins not evaluated)'
  out.categoryGeneration=call(cats,'GetGeneration')
  for _,row in ipairs(snapshot.items or {})do
    local data=ownedData(row);local id=row.itemID
    local manual=call(db,'GetItemCategoryByItemID',id);local best
    if eligible(manual,id)then best=candidate(manual)end
    if not best then
      local cached=tab(cats.ephemeralCategoryByItemID)and cats.ephemeralCategoryByItemID[id]
      if eligible(cached,id)and cached.gearSet==nil then best=candidate(cached)end
      -- Lists already resolved by BetterBags only. Never execute categoryFunctions.
      for _,f in pairs(tab(cats.ephemeralCategories)and cats.ephemeralCategories or {})do
        if eligible(f,id)and f.gearSet==nil and tab(f.itemList)and f.itemList[id]then
          local c=candidate(f);if not best or before(c,best)then best=c end
        end
      end
    end
    local name
    if best then
      name=best.name
      local suffix=call(items,'GetGroupBySuffix',data,best.groupBy)
      if text(suffix)then name=name..' - '..suffix end
    else name=call(items,'BuiltInCategory',data)end
    local copy={};for k,v in pairs(row)do copy[k]=v end
    copy.category=text(name)and name or row.category
    out.items[#out.items+1]=copy
  end
  return out
end
