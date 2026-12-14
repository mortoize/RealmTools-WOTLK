-- Source contract: Core FeatureAccessCommands and PlayerbotAdminMgr (2026-12-13).
local _,ns=...
local RT=ns.RT;local J=RT.JSON;local V=RT.Validate
local P={};RT.AdminProtocol=P
function P.Text(v,n) return type(v)=="string" and #v>0 and #v<=(n or 96) and not v:find("[%c|]") end
function P.ID(v) return type(v)=="string" and #v<=20 and v:match("^%d+$")~=nil end
function P.Token(v) return P.Text(v,96) and v:match("^[%w._:-]+$")~=nil end
function P.Account(v)
 if type(v)~="string" then return end
 v=v:match("^%s*(.-)%s*$")
 if v:match("^id:%d+$") and V.Integer(v:sub(4),1,4294967295) then return v end
 if #v>=1 and #v<=32 and v:match("^[%w_@.%-]+$") then return v:upper() end
end
function P.Bot(d)
 if not J.IsObject(d) then return false end
 for _,k in ipairs({"guid","accountId","masterGuid","revision","sessionEpoch","aiEpoch","map","zone","instance"}) do if not P.ID(d[k]) then return false end end
 for _,k in ipairs({"name","kind","state","control"}) do if not P.Text(d[k],96) then return false end end
 for _,k in ipairs({"accountName","incarnation","aiState"}) do if type(d[k])~="string" or #d[k]>96 or d[k]:find("[%c|]") then return false end end
 for _,k in ipairs({"humanClient","identityReady","held"}) do if type(d[k])~="boolean" then return false end end
 for _,k in ipairs({"level","class","race","faction"}) do if type(d[k])~="number" or not V.Integer(d[k],0,255) then return false end end
 if d.guid=="0" or d.accountId=="0" or not J.IsObject(d.position) then return false end
 for _,k in ipairs({"x","y","z","orientation"}) do local v=d.position[k];if type(v)~="number" or v~=v or math.abs(v)>1000000 then return false end end
 if d.ai~=nil and d.ai~=J.null then
  if not J.IsObject(d.ai) or type(d.ai.health)~="number" or type(d.ai.maxHealth)~="number" or not J.IsArray(d.ai.strategies) or #d.ai.strategies>16 then return false end
  for _,list in ipairs(d.ai.strategies) do if not J.IsArray(list) or #list>128 then return false end;for _,s in ipairs(list) do if not P.Text(s,128) then return false end end end
 end
 return true
end
function P.List(d)
 if not J.IsObject(d) or not P.Token(d.snapshotId) or type(d.total)~="number" or not V.Integer(d.total,0,10000000)
  or not J.IsArray(d.items) or #d.items>20 or d.total<#d.items or d.nextCursor~=J.null and not P.Token(d.nextCursor) then return false end
 local seen={};for _,b in ipairs(d.items) do if not P.Bot(b) or seen[b.guid] then return false end;seen[b.guid]=true end
 return true
end
function P.Status(d,module,selector)
 if not J.IsObject(d) or d.module~=(module=="playerbots" and "Playerbots.Use" or "DM.Use")
  or not P.ID(d.accountId) or not P.Text(d.accountName,32) then return false end
 for _,k in ipairs({"ownAccess","gmBypass","localGrant","localDeny"}) do if type(d[k])~="boolean" then return false end end
 if not ({enabled=true,disabled=true,not_ready=true})[d.moduleState] then return false end
 return selector=="id:"..d.accountId or selector==d.accountName:upper()
end
P.states={queued=true,pending=true,running=true,completed=true,failed=true,cancelled=true,interrupted=true}
P.terminal={completed=true,failed=true,cancelled=true,interrupted=true,rejected=true}
function P.Runtime(d,r)
 return J.IsObject(d) and P.Token(d.operationId) and P.states[d.status] and d.requestId==r.requestId and d.action==r.action
  and d.source=="ingame" and d.guid==r.guid and d.accountId==r.targetAccount and d.incarnation==r.incarnation
  and d.bindingRevision==r.revision and d.sessionEpoch==r.sessionEpoch and d.aiEpoch==r.aiEpoch
end
function P.Operation(d,r)
 if not J.IsObject(d) or not P.Token(d.operationId) or r.operationId and d.operationId~=r.operationId
  or not P.states[d.status] or d.requestId~=r.requestId or d.action~=r.action or d.actor~="account:"..r.actor then return false end
 if r.family=="access" then return d.accountId==r.targetAccount and d.payload==r.payload end
 if d.source~="ingame" or not P.Runtime(d.identity,r) or d.identity.operationId~=d.operationId or type(d.payload)~="string" then return false end
 local p=J.Decode(d.payload)
 if not J.IsObject(p) or p.action~=r.action or p.target~="guid:"..r.guid or not J.IsObject(p.options) then return false end
 local count=0;for k,v in pairs(p.options) do if not r.optionKey or k~=r.optionKey or v~=r.optionValue then return false end;count=count+1 end
 return count==(r.optionKey and 1 or 0)
end
