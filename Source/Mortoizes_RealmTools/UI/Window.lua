local _,ns=...
local RT=ns.RT;local W=RT.Widgets
local top={{"gm","GM",true},{"bots","playerbots"},{"ff","fastforward",true},{"dm","dungeonmaster"},{"more","r7_more"}}
local menus={
 gm={{"quick","r7_quick"},{"character","r7_character"},{"items","items"},{"skills","professions"},{"world","r7_world"},{"groups","r7_groups"},{"rights","r11_rights"},{"admin","r7_admin"},{"catalog","r7_diagnostics"}},
 bots={{"roster","r7_bots"},{"specgear","spec_title"},{"team","comp_control"},{"catalog","r11_bot_catalog"},{"advanced","bot_advanced"},{"world","bot_world"},{"accounts","r7_accounts",true}},
 ff={{"apply","ff_existing"},{"reserve","ff_new"},{"jobs","ff_jobs"}},
 dm={{"player","r10_dm_current"},{"start","r10_dm_expedition",true},{"rogue","Roguelike",true},{"npc","r10_dm_npc"},{"gm","r7_admin",true}},
 more={{"instances","instancetools"},{"treasure","treasure",true},{"modules","modules"}}
}
RT.uiMenus=menus
local legacy={items={"gm","items"},level={"gm","character"},money={"gm","character"},skills={"gm","skills"},catalog={"gm","catalog"},native={"gm","native"},overview={"more","modules"},instancetools={"more","instances"},treasure={"more","treasure"},history={"history","history"}}
local function at(f,p,x,y) f:ClearAllPoints();f:SetPoint("TOPLEFT",p,"TOPLEFT",x,y);return f end
function RT:SetGMMode(enabled)
 if self.runtime.gmModePending then self:RefreshGMMode();return end
 if not self.Access:Allowed("gm.mode",{enabled=enabled}) and self.Access:WasAllowed("gm.mode",{enabled=enabled}) then
  if self.runtime.permissionIntent then return nil,"busy" end
  local ticket={identity=self:Identity(),context=self:FeedbackContext(),gm=true};self.runtime.permissionIntent=ticket;self.runtime.gmModePending=true
  local op,e=self.Access:Renew(self.Access:Path("gm.mode",{enabled=enabled}),"gm.mode",function(allowed)
   if self.runtime.permissionIntent~=ticket then return end
   self.runtime.permissionIntent=nil;self.runtime.gmModePending=nil
   if allowed and ticket.identity==self:Identity() and self:ContextMatches(ticket.context) and self.window:IsShown() and not InCombatLockdown() then self:SetGMMode(enabled)
   else self:RefreshGMMode() end
  end)
  if not op then self.runtime.permissionIntent=nil;self.runtime.gmModePending=nil;self:ShowError(e) end
  return
 end
 self.runtime.gmModePending=true
 local op,err=self:Run("gm.mode",{enabled=enabled and true or false},function(result)
  self.runtime.gmModePending=nil
  if result.state=="handler_complete" then
   self.runtime.gmMode=enabled and true or false
  elseif result.state=="timeout" or result.state=="send_failed" or result.state=="session_changed" then self.runtime.gmMode=nil end
  self:OperationFeedback(result,nil,result.state~="handler_complete");self:RefreshGMMode()
 end)
 if not op then self.runtime.gmModePending=nil;self:ShowError(err) end
 self:RefreshGMMode()
end
function RT:RefreshGMMode()
 if not self.window then return end
 local f=self.window.gmCheck
 if not self.Access:Feature("gm.mode") then f:Hide();f.disabled=true;f.check:Disable();return end
 f:Show()
 f.check:SetChecked(self.runtime.gmMode==true);f.disabled=self.runtime.gmModePending and true or false
 if f.disabled then f.check:Disable() else f.check:Enable() end
 f.tooltip=self:Text("r7_gm_tip").."\n"..self:Text(self.runtime.gmModePending and "sent" or self.runtime.gmMode==nil and "unknown" or self.runtime.gmMode and "native_on" or "native_off")
end
function RT:SaveWindowGeometry()
 if self.readOnly or not self.window then return end
 local f=self.window;local d=self.db.window;d.width=math.floor(f:GetWidth());d.height=math.floor(f:GetHeight())
 if f.GetCenter then local x,y=f:GetCenter();if x and y then d.x=math.floor(x-UIParent:GetWidth()/2);d.y=math.floor(y-UIParent:GetHeight()/2) end end
end
function RT:SetGMView(value)
 if self.readOnly then self:ShowError("readonly");return end
 self.db.gmView=value and true or false
 if not self.window then return end
 self:Render()
