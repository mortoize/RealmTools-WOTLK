local _,ns=...
local RT=ns.RT;local W=RT.Widgets
local brokerName="Mortoizes_RealmTools"
local iconPath="Interface\\AddOns\\Mortoizes_RealmTools\\Media\\RealmTools.tga"
function RT:LauncherSettings()
 local d=self.db.ui.minimap;if type(d)~="table" then d={};self.db.ui.minimap=d end
 if type(d.hide)~="boolean" then d.hide=false end
 if not self.Validate.Integer(d.minimapPos,-360,360) then d.minimapPos=220 end
 return d
end
function RT:LauncherLocation()
 local b=self.launcher
 if not b then return self:Text("unknown") end
 if self:LauncherSettings().hide then return self:Text("r7_icon_hidden") end
 if b:GetParent()~=Minimap then return self:Text(b:IsVisible() and "r7_icon_dock" or "r7_icon_dock_closed") end
 return self:Text("r7_icon_minimap")
end
function RT:ShowLauncher()
 if self.readOnly then self:ShowError("readonly");return end
 self:LauncherSettings().hide=false;self:UpdateLauncher()
 self:Print(self:LauncherLocation());self:Changed()
end
function RT:ToggleWindow()
 if InCombatLockdown() then self:ShowError("combat");return end
 if self.window and self.window:IsShown() then self.window:Hide() else self:Open() end
end
function RT:LauncherClick(button,mouse)
 if button.dragging or GetTime()<(button.suppressClickUntil or 0) then return end
 if mouse=="LeftButton" then self:ToggleWindow() elseif mouse=="RightButton" then self:OpenHelp("appearance") end
end
function RT:LauncherTooltip(tip)
 tip:SetText(self.title);tip:AddLine(self:Text("r7_launcher_left"),.9,.9,.9);tip:AddLine(self:Text("r7_launcher_right"),.9,.9,.9)
 if self.launcher and self.launcher:GetParent()==Minimap then tip:AddLine(self:Text("r7_launcher_drag"),118/255,184/255,231/255) end
end
function RT:PlaceLauncher()
 local b=self.launcher;if not b or b:GetParent()~=Minimap or InCombatLockdown() then return end
 local d=self:LauncherSettings()
 local angle=math.rad(d.minimapPos);local x,y=math.cos(angle),math.sin(angle);local radius=Minimap:GetWidth()/2+5
 if type(GetMinimapShape)=="function" and GetMinimapShape()=="SQUARE" then local edge=math.max(math.abs(x),math.abs(y));x=x/edge;y=y/edge end
 b:ClearAllPoints();b:SetPoint("CENTER",Minimap,"CENTER",x*radius,y*radius);b:SetFrameLevel(Minimap:GetFrameLevel()+8)
end
-- The native button remains stable for the login, including when a dock owns
-- its position. LDB is an optional presentation handoff, never another icon.
function RT:RefreshLauncherBroker()
 local ldb=LibStub and LibStub("LibDataBroker-1.1",true)
 if not ldb or type(ldb.GetDataObjectByName)~="function" or type(ldb.NewDataObject)~="function" then return end
 local object=ldb:GetDataObjectByName(brokerName) or ldb:NewDataObject(brokerName,{type="launcher",label=self.title,icon=iconPath})
 object.OnClick=function(button,mouse) self:LauncherClick(button,mouse) end
 object.OnTooltipShow=function(tip) self:LauncherTooltip(tip) end
 self.launcherObject=object
end
function RT:CreateLauncher()
 self:RefreshLauncherBroker()
 if self.launcher or not Minimap then return end
 local d=self:LauncherSettings()
 local b=CreateFrame("Button","RealmToolsMinimapButton",Minimap);b:SetFrameStrata("MEDIUM")
 self.launcher=b;b.realmToolsLauncher=true;b:SetSize(32,32)
 if not b.icon then b.icon=b:CreateTexture(nil,"ARTWORK") end
 b.icon:SetTexture(iconPath);b.icon:ClearAllPoints();b.icon:SetAllPoints(b);b.icon:SetTexCoord(0,1,0,1)
 if b.GetRegions then for _,texture in ipairs({b:GetRegions()}) do if texture.GetTexture then local path=texture:GetTexture();if path=="Interface\\Minimap\\MiniMap-TrackingBorder" or path=="Interface\\Minimap\\UI-Minimap-Background" then texture:Hide() end end end end
 b:RegisterForClicks("LeftButtonUp","RightButtonUp");b:RegisterForDrag("LeftButton")
 b:SetScript("OnClick",function(button,mouse) self:LauncherClick(button,mouse) end)
 b:SetScript("OnEnter",function(button) if GameTooltip and not button.dragging then GameTooltip:SetOwner(button,"ANCHOR_LEFT");self:LauncherTooltip(GameTooltip);GameTooltip:Show() end end)
 b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
 b:SetScript("OnDragStart",function(button)
  if self.readOnly or d.lock or InCombatLockdown() or button:GetParent()~=Minimap then return end
  button.dragging=true;button:SetScript("OnUpdate",function()
   if button:GetParent()~=Minimap or InCombatLockdown() then button.dragging=nil;button:SetScript("OnUpdate",nil);return end
   local cx,cy=Minimap:GetCenter();local x,y=GetCursorPosition();local scale=Minimap:GetEffectiveScale()
   if cx and cy and x and y and scale and scale>0 then d.minimapPos=math.floor(math.deg(math.atan2(y/scale-cy,x/scale-cx)));self:PlaceLauncher() end
  end)
 end)
 b:SetScript("OnDragStop",function(button) if button.dragging then button.suppressClickUntil=GetTime()+.15 end;button.dragging=nil;button:SetScript("OnUpdate",nil) end)
 b:HookScript("OnHide",function(button) button.dragging=nil;button:SetScript("OnUpdate",nil) end)
 Minimap:HookScript("OnSizeChanged",function() self:PlaceLauncher() end);Minimap:HookScript("OnShow",function() self:PlaceLauncher() end)
 self:UpdateLauncher()
