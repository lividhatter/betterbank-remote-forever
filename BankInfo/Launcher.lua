local addonName, ns = ...
if ns.launcherFrame then return end
local events=CreateFrame('Frame')
ns.launcherFrame=events
local function initialize()
  if not ns.Core or not ns.Core.initialized or not LibStub then return end
  local broker=LibStub:GetLibrary('LibDataBroker-1.1',true)
  local icons=LibStub:GetLibrary('LibDBIcon-1.0',true)
  if not broker or not icons then return end
  local attributes={type='launcher',label='BetterBank',icon='Interface\\Icons\\INV_Misc_Bag_10_Blue',
    OnClick=function(_,button)if button=='LeftButton'then ns.Core.Toggle()end end,
    OnTooltipShow=function(tooltip)
      tooltip:AddLine('BetterBank',.26,.74,.78)
      tooltip:AddLine('Left-click: view this character\'s cached bank',.8,.9,.84)
    end}
  local object=broker:GetDataObjectByName('BankInfo')
  if object then for key,value in pairs(attributes)do object[key]=value end
  else object=broker:NewDataObject('BankInfo',attributes)end
  if not icons:IsRegistered('BankInfo')then icons:Register('BankInfo',object,ns.Core.db.minimap)end
  events:UnregisterAllEvents()
end
events:RegisterEvent('ADDON_LOADED');events:RegisterEvent('PLAYER_LOGIN')
events:SetScript('OnEvent',function(_,event,name)
  if event=='PLAYER_LOGIN'or name==addonName then initialize()end
end)
