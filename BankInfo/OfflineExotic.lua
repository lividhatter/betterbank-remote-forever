local _,ns=...
-- Complete original next/panel.lua exotic state/timing functions, adapted to
-- owned controllers; BetterBags (c) 2023 Antonio Lobato, MIT. Full MIT license
-- retained in OfflineNextPrimitives.lua and docs/THIRD-PARTY-NOTICES.md.
local API={};ns.OfflineExotic=API
function API.Install(self,view,p)
 local panelProto={}
 local style,pixel=p.primitives.style,p.primitives.pixel
 local glitch,shatter=p.primitives.glitch,p.primitives.shatter
 local nextSmoke,nextBats=p.primitives.smoke,p.primitives.bats
 local nextBeam,nextPaper,nextSheen=p.primitives.beam,p.primitives.paper,p.primitives.sheen
 local PANEL_LEVEL=self.frame:GetFrameLevel()
 local lift={IsHolding=function()return false end,Cursor=function()local x,y=GetCursorPosition();local s=UIParent:GetEffectiveScale();return x/s,y/s end}
 local chain={Arrived=function()end} -- paired panels remain D-isolated
 local tween={}
 function tween:Play(key,options)
  local serial=self.owner.serial
  local update,done=options.onUpdate,options.onDone
  options.onUpdate=function(v)if self.owner.serial==serial then update(v)end end
  if done then options.onDone=function()if self.owner.serial==serial then done()end end end
  self.owner.tween:Play(key==self.owner and self.owner.key or key,options)
 end
 tween.owner=self
 function tween:Stop(key,finish)self.owner.tween:Stop(key==self.owner and self.owner.key or key,finish)end
 function tween:IsPlaying(key)return self.owner.tween:IsPlaying(key==self.owner and self.owner.key or key)end
function panelProto:glitchIn(to, delay)
  local G = glitch:Spec()
  local O = G.Open
  local powerOn = O.PowerOn or 0
  local total = powerOn + O.Time
  local nextMoment = 0
  self:setOffset(to)
  self.frame:SetAlpha(0)
  tween:Play(self, {
    duration = total,
    delay = delay,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if glitch:Spec() == nil then
        -- Its theme went while it glitched in (another theme, Glitch Effects off): shown plainly, it finishes.
        glitch:Rest(self)
        self:setOffset(to)
        self.frame:SetAlpha(1)
        return
      end
      local t = p * total
      if t < powerOn then
        -- A line growing across its middle, then opening to its height, fading as it does.
        local f = t / powerOn
        local open = math.max(0, (f - 0.4) / 0.6)
        self.frame:SetAlpha(0)
        glitch:Beam(self, math.min(1, f / 0.4), open, 1 - 0.6 * open)
        return
      end
      if t >= nextMoment then
        nextMoment = t + G.Step
        local dx, alpha = glitch:Roll(self, 1 - (t - powerOn) / O.Time, true, true)
        self:setOffset(to + dx)
        self.frame:SetAlpha(alpha)
      end
    end,
    onStop = function()
      self:endGlitch(to)
    end,
    onDone = function()
      self:endGlitch(to)
      self.frame:SetFrameLevel(PANEL_LEVEL)
      self:finishShowing()
      chain:Arrived(self)
    end,
  })
end
function panelProto:glitchOut(from, to, done)
  local G = glitch:Spec()
  local C = G.Close
  local powerOff = C.PowerOff or 0
  local total = C.Time + powerOff
  local nextMoment = 0
  tween:Play(self, {
    duration = total,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      local t = p * total
      if t < C.Time then
        if t >= nextMoment then
          nextMoment = t + G.Step
          local dx, alpha = glitch:Roll(self, t / C.Time, true, true)
          self:setOffset(from + dx)
          self.frame:SetAlpha(alpha)
        end
        return
      end
      local f = powerOff > 0 and (t - C.Time) / powerOff or 1
      self.frame:SetAlpha(0)
      if f < 0.6 then
        glitch:Beam(self, 1, 1 - f / 0.6, 1)
      else
        local shrink = (f - 0.6) / 0.4
        glitch:Beam(self, 1 - shrink, 0, 1 - shrink)
      end
    end,
    onStop = function()
      self:endGlitch(from)
    end,
    onDone = function()
      self:endGlitch(from)
      self:setOffset(to)
      done()
    end,
  })
