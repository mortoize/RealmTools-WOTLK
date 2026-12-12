local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local FF=RT.modules.fastforward
function RT:RenderFastForwardPlan(draft)
    local preview=self.runtime.ffPreview
    if not preview or preview.identity~=self:Identity() then return end
    local data=preview.data;local p=self:Section(self:Text("ff_plan_details"),295)
    local clock=self:Note(p,1,"")
    self:Note(p,2,FF:PlanText(data))
    local validity=self:Note(p,3,"")
    local nextTick=0
    local function refresh()
        local now=GetTime();if now<nextTick then return end;nextTick=now+1
        local age=math.max(0,now-preview.at)
        local role,spec=tostring(draft.build or ""):match("^([^/]+)/(.+)$")
        local current=RT.runtime.ffPreview==preview and preview.name==RT.window.name.edit:GetText() and preview.expected.level==tonumber(draft.level) and preview.expected.gear==draft.gear and preview.expected.role==role and preview.expected.spec:match("%.([%w%-]+)$")==spec and not preview.claimed
        clock.text:SetText(preview.name.." · GUID "..preview.guid.." · "..string.format(RT:Text("observation_age"),math.floor(age)))
        validity.text:SetText(RT:Text(current and age<=30 and "ff_preview_ready" or "ff_preview_required"))
    end
    refresh();clock:SetScript("OnUpdate",refresh)
    self:Note(p,4,self:Text("ff_plan_change_warning"))
    local offset=tonumber(draft.planItemOffset) or 0;if offset>=#data.items then offset=0 end
    local rows=math.min(8,#data.items-offset);local gear=self:Section(self:Text("ff_plan_equipment"),110+rows*38)
    for i=1,rows do local item=data.items[offset+i];local text="Item "..item.item
        if type(GetItemInfo)=="function" then local name,link=GetItemInfo(item.item);text=link or name or text end
        local label=W:Label(gear,self:Text("ff_equipment_slot").." "..item.slot.." · "..text,gear:GetWidth()-28,32)
        label:SetPoint("TOPLEFT",gear,"TOPLEFT",14,-34-(i-1)*38);label.itemLink="item:"..item.item
    end
    local width=(gear:GetWidth()-42)/2;local y=-45-rows*38
    local previous=W:Button(gear,"<-",function() draft.planItemOffset=math.max(0,offset-8);self:Render() end,width);previous:SetPoint("TOPLEFT",gear,"TOPLEFT",14,y)
    local nextPage=W:Button(gear,"->",function() if offset+8<#data.items then draft.planItemOffset=offset+8;self:Render() end end,width);nextPage:SetPoint("TOPLEFT",gear,"TOPLEFT",width+28,y)
    local details=self:Section(self:Text("ff_plan_talents"),120)
    local talents={};for _,t in ipairs(data.talents) do talents[#talents+1]="Talent "..t.talent.." / "..t.rank end
    local enhancements={};for _,e in ipairs(data.enhancements) do enhancements[#enhancements+1]=self:Text("ff_equipment_slot").." "..e.slot..": Enchantment "..e.enchantment..(e.gem>0 and " / Gem "..e.gem or "") end
    local text=W:Label(details,table.concat(talents,", ").."\n\n"..table.concat(enhancements,", "),details:GetWidth()-28,70);text:SetPoint("TOPLEFT",details,"TOPLEFT",14,-34)
    local height=math.max(70,text.text:GetStringHeight()+8);text:SetHeight(height);details:SetHeight(height+48)
    if type(data.notes)=="string" and data.notes~="" then self:Note(self:Section(self:Text("ff_plan_notes"),165),1,data.notes:sub(1,4096)) end
end
