local _,ns=...
local RT=ns.RT;local V=RT.Validate
local DM={};RT:RegisterModule("dungeonmaster",DM)
local function action(id,mutates,build)
    RT:RegisterAction("dm."..id,{module="dungeonmaster",mutates=mutates,build=build,discovery=id=="status"})
end
function DM:MarkActive(active)
    if not RT.readOnly then RT.db.dmActivity=active and {owner=RT:Identity(),active=true} or nil end
    self.ownActivity={active=active,identity=RT:Identity(),at=GetTime()}
end
function DM:ObserveGossip(snapshot)
    self.npcIdentity=RT:Identity()
    local active=snapshot.text:find("Active expedition:",1,true)~=nil
    for _,option in ipairs(snapshot.options) do if option.text=="End roguelike run" then active=true end end
    local inactive=snapshot.text:find("Create a random adventure with your party or raid.",1,true)==1 and not active
    if active or inactive then self:MarkActive(active) end
    self.lastGossip={text=snapshot.text,at=snapshot.at,active=active,inactive=inactive}
end
function DM:TeamChangeAllowed()
    local hint=RT.db.dmActivity
    if type(hint)=="table" and hint.owner==RT:Identity() and hint.active==true then return false,"team_dm_active" end
    return true
end
function DM:ObserveOperation(op)
    if op.state~="handler_complete" then return end
    local command=op.command or ""
    local owner=command:match("^dm start (%S+)") or command:match("^dm rogue (%S+)")
    if command=="dm in" or command=="dm out" or owner and owner:lower()==(UnitName("player") or ""):lower() then self:MarkActive(true);self.lastOwn={text=table.concat(op.lines,"\n"),identity=RT:Identity(),at=GetTime()} end
    if command=="dm leave" then self:MarkActive(false);self.lastOwn={text=table.concat(op.lines,"\n"),identity=RT:Identity(),at=GetTime()} end
    if command=="dm status" then
        self.globalStatus={text=table.concat(op.lines,"\n"),at=GetTime()}
        local enabled,active,maximum
        for _,line in ipairs(op.lines) do
            enabled=enabled or line:match("^Enabled: (Yes)$") or line:match("^Enabled: (No)$")
            local a,b=line:match("^Active: (%d+) / (%d+)$");if a then active=tonumber(a);maximum=tonumber(b) end
        end
        self.globalStatus.enabled=enabled;self.globalStatus.active=active;self.globalStatus.maximum=maximum
    end
end
for _,id in ipairs({"in","out","leave","status","list","reload","clearcooldown"}) do
    local command=id
    action(command,command~="status" and command~="list",function() return "dm "..command end)
end
action("travel",true,function(a)
    local name=V.Name(a.name)
    if not name or (a.direction~="in" and a.direction~="out") then return nil,"invalid_travel" end
    return "dm travel "..name.." "..a.direction,{mode="named",name=name}
end)
for _,id in ipairs({"inspect","end"}) do
    local command=id
    action(command,command=="end",function(a)
        local session=V.Integer(a.session,1,4294967295);if not session then return nil,"invalid_session" end
        return "dm "..command.." "..string.format("%.0f",session)
    end)
end
action("gear",false,function(a)
    local name=V.Name(a.name);if not name then return nil,"invalid_name" end
    return "dm gear "..name,{mode="named",name=name}
end)
action("start",true,function(a)
    local name=V.Name(a.name);local mode=V.Integer(a.mode,0,2);local tier=V.Integer(a.tier,0,2)
    if not name or not mode or not tier then return nil,"invalid_expedition" end
    return "dm start "..name.." "..mode.." "..tier,{mode="named",name=name}
end)
action("rogue",true,function(a)
    local name=V.Name(a.name);local difficulty=V.Integer(a.difficulty,1,4294967295);local theme=V.Integer(a.theme,0,4294967295)
    if not name or not difficulty or not theme then return nil,"invalid_roguelike" end
    return "dm rogue "..name.." "..string.format("%.0f %.0f",difficulty,theme),{mode="named",name=name}
end)
function DM:Probe()
    RT:Run("dm.status",{},function(op)
        local text=table.concat(op.lines,"\n")
        local present=op.state=="handler_complete" and text:find("=== Dungeon Master Status ===",1,true)~=nil
        if present or self.npcIdentity~=RT:Identity() then RT:SetEvidence("dungeonmaster",present,op.state) end
    end)
end
