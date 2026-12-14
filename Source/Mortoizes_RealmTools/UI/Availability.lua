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
function RT:RefreshAccessUI()
 if not A:Feature("pb.control") then
  if self.botbar then self.botbar:Hide() end
  local pb=self.modules.playerbots
  if pb.controlRun then pb:StopControls() end
 end
 if self.window and self.window:IsShown() then
  for _,widget in ipairs(self.Widgets.active) do
   if widget.accessAction and not A:Allowed(widget.accessAction,widget.accessArgs) then widget:Hide() end
  end
  if self.runtime.accessFallback and not InCombatLockdown() then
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
 self:Note(s,1,self:Text((self.Broker.active or #self.Broker.queue>0 or not A.lastProbeAt) and "r12_checking" or "r12_no_tools"))
 self:Control(s,1,2,self:Text("check"),function() self:CheckConnection() end)
 self:Control(s,2,2,self:Text("help"),function() self:OpenHelp() end)
 for _,id in ipairs({"playerbots","fastforward","dungeonmaster","treasure","instancetools"}) do
  if A:Module(id) then self:Note(s,#s.layoutRows+2,self:Text(id).." · "..self:Text("present")) end
 end
end
