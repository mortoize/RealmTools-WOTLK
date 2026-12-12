local _,ns=...
local RT=ns.RT;local W=RT.Widgets
local function anchor(frame,parent,x,y) frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);return frame end
function RT:RenderOverview()
    local s=self:Section(self:Text("overview"),230)
    self:Note(s,1,self:Text("overview_note"))
    self:Control(s,1,2,self:Text("check"),function() local op,err=self:ProbeModules();if not op then self:ShowError(err) end end)
    self:Control(s,2,2,self:Text("stop"),function() self.Broker:Stop() end)
    self:Control(s,1,3,self:Text("view_player"),function() if not self.readOnly then self.db.gmView=false end;self:Render() end)
    self:Control(s,2,3,self:Text("view_gm"),function() if not self.readOnly then self.db.gmView=true end;self:Render() end)
    local modules=self:Section(self:Text("modules"),80+5*90)
    for i,id in ipairs({"playerbots","fastforward","dungeonmaster","instancetools","treasure"}) do
        local module=self.modules[id];local y=-34-(i-1)*90;local half=(modules:GetWidth()-42)/2
        anchor(W:Button(modules,self:Text(id).." · "..self:Text(module.presence),function() self:Open(id) end,half),modules,14,y)
        anchor(W:Button(modules,self:Text(self.db.modules[id]==false and "module_enable" or "module_disable"),function()
            if self.readOnly then self:ShowError("readonly");return end
            self.db.modules[id]=self.db.modules[id]==false
            if id=="playerbots" and self.db.modules[id]==false then local pb=self.modules.playerbots;pb:StopTeam();pb:StopControls();pb:StopInvites() end
            self:Render()
        end,half),modules,28+half,y)
        local text=self:Text(self.db.modules[id]==false and "disabled" or module.presence).." · "..(module.observedAt and string.format(self:Text("observation_age"),math.max(0,math.floor(GetTime()-module.observedAt))) or self:Text("module_unknown"))
        anchor(W:Label(modules,text,modules:GetWidth()-28,38),modules,14,y-36)
    end
    local favorites={};for id,on in pairs(type(self.db.favorites)=="table" and self.db.favorites or {}) do if on and self.Native.byId[id] then favorites[#favorites+1]=self.Native.byId[id] end end
    table.sort(favorites,function(a,b) return a.command<b.command end)
    local quick=self:Section(self:Text("native_favorites"),80+math.min(10,#favorites)*38)
    if #favorites==0 then self:Note(quick,1,self:Text("favorites_note")) end
    for i=1,math.min(10,#favorites) do local entry=favorites[i];anchor(W:Button(quick,entry.command,function() self:OpenNative(entry.id) end,quick:GetWidth()-28),quick,14,-34-(i-1)*38) end
end
function RT:RenderHistory()
    local draft=self.runtime.drafts.history;local history=self.runtime.history;local offset=tonumber(draft.offset) or 0
    if offset>=#history then offset=0 end
    local s=self:Section(self:Text("history").." ("..#history.." / 100)",530)
    for i=1,10 do local row=history[#history-offset-i+1];if row then
        anchor(W:Label(s,row.action.."\n"..self:Text(row.state),s:GetWidth()-28,38),s,14,-34-(i-1)*40)
    end end
    self:Control(s,1,8,"<-",function() draft.offset=math.max(0,offset-10);self:Render() end)
    self:Control(s,2,8,"->",function() if offset+10<#history then draft.offset=offset+10;self:Render() end end)
    self:Note(self:Section(self:Text("scope"),165),1,self:Text("history_note"))
    self:Control(self:Section(self:Text("response"),90),1,1,self:Text("response"),function() self:OpenHelp("responses") end)
end
local shortcuts={
 items={{"lookup itemset","related_itemset_search"},{"additem set","related_itemset"},{"gear repair","related_repair"},{"inventory count","related_inventory"},{"character check bank","related_bank"},{"send items","related_send_items"}},
 skills={{"character check profession","related_professions"},{"learn","related_learn"},{"unlearn","related_unlearn"},{"learn all my trainer","related_trainer"}},
 level={{"learn all my talents","related_class_talents"},{"learn all my pettalents","related_pet_talents"},{"reset spells","related_reset_spells"},{"reset stats","related_reset_stats"},{"quest add","related_quest"},{"achievement add","related_achievement"}}
}
function RT:RenderRelated()
    local rows=shortcuts[self.page];if not rows then return end
    local s=self:Section(self:Text("related_tools"),65+math.ceil(#rows/2)*65)
    for i,row in ipairs(rows) do self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,self:Text(row[2]),function() self:OpenNative(self.Native.byCommand[row[1]]) end) end
end