end
function panelProto:endGlitch(base)
  glitch:Rest(self)
  self.frame:SetAlpha(1)
  if not tween:IsPlaying(self) then
    self:setOffset(base)
  end
end
function panelProto:breakPoint()
  local x, y = lift:Cursor()
  local left, top, height, width = self:BodyRect()
  if x >= left and x <= left + width and y <= top and y >= top - height then
    return { x = x, y = y }
  end
  return nil
end
function panelProto:shatterIn(to, delay)
  local total = shatter:OpenTime()
  self:setOffset(to)
  self.frame:SetAlpha(0)
  local run ---@type NextShatterRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    delay = delay,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if not shatter:Opens() then
        -- Its theme went while it froze together (another theme, Ice Shatter off): shown plainly, it finishes.
        rest()
        self:setOffset(to)
        self.frame:SetAlpha(1)
        return
      end
      -- Its shards are cut where its body is once its delay is up (a chained bag waiting unseen is in place by then).
      run = run or shatter:Begin(self)
      self.frame:SetAlpha(run:Assemble(p * total))
    end,
    onStop = function()
      rest()
      self:endShatter(to)
    end,
    onDone = function()
      rest()
      self:endShatter(to)
      self.frame:SetFrameLevel(PANEL_LEVEL)
      self:finishShowing()
      chain:Arrived(self)
    end,
  })
end
function panelProto:shatterOut(from, to, done)
  local C = shatter:Spec().Close
  local total = (C.Frost or 0) + (C.Crack or 0)
  local run = shatter:Begin(self, self:breakPoint()) ---@type NextShatterRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if not shatter:Closes() then
        -- Its theme went while it froze: it closes plainly at the end.
        rest()
        return
      end
      if run ~= nil then
        run:Freeze(p * total)
      end
    end,
    onStop = function()
      rest()
      self:endShatter(from)
    end,
    onDone = function()
      if run ~= nil then
        run:Shatter()
        run = nil
      end
      self:endShatter(from)
      self:setOffset(to)
      done()
    end,
  })
end
function panelProto:smokeIn(to, delay)
  local total = nextSmoke:OpenTime()
  self:setOffset(to)
  self.frame:SetAlpha(0)
  local run ---@type NextSmokeRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    delay = delay,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if not nextSmoke:Opens() then
        -- Its theme went while it came in (another theme, Smoke Puff off): shown plainly, it finishes.
        rest()
        self:setOffset(to)
        self.frame:SetAlpha(1)
        return
      end
      -- Its smoke is laid over where its body is once its delay is up (a chained bag waiting unseen is in place by then).
      run = run or nextSmoke:Begin(self)
      self.frame:SetAlpha(run:Open(p * total))
    end,
    onStop = function()
      rest()
      self:endShatter(to)
    end,
    onDone = function()
      if run ~= nil then
        run:Linger(total)
        run = nil
      end
      self:endShatter(to)
      self.frame:SetFrameLevel(PANEL_LEVEL)
      self:finishShowing()
      chain:Arrived(self)
    end,
  })
end
function panelProto:batsOut(from, to, done)
  local run = nextBats:Begin(self, self:breakPoint()) ---@type NextBatRun?
  local shudder = nextBats:Spec().Close.Shudder or 0
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = shudder,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if not nextBats:Closes() then
        -- Its theme went while it trembled: it closes plainly at the end.
        rest()
        self:setOffset(from)
        return
      end
      if run ~= nil then
        self:setOffset(from + run:Shudder(p * shudder))
      end
    end,
    onStop = function()
      rest()
      self:endShatter(from)
    end,
    onDone = function()
      if run ~= nil then
        run:Break()
        run = nil
      end
      self:endShatter(from)
      self:setOffset(to)
      done()
    end,
  })
