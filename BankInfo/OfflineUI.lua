local _,ns=...
-- Owned offline factory. No native panel, container template, pool or font registry.
-- BetterBags control/anchor geometry adaptations: (c) 2023 Antonio Lobato, MIT.
-- See the bundled third-party notice; client template declarations are boundaries.
local OfflineUI={};ns.OfflineUI=OfflineUI
local View={};View.__index=View
local function frame(kind,parent,name)return CreateFrame(kind,name,parent)end
-- Seed owned text before early SetText; active appearance recipes replace it later.
local function text(parent)local t=parent:CreateFontString(nil,'OVERLAY');t:SetFontObject(GameFontNormal);t:SetWordWrap(false);return t end
local function box(region,parent,x,y,w,h)region:ClearAllPoints();region:SetPoint('TOPLEFT',parent,'TOPLEFT',x,-y);region:SetSize(math.max(1,w),math.max(1,h))end
local function button(parent,action)local b=frame('Button',parent);b.label=text(b);b.label:SetAllPoints(b);b:SetScript('OnClick',action);return b end
local function invoke(self,key,...)local f=self.callbacks[key];if f then return f(...)end end
local function finite(v)return type(v)=='number' and v==v and math.abs(v)<100000 end
local points={CENTER=true,TOP=true,BOTTOM=true,LEFT=true,RIGHT=true,TOPLEFT=true,TOPRIGHT=true,BOTTOMLEFT=true,BOTTOMRIGHT=true}
function View:AnchorState()
 local a=self.prefs.offline.anchor
 return a and a.enabled and (a.shown and 'shown' or 'locked') or 'free'
end
function View:CanManipulate()
 return self:IsParityMode() and self:IsShown() and self:AnchorState()~='locked'
  and not (self.contract.design=='next' and self.contract.settings.next.size~='small')
end
function View:CycleAnchor()
 if not self.shown then return end
 if self.contract.design=='next' and self.contract.settings.next.size~='small' then return end
 self:StopManipulation()
 local state=self:AnchorState();local nextState={free='shown',shown='locked',locked='free'}
 state=nextState[state]
 invoke(self,'onPrefsChanged',{anchor={enabled=state~='free',shown=state=='shown'}})
end
function View:SavePosition()
 local win=self.window;local left,top=win:GetLeft(),win:GetTop()
 if not finite(left) or not finite(top)then return end
 local scale=win:GetEffectiveScale()/UIParent:GetEffectiveScale()
 local unit=self.contract.style.pixel.factor/win:GetEffectiveScale()
 local function snap(v)return math.floor(v/unit+.5)*unit end
 local right=left+win:GetWidth()/2>UIParent:GetWidth()/scale/2
 local upper=self.anchorDragging and top-win:GetHeight()/2>UIParent:GetHeight()/scale/2
 local point=(upper and 'TOP' or 'BOTTOM')..(right and 'RIGHT' or 'LEFT')
 local x=snap(left+(right and win:GetWidth() or 0));local y=snap(top-(upper and 0 or win:GetHeight()))
 local position={point=point,relativePoint='BOTTOMLEFT',x=x,y=y}
 self.prefs.offline.position=position
 win:ClearAllPoints();win:SetPoint(point,UIParent,'BOTTOMLEFT',x,y)
 return position
end
function View:AnchorDragged()
 local square=self.anchorSquare;local win=self.window
 local left,top=square:GetLeft(),square:GetTop()
 if not finite(left) or not finite(top)then return end
 local ratio=square:GetEffectiveScale()/UIParent:GetEffectiveScale()
 local side=(left+square:GetWidth()/2)*ratio<UIParent:GetWidth()/2 and 'LEFT' or 'RIGHT'
 local edge=(top-square:GetHeight()/2)*ratio<UIParent:GetHeight()/2 and 'BOTTOM' or 'TOP'
 local x=(left+(side=='RIGHT' and square:GetWidth() or 0))*ratio
 local y=(top-(edge=='BOTTOM' and square:GetHeight() or 0))*ratio
 local unit=self.contract.style.pixel.factor/UIParent:GetEffectiveScale()
 x=math.floor(x/unit+.5)*unit;y=math.floor(y/unit+.5)*unit
 local scale=win:GetEffectiveScale()/UIParent:GetEffectiveScale()
 local p={point=edge..side,relativePoint='BOTTOMLEFT',x=x/scale,y=y/scale}
 win:ClearAllPoints();win:SetPoint(p.point,UIParent,p.relativePoint,p.x,p.y)
 square.positionLabel:SetText(string.format('%dx %dy',x,y));self.anchorPosition=p;self:ClearTooltip()
end
function View:StartMove()
 if not self:CanManipulate() or self.sizing or self.moving or self.anchorDragging then return end
 self.transitions:Settle()
 self:ClearTooltip();self.moving=true;self.window:StartMoving();self.window:SetUserPlaced(false)
end
function View:CanResize()
 if not self:CanManipulate()then return false end
 return self.contract.design=='next' or self.contract.settings.classic.byView[self.display.selection.view].sizeMode=='window'
end
function View:StartResize(side)
 if not self:CanResize() or self.moving or self.sizing or self.anchorDragging then return end
 self.transitions:Settle()
 self:ClearTooltip();self.sizing=side
 self.resizeFrom={self.window:GetWidth(),self.window:GetHeight()}
 if self.contract.design=='next'then self.transitions:Grip(side,self.transitions.gripHover and self.transitions.gripHover[side])end
 local p=self.contract.design=='next' and self.nextPresenter
 local minW,minH
 if p then minW,minH=p:MinWidth(),p:MinHeight()
 else
  local classic=self.classicPresenter;local insets=self.contract.style.classic.bag.Insets or {}
  minW=(insets.Left or 0)+(insets.Right or 0)+28+math.max(260,classic.tabWidth)
  minH=classic.top+classic.bottom+100
 end
 local scale=self.window:GetEffectiveScale()/UIParent:GetEffectiveScale()
 self.window:SetResizeBounds(minW,minH,math.max(minW,UIParent:GetWidth()/scale),math.max(minH,UIParent:GetHeight()/scale))
 self.window:StartSizing(side=='LEFT' and 'BOTTOMLEFT' or 'BOTTOMRIGHT',true)
