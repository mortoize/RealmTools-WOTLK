local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local W=RT.Widgets;local J=RT.JSON
local function stamp(value)
 if value==nil or value==J.null then return RT:Text("unknown") end
 return type(value)=="string" and value:gsub("T"," "):gsub("Z$"," UTC") or tostring(value)
end
function FF:JobLabel(job)
 local token=({[1]="warrior",[2]="paladin",[3]="hunter",[4]="rogue",[5]="priest",[6]="death-knight",[7]="shaman",[8]="mage",[9]="warlock",[11]="druid"})[job.class]
 return "#"..job.jobId.." · "..job.accountName.." / "..(job.characterName~="" and job.characterName or self:ClassLabel(token)).." · "..self:SpecLabel(job.spec:match("%.(.+)$") or job.spec).." · "..RT:Text("ff_"..job.status)
end
function RT:FFJobRow(s,index,columns,callback,header)
 local row=W:FontSize()*2+20;local b=W:Button(s,"",callback,s:GetWidth()-18);b:SetHeight(header and W:RowHeight() or row)
 b.tableRegions=b.tableRegions or {};local widths={.36,.34,.30};local x=7
 for i,text in ipairs(columns) do
  local region=b.tableRegions[i];if not region then region=b:CreateFontString(nil,"OVERLAY");b.tableRegions[i]=region end
  W.Font(region);region:ClearAllPoints();region:SetPoint("TOPLEFT",b,"TOPLEFT",x,-5);region:SetWidth((b:GetWidth()-14)*widths[i]-10);region:SetHeight(b:GetHeight()-8);region:SetJustifyH("LEFT");region:SetJustifyV("TOP");region:SetWordWrap(false);region:SetText(text);region:Show();x=x+(b:GetWidth()-14)*widths[i]
 end
 b.tooltip=table.concat(columns," · ");if header then b:Disable() end
 self:Place(b,s,9,-W:FontSize()-14-(header and 0 or W:RowHeight()+3+(index-1)*(row+3)));return b
