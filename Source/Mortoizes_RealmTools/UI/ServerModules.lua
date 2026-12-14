local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local DM=RT.modules.dungeonmaster
function RT:RenderGossip(module)
 local snapshot=self.Gossip.snapshot
 if not snapshot or snapshot.module~=module then self:Note(self:Section(self:Text("gossip_live")),1,self:Text(module=="dungeonmaster" and "gossip_dm_open" or "gossip_instance_open"));return end
 local s=self:Section(snapshot.name or self:Text("gossip_live"))
 local text=W:Label(s,snapshot.text,s:GetWidth()-18,100);text:SetHeight(math.min(96,math.max(W:RowHeight(),text.text:GetStringHeight()+4)));self:Place(text,s,9,-W:FontSize()-14)
 local y=-W:FontSize()-14-text:GetHeight()-7
 self:Place(W:Button(s,self:Text("r7_details"),function() self:ShowDetails(snapshot.text.."\n\n"..self:Text("gossip_note")) end,120),s,9,y);y=y-W:RowHeight()-8
 for _,option in ipairs(snapshot.options) do
  local b=W:Button(s,option.text,function() self:ReviewLocal(self:Text("gossip_review").."\n\n"..snapshot.text.."\n\n> "..option.text,function() local ok,err=self.Gossip:Select(snapshot,option.index);if not ok then self:ShowError(err) end end) end,s:GetWidth()-18)
  b:GetFontString():SetWordWrap(true);b:GetFontString():SetWidth(s:GetWidth()-34);local h=math.max(W:RowHeight(),b:GetFontString():GetStringHeight()+10);b:SetHeight(h);self:Place(b,s,9,y);y=y-h-5
 end