end
function View:StopManipulation()
 if self.anchorDragging then
  local square=self.anchorSquare;square:SetScript('OnUpdate',nil);square:StopMovingOrSizing();self:AnchorDragged()
  local p=self.anchorPosition;self.anchorDragging=nil;self.anchorPosition=nil
  if p then invoke(self,'onPrefsChanged',{position=p})end
  return
 end
 if not self.moving and not self.sizing then return end
 self.window:StopMovingOrSizing()
 self.resizeRendering=true
 local patch={}
 if self.sizing then
  local win=self.window;local w,h=win:GetWidth(),win:GetHeight()
  local from=self.resizeFrom
  if from and math.abs(w-from[1])<.5 and math.abs(h-from[2])<.5 then
   local side=self.sizing;self.sizing=nil;self.resizeFrom=nil;self.resizeSize=nil;self.resizeRendering=nil
   if self.contract.design=='next'then self.transitions:Grip(side,self.transitions.gripHover and self.transitions.gripHover[side])end
   return
  end
  if self.contract.design=='next'then self.transitions.pendingResize={from=self.transitions:Capture(),side=self.sizing}end
  if finite(w) and finite(h) and w>0 and h>0 then
   if self.contract.design=='next'then
    local snapped=self.nextPresenter:SnapWidth(w)
    if self.sizing=='LEFT'then
     local x,y=win:GetLeft()+w-snapped,win:GetTop();win:ClearAllPoints();win:SetPoint('TOPLEFT',UIParent,'BOTTOMLEFT',x,y)
    end
    w=snapped;win:SetWidth(w)
    if self.contract.settings.next.autosize then h=self.prefs.offline.size and self.prefs.offline.size.height end
   elseif self.contract.settings.classic.byView[self.display.selection.view].snapToContent then
    local p=self.classicPresenter;local i=self.contract.style.classic.bag.Insets or {};local horizontal=(i.Left or 0)+(i.Right or 0)+28
    w=math.min(w,math.max(horizontal+math.max(260,p.tabWidth),self.layout.width+horizontal))
    h=math.min(h,math.max(p.top+p.bottom+100,self.layout.height+p.top+p.bottom));win:SetSize(w,h)
   end
   patch.size={width=w,height=h}
  end
 end
 patch.position=self:SavePosition()
 self.moving,self.sizing,self.resizeFrom,self.resizeSize,self.resizeRendering=nil,nil,nil,nil,nil
 if self.contract.design=='next'then
  for side in pairs(self.grips or {})do self.transitions:Grip(side,self.transitions.gripHover and self.transitions.gripHover[side])end
 end
 invoke(self,'onPrefsChanged',patch)
end
function View:UpdateSearchMode()
 local c=self.contract;local edit=self.parityWidgets.search
 if not self.searchOverlay then
  local overlay=frame('Frame',UIParent);self.searchOverlay=overlay;overlay:Hide();overlay:SetFrameStrata('DIALOG');overlay:SetFrameLevel(2000);overlay:EnableMouse(true)
  overlay.fill=overlay:CreateTexture(nil,'BACKGROUND');overlay.fill:SetAllPoints(overlay)
 end
 local overlay=self.searchOverlay
 if c.settings.shared.inBagSearch then
  overlay:Hide();self.overlayOpen=false;return
 end
 local ratio=self.window:GetEffectiveScale()/UIParent:GetEffectiveScale()
 -- SearchBox:Create's 400x75 logical overlay, independently fitted; no native
 -- Search window constructor, search index, Enter-to-create-category or bag show.
 overlay:SetScale(math.min(ratio,UIParent:GetWidth()/400,UIParent:GetHeight()/75))
 overlay:SetSize(400,75);overlay:ClearAllPoints();overlay:SetPoint('CENTER',UIParent,'CENTER')
 local skin=c.style
 if skin.next then
  if overlay.nineSlice then overlay.nineSlice:Hide()end
  if overlay.searchBackdrop then overlay.searchBackdrop:Hide()end
  for _,t in pairs(overlay.overlayArt or {})do t:Hide()end
  overlay.fill:Hide();ns.OfflineStyle.Surface(overlay,skin.next.panel.Fill,skin)
 elseif ns.OfflineClassic then ns.OfflineClassic.PaintSearchOverlay(overlay,skin)end
 overlay:SetShown(self.overlayOpen==true and self.shown==true)
 if self.overlayOpen then
  edit:SetParent(overlay);edit:ClearAllPoints();edit:SetPoint('TOPLEFT',overlay,'TOPLEFT',10,0);edit:SetPoint('BOTTOMRIGHT',overlay,'BOTTOMRIGHT',-10,0);edit:Show()
  ns.OfflineStyle.Font(edit,skin.fonts.Search or skin.fonts.SearchText or skin.fonts.Body)
  edit.Instructions:SetText('Search saved bank');ns.OfflineStyle.Font(edit.Instructions,skin.fonts.Help or skin.fonts.Muted or skin.fonts.Body)
  edit.Instructions:ClearAllPoints();edit.Instructions:SetPoint('CENTER',edit,'CENTER')
  edit.clearButton:ClearAllPoints();edit.clearButton:SetPoint('RIGHT',edit,'RIGHT',-3,0)
  self:ClientSearchState()
 end
end
function View:CloseSearchOverlay()
 self.overlayOpen=false
 if self.searchOverlay then self.searchOverlay:Hide()end
 local edit=self.parityWidgets.search;edit:SetText('');edit:ClearFocus();self:ClientSearchState()
end
function View:ToggleSearch()
 if not self.shown then return end
 local edit=self.parityWidgets.search
 if self.contract.settings.shared.inBagSearch then
  if edit:HasFocus()then edit:ClearFocus()else edit:SetFocus()end
 else
  if self.overlayOpen then self:CloseSearchOverlay();return end
  self.overlayOpen=true;self:UpdateSearchMode();edit:SetFocus()
 end
 self:ClientSearchState()
