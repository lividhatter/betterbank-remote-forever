local addonName, ns = ...
if ns.Core then return end
local Core={search='',bankOpen=false,bankPending=false}
ns.Core=Core
BankInfo=ns
local function plain(v)return not(type(issecretvalue)=='function'and issecretvalue(v))end
local function currentKey()
  local api=Syndicator and Syndicator.API
  if not api or type(api.GetCurrentCharacter)~='function'then return nil end
  local ok,key=pcall(api.GetCurrentCharacter)
  if ok and plain(key)and type(key)=='string'then return key end
end
function Core.Render(reset)
  if not Core.view then return end
  if ns.OfflineUI then
    local contract=Core.view:GetContract()
    if contract.compatible then
      local state=Core.db.ui.offline
      local modelState={};for k,v in pairs(state)do modelState[k]=v end;modelState.design=contract.design
      local display=ns.OfflineModel.Build(Core.snapshot or {status='loading',items={},total=0,stacks={},tabs={}},contract.settings,modelState)
      -- data/items.lua derives its kind-wide history before tab partition.
      -- Keep this second pure owned projection transient; no native caches,
      -- snapshot mutation or retained inventory/metadata are involved.
      local universe=display
      if display.selection.tabKey or display.selection.groupKey or display.selection.category then
        universe=ns.OfflineModel.Build(Core.snapshot or {status='loading',items={},total=0,stacks={},tabs={}},contract.settings,{view=modelState.view,tabMode=modelState.tabMode,design=contract.design})
      end
      -- A provisional display selection is not persisted removal evidence.
      -- Startup has no snapshot; pending/partial/foreign-context projections
      -- cannot erase the independently requested browsing selection.
      local snapshot=Core.snapshot
      local evidence=display.selectionEvidence
      if snapshot and snapshot.status=='ready' and snapshot.complete==true
        and not snapshot.partial and not snapshot.updating and not snapshot.cachePending
        and not snapshot.metadataPending and snapshot.character~=nil and snapshot.character==currentKey() then
        state.tabKey=display.selection.tabKey;state.groupKey=display.selection.groupKey
        if evidence.categoriesComplete then state.category=display.selection.category end
      end
      Core.view:Render(Core.snapshot or {status='loading',items={},total=0},{},0,{contract=contract,display=display,universe=universe})
    else
      local snapshot=Core.snapshot or {status='loading',items={},total=0}
      Core.view:PrepareFallbackSearch(Core.search)
      local rows,total=ns.Model.Query(snapshot,Core.search,Core.db.ui.category,Core.db.ui.sort)
      Core.view:Render(snapshot,rows,total,{contract=contract,bankOpen=Core.bankOpen,resetScroll=reset})
    end
    return
  end
  local snapshot=Core.snapshot or{status='loading',items={},total=0}
  if ns.Bridge then snapshot=ns.Bridge.Enrich(snapshot);Core.categoryGeneration=snapshot.categoryGeneration end
  local selected=ns.Model.CategoryName(Core.db.ui.category)
  -- Only a complete, resolved, non-busy snapshot for the current key can prove
  -- category removal. UI rendering must never independently invalidate prefs.
  if selected and snapshot.status=='ready'and not snapshot.partial and not snapshot.updating
    and not snapshot.cachePending and not snapshot.metadataPending and snapshot.character~=nil
    and snapshot.character==currentKey()then
    local found=false;for _,row in ipairs(snapshot.items or {})do if row.category==selected then found=true;break end end
    if not found then Core.db.ui.category='all'end
  end
  local rows,total=ns.Model.Query(snapshot,Core.search,Core.db.ui.category,Core.db.ui.sort)
  Core.view:Render(snapshot,rows,total,{bankOpen=Core.bankOpen,resetScroll=reset})
end
function Core.Refresh()
  if not Core.initialized or not Core.view:IsShown()then return end
  Core.snapshot=ns.Provider.Read(Core.db.observedBanks,Core.bankPending,Core.lastGood)
  Core.waitingForCache=Core.snapshot.cachePending or Core.snapshot.updating or false
  if Core.snapshot.status=='ready'and not Core.snapshot.partial and not Core.snapshot.updating then Core.lastGood=Core.snapshot end
  Core.Render(Core.resetScroll);Core.resetScroll=false;Core.dirty=false
end
function Core.QueueRefresh(reset)
  Core.dirty=true;Core.resetScroll=Core.resetScroll or reset
  if Core.queued or not Core.view or not Core.view:IsShown()then return end
  Core.queued=true
  C_Timer.After(0,function()Core.queued=false;Core.Refresh()end)
end
function Core.BankChanged(key,changes)
  if not plain(key)or type(key)~='string'or key==''or key~=currentKey()or type(changes)~='table'then return end
  local bankChanged=(type(changes.bank)=='table'and next(changes.bank)~=nil)
    or(type(changes.containerBags)=='table'and changes.containerBags.bank==true)
  if not bankChanged then
    if Core.waitingForCache then Core.QueueRefresh()end
    return
  end
  if Core.bankOpen or Core.bankPending then Core.db.observedBanks[key]=true end
  Core.bankPending=false;Core.QueueRefresh()
