local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots;local V=RT.Validate
function PB:InviteOwner()
    local owner=_G.MortoizesRaidCooldowns
    if type(owner)~="table" or type(owner.QueuePlayerInvite)~="function" or type(owner.CancelInviteSource)~="function" or type(owner.CanInvitePlayers)~="function" then return nil,"bot_invite_owner_missing" end
    return owner
end
function PB:PrepareInvite(name,maximum)
    if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
    name=V.Name(name);maximum=V.Integer(maximum,2,40)
    if not name or not maximum then return nil,"invalid_name" end
    local unit=self:UnitByName(name,true);if not unit then return nil,"bot_unit_unknown" end
    local owner,err=self:InviteOwner();if not owner then return nil,err end
    local ok,allowed=pcall(owner.CanInvitePlayers,owner,false);if not ok or not allowed then return nil,"team_leader_required" end
    local intent={name=name,guid=unit.guid,class=unit.class,owner=owner,identity=RT:Identity(),maximum=maximum,at=GetTime()}
    self.inviteIntent=intent;return intent
end
function PB:RunInvite(intent)
    if not RT.Access:Feature("pb.control") then return nil,"r12_no_permission" end
    if RT.readOnly then return nil,"readonly" end
    if not intent or intent~=self.inviteIntent or intent.used or intent.identity~=RT:Identity() or GetTime()-intent.at>30 then return nil,"team_plan_changed" end
    local owner=self:InviteOwner();local unit=self:UnitByName(intent.name,true)
    if owner~=intent.owner or not unit or unit.guid~=intent.guid or unit.class~=intent.class then return nil,"team_plan_changed" end
    if self.inviteRequest and self.inviteRequest.state=="queued" then return nil,"busy" end
    intent.used=true
    local called,accepted,detail=pcall(owner.QueuePlayerInvite,owner,intent.name,"realmtools",intent.maximum)
    if not called or not accepted then return nil,detail or "unavailable" end
    intent.state=detail=="member" and "joined" or "queued";self.inviteRequest=intent
    self:BotNotify(intent.state=="joined" and "bot_invite_joined" or "bot_invite_queued");return intent
end
function PB:ReadInvite()
    local request=self.inviteRequest;if not request then return nil,"bot_invite_unknown" end
    if request.identity~=RT:Identity() then request.state="uncertain";return nil,"session_changed" end
    local unit=self:UnitByName(request.name,false)
    if unit and unit.guid==request.guid then request.state="joined"
    elseif unit or GetTime()-request.at>=30 or self:InviteOwner()~=request.owner then request.state="uncertain" end
    self:BotNotify("bot_invite_"..request.state);return request.state
end
function PB:StopInvites()
    local request=self.inviteRequest;local owner=request and request.owner
    if owner and type(owner.CancelInviteSource)=="function" then
        local ok=pcall(owner.CancelInviteSource,owner,"realmtools");if not ok then return nil,"unavailable" end
    end
    if request then request.state="stopped" end
    self:BotNotify("bot_invite_stopped");return true
end
function PB:NativeInviteDraft(name)
    name=V.Name(name);if not name or type(ChatFrame_OpenChat)~="function" then return nil,"unavailable" end
    -- Explicit handoff to Blizzard's own chat/slash UI. Only the player can submit it.
    ChatFrame_OpenChat("/invite "..name);return true
end
