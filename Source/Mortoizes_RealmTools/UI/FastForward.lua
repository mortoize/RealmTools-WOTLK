local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local FF=RT.modules.fastforward
function RT:UpdateFFForm()
 local f=self.window;local d=self.runtime.drafts.fastforward
 if not f or self.page~="fastforward" or not d or not f.ffChoice then return end
 local reserve=d.mode=="reserve";local name=f.name.edit:GetText();local class=reserve and (d.class or "paladin") or FF:ClassForName(name)
 local choices={};for _,entry in ipairs(FF:Catalog(class)) do choices[#choices+1]={entry.role.."/"..entry.spec,FF:SpecLabel(entry.spec).." · "..FF:RoleLabel(entry.role)} end
 local chosen=false;for _,option in ipairs(choices) do if option[1]==d.build then chosen=true end end
 if not chosen then d.build=choices[1] and choices[1][1] end
 if f.ffChoice.class~=class and W.picker and W.picker.owner==f.ffChoice then W:CloseSelect() end
 f.ffChoice.class=class;f.ffChoice.options=choices;f.ffChoice.value=d.build
 f.ffChoice.menu:SetText(self:Text(FF:LookupError(name) or "ff_resolving"));for _,option in ipairs(choices) do if option[1]==d.build then f.ffChoice.menu:SetText(option[2]) end end
 if f.ffClassNote then f.ffClassNote.text:SetText("Class: "..FF:ClassLabel(class)) end
 if f.ffApply then if FF.formPending or not d.build then f.ffApply:Disable() else f.ffApply:Enable() end;f.ffApply.tooltip=self:Text(FF.formPending and "sent" or not d.build and (FF:LookupError(name) or "ff_resolving") or "r8_direct") end
 if f.ffJobSummary then f.ffJobSummary.text:SetText(FF:Summary()) end
end
function RT:RenderFastForward()
 local d=self.runtime.drafts.fastforward;d.mode=d.mode or "apply"
 if d.mode=="jobs" then self:RenderFastForwardJobs(d);return end
 local reserve=d.mode=="reserve";local s=self:Section(self:Text(reserve and "ff_new" or "ff_existing"))
 if reserve then
  self:Field(s,1,1,self:Text("ff_account"),"account","")
  local class=self:Choice(s,2,1,"Class","class",FF.classes,"paladin")
  class.callback=function(value) d.class=value;d.build=nil;self.runtime.ffPreview=nil;self:UpdateFFForm() end
 else
  self.window.ffClassNote=self:Cell(s,2,2,W:Label(s,"Class: "..FF:ClassLabel(FF:ClassForName(self.window.name.edit:GetText())),220,W:RowHeight()))
  self.window.ffClassNote.align="bottom"
 end
 local first=reserve and 2 or 1
 local level=self:Choice(s,1,first,"Level","level",{{60,"60"},{70,"70"},{80,"80"}},80)
 level.callback=function(value) d.level=value;if value==60 and d.gear=="heroic" then d.gear="normal";self:Render() end;self.runtime.ffPreview=nil end
 local gearOptions={{"normal","Normal"},{"pre-raid","Pre-raid"}};if tonumber(d.level)~=60 then table.insert(gearOptions,2,{"heroic","Heroic"}) end
 local gear=self:Choice(s,2,first,self:Text("gear_profile"),"gear",gearOptions,"pre-raid");gear.callback=function(value) d.gear=value;self.runtime.ffPreview=nil end
 self.window.ffChoice=self:Choice(s,1,first+1,"Spec / "..self:Text("role"),"build",{},nil)
 self.window.ffChoice.callback=function(value) d.build=value;self.runtime.ffPreview=nil end
 local function arguments()
  local role,spec=tostring(d.build or ""):match("^([^/]+)/(.+)$")
  return {name=self.window.name.edit:GetText(),account=reserve and d.account or nil,class=reserve and d.class or FF:ClassForName(self.window.name.edit:GetText()),level=d.level,gear=d.gear,role=role,spec=spec}
 end
 self.window.ffApply=self:Control(s,2,first+2,self:Text(reserve and "r8_prepare" or "apply"),function() FF:SubmitForm(reserve and "reserve" or "apply",arguments()) end)
 if not reserve then self:Control(s,1,first+2,self:Text("r8_optional_plan"),function() d.showPlan=true;FF:SubmitForm("preview",arguments()) end) end
 local status=self:Section(self:Text("status"));self.window.ffJobSummary=self:Note(status,1,FF:Summary())
 -- Current reservations are permanent. Status callbacks refresh the label;
 -- no per-frame timer is needed for an idle page.
 if reserve then self:Note(status,2,self:Text("r8_reserve_instructions")) elseif d.showPlan then self:RenderFastForwardPlan(d) end
 self:UpdateFFForm()
 if not reserve then FF:ScheduleLookup(self.window.name.edit:GetText()) end
end
