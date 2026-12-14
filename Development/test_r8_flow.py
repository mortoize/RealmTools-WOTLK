"""Bounded read-only follow-up, frozen user intent and account-scope native status."""
import json
import os
import unittest
from harness import Harness
from test_fastforward import native_job
from test_r8_storage import record


class R8FlowTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.ff=self.r.modules.fastforward
        self.h.connect();self.h.lua.execute('local f=UnitGUID;UnitGUID=function(u) if u=="player" then return "0x000000000000002A" end;return f(u) end')

        self.h.authorize()  # Bind fixture evidence to the final actor GUID.

    def tick(self,now):self.h.lua.globals().clock=now;self.ff.FlowTick(self.ff)
    def args(self):return self.h.table(name='Tester',level=80,gear='pre-raid',role='heal',spec='holy')
    def seed(self,**changes):
        data=record(owner='Test Realm:Other',realm='Test Realm',host='',**changes)
        self.r.accountDB.ffJobs['rt-old']=self.h.lua.table_from(data,recursive=True)
        return self.r.accountDB.ffJobs['rt-old']

    def test_name_lookup_debounces_and_never_replaces_newer_name_selection(self):
        self.r.Open(self.r,'fastforward');field=self.r.window.name.edit
        field.SetText(field,'Firstchar');self.tick(.2);self.assertEqual(len(self.h.lua.globals().sent),0)
        field.SetText(field,'Secondchar');self.tick(.59);self.assertEqual(len(self.h.lua.globals().sent),0)
        self.tick(.71);self.assertEqual(self.r.Broker.active.command,'ff specs Secondchar')
        field.SetText(field,'Thirdchar');self.h.reply('mage: --role dd --spec fire (configured Playerbots PvE template 1)')
        self.assertEqual(len(self.r.window.ffChoice.options),0);self.assertIsNone(self.r.runtime.drafts.fastforward.build)
        self.tick(1.12);self.assertEqual(self.r.Broker.active.command,'ff specs Thirdchar')
        self.h.reply('priest: --role heal --spec holy (configured Playerbots PvE template 0)')
        self.assertEqual(self.r.window.ffChoice['class'],'priest');self.assertEqual(self.r.runtime.drafts.fastforward.build,'heal/discipline')
        self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'))

    def test_failed_or_mixed_lookup_stays_unknown_with_visible_error_and_bounded_cache(self):
        self.r.Open(self.r,'fastforward');self.r.window.name.edit.SetText(self.r.window.name.edit,'Unknownchar');self.tick(.5)
        self.h.reply(['mage: --role dd --spec fire (configured Playerbots PvE template 1)','priest: --role heal --spec holy (configured Playerbots PvE template 0)'])
        self.assertTrue(self.r.window.ffApply.disabled);self.assertIn(self.r.Text(self.r,'r8_class_unknown'),self.r.window.ffChoice.menu.nativeText)
        self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'));self.assertEqual(len(self.h.lua.globals().sent),1)
        for i in range(90):self.ff.RememberClass(self.ff,'Name'+str(i),None,'r8_class_unknown')
        self.assertEqual(len(self.ff.nameOrder),64);self.assertEqual(len(list(self.ff.lookupErrors.keys())),64)

    def test_discovery_retains_one_apply_and_aborts_if_form_changes(self):
        self.r.Open(self.r,'fastforward');self.ff.presence='unknown'
        first=self.ff.SubmitForm(self.ff,'apply',self.args());first=first[0] if isinstance(first,tuple) else first
        second=self.ff.SubmitForm(self.ff,'apply',self.args())
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(first,second));self.assertEqual(len(self.h.lua.globals().sent),1)
        self.r.runtime.inputRevision=(self.r.runtime.inputRevision or 0)+1
        self.h.reply('FastForward levels: 60 70 80')
        self.assertEqual(len(self.r.accountDB.ffJobs),0);self.assertEqual(self.r.Broker.active.action,'ff.catalog')
        self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'r8_action_changed'));self.assertIsNone(self.ff.formPending)

    def test_reload_resumes_only_four_read_watches_and_completed_job_does_not_replay(self):
        for i in range(6):
            data=record('rt-'+str(i),owner='other',realm='Test Realm',host='',created=i)
            self.r.accountDB.ffJobs[data['key']]=self.h.lua.table_from(data,recursive=True)
        self.ff.ResumeTracking(self.ff);self.assertEqual(len(list(self.ff.watches.keys())),4)
        self.assertEqual(len(self.h.lua.globals().sent),0);self.tick(31)
        self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'));self.assertEqual(len(self.h.lua.globals().sent),0)
        entry=self.seed(state='reserved',jobId=17);self.ff.Watch(self.ff,'rt-old');self.tick(32.1)
        self.assertEqual(self.r.Broker.active.command,'ff status rt-old --format json')
        self.h.reply(native_job('completed','rt-old',17,99));self.assertEqual(entry.state,'completed');self.assertEqual(entry.guid,99)
        self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'));self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_queued_watch_stops_after_five_reads_and_disabled_module_sends_nothing(self):
        entry=self.seed(state='queued',jobId=17,guid=42);self.ff.Watch(self.ff,'rt-old')
        for now in [1.1,2.2,4.3,9.4,19.5]:
            self.tick(now);self.assertEqual(self.r.Broker.active.action,'ff.status');self.h.reply(native_job('queued','rt-old',17))
        self.assertEqual(len(self.h.lua.globals().sent),5);self.assertEqual(entry.state,'queued')
        self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'))
        self.ff.Watch(self.ff,'rt-old');self.r.db.modules.fastforward=False;self.tick(21)
        self.assertEqual(len(self.h.lua.globals().sent),5);self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'))

    def test_reservation_countdown_does_not_fabricate_expiry_before_native_status(self):
        entry=self.seed(state='reserved',jobId=17,createdAt=100,expiresAt=3700,serverTime=3699,observed=1700000000)
        self.r.runtime.ffSelectedKey='rt-old';self.h.lua.execute('time=function() return 1700000000 end')
        self.assertIn('0:01',self.ff.Summary(self.ff));self.h.lua.execute('time=function() return 1700000001 end')
        self.assertIn('0:00',self.ff.Summary(self.ff));self.assertEqual(entry.state,'reserved')
        self.r.Run(self.r,'ff.status',self.h.table(key='rt-old'));self.h.reply(native_job('expired','rt-old',17,0,errorCode='RESERVATION_EXPIRED',items=[],talents=[]))
        self.assertEqual(entry.state,'expired');self.assertEqual(entry.errorCode,'RESERVATION_EXPIRED')

    def test_removed_gm_extensions_have_no_registered_action_or_catalog_route(self):
        self.assertIsNone(self.r.actions['gm.tools']);self.assertIsNone(self.r.actions['gm.self'])
        commands={row.command for _,row in self.r.NativeIndex.items()}
        self.assertNotIn('gm tools',commands);self.assertNotIn('gm self',commands)
        op=self.h.build('gm.mode',enabled=True);self.assertEqual(op.command,'gm on')
        self.r.Execute(self.r,op);self.h.reply();self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_own_death_knight_uses_native_class_token_and_direct_apply(self):
        self.h.lua.execute('UnitClass=function() return "Death Knight","DEATHKNIGHT" end')
        self.r.Open(self.r,'fastforward');d=self.r.runtime.drafts.fastforward;d.build='tank/blood';self.r.UpdateFFForm(self.r)
        self.r.window.ffApply.callback();self.assertEqual(self.r.Broker.active.action,'ff.apply')
        self.assertIn('--role tank --spec blood',self.r.Broker.active.command);key=self.r.runtime.ffSelectedKey
        self.h.reply(native_job('completed',key,17,spec='death-knight.blood',role='tank'))
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'completed');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_close_cancels_pending_intent_and_stop_does_not_resume_sent_apply(self):
        self.r.Open(self.r,'fastforward');self.ff.presence='unknown'
        self.ff.SubmitForm(self.ff,'apply',self.args());self.r.window.Hide(self.r.window)
        self.h.reply('FastForward levels: 60 70 80')
        self.assertEqual(len(self.r.accountDB.ffJobs),0);self.h.reply('paladin: --role heal --spec holy (configured Playerbots PvE template 0)')
        self.r.Open(self.r,'fastforward');self.r.window.ffApply.callback();key=self.r.runtime.ffSelectedKey
        self.r.Broker.Stop(self.r.Broker);self.h.reply(native_job('queued',key,17));self.tick(2)
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'queued');self.assertIsNone(self.r.Broker.active)
        self.assertIsNone(self.ff.driver.GetScript(self.ff.driver,'OnUpdate'))
