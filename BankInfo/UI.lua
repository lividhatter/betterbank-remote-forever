local _, ns = ...
local UI = {}
ns.UI = UI
local C = {bg={.105,.125,.115,.98},edge={.025,.035,.03,1},accent={.26,.74,.78,1},text={.87,.90,.88,1},muted={.58,.68,.62,1}}
local function backdrop(frame,color,role)
  frame:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
  frame:SetBackdropColor(unpack(color or C.bg)); frame:SetBackdropBorderColor(unpack(C.edge))
  if ns.Theme then ns.Theme:Surface(frame,role,color or C.bg,C.edge)end
end
local function frame(kind,parent,name)
  return CreateFrame(kind or 'Frame',name,parent,'BackdropTemplate')
end
local function label(parent,size,value,color,role)
  local f=parent:CreateFontString(nil,'OVERLAY','GameFontHighlight')
  f:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',size,'')
  f:SetShadowOffset(1,-1);f:SetShadowColor(0,0,0,1);f:SetTextColor(unpack(color or C.text));f:SetText(value or '')
  if ns.Theme then ns.Theme:Text(f,size,color or C.text,role or (color==C.muted and 'Muted'or color==C.accent and 'Title'or 'Body'))end
  return f
end
local function button(parent,text,width)
  local f=frame('Button',parent);f:SetSize(width,32);backdrop(f,{.055,.075,.065,1},'button')
  f.label=label(f,14,text,nil,'Button');f.label:SetPoint('CENTER');f.label:SetWidth(width-12);f.label:SetWordWrap(false)
  f:SetScript('OnEnter',function(self)if ns.Theme then ns.Theme:Hover(self,true)else self:SetBackdropBorderColor(unpack(C.accent))end end)
  f:SetScript('OnLeave',function(self)if ns.Theme then ns.Theme:Hover(self,false)else self:SetBackdropBorderColor(unpack(C.edge))end end)
  return f
end
local View={};View.__index=View
local function validTooltip(self,binding)
  if not binding or not self:IsShown()or not self.tooltip:IsShown()then return false end
  local owner,item=binding.owner,binding.item
  local before,after=binding.bounds,owner.bounds
  if not before or not after or before.x~=after.x or before.y~=after.y or before.width~=after.width or before.height~=after.height then return false end
  return self.tooltip:GetOwner()==owner and owner:IsShown()and owner.data==item
    and binding.link==(item.link or ('item:'..item.itemID))and binding.count==item.count
    and binding.name==item.name and binding.locations==item.locations
end
function View:IsShown()return self.window:IsShown()end
function View:Show()self.window:Show()end
function View:Hide()self.window:Hide()end
function View:NotifyQuery()
  self.offset=0;self.menu:Hide()
  self.widgets.category.label:SetText(ns.Model.CategoryLabel(self.prefs.category)..'  v')
  self.widgets.sort.label:SetText(self.prefs.sort=='count' and 'Quantity  v' or 'Name A-Z  v')
  if self.callbacks.OnQuery then self.callbacks.OnQuery(self.widgets.search:GetText(),self.prefs.category,self.prefs.sort)end
