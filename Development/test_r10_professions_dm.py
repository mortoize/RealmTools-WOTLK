import json,os,unittest
from pathlib import Path
from harness import Harness
from integration_contracts import prepare_peer

class R10ProfessionDungeonTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):prepare_peer()
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect();self.p=self.r.Professions
        self.r.Open(self.r,'skills')
    def args(self,**changes):
        a=dict(skill=171,rank=1,value=75,maximum=75,trainer=True,catalogProfile=self.r.TrainerCatalog.profile,name='Tester')
        a.update(changes);return self.h.table(**a)
    def small_catalog(self):
        self.r.TrainerCatalog.skills[171]=self.h.lua.eval('''{
         {100,1,1,{},{{0,0}},0,0}, {101,10,1,{100},{{0,0}},0,0},
         {102,10,1,{999},{{0,0}},0,0}, {103,76,1,{},{{0,0}},0,0},
         {104,1,81,{},{{0,0}},0,0}, {105,1,1,{},{{0,1}},0,0},
         {106,1,1,{},{{2,0}},0,0}, {107,1,1,{},{{0,0}},1,0},
         {108,1,1,{},{{0,0}},0,2}}''')
    def run_selected(self):
        result=self.r.Perform(self.r,'gm.profession_setup',self.args());self.assertIsNotNone(result);return self.p.job
    def tick(self):self.h.lua.globals().clock+=.21;self.p.Tick(self.p)
    def button(self,key):return next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.GetText(f)==self.r.Text(self.r,key))

    def test_trainer_plan_filters_level_skill_class_race_and_unknown_prerequisites(self):
        self.small_catalog();plan=self.p.Plan(self.p,self.args())
        self.assertEqual([s.command for _,s in plan.steps.items()],['learn 2259','setskill 171 75 75','learn 100','learn 101'])
        self.assertEqual(plan.skipped,1)
        self.h.lua.globals().knownSpells[2259]=True;self.h.lua.globals().knownSpells[100]=True
        plan=self.p.Plan(self.p,self.args());self.assertEqual([s.command for _,s in plan.steps.items()],['setskill 171 75 75','learn 101'])
        self.assertEqual(self.p.Plan(self.p,self.args(maximum=76)),(None,'invalid_skill'))
        self.assertEqual(self.p.Plan(self.p,self.args(catalogProfile='wrong')),(None,'r10_catalog_profile'))
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_profession_batch_is_serial_rate_limited_target_bound_and_keeps_partial_results(self):
        self.small_catalog();job=self.run_selected();self.assertEqual(self.r.Broker.active.command,'learn 2259')
        self.h.reply();self.assertEqual(job.completed,1);self.p.Tick(self.p);self.assertIsNone(self.r.Broker.active)
        self.tick();self.assertEqual(self.r.Broker.active.command,'setskill 171 75 75');self.h.reply()
        self.tick();self.assertEqual(self.r.Broker.active.command,'learn 100');self.h.reply()
        self.tick();self.assertEqual(self.r.Broker.active.command,'learn 101');self.h.reply()
        self.assertEqual(job.completed,4);self.assertTrue(job.done);self.assertEqual(len(job.results),4)
        self.assertIsNone(self.p.driver.GetScript(self.p.driver,'OnUpdate'));self.assertEqual(len(self.r.Broker.queue),0)

    def test_profession_batch_stops_on_failure_timeout_target_input_combat_close_navigation_and_stop(self):
        for change in ['failure','timeout','target','input','combat','close','navigate','stop','identity']:
            with self.subTest(change=change):
                self.setUp();self.small_catalog();job=self.run_selected()
                if change=='failure':self.h.reply('You lack this prerequisite','f')
                elif change=='timeout':self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
                else:
                    self.h.reply()
                    if change=='target':self.h.lua.globals().targetGUID='Other'
                    elif change=='input':self.r.runtime.inputRevision=(self.r.runtime.inputRevision or 0)+1
                    elif change=='combat':self.h.lua.globals().combat=True
                    elif change=='close':self.r.window.Hide(self.r.window)
                    elif change=='navigate':self.r.Navigate(self.r,'ff','apply')
                    elif change=='identity':self.h.lua.execute('GetRealmName=function() return "Other realm" end')
                    else:self.r.Broker.Stop(self.r.Broker)
                self.tick();self.assertTrue(job.done);self.assertEqual(len(self.h.lua.globals().sent),1)
                self.assertEqual(job.completed,0 if change in ['failure','timeout'] else 1);self.assertIsNone(self.r.Broker.active)

    def test_profession_self_hardware_click_proves_guid_once_then_keeps_exact_target(self):
        self.small_catalog();self.h.lua.execute('local f=UnitGUID;UnitGUID=function(u) if u=="player" then return "0x000000000000002A" end;return f(u) end;targetName="Other";targetGUID="0x0000000000000063"')
        d=self.r.runtime.drafts.skills
        for k,v in dict(skill=171,rank=1,value=75,maximum=75,trainer=True,catalogProfile=self.r.TrainerCatalog.profile).items():d[k]=v
        self.h.authorize()  # Actor GUID is now the source-shaped self fixture.
        self.r.runtime.targetScope='self';self.r.Render(self.r)
        self.h.lua.globals().HardwareClick(self.button('ff_apply'));self.assertEqual(self.r.Broker.active.command,'guid')
        self.h.reply('GUID Full: 0x000000000000002a Type: Player Low: 42');self.assertEqual(self.r.Broker.active.command,'learn 2259')
        self.h.reply();self.tick();self.assertEqual(self.r.Broker.active.command,'setskill 171 75 75');self.h.reply()
        self.h.lua.globals().targetGUID='0x0000000000000063';self.tick()
        self.assertTrue(self.p.job.done);self.assertEqual(len(self.h.lua.globals().sent),3)

    def test_exact_native_already_known_reply_advances_but_other_failures_do_not(self):
        for reply,advance in [('You already know that spell.',True),('Target(|cffffffff|Hplayer:Tester|h[Tester]|h|r) already know that spell.',True),('Target(Other) already know that spell.',False),('Permission denied: You already know that spell.',False)]:
            with self.subTest(reply=reply):
                self.setUp();self.small_catalog();job=self.run_selected();self.h.reply(reply,'f');self.tick()
                self.assertEqual(job.completed,1 if advance else 0)
                self.assertEqual(self.r.Broker.active.command if self.r.Broker.active else None,'setskill 171 75 75' if advance else None)
                if advance:self.assertEqual(job.results[1].state,'r10_already_known');self.assertFalse(self.r.window.review.IsShown(self.r.window.review))

    def test_stop_during_sent_step_records_late_result_without_sending_another_step(self):
        self.small_catalog();job=self.run_selected();self.r.Broker.Stop(self.r.Broker);self.h.reply('Accepted before Stop')
        self.tick();self.assertTrue(job.done);self.assertEqual(job.reason,'cancelled');self.assertEqual(job.completed,1)
        self.assertEqual(job.results[1].text,'Accepted before Stop');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_queued_profession_intent_is_frozen_before_dispatch_and_cannot_survive_close_reopen(self):
        for change in ['input','navigate','close_reopen']:
            with self.subTest(change=change):
                self.setUp();self.small_catalog();self.r.Run(self.r,'gm.pinfo',self.h.table(name='Tester'))
                op=self.r.Perform(self.r,'gm.profession_setup',self.args());self.assertEqual(op.state,'pending')
                if change=='input':self.r.runtime.inputRevision=(self.r.runtime.inputRevision or 0)+1
                elif change=='navigate':self.r.Navigate(self.r,'ff','apply')
                else:self.r.window.Hide(self.r.window);self.r.window.Show(self.r.window)
                self.h.reply('Player: Tester');self.assertEqual(op.state,'stale_target');self.assertIsNone(self.p.job)
                self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_profession_ui_separates_default_trainer_and_native_all_recipe_modes(self):
        d=self.r.runtime.drafts.skills;self.assertTrue(d.trainer)
        self.assertEqual(d.panel,'rank');self.assertIsNotNone(self.button('ff_apply'))
        d.panel='recipes';self.r.Render(self.r)
        self.assertEqual(self.h.build('gm.recipes',skill=171).command,'learn all recipes Alchemy')
        self.assertFalse(any(f.GetText(f)==self.r.Text(self.r,'ff_apply') for _,f in self.r.Widgets.active.items() if f.kind=='button'))
        self.assertIsNotNone(self.button('r10_all_recipes'));self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_reviewed_trainer_catalog_and_dm_profile_are_reproducible_acquisition_facts(self):
        root=Path(__file__).parent
        data=json.loads((root/'trainer-input.json').read_text(encoding='utf-8'));spells=set()
        for p in data['professions']:
            runtime=self.r.TrainerCatalog.skills[p['skill']];self.assertEqual(len(runtime),len(p['recipes']))
            for i,r in enumerate(p['recipes'],1):
                self.assertEqual(runtime[i][1],r['spell']);self.assertTrue(r['trainerSpell']>0);spells.add(r['spell'])
        self.assertEqual(len(spells),1477)
        profile=self.r.DungeonMasterProfile;self.assertEqual(profile.difficulties[6][2],'Grandmaster');self.assertEqual(profile.difficulties[6][3],70)
        self.assertEqual(profile.themes[2][2],"Dragon's Lair");self.assertEqual(profile.affixTiers[3],10)

    def test_trainer_catalog_is_lazy_and_keeps_only_two_skill_groups(self):
        rawget=self.h.lua.eval('rawget');skills=self.r.TrainerCatalog.skills
        self.assertIsNone(rawget(skills,171));first=skills[171];self.assertEqual(first[1][1],3170)
        self.assertGreater(len(first),50);_=skills[164];_=skills[333]
        self.assertIsNone(rawget(skills,171));self.assertIsNotNone(rawget(skills,164));self.assertIsNotNone(rawget(skills,333))

    def test_dm_named_selectors_random_theme_and_custom_ids_send_only_on_apply(self):
        self.r.Navigate(self.r,'dm','rogue');d=self.r.runtime.drafts.dungeonmaster
        self.assertEqual(d.theme,0);self.assertEqual(len(self.h.lua.globals().sent),0)
        selectors=[f for _,f in self.r.Widgets.active.items() if f.options and f.IsShown(f)]
        self.assertTrue(any(any(v[2]=='Grandmaster · 70-80' for _,v in f.options.items()) for f in selectors))
        self.assertEqual(self.h.build('dm.rogue',name='Tester',difficulty=6,theme=0).command,'dm rogue Tester 6 0')
        self.assertEqual(self.h.build('dm.rogue',name='Tester',difficulty=0,theme=0),(None,'invalid_roguelike'))
        d.customIDs=True;d.difficulty=55;d.theme=42;self.r.Render(self.r);self.button('start').callback()
        self.assertEqual(self.r.Broker.active.command,'dm rogue Tester 55 42')

    def test_dm_workspaces_keep_own_activity_exact_sessions_and_global_counts_distinct(self):
        self.r.Navigate(self.r,'dm','start');d=self.r.runtime.drafts.dungeonmaster;d.mode=2;d.tier=1
        self.r.Render(self.r);self.button('start').callback();self.assertEqual(self.r.Broker.active.command,'dm start Tester 2 1')
        self.h.reply('Expedition 42 started for Tester.');dm=self.r.modules.dungeonmaster;self.assertTrue(dm.ownActivity.active)
        self.r.Navigate(self.r,'dm','player');self.button('dm_out').callback();self.assertEqual(self.r.Broker.active.command,'dm out');self.h.reply()
        self.assertTrue(dm.ownActivity.active)
        self.button('dm_leave').callback();self.assertEqual(self.r.Broker.active.command,'dm leave');self.h.reply();self.assertFalse(dm.ownActivity.active)
        self.assertEqual(self.h.build('dm.end',session=''),(None,'invalid_session'));self.assertEqual(self.h.build('dm.end',session=42).command,'dm end 42')
        dm.ObserveOperation(dm,self.h.table(state='handler_complete',command='dm status',lines=self.h.lua.table_from(['=== Dungeon Master Status ===','Enabled: Yes','Active: 3 / 10'])))
        self.assertEqual(dm.globalStatus.active,3);self.assertFalse(dm.ownActivity.active)

if __name__=='__main__':unittest.main()
