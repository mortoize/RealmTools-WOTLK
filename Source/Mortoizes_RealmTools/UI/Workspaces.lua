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
    local busy=self.window.review:IsShown() or W.picker and W.picker.owner
    for _,f in ipairs(W.active) do if f.edit and f.edit:HasFocus() then busy=true;break end end
    if self.window.name.edit:HasFocus() then busy=true end
    if busy then self.runtime.uiPending=true;self.window.refreshControl:Show();self:ShowError("r7_waiting_data") else self:Render() end
end
function RT:RunRead(action,args)
    local op,err=self:Run(action,args or {});if not op then self:ShowError(err) end;return op
end
function RT:NativeLink(command,label)
    return {command,label or command}
end
function RT:RelatedLinks(rows)
    if not rows then return end
    self:Strip(rows,nil,function(command) local id=self.Native.byCommand[command];if id then self:OpenNative(id) end end)
end
