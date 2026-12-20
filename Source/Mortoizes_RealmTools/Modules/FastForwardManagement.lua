local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local V=RT.Validate;local J=RT.JSON
local states={open=true,all=true,reserved=true,queued=true,applying=true,relocating=true,completed=true,failed=true,cancelled=true,expired=true}
local function number(v) return type(v)=="number" and V.Integer(v,1,4294967295) end
local function text(v,n) return type(v)=="string" and #v<=(n or 512) and not v:find("[%c]") end
local function ref(a)
    if a.id~=nil then local id=V.Integer(a.id,1,4294967295);return id and " --job-id "..id or nil end
    local key=a.key;return type(key)=="string" and #key>=1 and #key<=64 and key:match("^[%w_.%-]+$") and key:sub(1,1)~="-" and " --request-id "..key or nil
end
function FF:ServerCache()
    if not self.server or self.server.identity~=RT:Identity() then self.server={identity=RT:Identity(),rows={},filters={state="all",kind="all"},back={},serial=0} end
    return self.server
end
function FF:ValidServerJob(d,detail)
    if not J.IsObject(d) or not number(d.jobId) or not text(d.requestId,64) or d.requestId=="" or not states[d.status] or d.status=="open" or d.status=="all" or not V.Integer(d.characterGuid,0,4294967295) then return false end
    if not V.Integer(d.level,60,80) or not ({normal=true,heroic=true,["pre-raid"]=true})[d.gear] or not text(d.spec,96) or not text(d.role,16) or not text(d.raid,64) then return false end
    if not number(d.accountId) or not number(d.revision) or not V.Integer(d.attemptCount,0,4294967295) or type(d.used)~="boolean" or type(d.neverExpires)~="boolean" then return false end
    if not ({[1]=true,[2]=true,[3]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[11]=true})[d.class] or not ({reservation=true,apply=true,unknown=true})[d.origin] then return false end
    for _,k in ipairs({"accountName","accountNameAtCreate","characterName","characterNameAtBind","waitReason","origin"}) do if not text(d[k],128) then return false end end
    for _,k in ipairs({"accountMissing","characterMissing","historyComplete"}) do if type(d[k])~="boolean" then return false end end
    for _,k in ipairs({"createdAt","updatedAt","stateChangedAt","boundAt","usedAt","completedAt","cancelledAt","expiresAt","historyAvailableFrom"}) do if not self:ValidTimestamp(d[k]) then return false end end
    if detail then
        if not self:ValidEnvelope(d) then return false end
        for _,k in ipairs({"canCancel","canRetry","canRestore"}) do if type(d[k])~="boolean" then return false end end
    end
    return true
end
function FF:ObserveServerJob(data,key)
    if not self:ValidServerJob(data,true) then return false end
    if key and tostring(data.jobId)~=tostring(key) and data.requestId~=key then return false end
    local c=self:ServerCache();c.supported=true;c.detail=data;c.detailAt=GetTime();c.selected=data.jobId;c.error=nil
    if self.UpdateTrackedJob then self:UpdateTrackedJob(data) end
    for i,row in ipairs(c.rows) do if row.jobId==data.jobId then c.rows[i]=data;break end end
    return true
