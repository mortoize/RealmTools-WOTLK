local _,ns=...
local RT=ns.RT;local V=RT.Validate
local PB={classes={"warrior","paladin","hunter","rogue","priest","shaman","mage","warlock","druid","dk"}}
PB.classNames={warrior="Warrior",paladin="Paladin",hunter="Hunter",rogue="Rogue",priest="Priest",shaman="Shaman",mage="Mage",warlock="Warlock",druid="Druid",dk="Death Knight"}
RT:RegisterModule("playerbots",PB)
RT:RegisterAction("bots.list",{module="playerbots",discovery=true,build=function() return "playerbots bot list" end})
for _,id in ipairs({"add","remove"}) do
    local command=id
    RT:RegisterAction("bots."..command,{module="playerbots",mutates=true,build=function(a)
        local name,err=V.Name(a.name);if not name then return nil,err end
        return "playerbots bot "..command.." "..name,{mode="named",name=name}
    end})
end
RT:RegisterAction("bots.addclass",{module="playerbots",mutates=true,build=function(a)
    for _,class in ipairs(PB.classes) do if a.class==class then return "playerbots bot addclass "..class end end
    return nil,"invalid_class"
end})

function PB:ParseRoster(text)
    if type(text)~="string" or #text>32768 then return nil,"bot_roster_invalid" end
    local body=text:match("^Bot roster: (.*)$");if not body or body:find("[\r\n]") then return nil,"bot_roster_invalid" end
    local classes={};for token,label in pairs(self.classNames) do classes[label]=token end;classes.DeathKnight="dk"
    local rows,online={},{};local count=0
    if body~="" then
        for part in (body..", "):gmatch("(.-), ") do
            local sign,name,class=part:match("^([%+%-])([^ ]+) (.+)$");class=classes[class]
            if not sign or not V.Name(name) or not class then return nil,"bot_roster_invalid" end
            if rows[name] and (rows[name].online~=(sign=="+") or rows[name].class~=class) then return nil,"bot_roster_invalid" end
            if not rows[name] then count=count+1;if count>200 then return nil,"bot_roster_invalid" end end
            rows[name]={name=name,class=class,online=sign=="+"};if sign=="+" then online[name]=true end
        end
    end
    return rows,online
end
function PB:ReadRoster(callback)
    local identity=RT:Identity()
    return RT:Run("bots.list",{},function(op)
        if identity~=RT:Identity() then return end
        local rows,online
        if op.state=="handler_complete" then rows,online=self:ParseRoster(table.concat(op.lines,"\n")) end
        if rows then self.records=rows;self.roster=online;self.rosterAt=GetTime();self.identity=identity;self.rosterValid=true
        else self.rosterValid=false end -- Keep previous observations, never turn a failed read into an empty roster.
        RT:SetEvidence("playerbots",rows~=nil,op.state)
        if callback then callback(rows~=nil,op) end
    end)
end
function PB:Probe()
    return self:ReadRoster()
end

function PB:Composition(size,ownRole,members)
    size=V.Integer(size,5,25)
    if size~=5 and size~=10 and size~=25 then return nil,"invalid_size" end
    local templates={[5]={tank=1,healer=1,dps=3},[10]={tank=2,healer=3,dps=5},[25]={tank=2,healer=5,dps=18}}
    if not templates[size][ownRole] then return nil,"invalid_role" end
    members=members or {};if #members+1>size then return nil,"roster_overfull" end
    local left={tank=templates[size].tank,healer=templates[size].healer,dps=templates[size].dps}
    left[ownRole]=left[ownRole]-1
    local unknown=0
    for _,member in ipairs(members) do
        if left[member.role]~=nil then left[member.role]=left[member.role]-1 else unknown=unknown+1 end
    end
    local excess={tank=0,healer=0,dps=0}
    for role,value in pairs(left) do if value<0 then excess[role]=-value;left[role]=0 end end
    return {size=size,missing=left,excess=excess,unknown=unknown,openSlots=size-1-#members,existing=1+#members,automatic=false}
end

PB.simpleCommands={follow=true,stay=true,attack=true,flee=true,leave=true,summon=true,release=true,revive=true,ready=true,rebuff=true,["give leader"]=true,["reset botAI"]=true,repair=true,trainer=true,maintenance=true,autogear=true,["equip upgrade"]=true,["cancel tree form"]=true,["cancel travel form"]=true,["cancel bear form"]=true,["cancel dire bear form"]=true,["cancel cat form"]=true,["cancel moonkin form"]=true,["cancel aquatic form"]=true,eat=true,drink=true,spells=true,quests=true,stats=true,reputation=true,["pet attack"]=true}
function PB:Whisper(name,command,structured)
    if self.specFlow and not self.specWire then return nil,"busy" end
    name=V.Name(name)
    if not name or (not self.simpleCommands[command] and not structured) or type(command)~="string" or #command>230 or command:find("[%c]") or (not structured and command:find("|",1,true)) then return nil,"invalid_bot_command" end
    if self.presence~="present" or RT.db.modules.playerbots==false or RT.readOnly then return nil,"unavailable" end
    if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
    if not self.rosterValid or not self.roster or not self.roster[name] or self.identity~=RT:Identity() or GetTime()-(self.rosterAt or 0)>30 then return nil,"bot_roster_stale" end
    if not UnitInParty(name) and not UnitInRaid(name) then return nil,"not_in_group" end
    local current=GetTime()
    if self.lastWhisper and current-self.lastWhisper<.5 then return nil,"throttled" end
    self.lastWhisper=current
    local sent=pcall(SendChatMessage,command,"WHISPER",nil,name);if not sent then return nil,"send_failed" end
    return true -- Dispatched only. No bot acknowledgement is claimed.
end
