local _,ns=...
-- Owned ordinary panel transitions. Source: BetterBags next/panel.lua and
-- window/window.lua (c) 2023 Antonio Lobato, MIT; complete notice OfflineMotion.lua.
local API={};ns.OfflineTransitions=API
local function addAnimations(group, specs)
  local fromAlpha
  for _, spec in ipairs(specs) do
    local anim = group:CreateAnimation(spec.Type)
    anim:SetDuration(spec.Duration or 0.1)
    if spec.Smoothing ~= nil then
      anim:SetSmoothing(spec.Smoothing)
    end
    if spec.Delay ~= nil then
      anim:SetStartDelay(spec.Delay)
    end
    if spec.Type == "Alpha" then
      anim:SetFromAlpha(spec.From or 0)
      anim:SetToAlpha(spec.To or 1)
      if fromAlpha == nil then
        fromAlpha = spec.From or 0
      end
    elseif spec.Type == "Translation" then
      anim:SetOffset(spec.X or 0, spec.Y or 0)
    elseif spec.Type == "Scale" then
      local from, to = spec.From or { 1, 1 }, spec.To or { 1, 1 }
      anim:SetScaleFrom(from[1], from[2])
      anim:SetScaleTo(to[1], to[2])
      if spec.Origin ~= nil then
        anim:SetOrigin(spec.Origin.Point or "CENTER", spec.Origin.X or 0, spec.Origin.Y or 0)
      end
    end
  end
  return fromAlpha
