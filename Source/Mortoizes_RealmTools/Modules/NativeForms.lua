local _,ns=...
local RT=ns.RT;local P=RT.Parameters;local V=RT.Validate
local N={cache={},order={},byId={},byCommand={}};RT.Native=N
for _,row in ipairs(RT.NativeIndex) do N.byId[row.id]=row;N.byCommand[row.command]=row.id end
function N:Get(id)
    local route=self.byId[id];if not route then return nil,"unreviewed" end
    local group=self.cache[route.group]
    if not group then
        group={};for _,entry in ipairs(RT.NativeFactories[route.group]()) do group[entry.id]=entry end
        self.cache[route.group]=group;self.order[#self.order+1]=route.group
        if #self.order>3 then local old=table.remove(self.order,1);self.cache[old]=nil end
    end
    return group[id]
end
function N:Form(entry,id)
    for _,form in ipairs(entry.forms) do if form.id==(id or "default") then return form end end
    return nil,"unreviewed"
end
local synonyms={
 additem="tárgy tárgyak item adás adása elvétel felszerelés",inventory="tárgy táska inventory darabszám",bags="táska tárgy ürítés",gear="felszerelés javítás stat",item="tárgy tárgyak item visszaállítás áthelyezés",
 learn="tanítás képesség spell szakma profession receptek talent",unlearn="elfelejtés törlés képesség spell szakma profession",setskill="szakma skill érték rang",maxskill="szakma skill maximum",lookup="keresés kereső azonosító",
 character="karakter játékos szint level talent szakma",modify="módosítás",reset="visszaállítás reset talent pont szakma",send="levél posta küldés pénz tárgy item",tele="utazás teleport",go="utazás teleport koordináta",summon="idézés teleport játékos",appear="teleport játékoshoz",recall="visszatérés utazás",quest="quest küldetés felvétel befejezés",achievement="achievement teljesítés",titles="title cím",ticket="hibajegy ticket",account="account fiók jelszó biztonság jogosultság",rbac="jog jogosultság biztonság",ban="tiltás kitiltás",unban="tiltás feloldás",server="szerver leállítás újraindítás",reload="újratöltés reload",gm="gm láthatóság repülés munkamód",npc="npc creature spawn",gobject="gameobject objektum spawn",group="csoport party raid",instance="instance raid kötés bind zárolás",playerbots="bot csapat farmolás account",dm="dungeon master expedíció teleport",ff="fastforward előkészítés felskálázás karakter spec felszerelés",treasure="kincs láda loot"
}
local exactSynonyms={
 ["modify money"]="pénz arany ezüst réz hozzáadás elvétel",["send money"]="pénz arany levél posta",
 ["modify talentpoints"]="talent pont szabad keret",["modify reputation"]="reputáció hírnév",
 ["modify speed"]="sebesség mozgás",["character level"]="szint level",["levelup"]="szint level változás"
}
local upperToLower={["Á"]="á",["É"]="é",["Í"]="í",["Ó"]="ó",["Ö"]="ö",["Ő"]="ő",["Ú"]="ú",["Ü"]="ü",["Ű"]="ű"}
function RT:FoldSearch(text)
    local folded=tostring(text or ""):gsub("[A-Z]",function(c) return string.char(c:byte()+32) end)
    for upper,lower in pairs(upperToLower) do folded=folded:gsub(upper,lower) end
    return folded
end
function N:Search(row,query)
    local locale=RT.db.language=="auto" and GetLocale() or RT.db.language
    if not self.searchCache or self.searchLocale~=locale then self.searchCache={};self.searchLocale=locale end
    local haystack=self.searchCache[row.id]
    if not haystack then
        local key="native_group_"..row.group
        haystack=RT:FoldSearch(row.command.." "..RT:Text(key).." "..(RT.messages.enUS[key] or "").." "..(synonyms[row.command:match("^(%S+)")] or "").." "..(exactSynonyms[row.command] or ""));self.searchCache[row.id]=haystack
    end
    if self.lastQuery~=query then self.lastQuery=query;self.queryWords={};for word in RT:FoldSearch(query):gmatch("%S+") do self.queryWords[#self.queryWords+1]=word end end
    for _,word in ipairs(self.queryWords or {}) do if not haystack:find(word,1,true) then return false end end
    return true
end
function N:Build(args,readonly)
    local entry,err=self:Get(args.route);if not entry then return nil,err end
    if entry.delegate then return nil,entry.unavailable or "native_use_specialized" end
    if (entry.readonly==true)~=readonly then return nil,"unreviewed" end
    local owner=({dm="dungeonmaster",playerbots="playerbots",treasure="treasure"})[entry.command:match("^(%S+)")]
    local function moduleGuard()
        if owner and RT.db.modules[owner]==false then return false,"disabled" end
        if not RT.Access:Native(entry) then return false,"r12_no_permission" end
        return true
    end
    local allowed,disabled=moduleGuard();if not allowed then return nil,disabled end
    local form=self:Form(entry,args.form);if not form then return nil,"unreviewed" end
    local required=form.confirmation or entry.confirmation
    if required and args.confirmation~=required then return nil,"native_confirmation_required" end
    local values=args.values or {}
    for _,pair in ipairs(form.equal or {}) do if values[pair[1]]~=values[pair[2]] then return nil,"native_confirmation_mismatch" end end
    local body,errorCode,invalid,sensitive=P.Join(form.fields,values)
    if not body then RT.runtime.nativeInvalidField=invalid;return nil,errorCode end
    local command=entry.command..(form.prefix~="" and " "..form.prefix or "")..(body~="" and " "..body or "")
    if (entry.command=="summon" or entry.command=="appear") and body:lower()==(UnitName("player") or ""):lower() then return nil,"r10_self_teleport" end
    local snapshot
    if entry.selection and args.targetScope=="self" and RT:IsSelfRoute(entry.command,true) then snapshot,err=RT:CaptureTarget("self_selected");if not snapshot then return nil,err end
    elseif entry.selection then snapshot={mode="native",guid=UnitGUID("target"),name=UnitName("target") or RT:Text("native_no_target"),actor=UnitGUID("player")} end
    local review={entry.command}
    if form.prefix~="" then review[#review+1]=form.prefix end
    for _,f in ipairs(form.fields) do
        if f.sensitive or f.kind=="secret" then review[#review+1]="<"..RT:Text("native_hidden")..">"
        else local text=P.Encode(f,values[f.key]);if text and text~="" then review[#review+1]=text end end
    end
    return command,snapshot,moduleGuard,{feature=entry.command,sensitive=sensitive or entry.sensitive,reviewText=table.concat(review," "),output=entry.output}
end
for _,mode in ipairs({"read","write"}) do
    local readonly=mode=="read"
    RT:RegisterAction("gm.native."..mode,{module="gm",mutates=not readonly,build=function(args) return N:Build(args,readonly) end})
end
function RT:ClearSensitiveDrafts()
    local drafts=self.runtime.nativeDrafts or {}
    for _,draft in pairs(drafts) do
        for key in pairs(draft.sensitiveKeys or {}) do if draft.values then draft.values[key]=nil end end
    end
    for _,widget in ipairs(self.Widgets.active) do if widget.sensitive and widget.edit then
        local callback=widget.callback;widget.callback=nil;widget.edit:SetText("");widget.callback=callback
    end end
end
RT:RegisterAction("gm.native.help",{module="gm",build=function(args)
    local entry,err=N:Get(args.route);if not entry then return nil,err end
    return "help "..entry.command
end})
