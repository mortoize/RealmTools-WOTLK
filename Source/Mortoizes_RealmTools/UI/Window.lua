local _,ns=...
local RT=ns.RT;local W=RT.Widgets
local pages={{"items","items"},{"level","level"},{"skills","skills"},{"money","money"},{"catalog","catalog"},{"playerbots","playerbots"},{"fastforward","fastforward"},{"dungeonmaster","dungeonmaster"}}
local reviewed={additem="items",["lookup item"]="items",["character level"]="level",levelup="level",["modify talentpoints"]="level",["reset talents"]="level",setskill="skills",maxskill="skills",["learn all crafts"]="skills",["learn all recipes"]="skills",["modify money"]="money",revive="level",appear="level",summon="level",pinfo="level",["ff profiles"]="fastforward",["ff specs"]="fastforward",["ff apply"]="fastforward",["ff reserve"]="fastforward",["ff cancel"]="fastforward",["ff preview"]="fastforward",["ff status"]="fastforward",["playerbots bot"]="playerbots"}
local titles={}
for _,row in ipairs(pages) do titles[row[1]]=row[2] end

local function anchor(frame,parent,x,y) frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);return frame end

function RT:RefreshStatus()
    if not self.window then return end
    local op=self.Broker.active or self.runtime.lastOperation
    local detail=op and (self:Text(op.state).." · "..op.action) or self:Text("idle")
    self.window.status:SetText(self:Text("transport")..": "..self:Text(self.runtime.connection or "unknown").." | "..detail)
    local selected=UnitName("target") or "-"
    self.window.targetState:SetText(self:Text("selected")..": "..selected)
    for id,button in pairs(self.window.navigation) do
        if id==self.page then button:SetBackdropBorderColor(unpack(self.blue)) else button:SetBackdropBorderColor(unpack(self.E.media.bordercolor)) end
    end
end

function RT:ShowError(errorCode)
    self:Print(self:Text(errorCode or "unknown"))
end

function RT:Review(id,args)
    args=args or {};args.name=args.name or self.window.name.edit:GetText()
    local operation,err=self:Prepare(id,args)
    if not operation then self:ShowError(err);return end
    self.reviewOperation=operation;self.reviewLocal=nil
    local f=self.window.review
    f.text:SetText(self:Text("review").."\n\n"..operation.action.."\n"..(operation.target and operation.target.name or self:Text("scope")).."\n\n"..operation.command..(id=="ff.reserve" and "\n\n"..self:Text("ff_reserve_note") or ""))
    f:Show()
end
function RT:ReviewLocal(text,callback)
    self.reviewOperation=nil;self.reviewLocal=callback
    self.window.review.text:SetText(text);self.window.review:Show()
end

