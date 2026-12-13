local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local V=RT.Validate;local J=RT.JSON
local terminal={completed=true,failed=true,cancelled=true,expired=true,rejected=true}
FF.classes={{"warrior","Warrior"},{"paladin","Paladin"},{"hunter","Hunter"},{"rogue","Rogue"},{"priest","Priest"},{"death-knight","Death Knight"},{"shaman","Shaman"},{"mage","Mage"},{"warlock","Warlock"},{"druid","Druid"}}
local function key(value)
    return type(value)=="string" and #value>0 and #value<=64 and value:match("^[%w_%-]+$") and not value:match("^%d+$") and value
end
local function hash(value)
    return type(value)=="string" and (value=="0" or value:match("^[1-9]%d*$")) and #value<=20 and (#value<20 or value<="18446744073709551615")
end
local function expected(a,class)
    local role=a.role;for _,entry in ipairs(FF:Catalog(class)) do if entry.spec==a.spec then role=entry.role end end
    return {level=tonumber(a.level),gear=a.gear,role=role,spec=class.."."..a.spec,raid=a.gear=="pre-raid" and (tonumber(a.level)==80 and "icc" or tonumber(a.level)==70 and "karazhan" or "molten-core") or ""}
end
local function matches(data,wanted)
    for _,field in ipairs({"level","gear","role","spec","raid"}) do if data[field]~=wanted[field] then return false end end
    return true
end
local function read(op)
    local data,err=FF:ReadReply(op)
    if not data and op.state=="handler_failed" then op.businessError=table.concat(op.lines or {},"\n");if op.businessError=="" then op.businessError=RT:Text("handler_failed") end
    elseif not data and op.state=="handler_complete" then op.businessError=RT:Text("r10_invalid_reply") end
    return data,err
end
local function jobShape(data) return FF:ValidEnvelope(data) and hash(data.planHash) and FF:ValidPlan(data,true) end
function FF:NewKey()
    if RT.readOnly then return nil,"readonly" end
    local jobs,count=self:Journal();if not jobs then return nil,count end
    if count>=32 then return nil,"ff_jobs_full" end
    RT.accountDB.ffSerial=(V.Integer(RT.accountDB.ffSerial,0,2147483646) or 0)+1
    local id=string.format("rt-%x-%x-%04x",time(),RT.accountDB.ffSerial,math.random(0,65535))
    if jobs[id] then return nil,"ff_key_collision" end
    return id
end
function FF:Notify(message)
    RT.runtime.ffMessage=message
    if RT.window and RT.window:IsShown() and RT.page=="fastforward" and RT.window.ffJobSummary then
        RT.window.ffJobSummary.text:SetText(self:Summary())
    end
    RT:Changed()
end
function FF:Summary()
    local jobs=self:Journal();local record=jobs and RT.runtime.ffSelectedKey and jobs[RT.runtime.ffSelectedKey]
    local text=type(RT.runtime.ffMessage)=="string" and RT.runtime.ffMessage~="" and RT.runtime.ffMessage or RT:Text("ff_tracking_note")
    if record then
        text=RT:Text("ff_"..record.state).." · Level "..record.expected.level.." · "..self:SpecLabel(record.expected.spec).." · "..record.expected.gear
        if record.state=="reserved" then
            if record.neverExpires then text=text.."\n"..RT:Text("r9_permanent")
            elseif record.expiresAt and record.expiresAt>0 and record.serverTime and record.observed then
                local remaining=math.max(0,record.expiresAt-record.serverTime-math.max(0,time()-record.observed))
                text=text.."\n"..RT:Text("r8_expires")..": "..string.format("%d:%02d",math.floor(remaining/60),remaining%60)
            else text=text.."\n"..RT:Text("r8_expiry_unknown") end
        end
        if record.planChanged then text=text.."\n"..RT:Text("ff_plan_changed") end
        if record.state=="failed" or record.state=="rejected" then text=text.."\n"..(RT.runtime.ffMessage or RT:Text("handler_failed")) end
    end
    return text
end
local basePreview=RT.actions["ff.preview"].build
RT.actions["ff.preview"].build=function(a)
    local command,target,guard=basePreview(a);if not command then return nil,target end
    local wanted=expected(a,FF:ClassForName(target.name) or a.class);local name=target.name;local identity=RT:Identity()
    RT.runtime.ffPreviewSerial=(RT.runtime.ffPreviewSerial or 0)+1;local serial=RT.runtime.ffPreviewSerial;RT.runtime.ffPreview=nil
    return command,target,guard,{complete=function(op)
        if serial~=RT.runtime.ffPreviewSerial or identity~=RT:Identity() then return end
        RT.runtime.ffPreview=nil
        local data=read(op)
        if data and data.ok and data.status=="preview" and data.jobId==0 and jobShape(data) and data.planHash~="0" and data.characterGuid>0 and #data.items>0 and #data.talents>0 and matches(data,wanted) then
            RT.runtime.ffPreview={name=name,expected=wanted,guid=data.characterGuid,hash=data.planHash,at=GetTime(),identity=identity,data=data}
            FF:Notify(RT:Text("ff_preview_ready"))
        else FF:Notify(FF:ResponseError(data)) end
    end}