end
function panelProto:beamIn(to, delay)
  local total = nextBeam:OpenTime()
  self:setOffset(to)
  self.frame:SetAlpha(0)
  local run ---@type NextBeamRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    delay = delay,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if not nextBeam:Opens() then
        -- Its theme went while it beamed down (another theme, Transporter off): shown plainly, it finishes.
        rest()
        self:setOffset(to)
        self.frame:SetAlpha(1)
        return
      end
      -- Its beam is laid over where its body is once its delay is up (a chained bag waiting unseen is in place by then).
      run = run or nextBeam:Begin(self, "Open")
      self.frame:SetAlpha(run:Draw(p * total))
    end,
    onStop = function()
      rest()
      self:endShatter(to)
    end,
    onDone = function()
      if run ~= nil then
        run:Linger(total)
        run = nil
      end
      self:endShatter(to)
      self.frame:SetFrameLevel(PANEL_LEVEL)
      self:finishShowing()
      chain:Arrived(self)
    end,
  })
end
function panelProto:beamOut(from, to, done)
  local total = nextBeam:CloseTime()
  local run = nextBeam:Begin(self, "Close") ---@type NextBeamRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if not nextBeam:Closes() then
        -- Its theme went while it beamed up: shown plainly, it closes at the end.
        rest()
        self.frame:SetAlpha(1)
        return
      end
      if run ~= nil then
        self.frame:SetAlpha(run:Draw(p * total))
      end
    end,
    onStop = function()
      rest()
      self:endShatter(from)
    end,
    onDone = function()
      if run ~= nil then
        run:Linger(total)
        run = nil
      end
      self:endShatter(from)
      self:setOffset(to)
      done()
    end,
  })
end
function panelProto:sheenIn(to, delay)
  local total = nextSheen:OpenTime()
  local alpha = self.sheenShown or 0
  local start = nextSheen:OpenAt(alpha)
  self:setOffset(to)
  self.frame:SetAlpha(alpha)
  self.glass:SetPresence(alpha)
  local run ---@type NextSheenRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
    self.sheenShown = nil
  end
  tween:Play(self, {
    duration = math.max(0.01, total - start),
    delay = delay,
    from = start,
    to = total,
    ease = "linear",
    onUpdate = function(t)
      if not nextSheen:Opens() then
        -- Its theme went while it came in (another theme, Glass Sheen off): shown plainly, it finishes.
        rest()
        self:setOffset(to)
        self.frame:SetAlpha(1)
        self.glass:SetPresence(1)
        return
      end
      -- Its band is laid over its body as it begins: setOffset has put it where it rests.
      run = run or nextSheen:Begin(self, "Open")
      local shown = run:Draw(t)
      self.frame:SetAlpha(shown)
      self.glass:SetPresence(shown)
      self.sheenShown = shown
    end,
    onStop = function()
      rest()
      self:endShatter(to)
    end,
    onDone = function()
      if run ~= nil then
        run:Linger(total)
        run = nil
      end
      self.sheenShown = nil
      self:endShatter(to)
      self.frame:SetFrameLevel(PANEL_LEVEL)
      self:finishShowing()
      chain:Arrived(self)
    end,
  })
end
function panelProto:sheenOut(from, to, done)
  local total = nextSheen:CloseTime()
  local alpha = self.sheenShown or self.frame:GetAlpha()
  local start = nextSheen:CloseAt(alpha)
  local seen = alpha > 0.01
  local run ---@type NextSheenRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
    self.sheenShown = nil
  end
  tween:Play(self, {
    duration = math.max(0.01, total - start),
    from = start,
    to = total,
    ease = "linear",
    onUpdate = function(t)
      if not nextSheen:Closes() then
        -- Its theme went while it faded: shown plainly, it closes at the end.
        rest()
        self.frame:SetAlpha(1)
        self.glass:SetPresence(1)
        return
      end
      -- Its band laid over its body as it begins, and again if its theme comes back as it fades (found in the third
      -- review: held still at its starting alpha without one). Unseen without a band: kept unseen (the open it replaced
      -- has put it back at full) until it hides.
      if seen then
        run = run or nextSheen:Begin(self, "Close", alpha)
      end
      local shown = run ~= nil and run:Draw(t) or alpha
      self.frame:SetAlpha(shown)
      self.glass:SetPresence(shown)
      self.sheenShown = shown
    end,
    onStop = function()
      rest()
      self:endShatter(from)
    end,
    onDone = function()
      if run ~= nil then
        run:Linger(total)
        run = nil
      end
      self.sheenShown = nil
      self:endShatter(from)
      self:setOffset(to)
      done()
    end,
  })