function RT:CreateWindow()
    if self.window then return end
    local f=CreateFrame("Frame","RealmToolsWindow",UIParent)
    f:SetTemplate("Transparent");f:SetFrameStrata("DIALOG");f:SetSize(1080,740);f:SetPoint("CENTER")
    f:SetClampedToScreen(true);f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    f:SetScript("OnHide",function() if f.name then f.name.edit:ClearFocus() end;for _,w in ipairs(W.active) do if w.edit then w.edit:ClearFocus() end end;self.reviewOperation=nil;self.reviewLocal=nil;f.review:Hide() end)
    self.window=f
    f.navigation={};f.sections={}
    f.header=f:CreateFontString(nil,"OVERLAY");W.Font(f.header);f.header:SetPoint("TOPLEFT",16,-16);f.header:SetText(self.title.."  "..self.version)
    local close=CreateFrame("Button",nil,f);close:SetSize(28,26);close:SetPoint("TOPRIGHT",-8,-8);close:SetNormalFontObject(GameFontNormal);close:SetText("X");self.E:GetModule("Skins"):HandleButton(close);close:SetScript("OnClick",function() f:Hide() end)
    -- Persistent header fields do not participate in the content pool.
    f.name=W:Input(f,self:Text("target"),UnitName("player"),nil,250);anchor(f.name,f,16,-44)
    f.name.callback=function(value)
        self.reviewOperation=nil;self.reviewLocal=nil;f.review:Hide()
        self.runtime.ffPreview=nil;self.runtime.ffPreviewSerial=(self.runtime.ffPreviewSerial or 0)+1
        if self.runtime.ffSpecName and self.runtime.ffSpecName~=value and not (self.runtime.drafts.fastforward and self.runtime.drafts.fastforward.mode=="reserve") then
            self.runtime.ffSpecSerial=(self.runtime.ffSpecSerial or 0)+1
            self.runtime.ffSpecs=nil;self.runtime.ffSpecName=nil
            if self.runtime.drafts.fastforward then self.runtime.drafts.fastforward.build=nil end
            if self.page=="fastforward" and f.ffChoice then
                f.ffChoice.options={};f.ffChoice.value=nil;UIDropDownMenu_SetText(f.ffChoice.menu,self:Text("unknown"))
                if f.ffClassNote then f.ffClassNote.text:SetText("Class: ?") end
            end
        end
    end
    W:Persist()
    local use=W:Button(f,self:Text("selected"),function() f.name.edit:SetText(UnitName("target") or UnitName("player")) end,170);anchor(use,f,280,-66);W:Persist()
    local probe=W:Button(f,self:Text("check"),function() local ok,err=self:ProbeModules();if not ok then self:ShowError(err) end end,270);anchor(probe,f,460,-66);W:Persist()
    local help=W:Button(f,self:Text("help"),function() self:OpenHelp() end,120);anchor(help,f,742,-66);W:Persist()
    f.targetState=f:CreateFontString(nil,"OVERLAY");W.Font(f.targetState);f.targetState:SetPoint("TOPLEFT",16,-110)
    for i,row in ipairs(pages) do
        local page,label=row[1],row[2]
        local b=W:Button(f,self:Text(label),function()
            if self.modules[page] and self.modules[page].presence~="present" then self:ShowError("module_note");return end
            if self.db.modules[page]==false then self:ShowError("disabled");return end
            self:Render(page)
        end,190)
        anchor(b,f,16,-145-(i-1)*40);W:Persist();f.navigation[page]=b
        b:HookScript("OnLeave",function() self:RefreshStatus() end)
    end
    local responses=W:Button(f,self:Text("response"),function() self:OpenHelp("responses") end,190)
    anchor(responses,f,16,-485);W:Persist()
    f.scroll=CreateFrame("ScrollFrame","RealmToolsScrollFrame",f,"UIPanelScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT",222,-144);f.scroll:SetPoint("BOTTOMRIGHT",-34,48)
    self.E:GetModule("Skins"):HandleScrollBar(f.scroll.ScrollBar or _G[(f.scroll:GetName() or "").."ScrollBar"])
    f.body=CreateFrame("Frame",nil,f.scroll);f.body:SetSize(800,1000);f.scroll:SetScrollChild(f.body)
    f.status=f:CreateFontString(nil,"OVERLAY");W.Font(f.status);f.status:SetPoint("BOTTOMLEFT",16,15);f.status:SetPoint("BOTTOMRIGHT",-16,15);f.status:SetJustifyH("LEFT")
    local review=CreateFrame("Frame",nil,f);review:SetTemplate("Transparent");review:SetFrameStrata("FULLSCREEN_DIALOG");review:SetSize(640,350);review:SetPoint("CENTER");review:EnableMouse(true)
    review:SetBackdropBorderColor(unpack(self.gold));f.review=review
    review.text=review:CreateFontString(nil,"OVERLAY");W.Font(review.text);review.text:SetPoint("TOPLEFT",18,-18);review.text:SetPoint("BOTTOMRIGHT",-18,70);review.text:SetJustifyH("LEFT");review.text:SetJustifyV("TOP")
    local send=W:Button(review,self:Text("execute"),function()
        local op,callback=self.reviewOperation,self.reviewLocal;self.reviewOperation=nil;self.reviewLocal=nil;review:Hide()
        if callback then callback();return end
        local result,err=self:Execute(op);if not result then self:ShowError(err) end
    end,280);send:SetPoint("BOTTOMLEFT",18,18);W:Persist()
    local cancel=W:Button(review,self:Text("cancel"),function() self.reviewOperation=nil;self.reviewLocal=nil;review:Hide() end,280);cancel:SetPoint("BOTTOMRIGHT",-18,18);W:Persist()
    review:Hide()
    f:SetScript("OnSizeChanged",function() if f.body then f.body:SetWidth(math.max(400,f:GetWidth()-272)) end end)
    f.body:SetWidth(f:GetWidth()-272)
    tinsert(UISpecialFrames,"RealmToolsWindow")
