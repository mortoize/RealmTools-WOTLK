local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots;local V=RT.Validate
local encounters={}
for id in ("aq20 aq40 blacktemple bwl gruulslair hyjal icc karazhan magtheridon maraudon moltencore naxx onyxia rs ssc sunwell tbc-ac tbc-mech tbc-mgt tbc-ramp tbc-seth tbc-ub tempestkeep ulduar voa wotlk-an wotlk-cos wotlk-dtk wotlk-eoe wotlk-fos wotlk-gd wotlk-hol wotlk-hos wotlk-nex wotlk-occ wotlk-ok wotlk-os wotlk-pos wotlk-toc wotlk-uk wotlk-up wotlk-vh zulaman zulgurub"):gmatch("%S+") do encounters[id]=true end
local function clean(text)
 if type(text)~="string" or #text>4096 then return end
 return text:gsub("|H.-|h(.-)|h","%1"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|h","")
end
local function contains(list,key) for _,v in ipairs(list or {}) do if v==key then return true end end;return false end
local function same(a,b) return a and b and #a==3 and #b==3 and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function equipment(record)
 local values={};for _,item in ipairs(record.items) do values[item.slot]=item.link end
 local out={};for slot=1,18 do if slot~=4 then out[#out+1]=tostring(slot)..":"..(values[slot] or "-") end end
 return table.concat(out,";")
end
function PB:SpecNotify()
 if RT.window and RT.window:IsShown() and RT.uiModule=="bots" and RT.uiPage=="specgear" and RT.window.specSummary then
  RT:RefreshSpecBot()
  local w=RT.window.specSummary;w.text:SetText(self:SpecSummary());w:SetHeight(math.max(95,w.text:GetStringHeight()+8));RT:ReflowSections()
 end
 RT:Changed()
 if RT.UpdatePremadeProgress then RT:UpdatePremadeProgress() end
end
function PB:SpecSummary()
 local r=self.specFlow or self.lastSpecFlow
 if not r then return RT:Text("spec_idle") end
 return r.name.." · "..r.label.." · "..RT:Text("spec_role_"..r.role).."\n"..RT:Text("spec_"..r.state)..
  "\n"..RT:Text("spec_stage_"..(r.stage or "start"))..(r.error and "\n"..RT:Text(r.error) or "")..
  "\n"..RT:Text(r.gearAcknowledged and "spec_gear_acknowledged" or r.gearSent and "spec_gear_sent" or r.talentSent and "spec_talent_sent" or "spec_no_change")
end
function PB:StopSpecGear(reason)
 local r=self.specFlow;if not r then return end
 r.state=reason=="spec_observed" and "observed" or "stopped";r.error=reason~="spec_observed" and (reason or "cancelled") or nil
 r.wait=nil;r.renewing=nil;self.lastSpecFlow=r;self.specFlow=nil
 RT:Record({action="bots.specgear"},r.state);self:BotWake();self:SpecNotify()
 if r.complete then r.complete(r.state=="observed",r) end
end
function PB:SpecGuard(r)
 if r.identity~=RT:Identity() or RT.readOnly then return nil,"session_changed" end
 if not RT.window or not RT.window:IsShown() or RT.uiModule~="bots" or RT.uiPage~=(r.originPage or "specgear") then return nil,"cancelled" end
 if self.presence~="present" or RT.db.modules.playerbots==false then return nil,"unavailable" end
 local access=self.access;local permission=RT.Access.commands["playerbots bot"]
 if access and access.identity==r.identity and GetTime()-access.at<=RT.Access.ttl and
  (not access.ownAccess or not access.runtimeReady or access.moduleState~="enabled") then return nil,"r12_no_permission" end
 if permission and permission.identity==r.identity and GetTime()-permission.at<=RT.Access.ttl and not permission.allowed then return nil,"r12_no_permission" end
 local g=self:GroupSnapshot();local u
 for _,row in ipairs(g and g.rows or {}) do if row.name==r.name then u=row end end
 if not g or g.stamp~=r.groupStamp or g.kind~=r.kind or g.difficulty~=r.difficulty or not u or u.guid~=r.guid or u.class~=r.class then return nil,"team_roster_changed" end
 local instance=GetInstanceInfo and GetInstanceInfo()
 if instance~=r.instance then return nil,"team_roster_changed" end
 if InCombatLockdown() then return nil,"combat" end
 if type(UnitAffectingCombat)~="function" or type(UnitIsDeadOrGhost)~="function" or type(UnitIsConnected)~="function" then return nil,"spec_unit_unknown" end
 for _,row in ipairs(g.rows) do if UnitAffectingCombat(row.unit) then return nil,"combat" end end
 if UnitIsDeadOrGhost(u.unit) or not UnitIsConnected(u.unit) or UnitLevel(u.unit)~=80 then return nil,"spec_unit_unknown" end
 local owner=RT.InspectAdapter:Owner();if not owner or owner~=r.owner then return nil,"inspect_missing" end
 return true
end
function PB:StartSpecGear(name,preset,limit,context)
 local team=context and context.team
 if self.specFlow or self.controlRun or self.query or self:IsTeamActive(self.teamJob) and (team~=self.teamJob or team.state~="role_configuring") then return nil,"busy" end
 name=V.Name(name);local u=name and self:UnitByName(name,false);local g=self:GroupSnapshot()
 if not u or not g or u.guid==UnitGUID("player") then return nil,"bot_unit_unknown" end
 if not self.records or not self.records[name] or self.records[name].class~=u.class or not self.records[name].online then return nil,"bot_roster_stale" end
 local spec;for _,p in ipairs(RT.BotSpecs[u.class] or {}) do if p[1]==preset then spec=p end end
 if not spec then return nil,"spec_bad_preset" end
 local ilvl=limit and limit~="" and V.Integer(limit,7,99999) or nil
 if limit and limit~="" and not ilvl then return nil,"spec_bad_limit" end
 if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
 local owner=RT.InspectAdapter:Owner();if not owner then return nil,"inspect_missing" end
 local r={name=name,guid=u.guid,class=u.class,preset=spec[1],label=spec[2],role=spec[3],ai=spec[4],limit=ilvl,
  groupStamp=g.stamp,kind=g.kind,difficulty=g.difficulty,instance=GetInstanceInfo and GetInstanceInfo(),identity=RT:Identity(),owner=owner,
  state="running",stage="start",tree=spec[5],index=1,steps={},nextAt=GetTime(),deadline=GetTime()+150,presets={},presetCount=0,
  originPage=context and context.page or "specgear",team=team,complete=context and context.complete}
 local ok,err=self:SpecGuard(r);if not ok then return nil,err end
 self:BuildSpecSteps(r);self.specFlow=r;self:InstallBotService();self:BotWake();self:SpecNotify();return r
end
function PB:BuildSpecSteps(r)
 local function add(stage,command,kind,accept) r.steps[#r.steps+1]={stage=stage,command=command,kind=kind,accept=accept} end
 local function who(row,after)
  return row and row.class==r.class and row.level==80 and row.master==UnitName("player") and (not after or same(row.talents,r.points))
 end
 add("identity","who","who",function(row) return who(row,false) end)
 add("before","co ?","strategy",function(row) r.beforeCombat=row;return true end)
 add("before","nc ?","strategy",function(row)
  r.movement=contains(row,"stay") and "stay" or contains(row,"follow") and "follow" or nil
  return r.movement~=nil
 end)
 add("presets","talents spec list","presets")
 add("before",nil,"inspect",function(row) r.beforeGear=equipment(row);r.activeGroup=row.activeGroup;return row.gearComplete and row.talentsComplete end)
 add("talent","talents spec "..r.preset,"pick")
 add("talent","who","who",function(row) return who(row,true) end)
 add("talent",nil,"inspect",function(row) return row.activeGroup==r.activeGroup and row.talentsComplete and same(row.points,r.points) end)
 add("ai",function()
  local changes={};local seen={}
  for _,p in ipairs(RT.BotSpecs[r.class]) do if p[4]~=r.ai and not seen[p[4]] then changes[#changes+1]="-"..p[4];seen[p[4]]=true end end
  for _,id in ipairs({"tank","heal","dps","offheal","offdps"}) do changes[#changes+1]="-"..id end
  changes[#changes+1]="-tank assist";changes[#changes+1]="-dps assist"
  changes[#changes+1]="+"..r.ai;changes[#changes+1]=r.role=="tank" and "+tank assist" or "+dps assist"
  r.encounters={};for _,id in ipairs(r.beforeCombat) do if encounters[id] then changes[#changes+1]="+"..id;r.encounters[#r.encounters+1]=id end end
  return "co "..table.concat(changes,",")
 end,"send")
 add("ai","co ?","strategy",function(row)
  if not contains(row,r.ai) then return false end
  if not contains(row,r.role=="tank" and "tank assist" or "dps assist") or contains(row,r.role=="tank" and "dps assist" or "tank assist") then return false end
  for _,p in ipairs(RT.BotSpecs[r.class]) do if p[4]~=r.ai and contains(row,p[4]) then return false end end
  for _,id in ipairs({"offheal","offdps"}) do if contains(row,id) then return false end end
  for _,id in ipairs(r.encounters) do if not contains(row,id) then return false end end
  return true
 end)
 add("movement",function() return r.movement end,"send")
 add("movement",function() return "nc -tank assist,-dps assist,"..(r.role=="tank" and "+tank assist" or "+dps assist") end,"send")
 add("movement","nc ?","strategy",function(row)
  return contains(row,r.movement) and not contains(row,r.movement=="stay" and "follow" or "stay") and
   contains(row,r.role=="tank" and "tank assist" or "dps assist") and not contains(row,r.role=="tank" and "dps assist" or "tank assist")
 end)
 -- Verify actual Talent again immediately before the destructive equipment step.
 add("talent",nil,"inspect",function(row) return row.activeGroup==r.activeGroup and row.talentsComplete and same(row.points,r.points) end)
 add("gear",function() return "autogear reset"..(r.limit and " "..r.limit or "") end,"gear")
 add("gear",nil,"inspect",function(row)
  if row.activeGroup~=r.activeGroup or not row.talentsComplete or not same(row.points,r.points) or not row.gearComplete then return false end
  local slots={};for _,item in ipairs(row.items) do slots[item.slot]=true end
  for _,slot in ipairs({1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,18}) do if not slots[slot] then return false end end
  r.gearChanged=equipment(row)~=r.beforeGear
  return r.gearAcknowledged==true
 end)
 add("result","who","who",function(row) return who(row,true) and row.serverGearValue>0 end)
end
function PB:SpecAdvance(r)
 r.wait=nil;r.index=r.index+1;r.nextAt=GetTime()+1;self:SpecNotify()
end
function PB:ReceiveSpecGear(text,sender)
 local r=self.specFlow;local w=r and r.wait
 if not w or w.kind=="inspect" or GetTime()>=w.deadline then return end
 local realm=(GetRealmName() or ""):gsub("%s","")
 if sender~=r.name and sender~=r.name.."-"..realm then return end
 local ok,err=self:SpecGuard(r);if not ok then self:StopSpecGear(err);return end
 text=clean(text);if not text then return end
 local value
 if w.kind=="who" then value=self:ParseWho(text)
 elseif w.kind=="strategy" then value=self:ParseStrategies(text)
 elseif w.kind=="pick" then
  if text=="Picking "..r.preset then value=true
  elseif text:match("^Spec .- not found$") or text=="Unknown command." then self:StopSpecGear("spec_bad_preset");return end
 elseif w.kind=="gear" then
  if text:match("^I'm erasing my gear and regearing from scratch %(.+%)%.$") then value=true;r.gearAcknowledged=true
  elseif text=="autogear command is not allowed, please check the configuration." or text=="You cannot use autogear on alt bots." then self:StopSpecGear("spec_gear_denied");return
  elseif text=="Unknown command." then self:StopSpecGear("spec_gear_unknown");return end
 elseif w.kind=="presets" then
  local index,name,a,b,c=text:match("^(%d+)%. ([%w ]+) %((%d+)%-(%d+)%-(%d+)%)$")
  if index then
   index=tonumber(index);a,b,c=tonumber(a),tonumber(b),tonumber(c)
   if index<1 or index>64 or a+b+c>71 or r.presets[index] then self:StopSpecGear("spec_bad_preset");return end
   r.presets[index]={name=name,points={a,b,c}};r.presetCount=r.presetCount+1;return
  end
  local total=tonumber(text:match("^Total (%d+) specs found$"))
  if total then
   if total~=r.presetCount or total<1 then self:StopSpecGear("spec_bad_preset");return end
   for i=1,total do local p=r.presets[i];if not p then self:StopSpecGear("spec_bad_preset");return end;if p.name==r.preset then r.points=p.points end end
   if not r.points or r.points[1]+r.points[2]+r.points[3]~=71 then self:StopSpecGear("spec_bad_preset");return end
   for tree=1,3 do if tree~=r.tree and r.points[tree]>=r.points[r.tree] then self:StopSpecGear("spec_bad_preset");return end end
   value=true
  end
 end
 if not value then return end
 if w.accept and not w.accept(value) then self:StopSpecGear(w.kind=="who" and "spec_who_mismatch" or "spec_ai_mismatch");return end
 self:SpecAdvance(r)
 if w.kind=="gear" then r.nextAt=GetTime()+2 end
end
function PB:ReceiveSpecSystem(text)
 local r=self.specFlow;local w=r and r.wait
 if not w or w.kind~="gear" or GetTime()>=w.deadline then return end
 text=clean(text);local names,message
 if text then names,message=text:match("^([^:]+): (.+)$") end
 if not names or (message~="autogear command is not allowed, please check the configuration." and message~="You cannot use autogear on alt bots.") then return end
 local count,found=0,false
 for name in (names..", "):gmatch("(.-), ") do
  count=count+1;if count>40 or not V.Name(name) then return end
  if name==r.name then found=true end
 end
 if not found then return end
 local good,err=self:SpecGuard(r);self:StopSpecGear(good and "spec_gear_denied" or err)
end
function PB:SpecRefresh(r)
 if r.renewing then return true end
 if not RT.Access:Feature("pb.control") then
  if not RT.Access:WasAllowed("bots.list",{}) then self:StopSpecGear("r12_no_permission");return true end
  r.renewing=true
  local op,err=RT.Access:Renew("playerbots bot","bots.list",function(allowed)
   if self.specFlow~=r then return end;r.renewing=nil
   if not allowed or not RT.Access:Feature("pb.control") then self:StopSpecGear("r12_no_permission") end
  end)
  if not op then r.renewing=nil;self:StopSpecGear(err) end;return true
 end
 if not self.rosterValid or self.identity~=RT:Identity() or GetTime()-(self.rosterAt or 0)>20 then
  r.renewing=true
  local op,err=self:ReadRoster(function(good)
   if self.specFlow~=r then return end;r.renewing=nil
   if not good or not self.roster[r.name] then self:StopSpecGear("bot_roster_stale") end
  end)
  if not op then r.renewing=nil;self:StopSpecGear(err) end;return true
 end
 if not self.roster or not self.roster[r.name] or not self.records or not self.records[r.name] or self.records[r.name].class~=r.class then self:StopSpecGear("bot_roster_stale");return true end
end
function PB:SpecTick()
 local r=self.specFlow;if not r then return end
 local now=GetTime();if r.tickAt and now<r.tickAt then return end;r.tickAt=now+.2
 if now>=r.deadline then self:StopSpecGear("timeout");return end
 local ok,err=self:SpecGuard(r);if not ok then self:StopSpecGear(err);return end
 local w=r.wait
 if w then
  if now>=w.deadline then self:StopSpecGear("spec_uncertain");return end
  if w.kind=="inspect" and now>=w.nextRead then
   w.nextRead=now+.25
   if not w.requested then
    if now<w.requestAt then return end
    w.requested=true
    local accepted,errorCode=RT.InspectAdapter:Request(r.name)
    if not accepted then self:StopSpecGear(errorCode) end
    return
   end
   local row=RT.InspectAdapter:Read(r.name)
   if row and row.owner==r.owner and row.verified and row.stamp>w.requestEpoch and row.guid==r.guid then
    if not w.accept(row) then self:StopSpecGear("spec_inspect_mismatch");return end
    self:SpecAdvance(r)
   end
  end
  return
 end
 if now<r.nextAt or self:SpecRefresh(r) then return end
 if not self.specFlow then return end
 local step=r.steps[r.index];if not step then self:StopSpecGear("spec_observed");return end
 r.stage=step.stage
 if step.kind=="inspect" then
  local epoch=time();r.wait={kind="inspect",accept=step.accept,requestEpoch=epoch,deadline=now+18,nextRead=now+.25,requestAt=now+1.1}
 else
  if self.lastWhisper and now-self.lastWhisper<1 then return end
  local command=type(step.command)=="function" and step.command() or step.command
  if #command>230 then self:StopSpecGear("invalid_bot_command");return end
  r.wait={kind=step.kind,accept=step.accept,deadline=now+12}
  self.specWire=true;local sent,errorCode=self:Whisper(r.name,command,true);self.specWire=nil
  if not sent then self:StopSpecGear(errorCode);return end
  if step.kind=="pick" then r.talentSent=true end
  if step.kind=="gear" then r.gearSent=true end
  if step.kind=="send" then self:SpecAdvance(r) end
 end
 self:SpecNotify()
end
