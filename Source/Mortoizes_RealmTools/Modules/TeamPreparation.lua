local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots;local FF=RT.modules.fastforward
local roles={tank="tank",healer="heal",dps="dd"}
function PB:SetTeamSpec(plan,index,spec)
    if not plan or plan~=self.teamPlan or self:IsTeamActive(self.teamJob) then return nil,"busy" end
    local slot=plan.slots[index];local allowed=slot and RT.PreparationSpecs[slot.class] and RT.PreparationSpecs[slot.class][slot.role]
    local valid=false;for _,token in ipairs(allowed or {}) do if token==spec then valid=true end end
    if not valid then return nil,"invalid_spec" end
    local group=self:GroupSnapshot();if not group or group.stamp~=plan.group.stamp then return nil,"team_plan_changed" end
    slot.spec=spec;plan.at=GetTime();self:RefreshTeamSeal(plan);return true
end
function PB:TeamFFGuard(job)
    if self.teamJob~=job or not self:IsTeamActive(job) then return false,"team_plan_changed" end
    local group=self:GroupSnapshot();local ok,err=self:TeamGuard(job.plan,group)
    if not ok then return false,err end
    if not group or group.stamp~=job.baseline.stamp then return false,"team_roster_changed" end
    local member=self:UnitByName(job.slot.member.name,false)
    if not member or member.guid~=job.slot.member.guid or member.class~=job.slot.class then return false,"team_roster_changed" end
    return true
end
function PB:TeamFFOperation(job,state,action,args,callback)
    if self:RenewTeamAccess(job,function() self:TeamFFOperation(job,state,action,args,callback) end) then return end
    local ok=self:TeamFFGuard(job);if not ok then self:StopTeam("ff_uncertain");return end
    job.state=state
    local op,err=RT:Prepare(action,args);if not op then self:StopTeam("ff_failed");self:TeamNotify(err);return end
    local guard=op.guard
    op.guard=function() local valid,reason=guard();if not valid then return false,reason end;return self:TeamFFGuard(job) end
    job.operation=op
    local submitted=RT:Execute(op,function(result)
        if self.teamJob~=job or job.state~=state then return end
        if result.state~="handler_complete" or not self:TeamFFGuard(job) then self:StopTeam("ff_uncertain");return end
        callback(result)
    end)
    if not submitted then self:StopTeam("ff_uncertain") end
end
function PB:PrepareTeamBot(job)
    if not self:TeamFFGuard(job) then self:StopTeam("ff_uncertain");return end
    job.ffGuid=RT.Validate.PlayerGUIDLow(job.slot.member.guid)
    if not job.ffGuid then self:StopTeam("ff_failed");return end
    job.state="ff_specs";self:TeamWake();self:TeamNotify("team_ff_specs")
    local args={name=job.slot.member.name,level=job.plan.ff.level,gear=job.plan.ff.gear,role=roles[job.slot.role],spec=job.slot.spec}
    args.requirePreview=true;job.ffArgs=args
    local op,err=FF:ReadSpecs(args.name,function(known)
        if self.teamJob~=job or job.state~="ff_specs" then return end
        if not self:TeamFFGuard(job) or known.class~=(job.slot.class=="dk" and "death-knight" or job.slot.class) then self:StopTeam("ff_failed");return end
        self:TeamFFOperation(job,"ff_preview","ff.preview",args,function()
            if not RT.runtime.ffPreview or RT.runtime.ffPreview.guid~=job.ffGuid then self:StopTeam("ff_uncertain");return end
            -- The normal FF builder still requires the fresh exact target/profile preview.
            self:TeamFFOperation(job,"ff_apply","ff.apply",args,function(result)
                job.ffKey=result.command:match(" %-%-request%-id ([%w_%-]+) %-%-format json$")
                local record=job.ffKey and RT.accountDB.ffJobs and RT.accountDB.ffJobs[job.ffKey]
                if not record or record.guid~=job.ffGuid then self:StopTeam("ff_uncertain");return end
                job.ffDeadline=GetTime()+30;job.ffNextRead=GetTime()+2;job.ffReads=0;job.ffReadback=nil
                self:CheckTeamPreparation(job,result)
            end)
        end)
    end)
    job.operation=op
    if not op then self:StopTeam("ff_failed");self:TeamNotify(err) end
end
function PB:CheckTeamPreparation(job,response)
    if self.teamJob~=job or not self:IsTeamActive(job) then return end
    local record=RT.accountDB.ffJobs and RT.accountDB.ffJobs[job.ffKey]
    if not record or record.owner~=RT:Identity() or not self:TeamFFGuard(job) then self:StopTeam("ff_uncertain");return end
    if record.planChanged then self:StopTeam("ff_changed");return end
    if record.state=="completed" then
        local data=RT.JSON.Decode(table.concat(response.lines,"\n"))
        job.slot.preparation="completed";job.slot.statReady=type(data)=="table" and data.statReady or false
        job.slot.ffKey=job.ffKey;self:NextTeamStep(job)
    elseif record.state=="queued" or record.state=="applying" or record.state=="relocating" then
        job.state="ff_waiting";self:TeamWake();self:TeamNotify("team_ff_waiting")
        if job.ffReads==0 then self:ReadTeamPreparation(job) end
    else self:StopTeam(record.state=="uncertain" and "ff_uncertain" or "ff_failed") end
end
function PB:ReadTeamPreparation(job)
    if self.teamJob~=job or job.state~="ff_waiting" or job.ffReadback or job.ffReads>=4 then return end
    job.ffReadback=true;job.ffReads=job.ffReads+1
    self:TeamFFOperation(job,"ff_checking","ff.status",{key=job.ffKey},function(response)
        job.ffReadback=nil;self:CheckTeamPreparation(job,response)
    end)
end
function PB:TeamFFTick(job)
    if self:RenewTeamAccess(job,function() self:TeamFFTick(job) end) then return end
    if GetTime()>=job.ffDeadline then self:StopTeam("ff_uncertain");return end
    if GetTime()>=job.ffNextRead and job.state=="ff_waiting" and not job.ffReadback and job.ffReads<4 then job.ffNextRead=GetTime()+8;self:ReadTeamPreparation(job) end
end