end
function API.Create(view)
 local self={view=view,frame=view.window,tween=view.motion.tween,key={},sizeGlideKey={},serial=0,root={}}
 local style,pixel,controls,panel
 local chain={RestOffset=function()return 0 end,Arrived=function()end,ChainedSide=function()end,Follower=function()end,SmallAnchorOf=function()end,Update=function()end}
 local database={}
 function database:GetNextSmallSize()return self.owner.resetSaved end
 function database:SetNextSmallSize()self.owner.resetSaved=nil end
 function database:GetNextAutosize()return view.contract.settings.next.autosize end
 database.owner=self
 local motion=view.motion.motion
 local context={New=function()return {}end}
 local tween={}
 function tween:Play(key,options)
  local serial=self.owner.serial;local update,done=options.onUpdate,options.onDone
  options.onUpdate=function(v)if self.owner.serial==serial then update(v)end end
  if done then options.onDone=function()if self.owner.serial==serial then done()end end end
  self.owner.tween:Play(key,options)
 end
 tween.owner=self
 function tween:Stop(key,finish)self.owner.tween:Stop(key,finish)end
 local render={Invalidate=function()
  if not self.morph and self.active=='morph'then self.active=nil end
  if not self.sizeGliding and (self.active=='snap' or self.active=='reset')then self.active=nil;panel.sizeGliding=nil end
  self:Reflow()
 end}
 local stateKeys={active=true,offset=true,pendingOpen=true,morph=true,morphFrom=true,rest=true,before=true,mode=true,sizeGliding=true,snap=true,closing=true}
 setmetatable(self,{__index=function(_,key)if not stateKeys[key]then return panel and panel[key]end end})
 function self:IsSmall()return self.size=='small'end
 function self:Scale()return self.rest.scale end
 function self:PixelUnit()return panel:PixelUnit()end
 function self:SmallWidth()return self.rest.w end
 function self:SmallHeight()return self.rest.h end
 function self:SmallSize()return self.rest.w,self.rest.h,self.rest.w end
 function self:Held()return view:AnchorState()=='locked'end
 function self:HeldEdge()local p=view.prefs.offline.position;return p and p.point:find('TOP') and 'TOP' or 'BOTTOM'end
 function self:HeldCorner()local r=self.rest;return r.x*r.scale,self:HeldEdge()=='TOP' and r.y*r.scale or (r.y-r.h)*r.scale end
 function self:clampPlace()return self.rest.x*self.rest.scale,self.rest.y*self.rest.scale end
 function self:saveSized()end
 self.scroll={scrollBox={GetDerivedScrollOffset=function()return view.offset end}}
 self.content={SetInstant=function(_,on)self.instant=on end}
 function self:MinWidth()return panel:MinWidth()end
 function self:MinHeight()return panel:MinHeight()end
 function self:FitTitle()panel:FitTitle()end
 function self:recordSizing()end
 function self:setOffset(x)self:DrawOffset(x)end
 function self:Reflow()
  if not panel or not view.shown then return end
  if self.active=='reset' then
   local width=math.max(1,self.frame:GetWidth()-panel:ContentRoom())
   view.layout=ns.OfflineLayout.Build(view.display,view.contract,view.body:GetWidth(),panel.textWidths,width,view.retainedLayout,true)
   panel.content=view.layout
  end
  if self.active=='snap' or self.active=='reset' then
   panel:FitTitle();panel:shapeCorners()
   local sizing=view.sizing;view.sizing='transition';view:RenderVisible();view.sizing=sizing
  end
 end
 function self:BodyLeft()return self.rest.bodyLeft end
 function self:BodyWidth()return self.rest.bodyWidth end
 function self:Width()return self.rest.w end
 function self:BodyRect()
  local r=self.rest;return (r.x+r.bodyLeft)*r.scale,r.y*r.scale,r.h*r.scale,r.bodyWidth*r.scale,r.scale
 end
 function self:SetDocked(on)self.docked=on end
 function self:ApplyGeometry()
  self:Restore(self.rest)
  panel.feather:SetShown(not self:IsSmall());panel.outerFeather:Hide()
  local shown=panel:EdgeAlphaFor(self:IsSmall())>0
  for _,edge in ipairs(panel.edges)do edge:SetShown(shown)end
  controls:ShowOutlines(panel.edgeOutlines,shown)
 end
 function self:Capture()
  local f=self.frame;local s=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
  local p=view.contract and view.contract.design=='next' and view.nextPresenter
  return {x=f:GetLeft(),y=f:GetTop(),w=f:GetWidth(),h=f:GetHeight(),scale=s,
   bodyLeft=p and p:BodyLeft() or 0,bodyWidth=p and p:BodyWidth() or f:GetWidth(),
   ribbon=p and p.ribbonLength or 0,full=p and not p:IsSmall() and 1 or 0,
   edge=p and p:EdgeAlphaFor(p:IsSmall()) or 0}
 end
 function self:Restore(r)
  local f=self.frame;f:SetScale(r.scale);f:ClearAllPoints()
  f:SetPoint('TOPLEFT',UIParent,'BOTTOMLEFT',r.x,r.y);f:SetSize(r.w,r.h)
 end
 function self:WantOpen()
  self.reopenSheen=self.sheenShown
  if view.nextPresenter then view.nextPresenter.primitives:StopExotic(self)end
  self.tail=nil
  self.reopenOffset=view.closing and self.offset or nil
  self.pendingOpen=true
 end
 function self:Cancel(settle,preserveOpen)
  local wanted=preserveOpen and self.pendingOpen
  if self.stopBursts then self:stopBursts()end
  self.serial=self.serial+1;self.tween:Stop(self.key)
  if view.nextPresenter and not self.keepFinite then view.nextPresenter.primitives:StopExotic(self);self.tail=nil end
  for _,g in ipairs({self.showAnimation or false,self.hideAnimation or false})do if g then g:Stop()end end
  if self.morph then self.tween:Stop(self.morph);self.morph=nil end
  self.tween:Stop(self.sizeGlideKey);self.sizeGliding,self.snap=nil,nil
  if panel then panel.sizeGliding=nil end
  if not settle then
   self.pendingResize,self.pendingReset=nil,nil
   self.gripHover={}
   for _,grip in pairs(view.grips or {})do self.tween:Stop(grip);grip:SetAlpha(grip.gripRest or 0)end
  end
  self.active,self.offset,self.pendingOpen=nil,0,wanted
  if settle and self.rest then self:Restore(self.rest)end
  self.frame:SetAlpha(1)
 end
 function self:DrawOffset(x)
  local p,r=view.nextPresenter,self.rest
  if not p or not r then return end
  self.offset=x;view:ClearTooltip()
  local unit=p:PixelUnit();local pixel=p.primitives.pixel;local scale=p:Scale()
  self.frame:ClearAllPoints()
  self.frame:SetPoint('TOPLEFT',UIParent,'BOTTOMLEFT',pixel:SnapIn(unit,r.x+x/scale),pixel:SnapIn(unit,r.y))
  if p:IsSmall()then self.frame:SetAlpha(1-math.min(1,math.abs(x)/p.primitives.style.Small.Slide))else self.frame:SetAlpha(1)end
 end
 function self:Grip(side,hover,now)
  if not view.shown or view.contract.design~='next'then return end
  self.grips=view.grips;self.gripHover=self.gripHover or {};self.gripHover[side]=hover==true;self.sizing=view.sizing
  self:fadeGrip(side,now)
 end
 function self:Classic(open)
  self.serial=self.serial+1;local serial=self.serial
  for _,g in ipairs({self.showAnimation or false,self.hideAnimation or false})do if g then g:Stop()end end
  local c=view.contract;local specs=c.style.classic.bag.Animations
  if self.classicStamp~=c.revision.theme then
   for _,g in ipairs({self.showAnimation or false,self.hideAnimation or false})do if g then g:RemoveAnimations()end end
   self.showAnimation,self.hideAnimation=nil,nil;self.fromAlpha=1
   if type(specs)=='table'then
    if type(specs.Show)=='table'then self.showAnimation=self.frame:CreateAnimationGroup();self.fromAlpha=addAnimations(self.showAnimation,specs.Show) or 1 end
    if type(specs.Hide)=='table'then self.hideAnimation=self.frame:CreateAnimationGroup();addAnimations(self.hideAnimation,specs.Hide)end
   end
   self.classicStamp=c.revision.theme
  end
  local g=open and self.showAnimation or self.hideAnimation
  if not c.settings.shared.enableBagFading or not g then
   self.active=nil;self.frame:SetAlpha(1);if not open then view:Hide()end;return
  end
  self.active=open and 'classic-open' or 'classic-close'
  g:SetScript('OnFinished',function()
   if self.serial~=serial then return end
   self.active=nil;self.frame:SetAlpha(1)
   if not open then view:Hide()end
  end)
  g:SetScript('OnStop',function()if self.serial==serial then self.frame:SetAlpha(1);self.active=nil end end)
  if open then self.frame:SetAlpha(self.fromAlpha)end
  g:Play()
 end
 function self:Open()
  if view.contract.design=='classic'then self.pendingOpen=nil;return self:Classic(true)end
  local p=view.nextPresenter;if not p then return end
  local style=p.primitives.style
  local hidden=-(p:IsSmall() and style.Small.Slide or style.WIDTH+style.OVERREACH)
  local from=self.reopenOffset or hidden;self.reopenOffset=nil
  self.pendingOpen=nil;self.active='open';self.serial=self.serial+1;local serial=self.serial
  if self.exoticInstalled~=p then ns.OfflineExotic.Install(self,view,p);self.exoticInstalled=p end
  self.sheenShown=self.reopenSheen;self.reopenSheen=nil
  if self:ExoticOpen()then return end
  -- Exact ordinary moveIn fallback and independent Threads draw-in.
  p.threads:DrawIn(style.Time.OpenCascadeDelay)
  self.tween:Play(self.key,{duration=style.Time.Open,from=from,to=0,
   ease=style:Ease(p:IsSmall() and 'SmallOpen' or 'Open'),onUpdate=function(x)
    if self.serial==serial then self:DrawOffset(x)end
   end,onDone=function()if self.serial==serial then self.active=nil;self:DrawOffset(0);self:scheduleBurst()end end})
 end
 function self:Glitching()
  return self.glitch and (self.active=='glitch-open' or self.active=='glitch-close' or self.tween:IsPlaying(self.glitch))
 end
 function self:BeforeRender()
  self.glitchPaint=self:Glitching() and {text=self.glitchMomentText,spread=self.glitchSpread} or nil
  self.exoticPaint=self.active and self.active:find('-',1,true) and view.contract.design=='next' and {alpha=self.frame:GetAlpha(),offset=self.offset,sheen=self.sheenShown} or nil
  if self.active=='open' and panel and panel.size~=view.contract.settings.next.size then self.tween:Stop(self.key,true)end
  self.before=self:Capture()
 end
 function self:Settle()
  if self.sizeGliding then self:endSizeGlide()end
  if self.morph then self:endMorph()end
  if self.active=='open'then self.tween:Stop(self.key,true)end
  self:Cancel(true);if panel and self.rest and view.contract.design=='next'then self:ApplyGeometry()end
 end
 function self:Close(from)
  if view.contract.design=='classic'then return self:Classic(false)end
  local p=view.nextPresenter;local style=p.primitives.style
  self:Restore(self.rest)
  self.active='close';self.serial=self.serial+1;local serial=self.serial
  if self.exoticInstalled~=p then ns.OfflineExotic.Install(self,view,p);self.exoticInstalled=p end
  self.frame:SetAlpha(self.closeAlpha or 1);self.closeAlpha=nil
  self.sheenShown=self.closeSheen;self.closeSheen=nil
  local to=-(p:IsSmall() and style.Small.Slide or style.WIDTH+style.OVERREACH)
  if self:ExoticClose(from,to)then return end
  self.tween:Play(self.key,{duration=style.Time.Close,from=from,to=to,
   ease=style:Ease(p:IsSmall() and 'SmallClose' or 'Close'),onUpdate=function(x)
    if self.serial==serial then self:DrawOffset(x)end
   end,onDone=function()if self.serial==serial then view:Hide()end end})
 end
 function self:AfterRender()
  self.content.order={}
  local p=view.nextPresenter
  if p then for _,box in ipairs(view.layout.sections)do local section=p.sections[box.key];if section then self.content.order[#self.content.order+1]=section end end end
  function self.content:Cascade(all,delay)
   if p then view.motion:Cascade(self.order,p.primitives.style,p.primitives.pixel,all,delay)end
  end
  local previous=self.mode
  self.rest=self:Capture()
  if view.contract.design~='next' then
   self.mode='classic'
   if self.pendingOpen and view.shown then self:Open()end
   return
  end
  panel=view.nextPresenter;style=panel.primitives.style;pixel=panel.primitives.pixel;controls=panel.primitives.controls
  self.size=panel.size;self.mode='next:'..self.size;self.ribbonLength=self.rest.ribbon
  if view.nextPresenter.viewportIncompatible then self:Cancel(false);return end
  if self.pendingOpen and view.shown then self:Open()
  elseif previous and previous:match('^next:') and previous~=self.mode and view.shown then
   local from=self.before
   self.morphFrom=self.morph and self.morph.at or {x=(from.x+from.bodyLeft)*from.scale,y=from.y*from.scale,
    w=from.bodyWidth*from.scale,h=from.h*from.scale,scale=from.scale,ribbon=from.ribbon,full=from.full,outer=0,edge=from.edge}
   if self.morph then self.tween:Stop(self.morph);self.morph=nil end
   self.serial=self.serial+1;self.active='morph';self:Morph()
  elseif self.pendingResize and view.shown then
   local resize=self.pendingResize;self.pendingResize=nil
   self.serial=self.serial+1;self.active='snap';panel.sizeGliding=true
   self:Restore(self.rest)
   local r=resize.from;local to=self.rest;local ends=resize.side=='LEFT' and r.x+r.w-to.w or r.x
   self:snapTo(resize.side,r.x,r.y,r.w,to.w,math.abs(to.x-ends)>.01 and to.x or nil,r.h,math.abs(to.y-r.y)>.01 and to.y or nil)
  elseif self.pendingReset and view.shown then
   local reset=self.pendingReset;self.pendingReset=nil
   self.serial=self.serial+1;self.active='reset';panel.sizeGliding=true
   self.resetSaved=reset.saved;self.placeX=reset.from.x*reset.from.scale;self.placeY=reset.from.y*reset.from.scale;self.offset=0
   self:Restore(reset.from);self:ResetSize(reset.side)
  elseif self.active=='morph' and self.morph then self.morph.draw()
  elseif self.active=='open'then self:DrawOffset(self.offset or 0)
  elseif self.exoticPaint and self.active then
   self:DrawOffset(self.exoticPaint.offset or 0);self.frame:SetAlpha(self.exoticPaint.alpha)
   self.sheenShown=self.exoticPaint.sheen
   if self.sheenShown then panel.glass:SetPresence(self.sheenShown)end
  end
  self.exoticPaint=nil
  if self.glitchPaint and self:Glitching()then
   if self.glitchPaint.text then self:ShowTitle(self.glitchPaint.text)end
   self:PlaceGhosts(self.glitchPaint.spread)
  end
  self.glitchPaint=nil
 end
function self:Morph()
  local from = self.morphFrom --[[@as NextMorphPoint]]
  self.morphFrom = nil
  local small = self:IsSmall()
  self.offset = small and 0 or chain:RestOffset(self)
  self.target = self.offset
  self:ApplyGeometry()
  local tx, ty, th, tw, ts = self:BodyRect()
  -- The content is laid out in the panel's own units.
  if tw / ts < from.w / from.scale - 0.5 then
    render:Invalidate(self.root)
  end
  local toRibbon = self.ribbonLength
  self:SetDocked(false)
  local frame, feather, edges, outerFeather = self.frame, self.feather, self.edges, self.outerFeather
  feather:Show()
  -- A full panel away from its screen edge has a far feather too (SetDocked): it fades with the near
  -- one (at.outer), and the switch's end decides whether it shows (ApplyGeometry).
  outerFeather:Show()
  if small then
    feather:ClearAllPoints()
    if self.side == "LEFT" then
      feather:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
      feather:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 0)
    else
      feather:SetPoint("TOPRIGHT", frame, "TOPLEFT", 0, 0)
      feather:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 0, 0)
    end
    feather:SetWidth(style.FEATHER)
  end
  -- The border fades across the switch, when the theme has one: a theme without one never colors its lines, which
  -- showed white (reported in game with Guild Wars 2).
  local bordered = style.Theme.Panel.Edge and true or false
  for _, edge in ipairs(edges) do
    edge:SetShown(bordered)
  end
  controls:ShowOutlines(self.edgeOutlines, bordered)
  -- The frame is the body plus the feather at full size: only the body's width glides.
  local bodyLeft, extra = self:BodyLeft(), self:Width() - self:BodyWidth()
  local at = { x = from.x, y = from.y, h = from.h, w = from.w, scale = from.scale, ribbon = from.ribbon,
    full = from.full, outer = from.outer, edge = from.edge }
  ---@type NextMorph
  local morph = { at = at, finish = function() end }
  self.morph = morph

  -- The body's place and size are on the screen and its scale glides with them (a small panel's Bag
  -- Scale, 1 at full size); the frame's anchor and size are in its own units.
  local function draw()
    view:ClearTooltip()
    local sc = at.scale
    frame:SetScale(sc)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at.x / sc - bodyLeft, at.y / sc)
    frame:SetSize(at.w / sc + extra, at.h / sc)
    self:paintFeathers(at.full, at.outer)
    self:paintEdges(at.edge)
    self.ribbonLength = at.ribbon
    for _, line in ipairs(self.ribbonLines) do
      line:SetWidth(at.ribbon)
    end
  end

  morph.draw = draw
  morph.finish = function()
    self.morph = nil
    self:paintFeathers(1, 1)
    self:paintEdges(1)
    self:ApplyGeometry()
    render:Invalidate(self.root)
    chain:Arrived(self)
  end

  -- The glide: the body and the beam, with the feathers (shrinking) or the border (growing) fading out.
  local function glide(after)
    local x0, y0, h0, w0, s0, r0 = at.x, at.y, at.h, at.w, at.scale, at.ribbon
    local f0, o0, e0 = at.full, at.outer, at.edge
    local f1, o1, e1 = f0, o0, e0
    if small then
      f1, o1 = 0, 0
    else
      e1 = self:EdgeAlphaFor(false)
    end
    if math.abs(tx - x0) < 0.01 and math.abs(ty - y0) < 0.01 and math.abs(th - h0) < 0.01
      and math.abs(tw - w0) < 0.01 and math.abs(ts - s0) < 0.0001 and math.abs(toRibbon - r0) < 0.01
      and math.abs(f1 - f0) < 0.001 and math.abs(o1 - o0) < 0.001 and math.abs(e1 - e0) < 0.001 then
      after()
      return
    end
    tween:Play(morph, {
      duration = style.Time.Morph,
      from = 0,
      to = 1,
      ease = style:Ease("Morph"),
      onUpdate = function(t)
        at.x = x0 + (tx - x0) * t
        at.y = y0 + (ty - y0) * t
        at.h = h0 + (th - h0) * t
        at.w = w0 + (tw - w0) * t
        at.scale = s0 + (ts - s0) * t
        at.ribbon = r0 + (toRibbon - r0) * t
        at.full = f0 + (f1 - f0) * t
        at.outer = o0 + (o1 - o0) * t
        at.edge = e0 + (e1 - e0) * t
        draw()
      end,
      onDone = after,
    })
  end

  -- The fade: the small border (shrinking) or the feathers (growing) fading in, for the share of
  -- MorphFade they have to go. The far feather only away from the screen edge (SetDocked).
  local toOuter = (not small and self.offset ~= 0) and 1 or 0
  local function fade(after)
    local f0, o0, e0 = at.full, at.outer, at.edge
    local f1, o1, e1 = f0, o0, self:EdgeAlphaFor(true)
    if not small then
      f1, o1, e1 = 1, toOuter, e0
    end
    local share = math.max(math.abs(f1 - f0), math.abs(o1 - o0), math.abs(e1 - e0))
    if share < 0.001 then
      after()
      return
    end
    tween:Play(morph, {
      duration = style.Time.MorphFade * share,
      from = 0,
      to = 1,
      ease = style:Ease("MorphFade"),
      onUpdate = function(t)
        at.full = f0 + (f1 - f0) * t
        at.outer = o0 + (o1 - o0) * t
        at.edge = e0 + (e1 - e0) * t
        draw()
      end,
      onDone = after,
    })
  end

  draw()
  glide(function()
    fade(morph.finish)
  end)
