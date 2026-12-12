local _,ns=...
local RT=ns.RT;local PB=RT.modules.playerbots;local V=RT.Validate
local A={};RT.InspectAdapter=A
local classTokens={warrior="WARRIOR",paladin="PALADIN",hunter="HUNTER",rogue="ROGUE",priest="PRIEST",dk="DEATHKNIGHT",shaman="SHAMAN",mage="MAGE",warlock="WARLOCK",druid="DRUID"}
function A:Owner()
    local owner=RT.E.InspectData
    if self.owner and self.owner~=owner then
        if type(self.owner.UnregisterCallback)=="function" then pcall(self.owner.UnregisterCallback,self.owner,self) end
        self.owner=nil;self.current=nil
    end
    if type(owner)~="table" or owner.apiVersion~=3 or owner.observationBundleVersion~=1 or owner.metricPipelineVersion~=1 or type(owner.GetObservation)~="function" or type(owner.IsCaptureVerified)~="function" or type(owner.Fingerprint)~="function" then return nil,"inspect_missing" end
    if self.owner~=owner then
        if self.owner and type(self.owner.UnregisterCallback)=="function" then pcall(self.owner.UnregisterCallback,self.owner,self) end
        self.owner=owner;self.current=nil
        if type(owner.RegisterCallback)=="function" then pcall(owner.RegisterCallback,owner,self,function(_,event,guid)
            if self.current and (not guid or self.current.guid==guid) then
                self.current=nil
                if RT.window and RT.window:IsShown() and RT.page=="playerbots" and RT.window.inspectSummary then RT.window.inspectSummary.text:SetText(RT:Text("inspect_unknown")) end
            end
        end) end
    end
    return owner
end
function A:Unit(name)
    name=V.Name(name);local unit=name and PB:UnitByName(name,true)
    if not unit then return nil,"bot_unit_unknown" end
    return unit
end
function A:Read(name)
    local owner,err=self:Owner();if not owner then return nil,err end
    local unit,unitError=self:Unit(name);if not unit then return nil,unitError end
    local identity=RT:Identity()
    local function accept(r)
        return type(r)=="table" and r.guid==unit.guid and r.name==unit.name and r.class==classTokens[unit.class] and type(r.stamp)=="number" and V.Integer(r.stamp,1,time()) and type(r.level)=="number" and V.Integer(r.level,1,80) and (r.activeGroup==1 or r.activeGroup==2)
    end
    local called,r,state,scores=pcall(owner.GetObservation,owner,unit.guid,accept)
    local current=self:Unit(name)
    if not called or not accept(r) or (state~="U" and state~="C") or identity~=RT:Identity() or RT.E.InspectData~=owner or not current or current.guid~=unit.guid or current.class~=unit.class then self.current=nil;return nil,"inspect_unknown" end
    local captured,verified=pcall(owner.IsCaptureVerified,owner,r)
    local fingerprintOK,fingerprint=pcall(owner.Fingerprint,owner,r)
    local result={name=unit.name,guid=unit.guid,class=unit.class,level=r.level,stamp=r.stamp,state=state,activeGroup=r.activeGroup,identity=identity,owner=owner,verified=captured and verified==true,gearComplete=r.gearComplete==true,talentsComplete=r.talentsComplete==true,items={},points={},readAt=GetTime()}
    local spent=0
    for i=1,3 do local n=type(r.points)=="table" and V.Integer(r.points[i],0,71);if not n then result.points={};break end;result.points[i]=n;spent=spent+n end
    if spent>71 then result.points={} end
    result.buildPartial=#result.points==3 and spent>0
    for slot=1,18 do if slot~=4 then
        local item=type(r.equipment)=="table" and r.equipment[slot]
        if type(item)=="string" and #item<=512 and item:match("^item:[%d:%-]+$") then result.items[#result.items+1]={slot=slot,link=item} end
    end end
    local function metric(row,value)
        if not result.verified or not fingerprintOK or type(fingerprint)~="string" or type(scores)~="table" or scores.snapshot~=fingerprint or scores.stamp~=r.stamp or scores.activeGroup~=r.activeGroup then return end
        if type(row)~="table" or row.partial~=false or row.snapshot~=fingerprint or row.stamp~=r.stamp or type(row.value)~="number" or not V.Integer(row.value,0,100000000) or row.value~=value or type(row.computedAt)~="number" or not V.Integer(row.computedAt,r.stamp,time()) or type(row.profile)~="string" or #row.profile>32 or type(row.signature)~="string" or #row.signature>160 then return end
        return {value=row.value,profile=row.profile,signature=row.signature,computedAt=row.computedAt}
    end
    if type(scores)=="table" and result.gearComplete then
        result.gs=metric(scores.gearScore,scores.gs)
        if result.talentsComplete and result.buildPartial then result.gls=metric(scores.gearLensScore,scores.gls) end
    end
    if type(owner.GetProfessions)=="function" then
        local ok,skills,source,stamp=pcall(owner.GetProfessions,owner,unit.guid)
        if ok and type(skills)=="table" and type(source)=="string" and #source<=32 and V.Integer(stamp,1,time()) then
            result.professions={};result.professionSource=source;result.professionStamp=stamp
            for _,p in ipairs(RT.modules.gm.professions) do if V.Integer(skills[p[1]],0,450) then result.professions[#result.professions+1]={name=p[2],rank=skills[p[1]]} end end
        end
    end
    self.current=result;return result
end
function A:Request(name)
    if InCombatLockdown() then return nil,"combat" end
    if RT.readOnly then return nil,"readonly" end
    local owner,err=self:Owner();if not owner then return nil,err end
    local unit,errorCode=self:Unit(name);if not unit then return nil,errorCode end
    if type(owner.Request)~="function" then return nil,"inspect_missing" end
    if unit.guid==UnitGUID("player") then return nil,"inspect_self" end
    local called,accepted=pcall(owner.Request,owner,unit.unit,true)
    if not called or not accepted then return nil,"inspect_not_queued" end
    self.current=nil;return true
end
function A:Current(name)
    local record=self.current;local unit=self:Unit(name)
    if not record or record.stamp>time() or record.identity~=RT:Identity() or record.owner~=RT.E.InspectData or not unit or unit.guid~=record.guid or unit.class~=record.class then return end
    return record
end
function A:Summary(name)
    local r=self:Current(name);if not r then return RT:Text("inspect_unknown") end
    local text=string.format(RT:Text("inspect_age"),math.max(0,time()-r.stamp)).." · "..r.state.." · "..RT:Text(r.verified and "inspect_verified" or "inspect_unverified")
    text=text.."\n"..r.name.." · "..PB.classNames[r.class].." · Level "..r.level.." · "..(#r.points==3 and table.concat(r.points,"/") or "?").." · "..RT:Text("inspect_active_group")..": "..tostring(r.activeGroup or "?")
    text=text.."\nGS: "..(r.gs and r.gs.value or "?").." · GLS: "..(r.gls and r.gls.value or "?").." · "..RT:Text("inspect_scores_note")
    if not r.buildPartial then text=text.."\n"..RT:Text("bot_zero_talents") end
    if r.professions then
        local list={};for _,p in ipairs(r.professions) do list[#list+1]=p.name.." "..p.rank end
        text=text.."\n"..RT:Text("professions")..": "..(#list>0 and table.concat(list,", ") or RT:Text("inspect_profession_empty")).." · "..r.professionSource
    end
    return text
end
