local _,ns=...
local RT=ns.RT

function RT:OptionWidgets()
    local gui=self.E.Libs and self.E.Libs.AceGUI
    if not gui then return end
    if not gui:GetWidgetVersion("MRealmInput") then
        gui:RegisterWidgetType("MRealmInput",function()
            local w=gui:Create("EditBox");w.type="MRealmInput"
            local edit=w.editbox;local release,disabled=w.OnRelease,w.SetDisabled
            local rest,active,painting,off,blink
            local function paint(blur)
                local border=edit.backdrop or edit
                if not border.GetBackdropBorderColor then return end
                local focused=not blur and not off and edit:HasFocus() and edit:IsVisible()
                if focused and not active then rest={border:GetBackdropBorderColor()};blink=edit.GetBlinkSpeed and edit:GetBlinkSpeed() end
                if not focused and active and blink and edit.SetBlinkSpeed then edit:SetBlinkSpeed(blink) end
                active=focused
                if rest then painting=true;border:SetBackdropBorderColor(unpack(focused and RT.blue or rest));painting=nil end
                if focused and edit.SetBlinkSpeed then edit:SetBlinkSpeed(.5) end
            end
            edit:HookScript("OnEditFocusGained",function() paint() end)
            edit:HookScript("OnEditFocusLost",function() paint(true) end)
            w.frame:HookScript("OnHide",function() edit:ClearFocus();paint(true) end)
            if hooksecurefunc then
                local border=edit.backdrop or edit
                hooksecurefunc(border,"SetBackdropBorderColor",function(_,r,g,b,a)
                    if active and not painting then
                        if r~=RT.blue[1] or g~=RT.blue[2] or b~=RT.blue[3] then rest={r,g,b,a or 1} end
                        paint()
                    end
                end)
            end
            w.OnRelease=function(self) edit:ClearFocus();paint(true);off=nil;if release then release(self) end end
            w.SetDisabled=function(self,value) off=value;disabled(self,value);if value then edit:ClearFocus() end;paint(value) end
            return w
        end,1)
    end
    if not gui:GetWidgetVersion("MRealmGroup") then
        gui:RegisterWidgetType("MRealmGroup",function()
            local w=gui:Create("InlineGroup");w.type="MRealmGroup"
            local acquire,release,title=w.OnAcquire,w.OnRelease,w.SetTitle
            local border=w.content:GetParent();local rest
            w.OnAcquire=function(self) if acquire then acquire(self) end;rest={border:GetBackdropBorderColor()};border:SetBackdropBorderColor(unpack(RT.gold)) end
            w.OnRelease=function(self) if rest then border:SetBackdropBorderColor(unpack(rest)) end;if release then release(self) end end
            w.SetTitle=function(self,value) title(self,"|cffd7b56d"..(value or "").."|r") end
            return w
        end,1)
    end
    return true
end

