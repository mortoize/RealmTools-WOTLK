local _,ns=...
local RT=ns.RT
local V=RT.Validate
local GM={};RT:RegisterModule("gm",GM)
GM.professions={{171,"Alchemy"},{164,"Blacksmithing"},{333,"Enchanting"},{202,"Engineering"},{182,"Herbalism"},{773,"Inscription"},{755,"Jewelcrafting"},{165,"Leatherworking"},{186,"Mining"},{393,"Skinning"},{197,"Tailoring"},{185,"Cooking"},{129,"First Aid"},{356,"Fishing"},{762,"Riding"}}

local function named(a) return RT:CaptureTarget("named",a.name) end
local function selected(a)
    if a.targetScope=="self" then return RT:CaptureTarget("self_selected") end
    return RT:CaptureTarget("selected",a.name)
end
local function register(id,mutates,build) RT:RegisterAction("gm."..id,{module="gm",mutates=mutates,build=build}) end

register("mode",true,function(a)
    if type(a.enabled)~="boolean" then return nil,"native_invalid_arguments" end
    return "gm "..(a.enabled and "on" or "off"),RT:CaptureTarget("self"),nil,{feature="gm.mode"}
end)

register("lookup_item",false,function(a)
    local q,err=V.Query(a.query);if not q then return nil,err end
    return "lookup item "..q
end)
register("lookup_skill",false,function(a)
    local q,err=V.Query(a.query);if not q then return nil,err end
    return "lookup skill "..q
end)
register("item",true,function(a)
    local target,err=named(a);if not target then return nil,err end
    local id=V.Item(a.item);local count=V.Integer(a.count,1,100000)
    if not id or not count or (a.direction~="give" and a.direction~="remove") then return nil,"invalid_item_amount" end
    return "additem "..target.name.." "..id.." "..(a.direction=="remove" and -count or count),target
end)
register("level",true,function(a)
    local target,err=named(a);if not target then return nil,err end
    local value=V.Integer(a.value,1,80);if not value then return nil,"invalid_level" end
    return "character level "..target.name.." "..value,target
end)
register("level_delta",true,function(a)
    local target,err=named(a);if not target then return nil,err end
    local value=V.Integer(a.value,-79,79);if not value or value==0 then return nil,"invalid_level" end
    return "levelup "..target.name.." "..value,target
end)
register("talentpoints",true,function(a)
    local target,err=selected(a);if not target then return nil,err end
    local value=V.Integer(a.value,1,1000);if not value then return nil,"invalid_talents" end
    return "modify talentpoints "..value,target
end)
register("reset_talents",true,function(a)
    local target,err=named(a);if not target then return nil,err end
    return "reset talents "..target.name,target
end)
register("setskill",true,function(a)
    local target,err=selected(a);if not target then return nil,err end
    local skill=V.Integer(a.skill,1,65535);local maximum=V.Integer(a.maximum,1,65535);local value=maximum and V.Integer(a.value,1,maximum)
    if not skill or not value then return nil,"invalid_skill" end
    return "setskill "..skill.." "..value.." "..maximum,target
end)
register("recipes",true,function(a)
    local target,err=selected(a);if not target then return nil,err end
    for _,p in ipairs(GM.professions) do
        if p[1]~=762 and p[1]==tonumber(a.skill) then return "learn all recipes "..p[2],target end
    end
    return nil,"invalid_profession"
end)
register("crafts",true,function() return "learn all crafts",RT:CaptureTarget("self") end)
register("profession_rank",true,function(a)
    local target,err=selected(a);if not target then return nil,err end
    local skill=V.Integer(a.skill,1,65535);local step=V.Integer(a.rank,1,6)
    local rank=skill and step and RT.ProfessionRanks[skill] and RT.ProfessionRanks[skill][step]
    if not rank then return nil,"invalid_profession" end
    return "learn "..rank.spell,target,nil,{feature="profession.rank",reviewText=RT:Text("profession_rank_note").."\n\nlearn "..rank.spell.." · "..rank.label.." · "..rank.cap}
end)
register("maxskill",true,function(a)
    local target,err=selected(a);if not target then return nil,err end
    return "maxskill",target
end)
register("money",true,function(a)
    local target,err=selected(a);if not target then return nil,err end
    local amount=V.Money(a.gold,a.silver,a.copper)
    if not amount or (a.direction~="give" and a.direction~="remove") then return nil,"invalid_money" end
    local direction=a.direction
    if direction=="give" and target.guid~=UnitGUID("player") then return nil,"boundary" end
    local function guard()
        if direction=="give" and (target.guid~=UnitGUID("player") or amount>=2147483646-GetMoney()) then return false,"boundary" end
        return true
    end
    local ok,reason=guard();if not ok then return nil,reason end
    return "modify money "..(a.direction=="remove" and -amount or amount),target,guard
end)

-- Reviewed simple actions retain their individual target contract.
for _,row in ipairs({{"revive","revive"},{"appear","appear"},{"summon","summon"},{"pinfo","pinfo"}}) do
    local id,command=row[1],row[2]
    register(id,id~="pinfo",function(a)
        local target,err=named(a);if not target then return nil,err end
        if (id=="summon" or id=="appear") and target.name:lower()==(UnitName("player") or ""):lower() then return nil,"r10_self_teleport" end
        return command.." "..target.name,target
    end)
end

function GM:ParseItems(lines)
    local result={items={},capped=false,complete=false};local seen={}
    for _,line in ipairs(lines) do
        local id,name=line:match("|Hitem:(%d+)[^|]-|h%[(.-)%]|h")
        id=tonumber(id)
        if id and not seen[id] then
            seen[id]=true;result.items[#result.items+1]={id=id,name=name,link=line:match("(|c%x%x%x%x%x%x%x%x|Hitem:.-|h|r)")}
        end
        local lower=line:lower()
        if not id and (lower:find("maximum number of matches",1,true) or lower:find("max results",1,true)) then result.capped=true end
    end
    -- Completeness is never inferred from an unknown server lookup limit/locale.
    return result
end

function RT:SearchItems(query,callback)
    self.runtime.itemQuerySerial=(self.runtime.itemQuerySerial or 0)+1
    local serial=self.runtime.itemQuerySerial
    local operation,err=self:Run("gm.lookup_item",{query=query},function(op)
        local parsed=GM:ParseItems(op.lines)
        if serial~=self.runtime.itemQuerySerial then return end
        self.runtime.itemResults={query=query,operation=op,items=parsed.items,capped=parsed.capped,complete=false}
        if callback then callback(self.runtime.itemResults) end
    end)
    return operation,err
end