end
function RT:Navigate(module,page,automatic)
 if self.uiModule=="ff" and self.uiPage=="jobs" and (module~="ff" or page~="jobs") then self.modules.fastforward:StopManagement() end
 if self.modules.playerbots.specFlow and (module~="bots" or page~=(self.modules.playerbots.specFlow.originPage or "specgear")) then self.modules.playerbots:StopSpecGear("cancelled") end
 if not automatic and not self:PageAvailable(module,page) and self:HoldAccessView(module,page,true) then return true end
 if not self:PageAvailable(module,page) then self:ShowError("r12_no_permission");return nil,"r12_no_permission" end
 self:CancelAccessView()
 if module=="more" and page=="modules" then module="core" end
 self.runtime.accessFallback=automatic and module=="core" or nil
 if self.uiModule~=module or self.uiPage~=page then self.runtime.uiError=nil;self.runtime.uiErrorScope=nil;self.Professions:Stop("cancelled") end
 self.runtime.viewEpoch=(self.runtime.viewEpoch or 0)+1
 self.uiModule=module;self.uiPage=page
 if module=="bots" then self.runtime.drafts.playerbots=self.runtime.drafts.playerbots or {};self.runtime.drafts.playerbots.panel=page;self.page="playerbots"
 elseif module=="ff" then self.runtime.drafts.fastforward=self.runtime.drafts.fastforward or {};self.runtime.drafts.fastforward.mode=page;self.page="fastforward"
 elseif module=="dm" then self.runtime.drafts.dungeonmaster=self.runtime.drafts.dungeonmaster or {};self.runtime.drafts.dungeonmaster.tab=page;self.page="dungeonmaster"
 elseif module=="more" then self.page=({instances="instancetools",treasure="treasure",modules="overview"})[page]
 elseif module=="history" then self.page="history"
 elseif module=="core" then self.page="overview"
 elseif module=="gm" then self.page=({quick="quick",character="level",items="items",skills="skills",rights="rights",world="catalog",groups="catalog",admin="catalog",catalog="catalog",native="native"})[page];self.runtime.drafts.catalog=self.runtime.drafts.catalog or {};self.runtime.drafts.catalog.area=({world="world",groups="groups",admin="admin"})[page] end
 if not self.readOnly and module~="core" then self.db.ui.lastModule=module;self.db.ui.lastPage=page end
 self:Render()
end
function RT:RefreshStatus()
 local f=self.window;if not f then return end
 local active=self.Broker.active;local op=active and self:ContextMatches(active.context) and active or self.runtime.contextResults and self.runtime.contextResults[self:ContextKey()]
 local pb=self.modules.playerbots;local running=active or self.SelfTarget.pending or #self.Broker.queue>0 or pb:IsTeamActive(pb.teamJob) or pb.controlRun or pb.specFlow or self.Professions.job and not self.Professions.job.done
 local text=self:ContextMatches(self.runtime.uiErrorScope) and self.runtime.uiError or nil
 text=text or (op and (op.businessError or op.presentationState and self:Text(op.presentationState) or op.businessState and self:Text("ff_"..op.businessState) or self:Text(op.state)).." · "..(op.feature or op.action) or self:Text("idle"))
 f.connectControl:SetText(self:Text(active and "flow_checking" or self.runtime.connection=="present" and "flow_connected" or "flow_connect"))
 if active or #self.Broker.queue>0 then f.connectControl:Disable() else f.connectControl:Enable() end
 local result=self.runtime.lastOperation
 if result and not result.sensitive then f.resultControl:Show() else f.resultControl:Hide() end
 f.stopControl:ClearAllPoints();f.stopControl:SetPoint("RIGHT",f.resultControl:IsShown() and f.resultControl or f.historyControl,"LEFT",-5,0)
 self:RefreshGMMode()
 f.status:SetText(text);f.status.tooltip=text
 if running then f.stopControl:Show() else f.stopControl:Hide() end
 f.refreshControl:ClearAllPoints();f.refreshControl:SetPoint("RIGHT",running and f.stopControl or f.resultControl:IsShown() and f.resultControl or f.historyControl,"LEFT",-5,0)
 if self.runtime.uiPending then f.refreshControl:Show() else f.refreshControl:Hide() end
 f.status:SetWidth(math.max(60,f:GetWidth()-285-(result and not result.sensitive and 90 or 0)-(running and 105 or 0)-(self.runtime.uiPending and 110 or 0)))
 f.targetState:SetText(self:Text("selected")..": "..(UnitName("target") or "-"))
 if self.page=="fastforward" then f.targetState:SetText("") end
 if self:UseTargetMode() then
  local scope=self.runtime.targetScope or "named";local name=scope=="self" and UnitName("player") or scope=="selected" and UnitName("target")
  if scope~="named" and (name or "")~=f.name.edit:GetText() then f.name.edit:SetText(name or "") end
  f.scopeName:SetText(name or self:Text("unknown"))
 end
 self:RefreshSelfRestore()
end
function RT:ShowError(code,context)
 if context and not self:ContextMatches(context) then return end
 self.runtime.uiErrorScope=context or self:FeedbackContext()
 self.runtime.uiError=self:Text(code or "unknown");self:Print(self.runtime.uiError)
 if UIErrorsFrame then UIErrorsFrame:AddMessage(self.runtime.uiError,1,.3,.2,1) end
 if self.window then self:RefreshStatus() end
