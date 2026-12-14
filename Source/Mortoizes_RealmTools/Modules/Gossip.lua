local _,ns=...
local RT=ns.RT
local G={epoch=0,entries={[500000]="dungeonmaster",[987456]="instancetools",[987457]="instancetools"}};RT.Gossip=G
RT:RegisterModule("instancetools",{})
local treasure={};RT:RegisterModule("treasure",treasure)
RT:RegisterAction("treasure.discover",{module="treasure",discovery=true,build=function() return "treasure list" end})
function treasure:Probe(callback)
    return RT:Run("treasure.discover",{},function(op)
        local known=table.concat(op.lines,"\n"):find(".treasure list basic/rare/epic",1,true)~=nil
        RT:SetEvidence("treasure",known,op.state)
        if callback then callback(known,op) end
    end)
end
function G:Read()
    if type(GetGossipOptions)~="function" or type(GetGossipText)~="function" or not self.open then return nil,"gossip_closed" end
    local guid=UnitGUID("npc");local entry=type(guid)=="string" and guid:match("^0xF130(%x%x%x%x%x%x)%x%x%x%x%x%x$")
    local module=entry and self.entries[tonumber(entry,16)]
    if not module then return nil,"gossip_unknown_npc" end
    local text=GetGossipText();local values={GetGossipOptions()};local options={};local n=#values
    if type(text)~="string" or #text>65536 or n%2~=0 or n>64 then return nil,"gossip_invalid" end
    local seal={guid,text}
    for i=1,n,2 do
        if type(values[i])~="string" or #values[i]>2048 or type(values[i+1])~="string" or #values[i+1]>64 then return nil,"gossip_invalid" end
        options[#options+1]={index=(i+1)/2,text=values[i],kind=values[i+1]};seal[#seal+1]=#values[i]..":"..values[i]..":"..values[i+1]
    end
    return {guid=guid,module=module,text=text,options=options,seal=table.concat(seal,"\n"),identity=RT:Identity(),epoch=self.epoch,at=GetTime(),name=UnitName("npc")}
end
function G:Capture()
    self.epoch=self.epoch+1;self.open=true
    local snapshot=self:Read();self.snapshot=snapshot
    if snapshot then
        RT:SetEvidence(snapshot.module,true,"gossip")
        if snapshot.module=="dungeonmaster" then RT.modules.dungeonmaster:ObserveGossip(snapshot) end
    end
    if RT.window and RT.window:IsShown() and (RT.page=="dungeonmaster" or RT.page=="instancetools") then RT:RequestRender() end
end
function G:Close()
    self.epoch=self.epoch+1;self.open=false;self.snapshot=nil
    if RT.window and RT.window:IsShown() and (RT.page=="dungeonmaster" or RT.page=="instancetools") then RT:RequestRender() end
end
function G:Select(snapshot,index)
    if RT.readOnly then return nil,"readonly" end
    if InCombatLockdown() then return nil,"combat" end
    if not snapshot or snapshot~=self.snapshot or snapshot.identity~=RT:Identity() or snapshot.epoch~=self.epoch then return nil,"gossip_changed" end
    if RT.db.modules[snapshot.module]==false then return nil,"disabled" end
    local current=self:Read()
    index=RT.Validate.Integer(index,1,#snapshot.options)
    if not current or current.seal~=snapshot.seal or not index or not current.options[index] or current.options[index].text~=snapshot.options[index].text or current.options[index].kind~=snapshot.options[index].kind then return nil,"gossip_changed" end
    if type(SelectGossipOption)~="function" then return nil,"unavailable" end
    self.epoch=self.epoch+1;self.snapshot=nil
    local ok=pcall(SelectGossipOption,index)
    RT:Record({action="gossip."..snapshot.module.."."..index},ok and "dispatched" or "send_failed")
    if ok then return true end
    return nil,"send_failed"
end
function RT:InitializeGossip()
    local frame=CreateFrame("Frame");self.Gossip.driver=frame
    frame:RegisterEvent("GOSSIP_SHOW");frame:RegisterEvent("GOSSIP_CLOSED");frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:SetScript("OnEvent",function(_,event)
        if event=="GOSSIP_SHOW" then G:Capture() else G:Close() end
    end)
end
