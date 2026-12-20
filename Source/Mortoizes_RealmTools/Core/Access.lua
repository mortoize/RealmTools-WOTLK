-- Server observations, never a saved role or the GM-mode checkbox.
local _,ns=...
local RT=ns.RT
local A={ttl=30,commands={},branches={},pending={},queue={},generation=0};RT.Access=A
local owner={playerbots="playerbots",ff="fastforward",dm="dungeonmaster",treasure="treasure"}
local direct={
 ["gm.lookup_item"]="lookup item",["gm.lookup_skill"]="lookup skill",["gm.item"]="additem",
 ["gm.level"]="character level",["gm.level_delta"]="levelup",["gm.talentpoints"]="modify talentpoints",
 ["gm.reset_talents"]="reset talents",["gm.setskill"]="setskill",["gm.recipes"]="learn all recipes",
 ["gm.crafts"]="learn all crafts",["gm.profession_rank"]="learn",["gm.maxskill"]="maxskill",
 ["gm.money"]="modify money",["gm.revive"]="revive",["gm.appear"]="appear",["gm.summon"]="summon",["gm.pinfo"]="pinfo",
 ["bots.list"]="playerbots bot",["bots.add"]="playerbots bot",["bots.remove"]="playerbots bot",["bots.addclass"]="playerbots bot",
 ["ff.profiles"]="ff profiles",["ff.catalog"]="ff specs",["ff.specs"]="ff specs",
 ["ff.preview"]="ff preview",["ff.apply"]="ff apply",["ff.reserve"]="ff reserve",
 ["ff.status"]="ff status",["ff.cancel"]="ff cancel",["ff.list"]="ff list",["ff.history"]="ff history",
 ["ff.retry"]="ff retry",["ff.restore"]="ff restore",["treasure.discover"]="treasure list",
 ["ff.server_status"]="ff status",["ff.server_history"]="ff history",["ff.server_cancel"]="ff cancel",
 ["ff.server_retry"]="ff retry",["ff.server_restore"]="ff restore",["gm.self_target_guid"]="guid"
}
local function key(s) return type(s)=="string" and s:lower():match("^%s*(.-)%s*$") end
local function fresh(row) return row and row.identity==RT:Identity() and GetTime()>=row.at and GetTime()-row.at<=A.ttl end
function A:Changed()
 self.generation=self.generation+1
 if self.renewing then RT:Changed();return end
 if RT.RefreshAccessUI then RT:RefreshAccessUI() else RT:Changed() end
end
function A:Reset()
 self.discoveryEpoch=(self.discoveryEpoch or 0)+1
 self.recovery=nil;self.readyRecovery=nil;self.recoveryStopped=nil;self.recoveryBlocked=nil;self.observations={};self.lastViewRefreshAt=nil;self.readyAttemptSession=nil;self.lastProbeAt=nil
 self.identity=RT:Identity();self.commands={};self.branches={};self.pending={};self.queue={}
 self.rank=nil;self.rankAt=nil;self.accountId=nil;self.realmId=nil;self.started=nil;self.busy=nil;self.renewing=nil
 self.coverageDue=nil;self.groupReadPending=nil;self.groupEpoch=0
 self:Changed()
end
function A:BuildRegistry()
 self.tree={};self.defaults={}
 for _,row in ipairs(RT.NativeIndex or {}) do
  local parent=""
  for token in key(row.command):gmatch("%S+") do
   self.tree[parent]=self.tree[parent] or {};self.tree[parent][token]=true
   parent=parent=="" and token or parent.." "..token
  end
  if row.syntax then self.defaults[parent]=row.syntax:match("^[^\n]+") end
 end
 for _,path in ipairs({"gm on","gm off","playerbots admin","playerbots access","dm access"}) do
  local parent="";for token in path:gmatch("%S+") do self.tree[parent]=self.tree[parent] or {};self.tree[parent][token]=true;parent=parent=="" and token or parent.." "..token end
 end
end
function A:Command(path)
 local row=self.commands[key(path)]
 return fresh(row) and row.allowed==true or false
end
function A:Module(id)
 if not id or id=="gm" then return true end
 local m=RT.modules[id]
 return m and RT.db.modules[id]~=false and m.presence=="present" or false
