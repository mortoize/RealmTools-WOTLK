local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local V=RT.Validate;local J=RT.JSON
local terminal={completed=true,failed=true,cancelled=true,expired=true,rejected=true}
local states={preview=true,queued=true,reserved=true,applying=true,completed=true,failed=true,cancelled=true,expired=true}
FF.classes={{"warrior","Warrior"},{"paladin","Paladin"},{"hunter","Hunter"},{"rogue","Rogue"},{"priest","Priest"},{"death-knight","Death Knight"},{"shaman","Shaman"},{"mage","Mage"},{"warlock","Warlock"},{"druid","Druid"}}
local function key(value)
    return type(value)=="string" and #value>0 and #value<=64 and value:match("^[%w_%-]+$") and not value:match("^%d+$") and value
end
local function hash(value)
    return type(value)=="string" and (value=="0" or value:match("^[1-9]%d*$")) and #value<=20 and (#value<20 or value<="18446744073709551615")
end
local function expected(a,class)
    return {level=tonumber(a.level),gear=a.gear,role=a.role,spec=class.."."..a.spec,raid=a.gear=="pre-raid" and (tonumber(a.level)==80 and "icc" or tonumber(a.level)==70 and "karazhan" or "molten-core") or ""}
end
local function matches(data,wanted)
    for _,field in ipairs({"level","gear","role","spec","raid"}) do if data[field]~=wanted[field] then return false end end
    return true
end
local function read(op)
    if op.state~="handler_complete" then return nil,op.state end
    local data,err=J.Decode(table.concat(op.lines,"\n"))
    if not J.IsObject(data) or type(data.ok)~="boolean" or type(data.status)~="string" then return nil,err or "ff_invalid_response" end
    return data
end
local function jobShape(data)
    if not states[data.status] or data.ok~=(data.status~="failed") or type(data.jobId)~="number" or type(data.characterGuid)~="number" or not V.Integer(data.jobId,0,4294967295) or not V.Integer(data.characterGuid,0,4294967295) or not hash(data.planHash) then return false end
    if not J.IsArray(data.items) or #data.items>19 or not J.IsArray(data.talents) or #data.talents>71 or not J.IsArray(data.enhancements) or #data.enhancements>128 or not J.IsObject(data.stats) or type(data.statReady)~="boolean" then return false end
    local slots,talents,points={},{},0
    for _,item in ipairs(data.items) do
        if not J.IsObject(item) or type(item.item)~="number" or not V.Integer(item.item,1,4294967295) or type(item.slot)~="number" or not V.Integer(item.slot,0,18) or slots[item.slot] then return false end
        slots[item.slot]=true
    end
    for _,talent in ipairs(data.talents) do
        if not J.IsObject(talent) or type(talent.talent)~="number" or not V.Integer(talent.talent,1,4294967295) or type(talent.rank)~="number" or not V.Integer(talent.rank,1,5) or talents[talent.talent] then return false end
        talents[talent.talent]=true;points=points+talent.rank;if points>71 then return false end
    end
    for _,e in ipairs(data.enhancements) do if not J.IsObject(e) or not V.Integer(e.slot,0,18) or not V.Integer(e.enchantmentSlot,0,15) or not V.Integer(e.enchantment,0,4294967295) or not V.Integer(e.gem,0,4294967295) then return false end end
    return true
end
function FF:Journal()
    if RT.db.ffJobs==nil then if RT.readOnly then return {},0 end;RT.db.ffJobs={} end
    if type(RT.db.ffJobs)~="table" then return nil,"ff_storage_error" end
    local count=0
    for id,entry in pairs(RT.db.ffJobs) do
        count=count+1
        if count>32 or not key(id) or type(entry)~="table" or entry.key~=id or entry.abi~=1 or type(entry.owner)~="string" or type(entry.state)~="string" or type(entry.expected)~="table" or not V.Integer(entry.guid,0,4294967295) then return nil,"ff_storage_error" end
    end
    return RT.db.ffJobs,count
end
function FF:NewKey()
    if RT.readOnly then return nil,"readonly" end
    local jobs,count=self:Journal();if not jobs then return nil,count end
    if count>=32 then return nil,"ff_jobs_full" end
    RT.db.ffSerial=(V.Integer(RT.db.ffSerial,0,2147483646) or 0)+1
    local id=string.format("rt-%x-%x-%04x",time(),RT.db.ffSerial,math.random(0,65535))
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
    local id=RT.runtime.ffSelectedKey
    local jobs=self:Journal();local record=jobs and id and jobs[id]
    local preview=RT.runtime.ffPreview
    local text=RT.runtime.ffMessage or RT:Text("ff_tracking_note")
    if preview then text=text.."\n"..RT:Text("preview")..": "..preview.name.." · "..preview.expected.spec.." · "..preview.hash.." · statReady="..tostring(preview.data.statReady) end
    if record then text=text.."\n"..id.." · "..RT:Text("ff_"..record.state).." · job="..tostring(record.jobId or "?")..(record.planChanged and " · "..RT:Text("ff_plan_changed") or "") end
    return text