end
function Core.BindProvider()
  local registry=Syndicator and Syndicator.CallbackRegistry
  if not registry or type(registry.RegisterCallback)~='function'then return end
  if not Core.boundReady then
    Core.boundReady=pcall(registry.RegisterCallback,registry,'Ready',function()Core.QueueRefresh()end,Core)
  end
  if not Core.boundBank then
    Core.boundBank=pcall(registry.RegisterCallback,registry,'BagCacheUpdate',function(_,key,changes)Core.BankChanged(key,changes)end,Core)
  end
end
function Core.Initialize()
  if Core.initialized then return end
  if type(BankInfoDB)~='table'then BankInfoDB={}end
  local db=BankInfoDB
  if type(db.ui)~='table'then db.ui={}end
  if type(db.observedBanks)~='table'then db.observedBanks={}end
  if type(db.minimap)~='table'then db.minimap={hide=false,minimapPos=185}end
  db.version=1;Core.db=db
  if ns.OfflineUI then
    Core.search=type(db.ui.standaloneSearch)=='string' and db.ui.standaloneSearch or ''
    local function change(key,value)db.ui.offline[key]=value;Core.Render(true)end
    Core.view=ns.OfflineUI.Create({
      onShow=function()Core.resetScroll=true;Core.Refresh()end,
      onClose=function()end,
      onSearch=function(value)change('search',value)end,
      onFallbackQuery=function(q,c,s)
        Core.search=q;db.ui.standaloneSearch=q;db.ui.category=c;db.ui.sort=s;Core.Render(true)
      end,
      onCategory=function(value)change('category',value)end,
      onTab=function(value)change('tabKey',value)end,
      onGroup=function(value)change('groupKey',value)end,
      onTabMode=function(value)db.ui.offline.tabKey=nil;db.ui.offline.groupKey=nil;db.ui.offline.view=value=='cache-tabs' and 4 or 2;change('tabMode',value)end,
      onView=function(value)change('view',value)end,
      onPrefsChanged=function(patch)for k,v in pairs(patch)do db.ui.offline[k]=v end;Core.Render(true)end,
      onSettings=function()
        -- Only this explicit user action may enter publisher settings lifecycle.
        local ok,ace=pcall(LibStub,'AceAddon-3.0',true)
        local addon=ok and ace and ace:GetAddon('BetterBags',true)
        local config=addon and addon:GetModule('Config',true)
        if config and type(config.Open)=='function' then return pcall(config.Open,config)end
        return false
      end,
    },db.ui)
  else
  Core.view=ns.UI.Create({OnQuery=function(search,category,sort)
    Core.search=search;Core.db.ui.category=category;Core.db.ui.sort=sort;Core.Render(true)
  end,OnShow=function()Core.QueueRefresh(true)end,OnView=function()Core.Render(true)end},db.ui)
  end
  Core.initialized=true;Core.Render(true);Core.BindProvider()
  SLASH_BANKINFO1='/bankinfo';SLASH_BANKINFO2='/betterbank';SlashCmdList.BANKINFO=function()Core.Toggle()end
end
function Core.Toggle()
  Core.Initialize()
  if Core.view:IsShown()then
    if Core.view.RequestClose then Core.view:RequestClose()else Core.view:Hide()end
  else Core.view:Show();if not ns.OfflineUI then Core.QueueRefresh(true)end end
end
local events=CreateFrame('Frame')
Core.events=events
for _,event in ipairs({'ADDON_LOADED','PLAYER_LOGIN','PLAYER_ENTERING_WORLD','BANKFRAME_OPENED','BANKFRAME_CLOSED','ITEM_DATA_LOAD_RESULT','GET_ITEM_INFO_RECEIVED'})do events:RegisterEvent(event)end
events:SetScript('OnEvent',function(_,event,...)
  if event=='ADDON_LOADED'then
    local name=...
    if name==addonName then Core.Initialize()elseif Core.initialized then Core.BindProvider()end
  elseif event=='PLAYER_LOGIN'then
    Core.Initialize();Core.BindProvider();Core.QueueRefresh()
  elseif Core.initialized then
    if event=='BANKFRAME_OPENED'then Core.bankOpen=true;Core.bankPending=true;Core.QueueRefresh()
    elseif event=='BANKFRAME_CLOSED'then Core.bankOpen=false;Core.QueueRefresh()
    elseif event=='ITEM_DATA_LOAD_RESULT'or event=='GET_ITEM_INFO_RECEIVED'then
      if ns.Provider.ItemDataLoaded(...)then Core.QueueRefresh()end
    elseif event=='PLAYER_ENTERING_WORLD'then Core.QueueRefresh()end
  end
end)
