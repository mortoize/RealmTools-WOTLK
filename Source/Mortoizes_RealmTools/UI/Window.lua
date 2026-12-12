local _,ns=...
local RT=ns.RT;local W=RT.Widgets
local pages={{"overview","overview"},{"playerbots","playerbots"},{"dungeonmaster","dungeonmaster"},{"instancetools","instancetools"},{"items","items",true},{"level","level",true},{"skills","skills",true},{"money","money",true},{"catalog","catalog",true},{"fastforward","fastforward",true},{"treasure","treasure",true},{"history","history"}}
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
    self:ShowReviewText(self:Text("review").."\n\n"..(operation.feature or operation.action).."\n"..(operation.target and operation.target.name or self:Text("scope")).."\n\n"..(operation.reviewText or operation.command)..(id=="ff.reserve" and "\n\n"..self:Text("ff_reserve_note") or ""))
    f:Show()
end
function RT:ReviewLocal(text,callback)
    self.reviewOperation=nil;self.reviewLocal=callback
    self:ShowReviewText(text);self.window.review:Show()
end
function RT:ShowReviewText(text)
    local review=self.window.review;review.text:SetText(text)
    review.content:SetHeight(math.max(260,review.text:GetStringHeight()+10));review.scroll:SetVerticalScroll(0)
end

