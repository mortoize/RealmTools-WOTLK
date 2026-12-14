local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local PB=RT.modules.playerbots
function RT:PrepareUITeam(d)
 local plan,err=PB:PlanTeam(d.size,d.counts,d.roles,d.memberRoles,{enabled=d.teamFF,level=d.teamLevel or 80,gear=d.teamGear or "pre-raid"})
 if not plan then return nil,err end
 for i,s in ipairs(plan.slots) do local spec=d.specEdits and d.specEdits[i..":"..s.class..":"..s.role];if spec then local ok,e=PB:SetTeamSpec(plan,i,spec);if not ok then return nil,e end end end
 return plan
end
function RT:TeamSuggestion(d,id)
 local counts,roles,size=PB:DefaultRecipe(id,d.memberRoles)
 if not counts then self:ShowError(roles);return end
 d.profile=id;d.counts=counts;d.roles=roles;d.size=size;d.teamOffset=0;d.specEdits=nil;PB.teamPlan=nil
 local plan,err=self:PrepareUITeam(d);if not plan then self:ShowError(err) end
end
function RT:ReviewUITeam(d)
 if self:RenewBotIntent(function() self:ReviewUITeam(d) end,d.teamFF) then return end
 local plan,err=self:PrepareUITeam(d);if not plan then self:ShowError(err);return end
 local lines={self:Text("team_review"),self:Text("team_dm_unknown"),"Party / Raid "..plan.size.." · +"..plan.missing}
 if plan.ff then lines[#lines+1]=self:Text("team_ff_review").."\nLevel "..plan.ff.level.." / "..plan.ff.gear end
 for _,slot in ipairs(plan.slots) do if not slot.member then lines[#lines+1]=PB.classNames[slot.class].." / "..self.modules.fastforward:RoleLabel(slot.role).." / "..self.modules.fastforward:SpecLabel(slot.spec) end end
 self:ReviewLocal(table.concat(lines,"\n\n"),function() local job,e=PB:StartTeam(plan);if not job then self:ShowError(e) end end)
end
function RT:RenderTeamBuilder(d)
 d.memberRoles=d.memberRoles or {};d.teamPane=d.teamPane or "plan";d.profile=d.profile or "party5"
 self:Strip({{5,"Party 5"},{10,"Raid 10"},{25,"Raid 25"}},d.size or 5,function(size) self:TeamSuggestion(d,size==5 and "party5" or size==10 and "raid10" or "raid25");d.teamPane="plan";self:Render() end)
 local profileOptions={};for _,p in ipairs(PB.teamProfiles) do profileOptions[#profileOptions+1]={p.id,p.label} end
 if not d.counts then self:TeamSuggestion(d,d.profile) end
 local tabs={{"plan",self:Text("r7_team_slots")},{"members",self:Text("r7_team_members")},{"edit",self:Text("r7_team_edit")}}
 if self.Access:Feature("pb.ff") then tabs[#tabs+1]={"ff",self:Text("team_preparation")}
 else
  if d.teamPane=="ff" then d.teamPane="plan" end
  if d.teamFF then
   local notice=self:Section(self:Text("status"));self:Note(notice,1,self:Text("r11_ff_lost"))
   self:Control(notice,1,2,self:Text("r11_without_ff"),function() d.teamFF=false;PB.teamPlan=nil;self:Render() end)
  end
 end
 self:Strip(tabs,d.teamPane,function(value) d.teamPane=value;self:Render() end)
 local group,err=PB:GroupSnapshot();if not group then self:Note(self:Section(self:Text("status")),1,self:Text(err));return end
 local function invalidate() PB.teamPlan=nil end
 if d.teamPane=="members" then
  local s=self:Section(self:Text("r7_team_members").." · "..#group.rows);local limit=self:VisibleRows(130,10);local offset=tonumber(d.memberOffset) or 0;if offset>=#group.rows then offset=0 end
  for i=1,math.min(limit,#group.rows-offset) do
   local m=group.rows[offset+i];local choices={{"unknown",self:Text("unknown")}};for _,role in ipairs({"tank","healer","dps"}) do if PB.teamSpecs[m.class][role] then choices[#choices+1]={role,self.modules.fastforward:RoleLabel(role)} end end
   local y=-W:FontSize()-14-(i-1)*(W:RowHeight()+3)
   self:Place(W:Label(s,m.name.." · "..PB.classNames[m.class],s:GetWidth()*.58,W:RowHeight()),s,9,y)
   local selector=W:InlineSelect(s,choices,d.memberRoles[m.guid] or "unknown",function(value) d.memberRoles[m.guid]=value;invalidate() end,s:GetWidth()*.36);self:Place(selector,s,s:GetWidth()*.62,y)
  end
  self:Pager(s,offset,#group.rows,limit,function(value) d.memberOffset=value;self:Render() end)
 elseif d.teamPane=="edit" then
  local s=self:Section(self:Text("r7_team_edit"));local y=W:FontSize()+14;local width=(s:GetWidth()-30)/2
  for i,class in ipairs(PB.classes) do
   local col=(i-1)%2;local row=math.floor((i-1)/2);local x=9+col*(width+12)
   self:Place(W:Label(s,PB.classNames[class],width-65,W:RowHeight()),s,x,-y-row*(W:RowHeight()+5))
   self:Place(W:InlineInput(s,d.counts and d.counts[class] or 0,function(value) d.counts[class]=value;invalidate() end,52),s,x+width-52,-y-row*(W:RowHeight()+5))
  end
  y=y+5*(W:RowHeight()+5)+5;local span=(s:GetWidth()-36)/3
  for i,role in ipairs({"tank","healer","dps"}) do self:Place(W:Input(s,self.modules.fastforward:RoleLabel(role),d.roles and d.roles[role] or 0,function(value) d.roles[role]=value;invalidate() end,span),s,9+(i-1)*(span+9),-y) end
 elseif d.teamPane=="ff" then
  local s=self:Section(self:Text("team_preparation"))
  self:Cell(s,1,1,W:Check(s,self:Text("r7_team_ff"),d.teamFF==true,function(value) d.teamFF=value;invalidate() end,s:GetWidth()-18),1)
  local level=self:Choice(s,1,2,"Level","teamLevel",{{60,"60"},{70,"70"},{80,"80"}},80);level.callback=function(value) d.teamLevel=value;invalidate() end
  local gear=self:Choice(s,2,2,self:Text("gear_profile"),"teamGear",{{"normal","Normal"},{"heroic","Heroic"},{"pre-raid","Pre-raid"}},"pre-raid");gear.callback=function(value) d.teamGear=value;invalidate() end
  self:Control(s,1,3,self:Text("r7_details"),function() self:ShowDetails(self:Text("team_ff_note").."\n\n"..self:Text("team_profile_intent")) end)
 elseif d.teamPane=="slot" then
  local plan=PB.teamPlan;local index=tonumber(d.teamSelected) or 1;local slot=plan and plan.slots[index]
  if slot then
   local s=self:Section(self:Text("r7_slot_edit").." · "..index);local classOptions={}
   for _,class in ipairs(PB.classes) do if PB.teamSpecs[class][slot.role] then classOptions[#classOptions+1]={class,PB.classNames[class]} end end
   local select=W:Select(s,"Class",classOptions,slot.class,function(value)
    if slot.member then self:ShowError("team_plan_changed");return end
    local old=slot.class;local oldPlan=PB.teamPlan;d.counts[old]=tonumber(d.counts[old])-1;d.counts[value]=tonumber(d.counts[value])+1
    local changed,e=self:PrepareUITeam(d)
    if not changed then d.counts[old]=d.counts[old]+1;d.counts[value]=d.counts[value]-1;PB.teamPlan=oldPlan;self:ShowError(e) else for i,row in ipairs(changed.slots) do if not row.member and row.class==value and row.role==slot.role then d.teamSelected=i;break end end;self:Render() end
   end,(s:GetWidth()-27)/2);if slot.member then select.disabled=true;select.menu:Disable() end;self:Cell(s,1,1,select)
   local options={};for _,token in ipairs(self.PreparationSpecs[slot.class][slot.role]) do options[#options+1]={token,self.modules.fastforward:SpecLabel(token)} end
   self:Cell(s,2,1,W:Select(s,self.modules.fastforward:RoleLabel(slot.role).." / Spec",options,slot.spec,function(value)
    local ok,e=PB:SetTeamSpec(plan,index,value);if not ok then self:ShowError(e);return end
    d.specEdits=d.specEdits or {};d.specEdits[index..":"..slot.class..":"..slot.role]=value
   end,(s:GetWidth()-27)/2))
   self:Note(s,2,self:Text("r7_preserved"));self:Control(s,1,3,self:Text("r7_previous"),function() d.teamPane="plan";self:Render() end)
   if slot.member and self.Access:Allowed("ff.apply") then self:Control(s,2,3,"FastForward",function() self.window.name.edit:SetText(slot.member.name);self:Open("fastforward") end) end
  end
 else
  local plan=PB.teamPlan
  if plan then
   local s=self:Section(self:Text("r7_team_slots").." · "..plan.size.." / +"..plan.missing);local limit=self:VisibleRows(150,10);local offset=tonumber(d.teamOffset) or 0;if offset>=#plan.slots then offset=0 end
   for i=1,math.min(limit,#plan.slots-offset) do
    local slot=plan.slots[offset+i];local title=(slot.member and slot.member.name or self:Text("team_new")).." · "..PB.classNames[slot.class].." / "..self.modules.fastforward:RoleLabel(slot.role).." / "..self.modules.fastforward:SpecLabel(slot.spec)
    self:ListRow(s,i,title,function() d.teamSelected=offset+i;d.teamPane="slot";self:Render() end)
   end
   self:Pager(s,offset,#plan.slots,limit,function(value) d.teamOffset=value;self:Render() end)
  else self:Note(self:Section(self:Text("comp_control")),1,self:Text("team_plan_changed")) end
 end
 local footer=self:Section("");local options=W:InlineSelect(footer,profileOptions,d.profile,function(value) self:TeamSuggestion(d,value);self:Render() end,math.max(180,footer:GetWidth()-310));self:Place(options,footer,0,0)
 self:Place(W:Button(footer,self:Text("team_suggest"),function() self:TeamSuggestion(d,d.profile);self:Render() end,120),footer,footer:GetWidth()-278,0)
 self:Place(W:Button(footer,self:Text("preview"),function() self:ReviewUITeam(d) end,148),footer,footer:GetWidth()-148,0)
 if PB.teamJob or self.db.teamRecovery then
  local status=self:Section(self:Text("team_run"));self.window.teamSummary=self:Note(status,1,PB:TeamSummary())
  self:Control(status,1,2,self:Text("team_readback"),function() local op,e=PB:RecoverTeam();if not op then self:ShowError(e) end end)
  self:Control(status,2,2,self:Text("team_forget"),function() self:ReviewLocal(self:Text("team_forget_warning"),function() local ok,e=PB:ForgetTeamRecovery();if not ok then self:ShowError(e) else self:Render() end end) end)
 end
end
