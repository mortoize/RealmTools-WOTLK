local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local FF=RT.modules.fastforward
function RT:RenderFastForward()
 local d=self.runtime.drafts.fastforward;d.mode=d.mode or "apply"
 if d.mode=="jobs" then self:RenderFastForwardJobs(d);return end
 local reserve=d.mode=="reserve";local query=reserve and (d.class or "paladin") or self.window.name.edit:GetText()
 local function invalidate() self.runtime.ffPreview=nil;self.runtime.ffPreviewSerial=(self.runtime.ffPreviewSerial or 0)+1 end
 local s=self:Section(self:Text(reserve and "ff_new" or "ff_existing"))
 if reserve then
  self:Field(s,1,1,self:Text("ff_account"),"account","")
  local class=self:Choice(s,2,1,"Class","class",FF.classes,"paladin")
  class.callback=function(value) d.class=value;d.build=nil;self.runtime.ffSpecs=nil;self.runtime.ffSpecSerial=(self.runtime.ffSpecSerial or 0)+1;invalidate();self:Render() end
 else
  local known=self.runtime.ffSpecs
  self.window.ffClassNote=self:Note(s,1,"Class: "..FF:ClassLabel(known and known.name==query and known.class or "?"))
 end
 local level=self:Choice(s,1,2,"Level","level",{{60,"60"},{70,"70"},{80,"80"}},80);level.callback=function(value) d.level=value;invalidate();self:Render() end
 local gear=self:Choice(s,2,2,self:Text("gear_profile"),"gear",{{"normal","Normal"},{"heroic","Heroic"},{"pre-raid","Pre-raid"}},"pre-raid");gear.callback=function(value) d.gear=value;invalidate();self:Render() end
 local known=self.runtime.ffSpecs;local choices={}
 if known and known.name==query and known.identity==self:Identity() and GetTime()-known.at<=60 then for _,entry in ipairs(known.entries) do choices[#choices+1]={entry.role.."/"..entry.spec,FF:RoleLabel(entry.role).." / "..FF:SpecLabel(entry.spec)} end end
 self.window.ffChoice=self:Choice(s,1,3,self:Text("r7_class_profile"),"build",choices,choices[1] and choices[1][1])
 self.window.ffChoice.callback=function(value) d.build=value;invalidate();self:Render() end
 self:Control(s,2,3,self:Text("specs"),function()
  local op,err=FF:ReadSpecs(query,function(result) local first=result.entries[1];d.build=first and first.role.."/"..first.spec or nil;self:RequestRender("fastforward") end);if not op then self:ShowError(err) end
 end)
 local function profile() d.name=self.window.name.edit:GetText();d.role,d.spec=tostring(d.build or ""):match("^([^/]+)/(.+)$") end
 if not reserve then self:Control(s,1,4,self:Text("preview"),function() profile();local op,err=self:Run("ff.preview",d,function() self:RequestRender("fastforward") end);if not op then self:ShowError(err) end end) end
 local apply=self:Control(s,2,4,self:Text(reserve and "ff_reserve" or "apply"),function() profile();self:Review(reserve and "ff.reserve" or "ff.apply",d) end)
 if not reserve then self.window.ffApply=apply;apply:Disable();apply.tooltip=self:Text("ff_preview_required") end
 if reserve then self:Note(s,5,self:Text("ff_reserve_note")) else self:RenderFastForwardPlan(d) end
 self:Strip({{"profiles",self:Text("profiles")},{"details",self:Text("r7_details")}},nil,function(action) if action=="profiles" then self:RunRead("ff.profiles",{}) else self:ShowDetails(self:Text("ff_apply_note").."\n\n"..self:Text("ff_plan_change_warning")) end end)
end
function RT:RenderFastForwardJobs(d)
 local ledger=FF:Journal();local rows={}
 for key,entry in pairs(ledger or {}) do if entry.owner==self:Identity() then rows[#rows+1]={key=key,entry=entry} end end
 table.sort(rows,function(a,b) return a.key>b.key end)
 local s=self:Section(self:Text("ff_jobs").." · "..#rows.." / 32");local limit=self:VisibleRows(160,10);local offset=tonumber(d.jobOffset) or 0;if offset>=#rows then offset=0 end
 for i=1,math.min(limit,#rows-offset) do
  local row=rows[offset+i];local b=self:ListRow(s,i,row.key.." · "..self:Text("ff_"..row.entry.state),function() d.key=row.key;self.runtime.ffSelectedKey=row.key;self:Render() end);W:Selected(b,(d.key or self.runtime.ffSelectedKey)==row.key)
 end
 self:Pager(s,offset,#rows,limit,function(value) d.jobOffset=value;self:Render() end)
 local actions=self:Section(self:Text("r7_job_details"))
 self:Field(actions,1,1,self:Text("job_key"),"key",self.runtime.ffSelectedKey or "")
 self:Control(actions,2,1,"Status",function() self:RunRead("ff.status",{key=d.key}) end)
 self:Control(actions,1,2,self:Text("ff_cancel"),function() self:Review("ff.cancel",{key=d.key}) end)
 self:Control(actions,2,2,self:Text("ff_forget"),function() local id=d.key;self:ReviewLocal(self:Text("ff_forget_note").."\n\n"..tostring(id or "?"),function() local ok,err=FF:Forget(id);if ok then d.key="";self:Render() else self:ShowError(err) end end) end)
 self.window.ffJobSummary=self:Note(actions,3,FF:Summary())
end