function RT:CreateWindow()
    if self.window then return end
    local f=CreateFrame("Frame","RealmToolsWindow",UIParent)
    local settings=self.db.window
    f:SetTemplate("Transparent");f:SetFrameStrata("DIALOG");f:SetSize(self.Validate.Integer(settings.width,480,4096) or 1080,self.Validate.Integer(settings.height,420,2160) or 740)
    local x=self.Validate.Integer(settings.x,-10000,10000) or 0;local y=self.Validate.Integer(settings.y,-10000,10000) or 0
    f:SetPoint("CENTER",UIParent,"CENTER",x,y)
    f:SetClampedToScreen(true);f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(frame) frame:StopMovingOrSizing();self:SaveWindowGeometry() end)
    f:SetScript("OnHide",function() f:SetScript("OnUpdate",nil);if f.name then f.name.edit:ClearFocus() end;for _,w in ipairs(W.active) do if w.edit then w.edit:ClearFocus() end end;if self.ClearSensitiveDrafts then self:ClearSensitiveDrafts() end;self.reviewOperation=nil;self.reviewLocal=nil;f.review:Hide() end)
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
    f.useControl=use;f.probeControl=probe
    f.stopControl=W:Button(f,self:Text("stop_short"),function() self.Broker:Stop() end,120);f.stopControl:SetPoint("TOPRIGHT",-48,-8);W:Persist()
    f.targetState=f:CreateFontString(nil,"OVERLAY");W.Font(f.targetState);f.targetState:SetPoint("TOPLEFT",16,-110)
    f.navScroll=CreateFrame("ScrollFrame","RealmToolsNavigationScroll",f,"UIPanelScrollFrameTemplate")
    f.navScroll:SetPoint("TOPLEFT",16,-145);f.navScroll:SetPoint("BOTTOMLEFT",16,48);f.navScroll:SetWidth(190)
    self.E:GetModule("Skins"):HandleScrollBar(f.navScroll.ScrollBar or _G.RealmToolsNavigationScrollScrollBar)
    f.navBody=CreateFrame("Frame",nil,f.navScroll);f.navBody:SetSize(174,600);f.navScroll:SetScrollChild(f.navBody)
    for i,row in ipairs(pages) do
        local page,label=row[1],row[2]
        local b=W:Button(f.navBody,self:Text(label),function()
            if self.db.modules[page]==false then self:ShowError("disabled");return end
            self:Render(page)
        end,174)
        anchor(b,f.navBody,0,-(i-1)*38);W:Persist();f.navigation[page]=b
        b:HookScript("OnLeave",function() self:RefreshStatus() end)
    end
    f.helpControl=W:Button(f.navBody,self:Text("help"),function() self:OpenHelp() end,174);W:Persist()
    f.scroll=CreateFrame("ScrollFrame","RealmToolsScrollFrame",f,"UIPanelScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT",222,-144);f.scroll:SetPoint("BOTTOMRIGHT",-34,48)
    self.E:GetModule("Skins"):HandleScrollBar(f.scroll.ScrollBar or _G[(f.scroll:GetName() or "").."ScrollBar"])
    f.body=CreateFrame("Frame",nil,f.scroll);f.body:SetSize(800,1000);f.scroll:SetScrollChild(f.body)
    f.status=f:CreateFontString(nil,"OVERLAY");W.Font(f.status);f.status:SetPoint("BOTTOMLEFT",16,15);f.status:SetPoint("BOTTOMRIGHT",-16,15);f.status:SetJustifyH("LEFT")
    local review=CreateFrame("Frame",nil,f);review:SetTemplate("Transparent");review:SetFrameStrata("FULLSCREEN_DIALOG");review:SetSize(640,350);review:SetPoint("CENTER");review:EnableMouse(true)
    review:SetBackdropBorderColor(unpack(self.gold));f.review=review
    review.scroll=CreateFrame("ScrollFrame","RealmToolsReviewScroll",review,"UIPanelScrollFrameTemplate");review.scroll:SetPoint("TOPLEFT",18,-18);review.scroll:SetPoint("BOTTOMRIGHT",-36,70)
    self.E:GetModule("Skins"):HandleScrollBar(review.scroll.ScrollBar or _G.RealmToolsReviewScrollScrollBar)
    review.content=CreateFrame("Frame",nil,review.scroll);review.content:SetSize(580,260);review.scroll:SetScrollChild(review.content)
    review.text=review.content:CreateFontString(nil,"OVERLAY");W.Font(review.text);review.text:SetPoint("TOPLEFT");review.text:SetWidth(570);review.text:SetJustifyH("LEFT");review.text:SetJustifyV("TOP")
    local send=W:Button(review,self:Text("execute"),function()
        local op,callback=self.reviewOperation,self.reviewLocal;self.reviewOperation=nil;self.reviewLocal=nil;review:Hide()
        if callback then callback();return end
        local result,err=self:Execute(op);if not result then self:ShowError(err) end
    end,280);send:SetPoint("BOTTOMLEFT",18,18);W:Persist()
    local cancel=W:Button(review,self:Text("cancel"),function() self.reviewOperation=nil;self.reviewLocal=nil;review:Hide() end,280);cancel:SetPoint("BOTTOMRIGHT",-18,18);W:Persist()
    review.send=send;review.cancel=cancel
    review:Hide()
    f:SetResizable(true)
    f.grip=CreateFrame("Button",nil,f);f.grip:SetSize(24,24);f.grip:SetPoint("BOTTOMRIGHT",-2,2);f.grip:SetText("\\");f.grip:SetNormalFontObject(GameFontNormal)
    f.grip:SetScript("OnMouseDown",function() if not InCombatLockdown() then f:StartSizing("BOTTOMRIGHT") end end)
    f.grip:SetScript("OnMouseUp",function() f:StopMovingOrSizing();self:LayoutWindow(true) end)
    f:SetScript("OnSizeChanged",function()
        if self.layingOut then return end
        f.layoutAt=GetTime()+.12
        f:SetScript("OnUpdate",function()
            if GetTime()<f.layoutAt then return end
            f:SetScript("OnUpdate",nil)
            if InCombatLockdown() then self.pendingReflow=true else self:LayoutWindow(true) end
        end)
    end)
    self:LayoutWindow(false)
    tinsert(UISpecialFrames,"RealmToolsWindow")
end
function RT:RefreshNavigation()
    local f=self.window;if not f then return end
    local y=0;local gap=math.max(38,W:FontSize()+22)
    for _,row in ipairs(pages) do local b=f.navigation[row[1]]
        if not row[3] or self.db.gmView then
            b:ClearAllPoints();anchor(b,f.navBody,0,-y);b:SetText(self:Text(row[2]));b.tooltip=self:Text(row[2]);b:Show();y=y+gap
        else b:Hide() end
    end
    f.helpControl:ClearAllPoints();anchor(f.helpControl,f.navBody,0,-y);f.navBody:SetHeight(y+gap+4)
