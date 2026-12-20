local _, ns=...
local RT=ns.RT

function RT:FeedbackDetail()
    local d=self.runtime.drafts[self.page] or {}
    if self.page=="native" then local id=self.runtime.nativeSelected;local draft=self.runtime.nativeDrafts and self.runtime.nativeDrafts[id];return tostring(id)..":"..tostring(draft and draft.form) end
    if self.page=="skills" or self.page=="level" or self.page=="money" then return d.panel end
    if self.page=="dungeonmaster" and self.uiPage=="gm" then return d.gmTask end
    if self.page=="fastforward" and d.mode=="jobs" then return d.serverDetail and tostring(self.modules.fastforward:ServerCache().selected) or "list" end
end
function RT:FeedbackContext()
    return {identity=self:Identity(),page=self.page,workspace=self.uiPage,detail=self:FeedbackDetail()}
end
function RT:ContextMatches(context)
    return not context or context.identity==self:Identity() and context.page==self.page and context.workspace==self.uiPage and context.detail==self:FeedbackDetail()
end
function RT:ContextKey(context)
    context=context or self:FeedbackContext();return tostring(context.page)..":"..tostring(context.workspace)..":"..tostring(context.detail)
end
function RT:RememberResult(op)
    if op.sensitive or not op.context or op.context.identity~=self:Identity() then return end
    local cache=self.runtime.contextResults or {};self.runtime.contextResults=cache
    local order=self.runtime.contextOrder or {};self.runtime.contextOrder=order
    local key=self:ContextKey(op.context)
    if not cache[key] then order[#order+1]=key end
    cache[key]=op
    if #order>32 then cache[table.remove(order,1)]=nil end
end

function RT:RegisterAction(id, descriptor)
    assert(not self.actions[id],"duplicate RealmTools action")
    descriptor.id=id;self.actions[id]=descriptor
end

function RT:Prepare(id,args)
    local action=self.actions[id];args=args or {}
    if type(args)~="table" then return nil,"native_invalid_arguments" end
    if not action then return nil,"unreviewed" end
    if self.readOnly and action.mutates then return nil,"readonly" end
    if action.module~="gm" and action.module and self.db.modules[action.module]==false then return nil,"disabled" end
    if action.module and action.module~="gm" and self.modules[action.module].presence~="present" and not action.discovery then return nil,"module_note" end
    local command,target,guard,lifecycle=action.build(args)
    if not command then return nil,target end
    if #command>238 or command:find("[%c]") then return nil,"packet_too_long" end
    local permissionPath=self.Access:Path(id,args,command)
    local allowed,denied=self.Access:AllowedPath(permissionPath,id)
    if not allowed then return nil,denied end
    local function preflight()
        if self.readOnly and action.mutates then return false,"readonly" end
        if action.module and self.db.modules[action.module]==false then return false,"disabled" end
        if action.module and action.module~="gm" and self.modules[action.module].presence~="present" and not action.discovery then return false,"module_note" end
        local ok,reason=self.Access:AllowedPath(permissionPath,id);if not ok then return false,reason end
        if guard then return guard() end
        return true
    end
    return {action=id,command=command,target=target,guard=preflight,permissionPath=permissionPath,background=action.discovery==true,mutates=action.mutates==true,internalRead=lifecycle and lifecycle.internalRead,identity=self:Identity(),context=self:FeedbackContext(),beforeSend=lifecycle and lifecycle.beforeSend,complete=lifecycle and lifecycle.complete,feature=lifecycle and lifecycle.feature,sensitive=lifecycle and lifecycle.sensitive,reviewText=lifecycle and lifecycle.reviewText,output=lifecycle and lifecycle.output,deferred=lifecycle and lifecycle.deferred,realmId=self.Access.realmId}
end

function RT:Execute(prepared,callback)
    if not prepared or prepared.identity~=self:Identity() then return nil,"session_changed" end
    if prepared.mutates and prepared.target and prepared.target.mode=="self_secure" and not prepared.selfVerified then return nil,"r9_self_click" end
    if prepared.state then return nil,"already_submitted" end
    local action=self.actions[prepared.action]
    if not action then return nil,"unreviewed" end
    if self.readOnly and prepared.mutates then return nil,"readonly" end
    if action.module and self.db.modules[action.module]==false then return nil,"disabled" end
    local path=prepared.permissionPath or self.Access:Path(prepared.action,nil,prepared.command)
    local allowed,denied=self.Access:AllowedPath(path,prepared.action);if not allowed then return nil,denied end
    local previousGuard=prepared.guard
    prepared.guard=function()
        local ok,reason=self.Access:AllowedPath(path,prepared.action);if not ok then return false,reason end
        if previousGuard then return previousGuard() end
        return true
    end
    prepared.callback=function(op)
        if op.complete then op.complete(op) end
        if callback then callback(op) end
    end
    if not prepared.background then self.runtime.uiError=nil end
    local submitted,err=self.Broker:Submit(prepared)
    if submitted and prepared.sensitive and self.ClearSensitiveDrafts then self:ClearSensitiveDrafts() end
    if submitted then
        if submitted.state~="sent" and submitted.state~="pending" and submitted.state~="handler_complete" then return nil,submitted.state end
        return submitted
    end
    return nil,err
end

function RT:Run(id,args,callback)
    local prepared,err=self:Prepare(id,args)
    if not prepared then
        local descriptor=self.actions[id]
        if err=="r12_no_permission" and descriptor and not descriptor.mutates and self.Access:WasAllowed(id,args) then
            local identity=self:Identity();local ticket={state="checking"}
            local renewed,errorCode=self.Access:Renew(self.Access:Path(id,args),id,function(allowed)
                if allowed and identity==self:Identity() then
                    local nextOp,e=self:Run(id,args,callback);ticket.operation=nextOp;ticket.error=e
                elseif callback then callback({action=id,state="r12_no_permission",lines={},context=self:FeedbackContext()}) end
            end)
            if renewed then return ticket end
            return nil,errorCode
        end
        if err=="module_note" and self.runtime.connection~="present" and self.RequestActionConnection then self:RequestActionConnection() end
        return nil,err
    end
    return self:Execute(prepared,callback)
end

function RT:ProbeModules()
    if self.Broker.active or #self.Broker.queue>0 then return nil,"busy" end
    return self.Broker:Ping(function(op)
        if op.state~="handler_complete" then self:Changed();return end
        self.Access:Probe()
    end)
end