function RT:InstallOptions()
    local function install()
        local E=self.E
        if not E.Options or not E.Options.args then return end
        local styled=self:OptionWidgets()
        local function section(label,order,args)
            return {type="group",name=label,order=order,inline=true,guiInline=true,dialogControl=styled and "MRealmGroup" or nil,args=args}
        end
        local function text(key) return self:Text(key) end
        local moduleArgs={note={type="description",name=text("probe_note"),order=1}}
        for i,id in ipairs({"playerbots","fastforward","dungeonmaster","instancetools","treasure"}) do
            local moduleID=id
            moduleArgs[id]={type="toggle",name=function() return text(moduleID)..": "..text(self.modules[moduleID].presence) end,order=i+1,
                disabled=function() return self.readOnly end,
                get=function() return self.db.modules[moduleID]~=false end,
                set=function(_,value) self.db.modules[moduleID]=value;self:Changed() end}
        end
        local chapters={"start","gm","bots","ff","dm","limits"}
        local function reader(chapter)
            return {
                controls=section(text("help"),1,{
                    language={type="select",name="Language / Nyelv",order=1,values={auto="Auto",enUS="English",huHU="Magyar",deDE="Deutsch",frFR="Français",esES="Español",esMX="Español (MX)",ruRU="Русский",koKR="한국어",zhCN="简体中文",zhTW="繁體中文"},
                        get=function() return self.db.language end,disabled=function() return self.readOnly end,
                        set=function(_,v) self.db.language=v;install();if self.window and self.window:IsShown() then self:Render() end;self:Changed() end},
                    search={type="input",name=text("search"),order=2,width="double",dialogControl=styled and "MRealmInput" or nil,
                        get=function() return self.runtime.helpSearch or "" end,set=function(_,v) self.runtime.helpSearch=v;self:Changed() end}
                }),
                content=section(text("help"),2,{body={type="description",fontSize="medium",width="full",order=1,name=function() return self:Manual(chapter,self.runtime.helpSearch) end}})
            }
        end
        local help={type="group",name=text("help"),order=3,childGroups="tree",args=reader("start")}
        local labels={start=text("chapter_start"),gm="GM",bots="Playerbots",ff="FastForward",dm="Dungeon Master",limits=text("chapter_limits")}
        for i,id in ipairs(chapters) do help.args[id]={type="group",name=labels[id],order=10+i,args=reader(id)} end
        E.Options.args.mortoizesRealmTools={type="group",name=self.title,order=119,childGroups="tree",args={
            appearance={type="group",name=text("r7_settings"),order=0,args={
                appearance=section(text("r7_settings"),1,{
                    gmView={type="toggle",name=text("r7_gm_mode"),desc=text("r7_gm_tip"),order=1,disabled=function() return self.readOnly end,get=function() return self.db.gmView==true end,set=function(_,v) self:SetGMView(v) end},
                    minimap={type="toggle",name=text("r7_minimap"),order=2,disabled=function() return self.readOnly end,get=function() return not self:LauncherSettings().hide end,set=function(_,v) self:LauncherSettings().hide=not v;self:UpdateLauncher() end},
                    lock={type="toggle",name=text("r7_icon_lock"),order=3,disabled=function() return self.readOnly end,get=function() return self:LauncherSettings().lock==true end,set=function(_,v) self:LauncherSettings().lock=v end},
                    resetIcon={type="execute",name=text("r7_reset_icon"),order=4,disabled=function() return self.readOnly end,func=function() self:LauncherSettings().minimapPos=220;self:PlaceLauncher() end},
                    resetWindow={type="execute",name=text("r7_reset_layout"),order=5,disabled=function() return self.readOnly or InCombatLockdown() end,func=function() self:ResetCompactWindow() end}
                })
            }},
            general={type="group",name=text("modules"),order=1,args={
                controls=section(text("modules"),1,moduleArgs),
                actions=section(text("status"),2,{
                    open={type="execute",name=text("open"),order=1,func=function() self:Open() end},
                    probe={type="execute",name=text("check"),order=2,func=function() local ok,err=self:ProbeModules();if not ok then self:ShowError(err) end end},
                    stop={type="execute",name=text("stop"),order=3,func=function() self.Broker:Stop() end}
                })
            }},
            responses={type="group",name=text("response"),order=2,args={result=section(text("response"),1,{
                state={type="description",name=function() local op=self.runtime.lastOperation;return op and text(op.state) or text("idle") end,order=1},
                body={type="description",width="full",fontSize="medium",name=function() local op=self.runtime.lastOperation;return op and table.concat(op.lines,"\n") or "" end,order=2}
            })}},help=help
        }}
    end
    self.installOptions=install
    local plugin=LibStub("LibElvUIPlugin-1.0",true)
    if plugin and not self.pluginRegistered then plugin:RegisterPlugin(self.addon,install);self.pluginRegistered=true end
    install()
end

function RT:OpenHelp(section)
    section=section or "help"
    if InCombatLockdown() then self.pendingPage="help";self.pendingConfig=section;self:Print(self:Text("combat"));return end
    local E=self.E;local dialog=E.Libs and E.Libs.AceConfigDialog
    if not (dialog and dialog.OpenFrames and dialog.OpenFrames.ElvUI) then E:ToggleOptionsUI() end
    if self.installOptions then self.installOptions() end
    dialog=E.Libs and E.Libs.AceConfigDialog
    if dialog and dialog.SelectGroup then dialog:SelectGroup("ElvUI","mortoizesRealmTools",section) end
    self.pendingConfig=nil
end
