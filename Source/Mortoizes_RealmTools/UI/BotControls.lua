local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local PB=RT.modules.playerbots
local function anchor(frame,parent,x,y) frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);return frame end
function RT:BotScope(draft)
    local names={};local group=PB:GroupSnapshot()
    if draft.botScope~="group" and draft.botScope~="class" then return {self.window.name.edit:GetText()} end
    for _,row in ipairs(group and group.rows or {}) do if PB.roster and PB.roster[row.name] and row.guid~=UnitGUID("player") and (draft.botScope~="class" or row.class==draft.class) then names[#names+1]=row.name end end
    return names
end
function RT:ReviewBotControl(id,draft,args)
    local plan,err=PB:PrepareControls(self:BotScope(draft),id,args)
    if not plan then self:ShowError(err);return end
    local names={};for _,row in ipairs(plan.rows) do names[#names+1]=row.name end
    self:ReviewLocal(self:Text("bot_control_review").."\n\n"..table.concat(names,", ").."\n\n"..plan.command..(plan.target and "\nTarget: "..tostring(plan.targetName or "?").." · "..plan.target or ""),function()
        local run,errorCode=PB:RunControls(plan);if not run then self:ShowError(errorCode) end
    end)
end
function RT:RenderBotControls(draft,panel)
    panel=panel or "control"
    if panel=="control" then
    local actions={}
    for _,id in ipairs({"follow","stay","attack","force_attack","flee","leave","summon","release","revive","ready","rebuff","give leader","repair","trainer","maintenance","autogear","equip upgrade","reset botAI","eat","drink","spells","quests","stats","reputation","pet attack","cancel tree form","cancel travel form","cancel bear form","cancel dire bear form","cancel cat form","cancel moonkin form","cancel aquatic form"}) do actions[#actions+1]={id,self:Text("bot_action_"..id)} end
    local simple=self:Section(self:Text("bot_controls"),230)
    self:Choice(simple,1,1,self:Text("bot_scope"),"botScope",{{"single",self:Text("bot_single")},{"group",self:Text("bot_group")},{"class",self:Text("bot_class_scope")}},"single")
    self:Choice(simple,2,1,self:Text("bot_action"),"botAction",actions,"follow")
    self:Control(simple,1,2,self:Text("review"),function() self:ReviewBotControl(draft.botAction,draft) end)
    self:Control(simple,2,2,self:Text("stop"),function() PB:StopControls() end)
    self:Note(simple,3,self:Text("bot_attack_note"))
    local inspect=self:Section(self:Text("bot_observe"),295)
    self:Control(inspect,1,1,"who",function() local ok,err=PB:Observe(self.window.name.edit:GetText(),"who");if not ok then self:ShowError(err) end end)
    self:Choice(inspect,2,1,self:Text("bot_engine"),"engine",{{"co","Combat"},{"nc","Non-combat"},{"de","Dead"}},"co")
    self:Control(inspect,1,2,self:Text("bot_strategy_query"),function() local ok,err=PB:Observe(self.window.name.edit:GetText(),draft.engine);if not ok then self:ShowError(err) end end)
    self:Control(inspect,2,2,self:Text("ff_refresh"),function() self:Render() end)
    self.window.botSummary=anchor(W:Label(inspect,(PB.botMessage or "").."\n"..PB:ObservationSummary(self.window.name.edit:GetText()),inspect:GetWidth()-28,110),inspect,14,-165)
    return
    end
    if panel=="advanced" then
    local scope=self:Section(self:Text("bot_scope"),100)
    self:Choice(scope,1,1,self:Text("bot_scope"),"botScope",{{"single",self:Text("bot_single")},{"group",self:Text("bot_group")},{"class",self:Text("bot_class_scope")}},"single")
    self:Choice(scope,2,1,self:Text("bot_engine"),"engine",{{"co","Combat"},{"nc","Non-combat"},{"de","Dead"}},"co")
    local strategy=self:Section(self:Text("bot_strategy"),230)
    self:Field(strategy,1,1,self:Text("name"),"strategy","")
    self:Choice(strategy,2,1,self:Text("direction"),"strategyChange",{{"add",self:Text("bot_strategy_add")},{"remove",self:Text("bot_strategy_remove")},{"toggle",self:Text("bot_strategy_toggle")}},"add")
    self:Control(strategy,1,2,self:Text("review"),function()
        self:ReviewBotControl("strategy",draft,{engine=draft.engine,change=draft.strategyChange,strategy=draft.strategy})
    end)
    self:Note(strategy,3,self:Text("bot_strategy_note"))
    local gear=self:Section(self:Text("bot_items_spells"),230)
    self:Choice(gear,1,1,self:Text("bot_action"),"inventoryAction",{{"equip",self:Text("bot_equip")},{"unequip",self:Text("bot_unequip")},{"use",self:Text("bot_use")}},"equip")
    self:Field(gear,2,1,"Item ID / item link","botItem","")
    self:Control(gear,1,2,self:Text("review"),function() self:ReviewBotControl(draft.inventoryAction,draft,{item=draft.botItem}) end)
    self:Field(gear,2,2,"Spell ID","botSpell","")
    self:Control(gear,1,3,self:Text("bot_spell_info"),function() self:ReviewBotControl("spell",draft,{spell=draft.botSpell}) end)
    self:Control(gear,2,3,self:Text("bot_cast"),function() self:ReviewBotControl("cast",draft,{spell=draft.botSpell}) end)
    local positioning=self:Section(self:Text("bot_positioning"),165)
    self:Choice(positioning,1,1,self:Text("bot_action"),"positionAction",{{"formation","Formation"},{"stance","Stance"},{"range","Range"},{"rti","Raid target icon"}},"formation")
    self:Field(positioning,2,1,self:Text("name"),"positionValue","")
    self:Control(positioning,1,2,self:Text("review"),function() self:ReviewBotControl(draft.positionAction,draft,{value=draft.positionValue}) end)
    return
    end
    if panel~="invite" then return end
    local invite=self:Section(self:Text("bot_invite"),230)
    self:Choice(invite,1,1,self:Text("bot_invite_max"),"inviteSize",{{5,"Party 5"},{10,"Raid 10"},{25,"Raid 25"},{40,"Raid 40"}},5)
    self:Control(invite,2,1,self:Text("bot_invite_owner"),function()
        local intent,err=PB:PrepareInvite(self.window.name.edit:GetText(),draft.inviteSize)
        if not intent then self:ShowError(err);return end
        self:ReviewLocal(self:Text("bot_invite_note").."\n\n"..intent.name.." · "..intent.guid.." · "..intent.maximum,function()
            local request,errorCode=PB:RunInvite(intent);if not request then self:ShowError(errorCode) end
        end)
    end)
    self:Control(invite,1,2,self:Text("bot_invite_read"),function() local status,err=PB:ReadInvite();if not status then self:ShowError(err) end end)
    self:Control(invite,2,2,self:Text("bot_invite_stop"),function() local ok,err=PB:StopInvites();if not ok then self:ShowError(err) end end)
    self:Control(invite,1,3,self:Text("bot_invite_native"),function()
        local ok,err=PB:NativeInviteDraft(self.window.name.edit:GetText());if not ok then self:ShowError(err) end
    end)
    self:Note(self:Section(self:Text("bot_invite"),100),1,self:Text("bot_invite_note"))
end