end
function RT:UpdateLauncher()
 local d=self:LauncherSettings();local b=self.launcher
 if not b then self:CreateLauncher();return end
 if d.hide then b:Hide() else b:Show() end
 self:PlaceLauncher()
end
function RT:ResetCompactWindow()
 if self.readOnly or InCombatLockdown() then return end
 self:CreateWindow();self.window:SetSize(900,560);self.window:ClearAllPoints();self.window:SetPoint("CENTER",UIParent,"CENTER",0,0);self:LayoutWindow(true)
end
function RT:RefreshBotbar()
 local f=self.botbar;if not f then return end
 if not self.Access:Feature("pb.control") then f:Hide();return end
 local count=0;for _ in pairs(self.runtime.botSelection or {}) do count=count+1 end
 f.scope:SetText(string.format(self:Text("r7_selected_bots"),count))
 local pb=self.modules.playerbots;local valid=count>0 and pb.presence=="present" and pb.rosterValid and pb.identity==self:Identity() and GetTime()-(pb.rosterAt or 0)<=30
 for id,b in pairs(f.buttons) do if valid and (id~="attack" or count==1 and UnitExists("target")) then b:Enable() else b:Disable() end end
end
function RT:ToggleBotbar()
 if not self.Access:Feature("pb.control") then self:ShowError("r12_no_permission");return nil,"r12_no_permission" end
 if not self.botbar then
  local f=CreateFrame("Frame","RealmToolsBotbar",UIParent);self.botbar=f;f:SetTemplate("Default");f:SetFrameStrata("DIALOG");f:SetSize(344,68);f:SetClampedToScreen(true);f:SetMovable(true);f:EnableMouse(true);f:SetPoint("CENTER",UIParent,"CENTER",0,-210);f.buttons={}
  local saved=self.db.ui.botbar
  if type(saved)=="table" and self.Validate.Integer(saved.x,-10000,10000) and self.Validate.Integer(saved.y,-10000,10000) then f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER",saved.x,saved.y) end
  f.scope=f:CreateFontString(nil,"OVERLAY");W.Font(f.scope);f.scope:SetPoint("TOPLEFT",8,-7);f.scope:SetJustifyH("LEFT");f.scope:SetWidth(300)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT");drag:SetPoint("TOPRIGHT",-30,0);drag:SetHeight(26);drag:EnableMouse(true);drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart",function() if not InCombatLockdown() then f:StartMoving() end end)
  drag:SetScript("OnDragStop",function() f:StopMovingOrSizing();if not self.readOnly and f.GetCenter then local x,y=f:GetCenter();if x and y then self.db.ui.botbar={x=math.floor(x-UIParent:GetWidth()/2),y=math.floor(y-UIParent:GetHeight()/2)} end end end)
  for i,id in ipairs({"follow","stay","attack","flee"}) do local label=({follow="Follow",stay="Stay",attack="Attack",flee="Flee"})[id];local b=W:Button(f,label,function() self:DispatchSelectedBots(id) end,77);b:SetPoint("TOPLEFT",8+(i-1)*83,-32);W:Persist();f.buttons[id]=b end
  local close=W:Button(f,"X",function() f:Hide() end,20);close:SetPoint("TOPRIGHT",-5,-3);W:Persist()
  f:Hide();tinsert(UISpecialFrames,"RealmToolsBotbar")
 end
 if self.botbar:IsShown() then self.botbar:Hide() else self.botbar:Show();self:RefreshBotbar() end
end
