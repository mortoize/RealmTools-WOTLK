local _,ns=...
local RT=ns.RT;local V=RT.Validate
local FF={};RT:RegisterModule("fastforward",FF)
function FF:RoleLabel(role) return ({tank="Tank",heal="Healer",healer="Healer",dd="DPS",dps="DPS"})[role] or role end
function FF:ClassLabel(class)
    if class=="dk" then class="death-knight" end
    for _,row in ipairs(self.classes or {}) do if row[1]==class then return row[2] end end
    return class or "?"
end
function FF:SpecLabel(spec)
    if spec=="bear" then return "Feral (Bear)" elseif spec=="cat" then return "Feral (Cat)" end
    return tostring(spec or "?"):gsub("%-"," "):gsub("(%a)([%w]*)",function(first,rest) return first:upper()..rest end)
end
RT:RegisterAction("ff.profiles",{module="fastforward",discovery=true,build=function() return "ff profiles" end})
RT:RegisterAction("ff.specs",{module="fastforward",build=function(a)
    local value=V.Name(a.value) or V.Token(a.value);if not value then return nil,"invalid_name" end
    return "ff specs "..value
end})
RT:RegisterAction("ff.status",{module="fastforward",build=function(a)
    local key,err=V.Token(a.key);if not key then return nil,err end
    return "ff status "..key.." --format json"
end})
function FF:Profile(a,query)
    local level=V.Integer(a.level,60,80)
    if not level or (level~=60 and level~=70 and level~=80) then return nil,"invalid_level" end
    if not ({normal=true,heroic=true,["pre-raid"]=true})[a.gear] or (level==60 and a.gear=="heroic") then return nil,"invalid_gear" end
    if not ({tank=true,heal=true,dd=true})[a.role] then return nil,"invalid_role" end
    local spec=V.Token(a.spec);if not spec then return nil,"invalid_spec" end
    local role=a.role
    local function validateSpec()
        local known=RT.runtime.ffSpecs
        if not known or known.name~=query or known.identity~=RT:Identity() or GetTime()-known.at>60 then return false,"ff_specs_required" end
        for _,entry in ipairs(known.entries) do if entry.role==role and entry.spec==spec then return true end end
        return false,"invalid_spec"
    end
    local valid,reason=validateSpec();if not valid then return nil,reason end
    local raid=a.gear=="pre-raid" and (level==80 and "icc" or level==70 and "karazhan" or "molten-core")
    return " --level "..level.." --gear "..a.gear.." --role "..role.." --spec "..spec..(raid and " --raid "..raid or ""),RT.runtime.ffSpecs.class,validateSpec
end
RT:RegisterAction("ff.preview",{module="fastforward",build=function(a)
    local name,err=V.Name(a.name);if not name then return nil,err end
    local suffix,class,guard=FF:Profile(a,name);if not suffix then return nil,class end
    return "ff preview "..name..suffix.." --format json",{mode="named",name=name},guard
end})
function FF:ReadSpecs(name,callback)
    local serial=(RT.runtime.ffSpecSerial or 0)+1;RT.runtime.ffSpecSerial=serial
    RT.runtime.ffSpecName=name
    return RT:Run("ff.specs",{value=name},function(op)
        if serial~=RT.runtime.ffSpecSerial then return end
        local entries={};local class
        if op.state=="handler_complete" then
            for _,line in ipairs(op.lines) do
                local c,role,spec=line:match("^([%w%-]+): %-%-role (%w+) %-%-spec ([%w%-]+) %(configured Playerbots PvE template %d+%)$")
                if c and ({tank=true,heal=true,dd=true})[role] then
                    local supported=false;for _,option in ipairs(self.classes) do if option[1]==c then supported=true end end
                    if not supported or (class and class~=c) then entries={};class=nil;break end
                    class=c;entries[#entries+1]={class=c,role=role,spec=spec}
                end
            end
        end
        RT.runtime.ffSpecs={name=name,entries=entries,class=class,at=GetTime(),identity=RT:Identity()}
        if callback then callback(RT.runtime.ffSpecs) end
    end)
end
function FF:Probe()
    RT:Run("ff.profiles",{},function(op)
        RT:SetEvidence("fastforward",op.state=="handler_complete" and table.concat(op.lines,"\n"):find("FastForward levels:",1,true)~=nil,op.state)
    end)
end
