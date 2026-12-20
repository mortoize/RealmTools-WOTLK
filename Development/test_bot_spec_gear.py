"""Actual addon + actual InspectData API3 producer, original-client primitives modelled."""
import importlib
import json
import os
import unittest
from pathlib import Path
from unittest.mock import patch
from harness import Harness
from group_fixture import install_group

F=json.loads((Path(__file__).parent/'Fixtures/bot-spec-gear.json').read_text(encoding='utf-8'))


class SpecGearContract:
    @classmethod
    def setUpClass(cls):
        if not os.environ.get('REALMTOOLS_INSPECTDATA_CORE'):
            from integration_contracts import prepare_peer
            prepare_peer()

    def setUp(self):
        with patch('harness.LuaRuntime',importlib.import_module('lupa.'+self.backend).LuaRuntime):
            self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'))
        self.r=self.h.rt;self.pb=self.r.modules.playerbots;self.h.connect()
        install_group(self.h,[dict(name='Tester',guid='Player-1',**{'class':'paladin'}),dict(name='Botname',guid='Player-2',**{'class':'paladin'}),dict(name='Human',guid='Player-3',**{'class':'mage'})],raid=True)
        self.h.lua.execute('''
          function GetInstanceInfo() return "Icecrown Citadel","raid",3 end
          function UnitAffectingCombat(unit) return groupCombat==unit end
          function UnitIsDeadOrGhost() return dead==true end
          function UnitIsConnected() return offline~=true end
        ''')
        self.h.lua.execute(Path(os.environ['REALMTOOLS_INSPECTDATA_CORE']).read_text(encoding='utf-8'))
        self.i=self.r.E.InspectData
        self.h.lua.execute('''
          local I=ElvUI[1].InspectData;I.wanted={}
          nativeRecord={guid="Player-2",name="Botname",class="PALADIN",level=80,stamp=100000,activeGroup=1,pointsText="0/53/18",points={0,53,18},ranks="1,2",gear="16=50704",equipment={},gems={},gearComplete=true,talentsComplete=true,captureVerified=true}
          for slot=1,18 do if slot~=4 then nativeRecord.equipment[slot]="item:"..(50700+slot)..":0:0:0:0:0:0:0:0" end end
          I.group={members={["Player-2"]={guid="Player-2",name="Botname",unit="raid2",data=nativeRecord,state="U"}},order={"Player-2"}}
          function NotifyInspect() error("No parallel inspect is permitted") end
        ''')
        self.pb.ReadRoster(self.pb);self.h.reply('Bot roster: +Botname Paladin')
        self.r.Open(self.r,'playerbots');self.r.window.name.edit.SetText(self.r.window.name.edit,'Botname');self.r.Navigate(self.r,'bots','specgear')
        self.before=F['before'];self.after=F['after'];self.pick=F['pick'];self.points=[51,5,15];self.after_ai=F['after_ai'];self.movement=F['follow'];self.gear_item='item:99999:0:0:0:0:0:0:0:0';self.presets=F['presets'];self.rosterLabel='Paladin'

    def tick(self,dt=1.1):
        self.h.lua.globals().clock+=dt;self.pb.BotTick(self.pb)
        if self.r.Broker.active:
            cmd=self.r.Broker.active.command
            if cmd=='playerbots bot list':self.h.reply('Bot roster: +Botname '+self.rosterLabel)
            elif self.r.Broker.active.action.startswith('access.'):
                self.assertTrue(self.h.discovery_reply())

    def start(self,preset='holy pve',limit=''):
        flow=self.pb.StartSpecGear(self.pb,'Botname',preset,limit)
        self.assertNotIsInstance(flow,tuple,flow);self.assertIsNotNone(flow)
        return flow

    def reply(self,text,sender='Botname'):
        self.pb.ReceiveSpecGear(self.pb,text,sender)

    def chat(self):return [row[1] for _,row in self.h.lua.globals().chat.items()]

    def answer(self,flow):
        w=flow.wait
        if not w:return
        kind=w.kind;cmd=self.chat()[-1] if self.chat() else ''
        if kind=='who':self.reply(self.after if flow.talentSent else self.before)
        elif kind=='strategy':self.reply(self.after_ai if flow.stage=='ai' else self.movement if cmd.startswith('nc') else F['before_ai'])
        elif kind=='presets':
            for line in self.presets:self.reply(line)
        elif kind=='pick':self.reply(self.pick)
        elif kind=='gear':self.reply("I'm erasing my gear and regearing from scratch (Epic, up to item level 232).")
        elif kind=='inspect' and w.requested:
            self.h.lua.execute('nativeRecord.stamp=time()')
            if flow.talentSent:
                self.h.lua.globals().nativeRecord.points=self.h.lua.table_from(self.points)
                self.h.lua.globals().nativeRecord.pointsText='/'.join(map(str,self.points))
            if flow.gearSent:self.h.lua.globals().nativeRecord.equipment[16]=self.gear_item

    def drive(self,flow,until=None):
        for _ in range(160):
            if not self.pb.specFlow or until and until(flow):return
            self.tick()
            if not self.pb.specFlow or until and until(flow):return
            self.answer(flow)
        self.fail('flow failed to settle')

    def test_icc_tank_to_healer_actual_inspect_owner_serial_flow(self):
        flow=self.start(limit='232');self.drive(flow)
        self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb))
        commands=self.chat();self.assertEqual(commands.count('talents spec holy pve'),1);self.assertEqual(commands.count('autogear reset 232'),1)
        ai=next(x for x in commands if x.startswith('co -'))
        self.assertIn('-prot',ai);self.assertIn('-ret',ai);self.assertIn('+holy',ai);self.assertIn('+icc',ai)
        self.assertLess(commands.index(ai),commands.index('autogear reset 232'))
        self.assertTrue(flow.gearChanged);self.assertIsNotNone(self.i.foreground)
        self.assertIsNone(self.pb.botDriver.GetScript(self.pb.botDriver,'OnUpdate'))
        self.assertFalse(any(x.startswith(('ff ','dm ','playerbots admin')) for x in commands))

    def test_page_reusable_and_visible_in_raid_without_fastforward(self):
        self.r.modules.fastforward.presence='absent';flow=self.start();self.drive(flow)
        self.assertEqual(flow.state,'observed');self.assertTrue(self.r.PageAvailable(self.r,'bots','specgear'))
        again=self.start('ret pve');self.assertEqual(again.preset,'ret pve');self.pb.StopSpecGear(self.pb,'cancelled')

    def test_offtank_to_dps_and_back_to_tank_use_matching_ai_and_gear(self):
        self.after=F['after'].replace('Holy (51/5/15)','Retribution (5/11/55)');self.points=[5,11,55];self.pick='Picking ret pve';self.after_ai='Strategies: ret, dps assist, icc'
        flow=self.start('ret pve');self.drive(flow);self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb))
        self.after=F['before'];self.points=[0,53,18];self.pick='Picking prot pve';self.after_ai='Strategies: prot, tank assist, icc';self.movement=F['stay'].replace('dps assist','tank assist')
        self.gear_item='item:99998:0:0:0:0:0:0:0:0'
        flow=self.start('prot pve');self.drive(flow);self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb));self.assertIn('stay',self.chat())
        self.assertIn('nc -tank assist,-dps assist,+tank assist',self.chat())

    def test_priest_holy_uses_native_canonical_strategy_name(self):
        self.h.lua.globals().teamUnits.raid2['class']='PRIEST';self.pb.records.Botname['class']='priest'
        record=self.h.lua.globals().nativeRecord;record['class']='PRIEST'
        flow=self.start('holy pve');self.assertEqual(flow.ai,'holy heal')
        self.pb.StopSpecGear(self.pb)

    def test_native_class_role_matrix_including_priest_and_druid(self):
        # Source-reviewed native names. Point totals model the live configuration.
        cases=[('warrior','WARRIOR','Warrior','fury pve','fury','dps',2),
               ('priest','PRIEST','Priest','holy pve','holy heal','healer',2),
               ('priest','PRIEST','Priest','shadow pve','shadow','dps',3),
               ('shaman','SHAMAN','Shaman','resto pve','resto','healer',3),
               ('druid','DRUID','Druid','cat pve','cat','dps',2),
               ('druid','DRUID','Druid','bear pve','bear','tank',2),
               ('druid','DRUID','Druid','resto pve','resto','healer',3),
               ('dk','DEATHKNIGHT','DeathKnight','blood pve','blood','tank',1),
               ('dk','DEATHKNIGHT','DeathKnight','frost pve','frost','dps',2),
               ('mage','MAGE','Mage','frostfire pve','frostfire','dps',2),
               ('hunter','HUNTER','Hunter','mm pve','mm','dps',2),
               ('rogue','ROGUE','Rogue','as pve','assassin','dps',1),
               ('warlock','WARLOCK','Warlock','demo pve','demo','dps',2)]
        for index,(token,native,label,preset,ai,role,tree) in enumerate(cases):
            with self.subTest(preset=preset,token=token):
                self.h.lua.globals().teamUnits.raid2['class']=native
                self.pb.records.Botname['class']=token;self.pb.identity=self.r.Identity(self.r);self.pb.rosterAt=self.h.lua.globals().clock
                self.h.lua.globals().nativeRecord['class']=native
                self.points=[10,10,10];self.points[tree-1]=51
                totals='/'.join(map(str,self.points));self.before=F['before'].replace('Paladin',label);self.after=F['after'].replace('Paladin',label).replace('51/5/15',totals)
                self.pick='Picking '+preset;self.presets=['1. '+preset+' ('+totals.replace('/','-')+')','Total 1 specs found']
                assist='tank assist' if role=='tank' else 'dps assist';self.after_ai='Strategies: '+ai+', '+assist+', icc';self.movement='Strategies: nc, follow, '+assist
                self.gear_item='item:'+str(99990-index)+':0:0:0:0:0:0:0:0'
                self.rosterLabel=label
                flow=self.start(preset);self.drive(flow);self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb));self.assertEqual(flow.ai,ai)

    def test_unverified_native_capture_waits_and_blocks_before_talent(self):
        flow=self.start();self.drive(flow,lambda r:r.wait and r.wait.kind=='inspect' and r.wait.requested)
        self.h.lua.execute('nativeRecord.stamp=time();nativeRecord.captureVerified=false')
        for _ in range(20):self.tick()
        self.assertEqual(flow.state,'stopped');self.assertFalse(flow.talentSent);self.assertFalse(flow.gearSent)

    def test_raid_assignments_and_other_storage_are_never_written(self):
        self.h.lua.execute('function SetPartyAssignment() error("MT/MA assignment must remain owned by the raid") end; foreignSaved={marker=42}')
        flow=self.start();self.drive(flow);self.assertEqual(flow.state,'observed');self.assertEqual(self.h.lua.globals().foreignSaved.marker,42)

    def test_live_name_edit_updates_class_choices_without_refresh_or_losing_focus(self):
        w=self.r.window;w.name.edit.SetFocus(w.name.edit);w.name.edit.SetText(w.name.edit,'Human')
        self.r.RefreshSpecBot(self.r)
        self.assertEqual(len(w.specChoice.options),4);self.assertEqual(w.specChoice.options[1][1],'arcane pve');self.assertTrue(w.name.edit.HasFocus(w.name.edit))
        w.name.edit.SetText(w.name.edit,'Botname');self.r.RefreshSpecBot(self.r);self.assertEqual(w.specChoice.options[1][1],'holy pve')

    def test_owner_replacement_and_absence_stop_then_explicit_new_action_can_recover(self):
        flow=self.start();old=self.i;self.r.E.InspectData=None;self.tick();self.assertEqual(flow.error,'inspect_missing')
        self.r.E.InspectData=old;flow=self.start();self.tick();self.assertEqual(flow.state,'running');self.pb.StopSpecGear(self.pb)

    def test_changed_profile_and_fresh_permission_loss_prevent_mutations(self):
        flow=self.start();self.h.lua.execute('function GetRealmName() return "Other realm" end');self.tick();self.assertEqual(flow.error,'session_changed')

    def test_fresh_permission_revocation_stops_even_while_waiting(self):
        flow=self.start();self.tick();self.pb.access.ownAccess=False;self.tick()
        self.assertEqual(flow.error,'r12_no_permission');self.assertFalse(flow.talentSent)

    def test_expired_permissions_renew_only_reads_then_resume_original_bot(self):
        self.r.Access.ttl=30;flow=self.start();self.tick();self.reply(F['before']);self.tick(31)
        self.assertTrue(flow.renewing);self.assertFalse(flow.talentSent)
        for _ in range(60):
            if self.r.Broker.active:self.assertTrue(self.h.discovery_reply())
            self.r.Broker.Tick(self.r.Broker)
            if not self.r.Broker.active and len(self.r.Broker.queue)==0:break
        self.assertFalse(flow.renewing);self.assertEqual(flow.state,'running');self.tick()
        self.assertFalse(any(c.startswith('talents spec holy') or c.startswith('autogear') for c in self.chat()))

    def test_real_thirty_second_permissions_complete_with_readonly_renewal(self):
        self.r.Access.ttl=30;flow=self.start();self.drive(flow)
        self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb))
        wire=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertTrue(any(c.startswith('help playerbots') for c in wire));self.assertIn('playerbots access status --format json',wire)
        self.assertEqual(self.chat().count('autogear reset'),1)

    def test_reload_has_no_saved_mutation_to_replay(self):
        flow=self.start();self.drive(flow,lambda r:r.talentSent)
        self.assertIsNone(self.r.db.specFlow);self.assertIsNone(self.r.accountDB.specFlow)
        with patch('harness.LuaRuntime',importlib.import_module('lupa.'+self.backend).LuaRuntime):fresh=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'))
        self.assertIsNone(fresh.rt.modules.playerbots.specFlow);self.assertEqual(len(fresh.lua.globals().chat),0)

    def test_preflight_human_missing_owner_combat_offline_and_dead_do_not_mutate(self):
        self.assertEqual(self.pb.StartSpecGear(self.pb,'Human','fire pve','')[1],'bot_roster_stale')
        for var in ['combat','dead','offline']:
            with self.subTest(var=var):
                self.h.lua.globals()[var]=True;result=self.pb.StartSpecGear(self.pb,'Botname','holy pve','');self.assertIsInstance(result,tuple);self.h.lua.globals()[var]=False
        self.r.E.InspectData=None;self.assertEqual(self.pb.StartSpecGear(self.pb,'Botname','holy pve','')[1],'inspect_missing');self.assertEqual(self.chat(),[])

    def test_wrong_master_blocks_before_talent(self):
        flow=self.start();self.tick();self.reply(F['before'].replace('Tester','Other'))
        self.assertEqual(flow.error,'spec_who_mismatch');self.assertFalse(flow.talentSent)

    def test_wrong_sender_unrequested_reply_and_late_reply_never_advance(self):
        flow=self.start();self.reply(F['before']);self.assertEqual(flow.index,1)
        self.tick();self.reply(F['before'],'Human');self.assertEqual(flow.index,1)
        self.tick(12);self.reply(F['before']);self.assertEqual(flow.state,'stopped');self.assertFalse(flow.talentSent)

    def test_missing_preset_and_partial_native_list_stop_before_mutation(self):
        flow=self.start();self.drive(flow,lambda r:r.wait and r.wait.kind=='presets')
        self.reply('1. ret pve (5-11-55)');self.reply('Total 1 specs found')
        self.assertEqual(flow.error,'spec_bad_preset');self.assertFalse(flow.talentSent)

    def test_preset_name_with_wrong_dominant_talent_tree_is_rejected(self):
        flow=self.start();self.drive(flow,lambda r:r.wait and r.wait.kind=='presets')
        self.reply('1. holy pve (0-53-18)');self.reply('Total 1 specs found')
        self.assertEqual(flow.error,'spec_bad_preset');self.assertFalse(flow.talentSent)

    def test_stale_inspect_capture_never_allows_talent_or_reset(self):
        flow=self.start();self.drive(flow,lambda r:r.wait and r.wait.kind=='inspect')
        for _ in range(22):self.tick()
        self.assertEqual(flow.state,'stopped');self.assertFalse(flow.talentSent);self.assertFalse(flow.gearSent)

    def test_pick_ack_without_actual_new_talent_never_reaches_reset(self):
        flow=self.start();self.drive(flow,lambda r:r.talentSent and r.wait and r.wait.kind=='who')
        self.reply(F['before']);self.assertEqual(flow.error,'spec_who_mismatch');self.assertFalse(flow.gearSent)

    def test_matching_whisper_but_wrong_native_talent_blocks_gear(self):
        flow=self.start();self.drive(flow,lambda r:r.talentSent and r.wait and r.wait.kind=='inspect')
        while not flow.wait.requested:self.tick()
        self.h.lua.execute('nativeRecord.stamp=time();nativeRecord.points={0,53,18}')
        self.tick();self.assertEqual(flow.error,'spec_inspect_mismatch');self.assertFalse(flow.gearSent)

    def test_wrong_ai_after_spec_blocks_gear(self):
        flow=self.start();self.drive(flow,lambda r:r.stage=='ai' and r.wait and r.wait.kind=='strategy')
        self.reply('Strategies: prot, icc');self.assertEqual(flow.error,'spec_ai_mismatch');self.assertFalse(flow.gearSent)

    def test_start_announcement_is_not_gear_completion(self):
        flow=self.start();self.drive(flow,lambda r:r.gearSent)
        self.reply(F['gear_start']);self.assertEqual(flow.state,'running')
        self.drive(flow,lambda r:r.gearSent and r.wait and r.wait.kind=='inspect' and r.wait.requested)
        self.tick();self.assertEqual(flow.state,'running')  # An announcement and stale capture are insufficient.
        self.h.lua.execute('nativeRecord.stamp=time()');self.tick()
        self.drive(flow);self.assertEqual(flow.state,'observed');self.assertFalse(flow.gearChanged)

    def test_incomplete_equipment_never_claims_completed(self):
        flow=self.start();self.drive(flow,lambda r:r.gearSent and r.wait and r.wait.kind=='inspect' and r.wait.requested)
        self.h.lua.execute('nativeRecord.stamp=time();nativeRecord.equipment[16]="item:99999:0";nativeRecord.equipment[1]=nil')
        self.tick();self.assertEqual(flow.error,'spec_inspect_mismatch')

    def test_group_combat_interrupts_before_gear(self):
        flow=self.start();self.drive(flow,lambda r:r.talentSent)
        self.h.lua.globals().groupCombat='raid3';self.tick();self.assertEqual(flow.error,'combat');self.assertFalse(flow.gearSent)

    def test_group_guid_owner_and_instance_changes_stop(self):
        flow=self.start();self.tick();self.h.lua.globals().teamUnits.raid2.guid='Replacement';self.tick();self.assertEqual(flow.error,'team_roster_changed')

    def test_stop_close_and_navigation_leave_no_replay(self):
        for action in ['stop','close','navigate']:
            with self.subTest(action=action):
                self.r.Open(self.r,'playerbots');self.r.Navigate(self.r,'bots','specgear');flow=self.start();self.tick();count=len(self.chat())
                if action=='stop':self.pb.StopControls(self.pb)
                elif action=='close':self.r.window.Hide(self.r.window)
                else:self.r.Navigate(self.r,'bots','roster')
                self.tick(20);self.reply(F['before']);self.assertEqual(len(self.chat()),count);self.assertEqual(flow.state,'stopped')

    def test_concurrent_controls_and_injection_rejected(self):
        self.assertEqual(self.pb.StartSpecGear(self.pb,'Botname','holy pve\nleave','')[1],'spec_bad_preset')
        self.assertEqual(self.pb.StartSpecGear(self.pb,'Botname','holy pve','200\nleave')[1],'spec_bad_limit')
        flow=self.start();self.assertEqual(self.pb.Observe(self.pb,'Botname','who')[1],'busy');self.assertEqual(self.pb.Whisper(self.pb,'Botname','follow')[1],'busy')
        self.assertEqual(self.pb.StartSpecGear(self.pb,'Botname','ret pve','')[1],'busy');self.pb.StopSpecGear(self.pb)

    def test_ui_control_uses_class_presets_and_explicit_effect(self):
        d=self.r.runtime.drafts.playerbots;d.botSpec='holy pve';self.r.Render(self.r)
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'spec_apply'))
        button.callback();self.assertIsNotNone(self.pb.specFlow);self.assertEqual(self.chat(),[])
        self.assertIn('reset',self.r.Text(self.r,'spec_boundary'))


class Lua51SpecGearTests(SpecGearContract,unittest.TestCase):backend='lua51'
class LuaJITSpecGearTests(SpecGearContract,unittest.TestCase):backend='luajit21'

if __name__=='__main__':unittest.main()
