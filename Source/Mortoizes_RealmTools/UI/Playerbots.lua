local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local PB=RT.modules.playerbots
function RT:BotScope(d)
 if d.botScope=="selected" then
  local names={};local selection=self.runtime.botSelection or {}
  for _,saved in pairs(selection) do
   local unit=PB:UnitByName(saved.name,false)
   if saved.identity~=self:Identity() or not unit or unit.guid~=saved.guid or unit.class~=saved.class then return nil,"bot_unit_unknown" end
   names[#names+1]=saved.name
  end
  table.sort(names);if #names==0 then return nil,"r7_choose_bot" end;return names
 end
 if d.botScope~="group" and d.botScope~="class" then return {self.window.name.edit:GetText()} end
 local group,err=PB:GroupSnapshot();if not group then return nil,err end;local names={}
 for _,row in ipairs(group.rows) do if PB.roster and PB.roster[row.name] and row.guid~=UnitGUID("player") and (d.botScope~="class" or row.class==d.class) then names[#names+1]=row.name end end
 return names
end
function RT:DispatchSelectedBots(id)
 if self:RenewBotIntent(function() self:DispatchSelectedBots(id) end) then return end
 local names,err=self:BotScope({botScope="selected"});if not names then self:ShowError(err);return end
 local plan,errorCode=PB:PrepareControls(names,id);if not plan then self:ShowError(errorCode);return end
 if id=="follow" or id=="stay" or id=="flee" then local run,e=PB:RunControls(plan);if not run then self:ShowError(e) end
 else self:ReviewLocal(self:Text("bot_control_review").."\n\n"..table.concat(names,", ").."\n"..plan.command..(plan.target and "\nTarget: "..tostring(plan.targetName or "?") or ""),function() local run,e=PB:RunControls(plan);if not run then self:ShowError(e) end end) end
 self:RefreshStatus()
end
function RT:UpdateBotRows()
 local list=self.window.botList;if not list then return end
 local d=self.runtime.drafts.playerbots;local query=self:FoldSearch(d.botQuery or "");local filtered={}
 for _,record in ipairs(list.records) do if self:FoldSearch(record.name.." "..(PB.classNames[record.class] or "")):find(query,1,true) then filtered[#filtered+1]=record end end
 local offset=tonumber(d.botOffset) or 0;if offset>=#filtered then offset=0 end;d.botOffset=offset;list.filtered=filtered
 local selected=0;for _ in pairs(self.runtime.botSelection or {}) do selected=selected+1 end
 list.summary.text:SetText(string.format(self:Text("r7_selected_bots"),selected))
 for i,widgets in ipairs(list.rows) do local record=filtered[offset+i]
  if record then
   widgets.record=record;widgets.name:SetText(record.name);widgets.name.tooltip=record.name.." · "..(PB.classNames[record.class] or "?")
   widgets.class.text:SetText(PB.classNames[record.class].." · "..(record.active and self:Text("present") or self:Text("bot_offline")))
   widgets.check.check:SetChecked(self.runtime.botSelection[record.guid or record.name]~=nil)
   widgets.check.disabled=not record.active;widgets.check.check:SetChecked(record.guid and self.runtime.botSelection[record.guid]~=nil or false)
   for _,w in ipairs({widgets.name,widgets.class,widgets.check}) do w:Show() end
  else for _,w in ipairs({widgets.name,widgets.class,widgets.check}) do w:Hide() end;widgets.record=nil end
 end
 list.caption.text:SetText(#filtered>0 and (offset+1).."-"..math.min(#filtered,offset+list.limit).." / "..#filtered or self:Text("no_results"))
 if offset==0 then list.previous:Disable() else list.previous:Enable() end
 if offset+list.limit>=#filtered then list.nextPage:Disable() else list.nextPage:Enable() end
 if self.RefreshBotbar then self:RefreshBotbar() end
end
function RT:RenderBotRoster(d)
 self.runtime.botSelection=self.runtime.botSelection or {};d.botQuery=d.botQuery or ""
 local s=self:Section(self:Text("roster"));local width=s:GetWidth();local row=W:RowHeight()+2
 local records={};local group=PB:GroupSnapshot();local members={}
 for _,m in ipairs(group and group.rows or {}) do members[m.name]=m end
 for _,record in pairs(PB.records or {}) do
  local unit=members[record.name]
  if d.rosterMode=="account" or unit then records[#records+1]={name=record.name,class=record.class,guid=unit and unit.guid,active=unit and record.online and PB.rosterValid and PB.identity==self:Identity() and GetTime()-(PB.rosterAt or 0)<=30 or false} end
 end
 table.sort(records,function(a,b) return a.name<b.name end)
 local mode=W:InlineSelect(s,{{"group",self:Text("bot_group")},{"account",self:Text("r7_accounts")}},d.rosterMode or "group",function(v) d.rosterMode=v;d.botOffset=0;self:Render() end,145);self:Place(mode,s,9,-W:FontSize()-14)
 local search=W:InlineInput(s,d.botQuery,function(v) d.botQuery=v;d.botOffset=0;self:UpdateBotRows() end,math.max(100,width-275));self:Place(search,s,161,-W:FontSize()-14);search.tooltip=self:Text("r7_filter")
 self:Place(W:Button(s,self:Text("ff_refresh"),function() local ok,err=PB:ReadRoster(function() self:RequestRender("playerbots") end);if not ok then self:ShowError(err) end end,95),s,width-104,-W:FontSize()-14)
 local list={records=records,rows={},limit=math.min(math.max(1,#records),self:VisibleRows(150,10))};self.window.botList=list
 local y=W:FontSize()+row+22
 for i=1,list.limit do
  local widgets={};list.rows[i]=widgets
  widgets.check=W:Check(s,"",false,function(on)
   local record=widgets.record;if not record or not record.active then self:ShowError("bot_roster_stale");return end
   if on then self.runtime.botSelection[record.guid]={guid=record.guid,name=record.name,class=record.class,identity=self:Identity()} else self.runtime.botSelection[record.guid]=nil end
   self:UpdateBotRows()
  end,20);self:Place(widgets.check,s,9,-y-(i-1)*row)
  widgets.name=W:Button(s,"",function() if widgets.record then self.window.name.edit:SetText(widgets.record.name);d.detailName=widgets.record.name;self:Navigate("bots","detail") end end,math.max(100,width*.33));widgets.name:GetFontString():SetJustifyH("LEFT");widgets.name:SetBackdropBorderColor(0,0,0,0);self:Place(widgets.name,s,35,-y-(i-1)*row)
  widgets.class=W:Label(s,"",math.max(80,width*.55-30),W:RowHeight());self:Place(widgets.class,s,math.floor(width*.42),-y-(i-1)*row)
 end
 local footerY=-y-list.limit*row-3
 list.caption=self:Place(W:Label(s,"",width-205,W:RowHeight()),s,9,footerY)
 list.previous=self:Place(W:Button(s,self:Text("r7_previous"),function() d.botOffset=math.max(0,(d.botOffset or 0)-list.limit);self:UpdateBotRows() end,86),s,width-187,footerY)
 list.nextPage=self:Place(W:Button(s,self:Text("r7_next"),function() d.botOffset=(d.botOffset or 0)+list.limit;self:UpdateBotRows() end,86),s,width-95,footerY)
 local actions=self:Section("");list.summary=self:Place(W:Label(actions,"",160,W:RowHeight()),actions,0,0)
 local x=math.max(150,actions:GetWidth()-320)
 for _,id in ipairs({"follow","stay","flee"}) do local label=({follow="Follow",stay="Stay",flee="Flee"})[id];self:Place(W:Button(actions,label,function() self:DispatchSelectedBots(id) end,69),actions,x,0);x=x+73 end
 self:Place(W:Button(actions,self:Text("r7_more"),function() d.botScope="selected";self:Navigate("bots","control") end,94),actions,x,0)
 self:UpdateBotRows()
 if not PB.rosterValid then self:Note(self:Section(self:Text("status")),1,self:Text("r7_roster_unknown")) end
 self:Strip({{"clear",self:Text("r7_clear_selection")},{"bar",self:Text("r7_botbar")},{"add",self:Text("add_class")}},nil,function(action)
  if action=="clear" then self.runtime.botSelection={};self:UpdateBotRows()
  elseif action=="bar" then self:ToggleBotbar()
  else self:Navigate("bots","recruit") end
 end)
end
function RT:RenderPlayerbots()
 local d=self.runtime.drafts.playerbots;local panel=d.panel or "roster"
 if panel=="catalog" or panel=="adminDetail" then self:RenderAdminBots(d,panel=="adminDetail")
 elseif panel=="roster" then self:RenderBotRoster(d)
 elseif panel=="team" then self:RenderTeamBuilder(d)
 elseif panel=="specgear" then self:RenderBotSpecGear(d)
 elseif panel=="inspect" then self:RenderInspectAdapter()
 elseif panel=="world" or panel=="accounts" then self:RenderWorldBots(panel)
 elseif panel=="recruit" then
  local s=self:Section(self:Text("add_class"));local classes={};for _,c in ipairs(PB.classes) do classes[#classes+1]={c,PB.classNames[c]} end
  self:Choice(s,1,1,"Class","class",classes,"paladin");self:Control(s,2,1,self:Text("add_class"),function() self:Review("bots.addclass",d) end)
  self:Field(s,1,2,self:Text("name"),"recruitName","");self:Control(s,2,2,self:Text("add_name"),function() self:Review("bots.add",{name=d.recruitName}) end)
  self:Control(s,2,3,self:Text("remove_name"),function() self:Review("bots.remove",{name=d.recruitName}) end)
 else self:RenderBotControls(d,panel) end
end
function RT:RenderWorldBots(panel)
 local d=self.runtime.drafts.playerbots
 if panel~="accounts" then
  local s=self:Section(self:Text("bot_world"));self:ActionControl(s,1,1,self:Text("simple_open_inventory"),"admin.list",{},function() self:Navigate("bots","catalog") end)
  self:Note(s,3,self:Text("simple_world_note"))
  self:Control(s,2,1,self:Text("r7_details"),function() self:Navigate("bots","detail") end)
  self:Control(s,1,2,self:Text("bot_invite"),function() self:Navigate("bots","invite") end)
  self:Control(s,2,2,self:Text("r7_details"),function() self:ShowDetails(self:Text("bot_world_note")) end)
 end
 self:RelatedLinks({{"playerbots account linkedaccounts",self:Text("r7_accounts")},{"playerbots inspect","Inspect"}})
end
