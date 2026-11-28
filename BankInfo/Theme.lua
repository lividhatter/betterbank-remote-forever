local _, ns = ...
-- Only BetterBank-owned widgets are registered here. BetterBags tables are read-only.
local Theme = {surfaces=setmetatable({}, {__mode='k'}), texts=setmetatable({}, {__mode='k'}), decorations=setmetatable({}, {__mode='k'})}
ns.Theme=Theme
local WHITE='Interface\\Buttons\\WHITE8X8'
local function copy(value)
  if type(value)~='table'then return value end
  local result={};for k,v in pairs(value)do result[k]=copy(v)end;return result
end
local function call(object,method,...)
  if object and type(object[method])=='function'then
    local ok,value=pcall(object[method],object,...);if ok then return value end
  end
end
local function module(addon,name)return call(addon,'GetModule',name,true)end
local function color(value,fallback)
  if type(value)~='table'then return copy(fallback)end
  local r,g,b,a=value[1]or value.r,value[2]or value.g,value[3]or value.b,value[4]or value.a or 1
  if type(r)~='number'or type(g)~='number'or type(b)~='number'or type(a)~='number'then return copy(fallback)end
  return {r,g,b,a}
end
local function backdrop(frame,spec,fill,edge)
  spec=type(spec)=='table'and spec or {}
  local i=spec.Insets or {}
  frame:SetBackdrop({bgFile=spec.BgFile or WHITE,edgeFile=spec.EdgeFile or WHITE,edgeSize=spec.EdgeSize or 1,
    tile=spec.Tile,tileSize=spec.TileSize,insets={left=i.Left or 0,right=i.Right or 0,top=i.Top or 0,bottom=i.Bottom or 0}})
  frame:SetBackdropColor(unpack(color(spec.Color,fill)));frame:SetBackdropBorderColor(unpack(color(spec.BorderColor,edge)))
end
local function paintTexture(t,spec)
  t:Hide();t:SetTexture(nil);t:SetTexCoord(0,1,0,1);t:SetVertexColor(1,1,1,1)
  t:SetAlpha(1);t:SetBlendMode('BLEND');t:SetDesaturated(false);t:SetHorizTile(false);t:SetVertTile(false)
  if t.ClearTextureSlice then t:ClearTextureSlice()end
  if type(spec)~='table'then return end
  local wrapH,wrapV=spec.HorizTile and 'REPEAT'or nil,spec.VertTile and 'REPEAT'or nil
  if spec.Atlas then t:SetAtlas(spec.Atlas,false,nil,nil,wrapH,wrapV)
  elseif spec.Texture then t:SetTexture(spec.Texture,wrapH,wrapV)
  elseif spec.Color then t:SetColorTexture(unpack(color(spec.Color,{1,1,1,1})))
  else return end
  local tintAlpha=1
  if spec.VertexColor then local tint=color(spec.VertexColor,{1,1,1,1});t:SetVertexColor(tint[1],tint[2],tint[3]);tintAlpha=tint[4]end
  if spec.TexCoords then t:SetTexCoord(unpack(spec.TexCoords))end
  t:SetAlpha(tintAlpha*(spec.Alpha or 1));t:SetBlendMode(spec.BlendMode or 'BLEND')
  t:SetDesaturated(spec.Desaturated==true);t:SetHorizTile(spec.HorizTile==true);t:SetVertTile(spec.VertTile==true);t:Show()
end
local function paint(frame,spec)
  if not frame.themeFill then frame.themeFill=frame:CreateTexture(nil,'BACKGROUND');frame.themeFill:SetAllPoints(frame)end
  paintTexture(frame.themeFill,spec)
end
function Theme:Connect(addon)
  local events=module(addon,'Events')
  if events and events~=self.events and type(events.NewScope)=='function'and type(events.InScope)=='function'and type(events.RegisterMessage)=='function'then
    local scope=call(events,'NewScope','BankInfoTheme')
    if scope then
      local ok=pcall(events.InScope,events,scope,function()
        events:RegisterMessage('bags/DesignChanged',function()self:Refresh();if ns.Core then ns.Core.QueueRefresh()end end)
        events:RegisterMessage('categories/Changed',function()if ns.Core then ns.Core.QueueRefresh()end end)
        events:RegisterMessage('next/ScalesChanged',function(_,kind)if kind==nil or kind==1 then self:Refresh();if ns.Core then ns.Core.QueueRefresh()end end end)
        events:RegisterMessage('sonata/ThemeChanged',function()self:Refresh()end)
        events:RegisterMessage('sonata/NextThemeChanged',function()self:Refresh()end)
      end)
      if ok then
        if self.scope then pcall(self.scope.Disable,self.scope)end
        self.events,self.scope=events,scope
      elseif scope.Disable then pcall(scope.Disable,scope)end
    end
  end
  self.hooked=self.hooked or setmetatable({}, {__mode='k'})
  local function hook(object,method)
    if not object or type(object[method])~='function'or type(hooksecurefunc)~='function'then return end
    local methods=self.hooked[object]or {};self.hooked[object]=methods
    if not methods[method]then
      local ok=pcall(hooksecurefunc,object,method,function()self:Refresh()end)
      if ok then methods[method]=true end
    end
  end
  local bank=call(addon,'GetBagFromKind',1)
  hook(bank and bank.window,'UpdateScale')
  hook(bank,'ApplyGeometry') -- Next full/small morph completion reapplies geometry.
  hook(module(addon,'BagSystem'),'Use')
  hook(addon,'OnEnable');hook(addon,'OnDisable')
