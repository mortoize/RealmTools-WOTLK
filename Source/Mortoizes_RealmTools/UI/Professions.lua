local _,ns=...
local RT=ns.RT;local W=RT.Widgets
function RT:RefreshProfessionProgress()
 local label=self.window and self.window.professionProgress;local job=self.Professions.job
 if self.page=="skills" and label and job then label.text:SetText(job.completed.." / "..#job.steps.." · "..self:Text(job.reason or "sent").."\n"..self:Text("r10_skipped")..": "..job.skipped) end
end
function RT:RenderProfessions(d)
 d.panel=d.panel or "rank"
 self:Strip({{"rank",self:Text("r10_prof_setup")},{"recipes",self:Text("r10_all_recipes")},{"other",self:Text("r7_more")}},d.panel,function(value) self.Professions:Stop("cancelled");d.panel=value;self:Render() end)
 local s=self:Section(self:Text("professions"));local professions={};for _,p in ipairs(self.modules.gm.professions) do professions[#professions+1]={p[1],p[2]} end
 local profession=self:Choice(s,1,1,self:Text("professions"),"skill",professions,171)
 profession.callback=function(value) d.skill=value;d.rank=0;d.value="";d.maximum="";self:Render() end
 local ranks=self.ProfessionRanks[tonumber(d.skill)] or self.ProfessionRanks[171]
 if d.panel=="rank" then
  local choices={{0,self:Text("profession_choose_rank")}};for i,r in ipairs(ranks) do choices[#choices+1]={i,r.label.." · "..r.cap} end
  local rank=self:Choice(s,2,1,self:Text("r7_rank"),"rank",choices,0)
  rank.callback=function(value) d.rank=value;d.maximum=ranks[value] and ranks[value].cap or "";d.value=d.maximum;self:Render() end
  self:Field(s,1,2,self:Text("skills_current"),"value","");self:Field(s,2,2,self:Text("skills_max"),"maximum","")
  if d.trainer==nil then d.trainer=true end
  self:Cell(s,1,3,W:Check(s,self:Text("r10_trainer_recipes"),d.trainer,function(value) d.trainer=value end,(s:GetWidth()-27)/2))
  self:Choice(s,2,3,self:Text("r10_catalog"),"catalogProfile",{{"",self:Text("r10_choose_catalog")},{self.TrainerCatalog.profile,"AzerothCore · 2026-12-13"}},"")
  local b=self:Control(s,2,4,self:Text("ff_apply"),function() self:Perform("gm.profession_setup",d) end)
  if self.Professions.job and not self.Professions.job.done then b:Disable() end
  self:Note(self:Section(self:Text("r7_details")),1,self:Text("r10_trainer_note"))
 elseif d.panel=="recipes" then
  self:Note(s,2,self:Text("r10_all_recipes_note"));local b=self:Control(s,1,3,self:Text("r10_all_recipes"),function() self:Perform("gm.recipes",d) end)
  if tonumber(d.skill)==762 then b:Disable() end
 else
  self:Field(s,1,2,self:Text("skills_current"),"value","");self:Field(s,2,2,self:Text("skills_max"),"maximum","")
  self:Control(s,1,3,self:Text("skill"),function() self:Perform("gm.setskill",d) end);self:Control(s,2,3,self:Text("maxskill"),function() self:Perform("gm.maxskill",d) end)
  self:Control(s,1,4,self:Text("crafts"),function() self:Perform("gm.crafts",{}) end)
  self:Field(s,1,5,self:Text("search"),"skillQuery","");self:Control(s,2,5,self:Text("search"),function() self:RunRead("gm.lookup_skill",{query=d.skillQuery}) end)
  self:Field(s,1,6,"Skill ID","customSkill","");self:Control(s,2,6,self:Text("skill"),function() self:Perform("gm.setskill",{skill=d.customSkill,value=d.value,maximum=d.maximum}) end)
  self:RelatedLinks({{"character check profession",self:Text("related_professions")},{"learn","Spell / Skill"},{"unlearn",self:Text("remove")}})
 end
 local job=self.Professions.job
 if job then
  local status=self:Section(self:Text("status"));self.window.professionProgress=self:Note(status,1,job.completed.." / "..#job.steps.." · "..self:Text(job.reason or "sent").."\n"..self:Text("r10_skipped")..": "..job.skipped)
  self:Control(status,1,2,self:Text(job.done and "r7_details" or "stop_short"),function() if job.done then local lines={};for _,r in ipairs(job.results) do lines[#lines+1]=r.command.." · "..self:Text(r.state).."\n"..r.text end;self:ShowDetails(table.concat(lines,"\n\n")) else self.Professions:Stop() end end)
 end
end