end
function RT:Review(id,args)
 return self:Perform(id,args)
end
function RT:ReviewLocal(text,callback)
 callback()
end
function RT:ShowDetails(text)
 self.reviewOperation=nil;self.reviewLocal=nil;local r=self.window.review;r.send:Hide();r.cancel:ClearAllPoints();r.cancel:SetPoint("BOTTOMRIGHT",r,"BOTTOMRIGHT",-12,12);self:ShowReviewText(text);r:Show()
end
function RT:ShowReviewText(text)
 local r=self.window.review;r.text:SetText(text);self:SizeResult();r.scroll:SetVerticalScroll(0)
end
function RT:SizeResult()
 local f=self.window;if not f or not f.review then return end
 local r=f.review;W.Font(r.text);r.text:SetWordWrap(true)
 local maxWidth=math.max(180,math.min(560,f:GetWidth()-32,UIParent:GetWidth()-40))
 r.text:SetWidth(maxWidth-40)
 local natural=r.text.GetStringWidth and r.text:GetStringWidth() or maxWidth-40
 local width=math.max(math.min(280,maxWidth),math.min(maxWidth,natural+40))
 r.text:SetWidth(width-40);local textHeight=r.text:GetStringHeight()+4
 local maxHeight=math.max(80,math.min(f:GetHeight()-32,UIParent:GetHeight()-48))
 local height=math.min(maxHeight,math.max(96,textHeight+72))
 r:SetSize(width,height);r.content:SetWidth(width-40);r.content:SetHeight(textHeight)
 local bar=r.scroll.ScrollBar or _G.RealmToolsReviewScrollScrollBar
 r.overflow=textHeight>height-68
 if bar then if r.overflow then bar:Show() else bar:Hide() end end