end
local basePreview=RT.actions["ff.preview"].build
RT.actions["ff.preview"].build=function(a)
    local command,target,guard=basePreview(a);if not command then return nil,target end
    local wanted=expected(a,RT.runtime.ffSpecs.class);local name=target.name;local identity=RT:Identity()
    RT.runtime.ffPreviewSerial=(RT.runtime.ffPreviewSerial or 0)+1;local serial=RT.runtime.ffPreviewSerial;RT.runtime.ffPreview=nil
    return command,target,guard,{complete=function(op)
        if serial~=RT.runtime.ffPreviewSerial or identity~=RT:Identity() then return end
        RT.runtime.ffPreview=nil
        local data=read(op)
        if data and data.ok and data.status=="preview" and data.jobId==0 and jobShape(data) and data.planHash~="0" and data.characterGuid>0 and #data.items>0 and #data.talents>0 and matches(data,wanted) then
            RT.runtime.ffPreview={name=name,expected=wanted,guid=data.characterGuid,hash=data.planHash,at=GetTime(),identity=identity,data=data}
            FF:Notify(RT:Text("ff_preview_ready"))
        else FF:Notify(data and (data.message or data.error or RT:Text("ff_invalid_response")) or RT:Text("ff_invalid_response")) end
    end}
end
local function ownRecord(id)
    local jobs,err=FF:Journal();if not jobs then return nil,err end
    local entry=jobs[id]
    if not entry or entry.owner~=RT:Identity() then return nil,"ff_unknown_job" end
    return entry
end
local function consume(entry,data)
    if not jobShape(data) or not key(data.requestId) or data.requestId~=entry.key or data.jobId<1 or data.status=="preview" or not matches(data,entry.expected) then return false end
    if entry.jobId and entry.jobId~=data.jobId then return false end
    if entry.guid~=0 and data.characterGuid~=entry.guid then return false end
    if entry.mode=="apply" and data.characterGuid==0 then return false end
    local previous=entry.state
    entry.jobId=data.jobId;entry.guid=data.characterGuid;entry.state=data.status;entry.at=time()
    if data.status=="completed" and previous~="completed" and RT.modules.playerbots.InvalidateObservations then RT.modules.playerbots:InvalidateObservations() end
    entry.planHash=data.planHash;entry.planChanged=entry.mode=="apply" and data.planHash~="0" and entry.previewHash~=data.planHash or nil
    entry.errorCode=type(data.errorCode)=="string" and data.errorCode:match("^[A-Z_]*$") and data.errorCode or nil
    return true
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
    local function previewGuard()
        local ok,reason=specGuard();if not ok then return false,reason end
        if mode=="apply" and (not preview or RT.runtime.ffPreview~=preview or preview.name~=name or preview.identity~=RT:Identity() or GetTime()-preview.at>30 or preview.claimed or not matches(preview.expected,wanted)) then return false,"ff_preview_required" end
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
            for _,old in pairs(jobs) do
                if old.owner==RT:Identity() and not terminal[old.state] and mode=="apply" and old.guid==preview.guid then return false,"ff_target_busy" end
            end
            entry={abi=1,key=id,owner=RT:Identity(),mode=mode,state="uncertain",guid=preview and preview.guid or 0,expected=wanted,previewHash=preview and preview.hash or nil,created=time()}
            jobs[id]=entry;RT.runtime.ffSelectedKey=id
            if preview then preview.claimed=id end
            FF:Notify(RT:Text("sent"));return true
        end,
        complete=function(op)
            if not entry then return end
            local data=read(op)
            if data and data.requestId==id and consume(entry,data) then
                FF:Notify(RT:Text(entry.planChanged and "ff_plan_changed" or "ff_"..entry.state))
            elseif data and data.ok==false and not data.requestId then
                entry.state="rejected";FF:Notify(data.message or RT:Text("handler_failed"))
            else entry.state="uncertain";FF:Notify(RT:Text("ff_uncertain")) end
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
        if entry and entry.owner~=identity then entry=nil end
        if not entry and jobs then for _,row in pairs(jobs) do if row.owner==identity and tostring(row.jobId)==lookup then entry=row;break end end end
        if entry then
            if not RT.readOnly and data and consume(entry,data) then RT.runtime.ffSelectedKey=entry.key;FF:Notify(RT:Text(entry.planChanged and "ff_plan_changed" or "ff_"..entry.state))
            else if not RT.readOnly then entry.state="uncertain" end;FF:Notify(RT:Text("ff_uncertain")) end
        elseif data and jobShape(data) and key(data.requestId) and (data.requestId==lookup or tostring(data.jobId)==lookup) then
            -- An untracked lookup is inspect-only. It is not silently adopted or made cancellable.
            FF:Notify(RT:Text("ff_"..data.status).." · "..data.requestId)
        else FF:Notify(data and (data.message or RT:Text("ff_invalid_response")) or RT:Text("ff_invalid_response")) end
    end}
end
RT:RegisterAction("ff.cancel",{module="fastforward",mutates=true,build=function(a)
    local entry,err=ownRecord(a.key);if not entry then return nil,err end
    local function guard()
        if (entry.state~="queued" and entry.state~="reserved") or not entry.at or time()-entry.at<0 or time()-entry.at>30 or entry.owner~=RT:Identity() then return false,"ff_status_required" end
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
    RT.db.ffJobs[id]=nil;if RT.runtime.ffSelectedKey==id then RT.runtime.ffSelectedKey=nil end
    self:Notify(RT:Text("ff_forgotten"));return true
end
