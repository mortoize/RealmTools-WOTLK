local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots;local V=RT.Validate
local nativeClass={WARRIOR="warrior",PALADIN="paladin",HUNTER="hunter",ROGUE="rogue",PRIEST="priest",DEATHKNIGHT="dk",SHAMAN="shaman",MAGE="mage",WARLOCK="warlock",DRUID="druid"}
local specs={warrior={tank="protection",dps="fury"},paladin={tank="protection",healer="holy",dps="retribution"},hunter={dps="survival"},rogue={dps="combat"},priest={healer="discipline",dps="shadow"},dk={tank="blood",dps="frost"},shaman={healer="restoration",dps="enhancement"},mage={dps="fire"},warlock={dps="demonology"},druid={tank="bear",healer="restoration",dps="balance"}}
PB.teamSpecs=specs
PB.teamProfiles={
 {id="party5",label="Party 5 · 1 / 1 / 3",size=5,tank=1,healer=1,dps=3},
 {id="raid10",label="Raid 10 · 2 / 3 / 5",size=10,tank=2,healer=3,dps=5},
 {id="raid10two",label="Raid 10 · 2 / 2 / 6",size=10,tank=2,healer=2,dps=6},
 {id="raid25",label="Raid 25 · 2 / 5 / 18",size=25,tank=2,healer=5,dps=18},
 {id="raid25six",label="Raid 25 · 2 / 6 / 17",size=25,tank=2,healer=6,dps=17},
 {id="raid25three",label="Raid 25 · 3 / 6 / 16",size=25,tank=3,healer=6,dps=16}
}
local recipes={
 [5]={{"paladin","tank"},{"druid","healer"},{"shaman","dps"},{"hunter","dps"},{"mage","dps"}},
 [10]={{"paladin","tank"},{"dk","tank"},{"paladin","healer"},{"priest","healer"},{"druid","healer"},{"shaman","dps"},{"druid","dps"},{"warlock","dps"},{"hunter","dps"},{"mage","dps"}},
 [25]={{"paladin","tank"},{"dk","tank"},{"paladin","healer"},{"paladin","healer"},{"priest","healer"},{"druid","healer"},{"shaman","healer"},{"paladin","dps"},{"shaman","dps"},{"shaman","dps"},{"druid","dps"},{"priest","dps"},{"warlock","dps"},{"warlock","dps"},{"warlock","dps"},{"mage","dps"},{"mage","dps"},{"hunter","dps"},{"hunter","dps"},{"rogue","dps"},{"rogue","dps"},{"warrior","dps"},{"druid","dps"},{"dk","dps"},{"dk","dps"}}
}
local active={sending=true,waiting=true,checking=true,ff_specs=true,ff_preview=true,ff_apply=true,ff_waiting=true,ff_checking=true,role_configuring=true,reading_roles=true}
local function profile(id) for _,p in ipairs(PB.teamProfiles) do if p.id==id then return p end end end
local function number(n,a,b) return type(n)=="number" and V.Integer(n,a,b) end
local function stamp(rows)
    local out={};for _,r in ipairs(rows) do out[#out+1]=r.guid..":"..r.class end;table.sort(out);return table.concat(out,";")
end
function PB:GroupSnapshot()
    if type(UnitClass)~="function" then return nil,"team_snapshot_unknown" end
    local raid=GetNumRaidMembers();local party=GetNumPartyMembers();local rows,seen,names={},{},{}
    local function add(unit)
        local guid,name=UnitGUID(unit),UnitName(unit);local _,class=UnitClass(unit);class=nativeClass[class]
        if type(guid)~="string" or #guid<1 or #guid>64 or not V.Name(name) or not class then return false end
        if seen[guid] then return seen[guid].name==name and seen[guid].class==class end
        if names[name] then return false end
        local row={guid=guid,name=name,class=class,unit=unit,level=UnitLevel and UnitLevel(unit) or nil}
        rows[#rows+1]=row;seen[guid]=row;names[name]=true;return true
    end
    if raid<0 or raid>40 or party<0 or party>4 or not add("player") then return nil,"team_snapshot_unknown" end
    for i=1,(raid>0 and raid or party) do if not add((raid>0 and "raid" or "party")..i) then return nil,"team_snapshot_unknown" end end
    if #rows~=(raid>0 and raid or party+1) then return nil,"team_snapshot_unknown" end
    local _,kind,difficulty=GetInstanceInfo()
    local leader=#rows==1 or (raid>0 and IsRaidLeader and IsRaidLeader()) or (raid==0 and GetPartyLeaderIndex and GetPartyLeaderIndex()==0)
    return {rows=rows,stamp=stamp(rows),raid=raid>0,leader=leader==true or leader==1,lfg=IsPartyLFG and IsPartyLFG() and true or false,kind=kind or "unknown",difficulty=difficulty or 0,identity=RT:Identity()}
end
local function roleRecipe(size,p)
    local slots={};for _,r in ipairs(recipes[size]) do slots[#slots+1]={class=r[1],role=r[2]} end
    if not p then return slots end
    local balance={tank=0,healer=0,dps=0};for _,s in ipairs(slots) do balance[s.role]=balance[s.role]+1 end
    for _,role in ipairs({"tank","healer","dps"}) do while balance[role]<p[role] do
        local changed
        for _,s in ipairs(slots) do if balance[s.role]>p[s.role] and specs[s.class][role] then
            balance[s.role]=balance[s.role]-1;s.role=role;balance[role]=balance[role]+1;changed=true;break
        end end
        if not changed then return nil,"team_roles_impossible" end
    end end
    return slots
end
function PB:DefaultRecipe(id,roles)
    local p=profile(id);if not p then return nil,"invalid_size" end
    local group,err=self:GroupSnapshot();if not group then return nil,err end
    if #group.rows>p.size then return nil,"roster_overfull" end
    local slots,recipeError=roleRecipe(p.size,p);if not slots then return nil,recipeError end
    roles=roles or {}
    for _,member in ipairs(group.rows) do
        local wanted=roles[member.guid];if wanted=="unknown" then wanted=nil end
        if wanted and not specs[member.class][wanted] then return nil,"team_role_class" end
        local chosen
        for _,s in ipairs(slots) do if not s.used and s.class==member.class and (not wanted or s.role==wanted) then chosen=s;break end end
        if not chosen then
            for _,role in ipairs(wanted and {wanted} or {"dps","healer","tank"}) do
                for _,s in ipairs(slots) do if not s.used and s.role==role and specs[member.class][role] then chosen=s;break end end
                if chosen then break end
            end
        end
        if not chosen then return nil,"team_roles_impossible" end
        chosen.class=member.class;chosen.used=true
    end
    local counts={};for _,class in ipairs(self.classes) do counts[class]=0 end
    for _,s in ipairs(slots) do counts[s.class]=counts[s.class]+1 end
    return counts,{tank=p.tank,healer=p.healer,dps=p.dps},p.size
end
local function seal(plan)
    local out={plan.group.stamp,tostring(plan.size),plan.identity}
    out[#out+1]=plan.ff and (plan.ff.level..":"..plan.ff.gear) or "preserve"
    for _,s in ipairs(plan.slots) do out[#out+1]=s.class..":"..s.role..":"..s.spec..":"..(s.member and s.member.guid or "new") end
    return table.concat(out,"|")
end
function PB:RefreshTeamSeal(plan) plan.seal=seal(plan) end
function PB:IsTeamActive(job) return job and active[job.state]==true end
local talentSpecs={warrior={"arms","fury","protection"},paladin={"holy","protection","retribution"},hunter={"beast-mastery","marksmanship","survival"},rogue={"assassination","combat","subtlety"},priest={"discipline","holy","shadow"},dk={"blood","frost","unholy"},shaman={"elemental","enhancement","restoration"},mage={"arcane","fire","frost"},warlock={"affliction","demonology","destruction"},druid={"balance",false,"restoration"}}
function PB:SpecRole(class,spec)
    for _,role in ipairs({"tank","healer","dps"}) do for _,token in ipairs(RT.PreparationSpecs[class] and RT.PreparationSpecs[class][role] or {}) do if token==spec then return role end end end
    local preset=self.PresetForRole and self:PresetForRole(class,spec)
    for _,p in ipairs(RT.BotSpecs[class] or {}) do if p[1]==preset then return p[3] end end
end
function PB:OwnTalentSpec()
    local _,class=UnitClass("player");class=nativeClass[class]
    if not class or type(GetTalentTabInfo)~="function" then return class,nil,"unavailable" end
    local group=1
    if type(GetActiveTalentGroup)=="function" then local ok,value=pcall(GetActiveTalentGroup);if not ok or not V.Integer(value,1,2) then return class,nil,"unavailable" end;group=value end
    local points,total,top,best,tied={},0,nil,-1,false
    for i=1,3 do
        local ok,_,_,value=pcall(GetTalentTabInfo,i,false,false,group)
        if not ok or not V.Integer(value,0,71) then return class,nil,"unavailable" end
        points[i]=value;total=total+value
        if value>best then top=i;best=value;tied=false elseif value==best then tied=true end
    end
    if total>71 then return class,nil,"unavailable" end
    local signature=class..":"..group..":"..table.concat(points,"/")
    return class,total>0 and not tied and talentSpecs[class][top] or nil,signature
end
function PB:ExactTeamSignature(d)
    local values={tostring(d.size),tostring(d.ownSpec),tostring(d.teamFF),tostring(d.teamLevel or 80),tostring(d.teamGear or "pre-raid")}
    for _,row in ipairs(d.simpleRows or {}) do values[#values+1]=tostring(row.class)..":"..tostring(row.spec)..":"..tostring(row.count) end
    local members={};for guid,spec in pairs(d.memberSpecs or {}) do members[#members+1]=guid..":"..tostring(spec) end;table.sort(members)
    return table.concat(values,"|").."|"..table.concat(members,";")
end
function PB:TouchTeamDraft(d)
    d.simpleRevision=(d.simpleRevision or 0)+1
    if self:IsTeamActive(self.teamJob) then self:StopTeam("stopped") end
    self.teamPlan=nil
end
function PB:PlanExactTeam(d)
    local size=V.Integer(d.size,5,25);if size~=5 and size~=10 and size~=25 then return nil,"invalid_size" end
    local group,err=self:GroupSnapshot();if not group then return nil,err end
    if #group.rows>size then return nil,"roster_overfull" end
    local ownGuid=UnitGUID("player");local own
    for _,member in ipairs(group.rows) do if member.guid==ownGuid then own=member;break end end
    if not own or not self:SpecRole(own.class,d.ownSpec) then return nil,"simple_own_unknown" end
    if type(d.simpleRows)~="table" or #d.simpleRows>25 then return nil,"team_classes_invalid" end
    local slots={{class=own.class,spec=d.ownSpec,role=self:SpecRole(own.class,d.ownSpec),member=own,state="existing"}}
    for _,row in ipairs(d.simpleRows) do
        local count=V.Integer(row.count,0,24);local role=self:SpecRole(row.class,row.spec)
        if not count or not role then return nil,"team_classes_invalid" end
        if #slots+count>size then return nil,"simple_size_mismatch" end
        for _=1,count do slots[#slots+1]={class=row.class,spec=row.spec,role=role,state="needed"} end
    end
    if #slots~=size then return nil,"simple_size_mismatch" end
    for _,member in ipairs(group.rows) do if member.guid~=ownGuid then
        local chosen;local wanted=d.memberSpecs and d.memberSpecs[member.guid];local different=false
        for _,slot in ipairs(slots) do if not slot.member and slot.class==member.class and (not wanted or wanted==slot.spec) then
            if chosen and chosen.spec~=slot.spec then different=true end;chosen=chosen or slot
        end end
        if not chosen then return nil,"team_class_overflow" end
        if different and not wanted then return nil,"simple_member_unknown" end
        chosen.member=member;chosen.state="existing"
    end end
    local counts,roles,memberRoles={},{tank=0,healer=0,dps=0},{}
    for _,class in ipairs(self.classes) do counts[class]=0 end
    for _,slot in ipairs(slots) do counts[slot.class]=counts[slot.class]+1;roles[slot.role]=roles[slot.role]+1;if slot.member then memberRoles[slot.member.guid]=slot.role end end
    local plan,e=self:PlanTeam(size,counts,roles,memberRoles,{enabled=d.teamFF,level=d.teamLevel or 80,gear=d.teamGear or "pre-raid"})
    if not plan then return nil,e end
    if plan.group.stamp~=group.stamp then self.teamPlan=nil;return nil,"team_roster_changed" end
    plan.slots=slots;plan.exactDraft=d;plan.draftSignature=self:ExactTeamSignature(d);plan.exactRevision=d.simpleRevision or 0
    if d.premadeSlots then
        local members={};for _,member in ipairs(group.rows) do members[member.guid]=member end
        local seen={[ownGuid]=true}
        for i,row in ipairs(d.premadeSlots) do
            local slot=plan.slots[i+1];if not slot then return nil,"team_plan_changed" end
            local member=row.guid and members[row.guid]
            if row.guid and (not member or member.class~=slot.class or seen[row.guid]) then return nil,"team_roster_changed" end
            slot.member=member;slot.state=member and "existing" or "needed";slot.draftSlot=row
            if member then seen[member.guid]=true end
        end
        for guid in pairs(members) do if not seen[guid] then return nil,"team_roster_changed" end end
        plan.enforceRoles=true
    end
    plan.ownTalentSignature=not d.ownSpecManual and select(3,self:OwnTalentSpec()) or nil
    self:RefreshTeamSeal(plan);return plan
end
function PB:PlanTeam(size,counts,roles,memberRoles,preparation)
    size=V.Integer(size,5,25);if size~=5 and size~=10 and size~=25 then return nil,"invalid_size" end
    local group,err=self:GroupSnapshot();if not group then return nil,err end
    if #group.rows>size then return nil,"roster_overfull" end
    if group.raid and size==5 then return nil,"team_party_required" end
    local wanted,total={},0
    for _,role in ipairs({"tank","healer","dps"}) do local n=V.Integer(roles and roles[role],0,size);if not n then return nil,"team_roles_invalid" end;wanted[role]=n;total=total+n end
    if total~=size then return nil,"team_roles_invalid" end
    local quotas={};total=0
    for _,class in ipairs(self.classes) do local n=V.Integer(counts and counts[class],0,size);if not n then return nil,"team_classes_invalid" end;quotas[class]=n;total=total+n end
    if total~=size then return nil,"team_classes_invalid" end
    local candidates={};memberRoles=memberRoles or {}
    for _,member in ipairs(group.rows) do
        if quotas[member.class]<1 then return nil,"team_class_overflow" end
        quotas[member.class]=quotas[member.class]-1
        local intended=memberRoles[member.guid]
        if intended and intended~="unknown" and not specs[member.class][intended] then return nil,"team_role_class" end
        candidates[#candidates+1]={class=member.class,member=member,role=intended~="unknown" and intended or nil}
    end
    for _,class in ipairs(self.classes) do for _=1,quotas[class] do candidates[#candidates+1]={class=class} end end
    local preferred={}
    for _,row in ipairs(roleRecipe(size,wanted) or roleRecipe(size)) do preferred[row.class]=preferred[row.class] or {};table.insert(preferred[row.class],row.role) end
    for _,candidate in ipairs(candidates) do
        local choices=preferred[candidate.class] or {};local index=1
        if candidate.role then for i,role in ipairs(choices) do if role==candidate.role then index=i;break end end end
        candidate.preferred=candidate.role or choices[index] or "dps"
        if choices[index] then table.remove(choices,index) end
    end
    local slots={};for _,role in ipairs({"tank","healer","dps"}) do for _=1,wanted[role] do slots[#slots+1]={role=role} end end
    local assigned={}
    local function match(index,seen)
        local role=slots[index].role
        for pass=1,4 do for c,candidate in ipairs(candidates) do
            local priority=candidate.preferred==role and (assigned[c] and 2 or 1) or (assigned[c] and 4 or 3)
            if priority==pass and not seen[c] and specs[candidate.class][role] and (not candidate.role or candidate.role==role) then
                seen[c]=true
                if not assigned[c] or match(assigned[c],seen) then assigned[c]=index;return true end
            end
        end end
    end
    for i=1,#slots do if not match(i,{}) then return nil,"team_roles_impossible" end end
    local missing=0
    for c,index in pairs(assigned) do
        local s=slots[index];local candidate=candidates[c];s.class=candidate.class;s.member=candidate.member;s.spec=specs[s.class][s.role]
        s.state=s.member and "existing" or "needed";if not s.member then missing=missing+1 end
    end
    local cycles=size==25 and {shaman={"enhancement","elemental"},druid={"balance","cat"},dk={"frost","unholy"},warlock={"demonology","affliction","affliction"},hunter={"marksmanship","survival"},rogue={"combat","assassination"}} or {}
    local used={}
    for _,slot in ipairs(slots) do if slot.role=="dps" and cycles[slot.class] then
        used[slot.class]=(used[slot.class] or 0)+1;local choices=cycles[slot.class];slot.spec=choices[(used[slot.class]-1)%#choices+1]
    end end
    local ff
    if preparation and preparation.enabled then
        local level=V.Integer(preparation.level,60,80)
        if level~=60 and level~=70 and level~=80 then return nil,"invalid_level" end
        if not ({normal=true,heroic=true,["pre-raid"]=true})[preparation.gear] or level==60 and preparation.gear=="heroic" then return nil,"invalid_gear" end
        ff={level=level,gear=preparation.gear}
    end
    local plan={size=size,group=group,identity=RT:Identity(),slots=slots,at=GetTime(),missing=missing,actualRolesVerified=false,ff=ff}
    plan.seal=seal(plan);self.teamPlan=plan;return plan
end
function PB:TeamNotify(code)
    self.teamMessage=RT:Text(code)
    if RT.window and RT.window:IsShown() and RT.page=="playerbots" and RT.window.teamSummary then RT.window.teamSummary.text:SetText(self:TeamSummary()) end
    RT:Changed()
end
function PB:TeamSummary()
    local job=self.teamJob;local text=self.teamMessage or RT:Text("team_note")
    if job then
        local done,total=job.confirmed,job.plan.missing
        if job.plan.enforceRoles then
            done=0;total=0
            for _,slot in ipairs(job.plan.slots) do if not slot.member or slot.member.guid~=UnitGUID("player") and self.records and self.records[slot.member.name] then total=total+1;if slot.roleReady then done=done+1 end end end
        end
        text=text.."\n"..RT:Text("team_"..job.state).." · "..done.." / "..total
    end
    if RT.db.teamRecovery then text=text.."\n"..RT:Text("team_recovery_required").." · "..tostring(RT.db.teamRecovery.class or "?") end
    return text
end
function PB:TeamGuard(plan,group)
    if plan.exactDraft and (plan.exactRevision~=(plan.exactDraft.simpleRevision or 0) or plan.draftSignature~=self:ExactTeamSignature(plan.exactDraft)) then return false,"team_plan_changed" end
    if plan.ownTalentSignature and plan.ownTalentSignature~=select(3,self:OwnTalentSpec()) then return false,"team_plan_changed" end
    if plan.ff and not RT.Access:Module("fastforward") then return false,"module_note" end
    if not RT.Access:Feature("pb.team") or plan.ff and not RT.Access:Feature("pb.ff") then return false,"r12_no_permission" end
    if RT.readOnly or self.presence~="present" or RT.db.modules.playerbots==false or RT.runtime.connection~="present" then return false,"unavailable" end
    if plan.identity~=RT:Identity() or seal(plan)~=plan.seal then return false,"team_plan_changed" end
    if InCombatLockdown() then return false,"combat" end
    local allowed,dmError=RT.modules.dungeonmaster:TeamChangeAllowed();if not allowed then return false,dmError end
    group=group or self:GroupSnapshot();if not group then return false,"team_snapshot_unknown" end
    if not group.leader then return false,"team_leader_required" end
    if group.lfg or group.kind=="pvp" or group.kind=="arena" or group.kind=="unknown" then return false,"team_context_blocked" end
    if group.kind~=plan.group.kind or group.difficulty~=plan.group.difficulty then return false,"team_plan_changed" end
    return true
end
function PB:TeamWake()
    if not self.teamDriver then return end
    local job=self.teamJob
    self.teamDriver:SetScript("OnUpdate",job and (job.state=="waiting" or job.state=="checking" or job.state=="ff_waiting" or job.state=="ff_checking") and function() PB:TeamTick() end or nil)
end
function PB:StopTeam(reason)
    local job=self.teamJob;if not job or not active[job.state] then return end
    job.state=reason or "stopped"
    if self.specFlow and self.specFlow.team==job then self:StopSpecGear("cancelled") end
    if job.operation and job.operation.state=="pending" then RT.Broker:CancelQueued(job.operation) end
    self:TeamWake();self:TeamNotify("team_"..job.state)
end
local function delta(group,baseline,class)
    local previous={};for _,r in ipairs(baseline) do previous[r.guid]=r.class end
    local added={};local count=0
    for _,r in ipairs(group.rows) do
        if previous[r.guid] then if previous[r.guid]~=r.class then return nil,"team_roster_changed" end;count=count+1
        else added[#added+1]=r end
    end
    if count~=#baseline or #added>1 or (#added==1 and added[1].class~=class) then return nil,"team_roster_changed" end
    return added[1] or false
end
function PB:CheckTeamReadback(job)
    if self.teamJob~=job or not active[job.state] then return end
    if not job.sent then return end
    if self:RenewTeamAccess(job,function() self:CheckTeamReadback(job) end) then return end
    local group,err=self:GroupSnapshot();if not group then self:StopTeam("uncertain");return end
    local ok=self:TeamGuard(job.plan,group);if not ok then self:StopTeam("uncertain");return end
    local member,reason=delta(group,job.baseline.rows,job.slot.class)
    if member==nil then self:StopTeam("changed");return end
    if not member then job.state="waiting";self:TeamWake();return end
    if not self.rosterValid or self.identity~=RT:Identity() or GetTime()-(self.rosterAt or 0)>5 or not self.roster[member.name] or not self.records[member.name] or self.records[member.name].class~=member.class then job.state="waiting";self:TeamWake();return end
    if group.raid~=(job.plan.size>5 and #group.rows>5 or job.baseline.raid) then self:StopTeam("changed");return end
    job.slot.member=member;job.slot.state="membership_confirmed";job.confirmed=job.confirmed+1;job.baseline=group
    if job.plan.exactDraft then
        local draft=job.plan.exactDraft;draft.memberSpecs=draft.memberSpecs or {};draft.memberSpecs[member.guid]=job.slot.spec
        if job.slot.draftSlot then job.slot.draftSlot.guid=member.guid;job.slot.draftSlot.name=member.name end
        job.plan.draftSignature=self:ExactTeamSignature(draft)
    end
    -- Seal changes only for the one observed member; no build/gear/AI readiness is inferred.
    job.plan.seal=seal(job.plan);RT.db.teamRecovery=nil
    if job.plan.ff then self:PrepareTeamBot(job) else self:NextTeamStep(job) end
end
function PB:RequestTeamReadback(job)
    if self.teamJob~=job or (job.state~="waiting" and job.state~="checking") or job.readback then return end
    job.readback=true;job.reads=job.reads+1;job.state="checking"
    local op,err=self:ReadRoster(function(ok)
        job.readback=nil
        if self.teamJob~=job or not active[job.state] then return end
        if not ok then self:StopTeam("uncertain");return end
        self:CheckTeamReadback(job)
    end)
    if not op then job.readback=nil;self:StopTeam("uncertain") end
end
function PB:NextTeamStep(job)
    if self.teamJob~=job or not active[job.state] then return end
    if self:RenewTeamAccess(job,function() self:NextTeamStep(job) end) then return end
    local group=self:GroupSnapshot();local ok,err=self:TeamGuard(job.plan,group)
    if not ok or not group or group.stamp~=job.baseline.stamp then self:StopTeam("changed");return end
    if job.plan.enforceRoles then
        for _,entry in ipairs(job.plan.slots) do
            if entry.member and entry.member.guid~=UnitGUID("player") and not entry.roleReady and self.records and self.records[entry.member.name] and self.records[entry.member.name].online then
                self:PrepareTeamRole(job,entry);return
            end
        end
    end
    local slot
    for _,s in ipairs(job.plan.slots) do if not s.member then slot=s;break end end
    if not slot then job.state=job.plan.enforceRoles and "roles_complete" or job.plan.ff and "prepared_membership_complete" or "membership_complete";self:TeamWake();self:TeamNotify("team_"..job.state);return end
    job.slot=slot;job.state="sending";job.sent=nil;job.reads=0;job.readback=nil
    local operation,reason=RT:Prepare("bots.addclass",{class=slot.class})
    if not operation then self:StopTeam("changed");return end
    local guard=operation.guard
    operation.guard=function()
        local valid,why=guard();if not valid then return false,why end
        if self.teamJob~=job or job.state~="sending" then return false,"team_plan_changed" end
        local current=self:GroupSnapshot();local permitted,errorCode=self:TeamGuard(job.plan,current)
        if not permitted then return false,errorCode end
        if not current or current.stamp~=job.baseline.stamp or #current.rows>=job.plan.size then return false,"team_plan_changed" end
        return true
    end
    operation.beforeSend=function()
        local baseline={};for _,r in ipairs(job.baseline.rows) do baseline[#baseline+1]={guid=r.guid,class=r.class} end
        RT.db.teamRecovery={abi=1,owner=RT:Identity(),class=slot.class,baseline=baseline,size=job.plan.size,at=time()}
        job.sent=true;self:TeamNotify("sent");return true
    end
    operation.complete=function(op)
        if self.teamJob~=job or job.state~="sending" then return end
        if not job.sent then self:StopTeam("changed");return end
        local expected=false;for _,line in ipairs(op.lines) do if line=="Add class "..slot.class then expected=true end end
        if op.state~="handler_complete" or not expected then self:StopTeam("uncertain");return end
        job.state="waiting";job.deadline=GetTime()+30;job.nextRead=GetTime()+2;self:TeamWake();self:RequestTeamReadback(job)
    end
    job.operation=operation
    local submitted=RT:Execute(operation);if not submitted then self:StopTeam("changed") end
end
function PB:RenewTeamAccess(job,resume)
    local A=RT.Access
    local id=not A:Feature("pb.team") and "bots.addclass" or job.plan.ff and not A:Feature("pb.ff") and "ff.apply" or nil
    if not id then return false end
    if job.accessPending then return true end
    if not A:WasAllowed(id) then self:StopTeam("uncertain");return true end
    job.accessPending=true
    local op,e=A:Renew(A:Path(id),id,function(allowed)
        job.accessPending=nil
        if self.teamJob~=job or not active[job.state] then return end
        if allowed then resume() else self:StopTeam("uncertain");self:TeamNotify("r12_no_permission") end
    end)
    if not op then job.accessPending=nil;self:StopTeam("uncertain");self:TeamNotify(e) end
    return true
end
function PB:StartTeam(plan)
    if self.specFlow or self.controlRun or self.query then return nil,"busy" end
    if self.teamJob and active[self.teamJob.state] then return nil,"busy" end
    if RT.db.teamRecovery~=nil then return nil,"team_recovery_required" end
    if not plan or plan~=self.teamPlan or GetTime()-plan.at>30 then return nil,"team_plan_changed" end
    if plan.enforceRoles then
        if not RT.InspectAdapter:Owner() then return nil,"inspect_missing" end
        for _,slot in ipairs(plan.slots) do if not slot.member or slot.member.guid~=UnitGUID("player") then
            if not self:PresetForRole(slot.class,slot.spec) then return nil,"spec_bad_preset" end
        end end
    end
    local group=self:GroupSnapshot();local ok,err=self:TeamGuard(plan,group);if not ok then return nil,err end
    if group.stamp~=plan.group.stamp or RT.Broker.active or #RT.Broker.queue>0 then return nil,"team_plan_changed" end
    if plan.ff and plan.missing>0 then
        if RT.modules.fastforward.presence~="present" or RT.db.modules.fastforward==false then return nil,"module_note" end
        local jobs,count=RT.modules.fastforward:Journal();if not jobs then return nil,count end
        if count+plan.missing>32 then return nil,"ff_jobs_full" end
    end
    local job={plan=plan,baseline=group,confirmed=0,state="sending"};self.teamJob=job
    self:InstallTeamService()
    if plan.enforceRoles then
        job.state="reading_roles"
        local read,e=self:ReadRoster(function(good)
            if self.teamJob~=job or job.state~="reading_roles" then return end
            if not good then self:StopTeam("role_failed");self:TeamNotify("bot_roster_stale");return end
            job.state="sending";self:NextTeamStep(job)
        end)
        job.operation=read;if not read then self:StopTeam("role_failed");self:TeamNotify(e) end
    else self:NextTeamStep(job) end
    return job
end
function PB:TeamTick()
    local job=self.teamJob
    if job and (job.state=="ff_waiting" or job.state=="ff_checking") then self:TeamFFTick(job);return end
    if not job or (job.state~="waiting" and job.state~="checking") then self:TeamWake();return end
    local now=GetTime()
    if now>=job.deadline then self:StopTeam("uncertain");return end
    if now>=job.nextRead and not job.readback and job.reads<4 then job.nextRead=now+8;self:RequestTeamReadback(job) end
end
function PB:InstallTeamService()
    if self.teamDriver then return end
    self.teamDriver=CreateFrame("Frame")
    for _,event in ipairs({"PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","CHARACTER_POINTS_CHANGED"}) do self.teamDriver:RegisterEvent(event) end
    self.teamDriver:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_TALENT_UPDATE" or event=="ACTIVE_TALENT_GROUP_CHANGED" or event=="CHARACTER_POINTS_CHANGED" then
            if PB:IsTeamActive(PB.teamJob) and PB.teamJob.plan.exactDraft then PB:StopTeam("stopped") end
            if RT.window and RT.window:IsShown() and RT.uiModule=="bots" and RT.uiPage=="team" then RT:RequestRender("playerbots") end
            return
        end
        local job=PB.teamJob;if not job or not active[job.state] then return end
        if event=="PLAYER_REGEN_DISABLED" or job.plan.identity~=RT:Identity() then PB:StopTeam("uncertain")
        elseif job.state=="waiting" and not job.readback and job.reads<4 then PB:RequestTeamReadback(job) end
    end)
end
function PB:TeamRecovery()
    local r=RT.db.teamRecovery
    if type(r)~="table" or r.abi~=1 or r.owner~=RT:Identity() or not specs[r.class] or type(r.baseline)~="table" or #r.baseline<1 or #r.baseline>25 or not number(r.size,5,25) then return nil,"team_recovery_invalid" end
    for _,row in ipairs(r.baseline) do if type(row)~="table" or type(row.guid)~="string" or #row.guid>64 or not specs[row.class] then return nil,"team_recovery_invalid" end end
    return r
end
function PB:RecoverTeam()
    if RT.readOnly then return nil,"readonly" end
    if self.teamJob and active[self.teamJob.state] then return nil,"busy" end
    local recovery,err=self:TeamRecovery();if not recovery then return nil,err end
    return self:ReadRoster(function(ok)
        if not ok or RT.db.teamRecovery~=recovery then self:TeamNotify("team_recovery_required");return end
        local group=self:GroupSnapshot();if not group then self:TeamNotify("team_snapshot_unknown");return end
        local member=delta(group,recovery.baseline,recovery.class)
        if member and self.roster[member.name] and self.records[member.name].class==member.class then
            RT.db.teamRecovery=nil;self:TeamNotify("team_recovered")
        else self:TeamNotify("team_recovery_required") end
    end)
end
function PB:ForgetTeamRecovery()
    if RT.readOnly then return nil,"readonly" end
    self:StopTeam();RT.db.teamRecovery=nil;self:TeamNotify("team_recovery_forgotten");return true
end