end
function RT:CreateWindow()
 if self.window then return end
 local f=CreateFrame("Frame","RealmToolsWindow",UIParent);self.window=f;f.sections={};f.navigation={};f.navSlots={};f.moduleButtons={}
 local d=self.db.window
 if self.db.ui.layoutVersion~=7 then
  if not self.readOnly then self.db.ui.previousWindow={width=d.width,height=d.height,x=d.x,y=d.y};self.db.ui.layoutVersion=7 end
  d.width=900;d.height=560;d.x=0;d.y=0
 end
 f:SetTemplate("Default");f:SetFrameStrata("DIALOG");f:SetSize(self.Validate.Integer(d.width,540,4096) or 900,self.Validate.Integer(d.height,420,2160) or 560)
 f:SetPoint("CENTER",UIParent,"CENTER",self.Validate.Integer(d.x,-10000,10000) or 0,self.Validate.Integer(d.y,-10000,10000) or 0);f:SetClampedToScreen(true);f:SetMovable(true);f:EnableMouse(true)
 f.header=f:CreateFontString(nil,"OVERLAY");W.Font(f.header);f.header:SetText(self.title);f.header:SetJustifyH("LEFT");f.header:SetPoint("TOPLEFT",8,-7)
 f.drag=CreateFrame("Frame",nil,f);f.drag:SetPoint("TOPLEFT",0,0);f.drag:SetPoint("TOPRIGHT",-290,0);f.drag:SetHeight(29);f.drag:EnableMouse(true);f.drag:RegisterForDrag("LeftButton")
 f.drag:SetScript("OnDragStart",function() if not InCombatLockdown() then f:StartMoving() end end);f.drag:SetScript("OnDragStop",function() f:StopMovingOrSizing();self:SaveWindowGeometry() end)
 local function persistent(label,fn,width) local b=W:Button(f,label,fn,width);W:Persist();return b end
 f.close=persistent("X",function() if InCombatLockdown() then self:ShowError("combat") else f:Hide() end end,24);f.close:SetPoint("TOPRIGHT",-5,-4)
 f.helpControl=persistent("?",function() self:OpenHelp() end,24);f.helpControl:SetPoint("RIGHT",f.close,"LEFT",-4,0)
 f.optionsControl=persistent(self:Text("r7_settings"),function() self:OpenHelp("appearance") end,100);f.optionsControl:SetPoint("RIGHT",f.helpControl,"LEFT",-4,0)
 f.gmCheck=W:Check(f,self:Text("r7_gm_mode"),self.runtime.gmMode==true,function(value) self:SetGMMode(value) end,98);W:Persist();f.gmCheck:SetPoint("RIGHT",f.optionsControl,"LEFT",-12,0)
 f.gmCheck.tooltip=self:Text("r7_gm_tip")
 f.moduleBar=CreateFrame("Frame",nil,f);at(f.moduleBar,f,7,-34);f.moduleBar:SetHeight(29)
 for _,row in ipairs(top) do local id,key=row[1],row[2];local b=W:Button(f.moduleBar,key,function()
  local list=menus[id];local selected=self.db.ui.modules and self.db.ui.modules[id]
  if not selected or not self:PageAvailable(id,selected) then for _,entry in ipairs(list) do if self:PageAvailable(id,entry[1]) then selected=entry[1];break end end end
  if selected then self:Navigate(id,selected) end
 end,110);W:Persist();f.moduleButtons[id]=b end
 f.navBody=CreateFrame("Frame",nil,f);f.navBody:SetSize(152,380)
 for i=1,10 do local b=W:Button(f.navBody,"",function() end,144);W:Persist();f.navSlots[i]=b end
 f.pageTitle=f:CreateFontString(nil,"OVERLAY");W.Font(f.pageTitle);f.pageTitle:SetJustifyH("LEFT")
 f.context=CreateFrame("Frame",nil,f);f.context:SetHeight(32)
 self:CreateSelfRestore()
 f.name=W:InlineInput(f.context,UnitName("player"),function(value)
  if self.RefreshSpecBot then self:RefreshSpecBot() end
  if self.RefreshQuickControls then self:RefreshQuickControls() end
  self.reviewOperation=nil;self.reviewLocal=nil;if f.review then f.review:Hide() end
  self.runtime.ffPreview=nil;self.runtime.ffPreviewSerial=(self.runtime.ffPreviewSerial or 0)+1
  local draft=self.runtime.drafts.fastforward
  if self.runtime.ffSpecName~=value and not (draft and draft.mode=="reserve") then
   self.runtime.ffSpecSerial=(self.runtime.ffSpecSerial or 0)+1;self.runtime.ffSpecs=nil;self.runtime.ffSpecName=nil
   if draft then draft.build=nil end
   if f.ffChoice then f.ffChoice.options={};f.ffChoice.value=nil;f.ffChoice.menu:SetText(self:Text("unknown")) end
   if f.ffClassNote then f.ffClassNote.text:SetText("Class: ?") end
  end
  if self.page=="fastforward" and not (draft and draft.mode=="reserve") then self.modules.fastforward:ScheduleLookup(value) end
 end,180);W:Persist()
 f.scopeChoice=W:InlineSelect(f.context,{{"self",self:Text("r7_target_self")},{"selected",self:Text("r7_target_selected")},{"named",self:Text("r7_target_named")}},self.runtime.targetScope or "named",function(value)
  self.runtime.targetScope=value
  if value=="self" then f.name.edit:SetText(UnitName("player")) elseif value=="selected" then f.name.edit:SetText(UnitName("target") or "") end
  self:Render();self:RefreshStatus()
 end,105);W:Persist()
 f.scopeName=f.context:CreateFontString(nil,"OVERLAY");W.Font(f.scopeName);f.scopeName:SetJustifyH("LEFT")
 f.useControl=W:Button(f.context,self:Text("selected"),function() f.name.edit:SetText(self.page=="fastforward" and UnitName("player") or UnitName("target") or UnitName("player")) end,110);W:Persist()
 f.targetState=f.context:CreateFontString(nil,"OVERLAY");W.Font(f.targetState);f.targetState:SetJustifyH("LEFT")
 f.scroll=CreateFrame("ScrollFrame","RealmToolsScrollFrame",f,"UIPanelScrollFrameTemplate");self.E:GetModule("Skins"):HandleScrollBar(f.scroll.ScrollBar or _G.RealmToolsScrollFrameScrollBar)
 f.body=CreateFrame("Frame",nil,f.scroll);f.body:SetSize(700,400);f.scroll:SetScrollChild(f.body)
 f.status=f:CreateFontString(nil,"OVERLAY");W.Font(f.status);f.status:SetJustifyH("LEFT")
 f.historyControl=persistent(self:Text("history"),function() self:Navigate("history","history") end,95);f.historyControl:SetPoint("BOTTOMRIGHT",-20,5)
 f.resultControl=persistent(self:Text("flow_result"),function() self:ShowOperationResult(self.runtime.lastOperation) end,85);f.resultControl:SetPoint("RIGHT",f.historyControl,"LEFT",-5,0)
 f.connectControl=persistent(self:Text("flow_connect"),function() self:CheckConnection() end,150);f.connectControl:SetPoint("BOTTOMLEFT",8,5)
 f.stopControl=persistent(self:Text("stop_short"),function() self.Broker:Stop() end,100);f.stopControl:SetPoint("RIGHT",f.resultControl,"LEFT",-5,0)
 f.refreshControl=persistent(self:Text("r7_fresh"),function() self.runtime.uiPending=nil;self.runtime.uiError=nil;self:Render() end,105);f.refreshControl:SetPoint("RIGHT",f.stopControl,"LEFT",-5,0);f.refreshControl:Hide()
 local shade=CreateFrame("Button",nil,f);f.reviewShade=shade;shade:SetAllPoints(f);shade:SetFrameStrata("FULLSCREEN_DIALOG");shade:SetScript("OnClick",function() end);shade:Hide()
 local review=CreateFrame("Frame",nil,f);f.review=review;review:SetTemplate("Default");review:SetFrameStrata("FULLSCREEN_DIALOG");review:SetFrameLevel(shade:GetFrameLevel()+2);review:SetSize(560,330);review:SetPoint("CENTER");review:EnableMouse(true);review:SetBackdropBorderColor(unpack(self.gold))
 review.scroll=CreateFrame("ScrollFrame","RealmToolsReviewScroll",review,"UIPanelScrollFrameTemplate");review.scroll:SetPoint("TOPLEFT",14,-14);review.scroll:SetPoint("BOTTOMRIGHT",-32,54);self.E:GetModule("Skins"):HandleScrollBar(review.scroll.ScrollBar or _G.RealmToolsReviewScrollScrollBar)
 review.scroll:HookScript("OnScrollRangeChanged",function(scroll) local bar=scroll.ScrollBar or _G.RealmToolsReviewScrollScrollBar;if review.overflow then bar:Show() else bar:Hide() end end)
 review.content=CreateFrame("Frame",nil,review.scroll);review.content:SetSize(500,260);review.scroll:SetScrollChild(review.content)
 review.text=review.content:CreateFontString(nil,"OVERLAY");W.Font(review.text);review.text:SetPoint("TOPLEFT");review.text:SetJustifyH("LEFT");review.text:SetJustifyV("TOP")
 review.send=W:Button(review,self:Text("execute"),function() local op,callback=self.reviewOperation,self.reviewLocal;self.reviewOperation=nil;self.reviewLocal=nil;review:Hide();if callback then callback() else local page=self.page;local ok,err=self:Execute(op,function(result) self:OperationFeedback(result,page,not result.mutates) end);if not ok then self:ShowError(err) end end end,170);review.send:SetPoint("BOTTOMRIGHT",-14,12);W:Persist()
 review.cancel=W:Button(review,self:Text("cancel"),function() self.reviewOperation=nil;self.reviewLocal=nil;review:Hide() end,120);review.cancel:SetPoint("RIGHT",review.send,"LEFT",-8,0);W:Persist()
 review:SetScript("OnShow",function() shade:Show() end);review:SetScript("OnHide",function() shade:Hide() end);review:Hide()
 f:SetScript("OnHide",function()
  self.modules.playerbots:StopSpecGear("cancelled")
  self.Access:StopRecovery()
  self.Admin:Stop()
  self.Professions:Stop("cancelled")
  self.SelfTarget:Cancel()
  self.modules.fastforward:StopFlow()
  f:SetScript("OnUpdate",nil);f.name.edit:ClearFocus();W:CloseSelect()
  for _,w in ipairs(W.active) do if w.edit then w.edit:ClearFocus() end;w:SetScript("OnUpdate",nil) end
  if self.ClearSensitiveDrafts then self:ClearSensitiveDrafts() end
  self.reviewOperation=nil;self.reviewLocal=nil;f.review:Hide()
 end)
 f:SetResizable(true);f.grip=CreateFrame("Button",nil,f);f.grip:SetSize(14,14);f.grip:SetPoint("BOTTOMRIGHT",-1,1);f.grip:SetNormalFontObject(GameFontNormal);f.grip:SetText("\\")
 f.grip:SetScript("OnMouseDown",function() if not InCombatLockdown() then f:StartSizing("BOTTOMRIGHT") end end);f.grip:SetScript("OnMouseUp",function() f:StopMovingOrSizing();self:LayoutWindow(true) end)
 f:SetScript("OnSizeChanged",function() if self.layingOut then return end;f.layoutAt=GetTime()+.12;f:SetScript("OnUpdate",function() if GetTime()<f.layoutAt then return end;f:SetScript("OnUpdate",nil);if InCombatLockdown() then self.pendingReflow=true else self:LayoutWindow(true) end end) end)
 self:LayoutWindow(false);tinsert(UISpecialFrames,"RealmToolsWindow")
