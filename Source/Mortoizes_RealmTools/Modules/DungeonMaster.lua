local _,ns=...
local RT=ns.RT;local V=RT.Validate
local DM={};RT:RegisterModule("dungeonmaster",DM)
local function action(id,mutates,build)
    RT:RegisterAction("dm."..id,{module="dungeonmaster",mutates=mutates,build=build,discovery=id=="status"})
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
action("start",true,function(a)
    local name=V.Name(a.name);local mode=V.Integer(a.mode,0,2);local tier=V.Integer(a.tier,0,2)
    if not name or not mode or not tier then return nil,"invalid_expedition" end
    return "dm start "..name.." "..mode.." "..tier,{mode="named",name=name}
end)
action("rogue",true,function(a)
    local name=V.Name(a.name);local difficulty=V.Integer(a.difficulty,1,4294967295);local theme=V.Integer(a.theme,1,4294967295)
    if not name or not difficulty or not theme then return nil,"invalid_roguelike" end
    return "dm rogue "..name.." "..string.format("%.0f %.0f",difficulty,theme),{mode="named",name=name}
end)
function DM:Probe()
    RT:Run("dm.status",{},function(op)
        local text=table.concat(op.lines,"\n")
        RT:SetEvidence("dungeonmaster",op.state=="handler_complete" and text:find("=== Dungeon Master Status ===",1,true)~=nil,op.state)
    end)
end