end
function panelProto:paperIn(to, delay)
  local total = nextPaper:OpenTime()
  self:setOffset(to)
  self.frame:SetAlpha(0)
  local run ---@type NextPaperRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    delay = delay,
    from = 0,
    to = 1,
    ease = "linear",
    smooth = true,
    onUpdate = function(p)
      if not nextPaper:Opens() then
        -- Its theme went while it unfolded (another theme, Paper Folding off): shown plainly, it finishes.
        rest()
        self:setOffset(to)
        self.frame:SetAlpha(1)
        return
      end
      -- Its sheet is laid over where its body is once its delay is up (a chained bag waiting unseen is in place by then).
      run = run or nextPaper:Begin(self, "Open")
      self.frame:SetAlpha(run:Unfold(p * total))
    end,
    onStop = function()
      rest()
      self:endShatter(to)
    end,
    onDone = function()
      if run ~= nil then
        run:Linger()
        run = nil
      end
      self:endShatter(to)
      self.frame:SetFrameLevel(PANEL_LEVEL)
      self:finishShowing()
      chain:Arrived(self)
    end,
  })
end
function panelProto:paperOut(from, to, done)
  local total = nextPaper:GrabTime()
  local run = nextPaper:Begin(self, "Close") ---@type NextPaperRun?
  local function rest()
    if run ~= nil then
      run:Release()
      run = nil
    end
  end
  tween:Play(self, {
    duration = total,
    from = 0,
    to = 1,
    ease = "linear",
    smooth = true,
    onUpdate = function(p)
      if not nextPaper:Closes() then
        -- Its theme went as it was grabbed: it closes plainly at the end.
        rest()
        self:setOffset(from)
        return
      end
      if run ~= nil then
        self:setOffset(from + run:Grab(p * total))
      end
    end,
    onStop = function()
      rest()
      self:endShatter(from)
    end,
    onDone = function()
      if run ~= nil then
        run:Crumple()
        run = nil
      end
      self:endShatter(from)
      self:setOffset(to)
      done()
    end,
  })
end
function panelProto:endShatter(base)
  self.frame:SetAlpha(1)
  self.glass:SetPresence(1)
  if not tween:IsPlaying(self) then
    self:setOffset(base)
  end
end
function panelProto:burst()
  local G = glitch:Spec()
  local B = G and G.Bursts
  if not B then
    return
  end
  if InCombatLockdown() or tween:IsPlaying(self) or self:placedElsewhere() or lift:IsHolding() then
    self:scheduleBurst()
    return
  end
  local base = self.offset
  -- Where it last put the panel: anything else that places it (a flight, a placement) leaves it elsewhere.
  local written = base
  local displace = not self.frame:IsMouseOver()
  local layer = glitch:Layer(self)
  local nextMoment = 0
  tween:Play(layer, {
    duration = B.Time,
    from = 0,
    to = 1,
    ease = "linear",
    onUpdate = function(p)
      if tween:IsPlaying(self) then
        return
      end
      -- Something else took the panel over while it bursts (it is moved, sized, switches size or glides to one, or is
      -- placed): it stops, at rest, and leaves the panel to it.
      if self:placedElsewhere() or self.offset ~= written then
        tween:Stop(layer)
        return
      end
      local t = p * B.Time
      if t >= nextMoment or p >= 1 then
        nextMoment = t + G.Step
        local dx = glitch:Roll(self, math.sin(math.pi * p), displace, false)
        if displace then
          written = base + dx
          self:setOffset(written)
          -- A burst never flickers: setOffset fades a small panel by its distance from its place.
          self.frame:SetAlpha(1)
        end
      end
    end,
    onStop = function()
      glitch:Rest(self)
      -- Stopped part-way where it shoved the panel (it closes, or a parent hides it): back where it found it, unless
      -- something else has taken it over (placed it, or moves or sizes it now).
      if self.offset == written and not self:placedElsewhere() then
        self:setOffset(base)
      end
    end,
    onDone = function()
      -- Its last moment (at no strength) has put it back where it was.
      glitch:Rest(self)
      self:scheduleBurst()
    end,
  })
