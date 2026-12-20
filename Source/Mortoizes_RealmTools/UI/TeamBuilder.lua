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
 PB:TouchTeamDraft(d);d.premadeSlots=nil;d.size=size;d.profile=id;d.simpleRows={};d.simpleOffset=0;d.memberSpecs={}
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
 local lines={self:Text("team_review"),self:Text("team_dm_unknown"),"Party / Raid "..plan.size.." · +"..plan.missing,self:Text(plan.enforceRoles and "role_always" or d.teamFF and "simple_prepare_on" or "simple_prepare_off")}
 if plan.ff then lines[#lines+1]="Level "..plan.ff.level.." / "..plan.ff.gear end
 for _,slot in ipairs(plan.slots) do lines[#lines+1]=(slot.member and slot.member.name or self:Text("team_new")).." · "..PB.classNames[slot.class].." / "..self.modules.fastforward:SpecLabel(slot.spec) end
 self:ReviewLocal(table.concat(lines,"\n"),function() local job,e=PB:StartTeam(plan);if not job then self:ShowError(e) end end)
end
function RT:RenderTeamBuilder(d)
 PB:InstallTeamService();self:SyncPremade(d)
 local busy=PB.specFlow or PB:IsTeamActive(PB.teamJob) or self.runtime.permissionIntent
 self:Strip({{5,"Party 5"},{10,"Raid 10"},{25,"Raid 25"}},d.size,function(size)
  if size==d.size or busy then return end
  local group=PB:GroupSnapshot();if group and #group.rows>size then self:ShowError("roster_overfull");return end
  d.premadeSaved=d.premadeSaved or {};d.premadeSaved[d.size]=d.premadeSlots
  PB:TouchTeamDraft(d);d.size=size;d.premadeSlots=d.premadeSaved[size];d.premadeOffset=0
  if not d.premadeSlots then self:TeamSuggestion(d,size==5 and "party5" or size==25 and "raid25" or "raid10") end
  self:Render()
 end)
 local list=self:Section(self:Text("role_premade"));local usable=list:GetWidth()-18
 local nameWidth=usable*.29;local classWidth=usable*.27;local specWidth=usable-nameWidth-classWidth-18
 local y=-W:FontSize()-14
 self:Place(W:Label(list,(UnitName("player") or "?").." · "..self:Text("simple_player"),nameWidth,W:RowHeight()),list,9,y)
 self:Place(W:Label(list,PB.classNames[d.ownClass] or "?",classWidth,W:RowHeight()),list,18+nameWidth,y)
 if d.ownSpec then self:Place(W:Label(list,self.modules.fastforward:SpecLabel(d.ownSpec),specWidth,W:RowHeight()),list,27+nameWidth+classWidth,y)
 else self:Place(W:InlineSelect(list,PB:RoleOptions(d.ownClass),nil,function(value) d.ownSpec=value;d.ownSpecManual=true;PB:TouchTeamDraft(d);self:Render() end,specWidth),list,27+nameWidth+classWidth,y) end
 local classes={};for _,class in ipairs(PB.classes) do classes[#classes+1]={class,PB.classNames[class]} end
 local limit=self:VisibleRows(90,24);local offset=tonumber(d.premadeOffset) or 0;if offset>=#d.premadeSlots then offset=0 end
 for i=1,math.min(limit,#d.premadeSlots-offset) do
  local row=d.premadeSlots[offset+i];local yy=y-i*(W:RowHeight()+3)
  local mark=row.roleStatus=="observed" and " [OK]" or row.roleStatus=="pending" and " [...]" or row.roleStatus=="failed" and " [!]" or ""
  self:Place(W:Label(list,(row.name or self:Text("team_new"))..mark,nameWidth,W:RowHeight()),list,9,yy)
  if row.guid then self:Place(W:Label(list,PB.classNames[row.class],classWidth,W:RowHeight()),list,18+nameWidth,yy)
  else
   local c=W:InlineSelect(list,classes,row.class,function(class)
    if PB.specFlow or PB:IsTeamActive(PB.teamJob) then return end
    row.class=class;row.spec=PB:RoleOptions(class)[1][1];PB:TouchTeamDraft(d);self:RebuildPremade(d);self:Render()
   end,classWidth);if busy then c.disabled=true;c.menu:Disable() end;self:Place(c,list,18+nameWidth,yy)
  end
  local chooser=W:InlineSelect(list,PB:RoleOptions(row.class),row.spec,function(spec)
   if PB.specFlow or PB:IsTeamActive(PB.teamJob) or self.runtime.permissionIntent then self:ShowError("busy");return end
   if row.guid then
    local ticket=PB:RoleSnapshot(row.name);local preset=PB:PresetForRole(row.class,spec)
    if not ticket or ticket.guid~=row.guid then self:ShowError("bot_roster_stale");return end
    self:AssignBotRole(ticket,preset)
   else row.spec=spec;PB:TouchTeamDraft(d);self:RebuildPremade(d);self:Render() end
  end,specWidth)
  if busy or row.guid and not PB:RoleSnapshot(row.name) then chooser.disabled=true;chooser.menu:Disable() end
  self:Place(chooser,list,27+nameWidth+classWidth,yy)
 end
 if #d.premadeSlots>limit then self:Pager(list,offset,#d.premadeSlots,limit,function(value) d.premadeOffset=value;self:Render() end,y-(limit+1)*(W:RowHeight()+3)) end
 local footer=self:Section("");local build=self:Control(footer,1,1,self:Text("simple_build"),function() self:ReviewUITeam(d) end)
 local plan,err=self:PrepareUITeam(d);d.premadeError=err
 if plan and not self.InspectAdapter:Owner() then d.premadeError="inspect_missing" end
 if busy or not plan or d.premadeError then build:Disable() end
 self:Control(footer,2,1,self:Text("stop"),function() PB:StopTeam();PB:StopSpecGear("cancelled");self.Broker:Stop();self:Render() end)
 self.window.premadeStatus=self:Note(footer,2,not plan and self:Text("simple_own_unknown") or self:Text("role_always"))
 self:UpdatePremadeProgress()
end
