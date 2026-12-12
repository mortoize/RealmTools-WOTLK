local _,ns=...
local RT=ns.RT;local W=RT.Widgets
function RT:RenderOverview()
 local s=self:Section(self:Text("modules"));local y=W:FontSize()+14;local row=W:RowHeight()+6;local width=s:GetWidth()
 for _,id in ipairs({"playerbots","fastforward","dungeonmaster","instancetools","treasure"}) do
  local m=self.modules[id]
  self:Place(W:Check(s,self:Text(id),self.db.modules[id]~=false,function(value)
   if self.readOnly then self:ShowError("readonly");return end
   self.db.modules[id]=value
   if id=="playerbots" and not value then local pb=self.modules.playerbots;pb:StopTeam();pb:StopControls();pb:StopInvites() end
   self:Render()
  end,width*.45),s,9,-y)
  local text=self:Text(m.presence).." · "..(m.observedAt and string.format(self:Text("observation_age"),math.max(0,math.floor(GetTime()-m.observedAt))) or self:Text("r7_server_unknown"))
  self:Place(W:Label(s,text,width*.53-12,W:RowHeight()),s,width*.46,-y);y=y+row
 end
 self:Place(W:Button(s,self:Text("check"),function() local op,err=self:ProbeModules();if not op then self:ShowError(err) end end,220),s,9,-y-5)
 self:Strip({{"settings",self:Text("r7_settings")},{"details",self:Text("r7_details")}},nil,function(action) if action=="settings" then self:OpenHelp("general") else self:ShowDetails(self:Text("probe_note")) end end)
end
function RT:RenderHistory()
 local d=self.runtime.drafts.history;local history=self.runtime.history;local limit=self:VisibleRows(80,12);local offset=tonumber(d.offset) or 0;if offset>=#history then offset=0 end
 local s=self:Section(self:Text("history").." · "..#history.." / 100")
 for i=1,math.min(limit,#history-offset) do local item=history[#history-offset-i+1];local stamp=date and date("%H:%M:%S",item.at) or tostring(item.at)
  self:ListRow(s,i,stamp.." · "..item.action.." · "..self:Text(item.state),function() self:ShowDetails(item.action.."\n"..self:Text(item.state).."\n\n"..self:Text("history_note")) end)
 end
 self:Pager(s,offset,#history,limit,function(value) d.offset=value;self:Render() end)
 self:Strip({{"result",self:Text("response")},{"help",self:Text("help")}},nil,function(id) if id=="result" then self:OpenHelp("responses") else self:ShowDetails(self:Text("history_note")) end end)
end