end
function RT:SaveWindowGeometry()
    if self.readOnly or not self.window then return end
    local f=self.window;local settings=self.db.window
    settings.width=math.floor(f:GetWidth());settings.height=math.floor(f:GetHeight())
    if f.GetCenter then
        local x,y=f:GetCenter()
        if x and y then settings.x=math.floor(x-UIParent:GetWidth()/2);settings.y=math.floor(y-UIParent:GetHeight()/2) end
    end
end
function RT:RefreshWindowStrings()
    local f=self.window
    f.name.label:SetText(self:Text("target"));f.name.tooltip=self:Text("target")
    for _,pair in ipairs({{f.useControl,"selected"},{f.probeControl,"check"},{f.stopControl,"stop_short"},{f.helpControl,"help"},{f.review.send,"execute"},{f.review.cancel,"cancel"}}) do pair[1]:SetText(self:Text(pair[2]));pair[1].tooltip=self:Text(pair[2]) end
    f.stopControl.tooltip=self:Text("stop")
end
function RT:LayoutWindow(render)
    local f=self.window;if not f or self.layingOut then return end
    self.layingOut=true
    local mw,mh=math.max(480,UIParent:GetWidth()-32),math.max(420,UIParent:GetHeight()-32)
    f:SetMinResize(math.min(900,mw),math.min(600,mh));f:SetMaxResize(mw,mh)
    f:SetSize(math.min(mw,math.max(math.min(900,mw),f:GetWidth())),math.min(mh,math.max(math.min(600,mh),f:GetHeight())))
    local width=(f:GetWidth()-62)/3
    f.name:SetWidth(width);f.useControl:SetWidth(width);f.probeControl:SetWidth(width)
    f.useControl:GetFontString():SetWidth(width-16);f.probeControl:GetFontString():SetWidth(width-16)
    local nameY=math.max(44,W:FontSize()+24);local inputY=nameY+f.name.label:GetHeight()+4
    f.name:ClearAllPoints();anchor(f.name,f,16,-nameY)
    f.useControl:ClearAllPoints();anchor(f.useControl,f,30+width,-inputY)
    f.probeControl:ClearAllPoints();anchor(f.probeControl,f,44+2*width,-inputY)
    f.body:SetWidth(f:GetWidth()-264)
    f.header:SetWidth(f:GetWidth()-190);f.header:SetHeight(math.max(26,W:FontSize()+7));f.header:SetJustifyH("LEFT")
    local targetY=math.max(110,nameY+f.name:GetHeight()+12);local bodyY=math.max(144,targetY+W:FontSize()+20)
    local footer=math.max(30,W:FontSize()*2+4)
    f.targetState:ClearAllPoints();anchor(f.targetState,f,16,-targetY);f.targetState:SetWidth(f:GetWidth()-32);f.status:SetHeight(footer)
    f.scroll:ClearAllPoints();f.scroll:SetPoint("TOPLEFT",f,"TOPLEFT",222,-bodyY);f.scroll:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-34,footer+18)
    f.navScroll:ClearAllPoints();f.navScroll:SetPoint("TOPLEFT",f,"TOPLEFT",16,-bodyY-1);f.navScroll:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",16,footer+18)
    local rw=math.min(640,f:GetWidth()-36);local rh=math.min(420,f:GetHeight()-36)
    f.review:SetSize(rw,rh);f.review.content:SetWidth(rw-58);f.review.text:SetWidth(rw-68)
    f.review.send:SetWidth((rw-54)/2);f.review.cancel:SetWidth((rw-54)/2)
    self.layingOut=nil;self:RefreshNavigation()
    if render then self:SaveWindowGeometry() end
    if render and self.page then self:Render() end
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
    f.title:ClearAllPoints();anchor(f.title,f,12,-5);f.title:SetWidth(f:GetWidth()-24);f.title:SetHeight(W:FontSize()+7);f.title:SetWordWrap(false);f.title:SetJustifyV("TOP")
    f.layoutRows={};f.layoutBaseHeight=nil
    f:ClearAllPoints();anchor(f,self.window.body,0,-self.cursorY);f.title:SetText("|cffd7b56d"..title.."|r");f:Show()
    self.cursorY=self.cursorY+height+14
    return f
