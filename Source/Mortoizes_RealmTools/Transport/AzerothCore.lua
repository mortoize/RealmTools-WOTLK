local _, ns = ...
local RT=ns.RT
local B={queue={},issued=0,seed=math.random(0,65535),maxQueue=32,maxBytes=65536,maxLines=512,timeout=5,prefix="AzerothCore"}
RT.Broker=B

function B:Wake()
    if not self.driver then return end
    if self.active or #self.queue>0 or RT.Access and (RT.Access.coverageDue or RT.Access:RecoveryWork()) or RT.Admin and next(RT.Admin.watches) then
        self.driver:SetScript("OnUpdate",function() B:Tick() end)
    else self.driver:SetScript("OnUpdate",nil) end
end

function B:Finish(state)
    local op=self.active;if not op then return end
    self.active=nil;op.state=state;op.jsonStream=nil
    if RT.Deferred.ReleaseStatus then RT.Deferred:ReleaseStatus(op,false) end
    if RT.modules.dungeonmaster.ObserveOperation then RT.modules.dungeonmaster:ObserveOperation(op) end
    if op.state=="handler_complete" and (op.command or ""):match("^treasure ") then RT:SetEvidence("treasure",true,op.state) end
    if not (op.internalRead and op.state=="handler_complete") then
        RT.runtime.lastOperation=op.sensitive and {action=op.action,feature=op.feature,state=state,lines={},command="<hidden>",sensitive=true} or op
        RT:RememberResult(op)
        RT:Record(op,state)
    end
    if op.callback then
        local ok,err=pcall(op.callback,op)
        if not ok then RT:Print(tostring(err)) end
    end
    if op.sensitive then
        if not op.suppressSensitivePopup and RT.ShowSensitiveResult then RT:ShowSensitiveResult(op) end
        op.lines={};op.bytes=0;op.command="<hidden>";op.reviewText="<hidden>"
    end
    self:Pump();self:Wake()
end

function B:Submit(op)
    if type(op)~="table" or type(op.command)~="string" or op.command:find("[%c]") or op.command:sub(1,1)=="." then return nil,"invalid_command" end
    if #self.prefix+1+5+#op.command>255 then return nil,"packet_too_long" end
    if #self.queue+(self.active and 1 or 0)>=self.maxQueue then return nil,"queue_full" end
    if self.issued>=65536 then return nil,"counter_exhausted" end
    op.identity=RT:Identity();op.context=op.context or RT:FeedbackContext();op.state="pending";op.lines={};op.bytes=0
    local index=#self.queue+1
    if op.priority=="self" then index=1
    elseif not op.background then for i,queued in ipairs(self.queue) do if queued.background then index=i;break end end end
    table.insert(self.queue,index,op);self:Pump();self:Wake();RT:Changed()
    return op
end

function B:Pump()
    if self.active or #self.queue==0 then return end
    local op=table.remove(self.queue,1);self.active=op
    if op.identity~=RT:Identity() or not RT:TargetStillValid(op.target) then self:Finish("stale_target");return end
    if op.guard then
        local called,ok,reason=pcall(op.guard)
        if not called or not ok then self:Finish(called and (reason or "preflight_failed") or "preflight_failed");return end
    end
    if self.issued>=65536 then self:Finish("counter_exhausted");return end
    self.issued=self.issued+1
    op.counter=string.format("%04x",(self.seed+self.issued)%65536)
    op.state="sent";op.deadline=GetTime()+(op.deferred and RT.Deferred.timeout or self.timeout)
    if op.beforeSend then
        local called,ok,reason=pcall(op.beforeSend,op)
        if not called or not ok then self:Finish(called and (reason or "preflight_failed") or "preflight_failed");return end
    end
    local ok=pcall(SendAddonMessage,self.prefix,(op.ping and "p" or "i")..op.counter..op.command,"WHISPER",UnitName("player"))
    if op.sensitive then op.command="<hidden>" end
    if not ok then self:Finish("send_failed") end
end

function B:Receive(prefix,message,channel,sender)
    local op=self.active
    if prefix~=self.prefix or channel~="WHISPER" or type(message)~="string" or not op or op.identity~=RT:Identity() then return end
    local own=UnitName("player");local realm=(GetRealmName() or ""):gsub("%s","")
    if sender~=own and sender~=own.."-"..realm then return end
    if #message<5 or message:sub(2,5)~=op.counter then return end
    local kind=message:sub(1,1)
    if kind=="a" then
        op.acked=true;RT.runtime.connection="present"
        if op.ping then RT.runtime.connection="present";self:Finish("handler_complete") end
    elseif op.acked and kind=="m" then
        local line=message:sub(6):gsub("||","|")
        op.bytes=op.bytes+#line
        if op.bytes>(op.deferred and RT.Deferred.maximum or self.maxBytes) or #op.lines>=(op.deferred and RT.Deferred.maxChunks or self.maxLines) then self:Finish("response_limit");return end
        op.lines[#op.lines+1]=line
    elseif op.acked and (kind=="o" or kind=="f") then
        if op.deferred then RT.Deferred:TransportComplete(op,kind=="f")
        else self:Finish(kind=="o" and "handler_complete" or "handler_failed") end
    end
end

function B:Tick()
    RT.Access:Tick()
    RT.Admin:Tick()
    if self.active and GetTime()>=self.active.deadline then
        if self.active.ping then RT.runtime.connection="unknown" end
        self:Finish("timeout")
    end
    self:Wake()
end

function B:Stop()
    RT.Access:StopRecovery(true)
    RT.Admin:Stop()
    if RT.runtime.permissionIntent and RT.runtime.permissionIntent.gm then RT.runtime.gmModePending=nil end
    RT.runtime.permissionIntent=nil;RT.Access.renewing=nil
    if RT.Professions then RT.Professions:Stop() end
    if RT.SelfTarget then RT.SelfTarget:Cancel() end
    if RT.modules.fastforward.StopFlow then RT.modules.fastforward:StopFlow() end
    if RT.modules.playerbots.StopTeam then RT.modules.playerbots:StopTeam() end
    if RT.modules.playerbots.StopControls then RT.modules.playerbots:StopControls() end
    if RT.modules.playerbots.StopInvites then RT.modules.playerbots:StopInvites() end
    local queue=self.queue;self.queue={}
    for _,op in ipairs(queue) do op.state="cancelled";if op.sensitive then op.command="<hidden>";op.reviewText="<hidden>" end;RT:Record(op,"cancelled");if op.callback then pcall(op.callback,op) end end
    self:Wake();RT:Changed()
end
function B:CancelQueued(operation)
    for i,op in ipairs(self.queue) do if op==operation then
        table.remove(self.queue,i);op.state="cancelled";if op.sensitive then op.command="<hidden>";op.reviewText="<hidden>" end;RT:Record(op,"cancelled");if op.callback then pcall(op.callback,op) end;self:Wake();return true
    end end
    return false
end

function B:Reset()
    RT.Access:Reset()
    RT.modules.fastforward:ResetFlow()
    self:Stop();RT.runtime.connection="unknown"
    RT.runtime.contextResults={};RT.runtime.contextOrder={};RT.runtime.uiError=nil;RT.runtime.uiErrorScope=nil
    RT.runtime.gmMode=nil;RT.runtime.gmModePending=nil;RT.runtime.connectionAttempt=nil;RT.runtime.discoveryStarted=nil
    if self.active then self:Finish("session_changed") end
    for _,module in pairs(RT.modules) do module.presence="unknown";module.observedAt=nil end
end

function B:Ping(callback)
    return self:Submit({action="connection.ping",command="",ping=true,background=true,callback=callback})
end