end
function RT:RefreshNavigation()
 local f=self.window;local x=0;local row=W:RowHeight()
 for _,entry in ipairs(top) do local b=f.moduleButtons[entry[1]]
  if self:ModuleAvailable(entry[1]) then b:SetText(self:Text(entry[2]));local width=entry[1]=="dm" and 132 or entry[1]=="ff" and 114 or entry[1]=="bots" and 108 or 80;b:SetSize(width,row);at(b,f.moduleBar,x,0);x=x+width+3;b:Show();W:Selected(b,self.uiModule==entry[1]) else b:Hide() end
 end
 self:RefreshGMMode();f.gmCheck.label:SetText(self:Text(self.runtime.gmMode==nil and "r12_gm_unknown" or "r7_gm_mode"));f.navigation={}
 local index=0
 for _,entry in ipairs(menus[self.uiModule] or {}) do if self:PageAvailable(self.uiModule,entry[1]) then
  index=index+1;local b=f.navSlots[index];local module,page=self.uiModule,entry[1];b:SetText(self:Text(entry[2]));b.tooltip=self:Text(entry[2]);b.callback=function() self:Navigate(module,page) end;at(b,f.navBody,0,-(index-1)*(row+3));b:SetSize(f.navBody:GetWidth()-4,row);b:Show();W:Selected(b,self.uiPage==page or module=="bots" and page=="roster" and (self.uiPage=="detail" or self.uiPage=="inspect" or self.uiPage=="invite" or self.uiPage=="control" or self.uiPage=="recruit"));f.navigation[page]=b
 end end
 for i=index+1,#f.navSlots do f.navSlots[i]:Hide() end
 local title=self:Text(({detail="r7_details",inspect="r7_equipment",invite="bot_invite",control="r7_more_controls",recruit="add_class",history="history"})[self.uiPage] or self.uiPage)
 for _,entry in ipairs(menus[self.uiModule] or {}) do if entry[1]==self.uiPage then title=self:Text(entry[2]) end end
 f.pageTitle:SetText(self.page=="native" and self.Native.byId[self.runtime.nativeSelected] and self.Native.byId[self.runtime.nativeSelected].command or title or self:Text("history"))
 if not self.readOnly and self.uiModule and self.uiModule~="history" then self.db.ui.modules=self.db.ui.modules or {};self.db.ui.modules[self.uiModule]=self.uiPage end