end

function RT:Section(title,height)
    self.sectionIndex=self.sectionIndex+1
    local f=self.window.sections[self.sectionIndex]
    if not f then
        f=CreateFrame("Frame",nil,self.window.body);f:SetTemplate("Transparent");f:EnableMouse(false)
        f.title=f:CreateFontString(nil,"OVERLAY");W.Font(f.title);f.title:SetPoint("TOPLEFT",12,-9)
        self.window.sections[self.sectionIndex]=f
    end
    f:SetBackdropBorderColor(unpack(self.gold));f:SetWidth(self.window.body:GetWidth()-8);f:SetHeight(height)
    f:ClearAllPoints();anchor(f,self.window.body,0,-self.cursorY);f.title:SetText("|cffd7b56d"..title.."|r");f:Show()
    self.cursorY=self.cursorY+height+14
    return f
end
function RT:Field(section,col,row,label,key,default)
    local draft=self.runtime.drafts[self.page];if draft[key]==nil then draft[key]=default or "" end
    local width=(section:GetWidth()-42)/2
    return anchor(W:Input(section,label,draft[key],function(value) draft[key]=value end,width),section,14+(col-1)*(width+14),-32-(row-1)*65)
end
function RT:Choice(section,col,row,label,key,options,default)
    local draft=self.runtime.drafts[self.page];if draft[key]==nil then draft[key]=default end
    local width=(section:GetWidth()-42)/2
    return anchor(W:Select(section,label,options,draft[key],function(value) draft[key]=value end,width),section,14+(col-1)*(width+14),-32-(row-1)*65)
end
function RT:Control(section,col,row,text,callback)
    local width=(section:GetWidth()-42)/2
    return anchor(W:Button(section,text,callback,width),section,14+(col-1)*(width+14),-34-(row-1)*65)
end
function RT:Note(section,row,text)
    return anchor(W:Label(section,text,section:GetWidth()-28,55),section,14,-32-(row-1)*65)
end

