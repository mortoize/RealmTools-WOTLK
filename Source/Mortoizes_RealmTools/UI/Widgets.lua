local _,ns=...
local RT=ns.RT
local W={pools={},active={},persistent={},serial=0};RT.Widgets=W
local function font(object)
    local E=RT.E
    if object.FontTemplate then object:FontTemplate()
    else object:SetFont(E.media.normFont,(E.db.general and E.db.general.fontSize) or 12,(E.db.general and E.db.general.fontStyle) or "OUTLINE") end
end
W.Font=font
function W:Acquire(kind,parent)
    local pool=self.pools[kind] or {};self.pools[kind]=pool
    local f=table.remove(pool)
    if not f then
        f=CreateFrame(kind=="button" and "Button" or "Frame",nil,parent)
        f.kind=kind
        if kind=="button" then
            f:SetNormalFontObject(GameFontNormal);f:SetText("")
            RT.E:GetModule("Skins"):HandleButton(f)
            f:SetScript("OnClick",function(self) if self.callback then self.callback() end end)
        elseif kind=="input" then
            f.label=f:CreateFontString(nil,"OVERLAY");f.label:SetPoint("TOPLEFT");f.label:SetPoint("TOPRIGHT");f.label:SetJustifyH("LEFT")
            f.edit=CreateFrame("EditBox",nil,f);f.edit:SetPoint("TOPLEFT",0,-22);f.edit:SetPoint("BOTTOMRIGHT")
            f.edit:SetAutoFocus(false);f.edit:SetTextInsets(7,7,0,0);f.edit:SetMaxLetters(200)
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
            f.edit:SetScript("OnTextChanged",function(self) if f.callback then f.callback(self:GetText()) end end)
            f:SetScript("OnHide",function() f.edit:ClearFocus();paint(true) end)
        elseif kind=="select" then
            f.label=f:CreateFontString(nil,"OVERLAY");f.label:SetPoint("TOPLEFT");f.label:SetJustifyH("LEFT")
            self.serial=self.serial+1
            f.menu=CreateFrame("Frame","RealmToolsSelect"..self.serial,f,"UIDropDownMenuTemplate")
            f.menu:SetPoint("TOPLEFT",-20,-18)
            RT.E:GetModule("Skins"):HandleDropDownBox(f.menu,200)
            UIDropDownMenu_Initialize(f.menu,function()
                for _,option in ipairs(f.options or {}) do
                    local info=UIDropDownMenu_CreateInfo()
                    local value,label=option[1],option[2]
                    info.text=label;info.checked=f.value==value
                    info.func=function() f.value=value;UIDropDownMenu_SetText(f.menu,label);if f.callback then f.callback(value) end end
                    UIDropDownMenu_AddButton(info)
                end
            end)
        else
            f.text=f:CreateFontString(nil,"OVERLAY");f.text:SetAllPoints();f.text:SetJustifyH("LEFT");f.text:SetJustifyV("TOP")
        end
    end
    f.callback=nil;f.enter=nil;f.disabled=false;f:SetParent(parent);f:ClearAllPoints();f:Show()
    self.active[#self.active+1]=f
    return f
end
function W:ReleaseAll()
    for _,f in ipairs(self.active) do
        f.callback=nil;f.enter=nil
        if f.edit then f.edit:ClearFocus();f.paint(true) end
        if f.menu and UIDROPDOWNMENU_OPEN_MENU==f.menu then CloseDropDownMenus() end
        f:Hide();f:ClearAllPoints();self.pools[f.kind][#self.pools[f.kind]+1]=f
    end
    self.active={}
end
function W:Persist()
    local f=table.remove(self.active);self.persistent[#self.persistent+1]=f;return f
end
function W:Input(parent,label,value,callback,width)
    local f=self:Acquire("input",parent);f:SetSize(width or 320,52)
    font(f.label);font(f.edit);f.label:SetText(label);f.edit:SetText(tostring(value or ""));f.callback=callback
    return f
end
function W:Button(parent,label,callback,width)
    local f=self:Acquire("button",parent);f:SetSize(width or 220,30);f:SetText(label);font(f:GetFontString());f.callback=callback;f:Enable()
    return f
end
function W:Label(parent,text,width,height)
    local f=self:Acquire("label",parent);f:SetSize(width or 650,height or 40);font(f.text);f.text:SetText(text)
    return f
end
function W:Select(parent,label,options,value,callback,width)
    local f=self:Acquire("select",parent);f:SetSize(width or 320,52);font(f.label);f.label:SetText(label)
    f.options=options;f.value=value;f.callback=callback
    UIDropDownMenu_SetWidth(f.menu,(width or 320)-25)
    UIDropDownMenu_SetText(f.menu,RT:Text("unknown"))
    for _,o in ipairs(options) do if o[1]==value then UIDropDownMenu_SetText(f.menu,o[2]);break end end
    return f
end
function W:Restyle()
    local function apply(f)
        if f.label then font(f.label) end
        if f.edit then font(f.edit);f.paint() end
        if f.text then font(f.text) end
        if f.kind=="button" then font(f:GetFontString()) end
    end
    for _,f in ipairs(self.active) do apply(f) end
    for _,f in ipairs(self.persistent) do apply(f) end
    if RT.window then
        for _,text in ipairs({RT.window.header,RT.window.status,RT.window.targetState,RT.window.review.text}) do font(text) end
        for _,section in ipairs(RT.window.sections) do font(section.title) end
    end
end
