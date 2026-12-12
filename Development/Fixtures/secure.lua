-- C primitives/hardware are modelled; the dispatcher itself is pinned FrameXML.
local methods=getmetatable(UIParent).__index
function methods:SetAttribute(key,value)
 assert(not combat,"protected attribute in combat")
 self.attributes=self.attributes or {};self.attributes[key]=value
end
function methods:GetAttribute(prefix,name,suffix)
 local a=self.attributes or {}
 if not name then return a[prefix] end
 return a[prefix..name..suffix] or a["*"..name..suffix] or a[prefix..name.."*"] or a["*"..name.."*"] or a[name]
end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
function SpellCanTargetItem() return false end
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
 local f=create(kind,name,parent,template)
 if template=="SecureActionButtonTemplate" then f.secure=true;f:SetScript("OnClick",SecureActionButton_OnClick) end
 return f
end
function HardwareClick(f)
 if f.disabled or not f:IsVisible() then return end
 assert(not f.secure or f:GetScript("OnClick")==SecureActionButton_OnClick,"native dispatcher was replaced")
 hardware=true
 if f:GetScript("PreClick") then f:GetScript("PreClick")(f,"LeftButton") end
 if f:GetScript("OnClick") then f:GetScript("OnClick")(f,"LeftButton",false) end
 if f:GetScript("PostClick") then f:GetScript("PostClick")(f,"LeftButton") end
 hardware=false
end
function RunMacroText(text)
 assert(hardware,"protected macro without hardware")
 for line in text:gmatch("[^\n]+") do
  if line=="/target [nocombat] player" and not combat then lastName,lastGUID=targetName,targetGUID;targetName,targetGUID=UnitName("player"),UnitGUID("player")
  elseif line=="/targetlasttarget [nocombat]" and not combat then targetName,lastName=lastName,targetName;targetGUID,lastGUID=lastGUID,targetGUID
  elseif line=="/mrealmselfsend" then SlashCmdList.MORTOIZEREALMSELF() end
 end
end
