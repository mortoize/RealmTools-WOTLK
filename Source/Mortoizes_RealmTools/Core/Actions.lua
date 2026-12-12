local _, ns=...
local RT=ns.RT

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
    local function preflight()
        if self.readOnly and action.mutates then return false,"readonly" end
        if action.module and self.db.modules[action.module]==false then return false,"disabled" end
        if action.module and action.module~="gm" and self.modules[action.module].presence~="present" and not action.discovery then return false,"module_note" end
        if guard then return guard() end
        return true
    end
    return {action=id,command=command,target=target,guard=preflight,background=action.discovery==true,mutates=action.mutates==true,identity=self:Identity(),beforeSend=lifecycle and lifecycle.beforeSend,complete=lifecycle and lifecycle.complete,feature=lifecycle and lifecycle.feature,sensitive=lifecycle and lifecycle.sensitive,reviewText=lifecycle and lifecycle.reviewText,output=lifecycle and lifecycle.output}
end

function RT:Execute(prepared,callback)
    if not prepared or prepared.identity~=self:Identity() then return nil,"session_changed" end
    if prepared.mutates and prepared.target and prepared.target.mode=="self_secure" and not prepared.selfVerified then return nil,"r9_self_click" end
    if prepared.state then return nil,"already_submitted" end
    local action=self.actions[prepared.action]
    if not action then return nil,"unreviewed" end
    if self.readOnly and prepared.mutates then return nil,"readonly" end
    if action.module and self.db.modules[action.module]==false then return nil,"disabled" end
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
        if err=="module_note" and self.runtime.connection~="present" and self.RequestActionConnection then self:RequestActionConnection() end
        return nil,err
    end
    return self:Execute(prepared,callback)
end

function RT:ProbeModules()
    if self.Broker.active or #self.Broker.queue>0 then return nil,"busy" end
    return self.Broker:Ping(function(op)
        if op.state~="handler_complete" then self:Changed();return end
        for _,id in ipairs({"dungeonmaster","playerbots","fastforward","treasure"}) do
            local module=self.modules[id]
            if self.db.modules[id]~=false then module:Probe() end
        end
    end)
end