end
function RT:PlaceControl(frame,section,col,row,offset)
    section.layoutRows[#section.layoutRows+1]={frame=frame,row=row,offset=offset or 0}
    return frame
end
function RT:ReflowSections()
    local cursor=0
    for i=1,self.sectionIndex do
        local s=self.window.sections[i];local heights={};local maximum=0
        for _,cell in ipairs(s.layoutRows) do heights[cell.row]=math.max(heights[cell.row] or 55,cell.frame:GetHeight());maximum=math.max(maximum,cell.row) end
        local extra=0
        for row=1,maximum do
            for _,cell in ipairs(s.layoutRows) do if cell.row==row then
                local point=cell.frame.realmLayoutX
                cell.frame:ClearAllPoints();anchor(cell.frame,s,point,-32-(row-1)*65-extra-(cell.offset or 0))
            end end
            extra=extra+math.max(0,(heights[row] or 55)-55)
        end
        s.layoutBaseHeight=s.layoutBaseHeight or s:GetHeight()
        s:SetHeight(s.layoutBaseHeight+extra);s:ClearAllPoints();anchor(s,self.window.body,0,-cursor);cursor=cursor+s:GetHeight()+14
    end
    self.cursorY=cursor
end
function RT:Field(section,col,row,label,key,default)
    local draft=self.runtime.drafts[self.page];if draft[key]==nil then draft[key]=default or "" end
    local width=(section:GetWidth()-42)/2
    local f=anchor(W:Input(section,label,draft[key],function(value) draft[key]=value end,width),section,14+(col-1)*(width+14),-32-(row-1)*65);f.realmLayoutX=14+(col-1)*(width+14)
    return self:PlaceControl(f,section,col,row)
end
function RT:Choice(section,col,row,label,key,options,default)
    local draft=self.runtime.drafts[self.page];if draft[key]==nil then draft[key]=default end
    local width=(section:GetWidth()-42)/2
    local f=anchor(W:Select(section,label,options,draft[key],function(value) draft[key]=value end,width),section,14+(col-1)*(width+14),-32-(row-1)*65);f.realmLayoutX=14+(col-1)*(width+14)
    return self:PlaceControl(f,section,col,row)
end
function RT:Control(section,col,row,text,callback)
    local width=(section:GetWidth()-42)/2
    local f=anchor(W:Button(section,text,callback,width),section,14+(col-1)*(width+14),-34-(row-1)*65);f.realmLayoutX=14+(col-1)*(width+14)
    return self:PlaceControl(f,section,col,row,2)
end
function RT:Note(section,row,text)
    local f=anchor(W:Label(section,text,section:GetWidth()-28,55),section,14,-32-(row-1)*65);f.realmLayoutX=14
    f:SetHeight(math.max(55,f.text:GetStringHeight()+6))
    return self:PlaceControl(f,section,1,row)
end

function RT:Render(page)
    if not self.window then self:CreateWindow() end
    self.page=page or self.page or "overview";self.runtime.drafts[self.page]=self.runtime.drafts[self.page] or {}
    self:RefreshWindowStrings()
    local draft=self.runtime.drafts[self.page]
    if self.ClearSensitiveDrafts then self:ClearSensitiveDrafts() end
    W:ReleaseAll()
    for _,section in ipairs(self.window.sections) do section:Hide() end
    self.window.review:Hide();self.reviewOperation=nil;self.reviewLocal=nil
    self.window.ffChoice=nil;self.window.ffClassNote=nil;self.window.ffJobSummary=nil;self.window.teamSummary=nil;self.window.botSummary=nil;self.window.inspectSummary=nil
    self.sectionIndex=0;self.cursorY=0
    local title=self:Section(self:Text(titles[self.page] or "gm"),100)
    self:Note(title,1,self:Text(self.modules[self.page] and self.modules[self.page].presence~="present" and "module_note" or "target_note"))
    local function run(id,args) self:Review(id,args or draft) end
    if self.page=="overview" then self:RenderOverview()
    elseif self.page=="history" then self:RenderHistory()
    elseif self.page=="items" then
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
                button.itemLink=item.link or "item:"..item.id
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
        local rank=self:Section(self:Text("profession_rank"),295);local profs={}
        for _,p in ipairs(self.modules.gm.professions) do profs[#profs+1]={p[1],p[2]} end
        local profession=self:Choice(rank,1,1,self:Text("professions"),"skill",profs,171)
        profession.callback=function(value) draft.skill=value;draft.rank=0;draft.value="";draft.maximum="";self:Render() end
        local ranks=self.ProfessionRanks[tonumber(draft.skill)] or self.ProfessionRanks[171];local choices={{0,self:Text("profession_choose_rank")}}
        for i,r in ipairs(ranks) do choices[#choices+1]={i,r.label.." · "..r.cap} end
        if not ranks[tonumber(draft.rank)] then draft.rank=0 end
        if draft.maximum==nil then draft.maximum="" end
        if draft.value==nil then draft.value="" end
        local choice=self:Choice(rank,2,1,self:Text("rank"),"rank",choices,0)
        choice.callback=function(value) draft.rank=value;draft.maximum=ranks[value] and ranks[value].cap or "";draft.value=draft.maximum;self:Render() end
        self:Control(rank,1,2,self:Text("profession_rank"),function() run("gm.profession_rank") end)
        self:Note(rank,3,self:Text("profession_rank_hint"))
        local s=self:Section(self:Text("professions"),360);local options={}
        for _,p in ipairs(self.modules.gm.professions) do options[#options+1]={p[1],p[2]} end
        self:Field(s,1,1,self:Text("skills_current"),"value",450);self:Field(s,2,1,self:Text("skills_max"),"maximum",450)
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
        self:Control(s,1,3,self:Text("money_add"),function() draft.direction="give";run("gm.money") end)
        self:Control(s,2,3,self:Text("money_remove"),function() draft.direction="remove";run("gm.money") end)
        self:Note(s,4,self:Text("boundary"))
        local mail=self:Section(self:Text("money_mail"),165)
        self:Control(mail,1,1,self:Text("money_mail"),function() self:OpenNative(self.Native.byCommand["send money"]) end)
        self:Note(mail,2,self:Text("money_mail_note"))
    elseif self.page=="catalog" then
        self:RenderNativeCatalog()
    elseif self.page=="native" then self:RenderNativeForm()
    elseif self.page=="playerbots" then self:RenderPlayerbots()
    elseif self.page=="dungeonmaster" then self:RenderDungeonMaster()
    elseif self.page=="instancetools" then self:RenderGossip("instancetools")
    elseif self.page=="treasure" then self:RenderTreasure()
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
            for _,entry in ipairs(specs.entries) do choices[#choices+1]={entry.role.."/"..entry.spec,FF:RoleLabel(entry.role).." / "..FF:SpecLabel(entry.spec)} end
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
            profile();local op,err=self:Run("ff.preview",draft,function() if self.window:IsShown() and self.page=="fastforward" then self:Render() end end);if not op then self:ShowError(err) end
        end) end
        self:Control(s,1,4,self:Text(reserve and "ff_reserve" or "apply"),function() profile();run(reserve and "ff.reserve" or "ff.apply") end)
        anchor(W:Label(s,"Class: "..FF:ClassLabel(specs and specs.name==query and specs.class or "?").."\n"..self:Text("ff_apply_note"),s:GetWidth()-28,85),s,14,-292)
        if not reserve then self:RenderFastForwardPlan(draft) end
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
    self:RenderRelated()
    local response=self.runtime.lastOperation
    if response and #response.lines>0 then
        local s=self:Section(self:Text("response"),200)
        self:Note(s,1,self:Text(response.state).."\n"..self:Text("response")..": ElvUI / Realm Tools")
        self:Control(s,1,2,self:Text("response"),function() self:OpenHelp("responses") end)
    end
    self:ReflowSections();self.window.body:SetHeight(self.cursorY+10);self.window.scroll:SetVerticalScroll(0)
    self:RefreshNavigation()
    self:RefreshStatus()
end

function RT:Open(page)
    if InCombatLockdown() then self.pendingPage=page or "items";self:Print(self:Text("combat"));return end
    if not self.initialized then return end
    self:CreateWindow();self:LayoutWindow(false);self.window:Show();self:Render(page)
end
