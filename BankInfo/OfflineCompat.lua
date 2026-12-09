local _, ns = ...
-- Read-only, source-bound BetterBags 0.9.5 / 0.9.7 adapter. No native lifecycle/getter
-- except AceAddon discovery, Database:GetData and current-character identity.
-- Native inventory/index/category/quest lifecycles stay untouched.
-- Layout/font arithmetic adapted from BetterBags; original license follows.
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
-- No native Font objects are constructed, registered or modified here.
local Compat={};ns.OfflineCompat=Compat
local SOURCE='BetterBags-0.9.5-installed-contract-v1'
local revision={schema=1,source=SOURCE,config=0,category=0,theme=0,metadata=0,layout=0,widths=0}
local faults=setmetatable({}, {__mode='k'})
local function fail(code,path)
 local reason={code=code,message='BetterBags offline contract unavailable',paths={path}}
 faults[reason]=true;error(reason,0)
end
local function public(v,path)
 if type(issecretvalue)=='function' and issecretvalue(v) then fail('invalid-settings',path) end
 return v
end
local function kind(v,path)return type(public(v,path))end
local function get(t,k,path)
 if kind(t,path)~='table' then fail('invalid-settings',path) end
 return public(rawget(t,k),path)
end
local function number(v,path,lo,hi,integer)
 if kind(v,path)~='number' or v~=v or v==math.huge or v==-math.huge or (lo and v<lo) or (hi and v>hi) or (integer and v%1~=0) then fail('invalid-settings',path) end
 return v
end
local function stringValue(v,path)
 if kind(v,path)~='string' or v=='' then fail('invalid-settings',path) end;return v
end
local function boolean(v,path)if kind(v,path)~='boolean' then fail('invalid-settings',path) end;return v end
local function enum(v,path,values)
 public(v,path);for _,x in ipairs(values) do if v==x then return v end end;fail('invalid-settings',path)
end
local function plain(t,path)
 if kind(t,path)~='table' or getmetatable(t)~=nil then fail('unsupported-style',path) end;return t
end
-- Closed data encoding; object tables, cycles, secrets and executable leaves fail.
local function data(value,path,maxNodes,maxDepth)
 local seen,nodes={},0
 maxNodes,maxDepth=maxNodes or 10000,maxDepth or 32
 local function copy(v,depth,parentName,name)
  local t=kind(v,path);nodes=nodes+1
  if nodes>maxNodes or depth>maxDepth then fail('unsupported-style',path) end
  if t=='number' then return number(v,path) end
  if t=='string' or t=='boolean' then return v end
  if t~='table' then fail('unsupported-style',path) end
  plain(v,path);if seen[v] then fail('unsupported-style',path) end;seen[v]=true
  local out={};for k in next,v do
   -- Item quality 0 (Poor) is an actual source key in the current ElvUI
   -- ItemButton recipe. Zero is not admitted for arrays or other domains.
   local zeroQuality=name=='QualityColors' and (parentName=='ItemButton' or parentName=='itemButton')
   local kt=kind(k,path);if kt~='string' and not(kt=='number' and (k>=1 or (k==0 and zeroQuality)) and k%1==0) then fail('unsupported-style',path) end
   out[k]=copy(get(v,k,path),depth+1,name,k)
  end
  seen[v]=nil;return out
 end
 return copy(value,0,nil,path:match('[^.]+$'))
end
local function rgba(v,path,named)
 local out={}
 for i,k in ipairs(named or {1,2,3,4}) do
  local x=get(v,k,path);if x==nil and i==4 then x=1 end
  out[i]=number(x,path,0,1)
 end;return out
end
local function library(name)
 local l=public(LibStub,'LibStub');local t=type(l)
 if t~='function' and t~='table' then return end
 local ok,v=pcall(l,name,true);if ok then return public(v,'libraries') end
end
local function discovery(observeDisabled)
 local ace=library('AceAddon-3.0');if kind(ace,'AceAddon')~='table' then fail('missing-addon','BetterBags') end
 local fn=get(ace,'GetAddon','AceAddon.GetAddon');if kind(fn,'AceAddon.GetAddon')~='function' then fail('missing-addon','BetterBags') end
 local a=public(fn(ace,'BetterBags',true),'BetterBags')
 if kind(a,'BetterBags')~='table' then fail('missing-addon','BetterBags') end
 if get(a,'enabledState','BetterBags.enabledState')~=true and not observeDisabled then fail('not-initialized','BetterBags.enabledState') end
 local modules=get(a,'modules','BetterBags.modules')
 if kind(modules,'BetterBags.modules')~='table' then fail('not-initialized','BetterBags.modules') end
 return a,modules
end
-- Runtime metadata is a passive public read. Semantic schema checks below are
-- closed to these audited source releases; VERSION=2 alone is not a parser ABI.
local function sourceVersion()
 local api=public(rawget(_G,'C_AddOns'),'C_AddOns')
 local fn=kind(api,'C_AddOns')=='table' and get(api,'GetAddOnMetadata','C_AddOns.GetAddOnMetadata')
 if type(fn)~='function' then fail('not-initialized','BetterBags.version')end
 local v=public(fn('BetterBags','Version'),'BetterBags.version')
 if v=='v0.9.5' or v=='0.9.5' then return '0.9.5' end
 if v=='v0.9.7' or v=='0.9.7' then return '0.9.7' end
 fail('unsupported-contract','BetterBags.version')
