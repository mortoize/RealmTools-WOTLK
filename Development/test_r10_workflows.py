"""R10 user-visible regressions; native primitives and glyph metrics are models."""
import json
import os
import unittest
from harness import Harness
from integration_contracts import prepare_peer
from test_ff_management import job,listing,reply_pages


class R10WorkflowTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):prepare_peer()
    def setUp(self):self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect();self.ff=self.r.modules.fastforward
    def reply(self,data=None,final='o'):
        if data is None:self.h.reply('',final=final)
        else:reply_pages(self.h,data,final)
    def control(self,key):return next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.GetText(f)==self.r.Text(self.r,key))
    def open_jobs(self):
        self.r.Open(self.r,'fastforward');self.r.Navigate(self.r,'ff','jobs')
        self.assertEqual(self.r.Broker.active.command,'ff list --format json --limit 1')
    def selected(self,**changes):
        self.r.Open(self.r,'fastforward');self.r.runtime.drafts.fastforward.mode='jobs';self.r.uiPage='jobs';self.r.runtime.drafts.fastforward.serverDetail=True
        self.ff.ReadServerStatus(self.ff,17);self.reply(job(**changes))

    def test_ff_action_rows_align_for_both_modes_and_profile_fonts(self):
        for font in [13,16,20]:
            for mode in ['apply','reserve']:
                with self.subTest(font=font,mode=mode):
                    self.r.E.db.general.fontSize=font;self.r.Open(self.r,'fastforward');self.r.Navigate(self.r,'ff',mode)
                    apply=self.r.window.ffApply;spec=self.r.window.ffChoice
                    self.assertLess(apply.anchor[5],spec.anchor[5]-spec.GetHeight(spec))
                    if mode=='apply':
                        plan=self.control('r8_optional_plan');self.assertEqual(apply.anchor[5],plan.anchor[5]);self.assertEqual(apply.GetHeight(apply),plan.GetHeight(plan))
                    self.assertIsNone(self.r.window.GetScript(self.r.window,'OnUpdate'))
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_result_dialog_fits_short_content_and_caps_long_wrapped_results(self):
        self.r.Open(self.r,'quick');self.r.ShowDetails(self.r,'Summon\n\nYou cannot teleport self to self!')
        modal=self.r.window.review;short=modal.GetHeight(modal)
        self.assertLess(short,180);self.assertFalse(modal.scroll.ScrollBar.IsShown(modal.scroll.ScrollBar))
        self.assertEqual(modal.cancel.GetText(modal.cancel),self.r.Text(self.r,'r10_close'))
        self.r.ShowDetails(self.r,'Long result\n'+'word '*3000)
        self.assertLessEqual(modal.GetHeight(modal),self.r.window.GetHeight(self.r.window)-32)
        self.assertGreater(modal.GetHeight(modal),short);self.assertTrue(modal.scroll.ScrollBar.IsShown(modal.scroll.ScrollBar))
        self.r.E.db.general.fontSize=20;self.r.SizeResult(self.r);self.assertEqual(modal.text.font[2],20)
        self.assertLessEqual(modal.GetWidth(modal),self.r.window.GetWidth(self.r.window)-32)

    def test_scoped_errors_and_late_results_do_not_leak_between_workspaces(self):
        self.r.Open(self.r,'quick');self.r.RunRead(self.r,'gm.pinfo',self.h.table(name='Other'))
        self.r.Navigate(self.r,'ff','apply');self.h.reply('Old GM failure','f')
        self.assertIsNone(self.r.runtime.uiError);self.assertNotIn('Old GM failure',self.r.window.status.GetText(self.r.window.status))
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(self.r.runtime.lastOperation.lines[1],'Old GM failure')
        self.r.ShowError(self.r,'A local FF error');self.r.Navigate(self.r,'gm','catalog')
        self.assertIsNone(self.r.runtime.uiError);self.assertNotIn('A local FF error',self.r.window.status.GetText(self.r.window.status))
        count=len(self.h.lua.globals().sent);self.r.Render(self.r);self.assertEqual(len(self.h.lua.globals().sent),count)

    def test_native_form_and_profession_subtab_results_keep_their_own_context(self):
        self.r.Open(self.r,'catalog');self.r.OpenNative(self.r,self.r.Native.byCommand['lookup skill'])
        self.r.RunRead(self.r,'gm.lookup_skill',self.h.table(query='Alchemy'))
        self.r.OpenNative(self.r,self.r.Native.byCommand['lookup spell']);self.h.reply('Old form failure','f')
        self.assertIsNone(self.r.runtime.uiError);self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.r.Open(self.r,'skills');self.r.RunRead(self.r,'gm.lookup_skill',self.h.table(query='Alchemy'))
        self.r.runtime.drafts.skills.panel='recipes';self.r.Render(self.r);self.h.reply('Old profession tab failure','f')
        self.assertIsNone(self.r.runtime.uiError);self.assertFalse(self.r.window.review.IsShown(self.r.window.review))

    def test_self_teleport_is_rejected_locally_but_other_targets_and_self_tools_work(self):
        for action in ['gm.summon','gm.appear']:
            error=self.h.build(action,name='tester');self.assertEqual(error,(None,'r10_self_teleport'))
            other=self.h.build(action,name='Other');self.assertEqual(other.command,action[3:]+' Other')
        self.r.Open(self.r,'quick');self.assertTrue(self.control('summon').disabled);self.assertTrue(self.control('appear').disabled)
        self.assertEqual(self.h.build('gm.pinfo',name='Tester').command,'pinfo Tester');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_jobs_auto_read_all_once_and_filter_whole_server_pages(self):
        self.open_jobs();self.reply(listing([job(19,state='completed'),job(17,state='expired')]))
        cache=self.ff.ServerCache(self.ff);self.assertEqual(cache.total,2);self.assertEqual(len(cache.rows),2)
        self.r.Render(self.r);self.r.Render(self.r);self.assertEqual(len(self.h.lua.globals().sent),2)
        d=self.r.runtime.drafts.fastforward;d.serverFilters.character='Other';self.control('r9_refresh').callback()
        self.assertEqual(self.r.Broker.active.command,'ff list --format json --limit 1 --character Other')
        self.reply(listing([]));self.assertEqual(len(cache.rows),0);self.assertEqual(cache.filters.character,'Other')
        self.assertFalse(any(f.GetText(f)==self.r.Text(self.r,'r9_local_jobs') for _,f in self.r.Widgets.active.items() if f.kind=='button'))

    def test_management_refreshes_stale_status_then_sends_once(self):
        self.selected();self.h.lua.globals().clock=31
        self.ff.ManageServer(self.ff,'cancel');self.assertEqual(self.r.Broker.active.command,'ff status --job-id 17 --format json')
        self.ff.ManageServer(self.ff,'cancel');self.assertEqual(len(self.h.lua.globals().sent),2)
        self.reply(job(revision=4));self.assertTrue(self.r.Broker.active.command.startswith('ff cancel --job-id 17 --operation-id '))
        operation=self.ff.ServerCache(self.ff).mutation;self.reply(job(state='cancelled',revision=5,operationId=operation))
        self.assertEqual(len(self.h.lua.globals().sent),3);self.assertEqual(self.ff.ServerCache(self.ff).detail.status,'cancelled')

    def test_management_denial_navigation_change_and_timeout_never_send_or_replay(self):
        for reason in ['denied','navigate','timeout']:
            with self.subTest(reason=reason):
                self.setUp();self.selected();self.h.lua.globals().clock=31;self.ff.ManageServer(self.ff,'cancel')
                if reason=='navigate':self.r.Navigate(self.r,'gm','quick');self.reply(job())
                elif reason=='denied':self.reply(job(canCancel=False,state='completed'))
                else:self.h.lua.globals().clock=37;self.r.Broker.Tick(self.r.Broker)
                self.assertEqual(len(self.h.lua.globals().sent),2);self.assertIsNone(self.r.Broker.active)
                self.assertIsNone(self.ff.ServerCache(self.ff).actionIntent)

    def test_ff_native_errors_and_invalid_payloads_keep_actionable_diagnostics(self):
        args=self.h.table(name='Tester',level=80,gear='pre-raid',role='heal',spec='holy')
        self.r.Open(self.r,'fastforward');self.r.Run(self.r,'ff.apply',args)
        self.h.reply('Native parser rejected this exact argument','f');op=self.r.runtime.lastOperation
        self.assertEqual(op.businessError,'Native parser rejected this exact argument')
        self.r.OperationFeedback(self.r,op,'fastforward',False)
        self.assertIn('Native parser rejected',self.r.window.review.text.GetText(self.r.window.review.text))
        self.setUp();self.r.Open(self.r,'fastforward');args=self.h.table(name='Tester',level=80,gear='pre-raid',role='heal',spec='holy')
        self.r.Run(self.r,'ff.apply',args);self.h.reply('not JSON')
        self.assertEqual(self.r.runtime.lastOperation.businessError,self.r.Text(self.r,'r10_invalid_reply'))

    def test_ff_latest_filter_wins_without_polling_or_adopting_server_jobs(self):
        self.open_jobs();self.ff.ReadServerList(self.ff,self.h.table(state='all',character='Other'))
        self.ff.ReadServerList(self.ff,self.h.table(state='failed',character='Tester'))
        self.reply(listing([job()]))
        self.assertEqual(self.r.Broker.active.command,'ff list --format json --limit 1 --state failed --character Tester')
        self.reply(listing([job(state='failed')]))
        self.assertEqual(self.ff.ServerCache(self.ff).filters.character,'Tester');self.assertEqual(len(self.h.lua.globals().sent),2)
        self.assertTrue(self.r.accountDB.ffJobs is None or len(self.r.accountDB.ffJobs)==0)
        self.h.lua.globals().clock=100;self.r.Render(self.r);self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_expired_permanent_policy_job_stays_expired_and_buttons_follow_native_flags(self):
        self.selected(state='expired',neverExpires=True,canCancel=False,canRetry=False,canRestore=True)
        labels=[f.text.GetText(f.text) for _,f in self.r.Widgets.active.items() if f.kind=='label']
        self.assertTrue(any(self.r.Text(self.r,'r10_old_expired') in t for t in labels))
        self.assertFalse(any(self.r.Text(self.r,'r9_permanent') in t for t in labels))
        self.assertFalse(any(f.kind=='button' and f.GetText(f)==self.r.Text(self.r,'r9_cancel') for _,f in self.r.Widgets.active.items()));self.assertFalse(self.control('r9_restore').disabled)

    def test_unconfirmed_request_reconciles_exact_record_and_forget_stays_local(self):
        self.r.Open(self.r,'fastforward');args=self.h.table(name='Tester',level=80,gear='pre-raid',role='heal',spec='holy')
        self.r.Run(self.r,'ff.apply',args);self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        key=self.r.runtime.ffSelectedKey;self.r.Navigate(self.r,'ff','jobs');self.reply(listing([]))
        b=next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and self.r.Text(self.r,'r10_reconcile') in f.GetText(f))
        b.callback();self.assertEqual(self.r.Broker.active.command,'ff status '+key+' --format json')
        self.reply(job(requestId=key,characterGuid=42,state='completed'))
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'completed');self.assertTrue(self.r.runtime.drafts.fastforward.serverDetail)
        count=len(self.h.lua.globals().sent);self.control('ff_forget').callback();self.assertIsNone(self.r.accountDB.ffJobs[key]);self.assertEqual(len(self.h.lua.globals().sent),count)

