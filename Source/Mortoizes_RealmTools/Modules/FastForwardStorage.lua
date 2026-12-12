local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local V=RT.Validate
function FF:Host()
    return type(GetCVar)=="function" and tostring(GetCVar("realmList") or ""):lower() or ""
end
function FF:IsVisible(entry)
    if entry.realm~=nil or entry.host~=nil then return entry.realm==GetRealmName() and entry.host==self:Host() end
    return entry.owner==RT:Identity()
end
local function valid(id,entry)
    local shape=type(id)=="string" and #id>0 and #id<=64 and id:match("^[%w_%-]+$") and not id:match("^%d+$")
        and type(entry)=="table" and entry.key==id and entry.abi==1 and type(entry.owner)=="string"
        and type(entry.state)=="string" and type(entry.expected)=="table" and V.Integer(entry.guid,0,4294967295)
    if not shape then return false end
    if entry.neverExpires~=nil and type(entry.neverExpires)~="boolean" then return false end
    local e=entry.expected
    if not V.Integer(e.level,60,80) or type(e.spec)~="string" or #e.spec>96 or not e.spec:match("^[%w%-]+%.[%w%-]+$") or not ({normal=true,heroic=true,["pre-raid"]=true})[e.gear] or not ({tank=true,heal=true,dd=true})[e.role] then return false end
    if not ({uncertain=true,queued=true,reserved=true,applying=true,relocating=true,completed=true,failed=true,cancelled=true,expired=true,rejected=true})[entry.state] then return false end
    for _,field in ipairs({"realm","host"}) do if entry[field]~=nil and (type(entry[field])~="string" or #entry[field]>255) then return false end end
    for _,field in ipairs({"created","at","createdAt","expiresAt","serverTime","observed"}) do if entry[field]~=nil and (type(entry[field])~="number" or not V.Integer(entry[field],0,9007199254740991)) then return false end end
    return true
end
function FF:LoadStorage()
    local source=MortoizesRealmToolsAccountDB
    self.storageReadOnly=type(source)=="table" and type(source.schema)=="number" and source.schema>1
    if RT.readOnly or self.storageReadOnly then
        RT.accountDB=type(source)=="table" and source or {schema=1,ffJobs={}}
        return
    end
    if type(source)~="table" then source={schema=1,ffJobs={}} end
    if source.schema~=nil and source.schema~=1 or source.ffJobs~=nil and type(source.ffJobs)~="table" then self.storageError="ff_storage_error";RT.accountDB=source;return end
    local jobs=source.ffJobs or {};local legacy=rawget(RT.db,"ffJobs");local count=0
    for id,entry in pairs(jobs) do if not valid(id,entry) then self.storageError="ff_storage_error";RT.accountDB=source;return end;count=count+1 end
    if legacy~=nil then
        if type(legacy)~="table" then self.storageError="ff_storage_error";RT.accountDB=source;return end
        for id,entry in pairs(legacy) do
            if not valid(id,entry) then self.storageError="ff_storage_error";RT.accountDB=source;return end
            local current=jobs[id]
            if current then
                if current.owner~=entry.owner or current.mode~=entry.mode or current.guid~=0 and entry.guid~=0 and current.guid~=entry.guid then self.storageError="ff_storage_error";RT.accountDB=source;return end
                for _,field in ipairs({"level","gear","raid","role","spec"}) do if current.expected[field]~=entry.expected[field] then self.storageError="ff_storage_error";RT.accountDB=source;return end end
            else count=count+1 end
        end
    end
    if count>32 then self.storageError="ff_jobs_full";RT.accountDB=source;return end
    if legacy then for id,entry in pairs(legacy) do
        if not jobs[id] then
            jobs[id]=entry
            if entry.owner==RT:Identity() then entry.realm=GetRealmName();entry.host=self:Host() end
        end
    end end
    source.schema=1;source.ffJobs=jobs
    source.ffSerial=math.max(V.Integer(source.ffSerial,0,2147483646) or 0,V.Integer(RT.db.ffSerial,0,2147483646) or 0)
    RT.db.ffJobs=nil;RT.db.ffSerial=nil
    MortoizesRealmToolsAccountDB=source;RT.accountDB=source
end
function FF:Journal()
    if not RT.accountDB then self:LoadStorage() end
    if self.storageReadOnly then return nil,"readonly" end
    if self.storageError then return nil,self.storageError end
    local source=RT.accountDB
    if type(source.ffJobs)~="table" then return nil,"ff_storage_error" end
    local count=0
    for id,entry in pairs(source.ffJobs) do
        count=count+1
        if count>32 or not valid(id,entry) then return nil,"ff_storage_error" end
    end
    return source.ffJobs,count
end
