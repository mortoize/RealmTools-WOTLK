local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward
local terminal={completed=true,failed=true,cancelled=true,expired=true,rejected=true}
function FF:WakeFlow()
    self.watches=self.watches or {}
    if not self.driver then self.driver=CreateFrame("Frame") end
    self.driver:SetScript("OnUpdate",(self.lookup or next(self.watches)) and function() FF:FlowTick() end or nil)
end
function FF:ScheduleLookup(name)
    self.lookupSerial=(self.lookupSerial or 0)+1
    if RT.Validate.Name(name) and not self:ClassForName(name) and not self:LookupError(name) then self.lookup={name=name,at=GetTime()+.4,identity=RT:Identity(),serial=self.lookupSerial} else self.lookup=nil end
    self:WakeFlow()
    if RT.UpdateFFForm then RT:UpdateFFForm() end
end
function FF:Watch(id)
    local jobs=self:Journal();local entry=jobs and jobs[id]
    if not entry or terminal[entry.state] or not self:IsVisible(entry) then return end
    self.watches=self.watches or {}
    self.watches[id]={identity=RT:Identity(),at=GetTime()+1,deadline=GetTime()+30,reads=0}
    self:WakeFlow()
end
function FF:ResumeTracking()
    local jobs=self:Journal();local rows={}
    for id,entry in pairs(jobs or {}) do if self:IsVisible(entry) and not terminal[entry.state] then rows[#rows+1]={id=id,at=entry.created or 0} end end
    table.sort(rows,function(a,b) return a.at>b.at end)
    for i=1,math.min(4,#rows) do self:Watch(rows[i].id) end
end
function FF:ResetFlow()
    self:StopFlow()
    self.lookup=nil;self.watches={};self.formPending=nil;self.activePayloads={};self.nameClasses={};self.nameOrder={};self.nameCacheKeys={};self.lookupErrors={};self.serverCatalog=nil
    self:WakeFlow()
end
function FF:StopFlow()
    if self.StopManagement then self:StopManagement() end
    self.flowGeneration=(self.flowGeneration or 0)+1
    self.lookup=nil;self.watches={}
    local pending=self.formPending;self.formPending=nil
    if pending then RT.Broker:CancelQueued(pending) end
    self:WakeFlow()
end
function FF:FlowTick()
    local now=GetTime();if now<(self.nextTick or 0) then return end;self.nextTick=now+.1
    if RT.db.modules.fastforward==false then self.lookup=nil;self.watches={};self:WakeFlow();return end
    local lookup=self.lookup
    if lookup and lookup.identity~=RT:Identity() then self.lookup=nil end
    for id,watch in pairs(self.watches) do if watch.identity~=RT:Identity() or now>=watch.deadline then self.watches[id]=nil end end
    if RT.Broker.active or #RT.Broker.queue>0 then self:WakeFlow();return end
    if self.lookup and now>=self.lookup.at then
        self.lookup=nil
        self:ReadSpecs(lookup.name,function()
            if lookup.identity==RT:Identity() and lookup.serial==FF.lookupSerial and RT.UpdateFFForm then RT:UpdateFFForm() end
        end)
    else
        for id,watch in pairs(self.watches) do if not watch.pending and now>=watch.at then
            watch.pending=true;watch.reads=watch.reads+1
            local op=RT:Run("ff.status",{key=id},function()
                watch.pending=nil
                local jobs=FF:Journal();local entry=jobs and jobs[id]
                if not entry or terminal[entry.state] or entry.state=="reserved" or watch.reads>=5 then FF.watches[id]=nil
                else watch.at=GetTime()+({1,2,5,10,12})[watch.reads] end
                FF:WakeFlow();if RT.UpdateFFForm then RT:UpdateFFForm() end
            end)
            if not op then self.watches[id]=nil end
            break
        end end
    end
    self:WakeFlow()
end
function FF:SubmitForm(mode,args)
    if self.formPending then return self.formPending end
    local frozen={};for k,v in pairs(args) do frozen[k]=v end
    local identity,page,revision,generation=RT:Identity(),RT.page,RT.runtime.inputRevision,self.flowGeneration or 0
    local function send()
        if generation~=(self.flowGeneration or 0) or identity~=RT:Identity() or page~=RT.page or revision~=RT.runtime.inputRevision or not RT.window or not RT.window:IsShown() then self.formPending=nil;RT:ShowError("r8_action_changed");return end
        self.formPending=nil
        local op,err=RT:Run("ff."..mode,frozen,function(result)
            FF.formPending=nil
            RT:OperationFeedback(result,page,false)
            if RT.UpdateFFForm then RT:UpdateFFForm() end
        end)
        self.formPending=op
        if not op then RT:ShowError(err) end
        if RT.UpdateFFForm then RT:UpdateFFForm() end
        return op,err
    end
    if self.presence~="present" and RT.db.modules.fastforward~=false then
        local op,err=self:Probe(function(present) self.formPending=nil;if present then send() else RT:ShowError("module_note") end end)
        self.formPending=op
        if not op then RT:ShowError(err) end
        return op,err
    end
    return send()
end
