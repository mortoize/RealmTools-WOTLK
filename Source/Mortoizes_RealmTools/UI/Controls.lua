local _,ns=...
local RT=ns.RT;local W=RT.Widgets
function W:RowHeight() return math.max(24,self:FontSize()+11) end
function W:TextColor(text)
    local c=RT.E.media.textcolor or HIGHLIGHT_FONT_COLOR or {r=1,g=1,b=1}
    if text.SetTextColor then text:SetTextColor(c.r or c[1] or 1,c.g or c[2] or 1,c.b or c[3] or 1,1) end
end
function W:InlineInput(parent,value,callback,width)
    local f=self:Input(parent,"",value,callback,width);f.inline=true;f.label:Hide();f:SetHeight(self:RowHeight());self:SyncInput(f);return f
end
function W:InlineSelect(parent,options,value,callback,width)
    local f=self:Select(parent,"",options,value,callback,width);f.inline=true;f.label:Hide();f:SetHeight(self:RowHeight())
    f.menu:ClearAllPoints();f.menu:SetAllPoints(f);return f
end
function W:Selected(frame,on)
    frame.selected=on or nil;frame:SetBackdropBorderColor(unpack(on and RT.blue or RT.E.media.bordercolor))
    if not frame.selectionHook then
        frame.selectionHook=true;frame:HookScript("OnLeave",function(f) if f.selected then f:SetBackdropBorderColor(unpack(RT.blue)) end end)
    end
end
function W:Check(parent,label,value,callback,width)
    local f=self:Acquire("check",parent)
    if not f.check then
        -- Native CheckButton, own wrapper makes its caption clickable too.
        if f.text then f.text:Hide() end
        f.check=CreateFrame("CheckButton",nil,f);f.check:SetSize(18,18);f.check:SetPoint("LEFT",0,0)
        local skin=RT.E:GetModule("Skins")
        if skin.HandleCheckBox then skin:HandleCheckBox(f.check,true) else f.check:SetTemplate();f.check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check") end
        f.label=f:CreateFontString(nil,"OVERLAY");f.label:SetPoint("LEFT",f.check,"RIGHT",5,0);f.label:SetPoint("RIGHT",f,"RIGHT",0,0);f.label:SetJustifyH("LEFT")
        local function changed() if f.disabled then return end;f.value=f.check:GetChecked() and true or false;if f.callback then RT.runtime.inputRevision=(RT.runtime.inputRevision or 0)+1;f.callback(f.value) end end
        f.check:SetScript("OnClick",changed)
        f:SetScript("OnMouseDown",function(_,button) if button=="LeftButton" and not f.disabled then f.check:SetChecked(not f.check:GetChecked());changed() end end)
    end
    f:SetSize(width or 110,self:RowHeight());self.Font(f.label);self:TextColor(f.label);f.label:SetText(label);f.label:Show();f.check:SetChecked(value and true or false);f.value=value and true or false;f.callback=callback;f.tooltip=label
    return f
end
function W:CloseSelect()
    local p=self.picker;if not p then return end
    p.owner=nil;p:Hide();p.dismiss:Hide();p:EnableKeyboard(false)
end
function W:OpenSelect(owner)
    if owner.disabled or not owner:IsVisible() then return end
    if self.picker and self.picker.owner==owner then self:CloseSelect();return end
    self:CloseSelect()
    local p=self.picker
    if not p then
        p=CreateFrame("Frame","RealmToolsChoicePopup",UIParent);self.picker=p;p:SetTemplate("Default");p:SetFrameStrata("FULLSCREEN_DIALOG");p:EnableMouse(true);p:EnableMouseWheel(true);p.rows={}
        p.dismiss=CreateFrame("Button",nil,UIParent);p.dismiss:SetAllPoints(UIParent);p.dismiss:SetFrameStrata("FULLSCREEN_DIALOG");p.dismiss:SetFrameLevel(p:GetFrameLevel()-1);p.dismiss:SetScript("OnClick",function() W:CloseSelect() end)
        for i=1,10 do
            local b=CreateFrame("Button",nil,p);b:SetNormalFontObject(GameFontHighlight or GameFontNormal);W:ButtonText(b);RT.E:GetModule("Skins"):HandleButton(b);p.rows[i]=b
            b:SetScript("OnClick",function()
                local f=p.owner;local option=f and f.options[p.offset+i]
                if not option or f.lease~=p.lease or not f:IsVisible() then W:CloseSelect();return end
                f.value=option[1];f.menu:SetText(option[2]);local callback=f.callback;W:CloseSelect();if callback then RT.runtime.inputRevision=(RT.runtime.inputRevision or 0)+1;callback(option[1]) end
            end)
        end
        p.caption=p:CreateFontString(nil,"OVERLAY");self.Font(p.caption);p.caption:SetJustifyH("LEFT")
        p:SetScript("OnMouseWheel",function(_,delta) p.offset=math.max(0,math.min(math.max(0,#p.owner.options-10),p.offset-delta));W:LayoutSelect() end)
        p:SetScript("OnKeyDown",function(_,key)
            if key=="ESCAPE" then W:CloseSelect()
            elseif key=="DOWN" or key=="UP" then p.offset=math.max(0,math.min(math.max(0,#p.owner.options-10),p.offset+(key=="DOWN" and 1 or -1)));W:LayoutSelect() end
        end)
    end
    p.owner=owner;p.lease=owner.lease;p.offset=0
    for i,option in ipairs(owner.options or {}) do if option[1]==owner.value then p.offset=math.max(0,math.min(i-1,#owner.options-10));break end end
    p.dismiss:Show();p:Show();p:EnableKeyboard(true);self:LayoutSelect()
end
function W:LayoutSelect()
    local p=self.picker;local f=p and p.owner;if not f then return end
    local row=self:RowHeight();local count=math.min(10,#f.options);local width=math.min(math.max(180,f:GetWidth()),UIParent:GetWidth()-20)
    p:SetSize(width,(count>0 and count or 1)*row+10+(#f.options>10 and row or 0));p:ClearAllPoints()
    if f.GetBottom and f:GetBottom() and f:GetBottom()<p:GetHeight()+12 then p:SetPoint("BOTTOMLEFT",f.menu,"TOPLEFT",0,2) else p:SetPoint("TOPLEFT",f.menu,"BOTTOMLEFT",0,-2) end
    p:SetClampedToScreen(true)
    for i,b in ipairs(p.rows) do
        local option=f.options[p.offset+i]
        if option then b:ClearAllPoints();b:SetPoint("TOPLEFT",p,"TOPLEFT",4,-5-(i-1)*row);b:SetSize(width-8,row);self.Font(b:GetFontString());self:TextColor(b:GetFontString());b:GetFontString():SetWidth(width-24);b:SetText(option[2]);self:Selected(b,option[1]==f.value);b:Show() else b:Hide() end
    end
    self.Font(p.caption);p.caption:ClearAllPoints();p.caption:SetPoint("BOTTOMLEFT",6,4);p.caption:SetText(#f.options>10 and (p.offset+1).."-"..math.min(#f.options,p.offset+10).." / "..#f.options.."  ·  "..RT:Text("r7_scroll") or (#f.options==0 and RT:Text("unknown") or ""))
end
