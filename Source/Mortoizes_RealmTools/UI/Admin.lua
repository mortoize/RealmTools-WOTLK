local _,ns=...
local RT=ns.RT;local M=RT.Admin;local W=RT.Widgets;local J=RT.JSON
local function run(id,args)
 local op,e=RT:Run(id,args);if not op then RT:ShowError(e) end;return op
end
function RT:RenderAdminOperation(family,module)
 local rows={}
 for _,r in pairs(self.accountDB.adminOperations or {}) do if M:Visible(r) and r.family==family and (not module or r.module==module) then rows[#rows+1]=r end end
 table.sort(rows,function(a,b) return a.at==b.at and a.requestId>b.requestId or a.at>b.at end)
 if #rows==0 then return end
 local s=self:Section(self:Text("r11_operation"))
 for i=1,math.min(4,#rows) do
  local r=rows[i];local label=self:Text("r11_"..r.action).." · "..(r.guid and "guid:"..r.guid or "id:"..r.targetAccount).." · "..self:Text("r11_state_"..r.state)
  local b=self:ListRow(s,i,label,function()
   if r.operationId then local op=run(family=="bot" and "admin.operation" or "module_access.operation",{requestId=r.requestId,module=r.module});if op then M:Watch(r) end
   else self:ShowDetails(self:Text("r11_uncertain").."\nRequest ID: "..r.requestId) end
  end)
  b.tooltip=label.."\nRequest ID: "..r.requestId..(r.operationId and "\nOperation ID: "..r.operationId or "")..(r.reason and "\n"..r.reason or "")
 end
end
function RT:RenderAdminBots(d,detail)
 if detail then
  self:Strip({{"back",self:Text("r11_back")}},nil,function() self:Navigate("bots","catalog") end)
  local b=M.detail
  if not b or M.detailIdentity~=self:Identity() then self:Note(self:Section(self:Text("status")),1,self:Text("r10_refreshing"));return end
  local s=self:Section(b.name.." · Level "..b.level.." · "..(self.modules.fastforward:ClassLabel(({[1]="warrior",[2]="paladin",[3]="hunter",[4]="rogue",[5]="priest",[6]="death-knight",[7]="shaman",[8]="mage",[9]="warlock",[11]="druid"})[b.class]) or b.class))
  self:Note(s,1,self:Text("r11_kind_"..b.kind).." · "..self:Text("r11_botstate_"..b.state).." · "..b.accountName.."\nMap "..b.map.." · Zone "..b.zone.." · Master guid:"..b.masterGuid)
  self:ActionControl(s,1,2,self:Text("r11_refresh"),"admin.show",{guid=b.guid},function() run("admin.show",{guid=b.guid}) end)
  self:ActionControl(s,2,2,self:Text("r11_ai"),"admin.show",{guid=b.guid,ai=true},function() run("admin.show",{guid=b.guid,ai=true}) end)
  if b.held then self:Note(s,3,self:Text("r11_held")) end
  if b.ai~=nil then
   local a=self:Section(self:Text("r11_ai"))
   if b.ai==J.null then self:Note(a,1,self:Text("r11_no_ai"))
   else
    local strategies={};for _,list in ipairs(b.ai.strategies) do for _,text in ipairs(list) do strategies[#strategies+1]=text end end
    self:Note(a,1,"Health "..b.ai.health.." / "..b.ai.maxHealth.."\n"..table.concat(strategies,", "))
   end
  end
  local actions=self:Section(self:Text("r7_actions"))
  for i,action in ipairs({"login","logout","summon","revive"}) do
   local button=self:ActionControl(actions,(i-1)%2+1,math.floor((i-1)/2)+1,self:Text("r11_"..action),"admin."..action,{guid=b.guid},function() self:Perform("admin."..action,{guid=b.guid,master=d.masterSelf==true}) end)
   if button and not M:SafeBot(b,action) then button:Disable();button.tooltip=self:Text("r11_bot_stale") end
  end
  if b.kind=="random" and b.state=="offline" then self:Cell(actions,1,3,W:Check(actions,self:Text("r11_login_master"),d.masterSelf==true,function(v) d.masterSelf=v end,actions:GetWidth()-18)) end
  self:Note(actions,4,self:Text("r11_admin_boundary"))
 else
  d.adminFilters=d.adminFilters or {};local f=d.adminFilters
  local s=self:Section(self:Text("r10_filters"))
  local function submit()
   local args={};for k,v in pairs(f) do args[k]=v end
   if run("admin.list",args) then M.requestedIdentity=self:Identity() end
  end
  local function input(col,row,label,key)
   local w=W:Input(s,label,f[key] or "",function(v) f[key]=v:match("^%s*(.-)%s*$") end,(s:GetWidth()-27)/2);w.enter=submit;self:Cell(s,col,row,w)
  end
  local function choice(col,row,label,key,values,prefix)
   local options={{"",self:Text("r9_all")}};for _,v in ipairs(values) do options[#options+1]={v,prefix and self:Text(prefix..v) or v} end
   self:Cell(s,col,row,W:Select(s,label,options,f[key] or "",function(v) f[key]=v end,(s:GetWidth()-27)/2))
  end
  input(1,1,self:Text("name"),"name");choice(2,1,self:Text("status"),"state",{"offline","loading","online","logging_out","human_online","unknown_session"},"r11_botstate_")
  choice(1,2,self:Text("r11_kind"),"type",{"random","addclass","alt","self","legacy","unassigned","candidate"},"r11_kind_")
  self:ActionControl(s,2,2,self:Text("r11_refresh"),"admin.list",{},submit)
  self:Control(s,1,3,self:Text("r10_more_filters"),function() d.adminMore=not d.adminMore;self:Render() end)
  if d.adminMore then
   input(1,4,self:Text("r11_account"),"account");input(2,4,"Master (guid:ID)","master")
   input(1,5,"Class ID","class");input(2,5,"Faction ID","faction")
   input(1,6,"Level min","level-min");input(2,6,"Level max","level-max")
   input(1,7,"Map ID","map");input(2,7,"Zone ID","zone")
   choice(1,8,self:Text("r11_hold"),"held",{"true","false"},"r11_");choice(2,8,self:Text("r11_sort"),"sort",{"name","level","guid"})
  end
  if not M.requestedIdentity or M.requestedIdentity~=self:Identity() then M.requestedIdentity=self:Identity();submit() end
  local page=M.listIdentity==self:Identity() and M.pages[M.viewPage or M.page]
  local list=self:Section(self:Text("r11_bot_catalog").." · "..tostring(page and page.total or 0))
  if not page or #page.items==0 then self:Note(list,1,self:Text(page and "no_results" or "r10_refreshing"))
  else for i,b in ipairs(page.items) do
   local button=self:ListRow(list,i,b.name.." · "..b.level.." · "..self:Text("r11_kind_"..b.kind).." · "..self:Text("r11_botstate_"..b.state),function()
    M.detail=nil;M.error=nil;run("admin.show",{guid=b.guid});self:Navigate("bots","adminDetail")
   end)
   button.tooltip=b.name.." · "..b.accountName.."\nGUID: "..b.guid.." · Class "..b.class.."\nMap "..b.map.." / Zone "..b.zone
  end end
  local nav=self:Section("")
  local previous=self:Control(nav,1,1,self:Text("r7_previous"),function() M.viewPage=(M.viewPage or M.page)-1;self:Render() end)
  if not M.pages[(M.viewPage or M.page)-1] then previous:Disable() end
  local nextPage=self:Control(nav,2,1,self:Text("r7_next"),function()
   if M.pages[(M.viewPage or M.page)+1] then M.viewPage=(M.viewPage or M.page)+1;self:Render()
   elseif M.cursor then local args={cursor=M.cursor};for k,v in pairs(M.filters) do args[k]=v end;M.viewPage=nil;run("admin.list",args) end
  end)
  if not M.pages[(M.viewPage or M.page)+1] and (not M.cursor or GetTime()>M.cursorExpires) then nextPage:Disable();nextPage.tooltip=self:Text("r11_cursor_expired") end
 end
 if M.error then self:Note(self:Section(self:Text("status")),1,self:Text(M.error)) end
 self:RenderAdminOperation("bot")
end
function RT:RenderModuleRights()
 local d=self.runtime.drafts.rights;d.module=d.module or "playerbots";local options={}
 for _,v in ipairs({{"playerbots",self:Text("playerbots")},{"dungeonmaster",self:Text("dungeonmaster")}}) do if self.Access:Allowed("module_access.status",{module=v[1]}) then options[#options+1]=v end end
 if #options==0 then return end
 local valid=false;for _,v in ipairs(options) do if v[1]==d.module then valid=true end end;if not valid then d.module=options[1][1] end
 self:Strip(options,d.module,function(v) d.module=v;M.account=nil;self:Render() end)
 local s=self:Section(self:Text("r11_rights"));self:Field(s,1,1,self:Text("r11_account"),"account","")
 self:ActionControl(s,2,1,self:Text("r11_query"),"module_access.status",{module=d.module},function() run("module_access.status",{module=d.module,account=d.account}) end)
 local a=M.account
 if a and a.module==d.module and a.identity==self:Identity() and a.selector==RT.AdminProtocol.Account(d.account) then
  local r=a.data;local info=self:Section(r.accountName.." · id:"..r.accountId)
  local function yes(v) return self:Text(v and "r11_true" or "r11_false") end
  self:Note(info,1,self:Text("r11_effective")..": "..yes(r.ownAccess).."\n"..self:Text("r11_local")..": "..yes(r.localGrant).." · "..self:Text("r11_deny")..": "..yes(r.localDeny))
  self:ActionControl(info,1,2,self:Text("r11_grant"),"module_access.grant",{module=d.module},function() self:Perform("module_access.grant",{module=d.module,account=d.account}) end)
  if r.localGrant then self:ActionControl(info,2,2,self:Text("r11_revoke"),"module_access.revoke",{module=d.module},function() self:Perform("module_access.revoke",{module=d.module,account=d.account}) end) end
 end
 self:Note(self:Section(self:Text("r7_details")),1,self:Text("r11_access_boundary"))
 if M.error then self:Note(self:Section(self:Text("status")),1,self:Text(M.error)) end
 self:RenderAdminOperation("access",d.module)
end