end
 for name,method in pairs(panelProto)do self[name]=method end
 function self:scheduleBurst()
  if self.burstTimer then self.burstTimer:Cancel();self.burstTimer=nil end
  self.burstToken=(self.burstToken or 0)+1
  local G=glitch:Spec();local B=G and G.Bursts
  if not B or not view.shown then return end
  local token=self.burstToken
  self.burstTimer=C_Timer.NewTimer(B.Every*(.4+1.2*glitch.Random()),function()
   if self.burstToken==token and view.shown then self.burstTimer=nil;self:burst()end
  end)
 end
 function self:stopBursts()
  self.burstToken=(self.burstToken or 0)+1
  if self.burstTimer then self.burstTimer:Cancel();self.burstTimer=nil end
  if self.glitch then tween:Stop(self.glitch)end
 end
 function self:placedElsewhere()return view.moving or view.sizing~=nil or self.morph~=nil or self.sizeGliding or false end
 function self:finishShowing()self.active=nil;self:scheduleBurst()end
 function self:setOffset(x)self:DrawOffset(x)end
 function self:BodyRect()return p:BodyRect()end
 function self:FillRect()return p:FillRect()end
 function self:ShowTitle(text)
  self.glitchMomentText=text
  self.title:SetText(text)
  for _,ghost in ipairs(self.ghosts or {})do ghost:SetText(text)end
 end
 function self:PlaceGhosts(spread)self.glitchSpread=spread;return p:PlaceGhosts(spread)end
 function self:PaperDecals()
  local out={};local box=view.body
  local top,bottom=box:GetTop(),box:GetBottom()
  for _,b in ipairs(view.cells)do
   local icon=b.icon;local file=icon and icon:GetTexture()
   if b.item and file~=nil and b:IsVisible()then
    local left,y=b:GetLeft(),b:GetTop();local right,low=b:GetRight(),b:GetBottom()
    if left and y<=top and low>=bottom then
     local s=b:GetEffectiveScale()/UIParent:GetEffectiveScale()
     out[#out+1]={left=left*s,top=y*s,width=(right-left)*s,height=(y-low)*s,texture=file}
    end
   end
  end
  return out
 end
 function self:ExoticOpen()
  local order={{'glitch',glitch},{'shatter',shatter},{'smoke',nextSmoke},{'beam',nextBeam},{'paper',nextPaper},{'sheen',nextSheen}}
  for _,entry in ipairs(order)do
   local name,m=entry[1],entry[2]
   if m:Opens()then
    self.active=name..'-open';self.exoticFamily=name
    local lock=name=='glitch' and style.Time.OpenCascadeDelay or m:OpenLock()
    if name~='glitch'then p.threads:DrawIn(lock)end
    self[name..'In'](self,0,0)
    self.content:Cascade(true,lock)
    return true
   end
  end
  self.exoticFamily=nil
 end
 function self:CloseFamily()
  for _,entry in ipairs({{'glitch',glitch},{'shatter',shatter},{'bats',nextBats},{'beam',nextBeam},{'paper',nextPaper},{'sheen',nextSheen}})do
   if entry[2]:Closes()then return entry[1]end
  end
 end
 function self:ExoticClose(from,to)
  self:setOffset(from)
  local order={{'glitch',glitch},{'shatter',shatter},{'bats',nextBats},{'beam',nextBeam},{'paper',nextPaper},{'sheen',nextSheen}}
  for _,entry in ipairs(order)do
   local name,m=entry[1],entry[2]
   if m:Closes()then
    self.active=name..'-close';self.exoticFamily=name
    local time=name=='shatter' and ((m:Spec().Close.Frost or 0)+(m:Spec().Close.Crack or 0)) or name=='bats' and (m:Spec().Close.Shudder or 0) or name=='paper' and m:GrabTime() or name~='glitch' and m:CloseTime()
    if time then
     -- Only finite reveal is allowed after semantic close; no idle ornaments.
     p.threads:Unravel(time)
     if p.threads.revealTime then
      local serial=self.serial
      p.threads.driver:SetScript('OnUpdate',function(_,dt)
       if view.closing and self.serial==serial then p.threads:Step(dt)end
      end)
     end
    end
    self[name..'Out'](self,from,to,function()
     -- Original layer runs outlive the panel. Hide the owned frame now without
     -- resetting the selected finite tail; immediate Hide/reopen cancels it.
     self.keepFinite=true;view:Hide();self.keepFinite=nil;self.tail=name
    end)
    return true
   end
  end
  self.exoticFamily=nil
 end
end
