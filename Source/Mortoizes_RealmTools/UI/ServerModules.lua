local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local DM=RT.modules.dungeonmaster
local function anchor(frame,parent,x,y) frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);return frame end
function RT:RenderGossip(module)
    local snapshot=self.Gossip.snapshot
    if not snapshot or snapshot.module~=module then
        self:Note(self:Section(self:Text("gossip_live"),165),1,self:Text(module=="dungeonmaster" and "gossip_dm_open" or "gossip_instance_open"));return
    end
    local width=self.window.body:GetWidth()-36
    local s=self:Section(snapshot.name or self:Text("gossip_live"),150)
    local text=anchor(W:Label(s,snapshot.text,width,100),s,14,-34)
    local height=math.max(60,text.text:GetStringHeight()+8);text:SetHeight(height)
    s:SetHeight(height+48);self.cursorY=self.cursorY+height+48-150
    local list=self:Section(self:Text("gossip_choices"),50);local y=34
    for _,option in ipairs(snapshot.options) do
        local b=anchor(W:Button(list,option.text,function()
            self:ReviewLocal(self:Text("gossip_review").."\n\n"..snapshot.text.."\n\n> "..option.text,function()
                local ok,err=self.Gossip:Select(snapshot,option.index);if not ok then self:ShowError(err) end
            end)
        end,list:GetWidth()-28),list,14,-y)
        local label=b:GetFontString();label:SetWidth(list:GetWidth()-48);label:SetWordWrap(true)
        local h=math.max(32,label:GetStringHeight()+12);b:SetHeight(h);y=y+h+8
    end
    local h=y+12;list:SetHeight(h);self.cursorY=self.cursorY+h-50
    self:Note(self:Section(self:Text("scope"),165),1,self:Text("gossip_note"))
end
function RT:RenderDungeonMaster()
    local draft=self.runtime.drafts.dungeonmaster
    local tabs=self:Section(self:Text("dungeonmaster"),85)
    self:Control(tabs,1,1,self:Text("dm_player"),function() draft.tab="player";self:Render() end)
    self:Control(tabs,2,1,self:Text("dm_admin"),function() draft.tab="gm";self:Render() end)
    if draft.tab~="gm" then
        local s=self:Section(self:Text("dm_player"),230)
        for i,id in ipairs({"in","out","leave"}) do self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,self:Text("dm_"..id),function() self:Review("dm."..id,{}) end) end
        self:Note(s,3,self:Text("dm_activity_note"))
        local known=DM:TeamChangeAllowed()
        if not known then self:Note(self:Section(self:Text("status"),165),1,self:Text("team_dm_active")) end
        self:RenderGossip("dungeonmaster");return
    end
    local function run(action,args) self:Review(action,args or draft) end
    local s=self:Section(self:Text("dm_global"),165)
    self:Control(s,1,1,self:Text("status"),function()
        local op,err=self:Run("dm.status",{},function() if self.window:IsShown() and self.page=="dungeonmaster" then self:Render() end end)
        if not op then self:ShowError(err) end
    end)
    self:Control(s,2,1,self:Text("session_count"),function() local op,err=self:Run("dm.list",{});if not op then self:ShowError(err) end end)
    self:Note(s,2,self:Text("dm_global_note"))
    if DM.globalStatus then
        local result=self:Section(self:Text("dm_global"),120)
        local text=anchor(W:Label(result,DM.globalStatus.text,result:GetWidth()-28,100),result,14,-34)
        local h=math.max(60,text.text:GetStringHeight()+8);text:SetHeight(h);result:SetHeight(h+48);self.cursorY=self.cursorY+h+48-120
    end
    local inspect=self:Section(self:Text("inspect"),165)
    self:Field(inspect,1,1,self:Text("session"),"session","")
    self:Control(inspect,2,1,self:Text("inspect"),function() local op,err=self:Run("dm.inspect",draft);if not op then self:ShowError(err) end end)
    self:Control(inspect,1,2,self:Text("dm_gear"),function() local op,err=self:Run("dm.gear",{name=self.window.name.edit:GetText()});if not op then self:ShowError(err) end end)
    local travel=self:Section(self:Text("dm_admin"),295)
    self:Control(travel,1,1,self:Text("dm_travel_in"),function() run("dm.travel",{name=self.window.name.edit:GetText(),direction="in"}) end)
    self:Control(travel,2,1,self:Text("dm_travel_out"),function() run("dm.travel",{name=self.window.name.edit:GetText(),direction="out"}) end)
    self:Choice(travel,1,2,self:Text("mode"),"mode",{{0,"Party 5"},{1,"Raid 10"},{2,"Raid 25"}},0)
    self:Choice(travel,2,2,self:Text("tier"),"tier",{{0,"Normal"},{1,"Heroic"},{2,"Mythic"}},0)
    self:Control(travel,1,3,self:Text("start"),function() run("dm.start") end)
    self:Control(travel,2,3,self:Text("session_end"),function() run("dm.end") end)
    self:Control(travel,1,4,self:Text("dm_cooldown"),function() run("dm.clearcooldown",{}) end)
    self:Control(travel,2,4,self:Text("dm_reload"),function() run("dm.reload",{}) end)
    local rogue=self:Section(self:Text("rogue_sessions"),165)
    self:Field(rogue,1,1,"Difficulty ID","difficulty",1);self:Field(rogue,2,1,"Theme ID","theme",1)
    self:Control(rogue,1,2,"Roguelike",function() run("dm.rogue") end)
    self:Control(rogue,2,2,self:Text("dm_commands"),function() self.runtime.drafts.catalog={query="dm ",group="",offset=0};self:Render("catalog") end)
end
function RT:RenderTreasure()
    self:Note(self:Section("Treasure",165),1,self:Text("treasure_note"))
    local s=self:Section(self:Text("catalog"),230)
    for i,command in ipairs({"treasure list","treasure tp","treasure add","treasure additem","treasure remove"}) do
        self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,command,function() self:OpenNative(self.Native.byCommand[command]) end)
    end
end