end
local function ownRecord(id)
    local jobs,err=FF:Journal();if not jobs then return nil,err end
    local entry=jobs[id]
    if not entry or not FF:IsVisible(entry) then return nil,"ff_unknown_job" end
    return entry
end
local function consume(entry,data)
    if not FF:ValidEnvelope(data) or not key(data.requestId) or data.requestId~=entry.key or data.jobId<1 or data.status=="preview" or not matches(data,entry.expected) then return false end
    if entry.jobId and entry.jobId~=data.jobId then return false end
    if entry.guid~=0 and data.characterGuid~=entry.guid then return false end
    if entry.mode=="apply" and data.characterGuid==0 then return false end
    local previous=entry.state
    entry.jobId=data.jobId;entry.guid=data.characterGuid;entry.state=data.status;entry.at=time()
    if data.status=="completed" and previous~="completed" and RT.modules.playerbots.InvalidateObservations then RT.modules.playerbots:InvalidateObservations() end
    entry.planHash=hash(data.planHash) and data.planHash or nil;entry.planChanged=entry.mode=="apply" and data.planHash~="0" and entry.previewHash~=nil and entry.previewHash~=data.planHash or nil
    entry.createdAt=type(data.createdAt)=="number" and data.createdAt or nil
    entry.expiresAt=type(data.expiresAt)=="number" and data.expiresAt or nil
    entry.serverTime=type(data.serverTime)=="number" and data.serverTime or nil;entry.observed=time()
    entry.neverExpires=data.neverExpires==true or nil
    entry.detailsValid=FF:ValidPlan(data,false)
    entry.errorCode=type(data.errorCode)=="string" and data.errorCode:match("^[A-Z_]*$") and data.errorCode or nil
    return true
end
function FF:UpdateTrackedJob(data)
    local jobs=self:Journal();local entry=jobs and jobs[data.requestId]
    if not RT.readOnly and entry and self:IsVisible(entry) then return consume(entry,data) end
    return false
end
local function mutation(mode,a)
    local query,name
    if mode=="apply" then name=V.Name(a.name);query=name
    else
        name=type(a.account)=="string" and #a.account>=1 and #a.account<=32 and a.account:match("^[%w_@%.%-]+$") and a.account:sub(1,1)~="-" and a.account
        for _,c in ipairs(FF.classes) do if c[1]==a.class then query=a.class end end
    end
    if not name or not query then return nil,"invalid_name" end
    local suffix,class,specGuard=FF:Profile(a,query);if not suffix then return nil,class end
    if mode=="reserve" and class~=a.class then return nil,"invalid_class" end
    local wanted=expected(a,class);local preview=mode=="apply" and RT.runtime.ffPreview
    if preview and (preview.name~=name or preview.identity~=RT:Identity() or GetTime()-preview.at>30 or preview.claimed or not matches(preview.expected,wanted)) then preview=nil end
    local targetGUID=preview and preview.guid or mode=="apply" and name:lower()==(UnitName("player") or ""):lower() and V.PlayerGUIDLow(UnitGUID("player")) or 0
    local payloadKey=RT:Identity()..":"..mode..":"..name:lower()..suffix
    local generation=FF.flowGeneration or 0
    FF.activePayloads=FF.activePayloads or {}
    local function previewGuard()
        local ok,reason=specGuard();if not ok then return false,reason end
        if mode=="apply" and a.requirePreview and (not preview or RT.runtime.ffPreview~=preview or GetTime()-preview.at>30 or preview.claimed) then return false,"ff_preview_required" end
        return true
    end
    local valid,reason=previewGuard();if not valid then return nil,reason end
    local id,err=FF:NewKey();if not id then return nil,err end
    local entry
    local target=mode=="apply" and {mode="named",name=name} or {mode="account",name=name.." / "..class}
    return "ff "..mode.." "..name..(mode=="reserve" and " --class "..class or "")..suffix.." --request-id "..id.." --format json",target,previewGuard,{
        reviewText=FF:PlanReview(mode,name,wanted,preview),
        beforeSend=function()
            local jobs,count=FF:Journal();if not jobs then return false,count end
            if count>=32 then return false,"ff_jobs_full" end
            local previous=jobs[FF.activePayloads[payloadKey] or ""]
            if previous and not terminal[previous.state] then return false,"ff_target_busy" end
            for _,old in pairs(jobs) do
                if FF:IsVisible(old) and not terminal[old.state] and mode=="apply" and targetGUID>0 and old.guid==targetGUID then return false,"ff_target_busy" end
            end
            entry={abi=1,key=id,owner=RT:Identity(),mode=mode,state="uncertain",guid=targetGUID,expected=wanted,previewHash=preview and preview.hash or nil,created=time(),realm=GetRealmName(),host=FF:Host()}
            jobs[id]=entry;FF.activePayloads[payloadKey]=id;RT.runtime.ffSelectedKey=id
            if preview then preview.claimed=id end
            FF:Notify(RT:Text("sent"));return true
        end,
        complete=function(op)
            if not entry then return end
            local data=read(op)
            if data and data.requestId==id and consume(entry,data) then
                op.businessState=entry.state
                if data.status=="failed" then op.businessError=FF:ResponseError(data,"handler_failed") end
                FF:Notify(op.businessError or RT:Text(entry.planChanged and "ff_plan_changed" or "ff_"..entry.state))
                if FF.Watch and not a.requirePreview and generation==(FF.flowGeneration or 0) then FF:Watch(id) end
            elseif data and data.ok==false and (not data.requestId or data.requestId=="") then
                entry.state="rejected";op.businessError=FF:ResponseError(data,"handler_failed");FF:Notify(op.businessError)
            else entry.state="uncertain";if data then op.businessError=RT:Text("r10_wrong_reply") end;FF:Notify(op.businessError or RT:Text("ff_uncertain")) end
        end
    }
