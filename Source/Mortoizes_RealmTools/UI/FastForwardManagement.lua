local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local W=RT.Widgets;local J=RT.JSON
local function stamp(value)
 if value==nil or value==J.null then return RT:Text("unknown") end
 if type(value)=="string" then return value:gsub("T"," "):gsub("Z$"," UTC") end
 return tostring(value)
end
function FF:JobLabel(job)
 local spec=job.spec:match("%.(.+)$") or job.spec
 local token=({[1]="warrior",[2]="paladin",[3]="hunter",[4]="rogue",[5]="priest",[6]="death-knight",[7]="shaman",[8]="mage",[9]="warlock",[11]="druid"})[job.class]
 local who=job.characterName~="" and job.characterName or self:ClassLabel(token)
 return "#"..job.jobId.." · "..job.accountName.." / "..who.." · "..self:SpecLabel(spec).." · "..RT:Text("ff_"..job.status)
end
function RT:RenderFastForwardJobs(d)
 d.jobSource=d.jobSource or "server"
 self:Strip({{"server",self:Text("r9_server_jobs")},{"local",self:Text("r9_local_jobs")}},d.jobSource,function(value) d.jobSource=value;self:Render() end)
 if d.jobSource=="local" then self:RenderFastForwardLocalJobs(d);return end
 local c=FF:ServerCache();d.serverFilters=d.serverFilters or {state="open",kind="all",class="all"};local filters=d.serverFilters
 if c.error then local e=self:Section(self:Text("status"));self:Note(e,1,self:Text(c.error)) end
 if not d.serverDetail then
 local s=self:Section(self:Text("r9_filter_jobs"))
 local function field(col,row,label,key)
  local f=W:Input(s,label,filters[key] or "",function(value) filters[key]=value end,(s:GetWidth()-27)/2);self:Place(f,s,9+(col-1)*(s:GetWidth()-9)/2,-W:FontSize()-14-(row-1)*53)
 end
 field(1,1,self:Text("ff_account"),"account");field(2,1,self:Text("name"),"character")
 local classes={{"all",self:Text("r9_all")}};for _,class in ipairs(FF.classes) do classes[#classes+1]=class end
 local stateOptions={};for _,state in ipairs({"open","all","reserved","queued","applying","relocating","completed","failed","cancelled","expired"}) do stateOptions[#stateOptions+1]={state,self:Text(state=="open" and "r9_open" or state=="all" and "r9_all" or "ff_"..state)} end
 local function choice(col,row,label,key,options)
  local f=W:Select(s,label,options,filters[key],function(value) filters[key]=value end,(s:GetWidth()-27)/2);self:Place(f,s,9+(col-1)*(s:GetWidth()-9)/2,-W:FontSize()-14-(row-1)*53)
 end
 choice(1,2,"Class","class",classes);choice(2,2,self:Text("status"),"state",stateOptions)
 choice(1,3,self:Text("r9_origin"),"kind",{{"all",self:Text("r9_all")},{"reservation",self:Text("ff_new")},{"apply",self:Text("ff_existing")},{"unknown",self:Text("unknown")}})
 local refresh=W:Button(s,self:Text("r9_refresh"),function() FF:ReadServerList(filters) end,160);self:Place(refresh,s,s:GetWidth()-169,-W:FontSize()-14-106);if c.listPending then refresh:Disable() end
 s:SetHeight(math.max(195,s.manualHeight or 0))
 local list=self:Section(self:Text("r9_server_jobs").." · "..tostring(c.total or 0))
 if c.total==nil then self:Note(list,1,self:Text("r9_list_hint"))
 elseif #c.rows==0 then self:Note(list,1,self:Text("r9_no_jobs"))
 else for i,row in ipairs(c.rows) do local id=row.jobId;local b=self:ListRow(list,i,FF:JobLabel(row),function() d.serverDetail=true;FF:ReadServerStatus(id);self:Render() end);W:Selected(b,id==c.selected) end end
 local y=-W:FontSize()-19-math.max(1,#c.rows)*(W:RowHeight()+2)
 local previous=W:Button(list,self:Text("r7_previous"),function()
  local back={};for i,value in ipairs(c.back) do back[i]=value end;local before=table.remove(back);FF:ReadServerList(c.filters,before~=0 and before or nil,back)
 end,90);self:Place(previous,list,9,y);if #c.back==0 or c.listPending then previous:Disable() end
 local nextPage=W:Button(list,self:Text("r7_next"),function()
  local back={};for i,value in ipairs(c.back) do back[i]=value end;back[#back+1]=c.before or 0;FF:ReadServerList(c.filters,c.nextBefore,back)
 end,90);self:Place(nextPage,list,105,y);if not c.hasMore or c.listPending then nextPage:Disable() end
 local counts={};for state,count in pairs(c.states or {}) do counts[#counts+1]=self:Text("ff_"..state)..": "..count end;table.sort(counts)
 if #counts>0 then local n=W:Label(list,table.concat(counts," · "),math.max(100,list:GetWidth()-215),W:RowHeight()*2);self:Place(n,list,205,y) end
 return
 end
 self:Strip({{"back",self:Text("r7_previous").." · "..self:Text("r9_server_jobs")}},nil,function() d.serverDetail=false;self:Render() end)
 local job=c.detail
 if not job or job.jobId~=c.selected then local s=self:Section(self:Text("status"));self:Note(s,1,self:Text("r9_loading_job"));self:Control(s,1,2,"Status",function() FF:ReadServerStatus(c.selected) end);return end
 local details=self:Section(FF:JobLabel(job))
 local lines={"Request ID: "..job.requestId,"Level "..job.level.." · "..job.gear.." · "..FF:RoleLabel(job.role).." · "..FF:SpecLabel(job.spec:match("%.(.+)$") or job.spec),self:Text("r9_revision")..": "..job.revision.." · "..self:Text("r9_attempts")..": "..job.attemptCount,self:Text(job.used and "r9_used" or "r9_unused"),self:Text("r9_created")..": "..stamp(job.createdAt),self:Text("r9_updated")..": "..stamp(job.updatedAt)}
 if job.neverExpires then lines[#lines+1]=self:Text("r9_permanent") end
 if job.waitReason~="" then local key="r9_wait_"..job.waitReason;local text=self:Text(key);lines[#lines+1]=self:Text("r9_wait")..": "..(text~=key and text or job.waitReason) end
 if job.error and job.error~="" then lines[#lines+1]=job.error end
 if job.accountMissing or job.characterMissing then lines[#lines+1]=self:Text("r9_missing_target") end
 if not job.historyComplete then lines[#lines+1]=self:Text("r9_partial_history") end
 self:Note(details,1,table.concat(lines,"\n"))
 local actions=self:Section(self:Text("r7_actions"))
 self:Control(actions,1,1,"Status",function() FF:ReadServerStatus(job.jobId) end)
 self:Control(actions,2,1,self:Text("r9_native_history"),function() FF:ReadServerHistory(job.jobId) end)
 for i,kind in ipairs({"cancel","retry","restore"}) do
  local action=kind;local b=self:Control(actions,(i-1)%2+1,math.floor((i-1)/2)+2,self:Text("r9_"..action),function() FF:ManageServer(action) end)
  local flag="can"..action:sub(1,1):upper()..action:sub(2)
  if not c.detailAt or GetTime()-c.detailAt>30 or not job[flag] or c.mutation then b:Disable();b.tooltip=self:Text("r9_refresh_status") end
 end
 if c.history then
  local h=self:Section(self:Text("r9_native_history").." · #"..job.jobId);local history=c.history
  self:Note(h,1,self:Text(history.historyComplete and "r9_complete_history" or "r9_partial_history").."\n"..self:Text("r9_history_from")..": "..stamp(history.historyAvailableFrom))
  for i,event in ipairs(history.events) do self:Note(h,i+1,"#"..event.eventId.." · "..stamp(event.at).." · "..event.event.." · "..event.from.." -> "..event.to.."\n"..event.actor.." / "..event.source.." · "..event.reason) end
  local row=#history.events+2
  local prev=self:Control(h,1,row,self:Text("r7_previous"),function()
   local back={};for i,value in ipairs(c.historyBack or {}) do back[i]=value end;local before=table.remove(back);FF:ReadServerHistory(job.jobId,before~=0 and before or nil,back)
  end);if #(c.historyBack or {})==0 then prev:Disable() end
  local nextHistory=self:Control(h,2,row,self:Text("r7_next"),function()
   local back={};for i,value in ipairs(c.historyBack or {}) do back[i]=value end;back[#back+1]=c.historyBefore or 0;FF:ReadServerHistory(job.jobId,history.nextBefore,back)
  end);if not history.hasMore then nextHistory:Disable() end
 end
end
