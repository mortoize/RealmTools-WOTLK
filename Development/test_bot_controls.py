import os
import unittest
from harness import Harness


WHO='|h|cffffffffHuman [M] Fire (|h|cff00ff0020|h|cffffffff/51/0)|r Mage (|h|cff00ff0080|h|cffffffff lvl), |h|cff00ff00232|h|cffffffff GS (16), (|cffb04040Stormwind|r), playing with Tester'


class BotControlTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.pb=self.r.modules.playerbots;self.h.connect()
        self.h.lua.execute('''
            botUnits={player={"Tester","Player-1","PALADIN"},party1={"Botname","Player-2","MAGE"},party2={"Second","Player-3","DRUID"},party3={"Human","Player-4","PRIEST"}}
            function GetNumPartyMembers() return 3 end
            function UnitName(unit) if unit=="target" then return "Enemy" end;return botUnits[unit] and botUnits[unit][1] end
            function UnitGUID(unit) if unit=="target" then return targetGUID end;return botUnits[unit] and botUnits[unit][2] end
            function UnitClass(unit) if unit=="target" then return "Warrior","WARRIOR" end;return botUnits[unit] and botUnits[unit][3],botUnits[unit] and botUnits[unit][3] end
        ''')
        self.pb.ReadRoster(self.pb);self.h.reply('Bot roster: +Botname Mage, +Second Druid')

    def names(self,*names):return self.h.lua.table_from(names)

    def controls(self,*names,id='follow',**args):
        plan=self.pb.PrepareControls(self.pb,self.names(*names),id,self.h.table(**args));self.assertNotIsInstance(plan,tuple,plan);return plan

    def test_who_parses_source_shape_without_promoting_partial_build_or_gear(self):
        row=self.pb.ParseWho(self.pb,WHO);self.assertEqual(row['class'],'mage');self.assertEqual(row.spec,'Fire')
        self.assertEqual(list(row.talents.values()),[20,51,0]);self.assertEqual(row.serverGearValue,232)
        self.assertTrue(row.buildPartial);self.assertFalse(row.fullBuildVerified);self.assertFalse(row.gearRoleVerified)
        zero=self.pb.ParseWho(self.pb,WHO.replace('0020','000').replace('/51/0','/0/0'))
        self.assertFalse(zero.buildPartial)
        for text in [WHO.replace('Mage','Monk'),WHO.replace('/51/0','/72/0'),WHO.replace('0080','0081'),'x'*4097,'playing with Tester']:
            self.assertIsNone(self.pb.ParseWho(self.pb,text))

    def test_who_requires_exact_sender_current_guid_class_and_pending_query(self):
        self.assertTrue(self.pb.Observe(self.pb,'Botname','who'))
        self.pb.ReceiveObservation(self.pb,WHO,'Human');self.assertIsNotNone(self.pb.query)
        self.pb.ReceiveObservation(self.pb,WHO.replace('Mage','Priest'),'Botname');self.assertIsNotNone(self.pb.query)
        self.pb.ReceiveObservation(self.pb,WHO,'Botname-TestRealm');self.assertIsNone(self.pb.query)
        self.assertEqual(self.pb.observations.Botname.who.guid,'Player-2')
        self.assertEqual(self.pb.observations.Botname.who.correlation,'legacy_without_request_id')
        self.pb.ReceiveObservation(self.pb,WHO.replace('232','999'),'Botname')
        self.assertEqual(self.pb.observations.Botname.who.serverGearValue,232)

    def test_changed_guid_timeout_and_profile_invalidation_drop_observations(self):
        self.pb.Observe(self.pb,'Botname','who');self.h.lua.globals().botUnits.party1[2]='Replacement'
        self.pb.ReceiveObservation(self.pb,WHO,'Botname');self.assertIsNone(self.pb.observations.Botname)
        self.h.lua.globals().clock=5;self.pb.BotTick(self.pb);self.assertIsNone(self.pb.query)
        self.pb.ReceiveObservation(self.pb,WHO,'Botname');self.assertIsNone(self.pb.observations.Botname)
        self.h.lua.globals().clock=30;self.pb.Observe(self.pb,'Botname','who');self.pb.InvalidateObservations(self.pb)
        self.pb.ReceiveObservation(self.pb,WHO,'Botname');self.assertIsNone(self.pb.observations.Botname)
        self.assertIsNone(self.pb.botDriver.GetScript(self.pb.botDriver,'OnUpdate'))

    def test_strategy_queries_are_engine_specific_requests_with_unverified_legacy_reply(self):
        self.pb.Observe(self.pb,'Botname','co');self.assertEqual(self.h.lua.globals().chat[1][1],'co ?')
        self.pb.ReceiveObservation(self.pb,'Strategies: fire, ranged, flee','Botname')
        row=self.pb.observations.Botname.co;self.assertFalse(row.engineVerified)
        self.assertEqual(list(row.strategies.values()),['fire','ranged','flee']);self.assertIsNone(self.pb.observations.Botname.nc)
        self.assertEqual(self.pb.Observe(self.pb,'Botname','co')[1],'bot_query_cooldown')
        self.h.lua.globals().clock=.5;self.pb.Observe(self.pb,'Botname','nc');self.assertEqual(self.h.lua.globals().chat[2][1],'nc ?')
        self.pb.ReceiveObservation(self.pb,'Strategies: ','Botname');self.assertEqual(len(self.pb.observations.Botname.nc.strategies),0)
        self.assertIsNone(self.pb.ParseStrategies(self.pb,'Strategies: +attack'))

    def test_who_query_is_readonly_and_world_observation_does_not_authorize_control(self):
        self.h.lua.globals().targetGUID='World-Enemy'
        self.assertTrue(self.pb.Observe(self.pb,'Enemy','who'));self.assertEqual(self.h.lua.globals().chat[1][4],'Enemy')
        self.assertEqual(self.pb.PrepareControls(self.pb,self.names('Enemy'),'follow',self.h.table())[1],'bot_roster_stale')
        self.assertIsNone(self.pb.observations.Enemy)

    def test_structured_strategy_and_item_fields_reject_command_injection(self):
        command=self.pb.ControlCommand(self.pb,'strategy',self.h.table(engine='co',change='add',strategy='tank assist'))
        self.assertEqual(command,'co +tank assist')
        for value in ['tank,?','tank\nleave','+tank','tank;leave','tank|r']:
            self.assertEqual(self.pb.ControlCommand(self.pb,'strategy',self.h.table(engine='nc',change='remove',strategy=value))[1],'invalid_bot_command')
        self.assertEqual(self.pb.ControlCommand(self.pb,'strategy',self.h.table(engine='reaction',change='add',strategy='tank'))[1],'invalid_bot_command')
        item=self.pb.ControlCommand(self.pb,'equip',self.h.table(item=12345))
        self.assertTrue(item.startswith('e |Hitem:12345:'));self.assertIn('|h[Item 12345]|h',item)
        self.assertEqual(self.pb.ControlCommand(self.pb,'equip',self.h.table(item='1\nleave'))[1],'invalid_item')
        self.assertTrue(self.pb.ControlCommand(self.pb,'cast',self.h.table(spell=123)).startswith('cast |Hspell:123|h'))

    def test_frozen_multi_bot_control_excludes_humans_and_sends_one_per_half_second(self):
        self.assertEqual(self.pb.PrepareControls(self.pb,self.names('Human'),'follow',self.h.table())[1],'bot_roster_stale')
        plan=self.controls('Botname','Second','Botname');self.assertEqual(len(plan.rows),2)
        self.pb.RunControls(self.pb,plan);self.assertEqual(len(self.h.lua.globals().chat),1)
        self.h.lua.globals().clock=.49;self.pb.BotTick(self.pb);self.assertEqual(len(self.h.lua.globals().chat),1)
        self.h.lua.globals().clock=.5;self.pb.BotTick(self.pb);self.assertEqual(len(self.h.lua.globals().chat),2)
        self.assertEqual(plan.state,'dispatched');self.assertEqual(plan.results[1].state,'sent')
        self.assertIsNone(self.pb.botDriver.GetScript(self.pb.botDriver,'OnUpdate'))

    def test_stop_cancels_only_unsent_bot_control_steps(self):
        plan=self.controls('Botname','Second');self.pb.RunControls(self.pb,plan);self.pb.StopControls(self.pb)
        self.h.lua.globals().clock=2;self.pb.BotTick(self.pb)
        self.assertEqual(len(self.h.lua.globals().chat),1);self.assertEqual(plan.state,'stopped')

    def test_group_change_or_target_change_blocks_remaining_control(self):
        plan=self.controls('Botname','Second');self.pb.RunControls(self.pb,plan)
        self.h.lua.globals().botUnits.party2[2]='NewGUID';self.h.lua.globals().clock=.5;self.pb.BotTick(self.pb)
        self.assertEqual(len(self.h.lua.globals().chat),1);self.assertEqual(plan.state,'stopped')
        attack=self.controls('Botname',id='attack');self.h.lua.globals().targetGUID='Changed'
        self.pb.RunControls(self.pb,attack);self.assertEqual(len(self.h.lua.globals().chat),1)
        self.assertEqual(attack.results[1].state,'stale_target')

    def test_attack_never_queues_a_group_burst_or_missing_native_target(self):
        self.assertEqual(self.pb.PrepareControls(self.pb,self.names('Botname','Second'),'attack',self.h.table())[1],'bot_attack_target')
        self.h.lua.globals().targetGUID=None
        self.assertEqual(self.pb.PrepareControls(self.pb,self.names('Botname'),'force_attack',self.h.table())[1],'bot_attack_target')

    def test_fresh_other_master_blocks_control_but_expired_observation_is_unknown(self):
        self.pb.Observe(self.pb,'Botname','who');self.pb.ReceiveObservation(self.pb,WHO.replace('playing with Tester','playing with Other'),'Botname')
        self.h.lua.globals().clock=.5;plan=self.controls('Botname');self.pb.RunControls(self.pb,plan)
        self.assertEqual(plan.results[1].state,'bot_other_master');self.assertEqual(len(self.h.lua.globals().chat),1)
        self.h.lua.globals().clock=31;self.pb.ReadRoster(self.pb);self.h.reply('Bot roster: +Botname Mage, +Second Druid')
        plan=self.controls('Botname');self.pb.RunControls(self.pb,plan);self.assertEqual(plan.results[1].state,'sent')

    def test_mutated_expired_or_reused_control_plan_is_rejected(self):
        plan=self.controls('Botname');plan.command='destroy all'
        self.assertEqual(self.pb.RunControls(self.pb,plan)[1],'team_plan_changed')
        plan=self.controls('Botname');self.h.lua.globals().clock=30.001
        self.assertEqual(self.pb.RunControls(self.pb,plan)[1],'team_plan_changed')
        self.h.lua.globals().clock=0;plan=self.controls('Botname');self.pb.RunControls(self.pb,plan)
        self.assertEqual(self.pb.RunControls(self.pb,plan)[1],'team_plan_changed')

    def test_disabled_module_and_future_saved_schema_never_send_controls(self):
        plan=self.controls('Botname');self.r.db.modules.playerbots=False;self.pb.RunControls(self.pb,plan)
        self.assertEqual(len(self.h.lua.globals().chat),0)
        self.r.db.modules.playerbots=True;self.r.readOnly=True
        self.assertEqual(self.pb.RunControls(self.pb,self.controls('Botname'))[1],'readonly')

    def test_observation_callback_keeps_focused_input_and_never_rerenders_page(self):
        self.r.Open(self.r,'playerbots');self.r.window.name.edit.SetText(self.r.window.name.edit,'Botname');self.r.Navigate(self.r,'bots','detail')
        self.r.window.name.edit.SetFocus(self.r.window.name.edit);count=len(self.r.Widgets.active)
        self.pb.Observe(self.pb,'Botname','who');self.pb.ReceiveObservation(self.pb,WHO,'Botname')
        self.assertTrue(self.r.window.name.edit.HasFocus(self.r.window.name.edit));self.assertEqual(len(self.r.Widgets.active),count)
        self.assertIn('232',self.r.window.botSummary.text.GetText(self.r.window.botSummary.text))

    def test_observation_cache_is_bounded_and_request_capacity_does_not_send(self):
        self.h.lua.execute('''
            oldUnitName=UnitName;oldUnitClass=UnitClass
            function UnitName(unit) if unit=="target" then return worldName end;return oldUnitName(unit) end
            function UnitClass(unit) if unit=="target" then return "Mage","MAGE" end;return oldUnitClass(unit) end
        ''')
        for i in range(65):
            name='World'+chr(65+i//26)+chr(65+i%26)
            self.h.lua.globals().worldName=name;self.h.lua.globals().targetGUID='Other-'+str(i);self.h.lua.globals().clock=i*31
            self.assertTrue(self.pb.Observe(self.pb,name,'who'));self.pb.ReceiveObservation(self.pb,WHO,name)
        self.assertEqual(len(list(self.pb.observations.keys())),64);self.assertIsNone(self.pb.observations.WorldAA)
        self.h.lua.execute('local at=GetTime();for i=1,128 do ElvUI[1].moduleMap.Mortoizes_RealmTools.modules.playerbots.queryTimes["key"..i]=at end')
        count=len(self.h.lua.globals().chat);self.h.lua.globals().clock+=1
        self.assertEqual(self.pb.Observe(self.pb,'Second','who')[1],'bot_cache_full');self.assertEqual(len(self.h.lua.globals().chat),count)
