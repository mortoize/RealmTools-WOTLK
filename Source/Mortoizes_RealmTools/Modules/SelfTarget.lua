local _,ns=...
local RT=ns.RT
local Self={};RT.SelfTarget=Self
local routes={"modify money","modify talentpoints","modify reputation","setskill","maxskill","learn","unlearn","quest add","quest remove","quest complete","quest reward","achievement add","character check bag","character check profession","cheat taxi","cheat explore","gear stats","gm fly","honor add","honor update","instance listbinds","learn all recipes","lookup faction","lookup quest","lookup skill","lookup title","lookup spell","lookup spell id","lookup player ip","cooldown","save","showarea","hidearea","morph mount","modify hp","modify mana","modify rage","modify runicpower","modify energy","modify spell","modify mount","modify honor","modify arenapoints","modify drunk","modify gender","modify speed fly","modify speed all","modify speed walk","modify speed backwalk","modify speed swim","modify speed","teleport group","titles set mask"}
function RT:IsSelfRoute(command,exact)
 for _,prefix in ipairs(routes) do if command==prefix or not exact and command:sub(1,#prefix+1)==prefix.." " then return true end end
 return false
end
RT:RegisterAction("gm.self_target_guid",{module="gm",build=function() return "guid",{mode="self_secure",guid=UnitGUID("player"),name=UnitName("player")} end})
function Self:Wake()
 if not self.driver then self.driver=CreateFrame("Frame") end
 self.driver:SetScript("OnUpdate",self.pending and function() Self:Tick() end or nil)
end
function Self:Cancel(reason)
 local intent=self.pending;self.pending=nil
 if intent and intent.probe then RT.Broker:CancelQueued(intent.probe) end
 if intent and intent.old and intent.old~=intent.actor and UnitGUID("target")==intent.actor then self.restore={identity=intent.identity,actor=intent.actor,previous=intent.old} end
 self:Wake()
 if reason and intent then RT:ShowError(reason) end
end
function Self:Valid(intent)
 return self.pending==intent and intent.frame.lease==intent.lease and intent.frame:IsVisible() and intent.identity==RT:Identity() and RT.page==intent.page and RT.runtime.inputRevision==intent.revision and RT.window and RT.window:IsShown() and not InCombatLockdown() and UnitGUID("target")==intent.actor and GetTime()<intent.deadline
end
function Self:Stage(prepared,page)
 local frame=RT.runtime.selfClick
 if InCombatLockdown() then return nil,"combat" end
 if not frame or frame.selfLease~=frame.lease then return nil,"r9_self_click" end
 if self.pending then return nil,"busy" end
 if not RT:IsSelfRoute(prepared.command) then return nil,"unreviewed" end
 local last=self.last
 if last and last.identity==RT:Identity() and last.command==prepared.command and GetTime()-last.at<.35 then return last.operation end
 local actor=UnitGUID("player")
 if not actor then return nil,"session_changed" end
 local old=UnitGUID("target");local wasSelf=old==actor
 if wasSelf and self.restore and self.restore.identity==RT:Identity() then old=self.restore.previous end
 self.restore=nil
 local intent={operation=prepared,identity=RT:Identity(),actor=actor,page=page,revision=RT.runtime.inputRevision,old=old,wasSelf=wasSelf,deadline=GetTime()+30,reads=0,phase="selecting",frame=frame,lease=frame.lease}
 self.pending=intent;self.last={identity=intent.identity,command=prepared.command,at=GetTime(),operation=prepared};frame.selfIntent=intent;self:Wake();return prepared
end
function Self:Selected()
 local intent=self.pending;local frame=RT.runtime.selfClick
 if not intent or intent.phase~="selecting" or intent.frame~=frame or frame.lease~=intent.lease then return end
 if not self:Valid(intent) then self:Cancel("r9_self_changed");return end
 intent.phase="proof";intent.nextRead=GetTime();self:ReadProof(intent)
end
function Self:ReadProof(intent)
 if not self:Valid(intent) then self:Cancel("r9_self_changed");return end
 intent.reads=intent.reads+1;intent.waiting=true
 local op,err=RT:Run("gm.self_target_guid",{},function(result)
  intent.waiting=nil;if not Self:Valid(intent) then Self:Cancel("r9_self_changed");return end
  local actual=table.concat(result.lines or {},"\n"):match("GUID Full: (0x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x) Type: Player")
  if result.state=="handler_complete" and actual and actual:lower()==intent.actor:lower() then
   intent.phase="sending";local operation=intent.operation;local guard=operation.guard
   operation.guard=function() if not Self:Valid(intent) then return false,"r9_self_changed" end;return guard() end
   operation.priority="self";operation.selfVerified=true
   local sent,errorCode=RT:Execute(operation,function(done)
    if Self.pending==intent then
     Self.pending=nil
     if intent.old and intent.old~=intent.actor and UnitGUID("target")==intent.actor then Self.restore={identity=intent.identity,actor=intent.actor,previous=intent.old} end
     Self:Wake();if RT.RefreshSelfRestore then RT:RefreshSelfRestore() end
    end
    RT:OperationFeedback(done,intent.page,false)
   end)
   if not sent then Self:Cancel(errorCode) end
  elseif result.state=="handler_complete" and intent.reads<3 then intent.nextRead=GetTime()+.2
  else Self:Cancel(result.state=="handler_complete" and "r9_self_unverified" or result.state) end
 end)
 intent.probe=op;if not op then self:Cancel(err) end
end
function Self:Tick()
 local intent=self.pending;if not intent then self:Wake();return end
 if GetTime()>=intent.deadline then self:Cancel("r9_self_changed");return end
 if intent.phase=="selecting" then return end
 if not self:Valid(intent) then self:Cancel("r9_self_changed");return end
 if intent.phase=="proof" and not intent.waiting and GetTime()>=(intent.nextRead or 0) then self:ReadProof(intent) end
end
function Self:TargetChanged()
 local intent=self.pending
 if intent and intent.phase~="selecting" and UnitGUID("target")~=intent.actor then self:Cancel("r9_self_changed") end
 if self.restore and UnitGUID("target")~=self.restore.actor then self.restore=nil end
 if RT.RefreshSelfRestore then RT:RefreshSelfRestore() end
end
function RT:PrepareSelfClick(frame)
 self.runtime.selfClick=frame;frame.selfLease=frame.lease;frame.selfIntent=nil
 if InCombatLockdown() then self:ShowError("combat");return end
 frame:SetAttribute("*type1","")
 if frame.callback then frame.callback() end
 if frame.selfIntent then
  frame:SetAttribute("*macrotext1",frame.selfIntent.wasSelf and "/mrealmselfsend" or "/target [nocombat] player\n/mrealmselfsend")
  frame:SetAttribute("*type1","macro")
 end
end
function RT:FinishSelfClick(frame)
 self.runtime.selfClick=nil
 if not InCombatLockdown() then frame:SetAttribute("*type1","") end
 if self.SelfTarget.pending and self.SelfTarget.pending.phase=="selecting" then self.SelfTarget:Cancel("r9_self_click") end
end
function RT:CreateSelfRestore()
 local f=self.window
 if f.selfRestore then return end
 local b=CreateFrame("Button","RealmToolsRestoreTarget",f.context,"SecureActionButtonTemplate")
 self.Widgets:ButtonText(b);b:SetNormalFontObject(GameFontNormal);self.E:GetModule("Skins"):HandleButton(b);self.Widgets.Font(b:GetFontString());b:SetText(self:Text("r9_restore_target"));b:SetSize(150,self.Widgets:RowHeight());b:SetPoint("RIGHT",f.context,"RIGHT",0,0)
 b:RegisterForClicks("LeftButtonUp");b:SetAttribute("*macrotext1","/targetlasttarget [nocombat]")
 b:SetScript("PreClick",function(button)
  if InCombatLockdown() then return end
  local token=Self.restore;button:SetAttribute("*type1",token and token.identity==RT:Identity() and UnitGUID("target")==token.actor and not Self.pending and "macro" or "")
 end)
 b:SetScript("PostClick",function() Self.restore=nil;RT:RefreshSelfRestore() end)
 f.selfRestore=b;self:RefreshSelfRestore()
end
function RT:RefreshSelfRestore()
 if not self.window or not self.window.selfRestore or InCombatLockdown() then return end
 local b=self.window.selfRestore
 b:SetText(self:Text("r9_restore_target"))
 local visible=Self.restore and not Self.pending and Self.restore.identity==self:Identity() and UnitGUID("target")==Self.restore.actor and self:UseTargetMode() and self.runtime.targetScope=="self"
 if visible then b:Show();b:Enable() else b:Hide();b:Disable() end
 if self:UseTargetMode() and self.runtime.targetScope=="self" then
  local f=self.window;local left=112+f.name:GetWidth()+12
  f.targetState:ClearAllPoints();f.targetState:SetPoint("LEFT",f.context,"LEFT",left,0)
  f.targetState:SetWidth(math.max(30,f.context:GetWidth()-left-(visible and 160 or 0)))
 end
end
SLASH_MORTOIZEREALMSELF1="/mrealmselfsend"
SlashCmdList.MORTOIZEREALMSELF=function() Self:Selected() end