end
function A:Use(id)
 local m=RT.modules[id];local a=m and m.access
 return self:Module(id) and fresh(a) and a.moduleState=="enabled" and a.ownAccess==true
  and (id~="playerbots" or a.runtimeReady==true) or false
end
function A:SettingsModule(id)
 local m=RT.modules[id];if not m or m.presence~="present" then return false end
 if id=="playerbots" or id=="dungeonmaster" then local a=m.access;return fresh(a) and (a.ownAccess or a.gmBypass or id=="dungeonmaster" and a.groupCoverage) or false end
 if id=="fastforward" then return self:Command("ff apply") or self:Command("ff list") or self:Command("ff reserve") and self:Rank(3) end
 return id=="instancetools" or self:Command("treasure list")
end
function A:Rank(minimum)
 return self.rank and self.rankAt and GetTime()-self.rankAt<=self.ttl and self.rank>=minimum or false
end
function A:OwnAccess(data,id)
 local J=RT.JSON;local expected=id=="playerbots" and "Playerbots.Use" or "DM.Use"
 if not J.IsObject(data) or data.module~=expected or type(data.accountId)~="string" or not data.accountId:match("^%d+$")
  or type(data.ownAccess)~="boolean" or type(data.gmBypass)~="boolean"
  or not ({enabled=true,disabled=true,not_ready=true})[data.moduleState]
  or data.accountName~=nil or data.localGrant~=nil or data.localDeny~=nil then return false end
 if id=="playerbots" and type(data.runtimeReady)~="boolean" or id=="dungeonmaster" and type(data.groupCoverage)~="boolean" then return false end
 return not self.accountId or self.accountId==data.accountId
end
function A:ApplyOwn(id,data,envelope)
 if not self:OwnAccess(data,id) or self.realmId and self.realmId~=envelope.realmId then return false end
 self.accountId=data.accountId;self.realmId=envelope.realmId
 local m=RT.modules[id];local row={}
 for _,k in ipairs({"ownAccess","gmBypass","moduleState","runtimeReady","groupCoverage","accountId"}) do row[k]=data[k] end
 row.at=GetTime();row.identity=RT:Identity();m.access=row;m.presence="present";m.observedAt=GetTime()
 m.authority=data.ownAccess and "allowed" or "denied"
 self:OwnObservation(id)
 self:Changed();return true
end
function A:Path(id,args,command)
 if id:match("^admin%.") then return "playerbots admin" end
 if id:match("^module_access%.") then
  local module=args and args.module
  if not module and command then module=command:match("^playerbots ") and "playerbots" or command:match("^dm ") and "dungeonmaster" end
  return module=="playerbots" and "playerbots access" or module=="dungeonmaster" and "dm access" or nil
 end
 if id=="gm.profession_setup" then return command and command:match("^setskill ") and "setskill" or "learn" end
 if id=="gm.mode" then return args and args.enabled and "gm on" or "gm off" end
 if id=="gm.native.read" or id=="gm.native.write" or id=="gm.native.help" then
  local row=RT.Native and RT.Native.byId[args and args.route];return row and key(row.command)
 end
 if id:match("^dm%.") then return "dm "..id:sub(4) end
 return direct[id]
end
function A:Native(row)
 if not row then return false end
 local path=key(row.command);local allowed=self:AllowedPath(path,"gm.native")
 return allowed and (not path:match("^playerbots bot") or self:Use("playerbots")) or false
end
function A:Allowed(id,args,command)
 local path=self:Path(id,args,command)
 return self:AllowedPath(path,id)
end
function A:AllowedPath(path,id)
 if not path then return false,"r12_unverified" end
 if id=="gm.profession_setup" and (not self:Command("learn") or not self:Command("setskill")) then return false,"r12_no_permission" end
 local m=owner[path:match("^(%S+)")]
 if m and RT.db.modules[m]==false then return false,"disabled" end
 local probe=id=="ff.profiles" or id=="ff.catalog" or id=="treasure.discover"
 if not probe and not self:Module(m) then return false,"module_note" end
 if not self:Command(path) then return false,"r12_no_permission" end
 if id and (id:match("^admin%.") or id:match("^module_access%.")) then
  local a=m and RT.modules[m].access
  if not fresh(a) or not a.gmBypass then return false,"r12_no_permission" end
 end
 if path=="playerbots bot" and not self:Use("playerbots") then return false,"r12_no_permission" end
 if path=="ff reserve" or path=="ff restore" then if not self:Rank(3) then return false,"r12_no_permission" end end
 if path=="dm in" or path=="dm start" or path=="dm rogue" then
  local a=RT.modules.dungeonmaster.access
  if not (fresh(a) and a.moduleState=="enabled" and (a.ownAccess or a.groupCoverage)) then return false,"r12_no_permission" end
 end
 return true
