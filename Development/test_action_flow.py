"""Cold-login UI events and the real addon broker; native rendering remains external."""
import os
import unittest
from harness import Harness


class ActionFlowTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt
        self.h.lua.execute('messages={};DEFAULT_CHAT_FRAME.AddMessage=function(_,s) messages[#messages+1]=s end')

    def click(self,button):
        button.GetScript(button,'OnClick')(button,'LeftButton')

    def control(self,key):
        label=self.r.Text(self.r,key)
        return next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.GetText(f)==label)

    def receive(self,kind,body=''):
        driver=self.r.Broker.driver;counter=self.r.Broker.active.counter
        driver.GetScript(driver,'OnEvent')(driver,'CHAT_MSG_ADDON','AzerothCore',kind+counter+body,'WHISPER','Tester')

    def reply(self,body='',success=True):
        self.receive('a')
        if body:self.receive('m',body)
        self.receive('o' if success else 'f')

    def discover(self):
        self.r.Open(self.r,'quick')
        self.assertEqual(len(self.h.lua.globals().sent),0)
        self.click(self.r.window.connectControl)
        self.assertEqual(self.r.Broker.active.action,'connection.ping')
        self.receive('a')
        for action,body in [('dm.status','=== Dungeon Master Status ==='),('bots.list','Bot roster: +Botname Mage, -Offline Priest'),('ff.profiles','FastForward levels: 60 70 80'),('treasure.discover','.treasure list basic/rare/epic')]:
            self.assertEqual(self.r.Broker.active.action,action)
            self.reply(body)
        self.assertIsNone(self.r.Broker.active)
        self.assertEqual(self.r.runtime.connection,'present')
        self.assertFalse(self.r.window.connectControl.disabled)
        self.assertEqual(len(self.h.lua.globals().sent),5)

    def test_cold_connection_button_discovers_all_modules_without_mutation(self):
        self.discover()
        for name in ['playerbots','fastforward','dungeonmaster','treasure']:
            self.assertEqual(self.r.modules[name].presence,'present')
        self.assertTrue(self.r.modules.playerbots.records.Botname.online)
        self.assertEqual(self.r.window.connectControl.GetText(self.r.window.connectControl),self.r.Text(self.r,'flow_connected'))
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,'OnUpdate'))

    def test_cold_action_starts_one_discovery_and_requires_new_click_and_review(self):
        self.r.Open(self.r,'quick');self.click(self.control('revive'))
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.assertEqual(self.r.Broker.active.action,'connection.ping')
        self.assertIn('Nem történt módosítás',self.r.runtime.uiError)
        self.click(self.control('revive'));self.assertEqual(len(self.h.lua.globals().sent),1)
        self.receive('a')
        while self.r.Broker.active:self.reply('',False)
        self.assertEqual(len(self.h.lua.globals().sent),5)
        self.assertIsNone(self.r.reviewOperation)
        self.click(self.control('revive'));self.assertTrue(self.r.window.review.IsShown(self.r.window.review))
        self.assertEqual(len(self.h.lua.globals().sent),5)
        self.click(self.r.window.review.send)
        self.assertEqual(self.h.lua.globals().sent[6][2][5:],'revive Tester')
        self.reply('Revived Tester')
        self.assertEqual(self.r.runtime.lastOperation.state,'handler_complete')

    def test_cold_gm_read_and_mutation_callbacks_send_exact_commands_and_show_result(self):
        self.discover();self.r.Navigate(self.r,'gm','quick')
        self.click(self.control('pinfo'));self.click(self.r.window.review.send)
        self.assertEqual(self.h.lua.globals().sent[6][2][5:],'pinfo Tester')
        self.reply('Player: Tester / Level 80')
        self.assertTrue(self.r.window.review.IsShown(self.r.window.review))
        self.assertIn('Player: Tester / Level 80',self.r.window.review.text.GetText(self.r.window.review.text))
        self.assertFalse(self.r.window.review.send.IsShown(self.r.window.review.send))
        self.click(self.r.window.review.cancel)
        self.click(self.control('summon'));self.click(self.r.window.review.send)
        self.assertEqual(self.h.lua.globals().sent[7][2][5:],'summon Tester')
        self.reply('Summoned Tester')
        self.click(self.r.window.resultControl)
        self.assertIn('Summoned Tester',self.r.window.review.text.GetText(self.r.window.review.text))

    def test_unconnected_execute_returns_error_without_queue_or_implicit_background_probe(self):
        op=self.h.build('gm.level',name='Tester',value=80)
        result=self.r.Execute(self.r,op)
        self.assertEqual(result,(None,'connection_unknown'))
        self.assertEqual(len(self.h.lua.globals().sent),0);self.assertEqual(len(self.r.Broker.queue),0)
        self.assertIsNone(op.state)

    def test_timeout_is_visible_and_retry_is_manual_without_replaying_mutation(self):
        self.r.Open(self.r,'quick');self.click(self.control('revive'))
        self.h.lua.globals().clock=5;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.runtime.lastOperation.state,'timeout')
        self.assertTrue(self.r.window.resultControl.IsShown(self.r.window.resultControl))
        self.click(self.r.window.resultControl)
        self.assertIn(self.r.Text(self.r,'timeout'),self.r.window.review.text.GetText(self.r.window.review.text))
        self.click(self.r.window.review.cancel);self.click(self.control('revive'))
        self.assertEqual(len(self.h.lua.globals().sent),1)
        self.click(self.r.window.connectControl);self.assertEqual(len(self.h.lua.globals().sent),2)
        self.assertEqual(self.r.Broker.active.action,'connection.ping')

    def test_denied_read_shows_server_response_and_error_and_no_retry(self):
        self.discover();self.r.Navigate(self.r,'gm','quick')
        self.click(self.control('pinfo'));self.click(self.r.window.review.send)
        self.reply('Permission denied',False)
        self.assertIn('Permission denied',self.r.window.review.text.GetText(self.r.window.review.text))
        self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'handler_failed'))
        self.assertGreater(len(self.h.lua.globals().messages),0)
        self.h.lua.globals().clock=100;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.h.lua.globals().sent),6)

    def test_async_result_preserves_focused_input_and_uses_result_button(self):
        self.discover();self.r.Open(self.r,'items')
        self.r.RunRead(self.r,'gm.lookup_skill',self.h.table(query='Alchemy'))
        self.r.window.name.edit.SetFocus(self.r.window.name.edit)
        self.reply('Alchemy: 171')
        self.assertTrue(self.r.window.name.edit.HasFocus(self.r.window.name.edit))
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.click(self.r.window.resultControl)
        self.assertIn('Alchemy: 171',self.r.window.review.text.GetText(self.r.window.review.text))

    def test_discovered_fastforward_specs_and_dm_read_run_from_real_controls(self):
        self.discover();self.r.Navigate(self.r,'ff','apply')
        self.click(self.control('specs'));self.assertEqual(self.r.Broker.active.command,'ff specs Tester')
        self.reply('paladin: --role heal --spec holy (configured Playerbots PvE template 123)')
        self.assertEqual(self.r.runtime.ffSpecs['class'],'paladin')
        self.assertEqual(self.r.runtime.ffSpecs.entries[1].role,'heal')
        self.assertEqual(self.r.window.ffChoice.options[1][1],'heal/holy')
        self.r.Navigate(self.r,'dm','gm');self.r.runtime.drafts.dungeonmaster.gmTask='global';self.r.Render(self.r)
        self.click(self.control('status'));self.assertEqual(self.r.Broker.active.command,'dm status')
        self.reply('=== Dungeon Master Status ===')
        self.assertIn('Dungeon Master Status',self.r.window.review.text.GetText(self.r.window.review.text))

    def test_disabled_module_is_not_probed_and_blocked_action_never_sends(self):
        self.r.db.modules.fastforward=False;self.r.Open(self.r,'quick');self.click(self.r.window.connectControl);self.receive('a')
        while self.r.Broker.active:self.reply('',False)
        self.assertEqual(len(self.h.lua.globals().sent),4)
        self.r.Open(self.r,'fastforward');self.click(self.control('specs'))
        self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'disabled'))
        self.assertEqual(len(self.h.lua.globals().sent),4)

    def test_explicit_self_profession_without_target_sends_and_queue_rechecks_target(self):
        self.discover();self.h.lua.globals().targetGUID=None;self.h.lua.globals().targetName=None
        self.r.Open(self.r,'skills');self.r.runtime.targetScope='self'
        d=self.r.runtime.drafts.skills;d.panel='skill';d.value=450;d.maximum=450;self.r.Render(self.r)
        self.click(self.control('skill'));self.assertEqual(self.r.reviewOperation.target.mode,'self_selected')
        self.click(self.r.window.review.send)
        self.assertEqual(self.r.Broker.active.command,'setskill 171 450 450')
        self.reply('Skill set')
        self.r.RunRead(self.r,'gm.pinfo',self.h.table(name='Tester'))
        self.click(self.control('skill'));self.click(self.r.window.review.send)
        self.h.lua.globals().targetGUID='Player-2';self.h.lua.globals().targetName='Other'
        self.reply('Player: Tester')
        self.assertEqual(self.r.runtime.lastOperation.state,'stale_target')
        self.assertEqual(len(self.h.lua.globals().sent),7)

    def test_explicit_self_rejects_other_target_and_default_selected_still_requires_player(self):
        self.h.lua.globals().targetGUID=None
        self.assertEqual(self.h.build('gm.setskill',name='Tester',skill=171,value=450,maximum=450),(None,'select_player'))
        self.h.lua.globals().targetGUID='Player-2';self.h.lua.globals().targetName='Other'
        self.assertEqual(self.h.build('gm.talentpoints',name='Tester',targetScope='self',value=71),(None,'select_self'))
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_sensitive_last_operation_cannot_open_ordinary_result(self):
        self.r.Open(self.r,'quick');op=self.h.table(action='native.account',state='handler_complete',sensitive=True,lines=self.h.lua.table_from(['private']))
        self.r.runtime.lastOperation=op;self.r.RefreshStatus(self.r)
        self.assertFalse(self.r.window.resultControl.IsShown(self.r.window.resultControl))
        self.r.ShowOperationResult(self.r,op);self.assertFalse(self.r.window.review.IsShown(self.r.window.review))

    def test_money_review_sends_exact_amount_only_after_execute(self):
        self.discover();self.r.Open(self.r,'money');self.h.lua.globals().targetGUID=None
        self.r.runtime.targetScope='self';self.r.runtime.drafts.money.gold=10;self.r.Render(self.r)
        self.click(self.control('money_add'))
        self.assertEqual(self.r.reviewOperation.command,'modify money 100000')
        self.assertEqual(len(self.h.lua.globals().sent),5)
        self.click(self.r.window.review.send)
        self.assertEqual(self.h.lua.globals().sent[6][2][5:],'modify money 100000')
        self.reply('You give yourself 10 Gold')
        self.assertEqual(self.r.runtime.lastOperation.state,'handler_complete')

    def test_party_review_execute_starts_one_addclass_then_waits_for_membership(self):
        self.discover();self.r.Navigate(self.r,'bots','team')
        self.click(self.control('preview'))
        self.assertTrue(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(len(self.h.lua.globals().sent),5)
        self.click(self.r.window.review.send)
        command=self.r.Broker.active.command;self.assertTrue(command.startswith('playerbots bot addclass '))
        self.reply('Add class '+command.split()[-1])
        self.assertEqual(self.r.Broker.active.command,'playerbots bot list')
        self.reply('Bot roster: +Botname Mage, -Offline Priest')
        self.assertEqual(self.r.modules.playerbots.teamJob.confirmed,0)
        self.assertEqual(len(self.h.lua.globals().sent),7)

    def test_gm_mode_denied_timeout_and_cold_click_never_claim_success_or_retry(self):
        self.r.Open(self.r,'quick');check=self.r.window.gmCheck.check
        check.SetChecked(check,True);self.click(check)
        self.assertEqual(self.r.Broker.active.action,'connection.ping')
        self.assertFalse(check.GetChecked(check));self.assertIsNone(self.r.runtime.gmMode)
        self.receive('a')
        while self.r.Broker.active:self.reply('',False)
        check.SetChecked(check,True);self.click(check);self.reply('Permission denied',False)
        self.assertFalse(check.GetChecked(check));self.assertIsNone(self.r.runtime.gmMode)
        self.click(self.r.window.review.cancel)
        check.SetChecked(check,True);self.click(check)
        self.h.lua.globals().clock=5;self.r.Broker.Tick(self.r.Broker)
        self.assertFalse(check.GetChecked(check));self.assertIsNone(self.r.runtime.gmMode);self.assertFalse(check.disabled)
        self.assertEqual(len(self.h.lua.globals().sent),7)

    def test_local_send_failure_returns_error_and_immediately_displays_failure(self):
        self.discover();self.r.Navigate(self.r,'gm','quick')
        self.click(self.control('revive'))
        self.h.lua.execute('SendAddonMessage=function() error("transport deliberately unavailable") end')
        self.click(self.r.window.review.send)
        self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'send_failed'))
        self.assertEqual(self.r.runtime.lastOperation.state,'send_failed')
        self.assertIsNone(self.r.Broker.active)

    def test_explicit_self_snapshot_rejects_actor_change_before_dispatch(self):
        self.h.lua.globals().targetGUID=None
        op=self.h.build('gm.talentpoints',targetScope='self',value=71)
        self.assertTrue(self.r.TargetStillValid(self.r,op.target))
        self.h.lua.execute('UnitGUID=function(unit) if unit=="player" then return "Player-2" end end')
        self.assertFalse(self.r.TargetStillValid(self.r,op.target))

    def test_fastforward_ui_preview_then_review_execute_sends_apply_and_tracks_native_job(self):
        from test_fastforward import native_job
        self.discover();self.r.Navigate(self.r,'ff','apply')
        self.click(self.control('specs'));self.reply('paladin: --role heal --spec holy (configured Playerbots PvE template 0)')
        self.click(self.control('preview'));self.assertEqual(self.r.Broker.active.action,'ff.preview')
        self.reply(native_job())
        apply=self.r.window.ffApply;self.assertFalse(apply.disabled)
        self.click(apply);self.assertEqual(len(self.h.lua.globals().sent),7)
        self.assertTrue(self.r.window.review.IsShown(self.r.window.review))
        self.click(self.r.window.review.send)
        self.assertEqual(self.r.Broker.active.action,'ff.apply')
        self.assertIn('--role heal --spec holy',self.r.Broker.active.command)
        key=self.r.runtime.ffSelectedKey;self.reply(native_job('queued',key,17))
        self.assertEqual(self.r.db.ffJobs[key].state,'queued')
        self.assertEqual(len(self.h.lua.globals().sent),8)

    def test_raid10_and_raid25_ui_preview_execute_send_one_class_request(self):
        for size in [10,25]:
            with self.subTest(size=size):
                self.setUp();self.discover();self.r.Navigate(self.r,'bots','team')
                self.click(self.control('Raid '+str(size)))
                self.click(self.control('preview'))
                self.assertEqual(len(self.h.lua.globals().sent),5)
                self.click(self.r.window.review.send)
                self.assertTrue(self.r.Broker.active.command.startswith('playerbots bot addclass '))
                self.assertEqual(self.r.modules.playerbots.teamJob.plan.size,size)
                self.assertEqual(len(self.h.lua.globals().sent),6)

    def test_cold_module_button_starts_discovery_without_replaying_module_request(self):
        self.r.Open(self.r,'fastforward');self.click(self.control('specs'))
        self.assertEqual(self.r.Broker.active.action,'connection.ping')
        self.receive('a')
        while self.r.Broker.active:self.reply('',False)
        self.assertEqual(len(self.h.lua.globals().sent),5)
        self.assertIsNone(self.r.runtime.ffSpecs)

    def test_gm_mode_busy_click_is_reverted_without_queue_and_reset_drops_confirmation(self):
        self.discover();self.r.runtime.gmMode=True;self.r.RunRead(self.r,'gm.pinfo',self.h.table(name='Tester'))
        check=self.r.window.gmCheck.check;check.SetChecked(check,False);self.click(check)
        self.assertEqual(self.r.Broker.active.action,'gm.pinfo');self.assertEqual(len(self.r.Broker.queue),0)
        self.assertTrue(check.GetChecked(check));self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'busy'))
        self.r.Broker.Reset(self.r.Broker)
        self.assertIsNone(self.r.runtime.gmMode);self.assertFalse(check.GetChecked(check))

    def test_skill_server_failure_shows_full_reply_after_review_execute(self):
        self.discover();self.r.Open(self.r,'skills');self.h.lua.globals().targetGUID=None
        self.r.runtime.targetScope='self';d=self.r.runtime.drafts.skills;d.panel='skill';d.value=450;d.maximum=450;self.r.Render(self.r)
        self.click(self.control('skill'));self.click(self.r.window.review.send)
        self.reply('Player does not have skill 171. Learn its profession rank first.',False)
        self.assertTrue(self.r.window.review.IsShown(self.r.window.review))
        self.assertIn('Learn its profession rank first.',self.r.window.review.text.GetText(self.r.window.review.text))
        self.assertEqual(self.r.runtime.lastOperation.state,'handler_failed')
        self.assertEqual(len(self.h.lua.globals().sent),6)

    def test_explicit_self_without_target_builds_selected_handler_snapshot(self):
        self.h.lua.globals().targetGUID=None
        op=self.h.build('gm.setskill',name='Tester',targetScope='self',skill=171,value=450,maximum=450)
        self.assertNotIsInstance(op,tuple)
        self.assertEqual(op.command,'setskill 171 450 450')
        self.assertEqual(op.target.mode,'self_selected');self.assertEqual(op.target.guid,'Player-1')

    def test_gm_mode_future_schema_and_disabled_module_never_probe_or_send(self):
        h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),saved={'schema':99,'gmView':True});r=h.rt;r.Open(r,'quick')
        check=r.window.gmCheck.check;check.SetChecked(check,True);check.GetScript(check,'OnClick')(check,'LeftButton')
        self.assertEqual(len(h.lua.globals().sent),0);self.assertEqual(r.runtime.uiError,r.Text(r,'readonly'))
        self.assertEqual(h.lua.globals().MortoizesRealmToolsDB.schema,99)
        self.r.Open(self.r,'quick');self.r.db.modules.gm=False;check=self.r.window.gmCheck.check
        check.SetChecked(check,True);self.click(check)
        self.assertEqual(len(self.h.lua.globals().sent),0);self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'disabled'))
        self.assertFalse(check.GetChecked(check))