end
function self:snapTo(side, x, y, w, layout, toX, h, toY)
  local frame = self.frame
  local width, height = self:SmallWidth(), self:SmallHeight()
  h = h or height
  local overshoot = motion.SnapOvershoot(w, width, self:MinWidth())
  local overshootH = motion.SnapOvershoot(h, height, self:MinHeight())
  -- How far along a size is from its start to its end, by the size it has now (so the edge it moves keeps the side across
  -- still through the bounce); by the glide's progress for a size that does not change.
  local function along(from, to, now, p)
    if math.abs(to - from) < 1e-6 then
      return p
    end
    return (now - from) / (to - from)
  end
  -- Whether it moves the side a bag chained to it hangs from (chain:ChainedSide): its edge on that side, both edges, or its top.
  -- A grip's never does (it has none there, and keeps the top), nor a glide its place holds that side for: the bag beside it is
  -- left where it is.
  local function carries()
    return toX ~= nil or toY ~= nil or chain:ChainedSide(self) == side
  end
  self.snap = { layout = layout, body = width }
  self.sizeGliding = true
  tween:Play(self.sizeGlideKey, {
    duration = style.Time.Snap,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      -- Its size and its left edge in whole pixels, as a grip dragged sizes it: its scroll box clips what it holds, and a
      -- clipping frame's edge between two pixels drew what it holds stretched across the fraction (texture-sharpening.md §5).
      local unit = self:PixelUnit()
      local current = pixel:LengthIn(unit, motion.SnapSizeAt(w, width, overshoot, p))
      local tall = pixel:LengthIn(unit, motion.SnapSizeAt(h, height, overshootH, p))
      local left = side == "LEFT" and x + w - current or x
      if toX ~= nil then
        left = pixel:SnapIn(unit, x + (toX - x) * along(w, width, current, p))
      end
      local top = y
      if toY ~= nil then
        top = pixel:SnapIn(unit, y + (toY - y) * along(h, height, tall, p))
      end
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
      frame:SetSize(current, tall)
      self:FitTitle()
      render:Invalidate(self.root)
      self:recordSizing("snap")
      -- Its spot follows where it is now (LivePlace): one gliding into it glides toward it as it is now (spotGlide); one busy
      -- otherwise is left to it, its spot moved (spotMoved), and settles once this ends (chain:Update), or, one a grip or a
      -- snap of its own holds, which that update leaves alone, as its snap ends; placed on its spot, it owes nothing. A
      -- burst's shove is no matter: placing it ends the burst. The bag beside it is read each frame: one can be dropped
      -- beside it, and chained, while it glides.
      local follower = chain:Follower(self)
      if follower ~= nil and carries() then
        if not follower:busy() then
          follower.placeX, follower.placeY = follower:SmallPlace()
          follower.spotMoved = nil
          follower:setOffset(0)
        elseif follower.spotGlide ~= nil then
          follower.spotGlide()
        else
          follower.spotMoved = true
        end
      end
    end,
    onDone = function()
      self.sizeGliding = false
      self.snap = nil
      frame:SetSize(width, height)
      self:setOffset(0)
      self:FitTitle()
      render:Invalidate(self.root)
      self:recordSizing("snapped")
      -- The chain settles where it moved the side a bag chained to it hangs from, or its own spot moved under it. Ended
      -- early (endSizeGlide), what ended it places the panel itself: a size switch has let go of the braid, which settling
      -- the chain here would couple again while the pair switches.
      if not self.glideCut and (self.spotMoved or carries()) then
        chain:Update(context:New("NextPanelSnapped"))
      end
    end,
  })
