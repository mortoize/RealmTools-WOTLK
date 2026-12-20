local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots
function RT:RenderBotSpecGear(d)
 local s=self:Section(self:Text("spec_title"))
 self.window.specChoice=self:Choice(s,1,1,"Spec","botSpec",{},"")
 self.window.specChoice.callback=function(value)
  if PB.specFlow or PB:IsTeamActive(PB.teamJob) then self:ShowError("busy");return end
  d.botSpec=value
  if self:RenewBotIntent(function() self:Render();self:StartBotSpecGear() end) then return end
  self:StartBotSpecGear()
 end
 self:Field(s,2,1,self:Text("spec_limit"),"botSpecLimit","")
 self.window.specApply=self:Control(s,1,2,self:Text("spec_apply"),function()
   if self:RenewBotIntent(function() self:Render();self:StartBotSpecGear() end) then return end
   self:StartBotSpecGear()
 end)
 self:Control(s,2,2,self:Text("stop"),function() PB:StopSpecGear("cancelled") end)
 self:Note(self:Section(self:Text("spec_conditions")),1,self:Text("spec_boundary"))
 self.window.specSummary=self:Note(self:Section(self:Text("status")),1,PB:SpecSummary())
 self:RefreshSpecBot()
end
function RT:RefreshSpecBot()
 if self.uiModule~="bots" or self.uiPage~="specgear" or not self.window.specChoice then return end
 local name=self.window.name.edit:GetText();local unit=PB:UnitByName(name,false);local d=self.runtime.drafts.playerbots
 if PB.specFlow and PB.specFlow.name~=name then PB:StopSpecGear("cancelled") end
 self.Widgets:CloseSelect()
 local options={};local selected
 for _,p in ipairs(unit and self.BotSpecs[unit.class] or {}) do
  local label=p[2].." · "..self:Text("spec_role_"..p[3]);options[#options+1]={p[1],label}
  if p[1]==d.botSpec then selected=options[#options] end
 end
 selected=selected or options[1];d.botSpec=selected and selected[1] or nil
 local w=self.window.specChoice;w.options=options;w.value=d.botSpec;w.menu:SetText(selected and selected[2] or self:Text("spec_choose"))
 w.tooltip=selected and selected[2] or self:Text("spec_choose");w.disabled=not selected or PB.specFlow~=nil
 if w.disabled then w.menu:Disable() else w.menu:Enable() end
 if selected and not PB.specFlow and PB.records and PB.records[name] and PB.records[name].online then self.window.specApply:Enable() else self.window.specApply:Disable() end
end
function RT:StartBotSpecGear()
 local d=self.runtime.drafts.playerbots
 local ok,err=PB:StartSpecGear(self.window.name.edit:GetText(),d.botSpec,d.botSpecLimit)
 if not ok then self:ShowError(err) end
end