end
local function parse(op)
    if op.state~="handler_complete" and op.state~="handler_failed" then return nil,op.state end
    local data=J.Decode(table.concat(op.lines or {},"\n"))
    if not J.IsObject(data) or type(data.ok)~="boolean" then return nil,op.state=="handler_failed" and (#(op.lines or {})>0 and table.concat(op.lines,"\n") or "handler_failed") or "r10_invalid_reply" end
    if not data.ok and not data.requestId then return nil,FF:ResponseError(data) end
    return data
end
local function notify(c,err)
    c.error=err;RT:Changed();if RT.page=="fastforward" and RT.runtime.drafts.fastforward.mode=="jobs" then RT:RequestRender("fastforward") end
end
RT:RegisterAction("ff.list",{module="fastforward",discovery=true,build=function(a)
    local command="ff list --format json --limit 1"
    if a.before then local id=V.Integer(a.before,1,4294967295);if not id then return nil,"invalid_integer" end;command=command.." --before "..id end
    for _,key in ipairs({"state","kind","class","account","character"}) do
        local value=a[key]
        if value~=nil and value~="" and value~="all" then
            if key=="state" then if not states[value] then return nil,"invalid_token" end
            elseif key=="kind" then if not ({reservation=true,apply=true,unknown=true})[value] then return nil,"invalid_token" end
            elseif key=="class" then if not RT.PreparationSpecs[value=="death-knight" and "dk" or value] then return nil,"invalid_class" end
            elseif key=="account" then if not text(value,32) or not value:match("^[%w_@%.%-]+$") or value:sub(1,1)=="-" then return nil,"invalid_name" end
            elseif not V.Name(value) and not V.Integer(value,1,4294967295) then return nil,"invalid_name" end
            command=command.." --"..key.." "..value
        end
    end
    return command,nil,a._readGuard,{internalRead=true}
end})
RT:RegisterAction("ff.server_status",{module="fastforward",discovery=true,build=function(a)
    local r=ref(a);if not r then return nil,"ff_unknown_job" end;return "ff status"..r.." --format json"
end})
RT:RegisterAction("ff.server_history",{module="fastforward",discovery=true,build=function(a)
    local r=ref(a);if not r then return nil,"ff_unknown_job" end
    if a.before and not V.Integer(a.before,1,4294967295) then return nil,"invalid_integer" end
    return "ff history"..r.." --format json --limit 1"..(a.before and " --before "..a.before or ""),nil,a._readGuard,{internalRead=true}
end})
-- One record per native reply avoids the native client's fixed chat buffer.
-- A logical UI page still contains up to20 rows. All requests are read-only.
function FF:ReadServerList(filters,before,back)
    local c=self:ServerCache()
    local args={};for k,v in pairs(filters or c.filters) do if k~="before" and k~="_readGuard" then args[k]=v end end
    if c.listPending then c.nextList={filters=args,before=before,back=back};c.serial=c.serial+1;return c.listPending end
    c.listAttempted=true;c.attemptAt=GetTime();c.serial=c.serial+1
    local batch={serial=c.serial,identity=RT:Identity(),rows={},cursor=before,requests=0,context=RT:FeedbackContext(),shown=RT.window and RT.window:IsShown() and RT.uiModule=="ff" and RT.uiPage=="jobs",deadline=GetTime()+120}
    c.listBatch=batch
    local function live()
        return self.server==c and c.listBatch==batch and c.serial==batch.serial and batch.identity==RT:Identity() and
            GetTime()<batch.deadline and (not batch.shown or RT.window:IsShown() and RT:ContextMatches(batch.context)),"cancelled"
    end
    local function request()
        if not live() then c.listPending=nil;c.listBatch=nil;return end
        batch.requests=batch.requests+1;if batch.requests>20 then c.listBatch=nil;notify(c,"ff_invalid_response");return end
        local nextArgs={before=batch.cursor,_readGuard=live};for k,v in pairs(args) do nextArgs[k]=v end
        local op,err=RT:Run("ff.list",nextArgs,function(result)
            if self.server~=c or c.listBatch~=batch or batch.identity~=RT:Identity() then return end
            c.listPending=nil
            local wanted=c.nextList;c.nextList=nil
            if wanted then c.listBatch=nil;self:ReadServerList(wanted.filters,wanted.before,wanted.back);return end
            if not live() then c.listBatch=nil;return end
            local data,e=parse(result)
            local valid=data and data.ok and V.Integer(data.total,0,4294967295) and J.IsObject(data.states) and J.IsArray(data.jobs) and #data.jobs<=1 and data.limit==1 and type(data.hasMore)=="boolean"
            local last=batch.cursor or 4294967296
            if valid then for _,row in ipairs(data.jobs) do if not self:ValidServerJob(row,false) or row.jobId>=last then valid=false;break end;last=row.jobId end end
            if valid and data.hasMore and (#data.jobs~=1 or data.nextBefore~=last) then valid=false end
            if valid then for state,count in pairs(data.states) do if not states[state] or state=="open" or state=="all" or not V.Integer(count,0,4294967295) then valid=false;break end end end
            if not valid then c.listBatch=nil;notify(c,e or "ff_invalid_response");return end
            for _,row in ipairs(data.jobs) do batch.rows[#batch.rows+1]=row end
            if data.hasMore and #batch.rows<20 then batch.cursor=data.nextBefore;request();return end
            c.listBatch=nil;c.supported=true;c.rows=batch.rows;c.total=data.total;c.states=data.states;c.hasMore=data.hasMore;c.nextBefore=data.nextBefore~=J.null and data.nextBefore or nil
            c.before=before;c.filters=args;c.back=back or {};c.loadedAt=GetTime();RT:Record({action="ff.list"},"handler_complete");notify(c)
        end)
        c.listPending=op;if not op then c.listBatch=nil;notify(c,err) end;return op,err
    end
    return request()
end
function FF:EnsureServerList()
    local c=self:ServerCache();local epoch=RT.runtime.viewEpoch or 0
    if c.ensuredEpoch==epoch then return end;c.ensuredEpoch=epoch
    if not c.listAttempted or not c.listPending and GetTime()-(c.attemptAt or 0)>30 then return self:ReadServerList(c.filters) end
end
function FF:ReadServerStatus(id,callback)
    local c=self:ServerCache();if c.selected~=id then c.history=nil end;c.selected=id;c.detailAt=nil
    local identity=RT:Identity();local op,err=RT:Run("ff.server_status",{id=id},function(result)
        if identity~=RT:Identity() or self.server~=c or c.selected~=id then if callback then callback(false,result) end;return end
        local data,e=parse(result)
        if not data or data.jobId~=id or not self:ObserveServerJob(data,tostring(id)) then c.detailAt=nil;result.businessError=e or "ff_invalid_response";notify(c,result.businessError);if callback then callback(false,result) end;return end
        result.businessState=data.status;notify(c);if callback then callback(true,result) end
    end)
    if not op then notify(c,err) end;return op,err
end
function FF:ReadServerHistory(id,before,back)
    local c=self:ServerCache();c.historySerial=(c.historySerial or 0)+1
    local batch={serial=c.historySerial,identity=RT:Identity(),rows={},cursor=before,requests=0,deadline=GetTime()+120,context=RT:FeedbackContext(),shown=RT.window and RT.window:IsShown() and RT.uiModule=="ff" and RT.uiPage=="jobs"}
    c.historyBatch=batch
    local function live()
        return self.server==c and c.historyBatch==batch and c.historySerial==batch.serial and batch.identity==RT:Identity() and c.selected==id and GetTime()<batch.deadline and
            (not batch.shown or RT.window:IsShown() and RT:ContextMatches(batch.context)),"cancelled"
    end
    local function request()
        if not live() then return end
        batch.requests=batch.requests+1;if batch.requests>20 then c.historyBatch=nil;notify(c,"ff_invalid_response");return end
        local op,err=RT:Run("ff.server_history",{id=id,before=batch.cursor,_readGuard=live},function(result)
            if not live() then return end
            local data,e=parse(result);local valid=data and data.ok and data.jobId==id and J.IsArray(data.events) and #data.events<=1 and type(data.historyComplete)=="boolean" and self:ValidTimestamp(data.historyAvailableFrom) and type(data.hasMore)=="boolean"
            local last=batch.cursor or 4294967296
            if valid then for _,event in ipairs(data.events) do
                if not J.IsObject(event) or not number(event.eventId) or event.eventId>=last or not number(event.revision) or not V.Integer(event.attempt,0,4294967295) or not self:ValidTimestamp(event.at) then valid=false;break end
                for _,k in ipairs({"event","from","to","actor","source","reason"}) do if not text(event[k]) then valid=false end end
                last=event.eventId
            end end
            if valid and data.hasMore and (#data.events~=1 or data.nextBefore~=last) then valid=false end
            if not valid then c.historyBatch=nil;notify(c,e or "ff_invalid_response");return end
            for _,row in ipairs(data.events) do batch.rows[#batch.rows+1]=row end
            if data.hasMore and #batch.rows<20 then batch.cursor=data.nextBefore;request();return end
            c.historyBatch=nil;data.events=batch.rows;c.history=data;c.historyBefore=before;c.historyBack=back or {};RT:Record({action="ff.server_history"},"handler_complete");notify(c)
        end)
        if not op then c.historyBatch=nil;notify(c,err) end;return op,err
    end
    return request()
end
for _,kind in ipairs({"cancel","retry","restore"}) do
    local action=kind
    RT:RegisterAction("ff.server_"..action,{module="fastforward",mutates=true,build=function(a)
        local c=FF:ServerCache();local job=c.detail;local permission="can"..action:sub(1,1):upper()..action:sub(2)
        local function guard()
            if FF:ServerCache()~=c or c.detail~=job or not job or job.jobId~=a.id or job.revision~=a.revision or not job[permission] or not c.detailAt or GetTime()-c.detailAt<0 or GetTime()-c.detailAt>30 or c.mutation then return false,"r9_refresh_status" end
            return true
        end
        local ok,err=guard();if not ok then return nil,err end
        local reason=a.reason or action
        if not text(reason,96) then return nil,"invalid_query" end
        FF.operationSerial=(FF.operationSerial or 0)+1
        local operation=string.format("rtop-%x-%x-%04x",time(),FF.operationSerial,math.random(0,65535))
        local command="ff "..action.." --job-id "..job.jobId.." --operation-id "..operation..' --reason "'..reason:gsub('\\','\\\\'):gsub('"','\\"')..'" --format json'
        return command,nil,guard,{beforeSend=function() c.mutation=operation;c.detailAt=nil;return true end,complete=function(result)
            c.mutation=nil;if FF.server~=c or c.identity~=RT:Identity() then return end
            local data,e=parse(result)
            if data and data.jobId==job.jobId and data.requestId==job.requestId and (not data.operationId or data.operationId=="" or data.operationId==operation) and FF:ObserveServerJob(data,tostring(job.jobId)) then result.businessState=data.status
            else result.businessError=e or "ff_uncertain";c.error=result.businessError;c.detailAt=nil end
            notify(c,c.error)
        end}
    end})
end
function FF:ManageServer(action,reason)
    local c=self:ServerCache();local d=c.detail
    if c.actionIntent then return c.actionPending end
    if not d then RT:ShowError("r9_refresh_status");return end
    if not ({cancel=true,retry=true,restore=true})[action] then RT:ShowError("unreviewed");return end
    local intent={context=RT:FeedbackContext(),id=d.jobId,request=d.requestId,guid=d.characterGuid,revision=RT.runtime.inputRevision,action=action};c.actionIntent=intent
    local function valid()
        return c.actionIntent==intent and FF.server==c and RT:ContextMatches(intent.context) and (not RT.window or RT.window:IsShown()) and c.selected==intent.id and RT.runtime.inputRevision==intent.revision
    end
    local function send()
        local job=c.detail
        if not valid() or not job or job.jobId~=intent.id or job.requestId~=intent.request or job.characterGuid~=intent.guid then c.actionIntent=nil;c.actionPending=nil;RT:ShowError("r10_job_changed",intent.context);return end
        local flag="can"..action:sub(1,1):upper()..action:sub(2)
        if not job[flag] then c.actionIntent=nil;c.actionPending=nil;RT:ShowError(RT:Text("r10_not_applicable").." "..RT:Text("ff_"..job.status),intent.context);notify(c);return end
        local op,err=RT:Run("ff.server_"..action,{id=job.jobId,revision=job.revision,reason=reason},function(result)
            c.actionIntent=nil;c.actionPending=nil;RT:OperationFeedback(result,"fastforward",false)
            if result.businessError and (result.state=="timeout" or result.state=="send_failed" or result.state=="response_limit") and FF.server==c and c.identity==RT:Identity() and c.selected==job.jobId then FF:ReadServerStatus(job.jobId) end
        end)
        if not op then c.actionIntent=nil;RT:ShowError(err,intent.context) elseif op.state=="sent" or op.state=="pending" then c.actionPending=op end
        return op,err
    end
    if c.detailAt and GetTime()-c.detailAt>=0 and GetTime()-c.detailAt<=30 then return send() end
    local op,err=self:ReadServerStatus(d.jobId,function(ok,result)
        c.actionPending=nil
        if ok then send() else c.actionIntent=nil;RT:ShowError(result.businessError or result.state,intent.context) end
    end)
    if not op then c.actionIntent=nil;RT:ShowError(err,intent.context) else c.actionPending=op end
    return op,err
end
function FF:StopManagement()
    local c=self.server;if not c then return end;c.actionIntent=nil
    c.serial=c.serial+1;c.historySerial=(c.historySerial or 0)+1;c.listBatch=nil;c.historyBatch=nil;c.nextList=nil
    local list=c.listPending;c.listPending=nil;if list then RT.Broker:CancelQueued(list) end
    local op=c.actionPending;c.actionPending=nil;if op then RT.Broker:CancelQueued(op) end
end
