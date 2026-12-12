"""Original-client profession facts and GUID-bound, one-click native gossip adapter."""
import os
import unittest
from harness import Harness
from group_fixture import install_group


class ServerModuleTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect();self.g=self.r.Gossip;self.dm=self.r.modules.dungeonmaster
        self.h.lua.execute('''
            npcGUID="0xF13007A120000001";gossipText="Create a random adventure with your party or raid.";gossipOptions={"Begin a random expedition","gossip","My statistics and records","gossip"};gossipClicks={}
            local oldGUID,oldName=UnitGUID,UnitName
            function UnitGUID(unit) if unit=="npc" then return npcGUID end;return oldGUID(unit) end
            function UnitName(unit) if unit=="npc" then return "The Dungeon Master" end;return oldName(unit) end
            function GetGossipText() return gossipText end
            function GetGossipOptions() return unpack(gossipOptions) end
            function SelectGossipOption(index) gossipClicks[#gossipClicks+1]=index end
        ''')

    def capture(self):self.g.Capture(self.g);return self.g.snapshot

    def test_all88_rank_spells_are_available_without_recipe_or_riding450_side_effect(self):
        total=0
        for skill,ranks in self.r.ProfessionRanks.items():
            for step,rank in ranks.items():
                op=self.h.build('gm.profession_rank',name='Tester',skill=skill,rank=step)
                self.assertEqual(op.command,'learn '+str(rank.spell));self.assertEqual(rank.cap,75*step);total+=1
        self.assertEqual(total,88)
        self.assertEqual(self.h.build('gm.profession_rank',name='Tester',skill=762,rank=5)[1],'invalid_profession')
        self.assertEqual(self.h.build('gm.recipes',name='Tester',skill=762)[1],'invalid_profession')
        self.assertEqual(len(self.h.lua.globals().sent),0)
        self.r.Open(self.r,'skills');self.assertEqual(self.r.runtime.drafts.skills.maximum,'')
        selector=next(w for _,w in self.r.Widgets.active.items() if w.kind=='select' and w.value==171)
        selector.callback(762);self.assertEqual(self.r.runtime.drafts.skills.maximum,'')
        rank=next(w for _,w in self.r.Widgets.active.items() if w.kind=='select' and w.value==0)
        rank.callback(4);self.assertEqual(self.r.runtime.drafts.skills.maximum,300)

    def test_rank_review_keeps_selected_guid_and_does_not_set_skill_implicitly(self):
        op=self.h.build('gm.profession_rank',name='Tester',skill=171,rank=6)
        self.assertEqual(op.command,'learn 51304');self.assertEqual(op.target.guid,'Player-1')
        self.r.Broker.Ping(self.r.Broker);self.r.Execute(self.r,op)
        self.h.lua.globals().targetGUID='Other';self.h.reply()
        self.assertEqual(op.state,'stale_target');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_gossip_capture_exposes_only_reviewed_live_npcs_and_never_clicks(self):
        snapshot=self.capture();self.assertEqual(snapshot.module,'dungeonmaster');self.assertEqual(len(snapshot.options),2)
        self.assertEqual(len(self.h.lua.globals().gossipClicks),0);self.assertIsNone(self.r.db.dmActivity)
        self.h.lua.globals().npcGUID='0xF130000001000001';self.capture();self.assertIsNone(self.g.snapshot)
        self.h.lua.globals().npcGUID='0xF1300F1141000001';self.capture();self.assertEqual(self.g.snapshot.module,'instancetools')
        self.assertEqual(self.r.modules.instancetools.presence,'present')

    def test_gossip_choice_is_once_and_uses_original_native_index(self):
        snapshot=self.capture();self.assertTrue(self.g.Select(self.g,snapshot,2))
        self.assertEqual(list(self.h.lua.globals().gossipClicks.values()),[2])
        self.assertEqual(self.g.Select(self.g,snapshot,2)[1],'gossip_changed')
        self.assertEqual(self.r.runtime.history[1].state,'dispatched');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_gossip_changed_guid_menu_actor_and_close_invalidate_review(self):
        changes=['npcGUID="0xF13007A120000002"','gossipText="Different menu"','gossipOptions={"Other","gossip"}','function GetRealmName() return "Other Realm" end']
        for code in changes:
            with self.subTest(change=code):
                self.setUp();snapshot=self.capture();self.h.lua.execute(code)
                self.assertEqual(self.g.Select(self.g,snapshot,1)[1],'gossip_changed')
                self.assertEqual(len(self.h.lua.globals().gossipClicks),0)
        self.setUp();snapshot=self.capture();self.g.Close(self.g)
        self.assertEqual(self.g.Select(self.g,snapshot,1)[1],'gossip_changed')

    def test_gossip_combat_disabled_future_schema_and_oversize_have_no_native_write(self):
        snapshot=self.capture();self.h.lua.globals().combat=True
        self.assertEqual(self.g.Select(self.g,snapshot,1)[1],'combat');self.h.lua.globals().combat=False
        self.r.db.modules.dungeonmaster=False;self.assertEqual(self.g.Select(self.g,snapshot,1)[1],'disabled')
        self.r.db.modules.dungeonmaster=True;self.r.readOnly=True;self.assertEqual(self.g.Select(self.g,snapshot,1)[1],'readonly')
        self.h.lua.globals().gossipText='x'*65537;self.capture();self.assertIsNone(self.g.snapshot)
        self.assertEqual(len(self.h.lua.globals().gossipClicks),0)

    def test_active_expedition_latch_survives_temporary_exit_and_blocks_team_guard(self):
        self.h.lua.globals().gossipText='Active expedition: Party / Normal';self.capture()
        self.assertTrue(self.r.db.dmActivity.active)
        self.r.Run(self.r,'dm.out',self.h.table());self.h.reply()
        self.assertEqual(self.dm.TeamChangeAllowed(self.dm)[1],'team_dm_active')
        pb=self.r.modules.playerbots;members=[dict(name='Tester',guid='Player-1',**{'class':'paladin'})];install_group(self.h,members)
        roles=self.h.table(**{'Player-1':'tank'});counts,wanted,size=pb.DefaultRecipe(pb,'party5',roles);plan=pb.PlanTeam(pb,size,counts,wanted,roles)
        self.assertEqual(pb.StartTeam(pb,plan)[1],'team_dm_active')
        self.assertEqual(len(self.h.lua.globals().sent),1)
        self.h.lua.execute('local groupGUID=UnitGUID;function UnitGUID(unit) if unit=="npc" then return npcGUID end;return groupGUID(unit) end')
        self.h.lua.globals().gossipText='Create a random adventure with your party or raid.';self.capture()
        self.assertTrue(self.dm.TeamChangeAllowed(self.dm));self.assertIsNone(self.r.db.dmActivity)

    def test_global_status_does_not_claim_own_run_and_gear_command_is_readonly(self):
        self.r.Run(self.r,'dm.status',self.h.table());self.h.reply(['=== Dungeon Master Status ===','Enabled: Yes','Active: 5 / 12'])
        self.assertEqual(self.dm.globalStatus.active,5);self.assertEqual(self.dm.globalStatus.maximum,12);self.assertIsNone(self.r.db.dmActivity)
        op=self.h.build('dm.gear',name='Tester');self.assertEqual(op.command,'dm gear Tester');self.assertFalse(op.mutates)
        entry=self.r.Native.Get(self.r.Native,self.r.Native.byCommand['dm gear']);self.assertTrue(entry.readonly)
        self.r.Run(self.r,'dm.start',self.h.table(name='Tester',mode=0,tier=0));self.h.reply('Expedition 12 started for Tester.')
        self.assertTrue(self.r.db.dmActivity.active)

    def test_npc_ui_keeps_native_text_prices_and_dispatches_original_option_on_click(self):
        self.h.lua.globals().gossipText='Reset cost: 50 gold. Confirm on the next page.';snapshot=self.capture()
        self.r.Open(self.r,'dungeonmaster');self.r.Navigate(self.r,'dm','npc')
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)=='Begin a random expedition')
        self.assertIn('50 gold','\n'.join(w.text.GetText(w.text) for _,w in self.r.Widgets.active.items() if w.kind=='label'))
        button.callback();self.assertEqual(list(self.h.lua.globals().gossipClicks.values()),[1])
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.assertEqual(snapshot.options[1].text,'Begin a random expedition')

    def test_npc_capability_survives_denied_gm_status_and_treasure_usage_is_positive_evidence(self):
        self.capture();self.dm.Probe(self.dm);self.h.reply('Permission denied',final='f')
        self.assertEqual(self.dm.presence,'present');self.assertEqual(self.dm.authority,'unknown')
        treasure=self.r.modules.treasure;treasure.Probe(treasure);self.h.reply('.treasure list basic/rare/epic',final='f')
        self.assertEqual(treasure.presence,'present')
        treasure.Probe(treasure);self.h.reply('Permission denied',final='f');self.assertEqual(treasure.presence,'unknown')


if __name__=='__main__':unittest.main()