end
local function nextColor(current,ref,alpha)
  local result={pcall(current.style.RGBA,current.style,ref)}
  if not result[1]then error('Next color is not ready: '..tostring(result[2]))end
  local value=color({result[2],result[3],result[4],result[5]},nil)
  if not value then error('Next color could not be resolved')end
  value[4]=value[4]*(alpha or 1);return value
end
function Theme:Read()
  if self.nativeFollowingDisabled then return end
  if type(LibStub)~='table'and type(LibStub)~='function'then return end
  local ok,ace=pcall(LibStub,'AceAddon-3.0',true);if not ok then return end
  local addon=call(ace,'GetAddon','BetterBags',true)
  if not addon then return end
  self:Connect(addon)
  if call(addon,'IsEnabled')==false then return end
  local system=module(addon,'BagSystem');local design=call(system,'ActiveDesign')
  if system and design~='classic'and design~='next'then return end
  if not system and module(addon,'SonataNext')then return end -- no reliable active-design contract
  if design=='next'then
    local engine=module(addon,'SonataNext');local style=module(addon,'NextStyle')
    local resolved=call(engine,'GetCurrentTheme')
    if type(resolved)~='table'or type(resolved.Panel)~='table'or not style or type(style.RGBA)~='function'or type(style.Font)~='function'then return end
    local fill=resolved.Panel.Fill
    local ref=type(fill)=='string'and fill or type(fill)=='table'and fill.Color or {1,1,1,1}
    if not pcall(nextColor,{style=style},ref)then return end
    return {kind='next',addon=addon,engine=engine,style=style,theme=resolved}
  end
  local engine=module(addon,'Sonata');local resolved=call(engine,'GetCurrentTheme')
  if type(resolved)~='table'or type(engine.GetWindowStyle)~='function'or type(engine.GetElementStyle)~='function'then return end
  return {kind='classic',addon=addon,engine=engine,theme=resolved,bag=call(engine,'GetWindowStyle','Bag')or{},
    body=call(engine,'GetWindowStyle','Slots')or{},menu=call(engine,'GetWindowStyle','Dialog')or{},
    button=call(engine,'GetElementStyle','Button')or{},search=call(engine,'GetElementStyle','SearchBox')or{},
    item=call(engine,'GetElementStyle','ItemButton')or{}}
end
local function nextSpec(current,spec)
  if type(spec)=='string'then return {Color=nextColor(current,spec)}end
  if type(spec)~='table'then return nil end
  local out=copy(spec)
  if out.Texture then out.Texture=call(current.style,'TexturePath',out.Texture)or out.Texture end
  local tint=nextColor(current,out.Color or {1,1,1,1})
  if out.Texture or out.Atlas then out.VertexColor=tint;out.Color=nil else out.Color=tint end
  return out
end
local NEXT_ROLES={Title='Title',Body='ControlText',Muted='Footer',Count='Count',Search='SearchText',Button='Button',Menu='MenuItem',Section='Section'}
local function nextRole(current,role)
  local t=current.theme;local controls=t.Controls or {}
  if role=='Help'then return t.Search and t.Search.HelpFont or 'Search'
  elseif role=='Title'then return t.Header and t.Header.Title and t.Header.Title.Font or 'Title'
  elseif role=='Search'then return t.Search and t.Search.TextFont or 'SearchText'
  elseif role=='Button'then return controls.Button and controls.Button.Plain and controls.Button.Plain.Font or 'Button'
  elseif role=='Menu'then return controls.Menu and controls.Menu.Font or 'MenuItem'
  elseif role=='Section'then return t.Sections and t.Sections.TitleFont or 'Section'
  elseif role=='Muted'then return t.Footer and t.Footer.Font or 'Footer'end
  return NEXT_ROLES[role]or 'ControlText'