end
function RT:RenderFastForwardJobs(d)
 local c=FF:ServerCache();d.serverFilters=d.serverFilters or {state="all",kind="all",class="all"};local filters=d.serverFilters
 if c.error then self:Note(self:Section(self:Text("status")),1,self:Text(c.error)) end
 if not d.serverDetail then
  FF:EnsureServerList();local s=self:Section(self:Text("r10_filters"))
  local function submit() d.serverDetail=false;FF:ReadServerList(filters) end
  local function input(col,row,label,key)
   local f=W:Input(s,label,filters[key] or "",function(value) filters[key]=value:match("^%s*(.-)%s*$") end,(s:GetWidth()-27)/2);f.enter=submit;self:Cell(s,col,row,f)
  end
  local function choice(col,row,label,key,options)
   self:Cell(s,col,row,W:Select(s,label,options,filters[key],function(value) filters[key]=value;submit() end,(s:GetWidth()-27)/2))
  end
  input(1,1,self:Text("r10_character"),"character")
  local states={};for _,state in ipairs({"all","open","reserved","queued","applying","relocating","completed","failed","cancelled","expired"}) do states[#states+1]={state,self:Text(state=="all" and "r9_all" or state=="open" and "r9_open" or "ff_"..state)} end
  choice(2,1,self:Text("status"),"state",states)
  local classes={{"all",self:Text("r9_all")}};for _,class in ipairs(FF.classes) do classes[#classes+1]=class end
  choice(1,2,"Class","class",classes)
  local refresh=self:Control(s,2,2,self:Text(c.listPending and "r10_refreshing" or "r9_refresh"),submit);if c.listPending then refresh:Disable() end
  self:Control(s,1,3,self:Text("r10_more_filters"),function() d.moreFilters=not d.moreFilters;self:Render() end)
  if d.moreFilters then input(1,4,self:Text("ff_account"),"account");choice(2,4,self:Text("r9_origin"),"kind",{{"all",self:Text("r9_all")},{"reservation",self:Text("ff_new")},{"apply",self:Text("ff_existing")},{"unknown",self:Text("unknown")}}) end
  local list=self:Section(self:Text("r10_jobs").." · "..tostring(c.total or 0))
  self:FFJobRow(list,0,{self:Text("r10_character").." / "..self:Text("ff_account"),self:Text("r10_profile"),self:Text("status")},nil,true)
  for i,job in ipairs(c.rows) do
   local id=job.jobId;local who=job.characterName~="" and job.characterName or self:Text("ff_new")
   local b=self:FFJobRow(list,i,{who.."\n"..job.accountName,FF:SpecLabel(job.spec:match("%.(.+)$") or job.spec).."\nLevel "..job.level.." · "..job.gear,self:Text("ff_"..job.status).."\n"..stamp(job.updatedAt)},function() d.serverDetail=true;FF:ReadServerStatus(id);self:Render() end);b.jobId=id;W:Selected(b,id==c.selected)
  end
  local y=-W:FontSize()-14-W:RowHeight()-3-math.max(1,#c.rows)*(W:FontSize()*2+23)
  if #c.rows==0 then self:Place(W:Label(list,self:Text(c.listPending and "r10_refreshing" or "r9_no_jobs"),list:GetWidth()-18,W:RowHeight()),list,9,-W:FontSize()-18-W:RowHeight()) end
  local previous=W:Button(list,self:Text("r7_previous"),function()
   local back={};for i,value in ipairs(c.back) do back[i]=value end;local before=table.remove(back);FF:ReadServerList(c.filters,before~=0 and before or nil,back)
  end,90);self:Place(previous,list,9,y);if #c.back==0 or c.listPending then previous:Disable() end
  local nextPage=W:Button(list,self:Text("r7_next"),function()
   local back={};for i,value in ipairs(c.back) do back[i]=value end;if #back>=32 then table.remove(back,1) end;back[#back+1]=c.before or 0;FF:ReadServerList(c.filters,c.nextBefore,back)
  end,90);self:Place(nextPage,list,105,y);if not c.hasMore or c.listPending then nextPage:Disable() end
  self:Place(W:Label(list,self:Text("r10_job_count")..": "..#c.rows.." / "..tostring(c.total or 0),math.max(100,list:GetWidth()-215),W:RowHeight()),list,205,y)
  local jobs=FF:Journal();local pending={}
  for key,entry in pairs(jobs or {}) do if FF:IsVisible(entry) and entry.state=="uncertain" and not entry.jobId then
   local found=false;for _,row in ipairs(c.rows) do if row.requestId==key then found=true;break end end
   if not found then pending[#pending+1]={key=key,entry=entry} end
  end end
  if #pending>0 then
   table.sort(pending,function(a,b) return a.key>b.key end);local section=self:Section(self:Text("r10_local_pending"))
   local offset=tonumber(d.pendingOffset) or 0;if offset>=#pending then offset=0 end
   for i=1,math.min(8,#pending-offset) do
    local record=pending[offset+i]
    local b=self:ListRow(section,i,FF:SpecLabel(record.entry.expected.spec).." · "..self:Text("r10_reconcile"),function()
     local context=self:FeedbackContext();local op,err=self:Run("ff.status",{key=record.key},function(result)
      if not self:ContextMatches(context) then return end
      local cache=FF:ServerCache()
      if result.state=="handler_complete" and cache.detail and cache.detail.requestId==record.key and FF:UpdateTrackedJob(cache.detail) then d.serverDetail=true;self:RequestRender("fastforward") else self:OperationFeedback(result,"fastforward",true) end
     end);if not op then self:ShowError(err) end
    end);b:SetWidth(section:GetWidth()-120)
    local forget=W:Button(section,self:Text("ff_forget"),function() local ok,err=FF:Forget(record.key);if ok then self:Render() else self:ShowError(err) end end,100);self:Place(forget,section,section:GetWidth()-109,-W:FontSize()-14-(i-1)*(W:RowHeight()+2))
   end
   self:Pager(section,offset,#pending,8,function(value) d.pendingOffset=value;self:Render() end)
  end
  return
 end
 self:Strip({{"back",self:Text("r7_previous").." · "..self:Text("r10_jobs")}},nil,function() d.serverDetail=false;self:Render() end)
 local job=c.detail;if not job or job.jobId~=c.selected then self:Note(self:Section(self:Text("status")),1,self:Text("r10_refreshing"));return end
 local section=self:Section(FF:JobLabel(job));local lines={"Level "..job.level.." · "..job.gear.." · "..FF:RoleLabel(job.role),self:Text("r9_updated")..": "..stamp(job.updatedAt)}
 if job.status=="expired" then lines[#lines+1]=self:Text("r10_old_expired") elseif job.origin=="reservation" and job.status=="reserved" and job.neverExpires then lines[#lines+1]=self:Text("r9_permanent") end
 if job.waitReason~="" then local key="r9_wait_"..job.waitReason;local text=self:Text(key);lines[#lines+1]=self:Text("r9_wait")..": "..(text~=key and text or job.waitReason) end
 if job.error and job.error~="" then lines[#lines+1]=job.error end;if job.accountMissing or job.characterMissing then lines[#lines+1]=self:Text("r9_missing_target") end
 self:Note(section,1,table.concat(lines,"\n"));local actions=self:Section(self:Text("r7_actions"))
 self:Control(actions,1,1,self:Text("r9_refresh"),function() FF:ReadServerStatus(job.jobId) end);self:Control(actions,2,1,self:Text("r9_native_history"),function() FF:ReadServerHistory(job.jobId) end)
 for i,kind in ipairs({"cancel","retry","restore"}) do
  local action=kind;local b=self:Control(actions,(i-1)%2+1,math.floor((i-1)/2)+2,self:Text("r9_"..action),function() FF:ManageServer(action) end);local flag="can"..action:sub(1,1):upper()..action:sub(2)
  if not job[flag] or c.actionIntent or c.mutation then b:Disable();b.tooltip=self:Text("r10_not_applicable").." "..self:Text("ff_"..job.status) end
 end
 local ledger=FF:Journal();local tracked=ledger and ledger[job.requestId]
 if tracked and FF:IsVisible(tracked) then self:Control(actions,2,3,self:Text("ff_forget"),function() local ok,err=FF:Forget(job.requestId);if ok then self:Render() else self:ShowError(err) end end) end
 local technical=self:Section(self:Text("r7_details"));self:Control(technical,1,1,self:Text("r7_details"),function() self:ShowDetails("Job ID: "..job.jobId.."\nRequest ID: "..job.requestId.."\n"..self:Text("r9_revision")..": "..job.revision.."\n"..self:Text("r9_attempts")..": "..job.attemptCount.."\n"..self:Text(job.used and "r9_used" or "r9_unused")) end)
 if c.history then
  local history=c.history;local h=self:Section(self:Text("r9_native_history"));self:Note(h,1,self:Text(history.historyComplete and "r9_complete_history" or "r9_partial_history").."\n"..self:Text("r9_history_from")..": "..stamp(history.historyAvailableFrom))
  for i,event in ipairs(history.events) do self:Note(h,i+1,stamp(event.at).." · "..event.event.." · "..event.from.." -> "..event.to.."\n"..event.actor.." / "..event.source.." · "..event.reason) end
  local row=#history.events+2
  local prev=self:Control(h,1,row,self:Text("r7_previous"),function() local back={};for i,value in ipairs(c.historyBack or {}) do back[i]=value end;local before=table.remove(back);FF:ReadServerHistory(job.jobId,before~=0 and before or nil,back) end);if #(c.historyBack or {})==0 then prev:Disable() end
  local nextHistory=self:Control(h,2,row,self:Text("r7_next"),function() local back={};for i,value in ipairs(c.historyBack or {}) do back[i]=value end;if #back>=32 then table.remove(back,1) end;back[#back+1]=c.historyBefore or 0;FF:ReadServerHistory(job.jobId,history.nextBefore,back) end);if not history.hasMore then nextHistory:Disable() end
 end
end
