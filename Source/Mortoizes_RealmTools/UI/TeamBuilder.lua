local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local PB=RT.modules.playerbots
local raidTen={{"hunter","marksmanship"},{"priest","shadow"},{"druid","balance"},{"paladin","protection"},{"paladin","retribution"},{"paladin","holy"},{"shaman","restoration"},{"warlock","demonology"},{"dk","blood"}}
local function options(class)
 local result={}
 for _,role in ipairs({"tank","healer","dps"}) do for _,spec in ipairs(RT.PreparationSpecs[class] and RT.PreparationSpecs[class][role] or {}) do
  result[#result+1]={spec,RT.modules.fastforward:SpecLabel(spec).." · "..RT.modules.fastforward:RoleLabel(role)}
 end end
 return result
end
function RT:SyncOwnTeamTalent(d,force)
 local class,spec,signature=PB:OwnTalentSpec();local identity=self:Identity()
 if force or d.ownIdentity~=identity or d.ownClass~=class then d.ownSpecManual=nil;d.ownTalentSignature=nil end
 if not d.ownSpecManual and (force or signature~=d.ownTalentSignature or d.ownClass~=class or d.ownIdentity~=identity) then
  d.ownSpec=spec;PB:TouchTeamDraft(d)
 end
 d.ownClass=class;d.ownIdentity=identity;d.ownTalentSignature=signature
end
function RT:PrepareUITeam(d) return PB:PlanExactTeam(d) end
function RT:TeamSuggestion(d,id)
 local size=id=="party5" and 5 or id=="raid25" and 25 or 10
 PB:TouchTeamDraft(d);d.size=size;d.profile=id;d.simpleRows={};d.simpleOffset=0;d.memberSpecs={}
 self:SyncOwnTeamTalent(d)
 if size==10 then for _,pair in ipairs(raidTen) do d.simpleRows[#d.simpleRows+1]={class=pair[1],spec=pair[2],count=1} end
 else
  local group=PB:GroupSnapshot();local memberRoles={}
  for _,member in ipairs(group and group.rows or {}) do if member.guid==UnitGUID("player") and d.ownSpec then memberRoles[member.guid]=PB:SpecRole(member.class,d.ownSpec) end end
  local counts,roles=PB:DefaultRecipe(id,memberRoles)
  local plan=counts and PB:PlanTeam(size,counts,roles,memberRoles)
  if plan then
   local byKey={}
   for _,slot in ipairs(plan.slots) do if not slot.member or slot.member.guid~=UnitGUID("player") then
    local key=slot.class..":"..slot.spec;local row=byKey[key]
    if not row then row={class=slot.class,spec=slot.spec,count=0};byKey[key]=row;d.simpleRows[#d.simpleRows+1]=row end
    row.count=row.count+1;if slot.member then d.memberSpecs[slot.member.guid]=slot.spec end
   end end
  end
 end
 PB.teamPlan=nil
end
function RT:UpdateUITeamSummary(d)
 local plan,err=self:PrepareUITeam(d);local roles={tank=0,healer=0,dps=0};local total=1
 for _,row in ipairs(d.simpleRows or {}) do total=total+(tonumber(row.count) or 0) end
 local text=total.." / "..tostring(d.size).." · "..self:Text("simple_with_player")
 if plan then
  for _,slot in ipairs(plan.slots) do roles[slot.role]=roles[slot.role]+1 end
  text=text.."\nTank "..roles.tank.." · Healer "..roles.healer.." · DPS "..roles.dps.." · "..self:Text("simple_to_recruit")..": "..plan.missing
 else text=text.."\n"..self:Text(err) end
 text=text.."\n"..self:Text(d.teamFF and "simple_prepare_on" or "simple_prepare_off")
 local summary=self.window.simpleTeamSummary
 if summary then summary.text:SetText(text);summary:SetHeight(math.max(W:FontSize()+8,summary.text:GetStringHeight()+3));self:ReflowSections();self.window.body:SetHeight(self.cursorY+10) end
 if self.window.simpleTeamStart then if not plan or PB:IsTeamActive(PB.teamJob) then self.window.simpleTeamStart:Disable() else self.window.simpleTeamStart:Enable() end end
 return plan,err
end
function RT:ReviewUITeam(d)
 if self:RenewBotIntent(function() self:ReviewUITeam(d) end,d.teamFF) then return end
 local plan,err=self:PrepareUITeam(d);if not plan then self:ShowError(err);return end
 local lines={self:Text("team_review"),self:Text("team_dm_unknown"),"Party / Raid "..plan.size.." · +"..plan.missing,self:Text(d.teamFF and "simple_prepare_on" or "simple_prepare_off")}
 if plan.ff then lines[#lines+1]="Level "..plan.ff.level.." / "..plan.ff.gear end
 for _,slot in ipairs(plan.slots) do lines[#lines+1]=(slot.member and slot.member.name or self:Text("team_new")).." · "..PB.classNames[slot.class].." / "..self.modules.fastforward:SpecLabel(slot.spec) end
 self:ReviewLocal(table.concat(lines,"\n"),function() local job,e=PB:StartTeam(plan);if not job then self:ShowError(e) end end)
end
function RT:RenderTeamBuilder(d)
 PB:InstallTeamService();self:SyncOwnTeamTalent(d)
 if not d.simpleRows then self:TeamSuggestion(d,d.size==5 and "party5" or d.size==25 and "raid25" or "raid10") end
 local function changed(render) PB:TouchTeamDraft(d);if render then self:Render() else self:UpdateUITeamSummary(d) end end
 self:Strip({{5,"Party 5"},{10,"Raid 10"},{25,"Raid 25"}},d.size,function(size)
  if size==d.size then return end
  d.simpleSaved=d.simpleSaved or {};d.simpleSaved[d.size]={rows=d.simpleRows,members=d.memberSpecs,offset=d.simpleOffset}
  local saved=d.simpleSaved[size]
  if saved then PB:TouchTeamDraft(d);d.size=size;d.simpleRows=saved.rows;d.memberSpecs=saved.members;d.simpleOffset=saved.offset
  else self:TeamSuggestion(d,size==5 and "party5" or size==25 and "raid25" or "raid10") end
  self:Render()
 end)
 local own=self:Section(self:Text("simple_player"));local ownWidth=(own:GetWidth()-27)/2
 self:Cell(own,1,1,W:Label(own,(UnitName("player") or "?").." · "..(PB.classNames[d.ownClass] or "?"),ownWidth,W:RowHeight()))
 local ownOptions=options(d.ownClass);table.insert(ownOptions,1,{"",self:Text("simple_choose_spec")})
 self:Cell(own,2,1,W:InlineSelect(own,ownOptions,d.ownSpec or "",function(spec) d.ownSpec=spec;d.ownSpecManual=true;changed(true) end,ownWidth))
 self:Note(own,2,self:Text(d.ownSpecManual and "simple_own_manual" or d.ownSpec and "simple_own_auto" or "simple_own_unknown"))
 self:Control(own,1,3,self:Text("simple_read_talents"),function() self:SyncOwnTeamTalent(d,true);self:Render() end)
 local group=PB:GroupSnapshot();local existing={}
 local present={};for _,member in ipairs(group and group.rows or {}) do present[member.guid]=true end
 for guid in pairs(d.memberSpecs or {}) do if not present[guid] then d.memberSpecs[guid]=nil end end
 for _,member in ipairs(group and group.rows or {}) do if member.guid~=UnitGUID("player") then existing[#existing+1]=member end end
 if #existing>0 then
  local s=self:Section(self:Text("simple_existing"));d.memberSpecs=d.memberSpecs or {}
  local limit=self:VisibleRows(160,6);local offset=tonumber(d.existingOffset) or 0;if offset>=#existing then offset=0 end
  for i=1,math.min(limit,#existing-offset) do
   local member=existing[offset+i];local choices=options(member.class);table.insert(choices,1,{"",self:Text("simple_choose_spec")});local y=-W:FontSize()-14-(i-1)*(W:RowHeight()+3)
   self:Place(W:Label(s,member.name.." · "..PB.classNames[member.class],s:GetWidth()*.48,W:RowHeight()),s,9,y)
   self:Place(W:InlineSelect(s,choices,d.memberSpecs[member.guid] or "",function(spec) d.memberSpecs[member.guid]=spec~="" and spec or nil;changed(true) end,s:GetWidth()*.47),s,s:GetWidth()*.51,y)
  end
  if #existing>limit then self:Pager(s,offset,#existing,limit,function(value) d.existingOffset=value;self:Render() end) end
  self:Note(self:Section(""),1,self:Text("simple_existing_note"))
 end
 local s=self:Section(self:Text("simple_composition"));local usable=s:GetWidth()-18;local classWidth=(usable-105)*.43;local specWidth=usable-105-classWidth
 local xClass,xSpec,xCount,xRemove=9,9+classWidth+6,usable-78,usable-21
 local heading=-W:FontSize()-14
 for _,column in ipairs({{xClass,classWidth,"Class"},{xSpec,specWidth,"Spec"},{xCount,50,self:Text("simple_count")}}) do self:Place(W:Label(s,column[3],column[2],W:RowHeight()),s,column[1],heading) end
 local classes={};for _,class in ipairs(PB.classes) do classes[#classes+1]={class,PB.classNames[class]} end
 local limit=self:VisibleRows(180,10);local offset=tonumber(d.simpleOffset) or 0;if offset>=#d.simpleRows then offset=0 end
 for i=1,math.min(limit,#d.simpleRows-offset) do
  local index=offset+i;local row=d.simpleRows[index];local y=heading-i*(W:RowHeight()+3)
  self:Place(W:InlineSelect(s,classes,row.class,function(class) row.class=class;row.spec=options(class)[1][1];changed(true) end,classWidth),s,xClass,y)
  self:Place(W:InlineSelect(s,options(row.class),row.spec,function(spec) row.spec=spec;changed(true) end,specWidth),s,xSpec,y)
  local count=W:InlineInput(s,row.count,function(value) row.count=value;changed(false) end,48);count.edit:SetMaxLetters(2);self:Place(count,s,xCount,y)
  local remove=W:Button(s,"X",function() table.remove(d.simpleRows,index);changed(true) end,24);remove.tooltip=self:Text("simple_remove");self:Place(remove,s,xRemove,y)
 end
 if #d.simpleRows>limit then self:Pager(s,offset,#d.simpleRows,limit,function(value) d.simpleOffset=value;self:Render() end,heading-(limit+1)*(W:RowHeight()+3)) end
 local controls=self:Section("")
 local add=self:Control(controls,1,1,self:Text("simple_add"),function() if #d.simpleRows<25 then d.simpleRows[#d.simpleRows+1]={class="mage",spec="fire",count=1};d.simpleOffset=math.floor((#d.simpleRows-1)/limit)*limit;changed(true) end end)
 if #d.simpleRows>=25 then add:Disable() end
 self:Control(controls,2,1,self:Text("simple_reset"),function() self:TeamSuggestion(d,d.size==5 and "party5" or d.size==25 and "raid25" or "raid10");self:Render() end)
 if self.Access:Feature("pb.ff") then
  local prep=self:Section(self:Text("team_preparation"))
  self:Cell(prep,1,1,W:Check(prep,self:Text("simple_prepare"),d.teamFF==true,function(v) d.teamFF=v;changed(true) end,prep:GetWidth()-18),1)
  if d.teamFF then
   self:Cell(prep,1,2,W:Select(prep,"Level",{{60,"60"},{70,"70"},{80,"80"}},d.teamLevel or 80,function(v) d.teamLevel=v;changed(true) end,(prep:GetWidth()-27)/2))
   self:Cell(prep,2,2,W:Select(prep,self:Text("gear_profile"),{{"normal","Normal"},{"heroic","Heroic"},{"pre-raid","Pre-raid"}},d.teamGear or "pre-raid",function(v) d.teamGear=v;changed(true) end,(prep:GetWidth()-27)/2))
  end
 elseif d.teamFF then
  self:Note(self:Section(self:Text("status")),1,self:Text("r11_ff_lost"))
  self:Control(controls,1,2,self:Text("r11_without_ff"),function() d.teamFF=false;changed(true) end)
 end
 local status=self:Section(self:Text("simple_summary"));self.window.simpleTeamSummary=self:Note(status,1,"")
 self.window.simpleTeamStart=self:Control(status,1,2,self:Text("simple_build"),function() self:ReviewUITeam(d) end)
 self:UpdateUITeamSummary(d)
 if PB.teamJob or self.db.teamRecovery then
  local progress=self:Section(self:Text("team_run"));self.window.teamSummary=self:Note(progress,1,PB:TeamSummary())
  self:Control(progress,1,2,self:Text("team_readback"),function() local op,e=PB:RecoverTeam();if not op then self:ShowError(e) end end)
  self:Control(progress,2,2,self:Text("team_forget"),function() self:ReviewLocal(self:Text("team_forget_warning"),function() local ok,e=PB:ForgetTeamRecovery();if not ok then self:ShowError(e) else self:Render() end end) end)
 end
end
