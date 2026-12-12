local _, ns = ...
local RT=ns.RT
local V={};RT.Validate=V

function V.Integer(value, minimum, maximum)
    local n=tonumber(value)
    if not n or n~=n or n==math.huge or n==-math.huge or n%1~=0 or n<minimum or n>maximum then return nil,"invalid_integer" end
    return n
end

function V.Name(value)
    if type(value)~="string" or #value<2 or #value>48 or not value:match("^[%a\128-\255]+$") then return nil,"invalid_name" end
    return value
end
function V.PlayerGUIDLow(value)
    local low=type(value)=="string" and value:match("^0x00000000(%x%x%x%x%x%x%x%x)$")
    return low and V.Integer(tonumber(low,16),1,4294967295) or nil
end

function V.Token(value)
    if type(value)~="string" or #value<1 or #value>64 or not value:match("^[%w_%-]+$") then return nil,"invalid_token" end
    return value
end

function V.Query(value)
    if type(value)~="string" then return nil,"invalid_query" end
    value=value:match("^%s*(.-)%s*$")
    if #value<2 or #value>120 or value:find("[%c|]") then return nil,"invalid_query" end
    return value
end

function V.Item(value)
    local text=tostring(value or "")
    local id=text:match("^%d+$") or text:match("^|c%x%x%x%x%x%x%x%x|Hitem:(%d+):[%-:%d]*|h%[[^%c|]*%]|h|r$")
    if not id then return nil,"invalid_item" end
    return V.Integer(id,1,2147483647)
end

function V.Money(gold,silver,copper)
    local g=V.Integer(gold,0,214748);local s=V.Integer(silver,0,99);local c=V.Integer(copper,0,99)
    if not g or not s or not c then return nil,"invalid_money" end
    return V.Integer(g*10000+s*100+c,1,2147483646)
end

function RT:Identity()
    return (GetRealmName() or "")..":"..(UnitGUID("player") or "")
end

function RT:CaptureTarget(mode, name)
    if mode=="self_selected" then
        local actor,selected=UnitGUID("player"),UnitGUID("target")
        if not actor then return nil,"session_changed" end
        return {mode="self_secure",name=UnitName("player"),guid=actor,selected=selected}
    end
    if mode=="self" then return {mode=mode,name=UnitName("player"),guid=UnitGUID("player")} end
    if mode=="named" then
        local valid,err=V.Name(name);if not valid then return nil,err end
        return {mode=mode,name=valid}
    end
    if mode=="selected" then
        if not UnitExists("target") or not UnitIsPlayer("target") then return nil,"select_player" end
        local actual=UnitName("target")
        if name and name~="" and actual~=name then return nil,"stale_target" end
        return {mode=mode,name=actual,guid=UnitGUID("target")}
    end
    return nil,"invalid_target_mode"
end

function RT:TargetStillValid(target)
    if not target then return true end
    if target.mode=="self_secure" then return UnitGUID("player")==target.guid and UnitGUID("target")==target.guid end
    if target.mode=="self_selected" then return UnitGUID("player")==target.guid and UnitGUID("target")==target.selected end
    if target.mode=="native" then return UnitGUID("player")==target.actor and UnitGUID("target")==target.guid end
    if target.mode=="selected" then return UnitIsPlayer("target") and UnitGUID("target")==target.guid and UnitName("target")==target.name end
    if target.mode=="self" then return UnitGUID("player")==target.guid end
    return true
end
