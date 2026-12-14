-- Small in-game administration surface; global automation remains the SOAP owner's job.
local _,ns=...
local RT=ns.RT;local P=RT.AdminProtocol;local J=RT.JSON
local M={pages={},page=0,filters={},watches={},serial=0};RT.Admin=M
local roots={playerbots="playerbots",dungeonmaster="dm"}
local function deferred(match,complete,before) return {deferred={match=match},complete=complete,beforeSend=before} end
local function changed() RT:RequestRender();RT:Changed() end
function M:LoadStorage()
 local db=RT.accountDB
 self.storageError=RT.readOnly or RT.modules.fastforward.storageReadOnly or RT.modules.fastforward.storageError or type(db)~="table" or db.schema~=1
 if self.storageError then return end
 if db.adminOperations~=nil and type(db.adminOperations)~="table" or db.adminSerial~=nil and not RT.Validate.Integer(db.adminSerial,0,9007199254740000) then self.storageError=true;return end
 local count=0
 for k,r in pairs(db.adminOperations or {}) do
  count=count+1
  if count>16 or not P.Token(k) or type(r)~="table" or r.abi~=1 or r.requestId~=k or not P.ID(r.actor) or not P.ID(r.realm)
   or not P.ID(r.targetAccount) or not P.Text(r.owner,255) or type(r.host)~="string" or #r.host>255 or not P.Text(r.realmName,255) or not RT.Validate.Integer(r.at,0,9007199254740000)
   or not ({bot=true,access=true})[r.family] or not ({uncertain=true,rejected=true,queued=true,pending=true,running=true,completed=true,failed=true,cancelled=true,interrupted=true})[r.state]
   or r.operationId~=nil and not P.Token(r.operationId) then self.storageError=true;return end
  if r.family=="bot" then
   if not ({login=true,logout=true,summon=true,revive=true})[r.action] then self.storageError=true;return end
   for _,f in ipairs({"guid","revision","sessionEpoch","aiEpoch"}) do if not P.ID(r[f]) then self.storageError=true;return end end
   if not P.Text(r.incarnation) or r.optionKey~=nil and (not ({master=true,to=true})[r.optionKey] or not P.Text(r.optionValue)) then self.storageError=true;return end
  elseif not roots[r.module] or not ({grant=true,revoke=true})[r.action] or type(r.payload)~="string" or #r.payload>128 then self.storageError=true;return end
 end
 db.adminOperations=db.adminOperations or {};db.adminSerial=db.adminSerial or 0;self.serial=db.adminSerial
end
function M:Visible(r)
 return r.owner==RT:Identity() and r.actor==RT.Access.accountId and r.realm==RT.Access.realmId
  and r.realmName==GetRealmName() and r.host==RT.modules.fastforward:Host()
end
function M:Reserve(r)
 if self.storageError or RT.readOnly then return false,"readonly" end
 local db=RT.accountDB;local rows=db.adminOperations;local count=0;local oldest
 for k,v in pairs(rows) do count=count+1;if P.terminal[v.state] and (not oldest or (v.at or 0)<(rows[oldest].at or 0)) then oldest=k end end
 if count>=16 then if oldest then rows[oldest]=nil else return false,"queue_full" end end
 db.adminSerial=math.max(db.adminSerial,self.serial);r.abi=1;r.state="uncertain";r.at=time()
 rows[r.requestId]=r;self.last=r;return true
end
function M:NewRecord(family,action)
 if self.storageError or not RT.Access.accountId or not RT.Access.realmId then return nil,"readonly" end
 self.serial=self.serial+1;if self.serial>9007199254740000 then return nil,"counter_exhausted" end
 return {family=family,action=action,requestId="rt:"..RT.Access.accountId..":"..time()..":"..self.serial,
  owner=RT:Identity(),host=RT.modules.fastforward:Host(),realmName=GetRealmName(),realm=RT.Access.realmId,actor=RT.Access.accountId}
end
function M:SafeBot(b,action)
 if not b or self.detailIdentity~=RT:Identity() or GetTime()-(self.detailAt or -1000)>30 or InCombatLockdown()
  or not b.identityReady or not P.Text(b.incarnation) or b.humanClient or b.state=="human_online" or b.state=="unknown_session" or b.state=="loading" or b.state=="logging_out" then return false end
 for _,r in pairs(RT.accountDB.adminOperations or {}) do if r.family=="bot" and r.guid==b.guid and self:Visible(r) and not P.terminal[r.state] then return false end end
 if action=="login" then return b.state=="offline" and not b.held end
 if b.state~="online" then return false end
 if action=="logout" then return true end
 return b.instance=="0" and ({summon=true,revive=true})[action] or false