end
function Theme:ApplyText(widget,rec)
  widget:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',rec.size,'')
  widget:SetTextColor(unpack(rec.color));widget:SetShadowColor(0,0,0,1);widget:SetShadowOffset(1,-1)
  local current=self.current
  local font
  if current then
    if current.kind=='next'then font=call(current.style,'Font',nextRole(current,rec.role))
    else font=call(current.engine,'GetTextFont',({Button='Body',Menu='Body',Section='FieldSmall',Search='Body',Help='Muted'})[rec.role]or rec.role)end
  end
  if font and type(font.GetFont)=='function'then
    local path,size,flags=font:GetFont()
    if path then widget:SetFont(path,math.max(8,math.min(rec.size,size or rec.size)),flags or '')end
    if font.GetTextColor then widget:SetTextColor(font:GetTextColor())end
    if font.GetShadowColor then widget:SetShadowColor(font:GetShadowColor())end
    if font.GetShadowOffset then widget:SetShadowOffset(font:GetShadowOffset())end
  end
end
function Theme:ApplySurface(widget,rec)
  backdrop(widget,nil,rec.fill,rec.edge);paint(widget,nil)
  if widget.themeTemplate then widget.themeTemplate:Hide()end
  local c=self.current;if not c then return end
  if c.kind=='next'then
    local t=c.theme;local controls=t.Controls or {};local style,fill,edge
    if rec.role=='menuButton'then
      style=controls.Menu or {};fill=rec.hover and style.HoverFill or {Color={0,0,0,0}};edge=false
    elseif rec.role=='button'then
      style=controls.Button and controls.Button.Plain or {};fill=rec.hover and style.HoverFill or style.Fill;edge=rec.hover and style.HoverEdge or style.Edge
    elseif rec.role=='search'then style=t.Search or {};fill=rec.focus and style.FocusFill or style.Fill;edge=style.Edge
    elseif rec.role=='menu'then style=controls.Menu or {};fill=style.Fill;edge=style.Edge
    elseif rec.role=='item'then
      local item=t.ItemButton or {}
      if item.Backdrop then backdrop(widget,item.Backdrop,rec.fill,rec.edge);return end
      fill=t.Panel and t.Panel.Fill;edge=false
    else style=t.Panel or {};fill=style.Fill;edge=style.Edge end
    local ec=type(edge)=='table'and nextColor(c,edge.Color,edge.Alpha or (rec.role=='search'and (rec.focus and edge.Focus or rec.hover and edge.Hover or edge.Idle))or 1)or {0,0,0,0}
    backdrop(widget,{Color={0,0,0,0},BorderColor=ec,EdgeSize=type(edge)=='table'and edge.Size or 1},rec.fill,rec.edge)
    if fill then paint(widget,nextSpec(c,fill))else backdrop(widget,nil,rec.fill,rec.edge)end;return
  end
  local style=(rec.role=='menuButton'and c.button)or c[rec.role]or c.bag
  local replacement=false
  local template=type(style.Template)=='table'and style.Template.Name
  local known={DefaultPanelTemplate=true,DefaultPanelFlatTemplate=true,BetterBagsSearchPanelTemplate=true,TooltipBorderedFrameTemplate=true}
  if template and known[template]and (rec.role=='bag'or rec.role=='menu')then
    rec.templates=rec.templates or {}
    local art=rec.templates[template]
    if not art then
      local ok,result=pcall(CreateFrame,'Frame',nil,widget,template)
      if ok then art=result;rec.templates[template]=art;art:SetAllPoints(widget);art:SetFrameLevel(widget:GetFrameLevel());art:EnableMouse(false)
        for _,key in ipairs({'TitleContainer','TitleText','CloseButton','Inset'})do if art[key]then art[key]:Hide()end end
      end
    end
    if art then widget.themeTemplate=art;art:Show();replacement=art:IsShown()end
  end
  if rec.role=='button'or rec.role=='menuButton'or rec.role=='search'then
    local border=style.Border or {};local bg=style.Background
    backdrop(widget,{EdgeSize=border.EdgeSize,Color={0,0,0,0},BorderColor=border.Color},rec.fill,rec.edge)
    paint(widget,bg)
    if rec.hover and style.HoverBorderColor then widget:SetBackdropBorderColor(unpack(color(style.HoverBorderColor,rec.edge)))end
  else
    local spec=style.Backdrop
    if not spec and replacement then spec={Color={0,0,0,0},BorderColor={0,0,0,0}}end
    backdrop(widget,spec,rec.fill,rec.edge)
  end
