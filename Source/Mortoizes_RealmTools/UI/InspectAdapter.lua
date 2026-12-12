local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local A=RT.InspectAdapter
function RT:RenderInspectAdapter()
 local name=self.window.name.edit:GetText();local d=self.runtime.drafts.playerbots
 local s=self:Section("InspectData / GearLens")
 self:Control(s,1,1,self:Text("inspect_read"),function() local record,err=A:Read(self.window.name.edit:GetText());if not record then self:ShowError(err) end;self:RequestRender("playerbots") end)
 self:Control(s,2,1,self:Text("inspect_request"),function() local ok,err=A:Request(self.window.name.edit:GetText());self:ShowError(ok and "inspect_queued" or err) end)
 self.window.inspectSummary=self:Note(s,2,A:Summary(name))
 self:Control(s,1,3,self:Text("r7_details"),function() self:ShowDetails(self:Text("inspect_owner_note")) end)
 local record=A:Current(name);if not record then return end
 local offset=tonumber(d.gearOffset) or 0;if offset>=#record.items then offset=0 end;local limit=self:VisibleRows(220,8)
 local list=self:Section(self:Text("inspect_equipment"))
 for i=1,math.min(limit,#record.items-offset) do
  local row=record.items[offset+i];local text=row.link;if type(GetItemInfo)=="function" then local title,link=GetItemInfo(row.link);text=link or title or text end
  local label=W:Label(list,row.slot.." · "..text,list:GetWidth()-18,W:RowHeight());label.itemLink=row.link;self:Place(label,list,9,-W:FontSize()-14-(i-1)*(W:RowHeight()+2))
 end
 self:Pager(list,offset,#record.items,limit,function(value) d.gearOffset=value;self:Render() end)
end