end
function M:HandleMutation(r,op,epoch)
 if op.data and P.Runtime(op.data,r) then r.operationId=op.data.operationId;r.state=P.terminal[op.data.status] and "uncertain" or op.data.status
 elseif r.family=="access" and op.data then r.operationId=op.data.operationId;r.state="uncertain"
 elseif op.businessCorrelated and op.businessError then r.state="rejected"
 else r.state="uncertain" end
 r.at=time();self.last=r
 if r.operationId and epoch==self.epoch then self:Watch(r) end
 changed()
end
RT:RegisterAction("admin.list",{module="playerbots",build=function(a)
 local command="playerbots admin list --page-size 20 --format json"
 local filter=M:FilterKey(a)
 if not filter then return nil,"native_invalid_arguments" end
 local cursor=a.cursor;local snapshot=M.snapshot;local requested={};for k,v in pairs(a) do if k~="cursor" then requested[k]=v end end
 if a.cursor then
  if not P.Token(a.cursor) or not M.cursor or a.cursor~=M.cursor or filter~=M.filterKey or GetTime()>(M.cursorExpires or 0) then return nil,"r11_cursor_expired" end
  command=command.." --cursor "..a.cursor
 else
  for _,k in ipairs({"type","state","class","faction","name","account","master","level-min","level-max","map","zone","held","sort"}) do
   if a[k] and a[k]~="" then command=command.." --"..k.." "..a[k] end
  end
 end
 local function guard()
  return not cursor or M.listIdentity==RT:Identity() and M.cursor==cursor and M.snapshot==snapshot and M.filterKey==filter and GetTime()<=(M.cursorExpires or 0),"r11_cursor_expired"
 end
 return command,nil,guard,deferred(P.List,function(op)
  if op.data and RT:Identity()==op.identity then
   if cursor and snapshot~=op.data.snapshotId then M.error="r11_cursor_expired";changed();return end
   if not cursor then M.pages={};M.page=0;M.snapshot=op.data.snapshotId;M.filterKey=filter;M.filters=requested end
   M.page=M.page+1;M.viewPage=nil;M.pages[M.page]=op.data;M.pages[M.page-3]=nil
   M.cursor=op.data.nextCursor~=J.null and op.data.nextCursor or nil;M.cursorExpires=GetTime()+59;M.listIdentity=RT:Identity();M.error=nil
  else M.error=op.businessMessage or op.businessError or op.state end
  changed()
 end)
end})
function M:FilterKey(a)
 local known={cursor=true};local out={}
 for _,k in ipairs({"type","state","class","faction","name","account","master","level-min","level-max","map","zone","held","sort"}) do
  known[k]=true;local v=a[k]
  if v~=nil and v~="" then if not P.Text(v,48) or not v:match("^[%w_:.%-]+$") then return end;out[#out+1]=k.."="..v end
 end
 -- RT:Perform adds the shared target input to args; it is not an admin selector.
 for k in pairs(a) do if not known[k] and k~="targetScope" then return end end
 return table.concat(out,";")
end
RT:RegisterAction("admin.show",{module="playerbots",build=function(a)
 if not P.ID(a.guid) or a.guid=="0" then return nil,"native_invalid_arguments" end
 local command="playerbots admin show guid:"..a.guid.." --detail "..(a.ai and "ai" or "basic").." --format json"
 return command,nil,nil,deferred(function(d) return P.Bot(d) and d.guid==a.guid end,function(op)
  if op.data then M.detail=op.data;M.detailAt=GetTime();M.detailIdentity=RT:Identity();M.error=nil else M.detailAt=nil;M.error=op.businessMessage or op.state end;changed()
 end)
end})
for _,value in ipairs({"login","logout","summon","revive"}) do
 local action=value
 RT:RegisterAction("admin."..action,{module="playerbots",mutates=true,build=function(a)
  local b=M.detail
  if not b or a.guid~=b.guid or not M:SafeBot(b,action) then return nil,"r11_bot_stale" end
  local r,e=M:NewRecord("bot",action);if not r then return nil,e end
  local epoch=M.epoch
  for k,v in pairs({guid=b.guid,targetAccount=b.accountId,incarnation=b.incarnation,revision=b.revision,sessionEpoch=b.sessionEpoch,aiEpoch=b.aiEpoch}) do r[k]=v end
  local own=RT.Validate.PlayerGUIDLow(UnitGUID("player"));if not own then return nil,"invalid_guid" end
  local command="playerbots admin "..action.." guid:"..b.guid
  if action=="summon" or action=="login" and (b.kind~="random" or a.master==true) then
   r.optionKey=action=="summon" and "to" or "master";r.optionValue="guid:"..own;command=command.." --"..r.optionKey.." "..r.optionValue
  end
  command=command.." --request-id "..r.requestId.." --format json"
  local function guard()
   return M.detail==b and M:SafeBot(b,action) and b.revision==r.revision and b.sessionEpoch==r.sessionEpoch and b.incarnation==r.incarnation,"r11_bot_stale"
  end
  return command,nil,guard,deferred(function(d) return P.Runtime(d,r) end,function(op) M:HandleMutation(r,op,epoch) end,function() return M:Reserve(r) end)
 end})
end
RT:RegisterAction("module_access.status",{build=function(a)
 local root=roots[a.module];local selector=P.Account(a.account);if not root or not selector then return nil,"native_invalid_arguments" end
 return root.." access status "..selector.." --format json",nil,nil,deferred(function(d) return P.Status(d,a.module,selector) end,function(op)
  if op.data then M.account={data=op.data,module=a.module,selector=selector,identity=RT:Identity(),at=GetTime()};M.error=nil else M.account=nil;M.error=op.businessMessage or op.state end;changed()
 end)
end})
for _,value in ipairs({"grant","revoke"}) do
 local action=value
 RT:RegisterAction("module_access."..action,{mutates=true,build=function(a)
  local s=M.account;local selector=P.Account(a.account)
  if not s or s.identity~=RT:Identity() or s.module~=a.module or s.selector~=selector or GetTime()-s.at>30 or action=="revoke" and not s.data.localGrant then return nil,"r11_access_stale" end
  local r,e=M:NewRecord("access",action);if not r then return nil,e end
  local epoch=M.epoch
  r.module=a.module;r.targetAccount=s.data.accountId;r.payload=(a.module=="playerbots" and "100002" or "100001")..":"..action..":ID:"..r.targetAccount
  return roots[a.module].." access "..action.." id:"..r.targetAccount.." --request-id "..r.requestId.." --format json",nil,
   function() return M.account==s and s.identity==RT:Identity() and GetTime()-s.at<=30,"r11_access_stale" end,
   deferred(function(d) return J.IsObject(d) and P.Token(d.operationId) and d.status=="queued" end,function(op) M.account=nil;M:HandleMutation(r,op,epoch) end,function() return M:Reserve(r) end)
 end})
end
RT:RegisterAction("admin.operation",{module="playerbots",build=function(a) return M:BuildOperation(a,"bot") end})
RT:RegisterAction("module_access.operation",{build=function(a) return M:BuildOperation(a,"access") end})
function M:BuildOperation(a,family)
 local r=RT.accountDB.adminOperations and RT.accountDB.adminOperations[a.requestId]
 if not r or r.family~=family or not self:Visible(r) or not r.operationId then return nil,"r11_uncertain" end
 local command=(family=="bot" and "playerbots admin" or roots[r.module].." access").." operation "..r.operationId.." --format json"
 return command,nil,nil,deferred(function(d) return P.Operation(d,r) end,function(op)
  if op.data then
   local d=op.data;r.state=d.status;r.at=time();r.reason=nil
   if J.IsObject(d.result) then
    if P.Runtime(d.result,r) then r.reason=d.result.reason
    elseif d.result.ok==false and J.IsObject(d.result.error) then r.reason=d.result.error.code end
   end
   if family=="bot" and r.action=="logout" and r.state=="completed" then
    if not J.IsObject(d.saveReceipts) or d.saveReceipts.character~=true or d.saveReceipts.ai~=true then r.state="uncertain";r.reason="SAVE_RECEIPTS_UNVERIFIED" end
   end
  end
  if P.terminal[r.state] then self.watches[r.requestId]=nil end
  self.last=r;changed()
 end)
end
local times={2,5,10,20,40,80,125}
function M:Watch(r)
 if P.terminal[r.state] or not RT.window or not RT.window:IsShown() then return end
 self.watches[r.requestId]={record=r,start=GetTime(),index=1};RT.Broker:Wake()
end
function M:Stop() self.epoch=(self.epoch or 0)+1;self.watches={};RT.Broker:Wake() end
function M:Resume()
 local count=0
 for _,r in pairs(RT.accountDB.adminOperations or {}) do
  local id=r.family=="bot" and "admin.operation" or "module_access.operation"
  if count<4 and r.operationId and not P.terminal[r.state] and self:Visible(r) and RT.Access:Allowed(id,{module=r.module}) then self:Watch(r);count=count+1 end
 end
end
function M:Tick()
 if RT.Broker.active or #RT.Broker.queue>0 then return end
 for key,w in pairs(self.watches) do
  local r=w.record
  if not self:Visible(r) or not RT.window or not RT.window:IsShown() or not times[w.index] then self.watches[key]=nil
  elseif GetTime()-w.start>=times[w.index] then
   w.index=w.index+1
   local id=r.family=="bot" and "admin.operation" or "module_access.operation"
   local op=RT:Run(id,{requestId=r.requestId,module=r.module})
   if not op then self.watches[key]=nil end
   return
  end
 end
end
