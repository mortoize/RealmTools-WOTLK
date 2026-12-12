local _,ns=...
local RT=ns.RT;local W=RT.Widgets
function RT:RenderGM()
    local d=self.runtime.drafts[self.page]
    if self.page=="quick" then
        local s=self:Section(self:Text("r7_quick"))
        for i,id in ipairs({"revive","appear","summon","pinfo"}) do self:Control(s,(i-1)%2+1,math.floor((i-1)/2)+1,self:Text(id),function() self:Review("gm."..id,{}) end) end
        local favorites={};for id,on in pairs(self.db.favorites or {}) do if on and self.Native.byId[id] then favorites[#favorites+1]=self.Native.byId[id] end end
        table.sort(favorites,function(a,b) return a.command<b.command end)
        if #favorites>0 then local f=self:Section(self:Text("native_favorites"));for i=1,math.min(6,#favorites) do local entry=favorites[i];self:ListRow(f,i,entry.command,function() self:OpenNative(entry.id) end) end end
        return
    end
    if self.page=="items" then
        local s=self:Section(self:Text("items"));d.query=d.query or "";d.item=d.item or "";d.count=d.count or 1
        local mode=self:Cell(s,1,1,W:Select(s,self:Text("r7_search_mode"),{{"name",self:Text("r7_by_name")},{"id",self:Text("r7_by_id")}},d.mode or "name",function(value) d.mode=value;self:Render() end))
        local query=self:Field(s,2,1,self:Text("search"),d.mode=="id" and "item" or "query","")
        local function search()
            if d.mode=="id" then local id,err=self.Validate.Item(d.item);if id then d.item=id;self:Render() else self:ShowError(err) end;return end
            local op,err=self:SearchItems(d.query,function() d.itemOffset=0;self:RequestRender("items") end);if not op then self:ShowError(err) end
        end
        query.enter=search;self:Control(s,1,2,self:Text("search"),search)
        local results=self.runtime.itemResults
        if results then
            local limit=self:VisibleRows(215,8);local offset=tonumber(d.itemOffset) or 0;if offset>=#results.items then offset=0 end
            local list=self:Section(self:Text("search")..": "..results.query)
            if results.capped then self:Note(list,1,self:Text("lookup_cap")) end
            for i=1,math.min(limit,#results.items-offset) do local item=results.items[offset+i];local b=self:ListRow(list,i,item.name.."  ·  "..item.id,function() d.item=item.id;self:Render() end,item.link or "item:"..item.id);W:Selected(b,tonumber(d.item)==item.id) end
            self:Pager(list,offset,#results.items,limit,function(value) d.itemOffset=value;self:Render() end)
        end
        local give=self:Section(self:Text("give"));self:Field(give,1,1,"Item ID / item link","item","");self:Field(give,2,1,self:Text("r7_quantity"),"count",1)
        self:Control(give,1,2,self:Text("give"),function() d.direction="give";self:Review("gm.item",d) end)
        self:Control(give,2,2,self:Text("remove"),function() d.direction="remove";self:Review("gm.item",d) end)
        self:RelatedLinks({{"additem set",self:Text("related_itemset")},{"gear repair",self:Text("related_repair")},{"send items",self:Text("related_send_items")}})
        return
    end
    if self.page=="skills" then
        if d.value==nil then d.value="" end;if d.maximum==nil then d.maximum="" end
        d.panel=d.panel or "rank"
        self:Strip({{"rank",self:Text("r7_rank_tab")},{"skill",self:Text("r7_skill_tab")},{"recipes",self:Text("r7_recipe_tab")},{"other",self:Text("r7_more")}},d.panel,function(value) d.panel=value;self:Render() end)
        local s=self:Section(self:Text("professions"));local professions={};for _,p in ipairs(self.modules.gm.professions) do professions[#professions+1]={p[1],p[2]} end
        local profession=self:Choice(s,1,1,self:Text("professions"),"skill",professions,171)
        profession.callback=function(value) d.skill=value;d.rank=0;d.value="";d.maximum="";self:Render() end
        local ranks=self.ProfessionRanks[tonumber(d.skill)] or self.ProfessionRanks[171];local choices={{0,self:Text("profession_choose_rank")}}
        for i,r in ipairs(ranks) do choices[#choices+1]={i,r.label.." · "..r.cap} end
        if not ranks[tonumber(d.rank)] then d.rank=0 end
        if d.panel=="rank" then
            local rank=self:Choice(s,2,1,self:Text("r7_rank"),"rank",choices,0)
            rank.callback=function(value) d.rank=value;d.maximum=ranks[value] and ranks[value].cap or "";d.value=d.maximum;self:Render() end
            self:Control(s,1,2,self:Text("profession_rank"),function() self:Review("gm.profession_rank",d) end)
            self:Control(s,2,2,self:Text("r7_details"),function() self:ShowDetails(self:Text("profession_rank_hint")) end)
        elseif d.panel=="skill" then
            self:Field(s,1,2,self:Text("skills_current"),"value","");self:Field(s,2,2,self:Text("skills_max"),"maximum","")
            self:Control(s,1,3,self:Text("skill"),function() self:Review("gm.setskill",d) end)
        elseif d.panel=="recipes" then
            self:Control(s,1,2,self:Text("recipes"),function() self:Review("gm.recipes",d) end)
            self:Note(s,3,self:Text("recipes")..": rank + Skill + recipes.")
        else
            self:Control(s,1,2,self:Text("maxskill"),function() self:Review("gm.maxskill",d) end)
            self:Control(s,2,2,self:Text("crafts"),function() self:Review("gm.crafts",{}) end)
            self:Field(s,1,3,self:Text("search"),"skillQuery","");self:Control(s,2,3,self:Text("search"),function() self:RunRead("gm.lookup_skill",{query=d.skillQuery}) end)
            self:Field(s,1,4,"Skill ID","customSkill","");self:Control(s,2,4,self:Text("skill"),function() self:Review("gm.setskill",{skill=d.customSkill,value=d.value,maximum=d.maximum}) end)
            self:RelatedLinks({{"character check profession",self:Text("related_professions")},{"learn","Spell / Skill"},{"unlearn",self:Text("remove")}})
        end
        return
    end
    d.panel=d.panel or (self.page=="money" and "money" or "level")
    self:Strip({{"level",self:Text("level")},{"talent","Talent"},{"money",self:Text("money")},{"other","Spell / Quest / Pet"}},d.panel,function(value) d.panel=value;self:Render() end)
    local s=self:Section(self:Text(d.panel=="money" and "money" or d.panel=="level" and "level" or "r7_actions"))
    if d.panel=="level" then
        self:Field(s,1,1,self:Text("absolute"),"absolute",80);self:Field(s,2,1,self:Text("delta"),"delta",1)
        self:Control(s,1,2,self:Text("absolute"),function() self:Review("gm.level",{value=d.absolute}) end);self:Control(s,2,2,self:Text("delta"),function() self:Review("gm.level_delta",{value=d.delta}) end)
    elseif d.panel=="talent" then
        self:Field(s,1,1,self:Text("freepoints"),"points",71);self:Control(s,2,1,self:Text("freepoints"),function() self:Review("gm.talentpoints",{value=d.points}) end)
        self:Control(s,1,2,self:Text("reset"),function() self:Review("gm.reset_talents",{}) end)
        self:RelatedLinks({{"learn all my talents",self:Text("related_class_talents")},{"learn all my pettalents",self:Text("related_pet_talents")},{"reset spells",self:Text("related_reset_spells")}})
    elseif d.panel=="money" then
        self:Field(s,1,1,"Gold","gold",0);self:Field(s,2,1,"Silver","silver",0);self:Field(s,1,2,"Copper","copper",0)
        self:Control(s,1,3,self:Text("money_add"),function() d.direction="give";self:Review("gm.money",d) end);self:Control(s,2,3,self:Text("money_remove"),function() d.direction="remove";self:Review("gm.money",d) end)
        self:RelatedLinks({{"send money",self:Text("money_mail")}})
        self:Control(s,2,2,self:Text("r7_details"),function() self:ShowDetails(self:Text("money_mail_note").."\n"..self:Text("boundary")) end)
    else self:RelatedLinks({{"lookup spell",self:Text("search").." Spell"},{"quest add","Quest"},{"achievement add","Achievement"},{"reset stats",self:Text("related_reset_stats")},{"learn all my pettalents","Pet Talent"}}) end
end
