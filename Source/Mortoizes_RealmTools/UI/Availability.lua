local _,ns=...
local RT=ns.RT;local A=RT.Access
local groups={
 quick={"gm.revive","gm.appear","gm.summon","gm.pinfo"},
 character={"gm.level","gm.level_delta","gm.talentpoints","gm.reset_talents","gm.money"},
 items={"gm.lookup_item","gm.item"},
 skills={"gm.setskill","gm.recipes","gm.crafts","gm.profession_rank","gm.maxskill"}
}
local function any(actions) for _,id in ipairs(actions) do if A:Allowed(id) then return true end end;return false end
function A:Staff()
 return self:Rank(1) or self:Feature("gm.mode") or any({"gm.revive","gm.money","gm.item","gm.setskill"})
end
function RT:PageAvailable(module,page)
 if module=="core" or module=="history" then return true end
 if module=="gm" then
  if groups[page] then return any(groups[page]) end
  if page=="rights" then return A:Feature("access.manage") end
  if page=="native" then return A:Staff() and A:Native(self.Native.byId[self.runtime.nativeSelected]) end
  if not A:Staff() then return false end
  local area=self.NativeAreas[page]
  for _,row in ipairs(self.NativeIndex) do if (not area or area[row.command:match("^(%S+)")]) and A:Native(row) then return true end end
  return false
 end
 if module=="bots" then
  if page=="catalog" or page=="adminDetail" then return A:Feature("pb.admin") end
  if page=="accounts" then return A:Use("playerbots") and A:Command("playerbots account linkedaccounts") end
  if page=="inspect" then return A:Feature("pb.control") and self.InspectAdapter:Owner()~=nil end
  if page=="invite" then return A:Feature("pb.control") and self.modules.playerbots:InviteOwner()~=nil end
  return A:Feature("pb.control")
 end
 if module=="ff" then
  return A:Allowed(({apply="ff.apply",reserve="ff.reserve",jobs="ff.list"})[page] or "ff.list")
 end
 if module=="dm" then
  if page=="player" then return A:Feature("dm.player") end
  if page=="npc" then return A:Feature("dm.player") or self.Gossip.snapshot and self.Gossip.snapshot.module=="dungeonmaster" end
  if page=="start" or page=="rogue" then return A:Allowed(page=="start" and "dm.start" or "dm.rogue") end
  return any({"dm.travel","dm.inspect","dm.gear","dm.status","dm.list","dm.clearcooldown","dm.reload","dm.end"})
 end
 if module=="more" then
  if page=="modules" then return true end
  if page=="instances" then return A:Module("instancetools") end
  return A:Module("treasure") and A:Command("treasure list")
 end
 return false
end
function RT:ModuleAvailable(module)
 for _,row in ipairs(self.uiMenus[module] or {}) do
  if not (module=="more" and row[1]=="modules") and self:PageAvailable(module,row[1]) then return true end
 end
 return false
end
function RT:AvailableFallback()
 for _,module in ipairs({"gm","bots","ff","dm","more"}) do
  if self:ModuleAvailable(module) then for _,row in ipairs(self.uiMenus[module]) do if self:PageAvailable(module,row[1]) then return module,row[1] end end end
 end
 return "core","modules"
end
function RT:CancelAccessView()
 self.runtime.accessResume=nil
 if self.window and self.window.accessWait then self.window.accessWait:Hide() end
end
function RT:ShowAccessWait()
 local f=self.window
 if not f.accessWait then
  local mask=CreateFrame("Frame",nil,f);f.accessWait=mask
  mask:SetAllPoints(f.scroll);mask:SetTemplate("Default");mask:SetFrameLevel(f.scroll:GetFrameLevel()+50);mask:EnableMouse(true)
  mask:SetBackdropBorderColor(unpack(self.gold))
  mask.text=mask:CreateFontString(nil,"OVERLAY");self.Widgets.Font(mask.text)
  mask.text:SetPoint("TOPLEFT",12,-15);mask.text:SetJustifyH("LEFT");mask.text:SetWordWrap(true)
 end
 local id=self.uiModule=="bots" and "playerbots" or self.uiModule=="dm" and "dungeonmaster"
 local code=id and A:Diagnostic(id)
 f.accessWait.text:SetText(self:Text(code=="initializing" and A.readyRecovery and "recovery_initializing_wait" or "recovery_checking"))
 f.accessWait.text:SetWidth(math.max(120,f.scroll:GetWidth()-24));f.accessWait.text:SetHeight(f.accessWait.text:GetStringHeight()+6)
 f.accessWait:Show();self:RefreshStatus()
