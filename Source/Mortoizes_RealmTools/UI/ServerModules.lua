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
 if tab=="npc" then self:RenderGossip("dungeonmaster");return end
 if tab~="gm" then
  local s=self:Section(self:Text("dm_player"));self:Control(s,1,1,self:Text("dm_in"),function() self:Review("dm.in",{}) end);self:Control(s,2,1,self:Text("dm_out"),function() self:Review("dm.out",{}) end)
  self:Control(s,1,2,self:Text("dm_leave"),function() self:Review("dm.leave",{}) end);self:Control(s,2,2,self:Text("gossip_live"),function() self:Navigate("dm","npc") end)
  local allowed=DM:TeamChangeAllowed();self:Note(s,3,self:Text(not allowed and "team_dm_active" or "dm_activity_note"));return
 end
 if not self.db.gmView then self:ShowError("r7_gm_view_required");return end
 d.gmTask=d.gmTask or "travel"
 self:Strip({{"travel",self:Text("dm_admin")},{"session",self:Text("session")},{"global",self:Text("dm_global")},{"start",self:Text("start")},{"rogue","Roguelike"},{"admin",self:Text("r7_admin")}},d.gmTask,function(value) d.gmTask=value;self:Render() end)
 local s=self:Section(self:Text("dm_admin"))
 if d.gmTask=="travel" then self:Control(s,1,1,self:Text("dm_travel_in"),function() self:Review("dm.travel",{direction="in"}) end);self:Control(s,2,1,self:Text("dm_travel_out"),function() self:Review("dm.travel",{direction="out"}) end)
 elseif d.gmTask=="session" then
  self:Field(s,1,1,self:Text("session"),"session","");self:Control(s,2,1,self:Text("inspect"),function() self:RunRead("dm.inspect",d) end)
  self:Control(s,1,2,self:Text("dm_gear"),function() self:RunRead("dm.gear",{name=self.window.name.edit:GetText()}) end);self:Control(s,2,2,self:Text("session_end"),function() self:Review("dm.end",d) end)
 elseif d.gmTask=="global" then
  self:Control(s,1,1,self:Text("status"),function() self:RunRead("dm.status",{}) end);self:Control(s,2,1,self:Text("session_count"),function() self:RunRead("dm.list",{}) end)
  self:Note(s,2,self:Text("dm_global_note"));if DM.globalStatus then self:Control(s,1,3,self:Text("r7_details"),function() self:ShowDetails(DM.globalStatus.text) end) end
 elseif d.gmTask=="start" then
  self:Choice(s,1,1,self:Text("mode"),"mode",{{0,"Party 5"},{1,"Raid 10"},{2,"Raid 25"}},0);self:Choice(s,2,1,self:Text("tier"),"tier",{{0,"Normal"},{1,"Heroic"},{2,"Mythic"}},0)
  self:Control(s,2,2,self:Text("start"),function() self:Review("dm.start",d) end)
 elseif d.gmTask=="rogue" then
  self:Field(s,1,1,"Difficulty ID","difficulty",1);self:Field(s,2,1,"Theme ID","theme",1);self:Control(s,2,2,"Roguelike",function() self:Review("dm.rogue",d) end)
 else self:Control(s,1,1,self:Text("dm_cooldown"),function() self:Review("dm.clearcooldown",{}) end);self:Control(s,2,1,self:Text("dm_reload"),function() self:Review("dm.reload",{}) end) end
 self:Strip({{"routes",self:Text("dm_commands")}},nil,function() self.runtime.drafts.catalog={query="dm ",group="",offset=0};self:Open("catalog") end)
end
function RT:RenderTreasure()
 local s=self:Section("Treasure");local d=self.runtime.drafts.treasure
 local routes={{"treasure list","List"},{"treasure tp","Teleport"},{"treasure add","Add"},{"treasure additem","Add Item"},{"treasure remove",self:Text("remove")}}
 for i,row in ipairs(routes) do self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,row[2],function() self:OpenNative(self.Native.byCommand[row[1]]) end) end
 self:Control(s,2,3,self:Text("r7_details"),function() self:ShowDetails(self:Text("treasure_note")) end)
end
