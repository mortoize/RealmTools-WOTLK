local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local N=RT.Native
local function anchor(frame,parent,x,y) frame:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);return frame end
local function label(key)
    local token="native_field_"..key;local text=RT:Text(token)
    if text~=token then return text end
    return key:gsub("^_",""):gsub("(%l)(%u)","%1 %2")
end
function RT:OpenNative(id)
    local entry,err=N:Get(id);if not entry then self:ShowError(err);return end
    if entry.unavailable then self:ShowError(entry.unavailable) end
    if entry.delegate then self:Open(entry.delegate);return end
    self.runtime.nativeSelected=id;self:Render("native")
end
function RT:RenderNativeCatalog()
    local draft=self.runtime.drafts.catalog;local groups={{"",self:Text("native_all_groups")}};local seen={}
    for _,row in ipairs(self.NativeIndex) do if not seen[row.group] then seen[row.group]=true;groups[#groups+1]={row.group,self:Text("native_group_"..row.group)} end end
    table.sort(groups,function(a,b) if a[1]==b[1] then return false elseif a[1]=="" then return true elseif b[1]=="" then return false else return a[2]<b[2] end end)
    local s=self:Section(self:Text("catalog"),165)
    local search=self:Field(s,1,1,self:Text("search"),"query","");search.enter=function() draft.offset=0;self:Render() end
    local select=self:Choice(s,2,1,self:Text("native_category"),"group",groups,"");select.callback=function(value) draft.group=value;draft.offset=0;self:Render() end
    self:Control(s,1,2,self:Text("search"),function() draft.offset=0;self:Render() end)
    self:Control(s,2,2,self:Text("native_favorites"),function() draft.favorites=not draft.favorites;draft.offset=0;self:Render() end)
    local rows={};local query=draft.query or ""
    for _,row in ipairs(self.NativeIndex) do
        if (draft.group=="" or draft.group==row.group) and N:Search(row,query) and (not draft.favorites or self.db.favorites and self.db.favorites[row.id]) then rows[#rows+1]=row end
    end
    local offset=tonumber(draft.offset) or 0;if offset>=#rows then offset=0 end
    local list=self:Section(self:Text("catalog").." ("..#rows..")",530)
    for i=1,10 do local row=rows[offset+i];if row then
        local title=row.command..(row.unavailable and " · "..self:Text("unavailable") or "")
        anchor(W:Button(list,title,function() self:OpenNative(row.id) end,list:GetWidth()-28),list,14,-34-(i-1)*40)
    end end
    self:Control(list,1,8,"<-",function() draft.offset=math.max(0,offset-10);self:Render() end)
    self:Control(list,2,8,"->",function() if offset+10<#rows then draft.offset=offset+10;self:Render() end end)
end
function RT:NativeField(section,index,field,values)
    local width=(section:GetWidth()-42)/2;local x=14+((index-1)%2)*(width+14);local y=-32-math.floor((index-1)/2)*70
    local caption=label(field.key)..(field.optional and " · "..self:Text("native_optional") or "")
    local current=values[field.key];local kind=field.kind
    local options
    if kind=="bool" then options={{"1",self:Text("native_on")},{"0",self:Text("native_off")}}
    elseif kind=="literal" then options={{field.value,field.value}}
    elseif field.values then options={};for _,v in ipairs(field.values) do options[#options+1]={v,v} end end
    if options then
        if field.optional then table.insert(options,1,{"",self:Text("native_default")}) end
        if current==nil then current=field.optional and "" or options[1][1];values[field.key]=current end
        return anchor(W:Select(section,caption,options,current,function(value) values[field.key]=value end,width),section,x,y)
    elseif kind=="variant" then
        local choices={};if field.optional then choices[#choices+1]={0,self:Text("native_default")} end
        for i,branch in ipairs(field.choices) do choices[#choices+1]={i,self:Text("native_type_"..branch.kind)..(branch.tag and " / "..branch.tag or branch.value and " / "..branch.value or "")} end
        local selected=type(current)=="table" and current.branch or (field.optional and 0 or 1)
        local value=type(current)=="table" and current.value or ""
        if selected~=0 and type(current)~="table" then values[field.key]={branch=selected,value=value} end
        local select=anchor(W:Select(section,caption,choices,selected,function(choice)
            values[field.key]=choice==0 and "" or {branch=choice,value=value};self:Render()
        end,width),section,x,y)
        local branch=field.choices[selected]
        if branch and branch.kind~="literal" then
            local edit=anchor(W:Input(section,self:Text("native_value"),value,function(text) values[field.key]={branch=selected,value=text} end,width),section,x,y-64)
            if field.sensitive then edit.sensitive=true;edit.edit:SetPassword(true) end
        end
        return select
    else
        local default=kind=="player" and not field.optional and self.window.name.edit:GetText() or ""
        if current==nil then current=default;values[field.key]=current end
        local input=anchor(W:Input(section,caption,current,function(value) values[field.key]=value end,width),section,x,y)
        if field.sensitive or kind=="secret" then input.sensitive=true;input.edit:SetPassword(true) end
        return input
    end
end
function RT:RenderNativeForm()
    local entry,err=N:Get(self.runtime.nativeSelected)
    if not entry then self:ShowError(err);self:Render("catalog");return end
    self.runtime.nativeDrafts=self.runtime.nativeDrafts or {}
    local draft=self.runtime.nativeDrafts[entry.id] or {values={}};self.runtime.nativeDrafts[entry.id]=draft
    draft.at=GetTime();draft.sensitiveKeys={}
    for _,f in ipairs(entry.forms) do for _,field in ipairs(f.fields) do if field.sensitive or field.kind=="secret" then draft.sensitiveKeys[field.key]=true end end end
    local count,oldest,oldAt=0,nil,math.huge
    for id,row in pairs(self.runtime.nativeDrafts) do count=count+1;if id~=entry.id and (row.at or 0)<oldAt then oldest=id;oldAt=row.at or 0 end end
    if count>32 and oldest then self.runtime.nativeDrafts[oldest]=nil end
    draft.form=draft.form or entry.forms[1].id
    local form=N:Form(entry,draft.form)
    local s=self:Section(entry.command,230)
    local choices={};for _,f in ipairs(entry.forms) do choices[#choices+1]={f.id,self:Text("native_variant_"..f.id)~= "native_variant_"..f.id and self:Text("native_variant_"..f.id) or f.id} end
    anchor(W:Select(s,self:Text("native_variant"),choices,draft.form,function(value) draft.form=value;draft.values={};self:Render() end,(s:GetWidth()-42)/2),s,14,-32)
    self:Control(s,2,1,self:Text("native_favorite_toggle"),function()
        if self.readOnly then self:ShowError("readonly");return end
        self.db.favorites=self.db.favorites or {};self.db.favorites[entry.id]=not self.db.favorites[entry.id] or nil
    end)
    self:Control(s,1,2,self:Text("catalog"),function() self:Render("catalog") end)
    self:Control(s,2,2,self:Text("native_help"),function()
        local op,errorCode=self:Run("gm.native.help",{route=entry.id});if not op then self:ShowError(errorCode) end
    end)
    self:Note(s,3,self:Text(entry.selection and "native_selection_scope" or "native_scope")..(entry.output=="server_log" and "\n"..self:Text("native_server_log") or ""))
    local index=1
    while index<=#form.fields do
        local field=form.fields[index];local nextField=form.fields[index+1]
        local height=field.kind=="variant" and 190 or 115
        local block=self:Section(self:Text("native_parameters"),height);self:NativeField(block,1,field,draft.values)
        if field.kind~="variant" and nextField and nextField.kind~="variant" then self:NativeField(block,2,nextField,draft.values);index=index+1 end
        index=index+1
    end
    local actions=self:Section(self:Text("review"),230)
    local confirmation=form.confirmation or entry.confirmation
    if confirmation then anchor(W:Input(actions,self:Text("native_confirmation")..": "..confirmation,draft.confirmation or "",function(value) draft.confirmation=value end,(actions:GetWidth()-42)/2),actions,14,-32) end
    self:Control(actions,2,1,self:Text("review"),function()
        self:Review(entry.readonly and "gm.native.read" or "gm.native.write",{route=entry.id,form=form.id,values=draft.values,confirmation=draft.confirmation})
    end)
    self:Note(actions,2,self:Text("native_argument_note"))
    self:Note(actions,3,entry.syntax or self:Text("native_no_help"))
end
