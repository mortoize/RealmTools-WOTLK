-- Bounded read-only recovery. Historical observations never grant execution.
local _,ns=...
local RT=ns.RT;local A=RT.Access
local modules={"playerbots","dungeonmaster"}
local roots={bots={"playerbots"},ff={"ff"},dm={"dm"},gm={"gm","modify","lookup","character","learn","reset"},more={"treasure"}}
local delays={2,5,10}
local function shown() return RT.window and RT.window:IsShown() end
local function idle() return not RT.Broker.active and #RT.Broker.queue==0 and not A.busy and #A.queue==0 and not A.renewing end

function A:Observe(scope,code)
 self.observations=self.observations or {}
 local previous=self.observations[scope]
 local good=code=="available" or code=="guest"
 self.observations[scope]={code=code,at=GetTime(),identity=RT:Identity(),successAt=good and GetTime() or previous and previous.successAt}
end
function A:ModuleObservation(id,present,state)
 self:Observe(id,present and "available" or (state=="handler_complete" or state=="invalid_response") and "unsupported" or state=="timeout" and "timeout" or "connection_error")
end
function A:OwnObservation(id)
 local a=RT.modules[id].access
 local code=a.moduleState=="disabled" and "disabled" or a.moduleState=="not_ready" and "initializing"
  or id=="playerbots" and not a.runtimeReady and "initializing"
  or a.ownAccess and "available" or id=="dungeonmaster" and a.groupCoverage and "guest" or "denied"
 self:Observe(id,code)
 self:StartReadyRecovery()