function RT:Render(page)
    if not self.window then self:CreateWindow() end
    self.page=page or self.page or "items";self.runtime.drafts[self.page]=self.runtime.drafts[self.page] or {}
    local draft=self.runtime.drafts[self.page];W:ReleaseAll()
    for _,section in ipairs(self.window.sections) do section:Hide() end
    self.window.review:Hide();self.reviewOperation=nil;self.reviewLocal=nil
    self.window.ffChoice=nil;self.window.ffClassNote=nil;self.window.ffJobSummary=nil
    self.sectionIndex=0;self.cursorY=0
    local title=self:Section(self:Text(titles[self.page] or "gm"),100)
    self:Note(title,1,self:Text("alpha").."\n"..self:Text("target_note"))
    local function run(id,args) self:Review(id,args or draft) end
    if self.page=="items" then
        local s=self:Section(self:Text("search"),165)
        local query=self:Field(s,1,1,self:Text("name"),"query","")
        self:Field(s,2,1,"Item ID / item link","item","")
        local function search()
            local op,err=self:SearchItems(draft.query,function()
                draft.itemOffset=0
                if self.window:IsShown() and self.page=="items" then self:Render() end
            end)
            if not op then self:ShowError(err) end
        end
        query.enter=search;self:Control(s,1,2,self:Text("search"),search)
        self:Control(s,2,2,"ID / link",function() local id,err=self.Validate.Item(draft.item);if id then draft.item=id else self:ShowError(err) end end)
        local result=self.runtime.itemResults
        if result then
            local offset=tonumber(draft.itemOffset) or 0
            if offset>=#result.items then offset=0 end
            local rows=math.min(10,#result.items-offset)
            local r=self:Section(self:Text("search")..": "..result.query.." ("..#result.items..")",100+rows*36+(#result.items>10 and 50 or 0))
            if result.capped then self:Note(r,1,self:Text("lookup_cap")) elseif rows==0 then self:Note(r,1,self:Text("no_results")) end
            for i=1,rows do
                local item=result.items[offset+i]
                local button=W:Button(r,item.id.." · "..item.name,function() draft.item=item.id;self:Render() end,r:GetWidth()-28)
                anchor(button,r,14,-88-(i-1)*36)
            end
            if #result.items>10 then
                local width=(r:GetWidth()-42)/2
                anchor(W:Button(r,"<-",function() draft.itemOffset=math.max(0,offset-10);self:Render() end,width),r,14,-88-rows*36)
                anchor(W:Button(r,"->",function() if offset+10<#result.items then draft.itemOffset=offset+10;self:Render() end end,width),r,width+28,-88-rows*36)
            end
        end
        local give=self:Section(self:Text("give"),165)
        self:Field(give,1,1,"Item ID / item link","item","");self:Field(give,2,1,self:Text("count"),"count",1)
        self:Control(give,1,2,self:Text("give"),function() draft.direction="give";run("gm.item") end)
        self:Control(give,2,2,self:Text("remove"),function() draft.direction="remove";run("gm.item") end)
    elseif self.page=="level" then
        local s=self:Section(self:Text("level"),295)
        self:Field(s,1,1,self:Text("absolute"),"absolute",80);self:Field(s,2,1,self:Text("delta"),"delta",1)
        self:Control(s,1,2,self:Text("absolute"),function() run("gm.level",{value=draft.absolute}) end)
        self:Control(s,2,2,self:Text("delta"),function() run("gm.level_delta",{value=draft.delta}) end)
        self:Field(s,1,3,self:Text("freepoints"),"points",71)
        self:Control(s,2,3,self:Text("freepoints"),function() run("gm.talentpoints",{value=draft.points}) end)
        self:Control(s,1,4,self:Text("reset"),function() run("gm.reset_talents",{}) end)
        local basic=self:Section(self:Text("gm"),165)
        for i,id in ipairs({"revive","appear","summon","pinfo"}) do
            self:Control(basic,(i-1)%2+1,math.floor((i-1)/2)+1,self:Text(id),function() run("gm."..id,{}) end)
        end
    elseif self.page=="skills" then
        local s=self:Section(self:Text("professions"),360);local options={}
        for _,p in ipairs(self.modules.gm.professions) do options[#options+1]={p[1],p[2]} end
        self:Choice(s,1,1,self:Text("professions"),"skill",options,171)
        self:Field(s,2,1,self:Text("skills_current"),"value",450);self:Field(s,1,2,self:Text("skills_max"),"maximum",450)
        self:Control(s,2,2,self:Text("skill"),function() run("gm.setskill") end)
        self:Control(s,1,3,self:Text("recipes"),function() run("gm.recipes") end)
        self:Control(s,2,3,self:Text("maxskill"),function() run("gm.maxskill") end)
        self:Control(s,1,4,self:Text("crafts"),function() run("gm.crafts",{}) end)
        self:Note(s,5,self:Text("recipes")..": rank + Skill + recipes.\n"..self:Text("crafts")..": self.")
        local lookup=self:Section(self:Text("search")..": Skill",165)
        self:Field(lookup,1,1,self:Text("name"),"skillQuery","")
        self:Control(lookup,2,1,self:Text("search"),function() local op,err=self:Run("gm.lookup_skill",{query=draft.skillQuery});if not op then self:ShowError(err) end end)
        self:Field(lookup,1,2,"Skill ID","customSkill","")
        self:Control(lookup,2,2,self:Text("skill"),function() run("gm.setskill",{skill=draft.customSkill,value=draft.value,maximum=draft.maximum}) end)
    elseif self.page=="money" then
        local s=self:Section(self:Text("money"),295)
        self:Field(s,1,1,"Gold","gold",0);self:Field(s,2,1,"Silver","silver",0);self:Field(s,1,2,"Copper","copper",0)
        self:Control(s,1,3,self:Text("give"),function() draft.direction="give";run("gm.money") end)
        self:Control(s,2,3,self:Text("remove"),function() draft.direction="remove";run("gm.money") end)
        self:Note(s,4,self:Text("boundary"))
    elseif self.page=="catalog" then
        local s=self:Section(self:Text("catalog"),165)
        local q=self:Field(s,1,1,self:Text("search"),"query","");q.enter=function() self:Render() end
        self:Control(s,2,1,self:Text("search"),function() draft.offset=0;self:Render() end)
        self:Note(s,2,"665 core + 43 module registrations. "..self:Text("unreviewed"))
        local rows={};local query=(draft.query or ""):lower()
        for _,row in ipairs(self.Catalog) do if (row.command.." "..row.route):lower():find(query,1,true) then rows[#rows+1]=row end end
        local list=self:Section(self:Text("catalog").." ("..#rows..")",530)
        local offset=tonumber(draft.offset) or 0
        for i=1,10 do local row=rows[offset+i];if row then
            local button=W:Button(list,row.command,function()
                local destination=reviewed[row.command] or (row.command:match("^dm ") and "dungeonmaster")
                if destination then
                    if self.modules[destination] and self.modules[destination].presence~="present" then self:ShowError("module_note") else self:Render(destination) end
                else self:Print(row.route.." · "..self:Text("unreviewed")) end
            end,list:GetWidth()-28);anchor(button,list,14,-36-(i-1)*40)
        end end
        self:Control(list,1,8,"<-",function() draft.offset=math.max(0,offset-10);self:Render() end)
        self:Control(list,2,8,"->",function() if offset+10<#rows then draft.offset=offset+10;self:Render() end end)
    elseif self.page=="dungeonmaster" then
        local s=self:Section(self:Text("dungeonmaster"),230)
        self:Control(s,1,1,self:Text("dm_in"),function() run("dm.in",{}) end)
        self:Control(s,2,1,self:Text("dm_out"),function() run("dm.out",{}) end)
        self:Control(s,1,2,self:Text("dm_leave"),function() run("dm.leave",{}) end)
        self:Control(s,2,2,self:Text("status"),function() self:Run("dm.status",{}) end)
        self:Field(s,1,3,self:Text("session"),"session","")
        self:Control(s,2,3,self:Text("inspect"),function() self:Run("dm.inspect",draft) end)
        local travel=self:Section(self:Text("dm_admin"),295)
        self:Control(travel,1,1,"Teleport in",function() draft.direction="in";run("dm.travel") end)
        self:Control(travel,2,1,"Teleport out",function() draft.direction="out";run("dm.travel") end)
        self:Choice(travel,1,2,self:Text("mode"),"mode",{{0,"Party 5"},{1,"Raid 10"},{2,"Raid 25"}},0)
        self:Choice(travel,2,2,self:Text("tier"),"tier",{{0,"Normal"},{1,"Heroic"},{2,"Mythic"}},0)
        self:Control(travel,1,3,self:Text("start"),function() run("dm.start") end)
        self:Control(travel,2,3,self:Text("session_end"),function() run("dm.end") end)
        self:Control(travel,1,4,self:Text("dm_cooldown"),function() run("dm.clearcooldown",{}) end)
        self:Control(travel,2,4,self:Text("dm_reload"),function() run("dm.reload",{}) end)
        local rogue=self:Section(self:Text("rogue_sessions"),165)
        self:Field(rogue,1,1,"Difficulty ID","difficulty",1);self:Field(rogue,2,1,"Theme ID","theme",1)
        self:Control(rogue,1,2,"Roguelike",function() run("dm.rogue") end)
        self:Control(rogue,2,2,self:Text("session_count"),function() self:Run("dm.list",{}) end)
    elseif self.page=="playerbots" then
        local s=self:Section(self:Text("playerbots"),295)
        local options={};for _,c in ipairs(self.modules.playerbots.classes) do options[#options+1]={c,self.modules.playerbots.classNames[c]} end
        self:Choice(s,1,1,"Class","class",options,"paladin")
        self:Control(s,2,1,self:Text("add_class"),function() run("bots.addclass") end)
        self:Control(s,1,2,self:Text("add_name"),function() run("bots.add",{}) end)
        self:Control(s,2,2,self:Text("remove_name"),function() run("bots.remove",{}) end)
        self:Control(s,1,3,self:Text("roster"),function() self.modules.playerbots:Probe() end)
        self:Choice(s,1,4,"Party / Raid","size",{{5,"Party 5"},{10,"Raid 10"},{25,"Raid 25"}},5)
        self:Choice(s,2,4,self:Text("role"),"role",{{"tank","Tank"},{"healer","Healer"},{"dps","DPS"}},"dps")
        local plan=self:Section(self:Text("comp_control"),230)
        self:Control(plan,1,1,self:Text("preview"),function()
            local members={};local raid=GetNumRaidMembers();local count=raid>0 and raid-1 or GetNumPartyMembers()
            for _=1,count do members[#members+1]={role="unknown"} end
            local p,err=self.modules.playerbots:Composition(draft.size,draft.role,members)
            if not p then self:ShowError(err)
            elseif p.unknown>0 then self:Print("Roster: "..p.existing.." · ? Role: "..p.unknown.." · slots: "..p.openSlots.." · "..self:Text("comp_manual"))
            else self:Print("Tank "..p.missing.tank.." / Healer "..p.missing.healer.." / DPS "..p.missing.dps.." · "..self:Text("comp_manual")) end
        end)
        for i,command in ipairs({"follow","stay","attack"}) do self:Control(plan,(i-1)%2+1,math.floor((i-1)/2)+2,command,function()
            local ok,err=self.modules.playerbots:Whisper(self.window.name.edit:GetText(),command);if not ok then self:ShowError(err) else self:Print(self:Text("sent")) end
        end) end
    elseif self.page=="fastforward" then
        local FF=self.modules.fastforward
        local function invalidate()
            draft.build=nil;self.runtime.ffSpecs=nil;self.runtime.ffSpecName=nil;self.runtime.ffPreview=nil
            self.runtime.ffSpecSerial=(self.runtime.ffSpecSerial or 0)+1;self.runtime.ffPreviewSerial=(self.runtime.ffPreviewSerial or 0)+1
            self:Render()
        end
        local mode=self:Section(self:Text("fastforward"),230)
        local selector=self:Choice(mode,1,1,self:Text("mode"),"mode",{{"apply",self:Text("ff_existing")},{"reserve",self:Text("ff_new")}},"apply")
        selector.callback=function(value) draft.mode=value;invalidate() end
        local reserve=draft.mode=="reserve"
        if reserve then
            self:Field(mode,2,1,self:Text("ff_account"),"account","")
            local class=self:Choice(mode,1,2,"Class","class",FF.classes,"paladin")
            class.callback=function(value) draft.class=value;invalidate() end
            self:Note(mode,3,self:Text("ff_reserve_note"))
        else self.window.ffClassNote=self:Note(mode,2,self:Text("ff_existing_note")) end
        local query=reserve and draft.class or self.window.name.edit:GetText()
        local s=self:Section(self:Text("gear_profile"),390)
        self:Choice(s,1,1,"Level","level",{{60,"60"},{70,"70"},{80,"80"}},80)
        self:Choice(s,2,1,self:Text("gear_profile"),"gear",{{"normal","Normal"},{"heroic","Heroic"},{"pre-raid","Pre-raid"}},"pre-raid")
        local specs=self.runtime.ffSpecs;local choices={}
        if specs and specs.name==query then
            for _,entry in ipairs(specs.entries) do choices[#choices+1]={entry.role.."/"..entry.spec,entry.role.." / "..entry.spec} end
        end
        self.window.ffChoice=self:Choice(s,1,2,self:Text("role").." / Spec","build",choices,choices[1] and choices[1][1])
        self:Control(s,2,2,self:Text("profiles"),function() local op,err=self:Run("ff.profiles",{});if not op then self:ShowError(err) end end)
        self:Control(s,1,3,self:Text("specs"),function()
            local op,err=FF:ReadSpecs(query,function(known)
            local first=known.entries[1];draft.build=first and first.role.."/"..first.spec or nil
            if self.window:IsShown() and self.page=="fastforward" then self:Render() end
            end);if not op then self:ShowError(err) end
        end)
        local function profile()
            draft.name=self.window.name.edit:GetText();draft.role,draft.spec=tostring(draft.build or ""):match("^([^/]+)/(.+)$")
        end
        if not reserve then self:Control(s,2,3,self:Text("preview"),function()
            profile();local op,err=self:Run("ff.preview",draft);if not op then self:ShowError(err) end
        end) end
        self:Control(s,1,4,self:Text(reserve and "ff_reserve" or "apply"),function() profile();run(reserve and "ff.reserve" or "ff.apply") end)
        anchor(W:Label(s,"Class: "..(specs and specs.name==query and specs.class or "?").."\n"..self:Text("ff_apply_note"),s:GetWidth()-28,85),s,14,-292)
        local jobs=self:Section(self:Text("ff_jobs"),360)
        local options={};local ledger=FF:Journal()
        for id,entry in pairs(ledger or {}) do if entry.owner==self:Identity() then options[#options+1]={id,id.." / "..self:Text("ff_"..entry.state)} end end
        table.sort(options,function(a,b) return a[1]<b[1] end)
        local choose=self:Choice(jobs,1,1,self:Text("ff_saved"),"key",options,"")
        choose.callback=function(value) draft.key=value;self.runtime.ffSelectedKey=value;self:Render() end
        self:Field(jobs,2,1,self:Text("job_key"),"key","")
        self:Control(jobs,1,2,self:Text("status"),function()
            local lookup=draft.key~="" and draft.key or self.runtime.ffSelectedKey
            local op,err=self:Run("ff.status",{key=lookup});if not op then self:ShowError(err) end
        end)
        self:Control(jobs,2,2,self:Text("ff_cancel"),function() run("ff.cancel",{key=draft.key~="" and draft.key or self.runtime.ffSelectedKey}) end)
        self:Control(jobs,1,3,self:Text("ff_forget"),function()
            local id=draft.key~="" and draft.key or self.runtime.ffSelectedKey
            self:ReviewLocal(self:Text("ff_forget_note").."\n\n"..tostring(id or "?"),function()
                local ok,err=FF:Forget(id);if ok then draft.key="";self:Render() else self:ShowError(err) end
            end)
        end)
        self:Control(jobs,2,3,self:Text("ff_refresh"),function() self:Render() end)
        self.window.ffJobSummary=anchor(W:Label(jobs,FF:Summary(),jobs:GetWidth()-28,110),jobs,14,-228)
    end
    local response=self.runtime.lastOperation
    if response and #response.lines>0 then
        local s=self:Section(self:Text("response"),200)
        self:Note(s,1,self:Text(response.state).."\n"..self:Text("response")..": ElvUI / Realm Tools")
        self:Control(s,1,2,self:Text("response"),function() self:OpenHelp("responses") end)
    end
    self.window.body:SetHeight(self.cursorY+10);self.window.scroll:SetVerticalScroll(0)
    self:RefreshStatus()
end

function RT:Open(page)
    if InCombatLockdown() then self.pendingPage=page or "items";self:Print(self:Text("combat"));return end
    if not self.initialized then return end
    if self.modules[page] and page~="gm" and self.modules[page].presence~="present" then self:ShowError("module_note");return end
    self:CreateWindow();self.window:Show();self:Render(page)
end
