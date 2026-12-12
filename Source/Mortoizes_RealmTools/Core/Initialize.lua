local _,ns=...
local RT=ns.RT
function RT:Initialize()
    if self.initialized then return end
    self:LoadSettings();self.runtime.connection="unknown";self.initialized=true;self.identity=self:Identity()
    self:InitializeGossip()
    local frame=CreateFrame("Frame")
    self.Broker.driver=frame
    frame:RegisterEvent("CHAT_MSG_ADDON");frame:RegisterEvent("PLAYER_ENTERING_WORLD");frame:RegisterEvent("PLAYER_TARGET_CHANGED");frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:SetScript("OnEvent",function(_,event,...)
        if event=="CHAT_MSG_ADDON" then self.Broker:Receive(...)
        elseif event=="PLAYER_ENTERING_WORLD" then
            local identity=self:Identity()
            if identity~=self.identity then self.Broker:Reset();self.identity=identity end
        elseif event=="PLAYER_TARGET_CHANGED" then self:RefreshStatus()
        elseif event=="PLAYER_REGEN_ENABLED" and self.pendingPage then
            local page=self.pendingPage;self.pendingPage=nil
            if page=="help" then self:OpenHelp(self.pendingConfig) else self:Open(page) end
        end
        if event=="PLAYER_REGEN_ENABLED" and self.pendingReflow then self.pendingReflow=nil;self:LayoutWindow(true) end
    end)
    SLASH_MORTOIZEREALMTOOLS1="/mrealm"
    SlashCmdList.MORTOIZEREALMTOOLS=function(text)
        local page=(text or ""):match("^%s*(%S+)")
        if page=="help" then self:OpenHelp()
        elseif page=="check" then local ok,err=self:ProbeModules();if not ok then self:ShowError(err) end
        elseif page=="stop" then self.Broker:Stop()
        else self:Open(({gm="items",bots="playerbots",ff="fastforward",dm="dungeonmaster",modules="overview",history="history",instances="instancetools",treasure="treasure"})[page] or "overview") end
    end
    self:InstallOptions()
    if hooksecurefunc and type(self.E.UpdateMedia)=="function" then hooksecurefunc(self.E,"UpdateMedia",function()
        self.Widgets:Restyle()
        if self.window and self.window:IsShown() then if InCombatLockdown() then self.pendingReflow=true else self:LayoutWindow(true) end end
    end) end
end
-- Register last: ElvUI invokes immediately when it has already initialized.
RT.E:RegisterModule("Mortoizes_RealmTools")
