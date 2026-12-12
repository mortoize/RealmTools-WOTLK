local _,ns=...
local RT=ns.RT;local FF=RT.modules.fastforward
local function number(n)
    if type(n)~="number" or n~=n or n==math.huge or n==-math.huge or math.abs(n)>1000000000 then return "?" end
    return string.format("%.2f",n)
end
function FF:PlanText(data)
    local text=string.format("Level %s · %s / %s · %s · %s",tostring(data.level or "?"),data.role or "?",data.spec or "?",data.gear or "?",data.raid or "")
    text=text.."\n"..RT:Text("ff_cap_check")..": "..RT:Text(data.statReady and "ff_cap_met" or "ff_cap_missing")
    local stats=data.stats or {}
    text=text.."\nHit "..number(stats.hit).." / "..number(stats.hitTarget).." · Expertise "..number(stats.expertise).." / "..number(stats.expertiseTarget).." · Defense "..number(stats.defense).." / "..number(stats.defenseTarget)
    text=text.."\n"..RT:Text("ff_plan_counts")..": "..#data.items.." / "..#data.talents.." / "..#data.enhancements
    return text
end
function FF:PlanReview(mode,name,wanted,preview)
    local text=name.."\nLevel "..wanted.level.." · "..wanted.role.." / "..wanted.spec.." · "..wanted.gear.." · "..wanted.raid
    if mode=="reserve" then return text.."\n\n"..RT:Text("ff_reserve_note") end
    if not preview then return text.."\n\n"..RT:Text("ff_apply_note") end
    text=text.."\n\n"..self:PlanText(preview.data).."\n\n"..RT:Text("ff_apply_note").."\n"..RT:Text("ff_plan_change_warning")
    for _,item in ipairs(preview.data.items) do text=text.."\n"..RT:Text("ff_equipment_slot").." "..item.slot..": "..item.item end
    return text
end
