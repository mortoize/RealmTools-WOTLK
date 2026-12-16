-- Original fixtures implementing the documented 3.3.5a surface used here.
clock=0;money=10000;targetName="Tester";targetGUID="Player-1";combat=false
sent={};chat={};frames={};UISpecialFrames={};SlashCmdList={};GameFontNormal={}
function GetTime() return clock end
function time() return 100000+math.floor(clock) end
function GetLocale() return "huHU" end
function GetRealmName() return "Test Realm" end
function UnitName(unit) if unit=="player" then return "Tester" end;if unit=="target" then return targetName end end
function UnitGUID(unit) if unit=="player" then return "Player-1" end;if unit=="target" then return targetGUID end end
function UnitExists(unit) return UnitGUID(unit)~=nil end
function UnitIsPlayer(unit) return UnitExists(unit) and not targetNPC end
function GetMoney() return money end
function InCombatLockdown() return combat end
function UnitInParty() return true end
function UnitInRaid() return nil end
function GetNumPartyMembers() return 0 end
function GetNumRaidMembers() return 0 end
function UnitClass() return "Paladin","PALADIN" end
function UnitRace() return "Human","Human" end
knownSpells={}
function IsSpellKnown(id) return knownSpells[id]==true end
function UnitLevel() return 80 end
function GetInstanceInfo() return "World","none",0 end
function GetPartyLeaderIndex() return 0 end
function IsRaidLeader() return true end
function IsPartyLeader() return GetPartyLeaderIndex()==0 end
function IsPartyLFG() return false end
function SendAddonMessage(prefix,body,channel,target) sent[#sent+1]={prefix,body,channel,target} end
function SendChatMessage(body,channel,language,target) chat[#chat+1]={body,channel,language,target} end
DEFAULT_CHAT_FRAME={AddMessage=function() end}
tinsert=table.insert

local methods={}
local meta={__index=methods}
function CreateFrame(kind,name,parent,template)
 local f=setmetatable({kind=kind,name=name,parent=parent,children={},scripts={},visible=true,width=300,height=100,frameLevel=parent and (parent.frameLevel or 0)+1 or 0,border={.2,.3,.4,1},nativeText="",focus=false},meta)
 if parent then parent.children[#parent.children+1]=f end
 if name then _G[name]=f end
 frames[#frames+1]=f
 if template=="UIPanelScrollFrameTemplate" then f.ScrollBar=CreateFrame("Slider",name and name.."ScrollBar",f) end
 if template=="UIDropDownMenuTemplate" then _G[name.."Text"]=CreateFrame("FontString",nil,f);_G[name.."Button"]=CreateFrame("Button",nil,f) end
 return f
end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event,fn) local old=self.scripts[event];self.scripts[event]=function(...) if old then old(...) end;fn(...) end end
function methods:SetPoint(...) self.anchor={...};self.anchors=self.anchors or {};self.anchors[self.anchor[1]]=self.anchor end
function methods:ClearAllPoints() self.anchor=nil;self.anchors={} end
function methods:SetAllPoints(target) target=target or self.parent;self.anchors={TOPLEFT={"TOPLEFT",target,"TOPLEFT",0,0},BOTTOMRIGHT={"BOTTOMRIGHT",target,"BOTTOMRIGHT",0,0}} end
function methods:SetParent(parent)
 if self.parent==parent then return end
 if self.parent then for i=#self.parent.children,1,-1 do if self.parent.children[i]==self then table.remove(self.parent.children,i) end end end
 self.parent=parent;parent.children[#parent.children+1]=self
end
function methods:GetParent() return self.parent end
function methods:GetName() return self.name end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:SetFont(...) self.font={...} end
function methods:SetNormalFontObject() end
function methods:GetFontString() return self.fontstring end
function methods:SetFontString(region) self.fontstring=region end
function methods:SetText(text) self.nativeText=text;if (self.kind=="Button" or self.kind=="button") and text and #tostring(text)>0 and not self.fontstring then self.fontstring=self:CreateFontString() end;if self.fontstring then self.fontstring.nativeText=text end;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function methods:GetText() return self.nativeText end
function methods:SetTextColor(...) self.textColor={...} end
function methods:SetChecked(value) self.checked=value and true or false end
function methods:GetChecked() return self.checked end
function methods:SetCheckedTexture(value) self.checkedTexture=value end
function methods:SetPassword(value) self.password=value end
function methods:SetMultiLine(value) self.multiline=value end
function methods:HighlightText() self.highlighted=true end
function methods:GetStringWidth()
 local max=0;for line in ((self.nativeText or "").."\n"):gmatch("(.-)\n") do max=math.max(max,#line:gsub("[\128-\191]","")*((self.font and self.font[2] or 13)*.55)) end;return max
end
function methods:GetStringHeight()
 local font=self.font and self.font[2] or 13;local lines=0
 for line in ((self.nativeText or "").."\n"):gmatch("(.-)\n") do lines=lines+math.max(1,math.ceil(#line:gsub("[\128-\191]","")*font*.55/math.max(1,self.width or 300))) end
 return math.max(font,lines*font)
end
function methods:SetTemplate() self.border={.2,.3,.4,1} end
function methods:SetBackdropBorderColor(...) self.border={...} end
function methods:GetBackdropBorderColor() return unpack(self.border) end
function methods:SetFrameStrata() end
function methods:SetClampedToScreen() end
function methods:SetMovable() end
function methods:EnableMouse() end
function methods:EnableMouseWheel() end
function methods:EnableKeyboard() end
function methods:RegisterForDrag() end
function methods:RegisterEvent() end
function methods:StartMoving() end
function methods:StopMovingOrSizing() end
function methods:SetAutoFocus() end
function methods:SetTextInsets() end
function methods:SetMaxLetters() end
function methods:SetJustifyH() end
function methods:SetJustifyV() end
function methods:SetWordWrap(value) self.wordWrap=value end
function methods:SetResizable(value) self.resizable=value end
function methods:SetMinResize(...) self.minimum={...} end
function methods:SetMaxResize(...) self.maximum={...} end
function methods:StartSizing() self.sizing=true end
function methods:SetScrollChild(child) self.scrollChild=child end
function methods:SetVerticalScroll(value) self.scroll=value end
function methods:HasFocus() return self.focus end
function methods:SetFocus() self.focus=true;if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end end
function methods:ClearFocus() self.focus=false;if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end end
function methods:SetBlinkSpeed(value) self.blink=value end
function methods:GetBlinkSpeed() return self.blink or .7 end
function methods:Enable() self.disabled=false end
function methods:Disable() self.disabled=true end
function methods:Show() self.visible=true;if self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.visible=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsVisible() return self.visible and (not self.parent or self.parent:IsVisible()) end
function methods:IsShown() return self.visible end
UIParent=CreateFrame("Frame","UIParent");UIParent:SetSize(1920,1080)
local skins={}
nativeSkins=skins
skins.SetModifiedBackdrop=function(frame) frame:SetBackdropBorderColor(.5,.5,.5,1) end
skins.SetOriginalBackdrop=function(frame) frame:SetBackdropBorderColor(.2,.3,.4,1) end
function methods:CreateBackdrop() self.backdrop=CreateFrame("Frame",nil,self) end
function methods:SetFrameLevel(value)
 local delta=value-(self.frameLevel or 0);self.frameLevel=value
 local function shift(frame) for _,child in ipairs(frame.children) do child.frameLevel=(child.frameLevel or 0)+delta;shift(child) end end
 shift(self)
end
function methods:GetFrameLevel() return self.frameLevel or 0 end
function skins:HandleButton(f) f:SetTemplate() end
function skins:HandleEditBox(f) f.backdrop=CreateFrame("Frame",nil,f) end
function skins:HandleDropDownBox(f) f.backdrop=CreateFrame("Frame",nil,f) end
function skins:HandleScrollBar(f) assert(f,"missing native scrollbar") end
local E={media={normFont="ProfileFont",bordercolor={.2,.3,.4,1}},db={general={fontSize=13}},Options={args={}},Libs={},moduleMap={},RegisteredModules={}}
function E:NewModule(name) local module={GetName=function() return name end};self.moduleMap[name]=module;return module end
function E:CallLoadedModule(name) self.moduleMap[name]:Initialize() end
function E:RegisterModule(name) self.registered=name end
function E:GetModule(name) assert(name=="Skins");return skins end
function E:UpdateMedia() end
function E:MortoizeOpenOptions() self.toggleCount=(self.toggleCount or 0)+1;self.Libs.AceConfigDialog.OpenFrames.ElvUI={} end
E.Libs.AceConfigRegistry={NotifyChange=function() end}
E.Libs.AceConfigDialog={OpenFrames={},SelectGroup=function(self,...) self.selected={...} end}
ElvUI={E}
local gui={constructors={},pool={}}
function gui:GetWidgetVersion(kind) return self.constructors[kind] and 1 end
function gui:RegisterWidgetType(kind,constructor) self.constructors[kind]=constructor end
function gui:Create(kind)
 local pool=self.pool[kind];local w=pool and table.remove(pool)
 if not w and self.constructors[kind] then w=self.constructors[kind]() end
 if not w then
  w={type=kind,frame=CreateFrame("Frame",nil,UIParent)}
  if kind=="EditBox" then
   w.editbox=CreateFrame("EditBox",nil,w.frame);skins:HandleEditBox(w.editbox)
   w.SetDisabled=function(self,value) self.disabled=value end
  elseif kind=="InlineGroup" then
   w.border=CreateFrame("Frame",nil,w.frame);w.content=CreateFrame("Frame",nil,w.border)
   w.SetTitle=function(self,title) self.title=title end
  else error("unsupported widget fixture: "..kind) end
  w.OnAcquire=function() end;w.OnRelease=function() end
 end
 if w.OnAcquire then w:OnAcquire() end;w.frame:Show();return w
end
function gui:Release(w)
 if w.OnRelease then w:OnRelease() end;w.frame:Hide()
 self.pool[w.type]=self.pool[w.type] or {};table.insert(self.pool[w.type],w)
end
E.Libs.AceGUI=gui
function LibStub() return nil end
function UIDropDownMenu_Initialize(menu,fn) menu.initialize=fn end
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton() end
function UIDropDownMenu_SetText(menu,text) menu.nativeText=text end
function UIDropDownMenu_SetWidth(menu,width) menu.width=width end
function CloseDropDownMenus() UIDROPDOWNMENU_OPEN_MENU=nil end
function hooksecurefunc(object,key,callback) local old=object[key];object[key]=function(...) local result=old(...);callback(...);return result end end

-- Additional documented client primitives used by native checkbox/launcher peers.
function methods:IsObjectType(kind) return self.kind==kind end
function methods:StripTextures() self.stripped=true end
function methods:Size(w,h) self:SetSize(w,h or w) end
function methods:SetInside(parent,x,y) parent=parent or self.parent;self:ClearAllPoints();self:SetPoint("TOPLEFT",parent,"TOPLEFT",x or 0,-(y or 0));self:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-(x or 0),y or 0) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:SetTexture(value) self.texture=value end
function methods:GetTexture() return self.texture end
function methods:SetTexCoord(...) self.texCoord={...} end
function methods:SetVertexColor(...) self.vertexColor={...} end
function methods:SetNormalTexture(value) self.normalTexture=value end
function methods:SetPushedTexture(value) self.pushedTexture=value end
function methods:SetHighlightTexture(value) self.highlightTexture=value end
function methods:GetCheckedTexture() return self.checkedRegion end
local oldChecked=methods.SetCheckedTexture
function methods:SetCheckedTexture(value) oldChecked(self,value);self.checkedRegion=self.checkedRegion or self:CreateTexture();self.checkedRegion:SetTexture(value) end
function methods:SetDisabledCheckedTexture(value) self.disabledCheckedRegion=self.disabledCheckedRegion or self:CreateTexture();self.disabledCheckedRegion:SetTexture(value) end
function methods:GetDisabledCheckedTexture() return self.disabledCheckedRegion end
function methods:SetDisabledTexture(value) self.disabledRegion=self.disabledRegion or self:CreateTexture();self.disabledRegion:SetTexture(value) end
function methods:GetDisabledTexture() return self.disabledRegion end
function methods:GetRegions() local regions={};for _,child in ipairs(self.children) do if child.kind=="Texture" or child.kind=="FontString" then regions[#regions+1]=child end end;return unpack(regions) end
function methods:GetChildren() local children={};for _,child in ipairs(self.children) do if child.kind~="Texture" and child.kind~="FontString" then children[#children+1]=child end end;return unpack(children) end
function methods:SetFrameStrata(value) self.strata=value end
function methods:GetFrameStrata() return self.strata or "MEDIUM" end
function methods:SetScale(value) self.scale=value end
function methods:GetScale() return self.scale or 1 end
function methods:GetEffectiveScale() return self:GetScale() end
function methods:GetCenter() return self.cx or 500,self.cy or 500 end
function methods:GetNumPoints() local n=0;for _ in pairs(self.anchors or {}) do n=n+1 end;return n end
function methods:GetPoint(index) local n=0;for _,p in pairs(self.anchors or {}) do n=n+1;if n==(index or 1) then return unpack(p) end end end
function methods:RegisterForClicks(...) self.clicks={...} end
function GetCursorPosition() return cursorX or 600,cursorY or 500 end
ElvUI[1].private={skins={checkBoxSkin=false}}
ElvUI[1].Media={Textures={Melli="NativeMelli"}}
