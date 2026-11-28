local _, ns = ...
local Provider = {}
ns.Provider = Provider
local loads = {}
local function plain(v) return not (type(issecretvalue)=='function' and issecretvalue(v)) end
local function stringValue(v) return plain(v) and type(v)=='string' and v~='' end
local function category(class)
  if not plain(class) then return nil end
  if class==7 or class==5 or class==3 then return 'Materials' end
  if class==0 then return 'Consumables' end
  if class==2 or class==4 then return 'Equipment' end
  if type(class)=='number' and class==class and class>=0 and class<math.huge then return 'Other' end
  -- Model supplies the legacy display fallback; absence is not metadata evidence.
end
function Provider.Resolve(id, link)
  local api=C_Item or {}
  local name,quality,icon,class,itemType,itemSubType,itemEquipLoc,subclassID,expacID
  local minlevel,stacksize,price,bindtype
  if type(api.GetItemInfo)=='function' then
    local ok,n,_,q,_,requiredLevel,typ,sub,maxStack,equip,texture,sellPrice,cls,subcls,bindingType,expac=pcall(api.GetItemInfo,link or id)
    if ok then
      name=plain(n) and n or nil; quality=plain(q) and q or nil
      icon=plain(texture) and texture or nil; class=plain(cls) and cls or nil
      itemType=plain(typ) and typ or nil;itemSubType=plain(sub) and sub or nil;itemEquipLoc=plain(equip) and equip or nil
      subclassID=plain(subcls) and subcls or nil;expacID=plain(expac) and expac or nil
      -- Frozen BetterBags TraitsBaseOf (data/items.lua:3259-3264) reads these
      -- from a loaded item link. A generic ID/name fallback is not that evidence.
      if stringValue(link) and stringValue(n) then
        minlevel=plain(requiredLevel) and requiredLevel or nil
        stacksize=plain(maxStack) and maxStack or nil
        price=plain(sellPrice) and sellPrice or nil
        bindtype=plain(bindingType) and bindingType or nil
      end
    end
  end
  if not stringValue(name) and type(api.GetItemNameByID)=='function' then
    local ok,value=pcall(api.GetItemNameByID,id)
    if ok and stringValue(value) then name=value end
  end
  if type(api.GetItemInfoInstant)=='function' then
    local ok,_,typ,sub,equip,texture,cls,subcls=pcall(api.GetItemInfoInstant,link or id)
    if ok then
      if plain(texture) then icon=icon or texture end
      if plain(cls) then class=class or cls end
      if plain(typ) then itemType=itemType or typ end;if plain(sub) then itemSubType=itemSubType or sub end
      if plain(equip) then itemEquipLoc=itemEquipLoc or equip end;if plain(subcls) then subclassID=subclassID or subcls end
    end
  end
  if not stringValue(name) and type(api.RequestLoadItemDataByID)=='function' then
    local request=loads[id] or {attempts=0}
    loads[id]=request
    if not request.pending and request.attempts<2 then
      request.pending=true; request.attempts=request.attempts+1
      local ok=pcall(api.RequestLoadItemDataByID,id)
      if not ok then request.pending=false end
    end
  elseif stringValue(name) then
    loads[id]=nil
  end
  return {minlevel=minlevel,stacksize=stacksize,price=price,bindtype=bindtype,name=name,quality=quality,icon=icon,category=category(class),itemType=itemType,itemSubType=itemSubType,itemEquipLoc=itemEquipLoc,classID=class,subclassID=subclassID,expacID=expacID}
end
function Provider.ItemDataLoaded(id)
  if not plain(id) or type(id)~='number' then return false end
  if not loads[id] then return false end
  loads[id].pending=false
  return true
end
local function unavailable(status)
  return {status=status,items={},total=0}
end
function Provider.Read(observed, bankPending, previous)
  local api=Syndicator and Syndicator.API
  if type(api)~='table' or type(api.IsReady)~='function' or type(api.GetCurrentCharacter)~='function' or type(api.GetCharacter)~='function' or type(api.IsBagEventPending)~='function' then return unavailable('dependency') end
  local ok,ready=pcall(api.IsReady)
  if not ok then return unavailable('error') end
  if not plain(ready) or ready~=true then return unavailable('loading') end
  local got,key=pcall(api.GetCurrentCharacter)
  if not got then return unavailable('error') end
  if not stringValue(key) then return unavailable('loading') end
  local success,pending=pcall(api.IsBagEventPending)
  if not success then return unavailable('error') end
  if not plain(pending) or pending then
    -- Never sample mutable placeholder slots during ANY cache pass. A prior
    -- complete current-character snapshot is safe even for carried-bag work.
    if not bankPending and type(previous)=='table' and previous.status=='ready' and not previous.partial and previous.character==key then
      local cached={};for field,value in pairs(previous)do cached[field]=value end
      cached.updating=true
      return cached
    end
    local loading=unavailable('loading');loading.cachePending=true
    return loading
  end
  local success,data=pcall(api.GetCharacter,key)
  if not success then return unavailable('error') end
  if not plain(data) or type(data)~='table' then return unavailable('missing') end
  local wasObserved=type(observed)=='table' and observed[key]==true
  local snapshot=ns.Model.Build(data,Provider.Resolve,wasObserved)
  snapshot.character=key
  snapshot.characterName=plain(data.details) and type(data.details)=='table' and stringValue(data.details.character) and data.details.character or key
  return snapshot
end