end
function A:Feature(id)
 if id=="pb.control" or id=="pb.team" then return self:Use("playerbots") and self:Command("playerbots bot") end
 if id=="pb.admin" then
  local a=RT.modules.playerbots.access
  return self:Module("playerbots") and fresh(a) and a.gmBypass and self:Command("playerbots admin") or false
 end
 if id=="access.manage" then
  for _,v in ipairs({{"playerbots","playerbots access"},{"dungeonmaster","dm access"}}) do
   local a=RT.modules[v[1]].access
   if self:Module(v[1]) and fresh(a) and a.gmBypass and self:Command(v[2]) then return true end
  end
  return false
 end
 if id=="dm.player" then
  local m=RT.modules.dungeonmaster;local a=m.access;local hint=RT.db.dmActivity
  return self:Module("dungeonmaster") and fresh(a) and (a.moduleState=="enabled" and (a.ownAccess or a.groupCoverage)
   or hint and hint.owner==RT:Identity() and hint.active or RT.Gossip.snapshot and RT.Gossip.snapshot.module=="dungeonmaster") or false
 end
 if id=="gm.mode" then return self:Command("gm on") or self:Command("gm off") end
 if id=="pb.ff" then return self:Feature("pb.team") and self:Allowed("ff.apply") end
 return self:Allowed(id)
end

function A:Read(command,action,callback,descriptor)
 local allowed=command=="commands" or command=="account" or command=="playerbots access status --format json" or command=="dm access status --format json"
 local parent=command:match("^help (.+)$")
 if parent and self.tree and self.tree[key(parent)] then allowed=true end
 if not allowed then return nil,"unreviewed" end
 local identity=RT:Identity()
 local epoch=self.discoveryEpoch or 0
 local op={command=command,action=action,feature=action,background=true,internalRead=true,sensitive=descriptor and descriptor.sensitive,
  suppressSensitivePopup=true,deferred=descriptor and descriptor.deferred,realmId=self.realmId,
  callback=function(result) if identity==RT:Identity() and epoch==(self.discoveryEpoch or 0) then callback(result) end end}
 return RT.Broker:Submit(op)
