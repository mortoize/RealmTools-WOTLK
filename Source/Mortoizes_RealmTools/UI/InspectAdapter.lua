local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local A=RT.InspectAdapter
function RT:RenderInspectAdapter()
    local name=self.window.name.edit:GetText();local draft=self.runtime.drafts.playerbots
    local s=self:Section("InspectData / GearLens",230)
    self:Control(s,1,1,self:Text("inspect_read"),function() local record,err=A:Read(self.window.name.edit:GetText());if not record then self:ShowError(err) end;self:Render() end)
    self:Control(s,2,1,self:Text("inspect_request"),function() local ok,err=A:Request(self.window.name.edit:GetText());self:ShowError(ok and "inspect_queued" or err) end)
    self.window.inspectSummary=self:Note(s,2,A:Summary(name));self:Note(s,3,self:Text("inspect_owner_note"))
    local record=A:Current(name);if not record then return end
    local offset=tonumber(draft.gearOffset) or 0;if offset>=#record.items then offset=0 end
    local items=self:Section(self:Text("inspect_equipment"),110+math.min(8,#record.items-offset)*38)
    for i=1,math.min(8,#record.items-offset) do
        local row=record.items[offset+i];local text=row.link
        if type(GetItemInfo)=="function" then local itemName,itemLink=GetItemInfo(row.link);text=itemLink or itemName or text end
        local label=W:Label(items,row.slot.." · "..text,items:GetWidth()-28,32);label:SetPoint("TOPLEFT",items,"TOPLEFT",14,-34-(i-1)*38);label.itemLink=row.link
    end
    local width=(items:GetWidth()-42)/2;local y=-45-math.min(8,#record.items-offset)*38
    local previous=W:Button(items,"<-",function() draft.gearOffset=math.max(0,offset-8);self:Render() end,width);previous:SetPoint("TOPLEFT",items,"TOPLEFT",14,y)
    local nextPage=W:Button(items,"->",function() if offset+8<#record.items then draft.gearOffset=offset+8;self:Render() end end,width);nextPage:SetPoint("TOPLEFT",items,"TOPLEFT",width+28,y)
end
