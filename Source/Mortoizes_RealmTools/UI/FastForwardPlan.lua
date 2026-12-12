local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local FF=RT.modules.fastforward
function RT:RenderFastForwardPlan(d)
 local preview=self.runtime.ffPreview;if not preview or preview.identity~=self:Identity() then return end
 local data=preview.data;d.planTab=d.planTab or "summary"
 self:Strip({{"summary",self:Text("r7_details")},{"items",self:Text("ff_plan_equipment")},{"talents",self:Text("ff_plan_talents")},{"stats",self:Text("ff_cap_check")},{"enhancements","Gem / Enchant"}},d.planTab,function(value) d.planTab=value;d.planOffset=0;self:Render() end)
 local s=self:Section(self:Text("ff_plan_details"));local clock=self:Note(s,1,"");local nextTick=0
 local function refresh()
  local now=GetTime();if now<nextTick then return end;nextTick=now+1
  local role,spec=tostring(d.build or ""):match("^([^/]+)/(.+)$");local expected=preview.expected;local age=math.max(0,now-preview.at)
  local valid=RT.runtime.ffPreview==preview and preview.name==RT.window.name.edit:GetText() and expected.level==tonumber(d.level) and expected.gear==d.gear and expected.role==role and expected.spec:match("%.([%w%-]+)$")==spec and not preview.claimed and age<=30
  local apply=RT.window.ffApply
  if apply then if valid then apply:Enable() else apply:Disable() end;apply.tooltip=RT:Text(valid and "ff_preview_ready" or "ff_preview_required") end
  clock.text:SetText(preview.name.." · "..string.format(RT:Text("observation_age"),math.floor(age)).." · "..RT:Text(valid and "ff_preview_ready" or "ff_preview_required"))
 end
 refresh();clock:SetScript("OnUpdate",refresh)
 if d.planTab=="summary" or d.planTab=="stats" then
  self:Note(s,2,FF:PlanText(data))
  self:Control(s,1,3,self:Text("r7_details"),function() self:ShowDetails(self:Text("ff_plan_change_warning").."\n\n"..(data.notes or "")) end)
  return
 end
 local rows={}
 if d.planTab=="items" then for _,item in ipairs(data.items) do
  local text="Item "..item.item;if type(GetItemInfo)=="function" then local name,link=GetItemInfo(item.item);text=link or name or text end
  rows[#rows+1]={text=self:Text("ff_equipment_slot").." "..item.slot.." · "..text,link="item:"..item.item}
 end
 elseif d.planTab=="talents" then for _,talent in ipairs(data.talents) do rows[#rows+1]={text="Talent "..talent.talent.." / "..talent.rank} end
 else for _,e in ipairs(data.enhancements) do rows[#rows+1]={text=self:Text("ff_equipment_slot").." "..e.slot..": Enchantment "..e.enchantment..(e.gem>0 and " / Gem "..e.gem or "")} end end
 local list=self:Section(self:Text(d.planTab=="items" and "ff_plan_equipment" or d.planTab=="talents" and "ff_plan_talents" or "r7_details"))
 local limit=self:VisibleRows(320,6);local offset=tonumber(d.planOffset) or 0;if offset>=#rows then offset=0 end
 for i=1,math.min(limit,#rows-offset) do local row=rows[offset+i];local label=W:Label(list,row.text,list:GetWidth()-18,W:RowHeight());label.itemLink=row.link;self:Place(label,list,9,-W:FontSize()-14-(i-1)*(W:RowHeight()+2)) end
 self:Pager(list,offset,#rows,limit,function(value) d.planOffset=value;self:Render() end)
end