end
function Theme:Surface(widget,role,fill,edge)
  local rec=self.surfaces[widget]
  if not rec then rec={fill=copy(fill),edge=copy(edge)};self.surfaces[widget]=rec end
  rec.role=role or rec.role or 'bag';self:SafeApply('ApplySurface',widget,rec)
  if rec.role=='search'and not rec.bound then
    rec.bound=true
    widget:HookScript('OnEditFocusGained',function()rec.focus=true;self:SafeApply('ApplySurface',widget,rec)end)
    widget:HookScript('OnEditFocusLost',function()rec.focus=false;self:SafeApply('ApplySurface',widget,rec)end)
    widget:HookScript('OnEnter',function()self:Hover(widget,true)end)
    widget:HookScript('OnLeave',function()self:Hover(widget,false)end)
  end
end
function Theme:Text(widget,size,tint,role)
  local rec={size=size,color=copy(tint),role=role or 'Body'};self.texts[widget]=rec;self:SafeApply('ApplyText',widget,rec)
end
function Theme:Hover(widget,on)
  local rec=self.surfaces[widget];if not rec then return end
  rec.hover=on;self:SafeApply('ApplySurface',widget,rec)
  if not self.current then widget:SetBackdropBorderColor(unpack(on and {.26,.74,.78,1}or rec.edge))end
end
function Theme:SafeApply(method,widget,rec)
  local ok=pcall(self[method],self,widget,rec)
  if not ok then
    local previous=self.current;self.current=nil;pcall(self[method],self,widget,rec);self.current=previous
  end
end
function Theme:Decoration(widget,role)
  local rec={role=role};self.decorations[widget]=rec;self:SafeApply('ApplyDecoration',widget,rec)
end
function Theme:ApplyDecoration(widget,rec)
  paintTexture(widget,nil)
  if rec.role=='scroll'then widget:SetTexture(WHITE);widget:SetVertexColor(.35,.48,.40,1)
  else widget:SetColorTexture(.15,.20,.17,1)end
  widget:Show()
  local c=self.current;if not c then return end
  if c.kind=='next'then
    local spec
    if rec.role=='scroll'then spec=c.theme.Controls and c.theme.Controls.ScrollBar and c.theme.Controls.ScrollBar.Thumb
    else spec=c.theme.Sections and c.theme.Sections.Line end
    if spec then paintTexture(widget,nextSpec(c,spec))end
  else
    local edge=c.bag.Backdrop and c.bag.Backdrop.BorderColor
    if edge then
      if rec.role=='scroll'then widget:SetVertexColor(unpack(color(edge,{.35,.48,.40,1})))
      else widget:SetColorTexture(unpack(color(edge,{.15,.20,.17,1})))end
    end
  end
end
function Theme:Selection(button,on)
  local rec=self.texts[button.label];if rec then self:SafeApply('ApplyText',button.label,rec)end
  if not on then return end
  local c=self.current;local font
  if c then
    if c.kind=='next'then
      local primary=c.theme.Controls and c.theme.Controls.Button and c.theme.Controls.Button.Primary
      font=call(c.style,'Font',primary and primary.Font or 'ButtonPrimary')
    else font=call(c.engine,'GetTextFont','Title')end
  end
  if font and type(font.GetTextColor)=='function'then
    local result={pcall(font.GetTextColor,font)}
    if result[1]then button.label:SetTextColor(result[2],result[3],result[4],result[5]or 1);return end
  end
  button.label:SetTextColor(.26,.74,.78,1)
end
function Theme:Refresh()
  if self.refreshing then return end
  self.refreshing=true
  local ok,current=pcall(self.Read,self);self.current=ok and current or nil
  for widget,rec in pairs(self.surfaces)do self:SafeApply('ApplySurface',widget,rec)end
  for widget,rec in pairs(self.texts)do self:SafeApply('ApplyText',widget,rec)end
  for widget,rec in pairs(self.decorations)do self:SafeApply('ApplyDecoration',widget,rec)end
  if self.view then pcall(self.view.UpdateSelection,self.view);pcall(self.view.RenderVisible,self.view,true)end
  if not self.nativeFollowingDisabled and ns.Bridge and ns.Core and ns.Core.initialized and ns.Bridge.Generation()~=ns.Core.categoryGeneration then ns.Core.Render()end
  self.refreshing=false
end
function Theme:Start(view)
  self.view=view
  if not self.listener then
    self.listener=CreateFrame('Frame');self.listener:RegisterEvent('ADDON_LOADED');self.listener:RegisterEvent('PLAYER_LOGIN')
    self.listener:SetScript('OnEvent',function()self:Refresh()end)
  end
  self:Refresh()
end
