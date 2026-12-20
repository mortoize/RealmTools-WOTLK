local _,ns=...
local RT=ns.RT;local W=RT.Widgets
function RT:Strip(options,current,callback)
    local s=self:Section("",20);local x,y=0,0;local row=W:RowHeight()
    for _,v in ipairs(options) do
        local value,label=v[1],v[2];local width=math.min(s:GetWidth(),math.max(58,#label*6.4+22))
        if x>0 and x+width>s:GetWidth() then x=0;y=y-row-4 end
        local b=W:Button(s,label,function() callback(value) end,width);self:Place(b,s,x,y);W:Selected(b,value==current);x=x+width+4
    end
    return s
end
function RT:VisibleRows(used,maximum)
    return math.max(3,math.min(maximum or 10,math.floor(((self.window.viewportHeight or 360)-(used or 100))/(W:RowHeight()+2))))
end
function RT:ListRow(s,index,text,callback,link)
    local row=W:RowHeight()+2;local b=W:Button(s,text,callback,s:GetWidth()-18);b:GetFontString():SetJustifyH("LEFT");b:SetBackdropBorderColor(0,0,0,0);b.itemLink=link
    self:Place(b,s,9,-W:FontSize()-14-(index-1)*row);return b
end
function RT:Pager(s,offset,total,limit,callback,y)
    y=y or -W:FontSize()-14-math.min(limit,total-offset)*(W:RowHeight()+2)-5
    local text=total>0 and (offset+1).."-"..math.min(total,offset+limit).." / "..total or "0 / 0"
    self:Place(W:Label(s,text,math.max(70,s:GetWidth()-210),W:RowHeight()),s,9,y)
    local width=90;local previous=W:Button(s,self:Text("r7_previous"),function() callback(math.max(0,offset-limit)) end,width)
    local nextPage=W:Button(s,self:Text("r7_next"),function() callback(offset+limit) end,width)
    self:Place(previous,s,s:GetWidth()-width*2-15,y);self:Place(nextPage,s,s:GetWidth()-width-9,y)
    if offset<=0 then previous:Disable() end;if offset+limit>=total then nextPage:Disable() end
end
function RT:RequestRender(page)
    if not self.window or not self.window:IsShown() or page and self.page~=page then return end
    self.Access:RefreshVisibleCapabilities()
    if not self:PageAvailable(self.uiModule,self.uiPage) and self:HoldAccessView(self.uiModule,self.uiPage) then return end
    if self.rendering then self.runtime.uiPending=true;return end
    local busy=self.window.review:IsShown() or W.picker and W.picker.owner
    for _,f in ipairs(W.active) do if f.edit and f.edit:HasFocus() then busy=true;break end end
    if self.window.name.edit:HasFocus() then busy=true end
    if busy then self.runtime.uiPending=true;self:RefreshStatus() else self:Render() end
end
local function copyIntent(value,depth)
    if type(value)~="table" then return value end
    if depth>6 then error("intent depth") end
    local out={};local count=0
    for k,v in pairs(value) do count=count+1;if count>128 then error("intent size") end;out[k]=copyIntent(v,depth+1) end
    return out
end
function RT:Perform(action,args)
    local ok,values=pcall(copyIntent,args or {},0)
    if not ok then self:ShowError("native_invalid_arguments");return end
    if self.window then
        if self:UseTargetMode() then
            local scope=self.runtime.targetScope or "named";values.targetScope=scope
            values.name=scope=="self" and UnitName("player") or scope=="selected" and UnitName("target") or self.window.name.edit:GetText()
        else values.name=values.name or self.window.name.edit:GetText() end
    end
    if not self.Access:Allowed(action,values) and self.Access:WasAllowed(action,values) then
        if self.runtime.permissionIntent then return nil,"busy" end
        local ticket={state="checking",identity=self:Identity(),context=self:FeedbackContext(),target=UnitGUID("target"),
            revision=self.runtime.inputRevision,name=self.window and self.window.name.edit:GetText()}
        self.runtime.permissionIntent=ticket
        local renew,e=self.Access:Renew(self.Access:Path(action,values),action,function(allowed)
            if self.runtime.permissionIntent~=ticket then return end
            self.runtime.permissionIntent=nil
            if ticket.identity~=self:Identity() or not self:ContextMatches(ticket.context) or ticket.target~=UnitGUID("target")
                or ticket.revision~=self.runtime.inputRevision or not self.window or not self.window:IsShown()
                or ticket.name~=self.window.name.edit:GetText() or InCombatLockdown() then return end
            if allowed then self:Perform(action,values) else self:ShowError("r12_no_permission",ticket.context) end
        end)
        if not renew then self.runtime.permissionIntent=nil;self:ShowError(e);return nil,e end
        return ticket
    end
    local prepared,err=self:Prepare(action,values)
    if not prepared then
        self:ShowError(err);return nil,err
    end
    local last=self.runtime.lastIntent;local signature=prepared.sensitive and action or prepared.command
    if prepared.target and prepared.target.mode=="self_secure" then
        local op,e=self.SelfTarget:Stage(prepared,self.page);if not op then self:ShowError(e) end;return op,e
    end
    if last and last.signature==signature and GetTime()-last.at<.35 then return last.operation end
    local page=self.page
    prepared.background=false
    local op,errorCode=self:Execute(prepared,function(result)
        if result.sensitive then self.runtime.lastIntent=nil end
        self:OperationFeedback(result,page,not result.mutates)
    end)
    if not op then self:ShowError(errorCode);return nil,errorCode end
    self.runtime.lastIntent={signature=signature,at=GetTime(),operation=op};return op
end
function RT:RunRead(action,args)
    local page=self.page
    local op,err=self:Run(action,args or {},function(result) self:OperationFeedback(result,page,true) end)
    if not op then self:ShowError(err) end;return op
end
-- A user action may start one read-only discovery per identity. The blocked
-- operation is never queued or replayed; a fresh click/review is required.
function RT:RequestActionConnection()
    if not self.window or not self.window:IsShown() or self.runtime.connectionAttempt==self:Identity() then return end
    if self.Broker.active or #self.Broker.queue>0 then return end
    self.runtime.connectionAttempt=self:Identity();self:CheckConnection()
end
function RT:CheckConnection()
    self.Access:ViewOpened()
    local op,err=self:ProbeModules()
    if not op then self:ShowError(err);return nil,err end
    self.runtime.uiError=nil;self:RefreshStatus();return op
end
function RT:CanPresentResult(page)
    if not self.window or not self.window:IsShown() or page and page~=self.page then return false end
    if self.window.review:IsShown() or W.picker and W.picker.owner or self.window.name.edit:HasFocus() then return false end
    for _,f in ipairs(W.active) do if f.edit and f.edit:HasFocus() then return false end end
    return true
end
function RT:ShowOperationResult(op)
    if not op or op.sensitive then return end
    local key=({["gm.summon"]="summon",["gm.appear"]="appear",["gm.pinfo"]="pinfo",["gm.money"]="money",["gm.setskill"]="skill",["ff.apply"]="ff_existing",["ff.reserve"]="ff_new"})[op.action]
    local title=key and self:Text(key) or op.feature or op.action
    if op.target and op.target.name then title=title.." · "..op.target.name end
    local body=table.concat(op.lines or {},"\n")
    if body=="" then body=op.businessError and self:Text(op.businessError) or self:Text(op.state) end
    self:ShowDetails(title.."\n\n"..body)
end
function RT:OperationFeedback(op,page,showResult)
    if op.sensitive then return end
    if op.presentationState=="r10_already_known" then self:RefreshStatus();return end
    if not self:ContextMatches(op.context) then self:RefreshStatus();return end
    if op.businessError then self:ShowError(op.businessError,op.context);showResult=true
    elseif op.state~="handler_complete" then self:ShowError(op.lines and op.lines[1] or op.state,op.context);showResult=true end
    if showResult and self:CanPresentResult(page) then self:ShowOperationResult(op) end
    self:RefreshStatus()
end
function RT:NativeLink(command,label)
    return {command,label or command}
end
function RT:RelatedLinks(rows)
    if not rows then return end
    local visible={};for _,row in ipairs(rows) do local id=self.Native.byCommand[row[1]];if id and self.Access:Native(self.Native.byId[id]) then visible[#visible+1]=row end end
    if #visible>0 then self:Strip(visible,nil,function(command) local id=self.Native.byCommand[command];if id then self:OpenNative(id) end end) end
end
function RT:RenewBotIntent(callback,withFF)
    local A=self.Access;local id=not A:Feature("pb.control") and "bots.addclass" or withFF and not A:Feature("pb.ff") and "ff.apply" or nil
    if not id or not A:WasAllowed(id) then return false end
    if self.runtime.permissionIntent then self:ShowError("busy");return true end
    local PB=self.modules.playerbots;local group=PB:GroupSnapshot()
    local ticket={identity=self:Identity(),context=self:FeedbackContext(),target=UnitGUID("target"),revision=self.runtime.inputRevision,group=group and group.stamp}
    self.runtime.permissionIntent=ticket
    local function finish(ok)
        if self.runtime.permissionIntent~=ticket then return end
        self.runtime.permissionIntent=nil
        local current=PB:GroupSnapshot()
        if not ok or ticket.identity~=self:Identity() or not self:ContextMatches(ticket.context) or ticket.target~=UnitGUID("target")
            or ticket.revision~=self.runtime.inputRevision or ticket.group~=(current and current.stamp) or not self.window:IsShown() or InCombatLockdown() then return end
        callback()
    end
    local op,e=A:Renew(A:Path(id),id,function(allowed)
        if not allowed then finish(false);self:ShowError("r12_no_permission");return end
        if id=="bots.addclass" and (not PB.rosterAt or GetTime()-PB.rosterAt>30) then
            local read,err=PB:ReadRoster(finish);if not read then finish(false);self:ShowError(err) end
        else finish(true) end
    end)
    if not op then self.runtime.permissionIntent=nil;self:ShowError(e) end
    return true
end
