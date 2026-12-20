"""Client fixtures transcribed from the existing native FF management schema."""
import copy
import json
import os
import unittest
from harness import Harness
from test_fastforward import native_job
from test_r8_storage import plain


def job(id=17,state='reserved',**changes):
    d=json.loads(native_job(state,'req.'+str(id),id,0 if state in ['reserved','expired'] else 42))
    d.update(accountId=1,accountName='ACCOUNT',accountNameAtCreate='ACCOUNT',accountMissing=False,
             characterName='',characterNameAtBind='',characterMissing=False,**{'class':2},origin='reservation',
             used=False,revision=3,attemptCount=0,createdAt='2026-12-12T13:00:00Z',updatedAt='2026-12-12T13:00:00Z',
             stateChangedAt='2026-12-12T13:00:00Z',boundAt=None,usedAt=None,completedAt=None,cancelledAt=None,
             expiresAt=None,neverExpires=True,waitReason='new_character',historyComplete=True,
             historyAvailableFrom='2026-12-12T13:00:00Z',canCancel=state=='reserved',canRetry=state=='failed',canRestore=state=='expired',operationId='')
    d.update(changes);return d


def listing(rows,more=False,next=None):
    return dict(ok=True,total=len(rows),states={'reserved':len(rows)},limit=20,hasMore=more,nextBefore=next,jobs=rows)


def history(id=17):
    return dict(ok=True,jobId=id,historyComplete=False,historyAvailableFrom='2026-12-12T13:00:00Z',hasMore=False,nextBefore=None,
                events=[dict(eventId=12,revision=3,attempt=0,event='reservation_created',**{'from':'','to':'reserved'},at='2026-12-12T13:00:00Z',actor='GM',actorAccountId=1,source='command',reason='',operationId=None)])



def reply_pages(h,data,final='o'):
    """Independent native one-record pages feeding one logical UI page."""
    action=h.rt.Broker.active.action if h.rt.Broker.active else None
    field='jobs' if action=='ff.list' and 'jobs' in data else 'events' if action=='ff.server_history' and 'events' in data else None
    if field:
        rows=data[field]
        if not rows:
            page=copy.deepcopy(data)
            if field=='jobs':page['limit']=1
            h.reply(json.dumps(page,separators=(',',':')),final=final);return
        for i,row in enumerate(rows):
            if not h.rt.Broker.active or h.rt.Broker.active.action!=action:return
            page=copy.deepcopy(data);page[field]=[row]
            if field=='jobs':page['limit']=1
            page['hasMore']=i<len(rows)-1 or data.get('hasMore',False)
            page['nextBefore']=row.get('jobId' if field=='jobs' else 'eventId') if i<len(rows)-1 else data.get('nextBefore')
            h.reply(json.dumps(page,separators=(',',':')),final=final)
    else:h.reply(json.dumps(data,separators=(',',':')),final=final)

class FFManagementTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect();self.ff=self.r.modules.fastforward
    def reply(self,data,final='o'):reply_pages(self.h,data,final)
    def cache(self):return self.ff.ServerCache(self.ff)
    def detail(self,**changes):
        self.ff.ReadServerStatus(self.ff,17);self.reply(job(**changes));self.assertIsNotNone(self.cache().detailAt)

    def test_permanent_iso_status_is_accepted_without_persisting_private_metadata(self):
        self.detail();c=self.cache();self.assertTrue(c.detail.neverExpires);self.assertEqual(c.detail.createdAt,'2026-12-12T13:00:00Z')
        self.assertEqual(len(self.r.accountDB.ffJobs),0);self.assertEqual(c.detail.requestId,'req.17')
        for value in ['2026-02-29T00:00:00Z','2026-12-12T24:00:00Z','now',-1]:self.assertFalse(self.ff.ValidTimestamp(self.ff,value))
        self.assertTrue(self.ff.ValidTimestamp(self.ff,'2028-02-29T00:00:00Z'))

    def test_local_tracking_accepts_new_permanent_reservation_and_never_counts_down(self):
        op=self.r.Run(self.r,'ff.reserve',self.h.table(account='ACCOUNT',**{'class':'paladin'},level=80,gear='pre-raid',role='heal',spec='holy'))
        self.assertNotIsInstance(op,tuple);key=self.r.runtime.ffSelectedKey
        self.reply(job(requestId=key));record=self.r.accountDB.ffJobs[key]
        self.assertEqual(record.state,'reserved');self.assertTrue(record.neverExpires);self.assertIsNone(record.expiresAt)
        self.h.lua.globals().clock=999999;self.assertIn(self.r.Text(self.r,'r9_permanent'),self.ff.Summary(self.ff))
        self.assertEqual(record.state,'reserved');self.assertIsNone(record.accountName)
        recovered=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),account_saved=plain(self.r.accountDB))
        self.assertIsNone(recovered.rt.modules.fastforward.storageError);self.assertTrue(recovered.rt.accountDB.ffJobs[key].neverExpires)
        self.assertEqual(len(recovered.lua.globals().sent),0)

    def test_list_filters_descending_cursor_and_empty_page_are_server_owned(self):
        filters=self.h.table(state='open',kind='reservation',account='ACCOUNT',character='Tester',**{'class':'priest'})
        self.ff.ReadServerList(self.ff,filters);command=self.r.Broker.active.command
        self.assertEqual(command,'ff list --format json --limit 1 --state open --kind reservation --class priest --account ACCOUNT --character Tester')
        page=listing([job(i) for i in range(36,16,-1)],True,17);page["total"]=21;self.reply(page);c=self.cache();self.assertEqual(c.total,21);self.assertEqual(c.nextBefore,17)
        self.ff.ReadServerList(self.ff,filters,17,self.h.lua.table_from([0]));self.assertIn('--before 17',self.r.Broker.active.command)
        self.reply(listing([]));self.assertEqual(len(c.rows),0);self.assertFalse(c.hasMore);self.assertEqual(c.back[1],0)
        self.assertEqual(len(self.r.accountDB.ffJobs),0)

    def test_bad_filter_and_malformed_or_ascending_list_preserve_last_good_page(self):
        self.ff.ReadServerList(self.ff);self.reply(listing([job()]));c=self.cache()
        invalid=[listing([job(17),job(19)]),listing([job()],True,99),listing([job(**{'class':10})]),listing([job(createdAt='invalid')])]
        for data in invalid:
            self.ff.ReadServerList(self.ff);self.reply(data);self.assertEqual(c.rows[1].jobId,17);self.assertEqual(c.error,'ff_invalid_response')
        result=self.h.build('ff.list',account='--job-id');self.assertIsNone(result[0]);self.assertEqual(result[1],'invalid_name')

    def test_exact_status_and_history_use_explicit_job_id_and_native_event_cursor(self):
        self.detail();self.assertEqual(self.r.runtime.lastOperation.command,'ff status --job-id 17 --format json')
        self.ff.ReadServerHistory(self.ff,17);self.assertEqual(self.r.Broker.active.command,'ff history --job-id 17 --format json --limit 1')
        d=history();event=d['events'][0];d['events']=[dict(event,eventId=i) for i in range(31,11,-1)];d.update(hasMore=True,nextBefore=12);self.reply(d);c=self.cache()
        self.assertFalse(c.history.historyComplete);self.assertEqual(c.history.nextBefore,12)
        self.ff.ReadServerHistory(self.ff,17,12,self.h.lua.table_from([0]));self.assertIn('--before 12',self.r.Broker.active.command)
        d=history();d['events']=[];self.reply(d);self.assertEqual(len(c.history.events),0)

    def test_history_rejects_bad_order_and_new_selection_ignores_old_response(self):
        self.detail();self.ff.ReadServerHistory(self.ff,17);d=history();d['events']*=2;self.reply(d)
        self.assertIsNone(self.cache().history);self.assertEqual(self.cache().error,'ff_invalid_response')
        self.ff.ReadServerStatus(self.ff,18);self.cache().selected=19;self.reply(job(18));self.assertEqual(self.cache().detail.jobId,17)

    def test_native_capabilities_and_fresh_revision_gate_each_management_action(self):
        for kind,state,flag in [('cancel','reserved','canCancel'),('retry','failed','canRetry'),('restore','expired','canRestore')]:
            with self.subTest(kind=kind):
                self.setUp();self.detail(state=state,**{flag:False})
                self.assertIsNone(self.h.build('ff.server_'+kind,id=17,revision=3)[0])
                self.detail(state=state,**{flag:True});self.h.lua.globals().clock=30
                self.assertNotIsInstance(self.h.build('ff.server_'+kind,id=17,revision=3),tuple)
                self.h.lua.globals().clock=30.001;self.assertIsNone(self.h.build('ff.server_'+kind,id=17,revision=3)[0])
                self.h.lua.globals().clock=1;self.assertIsNone(self.h.build('ff.server_'+kind,id=17,revision=2)[0])

    def test_cancel_retry_restore_send_once_with_unique_operation_id_and_observe_native_result(self):
        for kind,old,new in [('cancel','reserved','cancelled'),('retry','failed','queued'),('restore','expired','reserved')]:
            with self.subTest(kind=kind):
                self.setUp();self.detail(state=old);self.ff.ManageServer(self.ff,kind,'GM "reason"')
                command=self.r.Broker.active.command;operation=self.cache().mutation
                self.assertRegex(operation,r'^rtop-[0-9a-f]+-[0-9a-f]+-[0-9a-f]{4}$')
                self.assertEqual(command,'ff '+kind+' --job-id 17 --operation-id '+operation+' --reason "GM \\"reason\\"" --format json')
                self.ff.ManageServer(self.ff,kind);self.assertEqual(len(self.h.lua.globals().sent),2)
                self.reply(job(state=new,revision=4,operationId=operation));self.assertEqual(self.cache().detail.status,new)
                self.assertIsNone(self.cache().actionPending);self.assertIsNone(self.cache().mutation)

    def test_native_permission_error_is_visible_and_timeout_only_refreshes_status(self):
        self.detail();self.ff.ManageServer(self.ff,'cancel');self.reply(dict(ok=False,jobId=17,status='unavailable',message='Permission denied',errorCode='ACCESS_DENIED'))
        self.assertEqual(self.cache().error,'Permission denied');self.assertIsNone(self.cache().detailAt)
        self.assertEqual(self.r.runtime.uiError,'Permission denied');self.assertEqual(len(self.h.lua.globals().sent),2)
        self.detail();self.ff.ManageServer(self.ff,'cancel');self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.Broker.active.command,'ff status --job-id 17 --format json');self.reply(job(state='cancelled',revision=4))
        self.assertEqual(self.cache().detail.status,'cancelled');self.assertEqual(len(self.h.lua.globals().sent),5)

    def test_actor_change_discards_cache_and_disabled_module_sends_nothing(self):
        self.ff.ReadServerList(self.ff);self.h.lua.execute('GetRealmName=function() return "Other realm" end')
        self.reply(listing([job()]));self.assertIsNone(self.cache().total);self.assertEqual(len(self.cache().rows),0)
        self.r.db.modules.fastforward=False;result=self.ff.ReadServerList(self.ff);self.assertIsNone(result[0]);self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_selected_job_opens_separate_detail_and_back_preserves_filters_without_request(self):
        self.r.Open(self.r,'fastforward');self.r.Navigate(self.r,'ff','jobs')
        self.reply(listing([]));self.ff.ReadServerList(self.ff,self.h.table(state='all',kind='all',account='ACCOUNT'));self.reply(listing([job()]))
        button=next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.jobId==17)
        button.callback();self.assertTrue(self.r.runtime.drafts.fastforward.serverDetail);self.assertEqual(self.r.Broker.active.command,'ff status --job-id 17 --format json')
        self.reply(job());back=next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.GetText(f)==self.r.Text(self.r,'r7_previous')+' · '+self.r.Text(self.r,'r10_jobs'))
        back.callback();self.assertFalse(self.r.runtime.drafts.fastforward.serverDetail)
        self.assertEqual(self.cache().filters.account,'ACCOUNT');self.assertEqual(len(self.h.lua.globals().sent),3)

    def test_jobs_ui_is_compact_localized_bounded_and_idle_without_network_or_timer(self):
        self.r.Open(self.r,'fastforward');self.r.Navigate(self.r,'ff','jobs');self.assertEqual(len(self.h.lua.globals().sent),1)
        self.reply(listing([job(i) for i in range(30,10,-1)]));self.detail(**{'class':11},spec='druid.restoration')
        self.r.Render(self.r);self.assertIn('Druid',self.ff.JobLabel(self.ff,self.cache().detail))
        self.assertLess(len(self.r.Widgets.active),70)
        self.r.E.db.general.fontSize=20;self.r.window.SetSize(self.r.window,680,480);self.r.Render(self.r)
        for _,frame in self.r.Widgets.active.items():
            self.assertIsNone(frame.GetScript(frame,'OnUpdate'))
            if frame.kind=='button':self.assertGreater(frame.GetWidth(frame),50);self.assertNotIn('r9_',frame.GetText(frame))
        self.assertIsNone(self.r.window.GetScript(self.r.window,'OnUpdate'));self.assertEqual(len(self.h.lua.globals().sent),21)