end
function RT:RefreshWindowStrings()
 local f=self.window
 f.scopeChoice.options={{"self",self:Text("r7_target_self")},{"selected",self:Text("r7_target_selected")},{"named",self:Text("r7_target_named")}}
 for _,entry in ipairs(f.scopeChoice.options) do if entry[1]==(self.runtime.targetScope or "named") then f.scopeChoice.menu:SetText(entry[2]) end end
 f.resultControl:SetText(self:Text("flow_result"));f.refreshControl:SetText(self:Text("r7_fresh"));f.gmCheck.tooltip=self:Text("r7_gm_tip")
 f.useControl:SetText(self:Text(self.page=="fastforward" and "r8_self" or "selected"));f.helpControl.tooltip=self:Text("help");f.optionsControl:SetText(self:Text("r7_settings"));f.historyControl:SetText(self:Text("history"));f.stopControl:SetText(self:Text("stop_short"));f.review.send:SetText(self:Text("execute"));f.review.cancel:SetText(self:Text("r10_close"))
end
function RT:HasContext()
 if self.page=="items" or self.page=="level" or self.page=="money" or self.page=="skills" or self.page=="quick" then return true end
 if self.page=="fastforward" then return self.runtime.drafts.fastforward.mode=="apply" end
 if self.page=="native" then local entry=self.Native:Get(self.runtime.nativeSelected);return entry and entry.selection or false end
 if self.page=="dungeonmaster" then local task=self.runtime.drafts.dungeonmaster.gmTask;return self.uiPage=="gm" and task~="global" and task~="admin" end
 return self.page=="playerbots" and (self.uiPage=="inspect" or self.uiPage=="invite" or self.uiPage=="world" or (self.uiPage=="advanced" or self.uiPage=="control") and self.runtime.drafts.playerbots.botScope~="selected" and self.runtime.drafts.playerbots.botScope~="group" and self.runtime.drafts.playerbots.botScope~="class")
end
function RT:UseTargetMode()
 if self.uiModule~="gm" or not self:HasContext() then return false end
 if self.page=="native" then local entry=self.Native:Get(self.runtime.nativeSelected);return entry and entry.selection and self:IsSelfRoute(entry.command,true) or false end
 return true
