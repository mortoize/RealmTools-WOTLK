local _,ns=...
local RT=ns.RT;local W=RT.Widgets
function RT:ShowSensitiveResult(operation)
    local f=self.privateResult
    if not f then
        f=CreateFrame("Frame","RealmToolsPrivateResult",UIParent);self.privateResult=f
        f:SetTemplate("Transparent");f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetSize(620,380);f:SetPoint("CENTER");f:EnableMouse(true);f:SetClampedToScreen(true)
        f.title=f:CreateFontString(nil,"OVERLAY");W.Font(f.title);f.title:SetPoint("TOPLEFT",16,-16);f.title:SetPoint("TOPRIGHT",-16,-16);f.title:SetJustifyH("LEFT")
        local note=W:Label(f,self:Text("native_private_note"),580,65);note:SetPoint("TOPLEFT",16,-48);W:Persist()
        f.input=W:Input(f,self:Text("native_private_result"),"",nil,580);f.input:SetPoint("TOPLEFT",16,-117);f.input:SetHeight(180);f.input.edit:SetMultiLine(true);f.input.edit:SetMaxLetters(8192);W:Persist()
        f.input.customInputHeight=180
        f.input.edit:SetScript("OnTextChanged",function(edit,userInput) if userInput then edit:SetText(f.revealed and f.privateValue or "") end end)
        local reveal=W:Button(f,self:Text("native_private_reveal"),function()
            f.revealed=not f.revealed;f.input.edit:SetText(f.revealed and f.privateValue or "")
            if f.revealed then f.input.edit:SetFocus();f.input.edit:HighlightText() else f.input.edit:ClearFocus() end
        end,280);reveal:SetPoint("BOTTOMLEFT",16,18);W:Persist()
        local close=W:Button(f,self:Text("native_private_close"),function() f:Hide() end,280);close:SetPoint("BOTTOMRIGHT",-16,18);W:Persist()
        f:SetScript("OnHide",function()
            f.privateValue=nil;f.revealed=nil;f.deadline=nil;f.input.edit:SetText("");f.input.edit:ClearFocus();f.input.paint(true);f:SetScript("OnUpdate",nil)
        end)
        tinsert(UISpecialFrames,"RealmToolsPrivateResult")
    end
    f.revealed=nil;f.privateValue=table.concat(operation.lines,"\n"):sub(1,8192);f.input.edit:SetText("");f.input.edit:ClearFocus()
    f.title:SetText(self:Text("native_private_result").." · "..self:Text(operation.state));f.deadline=GetTime()+60
    f:SetScript("OnUpdate",function() if f.deadline and GetTime()>=f.deadline then f:Hide() end end);f:Show()
end
