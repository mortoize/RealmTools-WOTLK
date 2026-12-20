-- Only reviewed access/admin routes use the native deferred system-message adapter.
-- Native system messages carry no universal request nonce. A shape/target mismatch
-- never changes capability state, and transport OK never means business success.
local _,ns=...
local RT=ns.RT
local D={maximum=131072,maxChunks=640,timeout=35};RT.Deferred=D

local function decimal(value)
    return type(value)=="string" and #value<=20 and value:match("^%d+$")~=nil
end
function D:Envelope(value)
    local J=RT.JSON
    if not J.IsObject(value) or value.schemaVersion~=1 or type(value.ok)~="boolean"
        or not decimal(value.realmId) or type(value.evaluatedAt)~="string" or #value.evaluatedAt>40 then return false end
    if value.ok then return J.IsObject(value.data) end
    return J.IsObject(value.error) and type(value.error.code)=="string" and #value.error.code<=80
        and type(value.error.message)=="string" and #value.error.message<=4096
end
function D:OwnStatusOperation(op)
    return op and op.deferred and op.acked and not op.mutates and op.identity==RT:Identity() and
        (op.action=="access.playerbots" and op.command=="playerbots access status --format json" or
         op.action=="access.dungeonmaster" and op.command=="dm access status --format json")
end
function D:OwnStatusValue(op,value)
    if not self:OwnStatusOperation(op) or not self:Envelope(value) or not value.ok or op.realmId and value.realmId~=op.realmId then return false end
    local called,accepted=pcall(op.deferred.match,value.data,value)
    return called and accepted==true
end
function D:HideOwnStatus(message)
    if type(message)~="string" or #message>4096 then return false end
    -- Chat frames and our event frame may run in either order. The receipt is
    -- valid only in the same client frame, for this identity and exact text.
    local last=self.hiddenStatus
    if last and last.at==GetTime() and last.identity==RT:Identity() and last.text==message then return true end
    if last and last.at~=GetTime() then self.hiddenStatus=nil end
    local op=RT.Broker.active
    if not self:OwnStatusOperation(op) then return false end
    if not message:match('^%s*{"schemaVersion"%s*:%s*1%s*,') then return false end
    local value=RT.JSON.Decode(message,4096)
    return value and self:OwnStatusValue(op,value) or false
end
function D:InstallChatFilter()
    if self.chatFilterInstalled or type(ChatFrame_AddMessageEventFilter)~="function" then return end
    ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM",function(_,_,message) return D:HideOwnStatus(message) end)
    self.chatFilterInstalled=true
end
function D:Accept(op,text,correlated)
    local value=RT.JSON.Decode(text,self.maximum)
    if not value or not self:Envelope(value) then return false end
    if op.realmId and value.realmId~=op.realmId then return false end
    if value.ok then
        local called,accepted=pcall(op.deferred.match,value.data,value)
        if not called or not accepted then return false end
    end
    op.envelope=value;op.data=value.ok and value.data or nil
    op.businessError=not value.ok and value.error.code or nil
    op.businessMessage=not value.ok and value.error.message or nil
    op.businessCorrelated=correlated or value.ok
    if not correlated and #text<=4096 and self:OwnStatusValue(op,value) then self.hiddenStatus={text=text,at=GetTime(),identity=RT:Identity()} end
    op.lines={value.ok and (op.deferred.summary or RT:Text("r11_business_complete")) or value.error.message}
    -- Unframed generic errors cannot prove which mutation failed.
    RT.Broker:Finish(value.ok and "handler_complete" or not correlated and op.mutates and "uncertain" or "handler_failed")
    return true
end
function D:TransportComplete(op,failed)
    if #op.lines>0 then
        if self:Accept(op,table.concat(op.lines,""),true) then return end
        -- An inline non-JSON native error is still correlated by the addon counter.
        RT.Broker:Finish(failed and "handler_failed" or "invalid_response")
        return
    end
    if failed then RT.Broker:Finish("handler_failed");return end
    op.transportComplete=true;op.state="awaiting_result";op.deadline=GetTime()+self.timeout
end
function D:Receive(message)
    local op=RT.Broker.active
    if not op or not op.deferred or not op.acked or op.identity~=RT:Identity() or type(message)~="string" then return end
    local s=op.jsonStream
    if not s then
        if not message:match('^%s*{"schemaVersion"%s*:%s*1%s*,') then return end
        s={parts={},bytes=0,chunks=0,depth=0,quoted=false,escaped=false,started=false};op.jsonStream=s
    end
    s.bytes=s.bytes+#message;s.chunks=s.chunks+1
    if s.bytes>self.maximum or s.chunks>self.maxChunks then RT.Broker:Finish("response_limit");return end
    s.parts[#s.parts+1]=message
    for i=1,#message do
        local c=message:sub(i,i)
        if s.quoted then
            if s.escaped then s.escaped=false elseif c=="\\" then s.escaped=true elseif c=='"' then s.quoted=false end
        elseif c=='"' then s.quoted=true
        elseif c=="{" or c=="[" then s.depth=s.depth+1;s.started=true
        elseif c=="}" or c=="]" then
            s.depth=s.depth-1
            if s.depth<0 then op.jsonStream=nil;return end
            if s.depth==0 and s.started then
                if message:sub(i+1):find("%S") then op.jsonStream=nil;return end
                local body=table.concat(s.parts);op.jsonStream=nil
                self:Accept(op,body,false);return
            end
        end
        if s.depth>24 then RT.Broker:Finish("response_limit");return end
    end
end
