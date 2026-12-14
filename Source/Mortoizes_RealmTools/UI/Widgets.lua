local _,ns=...
local RT=ns.RT
local W={pools={},active={},persistent={},serial=0};RT.Widgets=W
local function font(object)
    local E=RT.E
    if object.FontTemplate then object:FontTemplate()
    else object:SetFont(E.media.normFont,(E.db.general and E.db.general.fontSize) or 12,(E.db.general and E.db.general.fontStyle) or "OUTLINE") end
end
W.Font=font
-- Original Button:GetFontString() can be nil for a newly created empty button.
-- Create and bind our own region before styling; never rely on lazy C creation.
function W:ButtonText(button)
    local text=button:GetFontString()
    if not text then
        text=button:CreateFontString(nil,"OVERLAY");button:SetFontString(text)
        text:SetPoint("LEFT",button,"LEFT",6,0);text:SetPoint("RIGHT",button,"RIGHT",-6,0);text:SetJustifyH("CENTER")
    end
    return text
end
function W:FontSize() return tonumber(RT.E.db.general and RT.E.db.general.fontSize) or 12 end
function W:SyncInput(frame)
    local edit=frame.edit;local border=edit and edit.backdrop
    if not border then return end
    -- Original 3.3.5 can draw a child backdrop over EditBox glyphs/caret.
    -- Keep the native Ace3 hierarchy: host -> backdrop -> actual EditBox.
    if border:GetParent()==edit then border:SetParent(frame);edit:SetParent(border) end
    border:EnableMouse(false)
    border:SetFrameLevel(frame:GetFrameLevel()+1)
    edit:SetFrameLevel(frame:GetFrameLevel()+2)
    local top=frame.inline and 0 or frame.label:GetHeight()+3
    border:ClearAllPoints();border:SetPoint("TOPLEFT",frame,"TOPLEFT",0,-top);border:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",0,0)
    edit:ClearAllPoints();edit:SetPoint("TOPLEFT",border,"TOPLEFT",2,-1);edit:SetPoint("BOTTOMRIGHT",border,"BOTTOMRIGHT",-2,1)
