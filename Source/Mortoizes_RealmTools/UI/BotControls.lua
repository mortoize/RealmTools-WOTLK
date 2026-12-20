local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local PB=RT.modules.playerbots
function RT:ReviewBotControl(id,d,args)
 if self:RenewBotIntent(function() self:ReviewBotControl(id,d,args) end) then return end
 local names,errorCode=self:BotScope(d);if not names then self:ShowError(errorCode);return end
 local plan,err=PB:PrepareControls(names,id,args);if not plan then self:ShowError(err);return end
 local text=self:Text("bot_control_review").."\n\n"..table.concat(names,", ").."\n\n"..plan.command..(plan.target and "\nTarget: "..tostring(plan.targetName or "?").." · "..plan.target or "")
 self:ReviewLocal(text,function() local run,e=PB:RunControls(plan);if not run then self:ShowError(e) end end)
end
function RT:RenderBotControls(d,panel)
 if panel=="detail" then
  local links={};for _,v in ipairs({{"detail",self:Text("r7_details")},{"specgear",self:Text("spec_title")},{"advanced","Strategy"},{"inspect",self:Text("r7_equipment")},{"invite",self:Text("bot_invite")},{"control",self:Text("r7_more_controls")}}) do if self:PageAvailable("bots",v[1]) then links[#links+1]=v end end
  self:Strip(links,nil,function(value) self:Navigate("bots",value) end)
  local s=self:Section(self.window.name.edit:GetText())
  self:Control(s,1,1,"Who",function() local ok,err=PB:Observe(self.window.name.edit:GetText(),"who");if not ok then self:ShowError(err) end end)
  self:Control(s,2,1,self:Text("roster"),function() self:Navigate("bots","roster") end)
  self.window.botSummary=self:Note(s,2,PB:ObservationSummary(self.window.name.edit:GetText()))
  return
 end
 if panel=="invite" then
  local s=self:Section(self:Text("bot_invite"))
  self:Choice(s,1,1,self:Text("bot_invite_max"),"inviteSize",{{5,"Party 5"},{10,"Raid 10"},{25,"Raid 25"},{40,"Raid 40"}},5)
  self:Control(s,2,1,self:Text("bot_invite_owner"),function()
   local intent,err=PB:PrepareInvite(self.window.name.edit:GetText(),d.inviteSize);if not intent then self:ShowError(err);return end
   self:ReviewLocal(self:Text("bot_invite_note").."\n\n"..intent.name.." · "..intent.guid.." · "..intent.maximum,function() local request,e=PB:RunInvite(intent);if not request then self:ShowError(e) end end)
  end)
  self:Control(s,1,2,self:Text("bot_invite_read"),function() local status,err=PB:ReadInvite();if not status then self:ShowError(err) end end)
  self:Control(s,2,2,self:Text("bot_invite_stop"),function() local ok,err=PB:StopInvites();if not ok then self:ShowError(err) end end)
  self:Control(s,1,3,self:Text("bot_invite_native"),function() local ok,err=PB:NativeInviteDraft(self.window.name.edit:GetText());if not ok then self:ShowError(err) end end)
  self:Control(s,2,3,self:Text("r7_details"),function() self:ShowDetails(self:Text("bot_invite_note")) end)
  return
 end
 local scope=self:Section(self:Text("bot_scope"))
 local chooser=self:Choice(scope,1,1,self:Text("bot_scope"),"botScope",{{"selected",self:Text("r7_selected_bots"):gsub(": %%d","")},{"single",self:Text("bot_single")},{"group",self:Text("bot_group")},{"class",self:Text("bot_class_scope")}},"single")
 chooser.callback=function(value) d.botScope=value;self:Render() end
 if d.botScope=="class" then local classes={};for _,c in ipairs(PB.classes) do classes[#classes+1]={c,PB.classNames[c]} end;self:Choice(scope,2,1,"Class","class",classes,"paladin") end
 if panel=="control" then
  local options={}
  for _,id in ipairs({"follow","stay","attack","force_attack","flee","leave","summon","release","revive","ready","rebuff","give leader","repair","trainer","maintenance","autogear","equip upgrade","reset botAI","eat","drink","spells","quests","stats","reputation","pet attack","cancel tree form","cancel travel form","cancel bear form","cancel dire bear form","cancel cat form","cancel moonkin form","cancel aquatic form"}) do options[#options+1]={id,self:Text("bot_action_"..id)} end
  local s=self:Section(self:Text("bot_controls"));self:Choice(s,1,1,self:Text("bot_action"),"botAction",options,"follow")
  self:Control(s,2,1,self:Text("review"),function() self:ReviewBotControl(d.botAction,d) end)
  self:Control(s,1,2,self:Text("stop"),function() PB:StopControls() end)
  self:Control(s,2,2,self:Text("r7_details"),function() self:ShowDetails(self:Text("bot_attack_note")) end)
  return
 end
 d.advancedTab=d.advancedTab or "strategy"
 self:Strip({{"strategy","Strategy"},{"items",self:Text("bot_items_spells")},{"position",self:Text("bot_positioning")}},d.advancedTab,function(value) d.advancedTab=value;self:Render() end)
 local s=self:Section(self:Text(d.advancedTab=="strategy" and "bot_strategy" or d.advancedTab=="items" and "bot_items_spells" or "bot_positioning"))
 if d.advancedTab=="strategy" then
  self:Choice(s,1,1,self:Text("bot_engine"),"engine",{{"co","Combat"},{"nc","Non-combat"},{"de","Dead"}},"co")
  self:Choice(s,2,1,self:Text("direction"),"strategyChange",{{"add",self:Text("bot_strategy_add")},{"remove",self:Text("bot_strategy_remove")},{"toggle",self:Text("bot_strategy_toggle")}},"add")
  self:Field(s,1,2,"Strategy","strategy","");self:Control(s,2,2,self:Text("review"),function() self:ReviewBotControl("strategy",d,{engine=d.engine,change=d.strategyChange,strategy=d.strategy}) end)
  self:Control(s,1,3,self:Text("bot_strategy_query"),function() local ok,err=PB:Observe(self.window.name.edit:GetText(),d.engine);if not ok then self:ShowError(err) end end)
  self:Control(s,2,3,self:Text("r7_details"),function() self:ShowDetails(PB:ObservationSummary(self.window.name.edit:GetText()).."\n\n"..self:Text("bot_strategy_note")) end)
 elseif d.advancedTab=="items" then
  self:Choice(s,1,1,self:Text("bot_action"),"inventoryAction",{{"equip",self:Text("bot_equip")},{"unequip",self:Text("bot_unequip")},{"use",self:Text("bot_use")}},"equip")
  self:Field(s,2,1,"Item ID / item link","botItem","");self:Control(s,1,2,self:Text("review"),function() self:ReviewBotControl(d.inventoryAction,d,{item=d.botItem}) end)
  self:Field(s,2,2,"Spell ID","botSpell","");self:Control(s,1,3,self:Text("bot_spell_info"),function() self:ReviewBotControl("spell",d,{spell=d.botSpell}) end);self:Control(s,2,3,self:Text("bot_cast"),function() self:ReviewBotControl("cast",d,{spell=d.botSpell}) end)
 else
  if d.positionAction=="stance" then self:Note(s,3,self:Text("recovery_stance_removed")) end
  self:Choice(s,1,1,self:Text("bot_action"),"positionAction",{{"formation","Formation"},{"range","Range"},{"rti","Raid target icon"}},"formation")
  self:Field(s,2,1,self:Text("name"),"positionValue","");self:Control(s,1,2,self:Text("review"),function() self:ReviewBotControl(d.positionAction,d,{value=d.positionValue}) end)
 end
end