end
function View:DrawMenu()
  local choices=self.menuChoices;local count=math.min(10,#choices)
  self.menu:SetSize(self.menuAnchor:GetWidth(),count*30+6)
  for index=1,count do
    local choice=choices[index+self.menuOffset];local cell=self.menuButtons[index]
    if not cell then
      cell=button(self.menu,'',self.menuAnchor:GetWidth()-6);self.menuButtons[index]=cell
      if ns.Theme then ns.Theme:Text(cell.label,14,C.text,'Menu');ns.Theme:Surface(cell,'menuButton',{.055,.075,.065,1},C.edge)end
      cell:SetScript('OnClick',function(selected)self.prefs[self.menuKind]=selected.option[1];self:NotifyQuery()end)
    end
    cell.option=choice;cell.label:SetText(choice[2]);cell:SetSize(self.menuAnchor:GetWidth()-6,28);cell:ClearAllPoints();cell:SetPoint('TOPLEFT',3,-3-(index-1)*30);cell:Show()
  end
  for index=count+1,#self.menuButtons do self.menuButtons[index]:Hide()end
end
function View:OpenMenu(anchor,kind,choices)
  self.tooltip:Hide()
  if self.menu:IsShown()and self.menuAnchor==anchor then self.menu:Hide();return end
  self.menuAnchor,self.menuKind,self.menuChoices,self.menuOffset=anchor,kind,choices,0
  self.menu:ClearAllPoints();self.menu:SetPoint('TOPLEFT',anchor,'BOTTOMLEFT',0,-4)
  self:DrawMenu();self.menu:Show()
end
function View:NewRow()
  local f=frame('Button',self.content);f:SetSize(self.contentWidth,36)
  f.icon=f:CreateTexture(nil,'ARTWORK');f.icon:SetSize(28,28);f.icon:SetPoint('LEFT',4,0);f.icon:SetTexCoord(.08,.92,.08,.92)
  f.nameText=label(f,14);f.nameText:SetPoint('LEFT',f,'LEFT',44,0);f.nameText:SetWidth(self.contentWidth-286);f.nameText:SetJustifyH('LEFT')
  f.quantity=label(f,14,nil,nil,'Count');f.quantity:SetPoint('RIGHT',f,'RIGHT',-152,0);f.quantity:SetWidth(76);f.quantity:SetJustifyH('RIGHT')
  f.typeText=label(f,12,nil,C.muted);f.typeText:SetPoint('RIGHT',f,'RIGHT',-4,0);f.typeText:SetWidth(128);f.typeText:SetJustifyH('LEFT');f.typeText:SetWordWrap(false)
  f.line=f:CreateTexture(nil,'BACKGROUND');f.line:SetColorTexture(.15,.20,.17,1);f.line:SetHeight(1);f.line:SetPoint('BOTTOMLEFT');f.line:SetPoint('BOTTOMRIGHT')
  if ns.Theme then ns.Theme:Decoration(f.line,'line')end
  f:SetScript('OnEnter',function(cell)
    if not cell.data then return end
    local item=cell.data;local tip=self.tooltip;tip:SetOwner(cell,'ANCHOR_RIGHT');tip:ClearLines()
    local ok=pcall(tip.SetHyperlink,tip,item.link or ('item:'..item.itemID))
    if not ok then tip:SetText(item.name)end
    tip:AddLine('In this character\'s bank: '..item.count,.6,1,.7)
    for index,location in ipairs(item.locations or {})do
      if index>3 then tip:AddLine('Additional stacks: '..(#item.locations-3),.6,.7,.65);break end
      tip:AddLine(location.section..' / slot '..location.slot..': '..location.count,.6,.7,.65)
    end
    tip:Show();self.tooltipBinding={owner=cell,item=item,link=item.link or ('item:'..item.itemID),count=item.count,name=item.name,locations=item.locations,bounds=cell.bounds}
  end)
  f:SetScript('OnLeave',function()self.tooltip:Hide();self.tooltipBinding=nil end)
  return f
end
function View:UpdateSelection()
  if ns.Theme then ns.Theme:Selection(self.widgets.gridButton,self.mode=='grid');ns.Theme:Selection(self.widgets.listButton,self.mode=='list')
  else
    self.widgets.gridButton.label:SetTextColor(unpack(self.mode=='grid'and C.accent or C.text))
    self.widgets.listButton.label:SetTextColor(unpack(self.mode=='list'and C.accent or C.text))
  end
end
function View:FitScreen()
  self.window:SetScale(math.max(.4,math.min(1,(UIParent:GetWidth()-40)/900,(UIParent:GetHeight()-40)/560)))
end
function View:SetView(mode)
  self.mode=mode=='grid' and 'grid' or 'list';self.prefs.view=self.mode;self.offset=0
  self:UpdateSelection()
  for _,heading in ipairs(self.headings)do if self.mode=='grid'then heading:Hide()else heading:Show()end end
  self:RenderVisible()
  if self.callbacks.OnView then self.callbacks.OnView(self.mode)end
end
function View:BuildLayout()
  local grid=self.mode=='grid';local m=self.metrics
  local groups,order={},{}
  if self.grouped then
    for _,item in ipairs(self.rows or {})do
      if not groups[item.category]then groups[item.category]={};order[#order+1]=item.category end
      local group=groups[item.category];group[#group+1]=item
    end
    table.sort(order,function(a,b)if a:lower()~=b:lower()then return a:lower()<b:lower()end;return a<b end)
  else groups[''] = self.rows or {};order={''}end
  -- Only grouped grid sections use masonry/pixel scrolling. List and the
  -- original ungrouped grid retain full-width rows and row-index scrolling.
  self.pixelScroll=grid and self.grouped
  local gutter=math.max(10,m.gap*2)
  local sections=self.pixelScroll and math.max(1,math.min(3,#order,math.floor((self.contentWidth+gutter)/(m.pitch*3-m.gap+gutter))))or 1
  local width=(self.contentWidth-(sections-1)*gutter)/sections
  local columns=grid and math.max(1,math.floor((width+m.gap)/m.pitch))or 1
  local pitch=grid and m.pitch or 36
  self.layout={};self.layoutHeight=0;self.sectionColumns=sections
  local bottoms={};for column=1,sections do bottoms[column]=0 end
  for _,name in ipairs(order)do
    -- Alphabetical placement into the shortest column; ties stay leftmost.
    local column=1
    for candidate=2,sections do if bottoms[candidate]<bottoms[column]then column=candidate end end
    local x,y=(column-1)*(width+gutter),bottoms[column]
    if self.grouped then
      self.layout[#self.layout+1]={header=name,height=28,x=x,y=y,width=width};y=y+28
    end
    local group=groups[name]
    for i=1,#group,columns do
      local entry={height=pitch,items={},x=x,y=y,width=width}
      for j=i,math.min(i+columns-1,#group)do entry.items[#entry.items+1]=group[j]end
      self.layout[#self.layout+1]=entry;y=y+pitch
    end
    self.layoutHeight=math.max(self.layoutHeight,y)
    bottoms[column]=y+(self.pixelScroll and gutter or 0)
  end
end
function View:RenderVisible(preserveTooltip)
  local binding=preserveTooltip and self.tooltipBinding
  if not validTooltip(self,binding)then self.tooltip:Hide();self.tooltipBinding=nil;binding=nil end
  self.metrics=not self.isolated and ns.Bridge and ns.Bridge.Metrics(self.content)or{icon=56,cell=62,gap=10,pitch=72,source='standalone'}
  local width=self.content:GetWidth()
  if type(width)=='number'and width==width and width>0 and width<math.huge then self.contentWidth=width end
  self:BuildLayout()
  local layout=self.layout;local grid=self.mode=='grid';local m=self.metrics
  local height=self.content:GetHeight();local tail=0;local start=#layout+1
  for i=#layout,1,-1 do if tail+layout[i].height>height then break end;tail=tail+layout[i].height;start=i end
  self.maxOffset=self.pixelScroll and math.max(0,self.layoutHeight-height)or math.max(0,math.min(#layout-1,start-1))
  local requested=self.offset or 0
  self.offset=math.max(0,math.min(self.maxOffset,self.pixelScroll and requested or math.floor(requested)))
  self.updatingScroll=true
  self.widgets.scroll:SetMinMaxValues(0,self.maxOffset);self.widgets.scroll:SetValue(self.offset)
  if self.maxOffset>0 then self.widgets.scroll:Show()else self.widgets.scroll:Hide()end
  self.updatingScroll=false
  local scrollY=self.pixelScroll and self.offset or (layout[self.offset+1]and layout[self.offset+1].y or 0)
  local shown,headers=0,0
  -- Masonry entries are not y-monotonic: never stop at an offscreen entry.
  for _,entry in ipairs(layout)do
    local y=entry.y-scrollY
    if (self.pixelScroll and y+entry.height>0 and y<height)or (not self.pixelScroll and y>=0 and (y+entry.height<=height or y==0))then
      if entry.header then
        headers=headers+1;local heading=self.headerPool[headers]
        if not heading then heading=label(self.content,12,'',C.muted,'Section');heading:SetJustifyH('LEFT');heading:SetWordWrap(false);self.headerPool[headers]=heading end
        heading:ClearAllPoints();heading:SetPoint('TOPLEFT',self.content,'TOPLEFT',entry.x,-y-5);heading:SetSize(entry.width,20);heading:SetText(entry.header);heading:Show()
      else
        for column,row in ipairs(entry.items)do
          shown=shown+1
          local cell=self.pool[shown]or self:NewRow();self.pool[shown]=cell;cell.data=row
          cell:ClearAllPoints();cell:SetPoint('TOPLEFT',self.content,'TOPLEFT',entry.x+(column-1)*m.pitch,-y)
          cell:SetSize(grid and m.cell or self.contentWidth,grid and m.cell or 36)
          cell.bounds={x=entry.x+(column-1)*m.pitch,y=y,width=grid and m.cell or self.contentWidth,height=grid and m.cell or 36}
          cell.icon:ClearAllPoints();cell.quantity:ClearAllPoints()
          if grid then
            local inset=(m.cell-m.icon)/2
            backdrop(cell,{.035,.05,.04,1},'item');cell.icon:SetPoint('TOPLEFT',inset,-inset);cell.icon:SetSize(m.icon,m.icon)
            cell.quantity:SetPoint('BOTTOMRIGHT',-2,1);cell.quantity:SetWidth(m.icon)
            cell.nameText:Hide();cell.typeText:Hide();cell.line:Hide()
          else
            cell:SetBackdrop(nil);if cell.themeFill then cell.themeFill:Hide()end;cell.icon:SetPoint('LEFT',4,0);cell.icon:SetSize(28,28)
            cell.quantity:SetPoint('RIGHT',cell,'RIGHT',-152,0);cell.quantity:SetWidth(76)
            cell.nameText:Show();cell.typeText:Show();cell.line:Show()
          end
          cell.icon:SetTexture(row.icon);cell.nameText:SetText(row.name);cell.quantity:SetText(tostring(row.count));cell.typeText:SetText(row.category)
          local quality=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[row.quality]or{r=1,g=1,b=1}
          cell.nameText:SetTextColor(quality.r,quality.g,quality.b)
          if grid then cell:SetBackdropBorderColor(quality.r,quality.g,quality.b,1)end
          cell:Show()
        end
      end
    end
  end
  for i=shown+1,#self.pool do self.pool[i].data=nil;self.pool[i].bounds=nil;self.pool[i]:Hide()end
  for i=headers+1,#self.headerPool do self.headerPool[i]:Hide()end
  if binding and not validTooltip(self,binding)then self.tooltip:Hide();self.tooltipBinding=nil end
end
function View:Render(snapshot,rows,total,context)
  self.snapshot,self.rows=snapshot,rows
  self.grouped=snapshot.categoryNotice~=nil
  local names={};self.categoryChoices={{'all','All items'}}
  for _,item in ipairs(snapshot.items or {})do names[item.category]=true end
  if not self.grouped then for _,name in ipairs({'Materials','Consumables','Equipment','Other'})do names[name]=true end end
  local ordered={};if self.grouped then for name in pairs(names)do ordered[#ordered+1]=name end;table.sort(ordered)else ordered={'Materials','Consumables','Equipment','Other'}end
  for _,name in ipairs(ordered)do self.categoryChoices[#self.categoryChoices+1]={ns.Model.CategorySelection(name),name}end
  self.widgets.category.label:SetText(ns.Model.CategoryLabel(self.prefs.category)..'  v')
  self.widgets.section:SetText(self.grouped and 'BetterBags categories (read-only subset)'or 'All bank sections')
  self.widgets.readonly:SetText(self.grouped and 'Subset: no search/recent/uncached plugins'or 'Read-only - no transfers')
  if context and context.resetScroll then self.offset=0 end
  self.widgets.character:SetText(snapshot.characterName or 'Current character only')
  if snapshot.status=='ready'then self.widgets.total:SetText(#rows..' item types / '..total..' total items')
  elseif snapshot.status=='missing'then self.widgets.total:SetText('No cached bank data')
  elseif snapshot.status=='loading'then self.widgets.total:SetText('Loading cached bank data')
  else self.widgets.total:SetText('Bank data unavailable')end
  local messages={missing='No bank snapshot yet\nVisit your bank once to record its contents.',loading='Loading bank cache...',dependency='Syndicator is unavailable. Enable Syndicator and reload.',error='Could not read the bank cache. Reopen this window or revisit your bank.'}
  local message=messages[snapshot.status]
  if snapshot.status=='ready'and #rows==0 then
    message=snapshot.partial and 'Bank cache is incomplete. Visit your bank to refresh.'
      or (#(snapshot.items or {})==0 and 'Your cached bank is empty.' or 'No matching items.')
  end
  if message then self.widgets.message:SetText(message);self.widgets.message:Show()else self.widgets.message:Hide()end
  local status=context and context.bankOpen and 'At bank - recorded cache' or 'Saved snapshot - refreshed at the bank'
  if snapshot.updating then status='Cache updating - showing saved snapshot'
  elseif snapshot.partial then status='Incomplete cache - visit bank to refresh'
  elseif snapshot.metadataPending then status=status..' / item info loading'end
  self.widgets.status:SetText(status)
  self:RenderVisible()
end
function UI.Create(callbacks,prefs,options)
  if UI.instance then return UI.instance end
  local self=setmetatable({isolated=options and options.isolated,callbacks=callbacks or {},prefs=prefs or {},mode='list',widgets={},pool={},headerPool={}},View)
  UI.instance=self
  local width,height=900,560
  self.contentWidth=width-74
  local win=frame('Frame',UIParent,'BankInfoWindow');self.window=win;win:SetSize(width,height);win:SetPoint('CENTER');backdrop(win)
  local positions={CENTER=true,TOP=true,BOTTOM=true,LEFT=true,RIGHT=true,TOPLEFT=true,TOPRIGHT=true,BOTTOMLEFT=true,BOTTOMRIGHT=true}
  local pos=self.prefs.position
  if type(pos)=='table'and positions[pos.point]and positions[pos.relativePoint]and type(pos.x)=='number'and type(pos.y)=='number'and pos.x==pos.x and pos.y==pos.y and math.abs(pos.x)<100000 and math.abs(pos.y)<100000 then
    win:ClearAllPoints();win:SetPoint(pos.point,UIParent,pos.relativePoint,pos.x,pos.y)
  end
  win:SetScale(math.max(.4,math.min(1,(UIParent:GetWidth()-40)/width,(UIParent:GetHeight()-40)/height)))
  win:RegisterEvent('UI_SCALE_CHANGED');win:RegisterEvent('DISPLAY_SIZE_CHANGED')
  win:SetScript('OnEvent',function()self:FitScreen();self:RenderVisible()end)
  win:SetFrameStrata('DIALOG');win:SetClampedToScreen(true);win:SetMovable(true);win:EnableMouse(true)
  local header=frame('Frame',win);header:SetSize(width-2,46);header:SetPoint('TOP',0,-1);backdrop(header,{.14,.17,.15,1},'header')
  self.widgets.header=header
  header:EnableMouse(true);header:RegisterForDrag('LeftButton');header:SetScript('OnDragStart',function()win:StartMoving()end);header:SetScript('OnDragStop',function()
    win:StopMovingOrSizing();local point,_,relativePoint,x,y=win:GetPoint(1)
    if positions[point]and positions[relativePoint]and type(x)=='number'and type(y)=='number'and x==x and y==y and math.abs(x)<100000 and math.abs(y)<100000 then
      self.prefs.position={point=point,relativePoint=relativePoint,x=x,y=y}
    end
  end)
  local title=label(header,20,'BetterBank',C.accent);title:SetPoint('LEFT',16,0)
  self.widgets.character=label(header,12,'Current character only',C.muted);self.widgets.character:SetPoint('LEFT',title,'RIGHT',24,0)
  local close=button(header,'X',28);close:SetPoint('RIGHT',-8,0);close:SetScript('OnClick',function()self:Hide()end);self.widgets.close=close
  local search=frame('EditBox',win);search:SetSize(420,34);search:SetPoint('TOPLEFT',18,-64);backdrop(search,{.055,.075,.065,1},'search');search:SetAutoFocus(false);search:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF',14,'');search:SetTextInsets(12,12,0,0);search:SetText('');search:SetScript('OnEscapePressed',function(edit)edit:ClearFocus();self:Hide()end);search:SetScript('OnEnterPressed',function(edit)edit:ClearFocus()end)
  local placeholder=label(search,14,'Search bank items...',C.muted,'Help');placeholder:SetPoint('LEFT',12,0)
  search:SetScript('OnTextChanged',function(edit)if edit:GetText()==''then placeholder:Show()else placeholder:Hide()end;self:NotifyQuery()end);self.widgets.search=search
  if ns.Theme then ns.Theme:Text(search,14,C.text,'Search')end
  local category=button(win,'All items',150);category:SetPoint('TOPLEFT',450,-64);self.widgets.category=category
  local sort=button(win,'Name A-Z',112);sort:SetPoint('TOPLEFT',612,-64);self.widgets.sort=sort
  category:SetScript('OnClick',function()self:OpenMenu(category,'category',self.categoryChoices or {{'all','All items'}})end)
  sort:SetScript('OnClick',function()self:OpenMenu(sort,'sort',{{'name','Name A-Z'},{'count','Quantity'}})end)
  local grid=button(win,'Grid',60);grid:SetPoint('TOPLEFT',736,-64);self.widgets.gridButton=grid
  local list=button(win,'List',66);list:SetPoint('TOPLEFT',808,-64);list.label:SetTextColor(unpack(C.accent));self.widgets.listButton=list
  grid:SetScript('OnClick',function()self:SetView('grid')end)
  list:SetScript('OnClick',function()self:SetView('list')end)
  local section=label(win,12,'All bank sections',C.muted,'Section');section:SetPoint('TOPLEFT',18,-116);self.widgets.section=section
  local status=label(win,12,'Saved snapshot - refreshed at the bank',C.muted);status:SetPoint('TOPRIGHT',-18,-116);self.widgets.status=status
  local body=frame('Frame',win);body:SetSize(width-36,height-194);body:SetPoint('TOPLEFT',18,-142);backdrop(body,{.065,.085,.075,1},'body');body:SetClipsChildren(true);self.body=body
  local headings=label(body,11,'ITEM',C.muted,'Section');headings:SetPoint('TOPLEFT',12,-12)
  local quantity=label(body,11,'QUANTITY',C.muted,'Section');quantity:SetPoint('TOPRIGHT',-162,-12)
  local typeLabel=label(body,11,'TYPE',C.muted,'Section');typeLabel:SetPoint('TOPRIGHT',-84,-12)
  self.headings={headings,quantity,typeLabel}
  local content=CreateFrame('Frame',nil,body);content:SetSize(self.contentWidth,height-238);content:SetPoint('TOPLEFT',10,-34);content:SetClipsChildren(true);self.content=content
  local scroll=frame('Slider',body);scroll:SetSize(10,height-238);scroll:SetPoint('TOPRIGHT',-5,-34);scroll:SetOrientation('VERTICAL');scroll:SetValueStep(1);scroll:SetObeyStepOnDrag(true);scroll:SetThumbTexture('Interface\\Buttons\\WHITE8X8');scroll:GetThumbTexture():SetSize(10,28);scroll:GetThumbTexture():SetVertexColor(.35,.48,.40,1);scroll:SetMinMaxValues(0,0)
  self.widgets.scroll=scroll
  if ns.Theme then ns.Theme:Decoration(scroll:GetThumbTexture(),'scroll')end
  scroll:SetScript('OnValueChanged',function(_,value)if not self.updatingScroll then self.offset=value;self:RenderVisible()end end)
  body:EnableMouseWheel(true);body:SetScript('OnMouseWheel',function(_,delta)
    local step=self.pixelScroll and math.max(1,math.min(self.content:GetHeight(),self.metrics.pitch*3))or 3
    self.offset=(self.offset or 0)-delta*step;self:RenderVisible()
  end)
  local message=label(content,15,'',C.muted);message:SetPoint('CENTER');message:SetWidth(self.contentWidth-30);message:SetJustifyH('CENTER');message:Hide();self.widgets.message=message
  local total=label(win,12,'',C.text);total:SetPoint('BOTTOMLEFT',18,18);self.widgets.total=total
  local readonly=label(win,12,'Read-only - no transfers',C.muted);readonly:SetPoint('BOTTOMRIGHT',-18,18);self.widgets.readonly=readonly
  self.tooltip=CreateFrame('GameTooltip','BankInfoTooltip',UIParent,'GameTooltipTemplate');self.tooltip:Hide()
  self.menu=frame('Frame',win);self.menu:SetFrameStrata('TOOLTIP');backdrop(self.menu,nil,'menu');self.menu:Hide();self.menuButtons={}
  self.menu:EnableMouseWheel(true);self.menu:SetScript('OnMouseWheel',function(_,delta)
    self.menuOffset=math.max(0,math.min(math.max(0,#self.menuChoices-10),self.menuOffset-delta*3));self:DrawMenu()
  end)
  self.menu:RegisterEvent('GLOBAL_MOUSE_DOWN');self.menu:SetScript('OnEvent',function()
    if self.menu:IsShown()and (type(MouseIsOver)~='function' or (not MouseIsOver(self.menu)and not MouseIsOver(self.menuAnchor)))then self.menu:Hide()end
  end)
  if not ns.Model.CategoryName(self.prefs.category)then self.prefs.category='all'end
  if self.prefs.sort~='count'then self.prefs.sort='name'end
  self.widgets.category.label:SetText(ns.Model.CategoryLabel(self.prefs.category)..'  v')
  self.widgets.sort.label:SetText(self.prefs.sort=='count'and 'Quantity  v'or 'Name A-Z  v')
  self:SetView(self.prefs.view)
  win:SetScript('OnHide',function()self.tooltip:Hide();self.tooltipBinding=nil;self.menu:Hide();search:ClearFocus()end)
  win:SetScript('OnShow',function()self:FitScreen();if ns.Theme then ns.Theme:Refresh()end;if self.callbacks.OnShow then self.callbacks.OnShow()end end)
  if ns.Theme then ns.Theme:Start(self)end
  UISpecialFrames[#UISpecialFrames+1]='BankInfoWindow';win:Hide()
  return self
end
