local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward;local V=RT.Validate;local J=RT.JSON
local states={preview=true,queued=true,reserved=true,applying=true,relocating=true,completed=true,failed=true,cancelled=true,expired=true}
function FF:ResponseError(data,fallback)
    for _,field in ipairs({"message","error"}) do
        local text=type(data)=="table" and data[field]
        if type(text)=="string" and text:find("%S") then return text end
    end
    return RT:Text(fallback or "ff_invalid_response")
end
function FF:ReadReply(op)
    if op.state~="handler_complete" and op.state~="handler_failed" then return nil,op.state end
    local data,err=J.Decode(table.concat(op.lines or {},"\n"))
    if not J.IsObject(data) or type(data.ok)~="boolean" or type(data.status)~="string" then return nil,err or "ff_invalid_response" end
    return data
end
function FF:ValidEnvelope(data)
    if not states[data.status] or data.ok~=(data.status~="failed") then return false end
    if type(data.jobId)~="number" or not V.Integer(data.jobId,0,4294967295) or type(data.characterGuid)~="number" or not V.Integer(data.characterGuid,0,4294967295) then return false end
    for _,field in ipairs({"createdAt","expiresAt","serverTime"}) do
        if data[field]~=nil and (type(data[field])~="number" or not V.Integer(data[field],0,9007199254740991)) then return false end
    end
    return true
end
function FF:ValidPlan(data,complete)
    if data.talentFormat and data.talentFormat~="steps" then return false end
    if not J.IsArray(data.items) or #data.items>19 or not J.IsArray(data.talents) or #data.talents>71 or not J.IsArray(data.enhancements) or #data.enhancements>128 or not J.IsObject(data.stats) or type(data.statReady)~="boolean" then return false end
    local slots,ranks={},{}
    for _,item in ipairs(data.items) do
        if not J.IsObject(item) or type(item.item)~="number" or not V.Integer(item.item,1,4294967295) or type(item.slot)~="number" or not V.Integer(item.slot,0,18) or slots[item.slot] then return false end
        slots[item.slot]=true
    end
    for _,step in ipairs(data.talents) do
        if not J.IsObject(step) or type(step.talent)~="number" or not V.Integer(step.talent,1,4294967295) or type(step.rank)~="number" or not V.Integer(step.rank,1,5) or step.rank~=(ranks[step.talent] or 0)+1 then return false end
        ranks[step.talent]=step.rank
    end
    local level=V.Integer(data.level,10,80)
    if not level or #data.talents>level-9 or complete and (#data.talents~=level-9 or #data.items==0) then return false end
    for _,e in ipairs(data.enhancements) do
        if not J.IsObject(e) or not V.Integer(e.slot,0,18) or not V.Integer(e.enchantmentSlot,0,15) or not V.Integer(e.enchantment,0,4294967295) or not V.Integer(e.gem,0,4294967295) then return false end
    end
    return true
end
function FF:TalentSummary(steps)
    local rows,byID={},{}
    for _,step in ipairs(steps or {}) do
        local row=byID[step.talent]
        if not row then row={talent=step.talent,rank=0};rows[#rows+1]=row;byID[step.talent]=row end
        row.rank=math.max(row.rank,step.rank)
    end
    return rows
end
