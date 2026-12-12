local _, ns=...
local RT=ns.RT

function RT:RegisterAction(id, descriptor)
    assert(not self.actions[id],"duplicate RealmTools action")
    descriptor.id=id;self.actions[id]=descriptor
end

function RT:Prepare(id,args)
    local action=self.actions[id];args=args or {}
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
    return {action=id,command=command,target=target,guard=preflight,mutates=action.mutates==true,identity=self:Identity(),beforeSend=lifecycle and lifecycle.beforeSend,complete=lifecycle and lifecycle.complete}
end

function RT:Execute(prepared,callback)
    if not prepared or prepared.identity~=self:Identity() then return nil,"session_changed" end
    if prepared.state then return nil,"already_submitted" end
    local action=self.actions[prepared.action]
    if not action then return nil,"unreviewed" end
    if self.readOnly and prepared.mutates then return nil,"readonly" end
    if action.module and self.db.modules[action.module]==false then return nil,"disabled" end
    prepared.callback=function(op)
        if op.complete then op.complete(op) end
        if callback then callback(op) end
    end
    return self.Broker:Submit(prepared)
end

function RT:Run(id,args,callback)
    local prepared,err=self:Prepare(id,args)
    if not prepared then return nil,err end
    return self:Execute(prepared,callback)
end

function RT:ProbeModules()
    if self.Broker.active or #self.Broker.queue>0 then return nil,"busy" end
    return self.Broker:Ping(function(op)
        if op.state~="handler_complete" then self:Changed();return end
        for _,id in ipairs({"dungeonmaster","playerbots","fastforward"}) do
            local module=self.modules[id]
            if self.db.modules[id]~=false then module:Probe() end
        end
    end)
end