end
function W:Acquire(kind,parent)
    local pool=self.pools[kind] or {};self.pools[kind]=pool
    local f=table.remove(pool)
    if not f then
        local button=kind=="button" or kind=="selfbutton" or kind=="tablebutton"
        f=CreateFrame(button and "Button" or "Frame",nil,parent,kind=="selfbutton" and "SecureActionButtonTemplate" or nil)
        f.kind=button and "button" or kind;f.poolKind=kind
        if button then
            f:SetNormalFontObject(GameFontNormal);self:ButtonText(f);f:SetText("")
            RT.E:GetModule("Skins"):HandleButton(f)
            if kind=="selfbutton" then
                f:RegisterForClicks("LeftButtonUp");f:SetAttribute("*macrotext1","/target [nocombat] player\n/mrealmselfsend")
                f:SetScript("PreClick",function(frame) RT:PrepareSelfClick(frame) end)
                f:SetScript("PostClick",function(frame) RT:FinishSelfClick(frame) end)
            else f:SetScript("OnClick",function(self) if self.callback then self.callback() end end) end
        elseif kind=="input" then
            f.label=f:CreateFontString(nil,"OVERLAY");f.label:SetPoint("TOPLEFT");f.label:SetPoint("TOPRIGHT");f.label:SetJustifyH("LEFT")
            f.edit=CreateFrame("EditBox",nil,f);f.edit:SetPoint("TOPLEFT",0,-22);f.edit:SetPoint("BOTTOMRIGHT")
            f.edit:SetAutoFocus(false);f.edit:SetTextInsets(7,7,0,0);f.edit:SetMaxLetters(200)
            f.edit:EnableMouse(true);f.edit:EnableKeyboard(true)
            RT.E:GetModule("Skins"):HandleEditBox(f.edit)
            f.rest={f.edit.backdrop:GetBackdropBorderColor()}
            local function paint(off)
                local active=not off and not f.disabled and f.edit:HasFocus() and f.edit:IsVisible()
                if active and not f.focused then f.rest={f.edit.backdrop:GetBackdropBorderColor()};f.oldBlink=f.edit.GetBlinkSpeed and f.edit:GetBlinkSpeed() end
                if not active and f.focused and f.oldBlink and f.edit.SetBlinkSpeed then f.edit:SetBlinkSpeed(f.oldBlink) end
                f.focused=active
                f.painting=true;f.edit.backdrop:SetBackdropBorderColor(unpack(active and RT.blue or f.rest));f.painting=nil
                if active and f.edit.SetBlinkSpeed then f.edit:SetBlinkSpeed(.5) end
            end
            f.paint=paint
            if hooksecurefunc then
                hooksecurefunc(f.edit.backdrop,"SetBackdropBorderColor",function(_,r,g,b,a)
                    if f.focused and not f.painting then
                        if r~=RT.blue[1] or g~=RT.blue[2] or b~=RT.blue[3] then f.rest={r,g,b,a or 1} end
                        paint()
                    end
                end)
            end
            f.edit:SetScript("OnEditFocusGained",function() paint() end)
            f.edit:SetScript("OnEditFocusLost",function() paint(true) end)
            f.edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
            f.edit:SetScript("OnEnterPressed",function(self) self:ClearFocus();if f.enter then f.enter() end end)
            f.edit:SetScript("OnTextChanged",function(self) if f.callback then RT.runtime.inputRevision=(RT.runtime.inputRevision or 0)+1;f.callback(self:GetText()) end end)
            f.edit:HookScript("OnMouseDown",function(edit,button) if button=="LeftButton" and not f.disabled then edit:SetFocus() end end)
            f:SetScript("OnShow",function() f.edit.backdrop:Show();f.edit:Show();W:SyncInput(f) end)
            f:SetScript("OnHide",function() f.edit:ClearFocus();paint(true);f.edit:Hide();f.edit.backdrop:Hide() end)
        elseif kind=="select" then
            f.label=f:CreateFontString(nil,"OVERLAY");f.label:SetPoint("TOPLEFT");f.label:SetPoint("TOPRIGHT");f.label:SetJustifyH("LEFT")
            self.serial=self.serial+1
            f.menu=CreateFrame("Button","RealmToolsSelect"..self.serial,f)
            f.menu:SetNormalFontObject(GameFontHighlight or GameFontNormal)
            RT.E:GetModule("Skins"):HandleButton(f.menu)
            f.valueText=self:ButtonText(f.menu);_G[f.menu:GetName().."Text"]=f.valueText
            f.valueText:SetJustifyH("LEFT")
            f.arrow=f.menu:CreateFontString(nil,"OVERLAY");font(f.arrow);f.arrow:SetText("v");f.arrow:SetPoint("RIGHT",-7,0)
            f.menu:SetScript("OnClick",function() if not f.disabled then W:OpenSelect(f) end end)
            f:SetScript("OnHide",function() if W.picker and W.picker.owner==f then W:CloseSelect() end end)
        else
            f.text=f:CreateFontString(nil,"OVERLAY");f.text:SetAllPoints();f.text:SetJustifyH("LEFT");f.text:SetJustifyV("TOP")
        end
        f:EnableMouse(true)
        f:HookScript("OnSizeChanged",function(self)
            if self.kind=="button" then self:GetFontString():SetWidth(math.max(1,self:GetWidth()-12)) end
        end)
        f:HookScript("OnEnter",function()
            if GameTooltip and (f.tooltip or f.itemLink) then
                GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
                local ok=f.itemLink and type(GameTooltip.SetHyperlink)=="function" and pcall(GameTooltip.SetHyperlink,GameTooltip,f.itemLink)
                if not ok then GameTooltip:SetText(f.tooltip or "",nil,nil,nil,nil,true) end
                GameTooltip:Show()
            end
        end)
        f:HookScript("OnLeave",function() if GameTooltip and (f.tooltip or f.itemLink) then GameTooltip:Hide() end end)
    end
    f.callback=nil;f.enter=nil;f.tooltip=nil;f.itemLink=nil;f.accessAction=nil;f.accessArgs=nil;f.disabled=false;f.selected=nil;f.inline=nil;f.align=nil;f.quickTeleport=nil;f.jobId=nil;f.lease=(f.lease or 0)+1;f:SetParent(parent);f:ClearAllPoints();f:Show()
    for _,region in ipairs(f.tableRegions or {}) do region:Hide() end
    if f.edit then f.edit:SetPassword(false);f.sensitive=nil end
    self.active[#self.active+1]=f
    return f
end
function W:ReleaseAll()
    if self.CloseSelect then self:CloseSelect() end
    for _,f in ipairs(self.active) do
        f.callback=nil;f.enter=nil;f.tooltip=nil;f.itemLink=nil
        f:SetScript("OnUpdate",nil)
        if f.edit and f.sensitive then f.edit:SetText("");f.edit:SetPassword(false);f.sensitive=nil end
        if f.edit then f.edit:ClearFocus();f.paint(true) end
        f:Hide();f:ClearAllPoints();local pool=self.pools[f.poolKind or f.kind];pool[#pool+1]=f
    end
    self.active={}
end
function W:Persist()
    local f=table.remove(self.active);self.persistent[#self.persistent+1]=f;return f
end
function W:Input(parent,label,value,callback,width)
    local f=self:Acquire("input",parent);f.customInputHeight=nil;f:SetSize(width or 320,math.max(42,self:FontSize()*2+15))
    font(f.label);font(f.edit);f.label:Show();f.label:SetHeight(self:FontSize()+5);f.label:SetWordWrap(false);f.label:SetText(label);f.edit:SetText(tostring(value or ""));f.callback=callback;f.tooltip=label;self:SyncInput(f)
    return f
end
function W:Button(parent,label,callback,width,secure,poolKind)
    local f=self:Acquire(secure and "selfbutton" or poolKind=="tablebutton" and "tablebutton" or "button",parent);f:SetSize(width or 120,math.max(24,self:FontSize()+11));f:SetText(label);font(f:GetFontString());f:GetFontString():SetWidth((width or 120)-12);f:GetFontString():SetWordWrap(false);f.callback=callback;f.tooltip=label;f:Enable()
    self:TextColor(f:GetFontString())
    return f
end
function W:Label(parent,text,width,height)
    local f=self:Acquire("label",parent);f:SetSize(width or 650,height or 40);font(f.text);f.text:SetText(text);f.tooltip=text
    return f
end
function W:Select(parent,label,options,value,callback,width)
    local f=self:Acquire("select",parent);f:SetSize(width or 240,math.max(42,self:FontSize()*2+15));font(f.label);f.label:SetHeight(self:FontSize()+5);f.label:SetWordWrap(false);f.label:SetText(label);f.tooltip=label
    f.label:Show();f.menu:ClearAllPoints();f.menu:SetPoint("TOPLEFT",f,"TOPLEFT",0,-f.label:GetHeight()-3);f.menu:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,0)
    f.valueText:ClearAllPoints();f.valueText:SetPoint("LEFT",f.menu,"LEFT",7,0);f.valueText:SetPoint("RIGHT",f.menu,"RIGHT",-22,0);font(f.valueText);font(f.arrow);self:TextColor(f.valueText)
    f.options=options;f.value=value;f.callback=callback
    f.menu:Enable()
    f.menu:SetText(RT:Text("unknown"))
    for _,o in ipairs(options) do if o[1]==value then f.menu:SetText(o[2]);break end end
    return f
end
function W:Restyle()
    local function apply(f)
        if f.label then font(f.label) end
        if f.edit then font(f.edit);f.label:SetHeight(W:FontSize()+5);f:SetHeight(f.inline and W:RowHeight() or math.max(f.customInputHeight or 42,W:FontSize()*2+15));W:SyncInput(f);f.paint() end
        if f.kind=="check" then f:SetHeight(W:RowHeight()) end
        if f.menu then font(f.valueText);font(f.arrow);W:TextColor(f.valueText) end
        if f.text then font(f.text) end
        if f.kind=="button" then font(f:GetFontString());W:TextColor(f:GetFontString());f:SetHeight(W:RowHeight()) end
    end
    for _,f in ipairs(self.active) do apply(f) end
    for _,f in ipairs(self.persistent) do apply(f) end
    if RT.window then
        for _,text in ipairs({RT.window.header,RT.window.status,RT.window.targetState,RT.window.pageTitle,RT.window.scopeName,RT.window.review.text}) do font(text) end
        for _,section in ipairs(RT.window.sections) do font(section.title) end
    end
end
