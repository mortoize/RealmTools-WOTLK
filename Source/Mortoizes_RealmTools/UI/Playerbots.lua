local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local PB=RT.modules.playerbots
local function anchor(frame,parent,x,y) frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);return frame end
function RT:RenderPlayerbots()
    local draft=self.runtime.drafts.playerbots;local options={}
    local tabs=self:Section(self:Text("playerbots"),100)
    local panel=self:Choice(tabs,1,1,self:Text("view"),"panel",{{"control",self:Text("bot_controls")},{"roster",self:Text("roster")},{"team",self:Text("comp_control")},{"advanced",self:Text("bot_advanced")},{"inspect","InspectData / GearLens"},{"invite",self:Text("bot_invite")},{"world",self:Text("bot_world")}},"control")
    panel.callback=function(value) draft.panel=value;self:Render() end
    if draft.panel=="control" or draft.panel=="advanced" then
        local classes={};for _,c in ipairs(PB.classes) do classes[#classes+1]={c,PB.classNames[c]} end
        self:Choice(tabs,1,2,self:Text("bot_class_scope"),"class",classes,"paladin");tabs:SetHeight(165);self.cursorY=self.cursorY+65
    end
    self:Control(tabs,2,1,self:Text("roster"),function()
        local op,err=PB:ReadRoster(function() if self.window:IsShown() and self.page=="playerbots" then self:Render() end end)
        if not op then self:ShowError(err) end
    end)
    if draft.panel=="team" then self:RenderTeamBuilder(draft);return end
    if draft.panel=="inspect" then self:RenderInspectAdapter();return end
    if draft.panel=="world" then self:RenderWorldBots();return end
    if draft.panel~="roster" then self:RenderBotControls(draft,draft.panel);return end
    for _,c in ipairs(PB.classes) do options[#options+1]={c,PB.classNames[c]} end
    local s=self:Section(self:Text("playerbots"),165)
    self:Choice(s,1,1,"Class","class",options,"paladin")
    self:Control(s,2,1,self:Text("add_class"),function() self:Review("bots.addclass",draft) end)
    self:Control(s,1,2,self:Text("add_name"),function() self:Review("bots.add",{}) end)
    self:Control(s,2,2,self:Text("remove_name"),function() self:Review("bots.remove",{}) end)
    local roster=self:Section(self:Text("roster"),165)
    self:Control(roster,1,1,self:Text("roster"),function()
        local op,err=PB:ReadRoster(function() if self.window:IsShown() and self.page=="playerbots" then self:Render() end end)
        if not op then self:ShowError(err) end
    end)
    self:Note(roster,2,self:Text("team_roster_note"))
    local records={};for _,row in pairs(PB.records or {}) do records[#records+1]=row end
    table.sort(records,function(a,b) return a.name<b.name end)
    if #records>0 then
        local offset=tonumber(draft.botOffset) or 0;if offset>=#records then offset=0 end
        local list=self:Section(self:Text("roster").." ("..#records..")",math.min(10,#records-offset)*36+100)
        for i=1,math.min(10,#records-offset) do
            local row=records[offset+i]
            anchor(W:Button(list,row.name.." · "..PB.classNames[row.class].." · "..(PB.rosterValid and (row.online and self:Text("present") or self:Text("bot_offline")) or self:Text("unknown")),function() self.window.name.edit:SetText(row.name) end,list:GetWidth()-28),list,14,-34-(i-1)*36)
        end
        local y=-40-math.min(10,#records-offset)*36;local width=(list:GetWidth()-42)/2
        anchor(W:Button(list,"<-",function() draft.botOffset=math.max(0,offset-10);self:Render() end,width),list,14,y)
        anchor(W:Button(list,"->",function() if offset+10<#records then draft.botOffset=offset+10;self:Render() end end,width),list,width+28,y)
    end
end
function RT:RenderWorldBots()
    self:Note(self:Section(self:Text("bot_world"),165),1,self:Text("bot_world_note"))
    local routes={"playerbots rndbot","playerbots bot","playerbots account setKey","playerbots account link","playerbots account unlink","playerbots inspect","playerbots gtask","playerbots pmon","playerbots debug bg"}
    local s=self:Section(self:Text("catalog"),65+math.ceil(#routes/2)*65)
    for i,command in ipairs(routes) do self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,command,function() self:OpenNative(self.Native.byCommand[command]) end) end
end
function RT:RenderTeamBuilder(draft)
    local profileOptions={};for _,p in ipairs(PB.teamProfiles) do profileOptions[#profileOptions+1]={p.id,p.label} end
    local setup=self:Section(self:Text("comp_control"),230)
    local chooser=self:Choice(setup,1,1,self:Text("team_profile"),"profile",profileOptions,"party5")
    chooser.callback=function(value) draft.profile=value;draft.counts=nil;draft.roles=nil;draft.size=nil;PB.teamPlan=nil;self:Render() end
    self:Control(setup,2,1,self:Text("team_suggest"),function()
        local counts,roles,size=PB:DefaultRecipe(draft.profile,draft.memberRoles)
        if not counts then self:ShowError(roles);return end
        draft.counts=counts;draft.roles=roles;draft.size=size;PB.teamPlan=nil;self:Render()
    end)
    self:Note(setup,2,self:Text("team_note"))
    self:Note(setup,3,self:Text("team_preserve"))
    if self.db.teamRecovery then
        local recovery=self:Section(self:Text("team_recovery_required"),165)
        self:Control(recovery,1,1,self:Text("team_readback"),function() local op,errorCode=PB:RecoverTeam();if not op then self:ShowError(errorCode) end end)
        self:Control(recovery,2,1,self:Text("team_forget"),function() self:ReviewLocal(self:Text("team_forget_warning"),function() PB:ForgetTeamRecovery();self:Render() end) end)
        self:Note(recovery,2,self:Text("team_forget_warning"))
    end
    local group,err=PB:GroupSnapshot()
    draft.memberRoles=draft.memberRoles or {}
    if not group then self:Note(self:Section(self:Text("roster"),100),1,self:Text(err));return end
    local members=self:Section(self:Text("team_existing").." ("..#group.rows..")",75+math.ceil(#group.rows/2)*65)
    for i,member in ipairs(group.rows) do
        local choices={{"unknown",self:Text("unknown")}}
        for _,role in ipairs({"tank","healer","dps"}) do if PB.teamSpecs[member.class][role] then choices[#choices+1]={role,role=="tank" and "Tank" or role=="healer" and "Healer" or "DPS"} end end
        local width=(members:GetWidth()-42)/2
        anchor(W:Select(members,member.name.." · "..PB.classNames[member.class],choices,draft.memberRoles[member.guid] or "unknown",function(value)
            draft.memberRoles[member.guid]=value;PB.teamPlan=nil
        end,width),members,14+((i-1)%2)*(width+14),-32-math.floor((i-1)/2)*65)
    end
    if not draft.counts then return end
    local preparation=self:Section(self:Text("team_preparation"),230)
    local function preference(control,key) control.callback=function(value) draft[key]=value;PB.teamPlan=nil end end
    preference(self:Choice(preparation,1,1,self:Text("mode"),"teamFF",{{false,self:Text("team_preserve_mode")},{true,self:Text("team_ff_mode")}},false),"teamFF")
    preference(self:Choice(preparation,2,1,"Level","teamLevel",{{60,"60"},{70,"70"},{80,"80"}},80),"teamLevel")
    preference(self:Choice(preparation,1,2,self:Text("gear_profile"),"teamGear",{{"normal","Normal"},{"heroic","Heroic"},{"pre-raid","Pre-raid"}},"pre-raid"),"teamGear")
    self:Note(preparation,3,self:Text("team_ff_note"))
    local recipe=self:Section(self:Text("team_classes"),425)
    for i,class in ipairs(PB.classes) do
        local width=(recipe:GetWidth()-42)/2
        anchor(W:Input(recipe,PB.classNames[class],draft.counts[class] or 0,function(value) draft.counts[class]=value;PB.teamPlan=nil end,width),recipe,14+((i-1)%2)*(width+14),-32-math.floor((i-1)/2)*65)
    end
    local labels={tank="Tank",healer="Healer",dps="DPS"}
    local roles=self:Section(self:Text("team_roles"),165)
    for i,role in ipairs({"tank","healer","dps"}) do
        local width=(roles:GetWidth()-56)/3
        anchor(W:Input(roles,labels[role],draft.roles[role],function(value) draft.roles[role]=value;PB.teamPlan=nil end,width),roles,14+(i-1)*(width+14),-32)
    end
    self:Control(roles,1,2,self:Text("team_plan"),function()
        local plan,errorCode=PB:PlanTeam(draft.size,draft.counts,draft.roles,draft.memberRoles,{enabled=draft.teamFF,level=draft.teamLevel,gear=draft.teamGear})
        if not plan then self:ShowError(errorCode) else self:Render() end
    end)
    local plan=PB.teamPlan
    if plan then
        local offset=tonumber(draft.teamOffset) or 0;if offset>=#plan.slots then offset=0 end
        local list=self:Section(self:Text("team_plan").." · "..plan.size.." · +"..plan.missing,math.min(10,#plan.slots-offset)*36+115)
        for i=1,math.min(10,#plan.slots-offset) do
            local slot=plan.slots[offset+i]
            anchor(W:Button(list,(offset+i).." · "..(slot.member and slot.member.name or self:Text("team_new")).." · "..PB.classNames[slot.class].." / "..self.modules.fastforward:RoleLabel(slot.role).." / "..self.modules.fastforward:SpecLabel(slot.spec)..(slot.preparation and " · "..self:Text("ff_"..slot.preparation) or ""),function()
                draft.teamSelected=offset+i
                if slot.member then self.window.name.edit:SetText(slot.member.name) end
                self:Render()
            end,list:GetWidth()-28),list,14,-34-(i-1)*36)
        end
        local y=-40-math.min(10,#plan.slots-offset)*36;local width=(list:GetWidth()-42)/2
        anchor(W:Button(list,"<-",function() draft.teamOffset=math.max(0,offset-10);self:Render() end,width),list,14,y)
        anchor(W:Button(list,"->",function() if offset+10<#plan.slots then draft.teamOffset=offset+10;self:Render() end end,width),list,width+28,y)
        local index=tonumber(draft.teamSelected) or 1;local selected=plan.slots[index]
        if selected then
            local edit=self:Section(self:Text("team_target_profile").." · "..index,165);local options={}
            for _,token in ipairs(self.PreparationSpecs[selected.class][selected.role]) do options[#options+1]={token,self.modules.fastforward:SpecLabel(token)} end
            local selector=anchor(W:Select(edit,PB.classNames[selected.class].." / "..selected.role,options,selected.spec,function(value)
                local ok,errorCode=PB:SetTeamSpec(plan,index,value);if not ok then self:ShowError(errorCode) else self:Render() end
            end,(edit:GetWidth()-42)/2),edit,14,-32)
            self:Control(edit,2,1,self:Text("fastforward"),function()
                if not selected.member then self:ShowError("bot_unit_unknown");return end
                self.window.name.edit:SetText(selected.member.name);self:Open("fastforward")
            end)
            self:Note(edit,2,self:Text("team_profile_intent"))
        end
    end
    local run=self:Section(self:Text("team_run"),390)
    self:Control(run,1,1,self:Text("start"),function()
        local approved=PB.teamPlan
        if not approved then self:ShowError("team_plan_changed");return end
        local text=self:Text("team_review").."\n\n"..self:Text("team_dm_unknown").."\n\n"..approved.size.." · +"..approved.missing..(approved.ff and "\n"..self:Text("team_ff_review").."\nLevel "..approved.ff.level.." / "..approved.ff.gear or "").."\n"
        for _,slot in ipairs(approved.slots) do if not slot.member then text=text..PB.classNames[slot.class].." / "..slot.role.." / "..slot.spec.."; " end end
        self:ReviewLocal(text,function() local job,errorCode=PB:StartTeam(approved);if not job then self:ShowError(errorCode) end end)
    end)
    self:Control(run,2,1,self:Text("stop"),function() PB:StopTeam() end)
    self:Control(run,1,2,self:Text("team_readback"),function() local op,errorCode=PB:RecoverTeam();if not op then self:ShowError(errorCode) end end)
    self:Control(run,2,2,self:Text("team_forget"),function()
        self:ReviewLocal(self:Text("team_forget_warning"),function() local ok,errorCode=PB:ForgetTeamRecovery();if not ok then self:ShowError(errorCode) end end)
    end)
    self.window.teamSummary=anchor(W:Label(run,PB:TeamSummary(),run:GetWidth()-28,195),run,14,-175)
end