end
function RT:LayoutWindow(render)
 if InCombatLockdown() then self.pendingReflow=true;return end
 local f=self.window;if not f or self.layingOut then return end;self.layingOut=true
 local mw,mh=math.max(420,UIParent:GetWidth()-24),math.max(360,UIParent:GetHeight()-24)
 f:SetMinResize(math.min(680,mw),math.min(480,mh));f:SetMaxResize(mw,mh);f:SetSize(math.min(mw,math.max(math.min(680,mw),f:GetWidth())),math.min(mh,math.max(math.min(480,mh),f:GetHeight())))
 local narrow=f:GetWidth()<720;local nav=narrow and 126 or 152;local left=nav+16;local height=W:RowHeight();local header=math.max(32,height+5)
 f.header:SetWidth(math.max(80,f:GetWidth()-365));f.header:SetHeight(header-6);f.drag:SetHeight(header)
 f.moduleBar:ClearAllPoints();at(f.moduleBar,f,7,-header-3);f.moduleBar:SetWidth(f:GetWidth()-14);f.moduleBar:SetHeight(height)
 local topY=header+height+14
 at(f.navBody,f,8,-topY);f.navBody:SetWidth(nav-8);f.navBody:SetHeight(f:GetHeight()-topY-36)
 at(f.pageTitle,f,left,-topY);f.pageTitle:SetWidth(f:GetWidth()-left-28);f.pageTitle:SetHeight(W:FontSize()+8)
 local y=topY+W:FontSize()+11
 if self:HasContext() then
  at(f.context,f,left,-y);f.context:SetWidth(f:GetWidth()-left-28);f.context:Show();f.name:Show();f.useControl:Show()
  local mode=self:UseTargetMode();local scope=self.runtime.targetScope or "named";local first=mode and 112 or 0
  if mode then at(f.scopeChoice,f.context,0,0);f.scopeChoice:Show() else f.scopeChoice:Hide() end
  at(f.name,f.context,first,0);f.name:SetWidth(math.min(200,f.context:GetWidth()*.30));W:SyncInput(f.name)
  if mode and scope~="named" then f.name:Hide();f.scopeName:Show();at(f.scopeName,f.context,first,-2);f.scopeName:SetWidth(f.name:GetWidth());f.scopeName:SetHeight(height) else f.name:Show();f.scopeName:Hide() end
  at(f.useControl,f.context,first+f.name:GetWidth()+7,0);f.useControl:SetWidth(math.min(118,f.context:GetWidth()*.22))
  if mode and scope~="named" then f.useControl:Hide() end
  f.targetState:ClearAllPoints();f.targetState:SetPoint("LEFT",f.useControl,"RIGHT",8,0);f.targetState:SetWidth(math.max(50,f.context:GetWidth()-first-f.name:GetWidth()-f.useControl:GetWidth()-23));f.targetState:SetHeight(height);y=y+height+9
 else f.context:Hide() end
 f.scroll:ClearAllPoints();f.scroll:SetPoint("TOPLEFT",f,"TOPLEFT",left,-y);f.scroll:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-27,39);f.body:SetWidth(f:GetWidth()-left-32);f.viewportHeight=f:GetHeight()-y-39
 f.status:ClearAllPoints();f.status:SetPoint("LEFT",f.connectControl,"RIGHT",8,0);f.status:SetWidth(math.max(60,f:GetWidth()-245));f.status:SetHeight(height)
 self:SizeResult()
 self.layingOut=nil;self:RefreshNavigation();self:RefreshStatus();if render then self:SaveWindowGeometry();if self.page then self:Render() end end
end
-- All content uses this compact row/grid contract; native fields and long notes
-- can increase their own section, without leaving fixed empty placeholders.
function RT:Section(title,height)
 self.sectionIndex=self.sectionIndex+1;local s=self.window.sections[self.sectionIndex]
 if not s then s=CreateFrame("Frame",nil,self.window.body);s:SetTemplate("Default");s:EnableMouse(false);s.title=s:CreateFontString(nil,"OVERLAY");W.Font(s.title);self.window.sections[self.sectionIndex]=s end
 s.plain=title=="";s:SetBackdropBorderColor(unpack(s.plain and {0,0,0,0} or self.gold));s:SetWidth(self.window.body:GetWidth()-2);s:SetHeight(height or 60);s.layoutRows={};s.manualHeight=nil
 at(s.title,s,9,-4);s.title:SetWidth(s:GetWidth()-18);s.title:SetHeight(W:FontSize()+6);s.title:SetJustifyH("LEFT");s.title:SetText("|cffd7b56d"..title.."|r")
 at(s,self.window.body,0,-self.cursorY);s:Show();self.cursorY=self.cursorY+s:GetHeight()+9;return s
end
function RT:Place(frame,s,x,y)
 at(frame,s,x,y);s.manualHeight=math.max(s.manualHeight or 0,-y+frame:GetHeight()+8);return frame
