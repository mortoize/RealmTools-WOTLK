local _,ns=...
local RT=ns.RT;local W=RT.Widgets;local N=RT.Native
local function caption(key) local t="native_field_"..key;local text=RT:Text(t);return text~=t and text or key:gsub("^_",""):gsub("(%l)(%u)","%1 %2") end
function RT:OpenNative(id)
 local entry,err=N:Get(id);if not entry then self:ShowError(err);return end
 if not self.Access:Native(entry) then self:ShowError("r12_no_permission");return nil,"r12_no_permission" end
 if entry.unavailable then self:ShowError(entry.unavailable) end
 if entry.delegate then self:Open(entry.delegate);return end
 if self.page~="native" then self.runtime.nativeOrigin={module=self.uiModule,page=self.uiPage} end
 self.runtime.nativeSelected=id;self:Open("native")
end
local areas={world={go=true,tele=true,npc=true,gobject=true,summon=true,appear=true,recall=true,event=true,pool=true,wp=true,waypoint=true,worldstate=true,disable=true,spawn=true,spawngroup=true},groups={group=true,guild=true,instance=true,arena=true,bg=true,battlefield=true,lfg=true,spectator=true,deserter=true},admin={account=true,rbac=true,server=true,reload=true,ban=true,unban=true,baninfo=true,banlist=true,ticket=true,send=true,gm=true,cheat=true,save=true,pdump=true,mute=true,unmute=true}}
RT.NativeAreas=areas
function RT:RenderNativeCatalog()
 self.Access:ExploreCatalog()
 local d=self.runtime.drafts.catalog;d.query=d.query or "";d.group=d.group or ""
 local groups={{"",self:Text("native_all_groups")}};local seen={}
 for _,row in ipairs(self.NativeIndex) do if self.Access:Native(row) and not seen[row.group] then seen[row.group]=true;groups[#groups+1]={row.group,self:Text("native_group_"..row.group)} end end
 table.sort(groups,function(a,b) if a[1]==b[1] then return false elseif a[1]=="" then return true elseif b[1]=="" then return false else return a[2]<b[2] end end)
 local s=self:Section(self:Text("catalog"))
 local query=self:Field(s,1,1,self:Text("search"),"query","");query.enter=function() d.offset=0;self:Render() end
 local select=self:Choice(s,2,1,self:Text("native_category"),"group",groups,"");select.callback=function(value) d.group=value;d.offset=0;self:Render() end
 self:Control(s,1,2,self:Text("search"),function() d.offset=0;self:Render() end)
 self:Control(s,2,2,self:Text("native_favorites"),function() d.favorites=not d.favorites;d.offset=0;self:Render() end)
 local rows={};local area=areas[d.area];local folded=self:FoldSearch(d.query)
 for _,row in ipairs(self.NativeIndex) do
  if self.Access:Native(row) and (not area or area[row.command:match("^(%S+)")]) and (d.group=="" or d.group==row.group) and N:Search(row,d.query) and (not d.favorites or self.db.favorites and self.db.favorites[row.id]) then
   rows[#rows+1]=row
  end
 end
 table.sort(rows,function(a,b)
  local function rank(r) local c=RT:FoldSearch(r.command);if c==folded then return 0 end;if folded~="" and c:find(folded,1,true) then return 1 end;return 2 end
  local ar,br=rank(a),rank(b);return ar==br and a.command<b.command or ar<br
 end)
 local limit=self:VisibleRows(160,10);local offset=tonumber(d.offset) or 0;if offset>=#rows then offset=0 end
 local list=self:Section(self:Text("catalog").." · "..#rows)
 for i=1,math.min(limit,#rows-offset) do local entry=rows[offset+i];self:ListRow(list,i,entry.command..(entry.unavailable and " · "..self:Text("unavailable") or ""),function() self:OpenNative(entry.id) end) end
 self:Pager(list,offset,#rows,limit,function(value) d.offset=value;self:Render() end)
end
function RT:NativeField(s,index,field,values)
 local width=(s:GetWidth()-27)/2;local x=9+((index-1)%2)*(width+9);local y=-(s.fieldY or W:FontSize()+14)
 local title=caption(field.key)..(field.optional and " · "..self:Text("native_optional") or "");local current=values[field.key];local kind=field.kind;local choices
 if kind=="bool" then choices={{"1",self:Text("native_on")},{"0",self:Text("native_off")}}
 elseif kind=="literal" then choices={{field.value,field.value}}
 elseif field.values then choices={};for _,value in ipairs(field.values) do choices[#choices+1]={value,value} end end
 if choices then
  if field.optional then table.insert(choices,1,{"",self:Text("native_default")}) end
  if current==nil then current=field.optional and "" or choices[1][1];values[field.key]=current end
  return self:Place(W:Select(s,title,choices,current,function(value) values[field.key]=value end,width),s,x,y)
 elseif kind=="variant" then
  local options={};if field.optional then options[#options+1]={0,self:Text("native_default")} end
  for i,branch in ipairs(field.choices) do options[#options+1]={i,self:Text("native_type_"..branch.kind)..(branch.tag and " / "..branch.tag or branch.value and " / "..branch.value or "")} end
  local selected=type(current)=="table" and current.branch or (field.optional and 0 or 1);local value=type(current)=="table" and current.value or ""
  if selected~=0 and type(current)~="table" then values[field.key]={branch=selected,value=value} end
  local select=self:Place(W:Select(s,title,options,selected,function(choice) values[field.key]=choice==0 and "" or {branch=choice,value=value};self:Render() end,width),s,x,y)
  local branch=field.choices[selected]
  if branch and branch.kind~="literal" then
   local input=self:Place(W:Input(s,self:Text("native_value"),value,function(text) values[field.key]={branch=selected,value=text} end,width),s,x,y-select:GetHeight()-7)
   if field.sensitive then input.sensitive=true;input.edit:SetPassword(true) end
  end
  return select
 else
  local default=kind=="player" and not field.optional and self.window.name.edit:GetText() or "";if current==nil then current=default;values[field.key]=current end
  local input=self:Place(W:Input(s,title,current,function(value) values[field.key]=value end,width),s,x,y)
  if field.sensitive or kind=="secret" then input.sensitive=true;input.edit:SetPassword(true) end;return input
 end
end
function RT:RenderNativeForm()
 local entry,err=N:Get(self.runtime.nativeSelected);if not entry then self:ShowError(err);self:Render("catalog");return end
 self.runtime.nativeDrafts=self.runtime.nativeDrafts or {};local draft=self.runtime.nativeDrafts[entry.id] or {values={}};self.runtime.nativeDrafts[entry.id]=draft;draft.at=GetTime();draft.sensitiveKeys={}
 for _,form in ipairs(entry.forms) do for _,field in ipairs(form.fields) do if field.sensitive or field.kind=="secret" then draft.sensitiveKeys[field.key]=true end end end
 local count,oldest,oldAt=0,nil,math.huge
 for id,row in pairs(self.runtime.nativeDrafts) do count=count+1;if id~=entry.id and (row.at or 0)<oldAt then oldest=id;oldAt=row.at or 0 end end
 if count>32 and oldest then self.runtime.nativeDrafts[oldest]=nil end
 draft.form=draft.form or entry.forms[1].id;local form=N:Form(entry,draft.form)
 self:Strip({{"back",self:Text("r7_previous")},{"favorite",self:Text("native_favorite_toggle")},{"help",self:Text("native_help")},{"details",self:Text("r7_details")}},nil,function(action)
  if action=="back" then local origin=self.runtime.nativeOrigin;if origin and origin.module and origin.page then self:Navigate(origin.module,origin.page) else self:Render("catalog") end
  elseif action=="favorite" then if self.readOnly then self:ShowError("readonly");return end;self.db.favorites=self.db.favorites or {};self.db.favorites[entry.id]=not self.db.favorites[entry.id] or nil
  elseif action=="help" then self:RunRead("gm.native.help",{route=entry.id})
  else self:ShowDetails(self:Text(entry.selection and "native_selection_scope" or "native_scope").."\n\n"..(entry.syntax or self:Text("native_no_help")).."\n\n"..self:Text(entry.output=="server_log" and "native_server_log" or "native_argument_note")) end
 end)
 local s=self:Section(self:Text("native_parameters"));local y=W:FontSize()+14
 if #entry.forms>1 then
  local choices={};for _,f in ipairs(entry.forms) do local key="native_variant_"..f.id;choices[#choices+1]={f.id,self:Text(key)~=key and self:Text(key) or f.id} end
  local select=W:Select(s,self:Text("native_variant"),choices,draft.form,function(value) draft.form=value;draft.values={};self:Render() end,s:GetWidth()-18);self:Place(select,s,9,-y);y=y+select:GetHeight()+8
 end
 local index=1
 while index<=#form.fields do
  local field=form.fields[index];local nextField=form.fields[index+1];s.fieldY=y
  local f=self:NativeField(s,1,field,draft.values);local height=f:GetHeight()
  if field.kind=="variant" then height=height*2+8
  elseif nextField and nextField.kind~="variant" then local right=self:NativeField(s,2,nextField,draft.values);height=math.max(height,right:GetHeight());index=index+1 end
  y=y+height+8;index=index+1
 end
 local confirmation=form.confirmation or entry.confirmation
 if confirmation then local f=W:Input(s,self:Text("native_confirmation")..": "..confirmation,draft.confirmation or "",function(value) draft.confirmation=value end,s:GetWidth()-18);self:Place(f,s,9,-y);y=y+f:GetHeight()+8 end
 local go=W:Button(s,self:Text(entry.readonly and "r7_actions" or "review"),function()
  local args={route=entry.id,form=form.id,values=draft.values,confirmation=draft.confirmation,targetScope=self.runtime.targetScope}
  if entry.readonly and not (self:UseTargetMode() and self.runtime.targetScope=="self") then self:RunRead("gm.native.read",args) else self:Perform(entry.readonly and "gm.native.read" or "gm.native.write",args) end
 end,180,self:UseTargetMode() and self.runtime.targetScope=="self");self:Place(go,s,s:GetWidth()-189,-y)
end