end
function self:ResetSize(side)
  if self.closing then
    return "closing"
  end
  if self:Held() then
    return "locked"
  end
  if database:GetNextSmallSize(self.kind) == nil then
    return "default"
  end
  self:endMorph()
  self:endSizeGlide()
  tween:Stop(self, true)
  local frame = self.frame
  local x0, y0 = self.placeX + self.offset, self.placeY
  local w0, h0 = frame:GetWidth(), frame:GetHeight()
  database:SetNextSmallSize(self.kind, nil, nil)
  local w1, h1, fitted = self:SmallSize()
  self.smallWidth, self.smallHeight, self.restingWidth = w1, h1, fitted
  -- Places on the screen, sizes in its own units. The edge it holds where it stands (chained, the one it lines up with its
  -- partner by); autosized and apart, the one it holds.
  local s = self:Scale()
  local heldY = select(2, self:HeldCorner())
  local held = database:GetNextAutosize(self.kind) and chain:SmallAnchorOf(self) == nil
  local toTop
  if self:HeldEdge() == "TOP" then
    toTop = held and heldY or y0
  else
    toTop = (held and heldY or y0 - h0 * s) + h1 * s
  end
  local x1, y1 = self:clampPlace(side == "LEFT" and x0 + (w0 - w1) * s or x0, toTop)
  self.placeX, self.placeY = x1, y1
  self.offset = 0
  self:saveSized(x1, y1)
  self.keptScroll = self.scroll.scrollBox:GetDerivedScrollOffset()
  self.sizeGliding = true
  self.content:SetInstant(true)
  tween:Play(self.sizeGlideKey, {
    duration = style.Time.Resize,
    from = 0,
    to = 1,
    ease = style:Ease("Resize"),
    onUpdate = function(t)
      -- In whole pixels, size and corner, as a grip dragged sizes it (texture-sharpening.md §5): the corner across from
      -- the grip glides on whole pixels and the moving side follows the size.
      local unit = self:PixelUnit()
      local w, h = pixel:LengthIn(unit, w0 + (w1 - w0) * t), pixel:LengthIn(unit, h0 + (h1 - h0) * t)
      local top = pixel:SnapIn(unit, (y0 + (y1 - y0) * t) / s)
      local left
      if side == "LEFT" then
        local r0, r1 = x0 / s + w0, x1 / s + w1
        left = pixel:SnapIn(unit, r0 + (r1 - r0) * t) - w
      else
        left = pixel:SnapIn(unit, (x0 + (x1 - x0) * t) / s)
      end
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
      frame:SetSize(w, h)
      self:FitTitle()
      render:Invalidate(self.root)
      self:recordSizing("reset")
    end,
    onDone = function()
      self.sizeGliding = false
      self.content:SetInstant(false)
      frame:SetSize(w1, h1)
      self:setOffset(0)
      self:FitTitle()
      render:Invalidate(self.root)
      self:recordSizing("reset done")
    end,
  })
  return "resetting"
end
function self:endMorph()
  local morph = self.morph
  if morph ~= nil then
    tween:Stop(morph)
    morph.finish()
  end
end
function self:endSizeGlide()
  if self.sizeGliding then
    self.glideCut = true
    tween:Stop(self.sizeGlideKey, true)
    self.glideCut = nil
  end
end
function self:fadeGrip(side, now)
  local grip = self.grips[side]
  local wanted = not style.Small.Grip.ShowOnHover or self.gripHover[side] or self.sizing == side
  local to = wanted and 1 or 0
  if now then
    tween:Stop(grip)
    grip:SetAlpha(to)
    return
  end
  tween:Play(grip, {
    duration = style.Time.Hover,
    from = grip:GetAlpha(),
    to = to,
    ease = style:Ease("Hover"),
    onUpdate = function(v)
      grip:SetAlpha(v)
    end,
  })
end
 return self
end