end
function View:UpdateControls()
 self:UpdateSearchMode()
 local c=self.contract;local small=c.design~='next' or c.settings.next.size=='small'
 local locked=self:AnchorState()=='locked'
 self.window:SetResizable(self:CanResize());self.window:SetMovable(small and not locked)
 if not self.anchorSquare then
  local s=frame('Frame',self.window);self.anchorSquare=s;s:SetSize(72,72);s:SetFrameLevel(self.window:GetFrameLevel()+600);s:SetClampedToScreen(true);s:EnableMouse(true);s:SetMovable(true);s:RegisterForDrag('LeftButton')
  if ns.OfflineClassic then ns.OfflineClassic.Backdrop(s,{BgFile='Interface/Tooltips/UI-Tooltip-Background',EdgeFile='Interface/Tooltips/UI-Tooltip-Background',Tile=true,TileSize=16,EdgeSize=1,Insets={Left=1,Right=1,Top=1,Bottom=1},Color={48/255,168/255,1,1},BorderColor={0,0,0,1}},1)end
  s.label=text(s);s.label:SetPoint('TOP',s,'TOP',0,-4);s.label:SetWidth(72);s.label:SetText('Offline Bank');ns.OfflineStyle.Font(s.label,c.style.fonts.Body)
  s.positionLabel=text(s);s.positionLabel:SetPoint('BOTTOM',s,'BOTTOM',0,4);s.positionLabel:SetWidth(72);ns.OfflineStyle.Font(s.positionLabel,c.style.fonts.Body)
  s:SetScript('OnMouseDown',function(_,which)if which=='RightButton'then self:StopManipulation();invoke(self,'onPrefsChanged',{anchor={enabled=true,shown=false}})end end)
  s:SetScript('OnDragStart',function()
   if self:CanManipulate() and not self.moving and not self.sizing then
    self.anchorDragging=true;s:StartMoving();s:SetUserPlaced(false);s:SetScript('OnUpdate',function()self:AnchorDragged()end)
   end
  end)
  s:SetScript('OnDragStop',function()self:StopManipulation();self.anchorDragging=nil end)
 end
 if not self.anchorDragging then
  local point=self.prefs.offline.position and self.prefs.offline.position.point or 'BOTTOMLEFT'
  if point=='CENTER' or #point<7 then point='BOTTOMLEFT'end
  self.anchorSquare:ClearAllPoints();self.anchorSquare:SetPoint(point,self.window,point)
 end
 self.anchorSquare.positionLabel:SetText(string.format('%dx %dy',self.window:GetLeft() or 0,self.window:GetTop() or 0))
 self.anchorSquare:SetShown(small and self:AnchorState()=='shown')
 self.grips=self.grips or {}
 for _,side in ipairs({'LEFT','RIGHT'})do
  local g=self.grips[side]
  if not g then
   g=frame('Button',self.window);self.grips[side]=g;g:SetFrameLevel(self.window:GetFrameLevel()+600)
   g:SetScript('OnMouseDown',function(_,which)if which=='LeftButton' and not (IsShiftKeyDown and IsShiftKeyDown())then self:StartResize(side)end end)
   g:SetScript('OnMouseUp',function(_,which)
    if which~='LeftButton'then return end
    if self.sizing then self:StopManipulation()
    elseif self:CanResize() and IsShiftKeyDown and IsShiftKeyDown()then
     if self.contract.design=='next'then self.transitions:Settle();self.transitions.pendingReset={from=self.transitions:Capture(),side=side,saved=self.prefs.offline.size}end
     self.prefs.offline.size=nil;invoke(self,'onPrefsChanged',{})
    end
   end)
   g:SetScript('OnEnter',function()if self.contract.design=='next'then self.transitions:Grip(side,true)else g:SetAlpha(1)end end)
   g:SetScript('OnLeave',function()if self.contract.design=='next'then self.transitions:Grip(side,false)else g:SetAlpha(self.sizing==side and 1 or 0)end end)
  end
  local nextStyle=c.style.next and self.nextPresenter.primitives
  local fallback={Size=16,ShowOnHover=true,Normal={Texture=[[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]]},Highlight={Texture=[[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]]},Pushed={Texture=[[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]]}}
  local spec=nextStyle and c.style.next.small.Grip or c.style.classic.bag.Resize
  spec=type(spec)=='table' and spec or fallback
  g:ClearAllPoints()
  if nextStyle then
   nextStyle.pixel:Size(g,spec.Size,spec.Size);local point='BOTTOM'..side
   nextStyle.pixel:Point(g,point,self.nextPresenter.body,point,side=='LEFT' and spec.Inset or -spec.Inset,spec.Inset)
   for _,state in ipairs({'Normal','Highlight','Pushed'})do
    local art=spec[state];g['Set'..state..'Texture'](g,nextStyle.style:TexturePath(art.Texture));local t=g['Get'..state..'Texture'](g)
    nextStyle.style:Paint(t,art)
    if side=='LEFT'then local uv=art.TexCoords or {0,1,0,1};t:SetTexCoord(uv[2],uv[1],uv[3],uv[4])end
   end
  else
   local size=spec.Size or fallback.Size
   if type(size)=='table'then g:SetSize(size.Width,size.Height)else g:SetSize(size,size)end
   local apply=self.classicPresenter.primitives.apply
   apply:Points(g,spec.Points or {{Point='BOTTOMRIGHT'}},self.window)
   apply:ButtonStates(g,{Normal=spec.Normal or fallback.Normal,Highlight=spec.Highlight or fallback.Highlight,Pushed=spec.Pushed or fallback.Pushed})
  end
  g.gripRest=spec.ShowOnHover and 0 or 1
  if g.gripStamp~=c.revision.theme or g.gripDesign~=c.design then g:SetAlpha(g.gripRest);g.gripStamp=c.revision.theme;g.gripDesign=c.design end
  g:SetShown(self:CanResize() and (c.design=='next' or side=='RIGHT'))
 end
end
-- Frozen client InputBoxTemplates.lua:175–235, SearchBoxTemplate/ClearButtonMixin.
-- Owned boundaries only: no BagSearchBox index/CVar/container handlers.
function View:ClientSearchState()
 local edit=self.parityWidgets.search
 if not edit.clearButton then return end
 local active=edit:HasFocus() or edit:GetText()~=''
 edit.clearButton:SetShown(active)
 edit.searchIcon:SetVertexColor(active and 1 or .6,active and 1 or .6,active and 1 or .6)
 edit.Instructions:SetShown(edit:GetText()=='')
end
function View:BuildClientSearch()
 local edit=self.parityWidgets.search
 if not edit.searchIcon then edit.searchIcon=edit:CreateTexture(nil,'ARTWORK');edit.searchIcon:SetAtlas('common-search-magnifyingglass')end
 if not edit.Instructions then edit.Instructions=text(edit)end
 if not edit.clearButton then
  local clear=frame('Button',edit);edit.clearButton=clear
  clear:SetSize(17,17);clear:SetPoint('RIGHT',edit,'RIGHT',-3,0)
  clear.Icon=clear:CreateTexture(nil,'ARTWORK');clear.Icon:SetAtlas('common-search-clearbutton');clear.Icon:SetSize(10,10);clear.Icon:SetAlpha(.5);clear.Icon:SetPoint('TOPLEFT',clear,'TOPLEFT',3,-3)
  clear:SetScript('OnEnter',function()clear.Icon:SetAlpha(1)end)
  clear:SetScript('OnLeave',function()clear.Icon:SetAlpha(.5)end)
  clear:SetScript('OnMouseDown',function()clear.Icon:ClearAllPoints();clear.Icon:SetPoint('TOPLEFT',clear,'TOPLEFT',4,-4)end)
  clear:SetScript('OnMouseUp',function()clear.Icon:ClearAllPoints();clear.Icon:SetPoint('TOPLEFT',clear,'TOPLEFT',3,-3)end)
  clear:SetScript('OnClick',function()edit:SetText('');edit:ClearFocus();self:ClientSearchState()end)
 end
 self:ClientSearchState()
end
function View:IsShown()return self.shown==true end
function View:IsParityMode()return self.contract and self.contract.compatible==true end
View.IsParity=View.IsParityMode
function View:GetContract()return self.contract end
function View:ClearTooltip(button)
 local tip=self.tooltip
 if tip and tip:GetOwner() and (tip:GetOwner()==button or (not button and self.tooltipButton and tip:GetOwner()==self.tooltipButton))then tip:Hide()end
 if not button or self.tooltipButton==button then self.tooltipButton=nil end
end
function View:ReadContract()
 self.contract=ns.OfflineCompat.Read();return self.contract
end
function View:Show()
 if self.shown then return end
 self.transitions:WantOpen()
 self.closing=nil
 self.shown=true;self.restorePosition=true;self:ReadContract()
 self.stop=ns.OfflineCompat.Watch(function(contract)
  if not self.shown then return end
  if not contract.compatible then self:ClearTooltip()end
  self.contract=contract;invoke(self,'onPrefsChanged',{})
 end)
 self.window:Show();invoke(self,'onShow')
end
function View:RequestClose()
 if not self.shown or self.closing then return end
 if not self:IsParityMode()then return self:Hide()end
 if not self.window:IsShown()then return self:Hide()end
 local offset=self.transitions.offset or 0
 local alpha,sheen=self.window:GetAlpha(),self.transitions.sheenShown
 self.transitions.preparingFamily=self.transitions.CloseFamily and self.transitions:CloseFamily()
 self:StopManipulation();self:ResetLayoutMotion()
 self.shown=false;self.closing=true
 if self.stop then self.stop();self.stop=nil end
 self.overlayOpen=false;if self.searchOverlay then self.searchOverlay:Hide()end
 if self.anchorSquare then self.anchorSquare:Hide()end
 if self.nextPresenter then self.nextPresenter:StopInput()end
 if self.classicPresenter then self.classicPresenter.dragging=nil;self.classicPresenter.scrollThumb:SetScript('OnUpdate',nil)end
 self:ClearTooltip();self.menu:Hide();self.widgets.search:ClearFocus()
 self.transitions.closeAlpha,self.transitions.closeSheen=alpha,sheen
 self.transitions:Close(offset)
 self.transitions.preparingFamily=nil