end
RT:RegisterAction("ff.apply",{module="fastforward",mutates=true,build=function(a) return mutation("apply",a) end})
RT:RegisterAction("ff.reserve",{module="fastforward",mutates=true,build=function(a) return mutation("reserve",a) end})
local baseStatus=RT.actions["ff.status"].build
RT.actions["ff.status"].build=function(a)
    local command,err=baseStatus(a);if not command then return nil,err end
    local lookup=a.key;local identity=RT:Identity()
    return command,nil,nil,{complete=function(op)
        if identity~=RT:Identity() then return end
        local data=read(op);local jobs=FF:Journal();local entry=jobs and jobs[lookup]
        if data and FF.ObserveServerJob then FF:ObserveServerJob(data,lookup) end
        if entry and not FF:IsVisible(entry) then entry=nil end
        if not entry and jobs then for _,row in pairs(jobs) do if FF:IsVisible(row) and tostring(row.jobId)==lookup then entry=row;break end end end
        if entry then
            if not RT.readOnly and data and consume(entry,data) then RT.runtime.ffSelectedKey=entry.key;FF:Notify(RT:Text(entry.planChanged and "ff_plan_changed" or "ff_"..entry.state))
            else if not RT.readOnly and not terminal[entry.state] then entry.state="uncertain" end;FF:Notify(RT:Text("ff_uncertain")) end
        elseif data and jobShape(data) and key(data.requestId) and (data.requestId==lookup or tostring(data.jobId)==lookup) then
            -- An untracked lookup is inspect-only. It is not silently adopted or made cancellable.
            FF:Notify(RT:Text("ff_"..data.status).." · "..data.requestId)
        else FF:Notify(data and (data.message or RT:Text("ff_invalid_response")) or RT:Text("ff_invalid_response")) end
    end}
end
RT:RegisterAction("ff.cancel",{module="fastforward",mutates=true,build=function(a)
    local entry,err=ownRecord(a.key);if not entry then return nil,err end
    local function guard()
        if (entry.state~="queued" and entry.state~="reserved") or not entry.at or time()-entry.at<0 or time()-entry.at>30 or not FF:IsVisible(entry) then return false,"ff_status_required" end
        return true
    end
    local ok,reason=guard();if not ok then return nil,reason end
    return "ff cancel "..entry.key.." --format json",nil,guard,{
        beforeSend=function() entry.state="uncertain";return true end,
        complete=function(op)
            local data=read(op)
            if data and data.jobId==entry.jobId and data.ok and data.status=="cancelled" then entry.state="cancelled";entry.at=time();FF:Notify(RT:Text("ff_cancelled"))
            else entry.state="uncertain";FF:Notify(RT:Text("ff_uncertain")) end
        end
    }
end})
function FF:Forget(id)
    if RT.readOnly then return nil,"readonly" end
    local entry,err=ownRecord(id);if not entry then return nil,err end
    RT.accountDB.ffJobs[id]=nil;if RT.runtime.ffSelectedKey==id then RT.runtime.ffSelectedKey=nil end
    self:Notify(RT:Text("ff_forgotten"));return true
end