end
function A:InitializingModules()
 local rows={}
 for _,id in ipairs(modules) do
  local a=RT.modules[id].access
  if RT.db.modules[id]~=false and a and a.identity==RT:Identity() and
   (a.moduleState=="not_ready" or id=="playerbots" and a.moduleState=="enabled" and a.runtimeReady==false) then rows[#rows+1]=id end
 end
 return rows
end
function A:StartReadyRecovery()
 if self.recoveryStopped or not shown() or self.readyRecovery or self.readyAttemptSession==self.viewSession or #self:InitializingModules()==0 then return end
 self.readyAttemptSession=self.viewSession
 self.readyRecovery={identity=RT:Identity(),attempts=0,due=GetTime()+delays[1],deadline=GetTime()+120}
 RT.Broker:Wake()
end
function A:ViewOpened()
 self.viewSession=(self.viewSession or 0)+1
 self.recoveryStopped=nil;self.recoveryBlocked=nil;self.lastViewRefreshAt=nil
 self:StartReadyRecovery()
end
function A:StopRecovery(stopDiscovery)
 self.recoveryStopped=true;self.recovery=nil;self.readyRecovery=nil
 if RT.CancelAccessView then RT:CancelAccessView() end
 if stopDiscovery then
  self.discoveryEpoch=(self.discoveryEpoch or 0)+1
  self.pending={};self.queue={};self.busy=nil;self.coverageDue=nil;self.groupReadPending=nil
 end
 RT.Broker:Wake()
end
function A:NeedsViewRefresh(module)
 if module=="core" or module=="history" or self.recoveryStopped then return false end
 local localID=({bots="playerbots",ff="fastforward",dm="dungeonmaster"})[module]
 if localID and RT.db.modules[localID]==false then return false end
 if self.recovery then return true end
 if self.recoveryBlocked then return false end
 if not self.lastProbeAt or not roots[module] then return false end
 local attempt=self.lastViewRefreshAt or -math.huge
 local function expired(row)
  return row and row.at~=-math.huge and row.identity==RT:Identity() and row.at>=attempt and GetTime()-row.at>self.ttl
 end
 if self.lastProbeAt>=attempt and GetTime()-self.lastProbeAt>self.ttl then return true end
 for _,root in ipairs(roots[module]) do if expired(self.branches[root]) then return true end end
 local id=module=="bots" and "playerbots" or module=="dm" and "dungeonmaster"
 return id and RT.db.modules[id]~=false and expired(RT.modules[id].access) or false
end
function A:RequestViewRefresh()
 if self.recovery then return self.recovery end
 if self.recoveryStopped then return nil end
 local now=GetTime()
 self.lastViewRefreshAt=now
 self.recovery={identity=RT:Identity(),stage="pending",requestedAt=now,deadline=now+120}
 RT.Broker:Wake()
 return self.recovery
end
function A:RefreshVisibleCapabilities()
 local root=self.branches[""]
 if shown() and not self.recoveryStopped and not self.recoveryBlocked and not self.recovery and self.lastProbeAt and
  root and root.identity==RT:Identity() and GetTime()-self.lastProbeAt>self.ttl then self:RequestViewRefresh() end
end
function A:RootFresh()
 local root=self.branches[""]
 return root and root.identity==RT:Identity() and GetTime()-root.at<=self.ttl
end
function A:RecoveryWork()
 return self.recovery~=nil or self.readyRecovery~=nil
end
function A:FinishRecovery(code)
 self.recovery=nil
 local ticket=RT.runtime.accessResume
 if code=="complete" and self:RootFresh() and (not ticket or RT:PageAvailable(ticket.module,ticket.page)) then self.lastViewRefreshAt=nil;self.recoveryBlocked=nil
 else self.recoveryBlocked=true end
 if code~="complete" then self:Observe("commands",code) end
 if RT.AccessRefreshComplete then RT:AccessRefreshComplete(code) end
 self:Changed();RT.Broker:Wake()
end
function A:RecoveryTick()
 local r=self.recovery;local now=GetTime()
 if r then
  if r.identity~=RT:Identity() or not shown() then self:StopRecovery();return end
  if now>=r.deadline then self:FinishRecovery("timeout")
  elseif idle() then
   if r.stage=="pending" then
    if self.lastProbeAt and self.lastProbeAt>=r.requestedAt and self:RootFresh() then self:FinishRecovery("complete");return end
    r.stage="reading"
    if RT.runtime.connection=="present" then self:Probe()
    else
     local op=RT.Broker:Ping(function(reply)
      if self.recovery~=r then return end
      if reply.state=="handler_complete" then self:Probe() else self:FinishRecovery("connection_error") end
     end)
     if not op then self:FinishRecovery("connection_error") end
    end
   else self:FinishRecovery("complete") end
  end
 end
 local ready=self.readyRecovery
 if not ready then return end
 if ready.identity~=RT:Identity() or not shown() then self.readyRecovery=nil;return end
 if #self:InitializingModules()==0 then self.readyRecovery=nil;RT:AccessRefreshComplete("complete");return end
 if now>=ready.deadline then self.readyRecovery=nil;RT:AccessRefreshComplete("timeout");return end
 if self.recovery or not idle() then return end
 if ready.waiting then
  ready.waiting=nil
  if ready.attempts>=#delays then self.readyRecovery=nil;RT:AccessRefreshComplete("timeout");return end
  ready.due=now+delays[ready.attempts+1]
 elseif now>=ready.due then
  ready.attempts=ready.attempts+1;ready.waiting=true
  for _,id in ipairs(self:InitializingModules()) do self:ProbeOwn(id) end
 end
end
function A:Diagnostic(id)
 local m=RT.modules[id];local a=m and m.access;local observed=self.observations and self.observations[id]
 local code=observed and observed.code or "unknown"
 local at=observed and observed.at
 if RT.db.modules[id]==false then code="local_disabled"
 elseif a and a.identity==RT:Identity() then
  at=a.at
  if GetTime()-a.at>self.ttl and code~="unsupported" and code~="timeout" and code~="connection_error" then code="expired" end
 elseif m and m.presence=="present" then code="available";at=m.observedAt end
 return code,at and at~=-math.huge and math.max(0,math.floor(GetTime()-at)) or nil,observed and observed.successAt
end
function A:DiagnosticText()
 local lines={"RealmTools "..RT.version}
 local command=self.observations and self.observations.commands
 local commandCode=command and command.code or "unknown"
 if command and commandCode=="available" and GetTime()-command.at>self.ttl then commandCode="expired" end
 lines[#lines+1]=RT:Text("recovery_command_list")..": "..RT:Text("recovery_"..commandCode).." ["..commandCode.."]"
 local paths={playerbots={"playerbots bot","playerbots admin"},fastforward={"ff apply","ff list","ff reserve"},
  dungeonmaster={"dm in","dm out","dm leave","dm status","dm start","dm rogue"},treasure={"treasure list"}}
 for _,id in ipairs({"playerbots","fastforward","dungeonmaster","treasure","instancetools"}) do
  local code,age,success=self:Diagnostic(id)
  local gate="unknown"
  for _,path in ipairs(paths[id] or {}) do
   local row=self.commands[path]
   if row and row.identity==RT:Identity() then
    if GetTime()-row.at>self.ttl then if gate~="available" then gate="expired" end
    elseif row.allowed then gate="available";break
    elseif gate=="unknown" then gate="denied" end
   end
  end
  lines[#lines+1]=RT:Text(id)..": "..RT:Text("recovery_"..code).." ["..code.."]"..
   (paths[id] and " · "..RT:Text("recovery_command_gate")..": "..RT:Text("recovery_"..gate).." ["..gate.."]" or "")..
   (age and " · "..string.format(RT:Text("observation_age"),age) or "")..
   (success and " · "..string.format(RT:Text("recovery_last_success"),math.max(0,math.floor(GetTime()-success))) or "")
 end
 return table.concat(lines,"\n")
end
