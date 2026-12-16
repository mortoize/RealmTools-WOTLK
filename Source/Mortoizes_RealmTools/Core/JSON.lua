-- Bounded JSON data decoder. Never executes received text.
local _,ns=...
local J={null={}};ns.RT.JSON=J
local array={kind="array"};local object={kind="object"}
function J.IsArray(value) return type(value)=="table" and getmetatable(value)==array end
function J.IsObject(value) return type(value)=="table" and getmetatable(value)==object end
local escapes={['"']='"',['\\']='\\',['/']='/',b='\b',f='\f',n='\n',r='\r',t='\t'}
local function utf8(n)
    if n<128 then return string.char(n)
    elseif n<2048 then return string.char(192+math.floor(n/64),128+n%64)
    elseif n<65536 then return string.char(224+math.floor(n/4096),128+math.floor(n/64)%64,128+n%64)
    else return string.char(240+math.floor(n/262144),128+math.floor(n/4096)%64,128+math.floor(n/64)%64,128+n%64) end
end
function J.Decode(text,maximum)
    maximum=maximum==131072 and 131072 or 65536
    if type(text)~="string" or #text>maximum then return nil,"json_limit" end
    local pos,count=1,0
    local function fail() error("invalid_json",0) end
    local function space() local _,last=text:find("^[ \n\r\t]*",pos);pos=(last or pos-1)+1 end
    local function hex()
        local s=text:sub(pos,pos+3);if #s~=4 or not s:match("^%x%x%x%x$") then fail() end
        pos=pos+4;return tonumber(s,16)
    end
    local function str()
        pos=pos+1;local result={};local start=pos
        while pos<=#text do
            -- Skip ordinary UTF-8 bytes in one native pattern scan.
            -- Quote, backslash and every forbidden control still use the same parser.
            local nextSpecial=text:find('[%z\1-\31\\"]',pos)
            if not nextSpecial then fail()end
            pos=nextSpecial;local c=text:sub(pos,pos)
            if c=='"' then result[#result+1]=text:sub(start,pos-1);pos=pos+1;return table.concat(result) end
            if c:byte()<32 then fail() end
            if c=='\\' then
                result[#result+1]=text:sub(start,pos-1);pos=pos+1;local e=text:sub(pos,pos);pos=pos+1
                if e=='u' then
                    local n=hex()
                    if n>=55296 and n<=56319 then
                        if text:sub(pos,pos+1)~='\\u' then fail() end
                        pos=pos+2;local low=hex();if low<56320 or low>57343 then fail() end
                        n=65536+(n-55296)*1024+low-56320
                    elseif n>=56320 and n<=57343 then fail() end
                    result[#result+1]=utf8(n)
                elseif escapes[e] then result[#result+1]=escapes[e] else fail() end
                start=pos
            else pos=pos+1 end
        end
        fail()
    end
    local value
    value=function(depth)
        depth=depth+1;count=count+1;if depth>24 or count>8192 then error("json_limit",0) end
        space();local c=text:sub(pos,pos)
        if c=='"' then return str()
        elseif c=='{' or c=='[' then
            local isObject=c=='{';local result=setmetatable({},isObject and object or array);local seen={};pos=pos+1;space()
            local ending=isObject and '}' or ']'
            if text:sub(pos,pos)==ending then pos=pos+1;return result end
            while true do
                local key
                if isObject then
                    space();if text:sub(pos,pos)~='"' then fail() end;key=str();space()
                    if seen[key] or text:sub(pos,pos)~=':' then fail() end;seen[key]=true;pos=pos+1
                else key=#result+1 end
                result[key]=value(depth);space();local nextChar=text:sub(pos,pos);pos=pos+1
                if nextChar==ending then return result elseif nextChar~=',' then fail() end
            end
        elseif text:sub(pos,pos+3)=='true' then pos=pos+4;return true
        elseif text:sub(pos,pos+4)=='false' then pos=pos+5;return false
        elseif text:sub(pos,pos+3)=='null' then pos=pos+4;return J.null
        else
            local start=pos
            if c=='-' then pos=pos+1 end
            if text:sub(pos,pos)=='0' then pos=pos+1
            else
                if not text:sub(pos,pos):match('[1-9]') then fail() end
                repeat pos=pos+1 until not text:sub(pos,pos):match('%d')
            end
            if text:sub(pos,pos)=='.' then
                pos=pos+1;if not text:sub(pos,pos):match('%d') then fail() end
                repeat pos=pos+1 until not text:sub(pos,pos):match('%d')
            end
            if text:sub(pos,pos):match('[eE]') then
                pos=pos+1;if text:sub(pos,pos):match('[+-]') then pos=pos+1 end
                if not text:sub(pos,pos):match('%d') then fail() end
                repeat pos=pos+1 until not text:sub(pos,pos):match('%d')
            end
            local n=tonumber(text:sub(start,pos-1));if not n or n~=n or math.abs(n)==math.huge then fail() end;return n
        end
    end
    local ok,result=pcall(function() local result=value(0);space();if pos<=#text then fail() end;return result end)
    if not ok then return nil,result end
    return result
end
