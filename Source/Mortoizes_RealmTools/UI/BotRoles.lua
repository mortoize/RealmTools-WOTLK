local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots
local names={["arms pve"]="arms",["fury pve"]="fury",["prot pve"]="protection",["holy pve"]="holy",["ret pve"]="retribution",["bm pve"]="beast-mastery",["mm pve"]="marksmanship",["surv pve"]="survival",["as pve"]="assassination",["combat pve"]="combat",["disc pve"]="discipline",["shadow pve"]="shadow",["blood pve"]="blood",["double aura blood pve"]="blood",["frost pve"]="frost",["unholy pve"]="unholy",["ele pve"]="elemental",["enh pve"]="enhancement",["resto pve"]="restoration",["arcane pve"]="arcane",["fire pve"]="fire",["frostfire pve"]="frostfire",["affli pve"]="affliction",["demo pve"]="demonology",["destro pve"]="destruction",["balance pve"]="balance",["bear pve"]="bear",["cat pve"]="cat"}
function PB:PresetForRole(class,spec)
 for _,preset in ipairs(RT.BotSpecs[class] or {}) do if names[preset[1]]==spec then return preset[1] end end
end
function PB:RoleOptions(class)
 local result,seen={},{}
 for _,p in ipairs(RT.BotSpecs[class] or {}) do local token=names[p[1]];if token and not seen[token] then result[#result+1]={token,p[2].." · "..RT:Text("spec_role_"..p[3])};seen[token]=true end end
 return result
end
function PB:RoleSnapshot(name)
 local g=self:GroupSnapshot();local u=name and self:UnitByName(name,false);local record=u and self.records and self.records[name]
 if not g or not u or u.guid==UnitGUID("player") or not record or not record.online or record.class~=u.class or self.identity~=RT:Identity() then return end
 return {name=name,guid=u.guid,class=u.class,groupStamp=g.stamp,identity=RT:Identity(),deadline=GetTime()+20}
end
function PB:RoleProblem(t)
 if not t or t.used or t.identity~=RT:Identity() or GetTime()>t.deadline then return "session_changed" end
 if self.specFlow or self.controlRun or self.query or self:IsTeamActive(self.teamJob) or RT.runtime.permissionIntent then return "busy" end
 if RT.readOnly then return "readonly" end
 if self.presence~="present" or RT.db.modules.playerbots==false then return "unavailable" end
 if not RT.Access:Feature("pb.control") and not RT.Access:WasAllowed("bots.list") then return "r12_no_permission" end
 local g=self:GroupSnapshot();local u=self:UnitByName(t.name,false);local record=self.records and self.records[t.name]
 if not g or g.stamp~=t.groupStamp or not u or u.guid~=t.guid or u.class~=t.class or not record or not record.online or record.class~=t.class then return "team_roster_changed" end
 if InCombatLockdown() then return "combat" end
 if type(UnitAffectingCombat)~="function" or type(UnitIsConnected)~="function" or type(UnitIsDeadOrGhost)~="function" then return "spec_unit_unknown" end
 for _,m in ipairs(g.rows) do if UnitAffectingCombat(m.unit) then return "combat" end end
 if UnitLevel(u.unit)~=80 or not UnitIsConnected(u.unit) or UnitIsDeadOrGhost(u.unit) then return "spec_unit_unknown" end
 if not RT.InspectAdapter:Owner() then return "inspect_missing" end
end
function PB:PrepareTeamRole(job,slot)
 local preset=self:PresetForRole(slot.class,slot.spec)
 if not preset then self:StopTeam("role_failed");self:TeamNotify("spec_bad_preset");return end
 job.slot=slot;job.state="role_configuring";self:TeamWake()
 local flow,err=self:StartSpecGear(slot.member.name,preset,nil,{page="team",team=job,complete=function(good,r)
  if slot.draftSlot then slot.draftSlot.roleStatus=good and "observed" or "failed" end
  if self.teamJob~=job or job.state~="role_configuring" then return end
  if good then slot.roleReady=true;job.state="sending";self:NextTeamStep(job)
  else self:StopTeam("role_failed");self:TeamNotify(r.error or "role_failed") end
 end})
 if not flow then self:StopTeam("role_failed");self:TeamNotify(err) end
 if slot.draftSlot then slot.draftSlot.roleStatus=flow and "pending" or "failed" end
 self:TeamNotify("team_"..job.state)
end
function RT:RebuildPremade(d)
 d.simpleRows={};d.memberSpecs={}
 for _,row in ipairs(d.premadeSlots or {}) do
  d.simpleRows[#d.simpleRows+1]={class=row.class,spec=row.spec,count=1}
  if row.guid then d.memberSpecs[row.guid]=row.spec end
 end
end
function RT:SyncPremade(d)
 self:SyncOwnTeamTalent(d)
 local group=PB:GroupSnapshot()
 if group and #group.rows>(d.size or 10) and not PB:IsTeamActive(PB.teamJob) and not PB.specFlow then
  d.premadeSaved=d.premadeSaved or {};if d.premadeSlots then d.premadeSaved[d.size]=d.premadeSlots end
  d.size=#group.rows>10 and 25 or 10;d.premadeSlots=d.premadeSaved[d.size];if not d.premadeSlots then d.simpleRows=nil end
 end
 if not d.premadeSlots then
  d.teamFF=false
  if not d.simpleRows then self:TeamSuggestion(d,d.size==5 and "party5" or d.size==25 and "raid25" or "raid10") end
  d.premadeSlots={}
  for _,row in ipairs(d.simpleRows) do for _=1,tonumber(row.count) or 0 do d.premadeSlots[#d.premadeSlots+1]={class=row.class,spec=row.spec} end end
 end
 if not PB:IsTeamActive(PB.teamJob) and not PB.specFlow then
  local g=PB:GroupSnapshot();local members={};for _,u in ipairs(g and g.rows or {}) do if u.guid~=UnitGUID("player") then members[u.guid]=u end end
  local bound={}
  for _,row in ipairs(d.premadeSlots) do if row.guid and members[row.guid] and members[row.guid].class==row.class then row.name=members[row.guid].name;bound[row.guid]=true elseif row.guid then row.guid=nil;row.name=nil;row.roleStatus=nil end end
  for _,u in ipairs(g and g.rows or {}) do if members[u.guid] and not bound[u.guid] then
   local chosen
   for _,row in ipairs(d.premadeSlots) do if not row.guid and row.class==u.class then chosen=row;break end end
   if not chosen then for _,row in ipairs(d.premadeSlots) do if not row.guid then chosen=row;chosen.class=u.class;chosen.spec=PB:RoleOptions(u.class)[1][1];break end end end
   if chosen then chosen.guid=u.guid;chosen.name=u.name;bound[u.guid]=true end
  end end
 end
 self:RebuildPremade(d)
end
function RT:UpdatePremadeProgress()
 if self.window and self.window.premadeStatus and self.uiModule=="bots" and self.uiPage=="team" then
  local d=self.runtime.drafts.playerbots
  local text=PB.specFlow and PB:SpecSummary() or PB.teamJob and PB:TeamSummary() or d and d.premadeError and self:Text(d.premadeError) or PB.lastSpecFlow and PB:SpecSummary() or self:Text("role_always")
  local w=self.window.premadeStatus;w.text:SetText(text);w:SetHeight(math.max(self.Widgets:FontSize()+8,w.text:GetStringHeight()+3));self:ReflowSections();self.window.body:SetHeight(self.cursorY+10)
 end
end
function RT:AssignBotRole(ticket,preset)
 local errorCode=PB:RoleProblem(ticket);if errorCode then self:ShowError(errorCode);return nil,errorCode end
 local token
 for _,p in ipairs(self.BotSpecs[ticket.class] or {}) do if p[1]==preset then token=names[preset] end end
 if not token then self:ShowError("spec_bad_preset");return nil,"spec_bad_preset" end
 ticket.deadline=GetTime()+120
 if not self.window or not self.window:IsShown() then self:Open("playerbots") end
 self:Navigate("bots","team")
 local d=self.runtime.drafts.playerbots;self:SyncPremade(d)
 local selected
 for _,row in ipairs(d.premadeSlots) do if row.guid==ticket.guid then selected=row;break end end
 if not selected then self:ShowError("team_roster_changed");return nil,"team_roster_changed" end
 selected.spec=token;selected.roleStatus="pending";PB:TouchTeamDraft(d);self:RebuildPremade(d);self:Render()
 local function begin()
  local problem=PB:RoleProblem(ticket)
  if problem or not self.window:IsShown() or self.uiModule~="bots" or self.uiPage~="team" or selected.spec~=token then
   selected.roleStatus="failed";self:ShowError(problem or "cancelled");return nil,problem or "cancelled"
  end
  ticket.used=true
  local flow,err=PB:StartSpecGear(ticket.name,preset,nil,{page="team",complete=function(good) selected.roleStatus=good and "observed" or "failed";self:UpdatePremadeProgress();self:RequestRender("playerbots") end})
  if not flow then selected.roleStatus="failed";self:ShowError(err) end
  self:UpdatePremadeProgress();return flow,err
 end
 if self:RenewBotIntent(begin) then return true end
 return begin()
end
function RT:AppendBotRoles(dropdown,which,unit)
 if UIDROPDOWNMENU_MENU_LEVEL~=1 or not ({PARTY=true,RAID=true,RAID_PLAYER=true,PLAYER=true})[which] or type(UIDropDownMenu_AddButton)~="function" then return end
 unit=dropdown and dropdown.unit or unit;local name=unit and UnitName(unit);local ticket=PB:RoleSnapshot(name);if not ticket then return end
 local problem=PB:RoleProblem(ticket)
 UIDropDownMenu_AddButton({text="RealmTools · "..self:Text("spec_title"),isTitle=true,notCheckable=true},1)
 for _,p in ipairs(self.BotSpecs[ticket.class] or {}) do
  local preset=p[1]
  UIDropDownMenu_AddButton({text=p[2].." · "..self:Text("spec_role_"..p[3]).." + gear",notCheckable=true,disabled=problem~=nil,tooltipOnButton=true,tooltipTitle=self:Text("spec_title"),tooltipText=self:Text(problem or "role_reset_effect"),func=function() self:AssignBotRole(ticket,preset) end},1)
 end
end
function RT:InstallBotRoleMenu()
 if type(UnitPopup_ShowMenu)~="function" or type(hooksecurefunc)~="function" or self.roleMenuOwner then return end
 hooksecurefunc(_G,"UnitPopup_ShowMenu",function(...) RT:AppendBotRoles(...) end)
 self.roleMenuOwner=UnitPopup_ShowMenu;self.roleMenuHooks=(self.roleMenuHooks or 0)+1
end
