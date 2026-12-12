local _,ns=...
local RT=ns.RT;local V=RT.Validate
local FF={nameClasses={},nameOrder={},nameCacheKeys={},lookupErrors={}};RT:RegisterModule("fastforward",FF)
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
function FF:Catalog(class)
    if self.serverCatalog and self.serverCatalog[class] then return self.serverCatalog[class] end
    local token=class=="death-knight" and "dk" or class;local source=RT.PreparationSpecs[token];local rows={}
    for _,pair in ipairs({{"tank","tank"},{"healer","heal"},{"dps","dd"}}) do
        for _,spec in ipairs(source and source[pair[1]] or {}) do rows[#rows+1]={class=class,role=pair[2],spec=spec} end
    end
    return rows
end
function FF:RememberClass(name,class,errorCode)
    local key=RT:Identity()..":"..name:lower()
    if not self.nameCacheKeys[key] then self.nameOrder[#self.nameOrder+1]=key;self.nameCacheKeys[key]=true end
    self.nameClasses[key]=class;self.lookupErrors[key]=errorCode
    if #self.nameOrder>64 then local old=table.remove(self.nameOrder,1);self.nameClasses[old]=nil;self.lookupErrors[old]=nil;self.nameCacheKeys[old]=nil end
end
function FF:LookupError(name)
    return type(name)=="string" and self.lookupErrors[RT:Identity()..":"..name:lower()] or nil
end
function FF:ClassForName(name)
    if type(name)=="string" and name:lower()==(UnitName("player") or ""):lower() then
        local _,class=UnitClass("player");class=class and class:lower()
        return class=="deathknight" and "death-knight" or class
    end
    return type(name)=="string" and self.nameClasses[RT:Identity()..":"..name:lower()] or nil
end
RT:RegisterAction("ff.profiles",{module="fastforward",discovery=true,build=function() return "ff profiles" end})
RT:RegisterAction("ff.specs",{module="fastforward",discovery=true,build=function(a)
    local value=V.Name(a.value) or V.Token(a.value);if not value then return nil,"invalid_name" end
    return "ff specs "..value
end})
RT:RegisterAction("ff.status",{module="fastforward",discovery=true,build=function(a)
    local key,err=V.Token(a.key);if not key then return nil,err end
    return "ff status "..key.." --format json"
end})
function FF:Profile(a,query)
    local level=V.Integer(a.level,60,80)
    if level~=60 and level~=70 and level~=80 then return nil,"invalid_level" end
    if not ({normal=true,heroic=true,["pre-raid"]=true})[a.gear] or level==60 and a.gear=="heroic" then return nil,"invalid_gear" end
    local class=a.class or self:ClassForName(query)
    if not class then return nil,"ff_resolving" end
    local own=self:ClassForName(query)
    if not a.account and own and own~=class then return nil,"invalid_class" end
    if a.role and not ({tank=true,heal=true,dd=true})[a.role] then return nil,"invalid_role" end
    local spec=V.Token(a.spec);if not spec then return nil,"invalid_spec" end
    local role
    for _,entry in ipairs(self:Catalog(class)) do if entry.spec==spec then role=entry.role;break end end
    if not role or a.role and a.role~=role then return nil,"invalid_spec" end
    local function guard()
        local current=not a.account and FF:ClassForName(query)
        if current and current~=class then return false,"invalid_class" end
        return true
    end
    local raid=a.gear=="pre-raid" and (level==80 and "icc" or level==70 and "karazhan" or "molten-core")
    return " --level "..level.." --gear "..a.gear.." --role "..role.." --spec "..spec..(raid and " --raid "..raid or ""),class,guard,role
end
RT:RegisterAction("ff.preview",{module="fastforward",build=function(a)
    local name,err=V.Name(a.name);if not name then return nil,err end
    local suffix,class,guard=FF:Profile(a,name);if not suffix then return nil,class end
    return "ff preview "..name..suffix.." --format json",{mode="named",name=name},guard
end})
function FF:ReadSpecs(name,callback)
    local serial=(RT.runtime.ffSpecSerial or 0)+1;RT.runtime.ffSpecSerial=serial;RT.runtime.ffSpecName=name
    local identity=RT:Identity()
    return RT:Run("ff.specs",{value=name},function(op)
        if identity~=RT:Identity() then return end
        local entries,class={},nil
        if op.state=="handler_complete" then
            for _,line in ipairs(op.lines) do
                local c,role,spec=line:match("^([%w%-]+): %-%-role (%w+) %-%-spec ([%w%-]+) %(configured Playerbots PvE template %d+%)$")
                if c and ({tank=true,heal=true,dd=true})[role] then
                    if #FF:Catalog(c)==0 or class and class~=c then entries={};class=nil;break end
                    class=c;entries[#entries+1]={class=c,role=role,spec=spec}
                end
            end
        end
        if class then FF:RememberClass(name,class);RT:SetEvidence("fastforward",true,op.state)
        elseif op.state~="cancelled" then FF:RememberClass(name,nil,"r8_class_unknown");FF:Notify(RT:Text("r8_class_unknown")) end
        local result={name=name,entries=entries,class=class,at=GetTime(),identity=RT:Identity()}
        if serial==RT.runtime.ffSpecSerial then RT.runtime.ffSpecs=result end
        if callback then callback(result) end
    end)
end
RT:RegisterAction("ff.catalog",{module="fastforward",discovery=true,build=function() return "ff specs" end})
function FF:ReadCatalog()
    return RT:Run("ff.catalog",{},function(op)
        if op.state~="handler_complete" then return end
        local catalog={};local count=0;local seen={}
        for _,line in ipairs(op.lines) do
            local class,role,spec=line:match("^([%w%-]+): %-%-role (%w+) %-%-spec ([%w%-]+) %(configured Playerbots PvE template %d+%)$")
            if class then
                if not RT.PreparationSpecs[class=="death-knight" and "dk" or class] or not ({tank=true,heal=true,dd=true})[role] or not RT.Validate.Token(spec) or seen[class..":"..spec] then return end
                seen[class..":"..spec]=true
                count=count+1;if count>64 then return end
                catalog[class]=catalog[class] or {};catalog[class][#catalog[class]+1]={class=class,role=role,spec=spec}
            end
        end
        if count>0 then FF.serverCatalog=catalog;if RT.UpdateFFForm then RT:UpdateFFForm() end end
    end)
end
function FF:Probe(callback)
    return RT:Run("ff.profiles",{},function(op)
        local present=op.state=="handler_complete" and table.concat(op.lines,"\n"):find("FastForward levels:",1,true)~=nil
        RT:SetEvidence("fastforward",present,op.state)
        if callback then callback(present) end
        if present then FF:ReadCatalog() end
    end)
end