end
function RT:RenderDungeonMaster()
 local d=self.runtime.drafts.dungeonmaster;local tab=d.tab or "player"
 local access=DM.access
 if access then
  local key=access.moduleState=="disabled" and "r11_disabled" or access.moduleState~="enabled" and "r11_not_ready" or access.ownAccess and "r11_own_access" or access.groupCoverage and "r11_guest" or "r11_no_access"
  self:Note(self:Section(self:Text("r11_own_access")),1,self:Text(key))
 end
 if tab=="npc" then self:RenderGossip("dungeonmaster");return end
 if tab=="player" then
  local s=self:Section(self:Text("r10_dm_current"))
  self:ActionControl(s,1,1,self:Text("dm_in"),"dm.in",{});self:ActionControl(s,2,1,self:Text("dm_out"),"dm.out",{})
  self:ActionControl(s,1,2,self:Text("dm_leave"),"dm.leave",{});self:Control(s,2,2,self:Text("r10_dm_npc"),function() self:Navigate("dm","npc") end)
  self:Note(s,3,self:Text("dm_activity_note"))
  if DM.lastOwn and DM.lastOwn.identity==self:Identity() then
   local observed=self:Section(self:Text("r10_dm_observed"));self:Note(observed,1,DM.lastOwn.text)
  elseif DM.lastGossip and DM.npcIdentity==self:Identity() then self:Note(self:Section(self:Text("r10_dm_observed")),1,DM.lastGossip.text) end
  return
 end
 if tab=="start" then
  local s=self:Section(self:Text("r10_dm_expedition"))
  local mode=self:Choice(s,1,1,self:Text("mode"),"mode",{{0,"Party 5"},{1,"Raid 10"},{2,"Raid 25"}},0);local tier=self:Choice(s,2,1,self:Text("tier"),"tier",{{0,"Normal"},{1,"Heroic"},{2,"Mythic"}},0)
  mode.callback=function(value) d.mode=value;self:Render() end;tier.callback=function(value) d.tier=value;self:Render() end
  self:Note(s,2,self.window.name.edit:GetText().." · "..({[0]="Party 5",[1]="Raid 10",[2]="Raid 25"})[d.mode].." · "..({[0]="Normal",[1]="Heroic",[2]="Mythic"})[d.tier])
  self:Control(s,2,3,self:Text("start"),function() self:Perform("dm.start",d) end)
 elseif tab=="rogue" then
  local s=self:Section("Roguelike");local profile=self.DungeonMasterProfile
  if d.customIDs then self:Field(s,1,1,"Difficulty ID","difficulty",1);self:Field(s,2,1,"Theme ID","theme",0)
  else
   local difficulties={};for _,r in ipairs(profile.difficulties) do difficulties[#difficulties+1]={r[1],r[2].." · "..r[3].."-"..r[4]} end
   local themes={{0,self:Text("r10_dm_random")}};for _,r in ipairs(profile.themes) do themes[#themes+1]=r end
   local function contains(options,value) for _,v in ipairs(options) do if value==v[1] then return true end end end
   if not contains(difficulties,d.difficulty) then d.difficulty=1 end;if not contains(themes,d.theme) then d.theme=0 end
   self:Choice(s,1,1,self:Text("r10_dm_difficulty"),"difficulty",difficulties,1);self:Choice(s,2,1,self:Text("r10_dm_theme"),"theme",themes,0)
  end
  self:Control(s,2,2,self:Text("start"),function() self:Perform("dm.rogue",d) end)
  local info=self:Section(self:Text("r10_dm_profile"));self:Note(info,1,self:Text("r10_dm_profile_note"));self:Note(info,2,self:Text("r10_dm_scaling"))
  self:Cell(info,1,3,W:Check(info,self:Text("r10_dm_custom"),d.customIDs,function(on) d.customIDs=on;self:Render() end,info:GetWidth()-18))
 else
  d.gmTask=d.gmTask or "travel"
  local tasks={}
  for _,v in ipairs({{"travel",self:Text("dm_admin"),{"dm.travel"}},{"session",self:Text("session"),{"dm.inspect","dm.gear","dm.end"}},{"global",self:Text("dm_global"),{"dm.status","dm.list"}},{"admin",self:Text("r7_admin"),{"dm.clearcooldown","dm.reload"}}}) do
   for _,id in ipairs(v[3]) do if self.Access:Allowed(id) then tasks[#tasks+1]=v;break end end
  end
  if #tasks==0 then return end
  local valid=false;for _,v in ipairs(tasks) do if v[1]==d.gmTask then valid=true end end;if not valid then d.gmTask=tasks[1][1] end
  self:Strip(tasks,d.gmTask,function(value) d.gmTask=value;self:Render() end)
  local s=self:Section(self:Text("dm_admin"))
  if d.gmTask=="travel" then
   self:ActionControl(s,1,1,self:Text("dm_travel_in"),"dm.travel",{direction="in"});self:ActionControl(s,2,1,self:Text("dm_travel_out"),"dm.travel",{direction="out"})
  elseif d.gmTask=="session" then
   if self.Access:Allowed("dm.inspect") or self.Access:Allowed("dm.end") then self:Field(s,1,1,"Session ID","session","") end
   self:ActionControl(s,2,1,self:Text("inspect"),"dm.inspect",{},function() self:RunRead("dm.inspect",d) end)
   self:ActionControl(s,1,2,self:Text("dm_gear"),"dm.gear",{},function() self:RunRead("dm.gear",{name=self.window.name.edit:GetText()}) end);self:ActionControl(s,2,2,self:Text("r10_dm_end_exact"),"dm.end",{},function() self:Perform("dm.end",d) end)
   self:Note(s,3,self:Text("r10_dm_count_note"))
  elseif d.gmTask=="global" then
   self:ActionControl(s,1,1,self:Text("status"),"dm.status",{},function() self:RunRead("dm.status",{}) end);self:ActionControl(s,2,1,self:Text("session_count"),"dm.list",{},function() self:RunRead("dm.list",{}) end)
   self:Note(s,2,self:Text("r10_dm_count_note"));if DM.globalStatus then self:Control(s,1,3,self:Text("r7_details"),function() self:ShowDetails(DM.globalStatus.text) end) end
  else
   if self.Access:Allowed("dm.clearcooldown") then self:Note(s,1,self:Text("r10_dm_cooldown_scope"));self:ActionControl(s,1,2,self:Text("dm_cooldown"),"dm.clearcooldown",{}) end
   if self.Access:Allowed("dm.reload") then local config=self:Section(self:Text("r10_dm_profile"));self:ActionControl(config,1,1,self:Text("dm_reload"),"dm.reload",{}) end
  end
 end
 if self.runtime.gmMode and (tab=="start" or tab=="rogue") then self:Note(self:Section("GM"),1,self:Text("r10_dm_gm_warning")) end
end
function RT:RenderTreasure()
 local s=self:Section("Treasure");local d=self.runtime.drafts.treasure
 local routes={{"treasure list","List"},{"treasure tp","Teleport"},{"treasure add","Add"},{"treasure additem","Add Item"},{"treasure remove",self:Text("remove")}}
 for i,row in ipairs(routes) do local id=self.Native.byCommand[row[1]];if self.Access:Native(self.Native.byId[id]) then self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,row[2],function() self:OpenNative(id) end) end end
 self:Control(s,2,3,self:Text("r7_details"),function() self:ShowDetails(self:Text("treasure_note")) end)
end
