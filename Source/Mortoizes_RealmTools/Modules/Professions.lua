local _,ns=...
local RT=ns.RT;local V=RT.Validate
local P={};RT.Professions=P
local classes={WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,DEATHKNIGHT=6,SHAMAN=7,MAGE=8,WARLOCK=9,DRUID=11}
local races={Human=1,Orc=2,Dwarf=3,NightElf=4,Scourge=5,Tauren=6,Gnome=7,Troll=8,BloodElf=10,Draenei=11}
local function known(spell) return IsSpellKnown and IsSpellKnown(spell) or false end
local function has(mask,id) return mask==0 or id and math.floor(mask/2^(id-1))%2==1 end
local function fit(recipe,class,race)
 if recipe[6]~=0 and recipe[6]~=class or recipe[7]~=0 and recipe[7]~=race then return false end
 if #recipe[5]==0 then return true end
 for _,m in ipairs(recipe[5]) do if has(m[1],race) and has(m[2],class) then return true end end
 return false
end
function P:Plan(a)
 local skill=V.Integer(a.skill,1,65535);local step=V.Integer(a.rank,1,6)
 local rank=skill and step and RT.ProfessionRanks[skill] and RT.ProfessionRanks[skill][step]
 local maximum=rank and V.Integer(a.maximum,1,rank.cap);local value=maximum and V.Integer(a.value,1,maximum)
 if not rank or not value then return nil,"invalid_skill" end
 local target,err=RT:CaptureTarget(a.targetScope=="self" and "self_selected" or "selected",a.name);if not target then return nil,err end
 local unit=target.guid==UnitGUID("player") and "player" or "target";local selfTarget=unit=="player"
 if a.trainer~=false and a.catalogProfile~=RT.TrainerCatalog.profile then return nil,"r10_catalog_profile" end
 local _,classToken=UnitClass(unit);local _,raceToken=UnitRace(unit);local class,race=classes[classToken],races[raceToken]
 local level=UnitLevel(unit);if not level or level<1 then return nil,"stale_target" end
 local steps={}
 if not (selfTarget and known(rank.spell)) then steps[#steps+1]={command="learn "..rank.spell,spell=rank.spell} end
 steps[#steps+1]={command="setskill "..skill.." "..value.." "..maximum}
 local skipped=0;local learned={[rank.spell]=true};local added={}
 for i=1,step do learned[RT.ProfessionRanks[skill][i].spell]=true end
 if a.trainer~=false then
  for _,r in ipairs(RT.TrainerCatalog.skills[skill] or {}) do
   if r[2]<=value and r[3]<=level and fit(r,class,race) and not added[r[1]] and not (selfTarget and known(r[1])) then
    local allowed=true
    for _,spell in ipairs(r[4]) do if not learned[spell] and not (selfTarget and known(spell)) then allowed=false end end
    if allowed then steps[#steps+1]={command="learn "..r[1],spell=r[1]};added[r[1]]=true;learned[r[1]]=true else skipped=skipped+1 end
   end
  end
 end
 return {steps=steps,target=target,skipped=skipped,profile=RT.TrainerCatalog.profile}
end
function P:Valid(job)
 return self.job==job and not job.done and not RT.readOnly and RT.db.modules.gm~=false and RT:Identity()==job.identity and RT:ContextMatches(job.context) and RT.runtime.inputRevision==job.revision and RT.window and RT.window:IsShown() and not InCombatLockdown() and RT:TargetStillValid(job.target)
end
function P:Wake()
 if not self.driver then self.driver=CreateFrame("Frame") end
 self.driver:SetScript("OnUpdate",self.job and not self.job.done and function() P:Tick() end or nil)
end
function P:Stop(reason)
 self.generation=(self.generation or 0)+1
 local job=self.job;if not job or job.done then return end
 job.done=true;job.reason=reason or "cancelled";if job.operation then RT.Broker:CancelQueued(job.operation) end;self:Wake()
 if RT.RefreshProfessionProgress then RT:RefreshProfessionProgress() end
 if RT.window and RT.window:IsShown() then RT:RefreshStatus() end
end
function P:Complete(job,op)
 if self.job~=job then return end
 local text=table.concat(op.lines or {},"\n")
 local plain=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|Hplayer:[^|]+|h%[(.-)%]|h","%1")
 local already=op.state=="handler_failed" and op.command:match("^learn %d+$") and #(op.lines or {})==1 and (plain=="Target("..job.target.name..") already know that spell." or job.target.guid==UnitGUID("player") and plain=="You already know that spell.")
 if already then op.presentationState="r10_already_known" end
 job.results[#job.results+1]={command=op.command,state=already and "r10_already_known" or op.state,text=text}
 if job.done then if op.state=="handler_complete" or already then job.completed=job.completed+1 end;if RT.RefreshProfessionProgress then RT:RefreshProfessionProgress() end;return end
 if op.state~="handler_complete" and not already then self:Stop(op.state);RT:OperationFeedback(op,job.context.page,true);return end
 job.completed=job.completed+1;job.waiting=nil;job.nextAt=GetTime()+.2;if job.completed==1 then job.refresh=true end
 if RT.RefreshProfessionProgress then RT:RefreshProfessionProgress() end
 if job.completed>=#job.steps then job.done=true;job.reason="handler_complete";self:Wake();RT:RequestRender("skills") end
end
function P:Tick()
 local job=self.job;if not job or job.done then self:Wake();return end
 if not self:Valid(job) then self:Stop("stale_target");return end
 if job.refresh then job.refresh=nil;RT:RequestRender("skills") end
 if job.waiting or GetTime()<job.nextAt then return end
 local step=job.steps[job.completed+1]
 local op={action="gm.profession_setup",command=step.command,target=job.target,mutates=true,identity=job.identity,context=job.context,selfVerified=job.selfVerified,guard=function() return P:Valid(job),"stale_target" end}
 job.waiting=true;local sent,err=RT:Execute(op,function(result) P:Complete(job,result) end);job.operation=sent
 if not sent then self:Stop(err) end
end
RT:RegisterAction("gm.profession_setup",{module="gm",mutates=true,build=function(a)
 if P.job and not P.job.done then return nil,"busy" end
 local plan,err=P:Plan(a);if not plan then return nil,err end
 local job;local generation=P.generation or 0;local revision=RT.runtime.inputRevision;local context=RT:FeedbackContext()
 return plan.steps[1].command,plan.target,function()
  if generation~=(P.generation or 0) or revision~=RT.runtime.inputRevision or not RT:ContextMatches(context) then return false,"stale_target" end
  return not P.job or P.job.done,"busy"
 end,{
  beforeSend=function(op)
   if InCombatLockdown() or not RT:ContextMatches(op.context) or not RT.window or not RT.window:IsShown() then return false,"stale_target" end
   job={steps=plan.steps,target=op.target,identity=op.identity,context=op.context,revision=RT.runtime.inputRevision,selfVerified=op.selfVerified,completed=0,waiting=true,skipped=plan.skipped,results={}}
   P.job=job;P:Wake();return true
  end,
  complete=function(op) if job then P:Complete(job,op) end end
 }
end})
