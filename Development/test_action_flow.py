"""R8 OnClick flows with client JSON fixtures; models are not native game acceptance."""
import json
import os
import unittest
from pathlib import Path
from harness import Harness
from ff_fixtures import reply_samples as produce


class ActionFlowTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt
        self.h.lua.execute('local original=UnitGUID;UnitGUID=function(unit) if unit=="player" then return "0x000000000000002A" end;return original(unit) end;messages={};DEFAULT_CHAT_FRAME.AddMessage=function(_,s) messages[#messages+1]=s end')
        self.h.lua.globals().targetGUID=None;self.h.lua.globals().targetName=None

    def click(self,button):self.h.lua.globals().HardwareClick(button)
    def control(self,key):
        label=self.r.Text(self.r,key)
        return next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.GetText(f)==label)
    def receive(self,kind,body=''):
        d=self.r.Broker.driver;counter=self.r.Broker.active.counter
        d.GetScript(d,'OnEvent')(d,'CHAT_MSG_ADDON','AzerothCore',kind+counter+body,'WHISPER','Tester')
    def reply(self,body='',success=True):
        self.receive('a')
        if body:self.receive('m',body)
        self.receive('o' if success else 'f')
    def world(self):
        d=self.r.Broker.driver;d.GetScript(d,'OnEvent')(d,'PLAYER_ENTERING_WORLD')
    def drain(self):
        for _ in range(100):
            if self.r.Broker.active is None:break
            self.assertTrue(self.h.discovery_reply())
        self.assertIsNone(self.r.Broker.active)
    def boot(self):
        self.r.Open(self.r,'quick');self.assertEqual(len(self.h.lua.globals().sent),0);self.world();self.drain()
        self.assertEqual(self.r.runtime.connection,'present')
        self.wire_boot=len(self.h.lua.globals().sent)
        self.assertTrue(self.r.Access.Allowed(self.r.Access,'gm.money'))
    def native_job(self,state='queued',guid=42):
        source=json.loads((Path(__file__).parent/'Fixtures/ff-native-blueprints.json').read_text())
        blueprint=next(x['blueprint'] for x in source['blueprints'] if x['class']==2)
        key=self.r.runtime.ffSelectedKey
        return json.dumps(produce('paladin.holy','80',state,key,str(guid),blueprint=blueprint)[0])

    def test_login_discovers_once_without_mutations_and_releases_idle_driver(self):
        self.boot();wire=len(self.h.lua.globals().sent);self.world();self.assertEqual(len(self.h.lua.globals().sent),wire)
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,'OnUpdate'))
        self.assertIsNone(self.r.modules.fastforward.driver.GetScript(self.r.modules.fastforward.driver,'OnUpdate'))
        self.assertIsNone(self.r.actions["gm.tools"]);self.assertIsNone(self.r.actions["gm.self"]);self.assertIsNone(self.r.runtime.gmMode)

    def test_first_gm_click_waits_for_active_ping_then_sends_before_background_probes(self):
        self.h.connect();self.r.Open(self.r,'quick');self.r.Broker.Ping(self.r.Broker);check=self.r.window.gmCheck.check;check.SetChecked(check,True);self.click(check)
        self.assertEqual(len(self.h.lua.globals().sent),1);self.assertTrue(self.r.runtime.gmModePending)
        self.receive('a');self.assertEqual(self.r.Broker.active.command,'gm on')
        self.assertFalse(check.GetChecked(check));self.reply();self.assertTrue(check.GetChecked(check))
        self.assertIsNone(self.r.Broker.active)

    def test_gm_click_without_manual_connection_check_sends_immediately_and_reverts_denial(self):
        self.h.authorize();self.r.Open(self.r,'quick');check=self.r.window.gmCheck.check;check.SetChecked(check,True);self.click(check)
        self.assertEqual(self.r.Broker.active.command,'gm on');self.assertEqual(len(self.h.lua.globals().sent),1)
        self.reply('Permission denied',False);self.assertFalse(check.GetChecked(check));self.assertIsNone(self.r.runtime.gmMode)
        self.assertIn('Permission denied',self.r.window.review.text.GetText(self.r.window.review.text))

    def test_gm_mode_on_off_is_confirmed_only_by_its_server_response(self):
        self.boot();check=self.r.window.gmCheck.check;check.SetChecked(check,True);self.click(check);self.reply()
        self.assertTrue(check.GetChecked(check));check.SetChecked(check,False);self.click(check)
        self.assertEqual(self.r.Broker.active.command,'gm off');self.assertTrue(check.GetChecked(check));self.reply();self.assertFalse(check.GetChecked(check))

    def test_money_uses_original_native_command_without_server_extension(self):
        self.boot();self.r.Open(self.r,'money');self.h.lua.globals().targetGUID=None;self.h.lua.globals().targetNPC=False
        self.r.runtime.targetScope='self';self.r.runtime.drafts.money.gold=10;self.r.Render(self.r)
        self.click(self.control('money_add'))
        self.assertEqual(self.r.Broker.active.command,'guid');self.reply('GUID Full: 0x000000000000002a Type: Player Low: 42')
        self.assertEqual(self.r.Broker.active.command,'modify money 100000')
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(self.h.lua.globals().targetGUID,'0x000000000000002A')
        count=len(self.h.lua.globals().sent);self.click(self.control('money_add'));self.assertEqual(len(self.h.lua.globals().sent),count)
        self.reply('You give yourself 10 Gold');self.assertEqual(self.r.runtime.lastOperation.state,'handler_complete')

    def test_self_skill_failure_shows_full_native_error_without_another_confirmation(self):
        self.boot();self.r.Open(self.r,'skills');self.r.runtime.targetScope='self'
        d=self.r.runtime.drafts.skills;d.panel='other';d.value=450;d.maximum=450;self.r.Render(self.r)
        self.click(self.control('skill'));self.assertEqual(self.r.Broker.active.command,'guid');self.reply('GUID Full: 0x000000000000002a Type: Player Low: 42');self.assertEqual(self.r.Broker.active.command,'setskill 171 450 450')
        self.reply('Exact Skill failure',False)
        self.assertIn('Exact Skill failure',self.r.window.review.text.GetText(self.r.window.review.text))
        self.assertEqual(self.r.runtime.uiError,'Exact Skill failure')

    def test_direct_ff_apply_has_no_preview_or_read_specs_gate_and_follows_native_completion(self):
        self.boot();self.r.Navigate(self.r,'ff','apply')
        d=self.r.runtime.drafts.fastforward;d.build='heal/holy';self.r.UpdateFFForm(self.r)
        self.assertFalse(self.r.window.ffApply.disabled);self.click(self.r.window.ffApply)
        self.assertEqual(self.r.Broker.active.action,'ff.apply');self.assertIn('--role heal --spec holy',self.r.Broker.active.command)
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(len(self.h.lua.globals().sent),self.wire_boot+1)
        self.reply(self.native_job());key=self.r.runtime.ffSelectedKey;self.assertEqual(self.r.accountDB.ffJobs[key].state,'queued')
        ff=self.r.modules.fastforward;self.h.lua.globals().clock=1.1;ff.FlowTick(ff)
        self.assertEqual(self.r.Broker.active.action,'ff.status');self.reply(self.native_job('completed'))
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'completed');self.assertIsNone(ff.driver.GetScript(ff.driver,'OnUpdate'))
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertFalse(any(c.startswith('ff preview ') or c.startswith('ff specs Tester') for c in commands))

    def test_reserve_priest_and_paladin_use_local_class_catalog_and_display_expiry(self):
        self.boot();self.r.Navigate(self.r,'ff','reserve');d=self.r.runtime.drafts.fastforward;d.account='ACCOUNT'
        d['class']='priest';d.build='heal/discipline';self.r.UpdateFFForm(self.r);self.click(self.r.window.ffApply)
        self.assertIn('ff reserve ACCOUNT --class priest',self.r.Broker.active.command)
        self.assertIn('--role heal --spec discipline',self.r.Broker.active.command)
        key=self.r.runtime.ffSelectedKey
        source=json.loads((Path(__file__).parent/'Fixtures/ff-native-blueprints.json').read_text());bp=next(x['blueprint'] for x in source['blueprints'] if x['class']==5)
        body=produce('priest.discipline','80','reserved',key,'0',blueprint=bp)[0];self.reply(json.dumps(body))
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'reserved');self.assertIn(self.r.Text(self.r,'r8_expiry_unknown'),self.r.modules.fastforward.Summary(self.r.modules.fastforward))
        d['class']='paladin';d.build='heal/holy';self.r.UpdateFFForm(self.r);self.click(self.r.window.ffApply)
        self.assertIn('--class paladin',self.r.Broker.active.command)

    def test_selected_player_guard_still_rejects_queue_target_change(self):
        self.boot();self.h.lua.globals().targetName='Tester';self.h.lua.globals().targetGUID='0x000000000000002A'
        self.r.RunRead(self.r,'gm.pinfo',self.h.table(name='Tester'))
        op=self.h.build('gm.setskill',name='Tester',skill=171,value=450,maximum=450);self.r.Execute(self.r,op)
        self.h.lua.globals().targetGUID='Player-2';self.h.lua.globals().targetName='Other'
        self.reply('Player: Tester');self.assertEqual(op.state,'stale_target');self.assertEqual(len(self.h.lua.globals().sent),self.wire_boot+1)

    def test_direct_team_buttons_start_one_class_request_for5_10_25(self):
        for size in [5,10,25]:
            with self.subTest(size=size):
                self.setUp();self.boot();self.h.lua.execute('function GetTalentTabInfo(i) return "Tree", "icon", i==2 and 71 or 0 end');self.r.Navigate(self.r,'bots','team')
                self.click(self.control('Party 5' if size==5 else 'Raid '+str(size)))
                if not os.environ.get('REALMTOOLS_INSPECTDATA_CORE'):
                    from integration_contracts import prepare_peer
                    prepare_peer()
                self.h.lua.execute(Path(os.environ['REALMTOOLS_INSPECTDATA_CORE']).read_text(encoding='utf-8'));self.r.Render(self.r)
                self.click(self.control('simple_build'))
                self.assertEqual(self.r.Broker.active.action,'bots.list');self.reply('Bot roster: ')
                self.assertFalse(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(self.r.modules.playerbots.teamJob.plan.size,size)
                self.assertTrue(self.r.Broker.active.command.startswith('playerbots bot addclass '));self.assertEqual(len(self.h.lua.globals().sent),self.wire_boot+2)

    def test_timeout_and_local_send_failure_never_retry_native_mutation(self):
        self.h.authorize();self.r.Open(self.r,'quick');self.click(self.control('revive'));self.assertEqual(self.r.Broker.active.command,'revive Tester')
        self.h.lua.globals().clock=5;self.r.Broker.Tick(self.r.Broker);self.assertEqual(self.r.runtime.lastOperation.state,'timeout')
        self.h.lua.globals().clock=100;self.r.Broker.Tick(self.r.Broker);self.assertEqual(len(self.h.lua.globals().sent),1)
        self.h.lua.execute('SendAddonMessage=function() error("deliberate transport failure") end')
        self.click(self.r.window.review.cancel);self.r.window.name.edit.SetText(self.r.window.name.edit,'Other');self.click(self.control('summon'))
        self.assertEqual(self.r.runtime.lastOperation.state,'send_failed');self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'send_failed'))

    def test_async_read_preserves_focused_input_and_private_results_remain_separate(self):
        self.boot();self.r.Open(self.r,'items');self.r.RunRead(self.r,'gm.lookup_skill',self.h.table(query='Alchemy'))
        self.r.window.name.edit.SetFocus(self.r.window.name.edit);self.reply('Alchemy: 171')
        self.assertTrue(self.r.window.name.edit.HasFocus(self.r.window.name.edit));self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.click(self.r.window.resultControl);self.assertIn('Alchemy: 171',self.r.window.review.text.GetText(self.r.window.review.text))
        self.click(self.r.window.review.cancel)
        self.r.runtime.lastOperation=self.h.table(action='private',state='handler_complete',sensitive=True,lines=self.h.lua.table_from(['secret']))
        self.r.RefreshStatus(self.r);self.assertFalse(self.r.window.resultControl.IsShown(self.r.window.resultControl))

    def test_stopping_queued_gm_click_releases_pending_checkbox_without_sending(self):
        self.h.connect();self.r.Open(self.r,'quick');self.r.Broker.Ping(self.r.Broker);check=self.r.window.gmCheck.check;check.SetChecked(check,True);self.click(check)
        self.r.Broker.Stop(self.r.Broker);self.assertFalse(self.r.runtime.gmModePending);self.assertFalse(check.disabled)
        self.assertEqual(len(self.h.lua.globals().sent),1);self.receive('a')
        self.assertFalse(any(row[2][5:]=='gm on' for _,row in self.h.lua.globals().sent.items()))