end
function RT:Cell(s,col,row,f,columns)
 columns=columns or 2;s.layoutRows[#s.layoutRows+1]={frame=f,row=row,col=col,columns=columns};return f
end
function RT:Field(s,col,row,label,key,default)
 local d=self.runtime.drafts[self.page];if d[key]==nil then d[key]=default or "" end
 return self:Cell(s,col,row,W:Input(s,label,d[key],function(value) d[key]=value end,(s:GetWidth()-27)/2))
end
function RT:Choice(s,col,row,label,key,options,default)
 local d=self.runtime.drafts[self.page];if d[key]==nil then d[key]=default end
 return self:Cell(s,col,row,W:Select(s,label,options,d[key],function(value) d[key]=value end,(s:GetWidth()-27)/2))
end
function RT:Control(s,col,row,text,callback)
 return self:Cell(s,col,row,W:Button(s,text,callback,math.min(210,(s:GetWidth()-27)/2),self:UseTargetMode() and self.runtime.targetScope=="self"))
end
function RT:Note(s,row,text)
 local f=W:Label(s,text,s:GetWidth()-18,W:FontSize()+8);f:SetHeight(math.max(W:FontSize()+8,f.text:GetStringHeight()+3));return self:Cell(s,1,row,f,1)
end
function RT:ReflowSections()
 local cursor=0
 for i=1,self.sectionIndex do
  local s=self.window.sections[i];local heights={};local max=0
  for _,c in ipairs(s.layoutRows) do heights[c.row]=math.max(heights[c.row] or 0,c.frame:GetHeight());max=math.max(max,c.row) end
    local y=s.plain and 0 or W:FontSize()+14
  for row=1,max do local h=heights[row]
   if h then for _,c in ipairs(s.layoutRows) do if c.row==row then local width=(s:GetWidth()-18-(c.columns-1)*9)/c.columns;c.frame:SetWidth(c.frame.kind=="button" and math.min(210,width) or width);local offset=(c.frame.kind=="button" or c.frame.align=="bottom") and math.max(0,h-c.frame:GetHeight()) or 0;at(c.frame,s,9+(c.col-1)*(width+9),-y-offset);if c.frame.edit then W:SyncInput(c.frame) end end end;y=y+h+7 end
  end
  s:SetHeight(math.max(y+2,s.manualHeight or 0));at(s,self.window.body,0,-cursor);cursor=cursor+s:GetHeight()+9
 end
 self.cursorY=cursor
end
function RT:Render(page)
 if InCombatLockdown() then self.pendingRender=page or self.page;return end
 self:CreateWindow();self.rendering=true
 if page then
  if page~=self.page then self.runtime.uiError=nil;self.runtime.uiErrorScope=nil end
  if page=="playerbots" then self.uiModule="bots";self.uiPage=self.runtime.drafts.playerbots and self.runtime.drafts.playerbots.panel or "roster"
  elseif page=="fastforward" then self.uiModule="ff";self.uiPage=self.runtime.drafts.fastforward and self.runtime.drafts.fastforward.mode or "apply"
  elseif page=="dungeonmaster" then self.uiModule="dm";self.uiPage=self.runtime.drafts.dungeonmaster and self.runtime.drafts.dungeonmaster.tab or "player"
  elseif page=="native" and self.runtime.nativeOrigin and self.runtime.nativeOrigin.module then self.uiModule=self.runtime.nativeOrigin.module;self.uiPage=self.runtime.nativeOrigin.page
  elseif legacy[page] then self.uiModule=legacy[page][1];self.uiPage=legacy[page][2]
  elseif page=="quick" then self.uiModule="gm";self.uiPage="quick" end
  self.page=page
 end
 self.page=self.page or "playerbots";self.uiModule=self.uiModule or "bots";self.uiPage=self.uiPage or "roster"
 self.Access:RefreshVisibleCapabilities()
 self.runtime.drafts[self.page]=self.runtime.drafts[self.page] or {}
 if not self:PageAvailable(self.uiModule,self.uiPage) then
  if self:HoldAccessView(self.uiModule,self.uiPage,page~=nil) then self.rendering=nil;return end
  local module,leaf=self:AvailableFallback();self.rendering=nil;self:Navigate(module,leaf,true);return
 end
 if self.runtime.accessResume and self.runtime.accessResume.module==self.uiModule and self.runtime.accessResume.page==self.uiPage then self:CancelAccessView() end
 if self.ClearSensitiveDrafts then self:ClearSensitiveDrafts() end
 W:ReleaseAll();for _,s in ipairs(self.window.sections) do s:Hide() end
 self.window.review:Hide();self.reviewOperation=nil;self.reviewLocal=nil
 for _,key in ipairs({"ffApply","ffChoice","ffClassNote","ffJobSummary","teamSummary","botSummary","specSummary","specChoice","specApply","inspectSummary","professionProgress"}) do self.window[key]=nil end
 self.sectionIndex=0;self.cursorY=0
 self:RefreshWindowStrings();self:LayoutWindow(false)
 if self.page=="overview" then self:RenderAvailability()
 elseif self.page=="history" then self:RenderHistory()
 elseif self.page=="catalog" then self:RenderNativeCatalog()
 elseif self.page=="native" then self:RenderNativeForm()
 elseif self.page=="playerbots" then self:RenderPlayerbots()
 elseif self.page=="fastforward" then self:RenderFastForward()
 elseif self.page=="dungeonmaster" then self:RenderDungeonMaster()
 elseif self.page=="instancetools" then self:RenderGossip("instancetools")
 elseif self.page=="treasure" then self:RenderTreasure()
 elseif self.page=="rights" then self:RenderModuleRights()
 else self:RenderGM() end
 self:ReflowSections();self.window.body:SetHeight(math.max(1,self.cursorY));self.window.scroll:SetVerticalScroll(0);self:RefreshNavigation();self:RefreshStatus();self.rendering=nil
end
function RT:Open(page)
 if InCombatLockdown() then self.pendingPage=page or self.page;return end
 if not self.initialized then return end
 if self.Access.lastProbeAt and GetTime()-self.Access.lastProbeAt>self.Access.ttl and not self.Broker.active then self:ProbeModules() end
 self.runtime.viewEpoch=(self.runtime.viewEpoch or 0)+1
 self:CreateWindow();self.window:Show()
 self.Access:ViewOpened()
 self.Admin:Resume()
 if page then
  self:Render(page)
 elseif not self.page then
  local module=self.db.ui.lastModule;local leaf=self.db.ui.lastPage
  if not module or not self:PageAvailable(module,leaf) then module,leaf=self:AvailableFallback() end
  self:Navigate(module,leaf)
 else self:Render() end
end
