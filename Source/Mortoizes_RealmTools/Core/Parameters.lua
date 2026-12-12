-- Typed native command arguments. Leaf command prefixes never come from user input.
local _,ns=...
local P={};ns.RT.Parameters=P
local V=ns.RT.Validate
local function clean(value)
    if type(value)~="string" or #value>238 or value:find("[%c]") then return end
    return value:match("^%s*(.-)%s*$")
end
local function decimal(value,maximum)
    if type(value)=="number" then if not V.Integer(value,0,9007199254740991) then return end;value=string.format("%.0f",value) end
    if type(value)~="string" or #value>64 or not value:match("^%d+$") then return end
    value=value:gsub("^0+","");if value=="" then value="0" end
    if #value>#maximum or #value==#maximum and value>maximum then return end
    return value
end
local function list(value)
    if type(value)=="table" then return value end
    local text=clean(value);if not text then return end
    local values={};for token in text:gmatch("%S+") do values[#values+1]=token end;return values
end
function P.Encode(field,value)
    if field.optional and (value==nil or value=="") then return "" end
    local kind=field.kind
    if kind=="variant" then
        if type(value)~="table" then return nil,"native_branch_required" end
        local branch=V.Integer(value.branch,1,#field.choices);if not branch then return nil,"native_branch_required" end
        local selected=field.choices[branch];local encoded,err=P.Encode(selected,selected.kind=="literal" and selected.value or value.value)
        if not encoded then return nil,err end
        if selected.kind=="float" and not encoded:find("[.eE]") then encoded=encoded..".0" end
        if (selected.kind=="token" or selected.kind=="enum") and encoded:match("^[%+%-]?%d+$") then
            for i=1,branch-1 do if field.choices[i].kind=="integer" or field.choices[i].kind=="id" then return nil,"native_ambiguous_value" end end
        end
        return encoded
    elseif kind=="literal" then
        if field.optional and value==false then return "" end
        if value==nil or value==true or value==field.value then return field.value end
        return nil,"native_invalid_literal"
    elseif kind=="integer" or kind=="id" then
        if type(value)~="string" and type(value)~="number" then return nil,"invalid_integer" end
        local n=V.Integer(value,field.minimum or (kind=="id" and 1 or 0),field.maximum or 4294967295)
        if not n then return nil,"invalid_integer" end;return string.format("%.0f",n)
    elseif kind=="uint64" then
        local d=decimal(value,field.maximum or "18446744073709551615")
        if not d or field.minimum==1 and d=="0" then return nil,"invalid_integer" end;return d
    elseif kind=="float" then
        if type(value)~="string" and type(value)~="number" then return nil,"native_invalid_float" end
        local n=tonumber(value)
        if not n or n~=n or math.abs(n)==math.huge or n<(field.minimum or -3.402823466e38) or n>(field.maximum or 3.402823466e38) then return nil,"native_invalid_float" end
        return string.format("%.9g",n)
    elseif kind=="bool" then
        if value==true or value==1 or value=="1" or value=="on" or value=="true" then return "1" end
        if value==false or value==0 or value=="0" or value=="off" or value=="false" then return "0" end
        return nil,"native_invalid_boolean"
    elseif kind=="player" then
        local name=V.Name(value)
        if name then return "|Hplayer:"..name.."|h["..name.."]|h" end
        local guid=decimal(value,"4294967295")
        if guid and guid~="0" and not field.optional then return guid end
        return nil,"invalid_name"
    elseif kind=="name" then
        local name=V.Name(value);if name then return name end;return nil,"invalid_name"
    elseif kind=="account" then
        local text=clean(value)
        if not text or #text<1 or #text>64 or text:find("[^%w_@%.%-\128-\255]") or text:sub(1,1)=="-" then return nil,"invalid_name" end;return text
    elseif kind=="pattern" then
        local text=clean(value)
        if not text or #text<1 or #text>64 or not text:match("^[%w_%%\128-\255%-]+$") then return nil,"native_invalid_token" end;return text
    elseif kind=="quoted" then
        local text=clean(value);if not text or #text<1 or text:find("|",1,true) then return nil,"native_invalid_text" end
        return '"'..text:gsub('\\','\\\\'):gsub('"','\\"')..'"'
    elseif kind=="token" or kind=="enum" or kind=="secret" then
        local text=clean(value)
        if not text or #text<1 or text:find("[%s|]") then return nil,"native_invalid_token" end
        if field.values then local found=false;for _,option in ipairs(field.values) do if text==option then found=true end end;if not found then return nil,"native_invalid_token" end end
        return text
    elseif kind=="tail" then
        local text=clean(value);if not text or #text<1 or text:find("|",1,true) then return nil,"native_invalid_text" end;return text
    elseif kind=="link" then
        local id=decimal(value,"4294967295");if not id or id=="0" then return nil,"invalid_integer" end
        return "|H"..field.tag..":"..id.."|h["..id.."]|h"
    elseif kind=="prefixed" then
        local text,err=P.Encode(field.element,value);if not text then return nil,err end;return field.prefix..text
    elseif kind=="range" then
        local text=clean(value);if not text then return nil,"native_invalid_range" end
        local a,b=text:match("^(%d+)%-(%d+)$");a=a or text;b=b or a
        a=V.Integer(a,1,100000);b=V.Integer(b,1,100000)
        if not a or not b or b<a then return nil,"native_invalid_range" end
        return a==b and tostring(a) or a.."-"..b
    elseif kind=="teleport" then
        local id=decimal(value,"4294967295")
        if id and id~="0" then return "|Htele:"..id.."|h["..id.."]|h" end
        return P.Encode({kind="token"},value)
    elseif kind=="array" or kind=="vector" then
        local values=list(value)
        if not values or kind=="array" and #values~=field.count or kind=="vector" and (#values<1 or #values>(field.maximumCount or 40)) then return nil,"native_invalid_array" end
        local encoded={}
        for _,item in ipairs(values) do local text,err=P.Encode(field.element,item);if not text then return nil,err end;encoded[#encoded+1]=text end
        return table.concat(encoded," ")
    elseif kind=="duration" then
        local text=clean(value);if not text or #text>32 then return nil,"native_invalid_duration" end
        if text:match("^%d+$") then local d=decimal(text,"4294967295");if not d then return nil,"native_invalid_duration" end;return d=="0" and "0" or d.."s" end
        local pos,total=1,0;local units={d=86400,h=3600,m=60,s=1}
        while pos<=#text do
            local first,last,n,unit=text:find("(%d+)([dhms])",pos);if first~=pos then return nil,"native_invalid_duration" end
            total=total+tonumber(n)*units[unit];if total>4294967295 then return nil,"native_invalid_duration" end;pos=last+1
        end
        if total==0 then return nil,"native_invalid_duration" end
        return text
    end
    return nil,"unreviewed"
end
function P.Join(fields,values)
    if values~=nil and type(values)~="table" then return nil,"native_invalid_arguments" end
    local args={};local sensitive=false
    for _,field in ipairs(fields) do
        local text,err=P.Encode(field,values and values[field.key])
        if not text then return nil,err,field.key end
        if text~="" then args[#args+1]=text end
        if field.sensitive or field.kind=="secret" then sensitive=true end
    end
    return table.concat(args," "),nil,nil,sensitive
end