end
function RT:HoldAccessView(module,page,explicit)
 local refresh=A:NeedsViewRefresh(module)
 local initializing=(module=="bots" or module=="dm") and A.readyRecovery and A:Diagnostic(module=="bots" and "playerbots" or "dungeonmaster")=="initializing"
 if not refresh and not initializing then return false end
 local ticket=self.runtime.accessResume
 if not ticket or explicit then
  self.runtime.accessResume={identity=self:Identity(),epoch=self.runtime.viewEpoch,module=module,page=page}
 end
 if refresh then A:RequestViewRefresh() end
 self:ShowAccessWait();return true
end
function RT:AccessRefreshComplete(code)
 local ticket=self.runtime.accessResume
 if not ticket then return end
 if code=="complete" and not self:PageAvailable(ticket.module,ticket.page) and A.readyRecovery and
  (ticket.module=="bots" or ticket.module=="dm") and A:Diagnostic(ticket.module=="bots" and "playerbots" or "dungeonmaster")=="initializing" then self:ShowAccessWait();return end
 self:CancelAccessView()
 if ticket.identity~=self:Identity() or ticket.epoch~=self.runtime.viewEpoch or not self.window or not self.window:IsShown() then return end
 if code=="complete" and self:PageAvailable(ticket.module,ticket.page) then
  if self.uiModule==ticket.module and self.uiPage==ticket.page then self:RequestRender()
  else self:Navigate(ticket.module,ticket.page) end
 elseif not self:PageAvailable(self.uiModule,self.uiPage) then
  local module,page=self:AvailableFallback();self:Navigate(module,page,true)
 end
end
function RT:ShowAccessDiagnostics()
 local f=self.accessDiagnostics;local W=self.Widgets
 if not f then
  f=CreateFrame("Frame","RealmToolsAccessDiagnostics",self.window);self.accessDiagnostics=f
  f:SetTemplate("Default");f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetPoint("CENTER");f:EnableMouse(true);f:SetClampedToScreen(true)
  f.input=W:Input(f,self:Text("recovery_copy_hint"),"",nil,540);f.input:SetPoint("TOPLEFT",12,-12);f.input.customInputHeight=230;f.input.tooltip=self:Text("recovery_copy_note")
  f.input.edit:SetMultiLine(true);f.input.edit:SetMaxLetters(4096);W:Persist()
  f.input.edit:SetScript("OnTextChanged",function(edit,user) if user then edit:SetText(f.value or "");edit:HighlightText() end end)
  local close=W:Button(f,self:Text("r10_close"),function() f:Hide() end,120);close:SetPoint("BOTTOMRIGHT",-12,12);W:Persist()
  f:SetScript("OnHide",function() f.value=nil;f.input.edit:SetText("");f.input.edit:ClearFocus();f.input.paint(true) end)
  tinsert(UISpecialFrames,"RealmToolsAccessDiagnostics")
 end
 local width=math.max(280,math.min(580,UIParent:GetWidth()-32));f:SetSize(width,300)
 f.input:SetWidth(width-24);f.input:SetHeight(230);W:SyncInput(f.input)
 f.value=A:DiagnosticText();f.input.edit:SetText(f.value);f:Show();f.input.edit:SetFocus();f.input.edit:HighlightText()
end
function RT:RefreshAccessUI()
 if not A:Feature("pb.control") then
  if self.botbar then self.botbar:Hide() end
  local pb=self.modules.playerbots
  if pb.controlRun then pb:StopControls() end
 end
 if self.window and self.window:IsShown() then
  for _,widget in ipairs(self.Widgets.active) do
   if widget.accessAction then if A:Allowed(widget.accessAction,widget.accessArgs) then widget:Show() else widget:Hide() end end
  end
  if self.runtime.accessFallback and not self.runtime.accessResume and not InCombatLockdown() then
   local module,page=self:AvailableFallback()
   if module~="core" then self:Navigate(module,page);return end
  end
 end
 self:Changed()
 if self.window and self.window:IsShown() and not self.rendering then self:RequestRender() end
end
function RT:ActionControl(s,col,row,label,id,args,callback)
 if not A:Allowed(id,args) then return nil end
 local b=self:Control(s,col,row,label,callback or function() self:Perform(id,args or {}) end)
 b.accessAction=id;b.accessArgs=args;return b
end
function RT:RenderAvailability()
 local W=self.Widgets
 local s=self:Section(self:Text("r12_available_tools"))
 self:Note(s,1,self:Text((self.Broker.active or #self.Broker.queue>0 or A:RecoveryWork() or not A.lastProbeAt) and "r12_checking" or "r12_no_tools"))
 self:Control(s,1,2,self:Text("check"),function() self:CheckConnection() end)
 self:Control(s,2,2,self:Text("help"),function() self:OpenHelp() end)
 self:Note(s,3,A:DiagnosticText())
 self:Control(s,1,4,self:Text("recovery_diagnostics"),function() self:ShowAccessDiagnostics() end)
end
