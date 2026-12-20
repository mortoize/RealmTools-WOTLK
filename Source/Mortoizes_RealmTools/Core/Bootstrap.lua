local addon, ns = ...
local E = ElvUI[1]
local RT = E:NewModule("Mortoizes_RealmTools", "AceEvent-3.0")
ns.RT = RT
RT.E, RT.addon, RT.version = E, addon, "0.7.0-RC1"
RT.title = "|cff76b8e7Mortoize's|r |cffd7b56dRealm Tools|r"
RT.gold, RT.blue = {215/255,181/255,109/255,1}, {118/255,184/255,231/255,1}
RT.modules, RT.actions, RT.runtime = {}, {}, {}

function RT:Text(key)
    local lang = self.db and self.db.language or "auto"
    if lang == "auto" then lang = GetLocale() end
    local locale = self.messages[lang] or self.messages.enUS
    return locale[key] or self.messages.enUS[key] or key
end

function RT:Print(message)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(self.title..": "..tostring(message)) end
end

function RT:Changed()
    if self.RefreshStatus then self:RefreshStatus() end
    if self.E.Libs and self.E.Libs.AceConfigRegistry then
        self.E.Libs.AceConfigRegistry:NotifyChange("ElvUI")
    end
end

function RT:RegisterModule(id, module)
    assert(not self.modules[id], "duplicate RealmTools module")
    module.id, module.presence, module.authority = id, "unknown", "unknown"
    self.modules[id] = module
end

function RT:SetEvidence(id, present, detail)
    local module = self.modules[id]
    if not module then return end
    module.presence = present and "present" or "unknown"
    module.observedAt, module.detail = GetTime(), detail
    if self.Access then self.Access:ModuleObservation(id,present,detail) end
    self:Changed()
    if self.RequestRender then self:RequestRender(self.page=="overview" and "overview" or id=="fastforward" and "fastforward" or id=="playerbots" and "playerbots" or id=="dungeonmaster" and "dungeonmaster" or "overview") end
end

function RT:Record(operation, state)
    -- Response payloads, names, account names and command bodies are RAM-only.
    local log = self.runtime.history
    log[#log+1] = {action=operation.feature or operation.action, state=state, at=time()}
    if #log > 100 then table.remove(log, 1) end
    self:Changed()
end

function RT:LoadSettings()
    local source = MortoizesRealmToolsDB
    self.readOnly = type(source)=="table" and type(source.schema)=="number" and source.schema>1
    if self.readOnly then
        self.db = {schema=1, language="auto", modules={}, window={},ui={}}
    else
        if type(source)~="table" then source={} end
        source.schema=1
        if type(source.modules)~="table" then source.modules={} end
        if type(source.window)~="table" then source.window={} end
        if type(source.ui)~="table" then source.ui={} end
        if not ({auto=true,huHU=true,enUS=true,deDE=true,frFR=true,esES=true,esMX=true,ruRU=true,koKR=true,zhCN=true,zhTW=true})[source.language] then source.language="auto" end
        MortoizesRealmToolsDB=source;self.db=source
    end
    self.runtime.history={}
    self.runtime.drafts={}
    self.modules.fastforward:LoadStorage()
    self.Admin:LoadStorage()
end