end
function A:ParseHelp(parent,op)
 if op.state~="handler_complete" then self:Observe("commands",op.state=="timeout" and "timeout" or "connection_error");return false end
 local function invalid() self:Observe("commands","unsupported");return false end
 local values={};local count=0;local entryStyle
 for _,line in ipairs(op.lines) do
  local body=line:match("^|%- (.+)$")
  if body then
   local branch=body:sub(-4)==" ...";if branch then body=body:sub(1,-5) end
   body=body:lower()
   local token,style
   local prefix=parent.." "
   -- Native ResolveNames expands every child to its full command path.
   if parent~="" and body:sub(1,#prefix)==prefix then token=body:sub(#prefix+1);style="full"
   elseif body:match("^[%w_-]+$") then token=body;style="short" end
   if not token or not token:match("^[%w_-]+$") then return invalid() end
   -- Retain older leaf-only replies, but never mix grammars in one response.
   if entryStyle and entryStyle~=style then return invalid() end;entryStyle=style
   if self.tree[parent] and self.tree[parent][token] then
    if values[token]~=nil then return invalid() end
    values[token]=not branch;count=count+1
   end
  end
 end
 if count==0 then return invalid() end
 local at=GetTime();self.branches[parent]={at=at,identity=RT:Identity(),values=values}
 for token in pairs(self.tree[parent] or {}) do
  local path=parent=="" and token or parent.." "..token
  self.commands[path]={allowed=values[token]==true,at=at,identity=RT:Identity()}
 end
 -- Default handlers are not authorised by the existence of visible children.
 if parent~="" and self.defaults[parent] then
  for _,line in ipairs(op.lines) do if line==self.defaults[parent] then self.commands[parent]={allowed=true,at=at,identity=RT:Identity()};break end end
 end
 self:Observe("commands","available");self:Changed();return true
end
function A:ReadAvailableModules()
 if self.renewing then return end
 local pb=RT.modules.playerbots
 if self:Feature("pb.control") and not pb.rosterReadPending and (not pb.rosterAt or GetTime()-pb.rosterAt>self.ttl) then
  pb.rosterReadPending=true
  local op=pb:ReadRoster(function() pb.rosterReadPending=nil end)
  if not op then pb.rosterReadPending=nil end
 end
 for _,v in ipairs({{"fastforward","ff profiles"},{"treasure","treasure list"}}) do
  local moduleID=v[1];local m=RT.modules[moduleID]
  if RT.db.modules[v[1]]~=false and self:Command(v[2]) and not m.probePending and (not m.observedAt or GetTime()-m.observedAt>self.ttl) then
   m.probePending=true
   local op=m:Probe(function(present)
    m.probePending=nil
    if present and moduleID=="fastforward" and m.accessResumeIdentity~=RT:Identity() then m.accessResumeIdentity=RT:Identity();m:ResumeTracking() end
   end)
   if not op then m.probePending=nil end
  end
 end
end
function A:QueueBranch(parent)
 parent=key(parent or "")
 if self.pending[parent] or fresh(self.branches[parent]) or #self.queue>=64 then return end
 self.pending[parent]=true;self.queue[#self.queue+1]=parent;self:Pump()
end
function A:Pump()
 if self.busy or #self.queue==0 then return end
 local parent=table.remove(self.queue,1);self.busy=true
 local op,err=self:Read(parent=="" and "commands" or "help "..parent,"access.commands",function(result)
  self.busy=nil;self.pending[parent]=nil
  local good=self:ParseHelp(parent,result)
  if good and parent=="" then
   for _,root in ipairs({"gm","playerbots","ff","dm","treasure","modify","lookup","character","learn","reset"}) do
    if self.branches[""].values[root]~=nil then self:QueueBranch(root) end
   end
  elseif good then
   -- Only the small dedicated workflows are expanded automatically.
   for _,path in ipairs({"lookup item","lookup skill","learn all","learn all recipes","learn all crafts","character level","reset talents"}) do
    if path:match("^(.*) %S+$")==parent then
     local token=path:match("(%S+)$");if self.tree[path] and self.branches[parent].values[token]==false then self:QueueBranch(path) end
    end
   end
  end
  self:ReadAvailableModules()
  if self.ExploreCatalog then self:ExploreCatalog() end
  self:Pump()
 end)
 if not op then self.busy=nil;self.pending[parent]=nil;self.lastError=err end
end
function A:Ensure(path)
 local parent=""
 for token in key(path):gmatch("%S+") do
  if not fresh(self.branches[parent]) then self:QueueBranch(parent);return end
  if self.branches[parent].values[token]~=false then return end
  parent=parent=="" and token or parent.." "..token
 end
end
function A:ExploreCatalog()
 if not RT.window or not RT.window:IsShown() or RT.page~="catalog" or not self:Staff() then return end
 local epoch=RT.runtime.viewEpoch
 if not self.catalogue or self.catalogue.epoch~=epoch then self.catalogue={epoch=epoch,seen={}} end
 local scan=self.catalogue
 -- Only the open catalogue expands visible branches; never an idle poll.
 for parent,branch in pairs(self.branches) do
  if fresh(branch) then for token,leaf in pairs(branch.values) do
   local path=parent=="" and token or parent.." "..token
   local module=owner[path:match("^(%S+)")]
   if leaf==false and self.tree[path] and not scan.seen[path] and (not module or self:Module(module)) and #self.queue<16 then
    scan.seen[path]=true;self:QueueBranch(path)
   end
  end end
 end
end
function A:ProbeOwn(id,callback)
 local root=id=="playerbots" and "playerbots" or "dm"
 local groupEpoch=self.groupEpoch or 0
 return self:Read(root.." access status --format json","access."..id,function(op)
  local applied=false
  if op.state=="handler_complete" and op.data and (id~="dungeonmaster" or groupEpoch==(self.groupEpoch or 0)) then applied=self:ApplyOwn(id,op.data,op.envelope);self:ReadAvailableModules()
  else local m=RT.modules[id];if m.access then m.access.at=-math.huge end;self:Observe(id,op.state=="timeout" and "timeout" or (op.state=="handler_complete" or op.state=="invalid_response") and "unsupported" or "connection_error");self:Changed() end
  if callback then callback(applied) end
 end,{deferred={match=function(data) return A:OwnAccess(data,id) end}})
end
function A:GroupChanged()
 self.groupEpoch=(self.groupEpoch or 0)+1
 local m=RT.modules.dungeonmaster
 if m.access then m.access.groupCoverage=nil end
 if RT.window and RT.window:IsShown() and RT.uiModule=="dm" then
  self.coverageDue=GetTime()+.5;RT.Broker:Wake()
 end
 self:Changed()
end
function A:Tick()
 self:RecoveryTick()
 if not self.coverageDue or GetTime()<self.coverageDue or self.groupReadPending then return end
 self.coverageDue=nil;self.groupReadPending=true
 local epoch=self.groupEpoch
 local op=self:ProbeOwn("dungeonmaster",function()
  self.groupReadPending=nil
  if epoch~=self.groupEpoch then self.coverageDue=GetTime()+.5 end
  RT.Broker:Wake()
 end)
 if not op then self.groupReadPending=nil end
end
function A:WasAllowed(id,args,command)
 local path=self:Path(id,args,command);local row=path and self.commands[path]
 if not row or not row.allowed or row.identity~=RT:Identity() then return false end
 local m=owner[path:match("^(%S+)")]
 if fresh(row) then
  if m=="playerbots" or m=="dungeonmaster" then if fresh(RT.modules[m].access) then return false end
  elseif path=="ff reserve" or path=="ff restore" then if self.rankAt and GetTime()-self.rankAt<=self.ttl then return false end
  else return false end
 end
 return not m or self:Module(m)
end
function A:Renew(path,id,callback)
 if self.renewing then return nil,"busy" end
 if not path or not self.tree then return nil,"r12_unverified" end
 local ticket={identity=RT:Identity(),path=path};self.renewing=ticket
 local parent=path:match("^(.*) %S+$") or "";local steps={}
 local function help(branch)
  steps[#steps+1]=function(done)
   local op=self:Read(branch=="" and "commands" or "help "..branch,"access.commands",function(result) self:ParseHelp(branch,result);done() end)
   if not op then done() end
  end
 end
 help(parent)
 if self.tree[path] and self.defaults[path] then help(path) end
 local module=owner[path:match("^(%S+)")]
 if module=="playerbots" or module=="dungeonmaster" then
  steps[#steps+1]=function(done) local op=self:ProbeOwn(module,function() done() end);if not op then done() end end
 end
 if path=="ff reserve" or path=="ff restore" then
  steps[#steps+1]=function(done)
   local op=self:Read("account","access.rank",function(result)
    if result.state=="handler_complete" then for _,line in ipairs(result.lines) do
     local n=line:match("^Your account level is: ([0-4])$") or line:match("^Euer Accountlevel ist: ([0-4])$")
     if n then self.rank=tonumber(n);self.rankAt=GetTime();break end
    end end;done()
   end,{sensitive=true});if not op then done() end
  end
 end
 local index=0
 local function nextStep()
  if self.renewing~=ticket or ticket.identity~=RT:Identity() then return end
  index=index+1
  if steps[index] then steps[index](nextStep)
  else self.renewing=nil;callback(self:AllowedPath(path,id)==true);self:Changed() end
 end
 nextStep();return ticket
end
function A:Probe()
 if not self.tree then self:BuildRegistry() end
 if self.identity~=RT:Identity() then self:Reset() end
 self.lastProbeAt=GetTime()
 self:QueueBranch("")
 self:ProbeOwn("playerbots");self:ProbeOwn("dungeonmaster")
 self:Read("account","access.rank",function(op)
  if op.state=="handler_complete" then
   for _,line in ipairs(op.lines) do
    local n=line:match("^Your account level is: ([0-4])$") or line:match("^Euer Accountlevel ist: ([0-4])$")
    if n then self.rank=tonumber(n);self.rankAt=GetTime();break end
   end
  end
  self:Changed()
 end,{sensitive=true})
end