end
local function settings(profile,defaults,const,version)
 local function rawpath(t,path)
  for _,k in ipairs(path) do
   if t==nil then return nil end
   t=get(t,k,'profile.'..tostring(path[1]))
  end;return t
 end
 local function leaf(path,validate)
  local v=rawpath(profile,path);if v==nil then v=rawpath(defaults,path) end
  return validate(v,'profile.'..tostring(path[1]))
 end
 local function num(lo,hi,int)return function(v,p)return number(v,p,lo,hi,int)end end
 local function choice(values)return function(v,p)return enum(v,p,values)end end
 local function record(keys,path,validate)
  local out={};for _,k in ipairs(keys) do
   local p={unpack(path)};p[#p+1]=k;out[k]=leaf(p,validate)
  end;return out
 end
 local s={bankKind=1,view=leaf({'views',1},choice({2,4})),previousView=leaf({'previousViews',1},choice({2,4})),shared={},classic={byView={},sectionSortByView={}},next={},presentation={},stacking={},categoryFilters={},itemOrderByView={}}
 s.shared=record({'enableBankBag','inBagSearch','nextEnabled','enableBagFading','animateItemMovement','clampBagsToScreen'},{},boolean)
 for _,k in ipairs({'theme','nextTheme'}) do s.shared[k]=leaf({k},stringValue) end
 for _,view in ipairs({2,4}) do
  local p={'size',view,1};local r={}
  for _,k in ipairs({'columnCount','itemsPerRow','width','height'}) do r[k]=leaf({'size',view,1,k},num(1,nil,true)) end
  r.scale=leaf({'size',view,1,'scale'},num(50,150));r.opacity=leaf({'size',view,1,'opacity'},num(0,100))
  r.sizeMode=leaf({'size',view,1,'sizeMode'},choice({'content','window'}));r.snapToContent=leaf({'size',view,1,'snapToContent'},boolean)
  s.classic.byView[view]=r
  s.classic.sectionSortByView[view]=leaf({'sectionSort',1,view},num(1,3,true))
 end
 local nx=s.next;nx.size=leaf({'nextSize'},choice({'small','full'}))
 for _,k in ipairs({'iconScale','bagScale'}) do nx[k]=leaf({'nextSizeOptions',1,k},num(50,150)) end
 for _,k in ipairs({'fitNamesWhileOpen','autosize'}) do nx[k]=leaf({'nextSizeOptions',1,k},boolean) end
 nx.sectionColumns=leaf({'nextSectionColumns',1},num(1,4,true));nx.sectionFill=leaf({'nextSectionFill',1},choice({'across','down'}));nx.sectionWideRows=leaf({'nextSectionWideRows',1},num(2,nil,true))
 for _,k in ipairs({'Span','Compact','Gap'}) do nx['section'..k]=leaf({'nextSection'..k,1},boolean) end
 nx.sectionSortByView={};for _,v in ipairs({2,4}) do nx.sectionSortByView[v]=leaf({'nextSectionSort',1,v},num(1,3,true)) end
 nx.glassTint=leaf({'nextGlassTint'},num(0,100))
 if version=='0.9.7' then s.questItemsInQuestSection=leaf({'questItemsInQuestSection'},boolean)end
 local effects={'sparkles','titleCloud','ornaments','glitch','rain','shatter','snow','smoke','bats','beam','paper','stopMotion','glassRain','lightning','sheen'}
 if version=='0.9.5' then for _,k in ipairs({'shimmer','ribbon','braid'})do effects[#effects+1]=k end end
 nx.animation=record(effects,{'nextAnimation'},boolean)
 if version=='0.9.7' then
  -- 0.9.7 defaults and DB:Migrate remove these domains. Ignore stale saved
  -- leaves exactly as the source does; never default a still-live switch.
  for _,k in ipairs({'shimmer','ribbon','braid'})do
   if rawpath(defaults,{'nextAnimation',k})~=nil then fail('unsupported-contract','defaults.nextAnimation')end
   nx.animation[k]=false
  end
 end
 local p=s.presentation
 for _,k in ipairs({'showFullSectionNames','showAllFreeSpace','preserveItemGaps'}) do p[k]=leaf({k,1},boolean) end
 p.glowIntensity=leaf({'glowIntensity',1},num(0,100));p.newItems=record(version=='0.9.7' and {'markRecentItems'} or {'markRecentItems','showNewItemFlash'},{'newItems',1},boolean)
 if version=='0.9.7' then
  if rawpath(defaults,{'newItems',1,'showNewItemFlash'})~=nil then fail('unsupported-contract','defaults.newItems')end
  p.newItems.showNewItemFlash=false
 end
 p.newItemTime=leaf({'newItemTime'},num(0));p.itemLevel=record({'enabled','color','keystone'},{'itemLevel',1},boolean)
 p.itemLevelColors={};for _,k in ipairs({'low','mid','high','max'}) do
  local c={};for i,name in ipairs({'red','green','blue','alpha'}) do c[i]=leaf({'itemLevelColor','colors',k,name},num(0,1)) end;p.itemLevelColors[k]=c
 end
 s.stacking=record({'mergeStacks','mergeUnstackable','unmergeAtShop','dontMergePartial','dontMergeTransmog'},{'stacking',1},boolean)
 s.categoryFilters=record({'Type','Subtype','Expansion','TradeSkill','RecentItems','GearSet','EquipmentLocation'},{'categoryFilters',1},boolean)
 local orders={quality=true,name=true,itemLevel=true,upgradeTrack=true,equipmentSlot=true,itemType=true,expansion=true,count=true,sellPriceStack=true,sellPriceEach=true}
 local function order(v,path)
  local out,seen={},{};if kind(v,path)~='table' then fail('invalid-settings',path) end
  local count=0;for k in next,v do number(k,path,1,3,true);count=count+1 end
  if count==0 then fail('invalid-settings',path) end
  for i=1,count do local key=stringValue(get(v,i,path),path);if not orders[key] or seen[key] then fail('invalid-settings',path) end;seen[key]=true;out[i]=key end
  return out
 end
 for _,view in ipairs({2,4}) do local o=rawpath(profile,{'itemOrder',1,view});if o==nil then o=get(const,'DEFAULT_ITEM_ORDER','Constants.DEFAULT_ITEM_ORDER') end;s.itemOrderByView[view]=order(o,'profile.itemOrder') end
 s.customSectionSort={};local pins=rawpath(profile,{'customSectionSort',1}) or rawpath(defaults,{'customSectionSort',1})
 for k in next,pins do stringValue(k,'profile.customSectionSort');s.customSectionSort[k]=number(get(pins,k,'profile.customSectionSort'),'profile.customSectionSort') end
 s.tabs={showBankTabs=leaf({'showBankTabs'},boolean),groupsEnabled=leaf({'groupsEnabled',1},boolean),hideEmptyGroups=leaf({'hideEmptyGroups',1},boolean),groups={},categoryToGroup={},groupOrder={},bankTabOrder={}}
 s.categories={records={},manualByItemID={},pluginByItemID={},callbackCoverage='unavailable',pluginCoverage='unavailable-origin',generation=0}
 local function optional(v,default,validator,path)if v==nil then return default end;return validator(v,path) end
 local function itemSet(v,path)
  local out={};if v==nil then return out end
  if kind(v,path)~='table' then fail('invalid-settings',path) end
  for id in next,v do number(id,path,1,nil,true);if boolean(get(v,id,path),path) then out[id]=true end end;return out
 end
 local categories=rawpath(profile,{'customCategoryFilters'}) or rawpath(defaults,{'customCategoryFilters'})
 if kind(categories,'profile.customCategoryFilters')~='table' then fail('invalid-settings','profile.customCategoryFilters') end
 local names={};for name in next,categories do names[#names+1]=stringValue(name,'profile.customCategoryFilters') end;table.sort(names)
 for _,name in ipairs(names) do
  local path='profile.customCategoryFilters';local original=get(categories,name,path);local owner=original
  if get(original,'isGroupBySubcategory',path)==true then
   local parent=stringValue(get(original,'groupByParent',path),path);owner=get(categories,parent,path)
   if owner==nil or get(owner,'isGroupBySubcategory',path)==true then fail('invalid-settings',path) end
  end
  local enabled=get(owner,'enabled',path);enabled=enabled and optional(get(enabled,1,path),false,boolean,path) or false
  local hidden=get(owner,'hidden',path);hidden=hidden and optional(get(hidden,1,path),false,boolean,path) or false
  local search=get(original,'searchCategory',path);local query=search and stringValue(get(search,'query',path),path)
  local groupBy=get(owner,'groupBy',path);if groupBy==nil then local rule=get(owner,'searchCategory',path);if rule~=nil then groupBy=get(rule,'groupBy',path) end end
  local blizzard=optional(get(original,'blizzard',path),false,boolean,path)
  local gear=get(original,'gearSet',path);if gear~=nil then number(gear,path,0,nil,true) end
  local r={key=name,name=name,source=gear~=nil and 'gear-set' or blizzard and 'builtin' or query and 'rule' or 'manual',priority=optional(get(original,'priority',path),10,number,path),enabled=enabled,shown=not(enabled and hidden),save=optional(get(original,'save',path),false,boolean,path),itemList=gear~=nil and {} or itemSet(get(original,'itemList',path),path),ignoredItems=itemSet(get(owner,'ignoredItems',path),path),query=query,queryVersion=query and 2 or nil,groupBy=optional(groupBy,0,function(v,p)return number(v,p,0,3,true)end,path),skipRecent=optional(get(owner,'skipRecent',path),false,boolean,path),validity=gear~=nil and 'unknown' or 'verified'}
  local color=get(owner,'color',path);if color~=nil then r.color=rgba(color,path) end
  local ownOrder=get(owner,'itemOrder',path);if ownOrder~=nil then r.itemOrder=order(ownOrder,path) end
  s.categories.records[#s.categories.records+1]=r
 end
 local index=rawpath(profile,{'customCategoryIndex'}) or rawpath(defaults,{'customCategoryIndex'})
 if kind(index,'profile.customCategoryIndex')~='table' then fail('invalid-settings','profile.customCategoryIndex') end
 for id in next,index do
  number(id,'profile.customCategoryIndex',1,nil,true);local name=stringValue(get(index,id,'profile.customCategoryIndex'),'profile.customCategoryIndex')
  if get(categories,name,'profile.customCategoryIndex')==nil then fail('invalid-settings','profile.customCategoryIndex') end
  s.categories.manualByItemID[id]=name
 end
 local bankType=get(public(Enum,'Enum'),'BankType','Enum.BankType');local character=bankType and get(bankType,'Character','Enum.BankType.Character') or 0
 number(character,'Enum.BankType.Character',0,nil,true)
 local groups=rawpath(profile,{'groups',1}) or rawpath(defaults,{'groups',1});local ids={}
 if kind(groups,'profile.groups')~='table' then fail('invalid-settings','profile.groups') end
 for id in next,groups do
  number(id,'profile.groups',1,nil,true);local group=get(groups,id,'profile.groups')
  local kindValue=get(group,'kind','profile.groups');local bt=get(group,'bankType','profile.groups')
  if kindValue==1 and (bt==nil or bt==character) then
   if get(group,'id','profile.groups')~=id then fail('invalid-settings','profile.groups') end
   local r={key='group:'..id,id=id,name=stringValue(get(group,'name','profile.groups'),'profile.groups'),order=number(get(group,'order','profile.groups'),'profile.groups'),isDefault=optional(get(group,'isDefault','profile.groups'),false,boolean,'profile.groups')}
   s.tabs.groups[#s.tabs.groups+1]=r;ids[id]=r.key
  end
 end
 table.sort(s.tabs.groups,function(a,b)if a.order~=b.order then return a.order<b.order end;return a.id<b.id end)
 local mapping=rawpath(profile,{'categoryToGroup',1,character}) or rawpath(defaults,{'categoryToGroup',1,character})
 if mapping~=nil then
  if kind(mapping,'profile.categoryToGroup')~='table' then fail('invalid-settings','profile.categoryToGroup') end
  for name in next,mapping do stringValue(name,'profile.categoryToGroup');local id=number(get(mapping,name,'profile.categoryToGroup'),'profile.categoryToGroup',1,nil,true);if not ids[id] then fail('invalid-settings','profile.categoryToGroup') end;s.tabs.categoryToGroup[name]=ids[id] end
 end
 local function idOrder(v,path)
  local out,seen={},{};if v==nil then return out end
  if kind(v,path)~='table' then fail('invalid-settings',path) end
  local count=0;for k in next,v do number(k,path,1,nil,true);count=count+1 end
  for i=1,count do local id=number(get(v,i,path),path,1,nil,true);if seen[id] then fail('invalid-settings',path) end;seen[id]=true;out[i]=id end;return out
 end
 s.tabs.groupOrder=idOrder(rawpath(profile,{'nextTabOrder','bank'}),'profile.nextTabOrder.bank')
 s.tabs.bankTabOrder=idOrder(rawpath(profile,{'nextTabOrder','bankTabs'}),'profile.nextTabOrder.bankTabs')
 return s,rawpath,order
end
-- Only these public Font property methods may be invoked on an existing object.
local function property(o,key,path)
 public(o,path);local t=type(o);if t~='table' and t~='userdata' then fail('unsupported-style',path) end
 local fn=public(o[key],path);if type(fn)~='function' then fail('unsupported-style',path) end
 local v={fn(o)};for i=1,#v do public(v[i],path) end;return unpack(v)
end
local function descriptor(font,path)
 local file,size,flags=property(font,'GetFont',path)
 local r,g,b,a=property(font,'GetTextColor',path);local sr,sg,sb,sa=property(font,'GetShadowColor',path)
 local x,y=property(font,'GetShadowOffset',path)
 return {file=stringValue(file,path),size=number(size,path,0),flags=kind(flags,path)=='string' and flags or '',color=rgba({r,g,b,a},path),shadow={color=rgba({sr,sg,sb,sa},path),x=number(x,path),y=number(y,path)},justifyH=stringValue(property(font,'GetJustifyH',path),path),justifyV=stringValue(property(font,'GetJustifyV',path),path)}
end
local function fonts(specs,cache,path,theme,palette,unit,locale,nativeFonts)
 local out={};plain(specs,path)
 for role in next,specs do
  stringValue(role,path);local spec=plain(get(specs,role,path),path)
  local f=cache and get(cache,role,path)
  if f~=nil then out[role]=descriptor(f,path)
  else
   -- Copy is Next-only; Classic SonataApply.FontObject reads Object instead.
   local copy=theme and get(spec,'Copy',path);local object=copy or get(spec,'Object',path)
   if object==nil and theme then object='GameFontNormal' end
   stringValue(object,path)
   local authority=nativeFonts and get(nativeFonts,object,path)
   -- SonataApply.FontObject: publisher Fonts first, existing client object second.
   if kind(authority,path)~='table' then authority=public(rawget(_G,object),path) end
   local result=descriptor(authority,path)
   local function color(v)
    if kind(v,path)=='string' then v=get(palette,v,path) end
    return rgba(v,path)
   end
   local size=get(spec,'Size',path)
   if theme then
    if size==nil or size==false then size=result.size end
    result.size=math.max(1,math.floor(number(size,path,0)/unit+.5))*unit
   end
   if copy==nil then
    local file=get(spec,theme and 'File' or 'Path',path)
    if theme then local locales=get(spec,'Locales',path);if locales~=nil and file~=nil then
     local found=false;plain(locales,path);for i in next,locales do number(i,path,1,nil,true);if stringValue(get(locales,i,path),path)==locale then found=true end end
     if not found then file=nil end
    end end
    if file~=nil and (not theme or file~=false) then result.file=stringValue(file,path);if not theme then result.size=number(size or 12,path,0);result.flags=get(spec,'Flags',path) or '' end end
    -- Next's neither-Copy-nor-Object recipe borrows only the client file,
    -- not its flags (next/style.lua:329); Copy/Object keep their own paths.
    if theme and get(spec,'Object',path)==nil then result.flags='' end
    local flags=get(spec,'Flags',path);if flags~=nil then if kind(flags,path)~='string' then fail('unsupported-style',path) end;result.flags=flags end
    local tint=get(spec,'Color',path);if tint~=nil then result.color=color(tint) elseif theme and get(spec,'Object',path)==nil then result.color=color('White') end
    local shadow=get(spec,'Shadow',path)
    if theme and shadow==true then shadow=get(theme,'FontShadow',path) end
    if shadow~=nil or (theme and get(spec,'Object',path)==nil) then
     if kind(shadow,path)=='table' then
      local c=get(shadow,'Color',path) or (theme and 'Black' or {0,0,0,1})
      result.shadow={color=color(c),x=number(get(shadow,'X',path) or (theme and 0 or 1),path),y=number(get(shadow,'Y',path) or (theme and 0 or -1),path)}
     else result.shadow={color={0,0,0,0},x=0,y=0} end
    end
   end
   local justify=get(spec,'Justify',path);if justify~=nil then result.justifyH=stringValue(justify,path) end
   out[role]=result
  end
 end;return out
end
-- New fixed-schema passive descriptors have a separate closed admission gate.
-- The original 10,000-node/32-depth contract and its item-list boundary are NOT
-- enlarged or charged for these additional presentation-only fields.
local CLASSIC_EXTENSION={fonts=true,bagButton=true,tab=true,searchBox=true,panelLayout=true}
local function splitClassicStyle(skin)
 if not skin or not skin.classic then return skin end
 local legacy,extra={},{}
 for key,value in pairs(skin)do legacy[key]=value end
 legacy.classic={}
 for key,value in pairs(skin.classic)do
  if CLASSIC_EXTENSION[key]then extra[key]=value else legacy.classic[key]=value end
 end
 return legacy,extra
end
local function attachClassicExtension(skin,extra)
 if extra then for key,value in pairs(extra)do skin.classic[key]=value end end
 return skin
end
local function themeSignature(value)
 local legacy,extra=splitClassicStyle(value.style)
 local copy=data({style=legacy,generation=value.generation},'signature')
 if extra then attachClassicExtension(copy.style,data(extra,'classic-extension',2048,16))end
 return copy
end

local function style(modules,design,s,version)
 local function block(v,path)return data(plain(v,path),path) end
 local engine=get(modules,design=='next' and 'SonataNext' or 'Sonata','modules.theme')
 if kind(engine,'theme')~='table' then fail('not-initialized','theme') end
 local resolved=get(engine,'resolved','theme.resolved');if resolved==nil then fail('not-initialized','theme.resolved') end;plain(resolved,'theme.resolved')
 local current=stringValue(get(engine,'current','theme.current'),'theme.current')
 local factor=public(PixelUtil,'PixelUtil');if kind(factor,'PixelUtil')~='table' then fail('not-initialized','PixelUtil') end
 local f=get(factor,'GetPixelToUIUnitFactor','PixelUtil');if kind(f,'PixelUtil')~='function' then fail('not-initialized','PixelUtil') end
 local pixelFactor=number(public(f(),'PixelUtil'),'PixelUtil',0)
 local scale=number(property(UIParent,'GetEffectiveScale','UIParent'),'UIParent',0)
 if pixelFactor==0 or scale==0 then fail('unsupported-style','pixel') end
 local percent=design=='next' and (s.next.size=='small' and s.next.bagScale or 100) or s.classic.byView[s.view].scale
 local out={design=design,themeKey=current,generation=0,units='ui',pixel={factor=pixelFactor,effectiveScale=scale*percent/100,textOffset=.25},palette={},textures={},fonts={}}
 if design=='classic' then
  local windows=get(resolved,'Windows','theme.Windows');local elements=get(resolved,'Elements','theme.Elements')
  -- GetElementStyle is override-or-resolved. Raw-read that initialized authority;
  -- do not invoke its theme getter or materialize missing native structures.
  local overrides=get(engine,'overrides','theme.overrides')
  local function element(name)
   return (overrides and get(overrides,name,'theme.overrides.'..name)) or get(elements,name,'theme.Elements.'..name)
  end
  out.classic={bag=block(get(windows,'Bag','theme.Windows.Bag'),'theme.Windows.Bag'),slots=block(get(windows,'Slots','theme.Windows.Slots'),'theme.Windows.Slots'),search=block(get(windows,'Search','theme.Windows.Search'),'theme.Windows.Search'),sectionHeader=block(element('SectionHeader'),'theme.Elements.SectionHeader')}
  local item=element('ItemButton');if item~=nil then out.classic.itemButton=data(item,'theme.Elements.ItemButton') end
  out.fonts=fonts(get(resolved,'Text','theme.Text'),get(engine,'textFonts','theme.textFonts'),'theme.Text');out.classic.text=data(out.fonts,'theme.Text')
  -- Embedded element fonts are not Text roles. Read their actual SonataApply
  -- recipes without asking the native element/font cache to materialize them.
  local recipes={}
  local function embedded(role,spec,base)
   local recipe={Object=base}
   if spec~=nil and spec~=false then for k,v in next,plain(spec,'theme.embedded.'..role) do recipe[k]=public(v,'theme.embedded.'..role) end end
   recipes[role]=recipe
  end
  embedded('sectionHeader',get(out.classic.sectionHeader,'Font','theme.Elements.SectionHeader.Font'),'GameFontNormal')
  local item=out.classic.itemButton or {}
  embedded('itemCount',item.Count and get(item.Count,'Font','theme.Elements.ItemButton.Count.Font'),'NumberFontNormal')
  embedded('itemLevel',item.ItemLevel and get(item.ItemLevel,'Font','theme.Elements.ItemButton.ItemLevel.Font'),'NumberFontNormal')
  local bag=out.classic.bag
  embedded('title',bag.Title and get(bag.Title,'Font','theme.Windows.Bag.Title.Font') or (type(bag.Template)=='table' and get(bag.Template,'TitleFont','theme.Windows.Bag.Template.TitleFont')),'GameFontNormal')
  local tab=element('Tab') or {}
  local search=element('SearchBox') or {}
  embedded('tab',get(tab,'Font','theme.Elements.Tab.Font'),'GameFontNormalSmall')
  embedded('tabHover',get(tab,'HighlightFont','theme.Elements.Tab.HighlightFont') or get(tab,'Font','theme.Elements.Tab.Font'),'GameFontHighlightSmall')
  embedded('tabSelected',get(tab,'SelectedFont','theme.Elements.Tab.SelectedFont') or get(tab,'Font','theme.Elements.Tab.Font'),'GameFontNormalSmall')
  embedded('search',get(search,'Font','theme.Elements.SearchBox.Font'),'GameFontHighlightSmall')
  embedded('instructions',get(search,'Instructions','theme.Elements.SearchBox.Instructions') or {Color={.35,.35,.35,1}},'GameFontDisableSmall')
  for _,name in ipairs({'BagButton','Tab','SearchBox'})do
   out.classic[name:sub(1,1):lower()..name:sub(2)]=data(element(name) or {},'theme.Elements.'..name)
  end
  local template=out.classic.bag.Template
  if type(template)=='table' and template.Name=='DefaultPanelTemplate' then
   local layouts=public(rawget(_G,'NineSliceLayouts'),'client.NineSliceLayouts')
   out.classic.panelLayout=block(get(layouts,'ButtonFrameTemplateNoPortrait','client.NineSliceLayouts.ButtonFrameTemplateNoPortrait'),'client.NineSliceLayouts.ButtonFrameTemplateNoPortrait')
   local layout=out.classic.panelLayout;local path='client.NineSliceLayouts.ButtonFrameTemplateNoPortrait'
   if layout.threeSliceVertical or layout.threeSliceHorizontal then fail('unsupported-style',path)end
   for _,name in ipairs({'TopLeftCorner','TopRightCorner','BottomLeftCorner','BottomRightCorner','TopEdge','BottomEdge','LeftEdge','RightEdge'})do
    local piece=plain(get(layout,name,path),path);stringValue(get(piece,'atlas',path),path)
    for _,key in ipairs({'x','y','x1','y1'})do local v=get(piece,key,path);if v~=nil then number(v,path)end end
   end
  end
  out.classic.fonts=fonts(recipes,nil,'theme.embedded',nil,nil,nil,nil,get(modules,'Fonts','modules.Fonts'))
 else
  local nativeStyle=get(modules,'NextStyle','NextStyle')
  out.palette=data(get(nativeStyle,'Color','NextStyle.Color'),'NextStyle.Color')
  for _,v in pairs(out.palette) do rgba(v,'NextStyle.Color') end
  out.textures=data(get(resolved,'Textures','theme.Textures'),'theme.Textures')
  for _,v in pairs(out.textures) do if type(v)~='string' and type(v)~='number' then fail('unsupported-style','theme.Textures') end end
  out.next={}
  for _,name in ipairs({'Panel','Header','Search','Tabs','Sections','Footer','Small','Motion','Controls','Sparkles','ItemButton'}) do
   local v=get(resolved,name,'theme.'..name)
   if v~=nil then
    if name~='Sparkles' and name~='ItemButton' then plain(v,'theme.'..name) end
    out.next[name:sub(1,1):lower()..name:sub(2)]=data(v,'theme.'..name)
   elseif name~='Sparkles' and name~='ItemButton' then fail('unsupported-style','theme.'..name) end
  end
  local chain=plain(get(resolved,'Chain','theme.Chain'),'theme.Chain')
  out.next.chain={OuterFeather=number(get(chain,'OuterFeather','theme.Chain.OuterFeather'),'theme.Chain.OuterFeather',0)}
  local bar=get(get(resolved,'Controls','theme.Controls'),'ScrollBar','theme.Controls.ScrollBar')
  if bar~=nil then out.next.scrollbar=data(bar,'theme.Controls.ScrollBar') end
  if out.next.itemButton==nil then
   local classic=get(modules,'Sonata','Sonata');local inherited=get(classic,'resolved','Sonata.resolved')
   local item=get(get(inherited,'Elements','Sonata.Elements'),'ItemButton','Sonata.Elements.ItemButton')
   if item~=nil then out.next.itemButton=data(item,'Sonata.Elements.ItemButton') end
  end
  local layout=get(resolved,'Layout','theme.Layout');out.layout={}
  for _,key in ipairs({'Icon','Gap','PerRow','Gutter','Pad','Feather','TitleTop','TitleInset','SearchTop','SearchHeight','SearchIcon','SearchGap','SearchRight','ContentTop','Footer','SectionHeader','SectionSpacing','TabHeight','TabSpacing','TabMinWidth','TabMaxWidth','TabPadding','TabHover','TabIcon','TabIconGap','TabGroupGap','HeaderButton','HeaderButtonGap','HeaderButtonTop','EmptyTop','FooterText','FooterMoney'}) do
   if key~='TabMaxWidth' or version=='0.9.5' then
    out.layout[key:sub(1,1):lower()..key:sub(2)]=number(get(layout,key,'theme.Layout.'..key),'theme.Layout.'..key,0)
   elseif get(layout,key,'theme.Layout.'..key)~=nil then fail('unsupported-contract','theme.Layout.TabMaxWidth')end
  end
  -- Policy is closed source-contract metadata, not a synthesized width.
  out.layout.tabWidthPolicy=version=='0.9.7' and 'uniform' or 'individual-capped'
  local coins=get(layout,'FooterCoins','theme.Layout.FooterCoins')
  if coins~=nil then out.layout.footerCoins=number(coins,'theme.Layout.FooterCoins',0) end
  local l=out.layout;number(l.icon,'theme.Layout.Icon',1);number(l.perRow,'theme.Layout.PerRow',1,nil,true)
  local rail=out.next.header.Buttons and out.next.header.Buttons.Rail
  l.rail,l.railOutside=0,0
  if rail then
   local width=number(rail.Width,'theme.Header.Buttons.Rail',0)
   if rail.Outside then l.railOutside=width else l.rail=width end
  end
  l.gridWidth=l.perRow*l.icon+(l.perRow-1)*l.gap;l.bodyWidth=l.gridWidth+l.gutter+l.pad*2+l.rail;l.width=l.feather+l.bodyWidth
  out.fonts=fonts(get(resolved,'Fonts','theme.Fonts'),get(nativeStyle,'fonts','NextStyle.fonts'),'theme.Fonts',resolved,out.palette,pixelFactor/scale,s.labels.locale)
  local item=out.next.itemButton or {};local count=item.Count and get(item.Count,'Font','theme.ItemButton.Count.Font')
  local recipe={Object='NumberFontNormal'}
  if type(count)=='table' then
   -- SonataElements.fontObjectFor ignores Size/Flags-only overrides without a made-font field.
   if count.Path~=nil or count.Color~=nil or count.Shadow~=nil or count.Justify~=nil then
    for key,value in next,count do recipe[key]=value end
   elseif count.Object~=nil then recipe.Object=count.Object end
  end
  -- SonataElements.fontObjectFor copies base Size/Flags unless Path invokes SetFont.
  if recipe.Path==nil then recipe.Size=nil;recipe.Flags=nil end
  out.next.itemFonts=fonts({itemCount=recipe},nil,'theme.ItemButton.embedded',nil,nil,nil,nil,get(modules,'Fonts','modules.Fonts'))
 end
 local legacy,extra=splitClassicStyle(out)
 return legacy,extra and data(extra,'classic-extension',2048,16)
end
-- Current source category context is an already-initialized objective-name
-- set, NOT a native inventory/index or quest-log reader. Never call Needs,
-- ClassName, Read, Initialize or category getters to manufacture evidence.
local function questContext(modules,enabled)
 local q={enabled=enabled,coverage='unavailable',needed={}}
 if not enabled then q.coverage='verified';return q end
 local owner=get(modules,'QuestItems','QuestItems')
 if owner==nil then return q end
 local needed=get(owner,'needed','QuestItems.needed')
 if needed==nil then return q end
 q.needed=data(plain(needed,'QuestItems.needed'),'QuestItems.needed',4096,4)
 for name,value in pairs(q.needed)do stringValue(name,'QuestItems.needed');boolean(value,'QuestItems.needed')end
 q.generation=number(get(owner,'generation','QuestItems.generation'),'QuestItems.generation',0,nil,true)
 local className=get(owner,'className','QuestItems.className')
 if className~=nil then q.className=stringValue(className,'QuestItems.className')end
 local syndicator=public(rawget(_G,'Syndicator'),'Syndicator');local api=type(syndicator)=='table' and public(rawget(syndicator,'API'),'Syndicator.API')
 local current=type(api)=='table' and public(rawget(api,'GetCurrentCharacter'),'Syndicator.API.GetCurrentCharacter')
 if type(current)=='function' then
  local ok,key=pcall(current)
  local readable=ok and not(type(issecretvalue)=='function' and issecretvalue(key))
  if readable and type(key)=='string' and key~='' then q.character=key end
 end
 -- An empty initialized set proves no matches; a nonempty one needs both
 -- initialized locale metadata and the current live-character boundary.
 if next(q.needed)==nil or (q.className and q.character)then q.coverage='verified'end
 return q
end
local function read()
 local a,m=discovery();local db=get(m,'Database','modules.Database')
 if kind(db,'Database')~='table' then fail('not-initialized','Database') end
 local fn=get(db,'GetData','Database.GetData');if kind(fn,'Database.GetData')~='function' then fail('unsupported-contract','Database.GetData') end
 local d=public(fn(db),'Database.data');if kind(d,'Database.data')~='table' then fail('not-initialized','Database.data') end
 local p=get(d,'profile','profile');if p==nil then fail('not-initialized','profile') end
 local version=get(p,'searchRuleVersion','profile.searchRuleVersion')
 local parser=get(m,'QueryParser','QueryParser')
 if version~=2 or kind(parser,'QueryParser')~='table' or get(parser,'VERSION','QueryParser.VERSION')~=2 then fail('unsupported-contract','profile.searchRuleVersion') end
 local system=get(m,'BagSystem','modules.BagSystem');local design=get(system,'active','BagSystem.active')
 if design==nil then fail('not-initialized','BagSystem.active') end
 if design~='classic' and design~='next' then fail('unsupported-contract','BagSystem.active') end
 local version=sourceVersion()
 local const=get(m,'Constants','Constants');local defaults=get(get(const,'DATABASE_DEFAULTS','Constants.defaults'),'profile','Constants.defaults.profile')
 local s=settings(p,defaults,const,version)
 local l=get(m,'Localization','Localization');if kind(l,'Localization')~='table' then fail('not-initialized','Localization') end
 local locale=stringValue(get(l,'locale','Localization.locale'),'Localization.locale');local labels=get(l,'data','Localization.data')
 if labels==nil then fail('not-initialized','Localization.data') end;plain(labels,'Localization.data')
 s.labels={locale=locale,values={}}
 for _,key in ipairs({'Junk','Everything','Unknown','Engineering','Tailoring','Leatherworking','Mining','Herbalism'}) do
  local entry=get(labels,key,'Localization.data');if entry~=nil then plain(entry,'Localization.data');local v=get(entry,locale,'Localization.data.locale');if v~=nil then s.labels.values[key]=stringValue(v,'Localization.data.locale') end end
 end
 local cats=get(m,'Categories','Categories')
 local categoryGeneration=0;if cats~=nil then categoryGeneration=get(cats,'generation','Categories.generation') or 0;number(categoryGeneration,'Categories.generation',0,nil,true) end
 local skin,extension=style(m,design,s,version)
 local contract={compatible=true,design=design,settings=s,style=skin}
 local engine=get(m,design=='next' and 'SonataNext' or 'Sonata','theme')
 local themeGeneration=get(engine,'generation','theme.generation') or 0;number(themeGeneration,'theme.generation',0,nil,true)
 local admitted=data(contract,'contract')
 attachClassicExtension(admitted.style,extension)
 -- These two closed scalar tags select audited grammar/layout semantics. They
 -- are metadata, outside the existing settings/style admission node budget.
 admitted.sourceVersion=version;admitted.settings.sourceVersion=version
 if version=='0.9.7' then admitted.settings.questItems=questContext(m,s.questItemsInQuestSection)end
 return admitted,categoryGeneration,themeGeneration
end
local function equal(a,b)
 if type(a)~=type(b) then return false end
 if type(a)~='table' then return a==b end
 for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
 for k in pairs(b) do if a[k]==nil then return false end end;return true
end
local previous={}
local function unavailableReason()
 return {code='unsupported-contract',message='BetterBags offline contract unavailable',paths={'contract'}}
end
-- Quest names keep their original independent 4096-node budget, including
-- during change detection. Only the fixed scalar envelope uses this tiny budget.
local function questSignature(q)
 if not q then return end
 local copy=data({enabled=q.enabled,coverage=q.coverage,generation=q.generation,className=q.className,character=q.character},'quest-signature',16,2)
 copy.needed=data(q.needed,'quest-signature.needed',4096,4)
 return copy
end
local function revisionSnapshot()
 -- Owned, already validated scalars: error handling must not re-enter a native
 -- predicate or the failed encoder/comparison while constructing its response.
 return {schema=revision.schema,source=revision.source,config=revision.config,category=revision.category,theme=revision.theme,metadata=revision.metadata,layout=revision.layout,widths=revision.widths}
end
function Compat.Read()
 local ok,result,catGen,themeGen=pcall(read)
 if not ok then
  -- Even a native secret predicate can throw; arbitrary values never escape.
  local safe,reason=pcall(function()
   if not(type(issecretvalue)=='function' and issecretvalue(result)) and type(result)=='table' and faults[result] then return result end
  end)
  result={compatible=false,reason=safe and reason or unavailableReason()}
 end
 local ready,signatures,nextRevision=pcall(function()
  local config={compatible=result.compatible,reason=result.reason,design=result.design}
  if result.settings then for k,v in pairs(result.settings) do if k~='categories' and k~='questItems' then config[k]=v end end end
  local owned={config=data(config,'signature'),
   category=data({settings=result.settings and result.settings.categories,generation=catGen or 0},'signature'),
   theme=themeSignature({style=result.style,generation=themeGen or 0}),
   quest=questSignature(result.settings and result.settings.questItems)}
  local next=data(revision,'revision')
  if not equal(previous.config,owned.config) or not equal(previous.quest,owned.quest) then next.config=next.config+1 end
  for _,part in ipairs({'category','theme'}) do if not equal(previous[part],owned[part]) then next[part]=next[part]+1 end end
  if result.settings then result.settings.categories.generation=next.category end
  if result.style then result.style.generation=next.theme end
  next.source=result.sourceVersion and ('BetterBags-'..result.sourceVersion..'-installed-contract-v1') or 'BetterBags-unavailable-contract'
  result.revision=data(next,'revision')
  return owned,next
 end)
 if not ready then return {compatible=false,reason=unavailableReason(),revision=revisionSnapshot()} end
 -- Publish neither comparison caches nor counters until every encoding,
 -- comparison and returned revision copy has succeeded.
 previous,revision=signatures,nextRevision
 return result
end
local MESSAGES={'bags/DesignChanged','sonata/ThemeChanged','sonata/NextThemeChanged','next/AnimationChanged','next/GlassTintChanged','next/SectionColumnsChanged','next/ScalesChanged','next/AutosizeChanged','next/FitNamesChanged','bags/ClampChanged','bags/Redraw','bags/Rederive','bags/FullRefreshAll','bags/RefreshAll','bags/SortSettled','search/SetInFrame','categories/Changed','categories/Deleted','categories/Renamed','groups/Created','groups/Deleted','groups/Changed','groups/CategoryAssigned','groups/CategoryRemoved','groups/EnabledChanged','groups/HideEmptyChanged','groups/OrderChanged'}
local PROFILE_EVENTS={'OnProfileChanged','OnProfileCopied','OnProfileReset'}
function Compat.Watch(callback)
 if kind(callback,'Watch.callback')~='function' then error('OfflineCompat.Watch requires a callback',2) end
 local active,pending=true,nil
 local owner,registryOwner={},{}
 -- Comparison needs only these owned scalars, never a rebudgeted second copy
 -- of an admitted settings/style contract (revision is attached after Read).
 local function observation(result)
  return {compatible=result.compatible,revision=data(result.revision,'Watch.revision')}
 end
 local observed,profileDB,profileUnregister=observation(Compat.Read()),nil,nil
 local function unbind()
  if profileDB then
   if profileUnregister then for _,event in ipairs(PROFILE_EVENTS) do pcall(profileUnregister,owner,event) end end
   profileDB,profileUnregister=nil,nil
  end
 end
 local queue
 local function bind()
  local ok,d=pcall(function()
   local _,modules=discovery(true);local db=get(modules,'Database','Database');return get(db,'data','Database.data')
  end)
  if not ok or kind(d,'Database.data')~='table' then d=nil end
  if d==profileDB then return end;unbind()
  if d then
   local register=get(d,'RegisterCallback','Database.RegisterCallback');local unregister=get(d,'UnregisterCallback','Database.UnregisterCallback')
   if type(register)=='function' and type(unregister)=='function' then
    profileDB,profileUnregister=d,unregister
    for _,event in ipairs(PROFILE_EVENTS) do pcall(register,owner,event,queue) end
   end
  end
 end
 local function flush()
  pending=nil;if not active then return end
  bind();local result=Compat.Read()
  if not equal(observed.revision,result.revision) or observed.compatible~=result.compatible then
   observed=observation(result);pcall(callback,result)
  end
 end
 queue=function(event,ctx,options)
  if not active then return end
  -- data/refresh.lua:570-598 and next/panel.lua:6363-6368. Read
  -- admitted scalar event payloads only, never invoke a native Context/getter.
  local reset=event=='bags/FullRefreshAll' or event=='bags/RefreshAll'
  for _,name in ipairs(PROFILE_EVENTS)do if event==name then reset=true end end
  if event=='bags/Rederive' and type(options)=='table' and getmetatable(options)==nil then
   local bank=public(rawget(options,'bank'),'layout.bank')
   local backpack=public(rawget(options,'backpack'),'layout.backpack')
   local guild=public(rawget(options,'guild'),'layout.guild')
   local applies=bank==true or (bank==nil and backpack==nil and guild==nil)
   reset=applies and public(rawget(options,'resetLayout'),'layout.reset')==true
  end
  if reset then revision.layout=revision.layout+1 end
  if event=='bags/SortSettled' and public(options,'layout.kind')==1 then revision.widths=revision.widths+1 end
  if pending then return end
  local timer=public(C_Timer,'C_Timer');local schedule=kind(timer,'C_Timer')=='table' and get(timer,'NewTimer','C_Timer.NewTimer')
  if type(schedule)=='function' then pending=public(schedule(0,flush),'C_Timer.timer')
  else flush() end -- bounded synchronous fallback in stripped clients
 end
 local ace=library('AceEvent-3.0')
 if kind(ace,'AceEvent')=='table' then
  -- Use the public CallbackHandler APIs with our own receiver. Embed would
  -- retain each short-lived owner in AceEvent.embeds even after unsubscribe.
  for _,method in ipairs({'RegisterMessage','RegisterEvent','UnregisterAllMessages','UnregisterAllEvents'}) do
   local fn=get(ace,method,'AceEvent.'..method);if type(fn)=='function' then owner[method]=fn end
  end
  if owner.RegisterMessage and owner.UnregisterAllMessages then for _,event in ipairs(MESSAGES) do owner:RegisterMessage(event,queue) end end
  if owner.RegisterEvent and owner.UnregisterAllEvents then for _,event in ipairs({'ADDON_LOADED','UI_SCALE_CHANGED','DISPLAY_SIZE_CHANGED','PLAYER_LOGIN'}) do owner:RegisterEvent(event,queue) end end
 end
 local registry=public(EventRegistry,'EventRegistry');local registryUnregister
 if kind(registry,'EventRegistry')=='table' then
  local register=get(registry,'RegisterCallback','EventRegistry.RegisterCallback')
  local unregister=get(registry,'UnregisterCallback','EventRegistry.UnregisterCallback')
  if type(register)=='function' and type(unregister)=='function' then
   register(registry,'TextSizeManager.OnTextScaleUpdated',queue,registryOwner);registryUnregister=unregister
  end
 end
 bind()
 return function()
  if not active then return end;active=false
  if pending then local cancel=public(pending.Cancel,'C_Timer.Cancel');if type(cancel)=='function' then cancel(pending) end end;pending=nil
  unbind()
  if owner.UnregisterAllMessages then owner:UnregisterAllMessages() end
  if owner.UnregisterAllEvents then owner:UnregisterAllEvents() end
  if registryUnregister then registryUnregister(registry,'TextSizeManager.OnTextScaleUpdated',registryOwner) end
 end
end