end
function View:Hide()
 if not self.shown and not self.closing then
  if self.transitions.tail then self.transitions:Cancel(false)end
  return
 end
 self.closing=nil
 self:StopManipulation()
 self.transitions:Cancel(false)
 self:ResetLayoutMotion()
 self.shown=false;if self.stop then self.stop();self.stop=nil end
 self.overlayOpen=false;if self.searchOverlay then self.searchOverlay:Hide()end
 if self.anchorSquare then self.anchorSquare:Hide()end
 if self.nextPresenter then self.nextPresenter:StopInput()end
 if self.classicPresenter then self.classicPresenter:Deactivate()end
 self:ClearTooltip();self.menu:Hide();self.widgets.search:ClearFocus();self.window:Hide()
 if self.fallback then self.fallback:Hide()end
 invoke(self,'onClose')
end
function View:PrepareFallbackSearch(query)
 if not self.fallback then
  -- Legacy standalone contracts remain unchanged when the new modules are absent.
  -- Explicit factory isolation prevents cold getters/hooks/registry retention.
  if ns.Theme then ns.Theme.nativeFollowingDisabled=true end
  self.fallback=ns.UI.Create({OnShow=function()invoke(self,'onShow')end,OnQuery=function(q,c,s)
   if not self.settingFallbackSearch then invoke(self,'onFallbackQuery',q,c,s)end
  end,OnView=function()invoke(self,'onPrefsChanged',{})end},self.prefs,{isolated=true})
  local win=self.fallback.window or self.fallback.frame
  if win then win:HookScript('OnHide',function()if self.shown and not self.switching then self:Hide()end end)end
 end
 local edit=self.fallback.widgets.search
 query=query or ''
 if edit:GetText()~=query then
  self.settingFallbackSearch=true;edit:SetText(query);self.settingFallbackSearch=nil
 end
end
function View:Fallback(snapshot,rows,total,context)
 self:ResetLayoutMotion()
 self.overlayOpen=false;if self.searchOverlay then self.searchOverlay:Hide()end
 self.parityWidgets.search:ClearFocus();self.menu:Hide()
 if self.anchorDragging then self.anchorSquare:SetScript('OnUpdate',nil);self.anchorSquare:StopMovingOrSizing();self.anchorDragging,self.anchorPosition=nil,nil end
 if self.moving or self.sizing then self.window:StopMovingOrSizing();self.moving,self.sizing,self.resizeFrom,self.resizeSize=nil,nil,nil,nil end
 if self.nextPresenter then self.nextPresenter:StopInput()end
 if self.classicPresenter then self.classicPresenter:Deactivate()end
 self.switching=true;self.window:Hide();self.switching=false
 self:PrepareFallbackSearch(self.prefs.standaloneSearch or '')
 self.switching=true
 if self.shown then self.fallback:Show()end
 self.fallback:Render(snapshot,rows,total,context)
 local status=self.fallback.widgets.status
 if status then status:SetText('Non-parity standalone: '..(self.contract.reason and self.contract.reason.code or 'unavailable'))end
 self.widgets=self.fallback.widgets;self.switching=false
end
function View:PreparePosition()
 local mode=self.contract.design..':'..(self.contract.design=='next' and self.contract.settings.next.size or self.prefs.offline.view)
 if self.restorePosition or self.positionMode~=mode then
  local p=self.prefs.offline.position
  self.window:ClearAllPoints()
  if p then self.window:SetPoint(p.point,UIParent,p.relativePoint or p.point,p.x,p.y)else self.window:SetPoint('CENTER',UIParent,'CENTER')end
  self.restorePosition=nil;self.positionMode=mode
 end
end
function View:ResetLayoutMotion()
 if self.nextPresenter then self.nextPresenter:StopHeaderEffects();self.nextPresenter:StopAmbient()end
 if self.transitions then self.transitions:Cancel(false,self.shown)end
 if self.motion then self.motion:Cancel()end
 if self.retainedLayout then ns.OfflineLayout.Reset(self.retainedLayout)end
 for _,b in ipairs(self.cells)do b:SetAlpha(1)end
 self.motionSectionKeys=nil;self.motionOffset=nil
