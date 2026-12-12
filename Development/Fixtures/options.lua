-- AceGUI widget/client primitives only. Registry and Dialog are unmodified
-- sources extracted from the reviewed ElvUI installer by integration_contracts.
local gui=ElvUI[1].Libs.AceGUI
local create=gui.Create
local methods={}
function methods:SetLayout(value) self.layout=value end
function methods:AddChild(child) self.children[#self.children+1]=child;child.parent=self end
function methods:PauseLayout() end
function methods:ResumeLayout() end
function methods:DoLayout() end
function methods:PerformLayout() end
function methods:SetCallback(event,callback) self.callbacks[event]=callback end
function methods:SetUserData(key,value) self.userdata[key]=value end
function methods:GetUserData(key) return self.userdata[key] end
function methods:GetUserDataTable() return self.userdata end
function methods:SetWidth(value) self.width=value end
function methods:SetHeight(value) self.height=value end
function methods:SetLabel(value) self.label=value end
function methods:SetText(value) self.textValue=value end
function methods:SetValue(value) self.value=value end
function methods:SetList(value) self.list=value end
function methods:SetDisabled(value) self.disabled=value end
function methods:SetTriState(value) self.tristate=value end
function methods:SetFontObject(value) self.fontObject=value end
function methods:SetStatusTable(value) self.status=value end
function gui:Create(kind)
    local widget
    if kind=='InlineGroup' or kind=='EditBox' or self.constructors[kind] then widget=create(self,kind)
    else widget={type=kind,frame=CreateFrame('Frame',nil,UIParent)} end
    widget.children={};widget.callbacks={};widget.userdata={}
    for key,value in pairs(methods) do if not widget[key] then widget[key]=value end end
    widget.nativeReleaseBaseline=widget.OnRelease
    widget.ReleaseChildren=function(self)
        for _,child in ipairs(self.children) do child:ReleaseChildren();gui:Release(child) end
        self.children={}
    end
    return widget
end
