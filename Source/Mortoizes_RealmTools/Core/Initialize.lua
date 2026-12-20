local _,ns=...
local RT=ns.RT
function RT:Initialize()
    if self.initialized then return end
    self:LoadSettings();self.runtime.connection="unknown";self.initialized=true;self.identity=self:Identity()
    self:InitializeGossip()
    self.Deferred:InstallChatFilter()
    self:InstallBotRoleMenu()
    local frame=CreateFrame("Frame")
    self.Broker.driver=frame
    frame:RegisterEvent("ADDON_LOADED");frame:RegisterEvent("CHAT_MSG_ADDON");frame:RegisterEvent("CHAT_MSG_SYSTEM");frame:RegisterEvent("PARTY_MEMBERS_CHANGED");frame:RegisterEvent("RAID_ROSTER_UPDATE");frame:RegisterEvent("PLAYER_ENTERING_WORLD");frame:RegisterEvent("PLAYER_TARGET_CHANGED");frame:RegisterEvent("PLAYER_REGEN_ENABLED");frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:SetScript("OnEvent",function(_,event,...)
        if event=="ADDON_LOADED" then self:RefreshLauncherBroker();self:InstallBotRoleMenu()
        elseif event=="CHAT_MSG_ADDON" then self.Broker:Receive(...)
        elseif event=="CHAT_MSG_SYSTEM" then self.Deferred:Receive(...)
        elseif event=="PARTY_MEMBERS_CHANGED" or event=="RAID_ROSTER_UPDATE" then self.Access:GroupChanged()
        elseif event=="PLAYER_ENTERING_WORLD" then
            local identity=self:Identity()
            if identity~=self.identity then self.Broker:Reset();self.identity=identity end
            self:UpdateLauncher()
            if not self.runtime.discoveryStarted and UnitGUID("player") then
                self.runtime.discoveryStarted=true;self:ProbeModules()
            end
        elseif event=="PLAYER_TARGET_CHANGED" then self.SelfTarget:TargetChanged();if self.Professions.job and not self.Professions:Valid(self.Professions.job) then self.Professions:Stop("stale_target") end;self:RefreshStatus();self:RefreshBotbar()
        elseif event=="PLAYER_REGEN_DISABLED" then self.SelfTarget:Cancel();self.Professions:Stop("combat")
        elseif event=="PLAYER_REGEN_ENABLED" and self.pendingPage then
            local page=self.pendingPage;self.pendingPage=nil
            if page=="help" then self:OpenHelp(self.pendingConfig) else self:Open(page) end
        end
        if event=="PLAYER_REGEN_ENABLED" and self.pendingReflow then self.pendingReflow=nil;self:LayoutWindow(true) end
        if event=="PLAYER_REGEN_ENABLED" and self.pendingRender then local page=self.pendingRender;self.pendingRender=nil;self:Render(page) end
        if event=="PLAYER_REGEN_ENABLED" then self:PlaceLauncher() end
    end)
    SLASH_MORTOIZEREALMTOOLS1="/mrealm"
    SlashCmdList.MORTOIZEREALMTOOLS=function(text)
        local page=(text or ""):match("^%s*(%S+)")
        if page=="help" then self:OpenHelp()
        elseif page=="check" then local ok,err=self:ProbeModules();if not ok then self:ShowError(err) end
        elseif page=="stop" then self.Broker:Stop()
        elseif page=="botbar" then self:ToggleBotbar()
        elseif page=="minimap" then self:ShowLauncher()
        else self:Open(({gm="quick",bots="playerbots",ff="fastforward",dm="dungeonmaster",modules="overview",history="history",instances="instancetools",treasure="treasure"})[page]) end
    end
    self:CreateLauncher()
    self:InstallOptions()
    if type(IsLoggedIn)=="function" and IsLoggedIn() and UnitGUID("player") then self.runtime.discoveryStarted=true;self:ProbeModules() end
    if hooksecurefunc and type(self.E.UpdateMedia)=="function" then hooksecurefunc(self.E,"UpdateMedia",function()
        self.Widgets:Restyle()
        if self.botbar then self.Widgets.Font(self.botbar.scope);self.botbar:SetHeight(math.max(68,self.Widgets:RowHeight()*2+20));self:RefreshBotbar() end
        if self.window and self.window:IsShown() then if InCombatLockdown() then self.pendingReflow=true else self:LayoutWindow(true) end end
    end) end
end
-- Register last: ElvUI invokes immediately when it has already initialized.
RT.E:RegisterModule("Mortoizes_RealmTools")
