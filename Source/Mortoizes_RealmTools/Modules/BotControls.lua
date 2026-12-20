local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots;local V=RT.Validate
PB.observations={};PB.queryTimes={}
local roleLabels={tank="Tank",healer="Healer",dps="DPS"}
function PB:UnitByName(name,world)
    local group=self:GroupSnapshot()
    if group then for _,r in ipairs(group.rows) do if r.name==name then return r end end end
    if world and UnitIsPlayer("target") and UnitName("target")==name then
        local _,class=UnitClass("target");local classMap={WARRIOR="warrior",PALADIN="paladin",HUNTER="hunter",ROGUE="rogue",PRIEST="priest",DEATHKNIGHT="dk",SHAMAN="shaman",MAGE="mage",WARLOCK="warlock",DRUID="druid"}
        local guid=UnitGUID("target");if guid and classMap[class] then return {name=name,guid=guid,class=classMap[class],unit="target"} end
    end
end
local function plain(text)
    if type(text)~="string" or #text>4096 then return end
    return text:gsub("|H.-|h(.-)|h","%1"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|h",""):gsub("|T.-|t","")
end
function PB:ParseWho(text)
    text=plain(text);if not text then return end
    local spec,a,b,c,class,level,score,rest=text:match("^.- %[[MF]%] (.-) %((%d+)/(%d+)/(%d+)%) (.-) %((%d+) lvl%), (%d+) GS %([^)]*%)(.*)$")
    if not spec or #spec>48 then return end
    local token;for t,label in pairs(self.classNames) do if class==label or t=="dk" and class=="DeathKnight" then token=t end end
    a,b,c,level,score=tonumber(a),tonumber(b),tonumber(c),tonumber(level),tonumber(score)
    if not token or not V.Integer(level,1,80) or not V.Integer(score,0,100000) or a>71 or b>71 or c>71 or a+b+c>71 then return end
    local master=rest:match(", playing with ([^,]+)$");if master and not V.Name(master) then return end
    return {class=token,spec=spec,talents={a,b,c},level=level,serverGearValue=score,master=master,buildPartial=a+b+c>0,fullBuildVerified=false,gearRoleVerified=false}
end
function PB:ParseStrategies(text)
    text=plain(text);local body=text and text:match("^Strategies: (.*)$");if not body then return end
    local list={};if body=="" then return list end
    for token in (body..", "):gmatch("(.-), ") do
        if #list>=128 or #token<1 or #token>64 or token:find("[^%w _%-]") then return end;list[#list+1]=token
    end
    return list
end
function PB:ObservationSummary(name)
    local observed=self.observations[name];local text=RT:Text("bot_observation_note")
    if not observed then return text end
    local row=observed.who
    if row then
        local fresh=GetTime()-row.at<=30 and self:UnitByName(name,true)
        text=text.."\n"..name.." · "..(fresh and RT:Text("bot_observed") or RT:Text("unknown")).." · "..self.classNames[row.class].." / "..row.spec.." · "..table.concat(row.talents,"/").." · Level "..row.level
        text=text.."\n"..RT:Text("bot_gear_value")..": "..row.serverGearValue.." · "..RT:Text("bot_master")..": "..(row.master or RT:Text("unknown"))
        if not row.buildPartial then text=text.."\n"..RT:Text("bot_zero_talents") end
    end
    for _,engine in ipairs({"co","nc","de"}) do if observed[engine] then text=text.."\n"..engine..": "..table.concat(observed[engine].strategies,", ").." · "..RT:Text("bot_legacy_reply") end end
    return text
end
function PB:BotNotify(code,name)
    self.botMessage=RT:Text(code)
    if RT.window and RT.window:IsShown() and RT.page=="playerbots" and RT.window.botSummary then
        local selected=RT.window.name.edit:GetText();local summary=RT.window.botSummary
        summary.text:SetText(self.botMessage.."\n"..self:ObservationSummary(selected))
        summary:SetHeight(math.max(110,summary.text:GetStringHeight()+8));summary:GetParent().layoutBaseHeight=summary:GetHeight()+180
        RT:ReflowSections();RT.window.body:SetHeight(RT.cursorY+10)
    end
    RT:Changed()
end
function PB:Observe(name,query)
    if self.specFlow then return nil,"busy" end
    if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
    name=V.Name(name)
    if not name or not ({who=true,co=true,nc=true,de=true})[query] then return nil,"invalid_bot_command" end
    if self.query then return nil,"busy" end
    if self.presence~="present" or RT.db.modules.playerbots==false then return nil,"unavailable" end
    local unit=self:UnitByName(name,query=="who");if not unit then return nil,"bot_unit_unknown" end
    if name==UnitName("player") or unit.guid==UnitGUID("player") then return nil,"simple_who_self" end
    if query~="who" and (not self.rosterValid or not self.roster or not self.roster[name] or self.identity~=RT:Identity() or GetTime()-(self.rosterAt or 0)>30) then return nil,"bot_roster_stale" end
    local timeKey=name..":"..query;local previous=self.queryTimes[timeKey]
    if previous and GetTime()-previous<30 then return nil,"bot_query_cooldown" end
    if self.lastWhisper and GetTime()-self.lastWhisper<.5 then return nil,"throttled" end
    local count=0;for key,at in pairs(self.queryTimes) do if GetTime()-at>60 then self.queryTimes[key]=nil else count=count+1 end end
    if count>=128 and not previous then return nil,"bot_cache_full" end
    self:InstallBotService();self.lastWhisper=GetTime();self.queryTimes[timeKey]=GetTime()
    self.query={name=name,guid=unit.guid,class=unit.class,kind=query,identity=RT:Identity(),at=GetTime(),deadline=GetTime()+5,revision=self.observationRevision or 0}
    self:BotWake()
    local sent=pcall(SendChatMessage,query=="who" and "who" or query.." ?","WHISPER",nil,name)
    if not sent then self.query=nil;self:BotWake();return nil,"send_failed" end
    self:BotNotify("sent",name);return true
end
function PB:ReceiveObservation(text,sender)
    local q=self.query;if not q or GetTime()>=q.deadline or q.identity~=RT:Identity() or q.revision~=(self.observationRevision or 0) then return end
    local realm=(GetRealmName() or ""):gsub("%s","")
    if sender~=q.name and sender~=q.name.."-"..realm then return end
    local unit=self:UnitByName(q.name,q.kind=="who");if not unit or unit.guid~=q.guid or unit.class~=q.class then return end
    local data=q.kind=="who" and self:ParseWho(text) or self:ParseStrategies(text)
    if not data or q.kind=="who" and data.class~=q.class then return end
    local record=self.observations[q.name] or {};self.observations[q.name]=record
    if q.kind=="who" then
        data.at=q.at;data.guid=q.guid;data.identity=q.identity;data.correlation="legacy_without_request_id";record.who=data
    else record[q.kind]={strategies=data,at=q.at,guid=q.guid,identity=q.identity,engineVerified=false,correlation="legacy_without_request_id"} end
    record.at=q.at
    local count,oldest,oldAt=0,nil,math.huge
    for name,row in pairs(self.observations) do count=count+1;if row.at<oldAt then oldest=name;oldAt=row.at end end
    if count>64 and oldest then self.observations[oldest]=nil end
    self.query=nil;self:BotWake();self:BotNotify("bot_observed",q.name)
end
function PB:InvalidateObservations(name)
    if RT.InspectAdapter and (not name or RT.InspectAdapter.current and RT.InspectAdapter.current.name==name) then RT.InspectAdapter.current=nil end
    self.observationRevision=(self.observationRevision or 0)+1
    if name then self.observations[name]=nil else self.observations={} end
    self.query=nil;self:BotWake()
end
local function word(value,maximum)
    return type(value)=="string" and #value>=1 and #value<=(maximum or 64) and value:match("^[%w][%w _%-]*$") and not value:find("  ") and value:sub(-1)~=" " and value
end
function PB:ControlCommand(id,args)
    args=args or {}
    if self.simpleCommands[id] then return id end
    if id=="strategy" then
        if args.engine=="co" and (args.change=="add" or args.change=="toggle") then
            local role=({tank=true,heal=true,healer=true,dps=true,offheal=true,offdps=true})[args.strategy]
            for _,presets in pairs(RT.BotSpecs) do for _,preset in ipairs(presets) do if preset[4]==args.strategy then role=true end end end
            if role then return nil,"role_use_spec" end
        end
        if not ({co=true,nc=true,de=true})[args.engine] or not ({add="+",remove="-",toggle="~"})[args.change] or not word(args.strategy) then return nil,"invalid_bot_command" end
        return args.engine.." "..({add="+",remove="-",toggle="~"})[args.change]..args.strategy
    elseif id=="equip" or id=="unequip" or id=="use" then
        local item=V.Item(args.item);if not item then return nil,"invalid_item" end
        return ({equip="e",unequip="ue",use="u"})[id].." |Hitem:"..item..":0:0:0:0:0:0:0:0|h[Item "..item.."]|h"
    elseif id=="spell" or id=="cast" then
        local spell=V.Integer(args.spell,1,2147483647);if not spell then return nil,"invalid_spell" end
        return id.." |Hspell:"..spell.."|h[Spell "..spell.."]|h"
    elseif id=="force_attack" then return "do attack my target"
    elseif id=="formation" or id=="range" or id=="rti" then
        if not word(args.value,32) then return nil,"invalid_bot_command" end;return id.." "..args.value
    end
    return nil,"invalid_bot_command"
end
local function controlSeal(plan)
    local out={plan.identity,plan.id,plan.command,tostring(plan.target or ""),plan.groupStamp}
    for _,row in ipairs(plan.rows) do out[#out+1]=row.guid..":"..row.name..":"..row.class end
    return table.concat(out,"|")
end
function PB:PrepareControls(names,id,args)
    if self.specFlow then return nil,"busy" end
    if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
    local command,err=self:ControlCommand(id,args);if not command then return nil,err end
    if type(names)~="table" or #names<1 or #names>40 then return nil,"invalid_bot_command" end
    local rows,seen={},{}
    for _,name in ipairs(names) do
        local unit=self:UnitByName(name,false)
        if not V.Name(name) or not unit or not self.rosterValid or not self.roster or not self.roster[name] then return nil,"bot_roster_stale" end
        if not seen[unit.guid] then rows[#rows+1]={name=name,guid=unit.guid,class=unit.class};seen[unit.guid]=true end
    end
    local attack=id=="attack" or id=="force_attack" or id=="pet attack" or id=="cast"
    local target=attack and UnitGUID("target")
    if attack and (not target or not UnitExists("target") or #rows~=1) then return nil,"bot_attack_target" end
    local group=self:GroupSnapshot();if not group then return nil,"team_snapshot_unknown" end
    local plan={identity=RT:Identity(),rows=rows,id=id,command=command,at=GetTime(),target=target,targetName=attack and UnitName("target"),groupStamp=group.stamp}
    self.controlPlan=plan;self.controlSeal=controlSeal(plan);return plan
end
function PB:RunControls(plan)
    if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
    if RT.readOnly then return nil,"readonly" end
    if not plan or plan~=self.controlPlan or plan.used or plan.identity~=RT:Identity() or controlSeal(plan)~=self.controlSeal or GetTime()-plan.at>30 then return nil,"team_plan_changed" end
    if self.controlRun then return nil,"busy" end
    plan.used=true;plan.index=1;plan.results={};plan.nextAt=GetTime();self.controlRun=plan
    self:InstallBotService();self:BotTick();self:BotWake();return plan
end
function PB:StopControls()
    if self.StopSpecGear then self:StopSpecGear("cancelled") end
    if self.controlRun then self.controlRun.state="stopped";self.lastControlRun=self.controlRun;self.controlRun=nil end
    self.query=nil;self:BotWake()
end
function PB:BotTick()
    if self.specFlow then self:SpecTick() end
    if self.query and GetTime()>=self.query.deadline then local name=self.query.name;self.query=nil;self:BotNotify("timeout",name) end
    local run=self.controlRun
    if run and GetTime()>=run.nextAt then
        if run.identity~=RT:Identity() or RT.readOnly or not RT.Access:Feature("pb.control") then self:StopControls();return end
        local group=self:GroupSnapshot();if not group or group.stamp~=run.groupStamp then self:BotNotify("team_roster_changed");self:StopControls();return end
        local row=run.rows[run.index];local unit=self:UnitByName(row.name,false);local state="stale_target"
        if unit and unit.guid==row.guid and unit.class==row.class and (not run.target or UnitGUID("target")==run.target) then
            local observed=self.observations[row.name];local who=observed and observed.who
            local master=who and GetTime()-who.at<=30 and who.guid==row.guid and who.master
            if master and master~=UnitName("player") then state="bot_other_master"
            else local ok,err=self:Whisper(row.name,run.command,true);state=ok and "sent" or err end
        end
        run.results[#run.results+1]={name=row.name,state=state};run.index=run.index+1;run.nextAt=GetTime()+.5
        RT:Record({action="bots.whisper."..run.id},state)
        self:BotNotify(state,row.name)
        if run.index>#run.rows or state~="sent" then run.state=state=="sent" and "dispatched" or "blocked";self.lastControlRun=run;self.controlRun=nil end
    end
    self:BotWake()
end
function PB:BotWake()
    if self.botDriver then self.botDriver:SetScript("OnUpdate",(self.query or self.controlRun or self.specFlow) and function() PB:BotTick() end or nil) end
end
function PB:InstallBotService()
    if self.botDriver then return end
    self.botDriver=CreateFrame("Frame");self.botDriver:RegisterEvent("CHAT_MSG_WHISPER");self.botDriver:RegisterEvent("CHAT_MSG_SYSTEM");self.botDriver:RegisterEvent("PLAYER_ENTERING_WORLD")
    self.botDriver:SetScript("OnEvent",function(_,event,...)
        if event=="CHAT_MSG_WHISPER" then if PB.ReceiveSpecGear then PB:ReceiveSpecGear(...) end;PB:ReceiveObservation(...)
        elseif event=="CHAT_MSG_SYSTEM" then if PB.ReceiveSpecSystem then PB:ReceiveSpecSystem(...) end
        else PB:InvalidateObservations();PB:StopControls() end
    end)
end