end
function View:Render(snapshot,rows,total,context)
 context=context or {};if context.contract then self.contract=context.contract end
 if not self:IsParityMode() then return self:Fallback(snapshot,rows,total,context)end
 self.transitions:BeforeRender()
 self.switching=true;if self.fallback then self.fallback:Hide()end;self.switching=false
 self.widgets=self.parityWidgets
 self:PreparePosition()
 if self.shown then self.window:Show()end
 self.display=context.display;assert(self.display,'parity display contract required')
 local c,d=self.contract,self.display;local skin,settings=c.style,c.settings;local p=self.prefs.offline
 self.retainedLayout=self.retainedLayout or {}
 if self.layoutCharacter~=snapshot.character then self:ResetLayoutMotion();self.layoutCharacter=snapshot.character end
 self.retainedLayout.visible=self.shown==true
 if ns.OfflineLayout.Begin(self.retainedLayout,d,c) then
  if self.transitions.active then
   local opening=self.transitions.pendingOpen;self.transitions:Settle();self.transitions.pendingOpen=opening
  end
  if self.nextPresenter then self.nextPresenter.scrollbar:StopFade(true)end
  self.motion:Cancel();self.motionSectionKeys=nil;self.motionOffset=nil
 end
 d=ns.OfflineLayout.History(self.retainedLayout,d,c,false,context.universe)
 self.display=d
 local nextDesign=c.design=='next';local l=skin.layout
 self.settingSearch=true
 if self.widgets.search:GetText()~=(p.search or '')then self.widgets.search:SetText(p.search or '')end
 self.settingSearch=false
 if nextDesign and ns.OfflineNext then
  if self.classicPresenter then self.classicPresenter:Deactivate()end
  if not self.nextPresenter then self.nextPresenter=ns.OfflineNext.Create(self,c)end
  self.widgets=self.parityWidgets
  local messages={}
  for _,notice in ipairs(d.notices)do messages[#messages+1]=notice.message end
  messages[#messages+1]='Offline saved snapshot: no transfers, live sorting, money or shared organization edits.'
  messages[#messages+1]='Free space/capacity unavailable from cache placeholders. Gear, upgrades, binding and recency overlays require saved evidence; missing values are not false or zero.'
  if not c.settings.shared.inBagSearch then messages[#messages+1]='In-bag search disabled: Search in the owned menu opens an offline-only overlay.'end
  messages[#messages+1]='Source-derived owned presentation; native visual/client acceptance remains unverified.'
  for _,path in ipairs(ns.OfflineStyle.Unsupported(skin))do messages[#messages+1]='Unsupported presentation: '..path end
  self.widgets.notice:SetText(table.concat(messages,'\n'))
  self.nextPresenter:Render(d,c)
  self.transitions:AfterRender()
  return
 end
 if self.nextPresenter then self.nextPresenter:Deactivate()end
 if not nextDesign and ns.OfflineClassic then
  if not self.classicPresenter then self.classicPresenter=ns.OfflineClassic.Create(self,c)end
  self.classicPresenter:Render(d,c);self.transitions:AfterRender();return
 end

 local classic=settings.classic.byView[d.selection.view];local insets=not nextDesign and skin.classic.bag.Insets or {}
 local pad=nextDesign and l.pad or insets.Left or 6
 local top=nextDesign and l.contentTop or (insets.Top or 42)+(settings.shared.inBagSearch and 20 or 0)
 local footer=nextDesign and l.footer or 26
 local scale=nextDesign and (settings.next.size=='small' and settings.next.bagScale/100 or 1) or classic.scale/100
 self.window:SetScale(scale)
 local screenW,screenH=UIParent:GetWidth()/scale,UIParent:GetHeight()/scale
 local nominal=nextDesign and l.width or classic.width
 local width=math.max(80,math.min(p.size and p.size.width or nominal,screenW))
 local contentWidth=math.max(1,width-(nextDesign and (l.feather+l.pad*2+l.gutter+l.rail) or ((insets.Left or 6)+(insets.Right or 6))))
 self.contentWidth=contentWidth
 local widths={};for _,s in ipairs(d.sections)do
  self.measure:SetText(s.title..' '..s.cellCount);ns.OfflineStyle.Font(self.measure,skin.fonts.Section or skin.fonts.Body)
  widths[s.key]=self.measure.GetStringWidth and self.measure:GetStringWidth() or 60
 end
 self.layout=ns.OfflineLayout.Build(d,c,contentWidth,widths)
 local height=p.size and p.size.height or (nextDesign and (settings.next.size=='small' and settings.next.autosize and self.layout.height+top+footer or screenH) or (classic.sizeMode=='content' and self.layout.height+top+footer or classic.height))
 height=math.max(math.min(top+footer+1,screenH),math.min(height,screenH))
 self.window:SetSize(width,height)
 local x0=nextDesign and l.feather+pad+(l.rail or 0) or pad
 box(self.body,self.window,x0,top,contentWidth,math.max(1,height-top-footer))
 self.body:SetClipsChildren(true)
 local titleFont=skin.fonts.Title or skin.fonts.Body
 ns.OfflineStyle.Font(self.widgets.title,titleFont);self.widgets.title:SetText('BetterBank — Offline saved snapshot')
 box(self.widgets.title,self.window,x0+(nextDesign and l.titleInset or 0),nextDesign and l.titleTop or 10,math.max(10,contentWidth-80),nextDesign and 30 or 20)
 local searchTop=nextDesign and l.searchTop or 30;local searchHeight=nextDesign and l.searchHeight or 20
 box(self.widgets.search,self.window,x0,searchTop,math.max(10,contentWidth),searchHeight)
 ns.OfflineStyle.Font(self.widgets.search,skin.fonts.SearchText or skin.fonts.Body)
 self.settingSearch=true;if self.widgets.search:GetText()~=(p.search or '')then self.widgets.search:SetText(p.search or '')end;self.settingSearch=false
 local size=nextDesign and l.headerButton or 20;local gap=nextDesign and l.headerButtonGap or 4
 for i,key in ipairs({'close','settings','mode','category'})do local b=self.widgets[key];box(b,self.window,width-pad-i*(size+gap),nextDesign and l.headerButtonTop or 5,size,size);ns.OfflineStyle.Font(b.label,skin.fonts.Tab or skin.fonts.Body)end
 box(self.widgets.footer,self.window,x0,height-footer+4,contentWidth,16);ns.OfflineStyle.Font(self.widgets.footer,skin.fonts.Footer or skin.fonts.Body)
 local counts=d.counts
 self.widgets.footer:SetText(string.format('%d bank units · %d selected · %d drawn units / %d cells · %d matched roots / %d unknown',counts.snapshotUnits,counts.selectedUnits,counts.visibleUnits,counts.drawnCells,counts.matchedVirtualStacks,counts.unknownVirtualStacks))
 local messages={};for _,notice in ipairs(d.notices)do messages[#messages+1]=notice.message end
 messages[#messages+1]='Offline: no transfers, physical sort, live overlays or money. Shared organization: Settings.'
 messages[#messages+1]='Presentation incomplete: native materials/header art, anchor/resize controls, transition motion and full-size fitting are not yet source-equivalent.'
 for _,path in ipairs(ns.OfflineStyle.Unsupported(skin))do messages[#messages+1]='Unsupported presentation: '..path end
 self.widgets.notice:SetText(table.concat(messages,'\n'))
 ns.OfflineStyle.Font(self.widgets.notice,skin.fonts.Help or skin.fonts.Muted or skin.fonts.Body)
 -- A separate owned notice tooltip keeps the full limitations readable without changing native layout.
 self.widgets.status:SetText((d.stale and 'Stale · ' or '')..d.status..' · incomplete presentation (?)')
 box(self.widgets.status,self.window,x0,height-18,contentWidth,16);ns.OfflineStyle.Font(self.widgets.status,skin.fonts.Footer or skin.fonts.Body)
 if nextDesign then
  ns.OfflineStyle.Surface(self.window,skin.next.panel.Fill,skin);ns.OfflineStyle.Surface(self.widgets.search,skin.next.search.Fill,skin)
 else
  local b=skin.classic.bag.Backdrop
  if b then ns.OfflineStyle.Surface(self.window,{Color=b.Color or {0,0,0,.9}},skin)end
 end
 self:DrawTabs();self:RenderVisible()
end
function View:RefreshCellBinding(button)
 if not button.bindingLocal then return end
 local binding=table.concat({button.bindingLocal,self.body:GetLeft() or '',self.body:GetTop() or '',self.body:GetEffectiveScale()},':')
 if button.binding~=binding then self:ClearTooltip(button)end
 button.binding=binding
end
function View:RenderVisible()
 if not self.layout then return end
 local height=self.body:GetHeight()
 self.offset=ns.OfflineLayout.Clamp(self.offset or 0,self.layout.height,height)
 local motion=self.motion.motion
 self.motionRoot=self.motionRoot or {frame=self.body}
 local nextDesign=self.contract.design=='next'
 local animate=self.shown and not self.sizing and (nextDesign or self.contract.settings.shared.animateItemMovement)
 if self.motionOffset~=self.offset then
  motion:Forget(self.motionRoot)
  for s in pairs(self.motion.cascades)do self.motion:ReleaseSection(s)end
 end
 self.motionOffset=self.offset
 if animate then
  local spec=nextDesign and self.contract.style.next.motion
  motion:BeginPass(self.motionRoot,spec and spec.Time.Interaction or .3,spec and self.contract.settings.next.animation.stopMotion and spec.StopMotion or nil)
 else motion:Forget(self.motionRoot)end
 self.updatingScroll=true;self.scroll:SetMinMaxValues(0,math.max(0,self.layout.height-height));self.scroll:SetValue(self.offset);self.updatingScroll=false
 local skin=self.contract.style;local index={};for _,item in ipairs(self.display.items)do index[item.key]=item end
 local headers=ns.OfflineLayout.Visible(self.layout.sections,self.offset,height)
 if self.nextPresenter and self.contract.design=='next' then self.nextPresenter:DrawSections(headers);headers={}end
 if self.classicPresenter and self.contract.design=='classic' then self.classicPresenter:DrawSections(headers);headers={}end
 for i,s in ipairs(headers)do
  local t=self.headers[i];if not t then t=text(self.body);self.headers[i]=t end
  box(t,self.body,s.x,s.y-self.offset,s.width,s.header or 20);ns.OfflineStyle.Font(t,skin.fonts.Section or skin.fonts.Body)
  t:SetText(s.source.title..'  '..s.source.cellCount);t:Show()
 end
 for i=#headers+1,#self.headers do self.headers[i]:Hide()end
 local empties={};for _,e in ipairs(self.display.emptySlots)do empties[e.key]=e end
 local entries=ns.OfflineLayout.Visible(self.layout.cells,self.offset,height)
 for i,e in ipairs(entries)do
  local b=self.cells[i];if not b then b=self:NewCell();self.cells[i]=b end
  local item=index[e.key]
  b.bindingLocal=table.concat({e.key,item and (item.variantKey or item.link or tostring(item.itemID)) or 'empty',item and item.count or 0,e.x,e.y-self.offset,e.width,e.height},':')
  if not ((self.nextPresenter and self.nextPresenter.rendering) or (self.classicPresenter and self.classicPresenter.rendering)) then self:RefreshCellBinding(b)end
  b.item=item;b.empty=empties[e.key]
  local section=nextDesign and self.nextPresenter and self.nextPresenter.sections[e.sectionKey]
  b.section=section
  local parent,x,y=self.body,e.x,-(e.y-self.offset)
  if section then parent=section.cells;x=e.x-section.box.x;y=-(e.y-section.box.y-section.box.header)end
  b:SetParent(parent);b:SetSize(e.width,e.height)
  -- A complete saved variant is a visual identity, never a fabricated native itemHash.
  motion:Place(b,parent,x,y,item and (item.variantKey or item.link or item.key) or motion.NOTHING)
  b.icon:SetTexture(item and item.icon or (b.empty and b.empty.knowledge=='verified-empty' and 'Interface\\Buttons\\UI-EmptySlot' or 'Interface\\Icons\\INV_Misc_QuestionMark'));b.icon:SetAllPoints(b)
  b.count:SetText(item and item.count>1 and tostring(item.count) or '');ns.OfflineStyle.Font(b.count,skin.fonts.Stack or skin.fonts.Body)
  b.count:ClearAllPoints();local unit=skin.pixel.factor/skin.pixel.effectiveScale;local offset=.25*unit
  b.count:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',offset,offset)
  -- Native search misses use the client overlay, not inherited cell opacity.
  b:SetAlpha(1)
  b.icon:SetDesaturated(item and item.searchState=='unknown' or false)
  local color=item and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
  b.border:SetColorTexture(color and color.r or .3,color and color.g or .3,color and color.b or .3,1)
  b.border:SetAllPoints(b);b.border:Show();b.icon:SetTexCoord(0,1,0,1);b.icon:ClearAllPoints();b.icon:SetPoint('TOPLEFT',b,'TOPLEFT',1,-1);b.icon:SetPoint('BOTTOMRIGHT',b,'BOTTOMRIGHT',-1,1)
  if self.classicPresenter and self.contract.design=='classic' then self.classicPresenter:StyleCell(b,item)
  elseif self.nextPresenter and nextDesign then self.nextPresenter:StyleCell(b,item)end
  -- Unknown evidence keeps its state/warning, but only confirmed matches stay highlighted.
  b.searchMissOverlay:SetShown(item and (item.searchState=='no-match' or item.searchState=='unknown') or false)
  b:Show()
 end
 for i=#entries+1,#self.cells do local b=self.cells[i];self:ClearTooltip(b);b.item=nil;b.empty=nil;b.binding=nil;b.bindingLocal=nil;b:Hide()end
 motion:EndPass()
 for b in pairs(motion.moves)do self:ClearTooltip(b)end
 if nextDesign and self.nextPresenter then self.nextPresenter:CascadeVisible()end
 if self.nextPresenter and self.contract.design=='next' then self.nextPresenter:UpdateScroll()end
 if self.classicPresenter and self.contract.design=='classic' then self.classicPresenter:UpdateScroll()end
end
function View:NewCell()
 local b=frame('Button',self.body);b.border=b:CreateTexture(nil,'BACKGROUND');b.icon=b:CreateTexture(nil,'ARTWORK');b.count=text(b)
 -- Forever Retail-fork ItemButtonMixin uses ItemContextOverlay: black 80%, OVERLAY 5.
 -- Keep the owned cell passive; do not inherit native item-button lifecycle/actions.
 b.searchMissOverlay=b:CreateTexture(nil,'OVERLAY',nil,5)
 b.searchMissOverlay:SetColorTexture(0,0,0,.8);b.searchMissOverlay:SetAllPoints(b);b.searchMissOverlay:Hide()
 b:RegisterForClicks('LeftButtonUp','RightButtonUp')
 b:SetScript('OnEnter',function()
  if not self.shown or self.transitions.active then return end
  local item=b.item;local tip=self.tooltip;if not tip then return end
  if not item then
   if b.empty then tip:SetOwner(b,'ANCHOR_RIGHT');tip:ClearLines();tip:AddLine(b.empty.knowledge=='verified-empty' and 'Verified cached empty position' or 'Cached placeholder — occupancy unknown');tip:Show();self.tooltipButton=b end
   return
  end
  if not item.link then return end
  tip:SetOwner(b,'ANCHOR_RIGHT');tip:SetHyperlink(item.link);tip:AddLine('Offline saved snapshot — no inventory actions')
  for _,location in ipairs(item.locations)do tip:AddLine('Cached slot '..location.slotIndex..' · '..location.count)end
  tip:Show();self.tooltipButton=b
 end)
 b:SetScript('OnLeave',function()self:ClearTooltip(b)end)
 b:SetScript('OnClick',function(_,which)
  if not self.shown then return end
  local item=b.item;if not item or not item.link then return end
  if type(IsShiftKeyDown)=='function' and IsShiftKeyDown() and type(ChatEdit_InsertLink)=='function' then ChatEdit_InsertLink(item.link)
  elseif which=='LeftButton' and type(IsControlKeyDown)=='function' and IsControlKeyDown() and type(DressUpItemLink)=='function' then DressUpItemLink(item.link)end
 end)
 return b
end
function View:DrawTabs()
 if self.classicPresenter and self.contract.design=='classic' then return self.classicPresenter:DrawTabs()end
 if self.nextPresenter and self.contract.design=='next' then return self.nextPresenter:DrawTabs(self.display)end
 local d=self.display;local p=self.prefs.offline;local list=p.tabMode=='cache-tabs' and d.tabs or d.groups
 self.tabChoices={{label='All',key=false}};for _,v in ipairs(list)do self.tabChoices[#self.tabChoices+1]=v end
 local l=self.contract.style.layout;local size=l and l.tabHeight or 24;local gap=l and l.tabSpacing or 4
 -- Owned rail scrolls in rows; tiny viewports retain every target's reachability.
 self.rail:SetSize(l and l.tabMaxWidth or 150,math.max(1,self.body:GetHeight()));self.rail:ClearAllPoints();self.rail:SetPoint('TOPLEFT',self.window,'TOPRIGHT',gap,-(l and l.contentTop or 62))
 self.railRow=size+gap;self.railOffset=math.max(0,math.min(self.railOffset or 0,math.max(0,#self.tabChoices-math.max(1,math.floor(self.rail:GetHeight()/self.railRow)))))
 local visible=math.max(1,math.floor(self.rail:GetHeight()/self.railRow))
 for i=1,visible do local v=self.tabChoices[i+self.railOffset];local b=self.tabButtons[i]
  if v then
   if not b then b=button(self.rail,function(cell)local key=cell.target.key or nil;if self.prefs.offline.tabMode=='cache-tabs' then invoke(self,'onTab',key)else invoke(self,'onGroup',key)end end);self.tabButtons[i]=b end
   b.target=v;b.label:SetText(v.label);ns.OfflineStyle.Font(b.label,self.contract.style.fonts.Tab or self.contract.style.fonts.Body);box(b,self.rail,0,(i-1)*self.railRow,self.rail:GetWidth(),size);b:Show()
  elseif b then b.target=nil;b:Hide()end
 end
 for i=visible+1,#self.tabButtons do self.tabButtons[i].target=nil;self.tabButtons[i]:Hide()end
end
function View:RequestSettings()
 if not self.shown then return end
 if invoke(self,'onSettings')==false then
  self.widgets.status:SetText('Settings unavailable — BetterBags public settings helper is not ready')
  self.widgets.notice:SetText(self.widgets.notice:GetText()..'\nSettings unavailable: no native bank or alternate settings initialization is attempted.')
 end
end
function View:OpenControls()
 if not self.shown then return end
 self.menuKind='controls';self.menuChoices={
  {label='Categories…',action='categories'},
  {label='Display order…',action='sort-menu'},
  {label='Search saved bank',action='search'},
  {label=({free='Show Bag Anchor',shown='Lock Bag',locked='Unlock Bag'})[self:AnchorState()],action='anchor'},
  {label='Groups / cache tabs (local)',action='mode'},
  {label='BetterBags settings…',action='settings'},
  {label='Offline help / limitations…',action='help'},
  {label='Transfers — Offline unavailable',disabled=true,reason='No inventory actions are available from saved data.'},
 }
 self.menuOffset=0;self.menu:Show();self:DrawMenu()
end
function View:OpenSort()
 if not self.shown then return end
 self.menuKind='sort';self.menuChoices={
  {label='Display order: BetterBags settings…',action='settings'},
  {label='Physical bank sort — Offline unavailable',action='physical-sort',disabled=true,reason='Offline: physical slot sorting requires the real bank; no native sort call is made.'},
 }
 self.menuOffset=0;self.menu:Show();self:DrawMenu()
end
function View:OpenHelp()
 if not self.shown then return end
 self.menuKind='help';self.menuChoices={
  {label='Saved current-character bank only',disabled=true,reason='Visit the real bank to refresh the cache.'},
  {label='Search decorates; it never hides slots',disabled=true,reason='Dim = no match; desaturated = unknown. Invalid queries keep all browsing targets.'},
  {label='Money, capacity and live overlays may be unavailable',disabled=true,reason='No missing value is treated as zero or false.'},
  {label='Shared appearance / display order: Settings…',action='settings'},
 }
 self.menuOffset=0;self.menu:Show();self:DrawMenu()
end
function View:MenuAction(choice)
 if choice.disabled then return end
 if not choice.action then return invoke(self,'onCategory',choice.value or nil)end
 local a=choice.action
 if a=='controls'then self:OpenControls()
 elseif a=='categories'then self:OpenCategories()
 elseif a=='sort-menu'then self:OpenSort()
 elseif a=='settings'then self:RequestSettings()
 elseif a=='anchor'then self:CycleAnchor()
 elseif a=='search'then self:ToggleSearch()
 elseif a=='help'then self:OpenHelp()
 elseif a=='mode'then invoke(self,'onTabMode',self.prefs.offline.tabMode=='groups' and 'cache-tabs' or 'groups')end
end
function View:OpenCategories()
 if not self.shown then return end
 local choices={{label='All categories',value=false}};for _,s in ipairs(self.display.sections)do if s.source then s=s.source end;if s.categoryKey then choices[#choices+1]={label=s.title,value={kind='category',name=s.categoryKey}}end end
 self.menuKind='category';self.menuChoices=choices;self.menuOffset=0;self.menu:Show();self:DrawMenu()
end
function View:DrawMenu()
 local primitives=self.contract.design=='next' and self.nextPresenter.primitives
 local look=primitives and self.contract.style.next.controls.Menu
 local rowHeight=look and look.ItemHeight or 24
 local ratio=self.window:GetEffectiveScale()/UIParent:GetEffectiveScale()
 self.menu:SetScale(math.min(ratio,UIParent:GetWidth()/190,UIParent:GetHeight()/(rowHeight+6)))
 local factor=UIParent:GetEffectiveScale()/self.menu:GetEffectiveScale()
 local height,width=UIParent:GetHeight()*factor,UIParent:GetWidth()*factor
 local rows=math.max(1,math.min(10,math.floor((height-6)/rowHeight)))
 local category=self.menuKind=='category' or self.menuKind==nil
 local columns=category and math.max(1,math.min(4,math.floor(width/180))) or 1
 local visible=rows*columns;self.menuRows=rows;self.menuVisible=visible
 self.menu:SetSize(columns*180,rows*rowHeight);self.menu:ClearAllPoints();self.menu:SetPoint('CENTER',UIParent,'CENTER')
 if not self.menu.fill then self.menu.fill=self.menu:CreateTexture(nil,'BACKGROUND');self.menu.fill:SetAllPoints(self.menu)end
 if primitives then
  if self.menu.nineSlice then self.menu.nineSlice:Hide()end
  if self.menu.searchBackdrop then self.menu.searchBackdrop:Hide()end
  for _,t in pairs(self.menu.overlayArt or {})do t:Hide()end
  self.menu.fill:SetAllPoints(self.menu);primitives.controls:Paint(self.menu.fill,look.Fill)
  if not self.menu.border then self.menu.border=self.menu:CreateTexture(nil,'BORDER');self.menu.border:SetAllPoints(self.menu);self.menu.edge=primitives.controls:CreateEdge(self.menu)end
  primitives.controls:Paint(self.menu.border,look.Border);primitives.controls:PaintEdge(self.menu.edge,look.Edge)
 elseif ns.OfflineClassic then
  if self.menu.border then self.menu.border:Hide();self.nextPresenter.primitives.controls:PaintEdge(self.menu.edge,nil)end
  ns.OfflineClassic.PaintSearchOverlay(self.menu,self.contract.style)
 end
 self.menuOffset=math.max(0,math.min(self.menuOffset or 0,math.max(0,#self.menuChoices-visible)))
 for i=1,visible do local choice=self.menuChoices[i+self.menuOffset];local b=self.menuButtons[i]
  if choice then
   if not b then
    b=button(self.menu,function(cell)
     local target=cell.target
     if not self.menu:IsShown() or not cell:IsShown() or not target or target.disabled then return end
     self.menu:Hide();self:MenuAction(target)
    end);self.menuButtons[i]=b
    b:SetScript('OnEnter',function(cell)
     local target=cell.target;if not target or not self.tooltip then return end
     self.tooltip:SetOwner(cell,'ANCHOR_RIGHT');self.tooltip:ClearLines();self.tooltip:AddLine(target.label)
     if target.reason then self.tooltip:AddLine(target.reason)end
     self.tooltip:Show();self.tooltipButton=cell
    end)
    b:SetScript('OnLeave',function(cell)self:ClearTooltip(cell)end)
   end
   b.target=choice;b:SetEnabled(not choice.disabled);b.label:SetText(choice.label)
   if look then primitives.style:SetFont(b.label,choice.disabled and (look.DisabledFont or look.Font) or look.Font)
   else ns.OfflineStyle.Font(b.label,self.contract.style.fonts.Tab or self.contract.style.fonts.Body)end
   box(b,self.menu,math.floor((i-1)/rows)*180,(i-1)%rows*rowHeight,180,rowHeight)
   b.label:ClearAllPoints();b.label:SetPoint('LEFT',b,'LEFT',6,0);b.label:SetWidth(168);b.label:SetHeight(rowHeight);b.label:SetWordWrap(false)
   b:Show()
  elseif b then b.target=nil;b:Hide()end
 end
 for i=visible+1,#self.menuButtons do self.menuButtons[i].target=nil;self.menuButtons[i]:Hide()end
end
function OfflineUI.Create(callbacks,prefs)
 prefs.offline=type(prefs.offline)=='table' and prefs.offline or {}
 local saved=prefs.offline
 if type(saved.anchor)~='table' or type(saved.anchor.enabled)~='boolean' or type(saved.anchor.shown)~='boolean'then saved.anchor={enabled=false,shown=false}end
 if type(saved.size)~='table' or not finite(saved.size.width) or saved.size.width<=0 or (saved.size.height~=nil and (not finite(saved.size.height) or saved.size.height<=0))then saved.size=nil end
 local function position(p)
  return type(p)=='table' and points[p.point] and (p.relativePoint==nil or points[p.relativePoint]) and finite(p.x) and finite(p.y)
 end
 if not position(saved.position)then saved.position=nil end
 -- One-time owned migration, never a native profile read or write. Keep legacy
 -- fallback bytes and preserve the independently anchored relative point.
 if saved.geometryVersion~=1 then
  if not saved.position and position(prefs.position)then
   local old=prefs.position;saved.position={point=old.point,relativePoint=old.relativePoint or old.point,x=old.x,y=old.y}
  end
  saved.geometryVersion=1
 end
 local self=setmetatable({prefs=prefs,callbacks=callbacks or {},cells={},headers={},tabButtons={},menuButtons={},offset=0},View)
 self:ReadContract();local c=self.contract;local p=prefs.offline
 if p.tabMode~='groups' and p.tabMode~='cache-tabs' then p.tabMode=c.compatible and c.settings.tabs.showBankTabs and 'cache-tabs' or 'groups'end
 if p.view~=2 and p.view~=4 then p.view=c.compatible and c.settings.view or 2 end
 if type(p.search)~='string' then p.search=''end
 self.window=frame('Frame',UIParent,'BankInfoOfflineWindow');self.window:Hide();self.window:SetPoint('CENTER',UIParent,'CENTER');self.window:SetFrameStrata('DIALOG')
 self.motion=ns.OfflineMotion.Create(self.window)
 self.transitions=ns.OfflineTransitions.Create(self)
 self.motion.motion.beforeMove=function(moving)
  local b=self.tooltipButton
  if b and (b==moving or b.section and b.section.frame==moving)then self:ClearTooltip(b)end
 end
 self.window:SetClampedToScreen(true);self.window:SetMovable(true);self.window:EnableMouse(true);self.window:RegisterForDrag('LeftButton')
 self.window:SetScript('OnDragStart',function()self:StartMove()end)
 self.window:SetScript('OnDragStop',function()self:StopManipulation()end)
 self.window:SetScript('OnSizeChanged',function(_,w,h)
  if self.sizing and not self.resizeRendering then
   self.resizeRendering=true;self.resizeSize={width=w,height=h};invoke(self,'onPrefsChanged',{});self.resizeRendering=nil
  end
 end)
 if p.position then self.window:ClearAllPoints();self.window:SetPoint(p.position.point,UIParent,p.position.relativePoint or p.position.point,p.position.x,p.position.y)end
 self.window:SetScript('OnHide',function()if not self.switching then self:Hide()end end)
 self.window:EnableKeyboard(true);self.window:SetPropagateKeyboardInput(true)
 self.window:SetScript('OnKeyDown',function(_,key)
  self.window:SetPropagateKeyboardInput(key~='ESCAPE')
  if key=='ESCAPE'then if self.menu:IsShown()then self.menu:Hide()elseif self.overlayOpen then self:CloseSearchOverlay()else self:Hide()end end
 end)
 UISpecialFrames[#UISpecialFrames+1]='BankInfoOfflineWindow'
 self.body=frame('Frame',self.window);self.body:EnableMouseWheel(true)
 self.body:SetScript('OnMouseWheel',function(_,delta)if not self.shown then return end;self.offset=self.offset-delta*math.max(1,math.min(self.body:GetHeight(),(self.contract.style.layout and self.contract.style.layout.icon or 37)*3));self:RenderVisible()end)
 self.scroll=frame('Slider',self.window);self.scroll:SetPoint('TOPLEFT',self.body,'TOPRIGHT',4,0);self.scroll:SetSize(10,100);self.scroll:SetOrientation('VERTICAL');self.scroll:SetValueStep(0);self.scroll:SetObeyStepOnDrag(false);self.scroll:SetThumbTexture('Interface\\Buttons\\WHITE8X8')
 self.scroll:SetScript('OnValueChanged',function(_,v)if not self.updatingScroll then self.offset=v;self:RenderVisible()end end)
 self.widgets={title=text(self.window),footer=text(self.window),notice=text(self.window),status=text(self.window)};self.parityWidgets=self.widgets
 self.widgets.notice:Hide();self.measure=text(self.window);self.measure:Hide()
 self.widgets.search=frame('EditBox',self.window);self.widgets.search:SetAutoFocus(false)
 self:BuildClientSearch()
 self.widgets.search:SetScript('OnTextChanged',function(edit)self:ClientSearchState();if self.shown and not self.settingSearch then self.offset=0;invoke(self,'onSearch',edit:GetText())end end)
 self.widgets.search:SetScript('OnEditFocusGained',function()self:ClientSearchState()end)
 self.widgets.search:SetScript('OnEditFocusLost',function()self:ClientSearchState()end)
 self.widgets.search:SetScript('OnEscapePressed',function(edit)if self.overlayOpen then self:CloseSearchOverlay()else edit:ClearFocus();self:ClientSearchState()end end)
 self.widgets.search:SetScript('OnEnterPressed',function(edit)edit:ClearFocus()end)
 self.widgets.close=button(self.window,function()self:RequestClose()end);self.widgets.close.label:SetText('×')
 self.widgets.settings=button(self.window,function()self:RequestSettings()end);self.widgets.settings.label:SetText('⚙')
 self.widgets.mode=button(self.window,function()if not self.shown then return end;self.offset=0;invoke(self,'onTabMode',p.tabMode=='groups' and 'cache-tabs' or 'groups')end);self.widgets.mode.label:SetText('Tabs')
 self.widgets.category=button(self.window,function()self:OpenControls()end);self.widgets.category.label:SetText('≡')
 self.tooltip=GameTooltip
 self.statusHit=frame('Button',self.window);self.statusHit:SetAllPoints(self.widgets.status)
 self.statusHit:SetScript('OnEnter',function()
  if not self.shown then return end
  if self.tooltip then self.tooltip:SetOwner(self.statusHit,'ANCHOR_TOP');self.tooltip:ClearLines();self.tooltip:AddLine(self.widgets.notice:GetText());self.tooltip:Show();self.tooltipButton=self.statusHit end
 end)
 self.statusHit:SetScript('OnLeave',function()self:ClearTooltip(self.statusHit)end)
 self.rail=frame('Frame',self.window);self.rail:EnableMouseWheel(true)
 self.rail:SetScript('OnMouseWheel',function(_,delta)local step=math.max(1,math.min(3,math.floor(self.rail:GetHeight()/(self.railRow or 24))));self.railOffset=(self.railOffset or 0)-delta*step;self:DrawTabs()end)
 self.menu=frame('Frame',UIParent);self.menu:SetFrameStrata('TOOLTIP');self.menu:Hide();self.menu:EnableMouseWheel(true)
 self.menu:SetScript('OnHide',function()for _,b in ipairs(self.menuButtons)do self:ClearTooltip(b);b.target=nil;b:Hide()end end)
 self.menu:SetScript('OnMouseWheel',function(_,delta)self.menuOffset=self.menuOffset-delta*math.max(1,math.min(3,self.menuRows));self:DrawMenu()end)
 return self
end
