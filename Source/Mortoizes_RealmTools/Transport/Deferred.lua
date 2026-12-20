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
         op.action=="access.dungeonmaster" and op.command=="dm access status --format json" or
         op.action=="admin.list" and op.command:match("^playerbots admin list ") or
         op.action=="admin.show" and op.command:match("^playerbots admin show "))
end
function D:StatusBudget(op) return op and op.action and op.action:match("^admin%.") and self.maximum or 4096 end
local function nativePart(message) return #message>=237 and #message<=240 end
function D:OwnStatusValue(op,value)
    if not self:OwnStatusOperation(op) or not self:Envelope(value) or not value.ok or op.realmId and value.realmId~=op.realmId then return false end
    local called,accepted=pcall(op.deferred.match,value.data,value)
    return called and accepted==true
end
function D:StatusPrefix(op,message)
    if not self:OwnStatusOperation(op) or not message:match('^%s*{"schemaVersion"%s*:%s*1%s*,') or not message:find('"ok":true',1,true) then return false end
    if not nativePart(message) then local value=RT.JSON.Decode(message,4096);return value and self:OwnStatusValue(op,value) or false end
    if op.action=="admin.list" or op.action=="admin.show" then
        local realm=message:match('"realmId"%s*:%s*"(%d+)"')
        return realm and (not op.realmId or realm==op.realmId) and
            (op.action=="admin.list" and message:find('"snapshotId"',1,true) or op.action=="admin.show" and message:find('"guid"',1,true))
    end
    local expected=op.action=="access.playerbots" and "Playerbots.Use" or "DM.Use"
    local module=message:match('"module"%s*:%s*"([^"\\]+)"');local account=message:match('"accountId"%s*:%s*"(%d+)"');local realm=message:match('"realmId"%s*:%s*"(%d+)"')
    return module==expected and account and realm and (not RT.Access.accountId or account==RT.Access.accountId) and (not op.realmId or realm==op.realmId)
end
function D:ReleaseStatus(op,confirmed,text)
    local hold=self.statusHold
    if hold and hold.op~=op then return end
    if confirmed then
        local parts={};if hold then for _,part in ipairs(hold.parts) do parts[part]=true end end
        -- Core CommandReplyFormatting splits at240 bytes, retaining UTF-8 code points.
        local start=1
        while start<=#text do
            local last=math.min(#text,start+239)
            while last>=start and text:byte(last+1) and text:byte(last+1)>=128 and text:byte(last+1)<192 do last=last-1 end
            if last<start then last=math.min(#text,start+239) end
            parts[text:sub(start,last)]=true;start=last+1
        end
        self.hiddenStatus={text=text,parts=parts,at=GetTime(),identity=RT:Identity()}
    elseif hold then
        self.replayingStatus=true
        for frame,entry in pairs(hold.frames) do for _,part in ipairs(entry) do
                local callback=frame.GetScript and frame:GetScript("OnEvent")
                if callback then pcall(callback,frame,"CHAT_MSG_SYSTEM",part.text,unpack(part.args,1,part.count))
                elseif frame.AddMessage then pcall(frame.AddMessage,frame,part.text,1,1,0) end
        end end
        self.replayingStatus=nil;op.statusChatRejected=true
    end
    self.statusHold=nil
end
function D:StatusChunk(op,message)
    if not self:OwnStatusOperation(op) or op.statusChatRejected then return end
    local hold=self.statusHold
    if not hold and self:StatusPrefix(op,message) then hold={op=op,parts={},frames={},bytes=0};self.statusHold=hold end
    if hold and hold.op==op then
        if #hold.parts>0 and not nativePart(message) then
            local value=RT.JSON.Decode(table.concat(hold.parts)..message,self:StatusBudget(op))
            if not value or not self:OwnStatusValue(op,value) then return false end
        end
        hold.bytes=hold.bytes+#message
        if hold.bytes>self:StatusBudget(op) or #hold.parts>=self.maxChunks then self:ReleaseStatus(op,false);return end
        hold.parts[#hold.parts+1]=message;hold.lastAt=GetTime()
    end
end
function D:HideOwnStatus(message,frame,...)
    if self.replayingStatus or type(message)~="string" or #message>4096 then return false end
    local last=self.hiddenStatus
    if last and GetTime()>=last.at and GetTime()-last.at<=1 and last.identity==RT:Identity() and (last.text==message or last.parts[message]) then return true end
    if last and GetTime()-last.at>1 then self.hiddenStatus=nil end
    local op=RT.Broker.active
    if not self:OwnStatusOperation(op) or op.statusChatRejected then return false end
    local hold=self.statusHold
    if not hold and self:StatusPrefix(op,message) then hold={op=op,parts={},frames={},bytes=0};self.statusHold=hold end
    if not hold or hold.op~=op then return false end
    if #hold.parts>0 and hold.parts[#hold.parts]~=message and not nativePart(message) then
        local value=RT.JSON.Decode(table.concat(hold.parts)..message,self:StatusBudget(op))
        if not value or not self:OwnStatusValue(op,value) then return false end
    end
    if frame then
        local entry=hold.frames[frame] or {};hold.frames[frame]=entry
        if #entry<self.maxChunks then entry[#entry+1]={text=message,args={...},count=select("#",...)} end
    end
    return true
end
function D:InstallChatFilter()
    if self.chatFilterInstalled or type(ChatFrame_AddMessageEventFilter)~="function" then return end
    ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM",function(frame,_,message,...) return D:HideOwnStatus(message,frame,...) end)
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
    if #text<=self:StatusBudget(op) and self:OwnStatusValue(op,value) then self:ReleaseStatus(op,true,text) end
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
    if self:StatusChunk(op,message)==false then return end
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
                if message:sub(i+1):find("%S") then op.jsonStream=nil;self:ReleaseStatus(op,false);return end
                local body=table.concat(s.parts);op.jsonStream=nil
                if not self:Accept(op,body,false) then self:ReleaseStatus(op,false) end;return
            end
        end
        if s.depth>24 then RT.Broker:Finish("response_limit");return end
    end
end
