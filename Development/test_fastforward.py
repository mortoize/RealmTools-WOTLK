"""Native FastForward JSON contracts, persistence and dispatch; no server mutation."""
import json
import os
import unittest
from lupa.lua51 import lua_type
from harness import Harness


def native_job(state='preview', request='', job=0, guid=42, **changes):
    value=dict(ok=state!='failed',requestId=request,jobId=job,status=state,
               characterGuid=guid,level=80,gear='pre-raid',raid='icc',role='heal',
               spec='paladin.holy',planHash='18446744073709551615',error='',errorCode='',
               items=[dict(slot=0,item=12345,source=1)],talents=[dict(talent=1449+i,rank=rank) for i in range(14) for rank in range(1,6)]+[dict(talent=1463,rank=1)],
               enhancements=[],statReady=False,stats={},notes='',itemJournal=[])
    value.update(changes)
    return json.dumps(value,ensure_ascii=True,separators=(',',':'))


class FastForwardTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt
        self.h.connect();self.ff=self.r.modules.fastforward
        self.args=dict(name='Tester',level=80,gear='pre-raid',role='heal',spec='holy',requirePreview=True)

    def specs(self,query='Tester'):
        self.ff.ReadSpecs(self.ff,query)
        self.h.reply(['paladin: --role heal --spec holy (configured Playerbots PvE template 0)',
                      'paladin: --role tank --spec protection (configured Playerbots PvE template 1)'])

    def dispatch(self,action,**args):
        result=self.r.Run(self.r,action,self.h.table(**args))
        self.assertNotIsInstance(result,tuple,result)
        return result

    def prepare(self,action,**args):
        result=self.h.build(action,**args);self.assertNotIsInstance(result,tuple,result);return result

    def error(self,action,code,**args):
        result=self.h.build(action,**args);self.assertIsInstance(result,tuple)
        self.assertIsNone(result[0]);self.assertEqual(result[1],code)

    def preview(self,**changes):
        self.specs();self.dispatch('ff.preview',**self.args);self.h.reply(native_job(**changes))

    def apply(self,state='queued',**changes):
        self.preview();op=self.dispatch('ff.apply',**self.args)
        key=self.r.runtime.ffSelectedKey
        self.h.reply(native_job(state,key,17,**changes))
        return op,key,self.r.accountDB.ffJobs[key]

    def test_preview_json_false_does_not_authorize_apply(self):
        self.specs();self.dispatch('ff.preview',**self.args)
        self.h.reply('{"ok":false,"status":"invalid","jobId":0,"message":"No template"}')
        self.assertIsNone(self.r.runtime.ffPreview)
        self.error('ff.apply','ff_preview_required',**self.args)
        self.assertEqual(self.r.runtime.ffMessage,'No template')

    def test_preview_rejects_mismatched_malformed_and_empty_plans(self):
        for changes in [dict(spec='paladin.protection'),dict(level=70),dict(items=[]),dict(talents=[]),
                        dict(planHash='0'),dict(jobId=1),dict(characterGuid=0),dict(planHash=123),
                        dict(planHash='18446744073709551616'),dict(items={}),dict(status='queued')]:
            with self.subTest(changes=changes):
                self.specs();self.dispatch('ff.preview',**self.args);self.h.reply(native_job(**changes))
                self.assertIsNone(self.r.runtime.ffPreview)

    def test_preview_rejects_duplicate_slots_talents_excess_points_and_invalid_enhancement_shape(self):
        invalid=[dict(items=[dict(slot=0,item=123),dict(slot=0,item=456)]),
                 dict(talents=[dict(talent=1449,rank=5),dict(talent=1449,rank=4)]),
                 dict(talents=[dict(talent=i+1,rank=5) for i in range(15)]),
                 dict(items=[dict(slot=0,item='123')]),dict(enhancements=[dict(slot=0)]),dict(stats=[])]
        for change in invalid:
            with self.subTest(change=change):
                self.specs();self.dispatch('ff.preview',**self.args);self.h.reply(native_job(**change));self.assertIsNone(self.r.runtime.ffPreview)

    def test_apply_review_contains_native_caps_profile_and_planned_equipment_without_claiming_ai_readiness(self):
        self.preview(stats=dict(hit=12.25,hitTarget=17,expertise=0,expertiseTarget=0,defense=400,defenseTarget=400))
        op=self.prepare('ff.apply',**self.args)
        self.assertIn('paladin.holy',op.reviewText);self.assertIn('12.25 / 17.00',op.reviewText);self.assertIn('12345',op.reviewText)
        self.assertIn(self.r.Text(self.r,'ff_plan_change_warning'),op.reviewText)
        self.r.Open(self.r,'fastforward');draft=self.r.runtime.drafts.fastforward;draft.build='heal/holy';draft.showPlan=True;self.r.Render(self.r)
        draft.planTab='items';self.r.Render(self.r)
        labels=[w.text.GetText(w.text) for _,w in self.r.Widgets.active.items() if w.kind=='label']
        self.assertTrue(any('12345' in text for text in labels))
        draft.planTab='talents';self.r.Render(self.r)
        labels=[w.text.GetText(w.text) for _,w in self.r.Widgets.active.items() if w.kind=='label']
        self.assertTrue(any('Talent 1449 / 5' in text for text in labels))
        self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_visible_preview_clock_expires_without_sending_or_rebuilding_and_releases_on_navigation(self):
        self.preview();self.r.Open(self.r,'fastforward');self.r.runtime.drafts.fastforward.build='heal/holy';self.r.runtime.drafts.fastforward.showPlan=True;self.r.Render(self.r)
        clock=next(w for _,w in self.r.Widgets.active.items() if w.GetScript(w,'OnUpdate') and w.text and 'Tester' in w.text.GetText(w.text))
        self.assertFalse(self.r.window.ffApply.disabled)
        frame_count=len(self.h.lua.globals().frames);self.h.lua.globals().clock=31.1;clock.GetScript(clock,'OnUpdate')(clock)
        labels=[w.text.GetText(w.text) for _,w in self.r.Widgets.active.items() if w.kind=='label']
        self.assertIn(self.r.Text(self.r,'r8_plan_old'),'\n'.join(labels));self.assertEqual(len(self.h.lua.globals().frames),frame_count)
        self.assertFalse(self.r.window.ffApply.disabled)
        self.assertEqual(len(self.h.lua.globals().sent),2);self.r.Render(self.r,'items');self.assertIsNone(clock.GetScript(clock,'OnUpdate'))

    def test_preview_age_profile_and_identity_are_rechecked_before_send(self):
        self.preview();self.h.lua.globals().clock=30
        self.assertIsNotNone(self.prepare('ff.apply',**self.args))
        self.h.lua.globals().clock=30.001
        self.error('ff.apply','ff_preview_required',**self.args)
        self.h.lua.globals().clock=0
        self.error('ff.apply','ff_preview_required',**dict(self.args,gear='normal'))
        op=self.prepare('ff.apply',**self.args)
        self.dispatch('gm.pinfo',name='Tester');self.r.Execute(self.r,op)
        self.h.lua.globals().clock=31;count=len(self.h.lua.globals().sent);self.h.reply()
        self.assertEqual(op.state,'ff_preview_required');self.assertEqual(len(self.h.lua.globals().sent),count)
        self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),0)
        self.r.runtime.ffPreview.identity='other';self.error('ff.apply','ff_preview_required',**self.args)

    def test_apply_records_before_wire_and_does_not_claim_completion(self):
        self.preview()
        self.h.lua.execute('wireWithLedger=false;local send=SendAddonMessage;SendAddonMessage=function(...) wireWithLedger=next(MortoizesRealmToolsAccountDB.ffJobs)~=nil;send(...) end')
        op=self.dispatch('ff.apply',**self.args);key=self.r.runtime.ffSelectedKey
        self.assertTrue(self.h.lua.globals().wireWithLedger)
        self.assertIn('--request-id '+key+' --format json',op.command)
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'uncertain')
        self.h.reply(native_job('queued',key,17))
        record=self.r.accountDB.ffJobs[key]
        self.assertEqual(record.state,'queued');self.assertEqual(record.planHash,'18446744073709551615')
        self.assertIsNone(record.planChanged)
        self.error('ff.apply','ff_preview_required',**self.args)

    def test_plan_changed_after_acceptance_is_warning_not_rollback(self):
        _,key,record=self.apply(planHash='9007199254740993')
        self.assertEqual(record.state,'queued');self.assertTrue(record.planChanged)
        self.assertEqual(record.planHash,'9007199254740993')
        self.dispatch('ff.status',key=key);self.h.reply(native_job('completed',key,17,planHash='9007199254740993'))
        self.assertEqual(record.state,'completed');self.assertTrue(record.planChanged)
        self.assertIn(self.r.Text(self.r,'ff_plan_changed'),self.ff.Summary(self.ff))

    def test_timeout_and_reload_preserve_id_without_automatic_retry(self):
        self.preview();self.dispatch('ff.apply',**self.args);key=self.r.runtime.ffSelectedKey
        self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'uncertain');count=len(self.h.lua.globals().sent)
        def plain(value):return {k:plain(v) for k,v in value.items()} if lua_type(value)=='table' else value
        reloaded=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),saved=plain(self.r.db),account_saved=plain(self.r.accountDB));reloaded.connect()
        reloaded.rt.Open(reloaded.rt,'fastforward')
        self.assertEqual(len(reloaded.lua.globals().sent),0);self.assertEqual(len(self.h.lua.globals().sent),count)
        self.assertIsNone(reloaded.rt.runtime.ffPreview)
        self.assertIsNone(reloaded.rt.Broker.driver.GetScript(reloaded.rt.Broker.driver,'OnUpdate'))
        reloaded.rt.Run(reloaded.rt,'ff.status',reloaded.table(key=key));reloaded.reply(native_job('completed',key,17))
        self.assertEqual(reloaded.rt.accountDB.ffJobs[key].state,'completed')

    def test_native_rejection_and_wrong_identity_remain_distinct(self):
        self.preview();self.dispatch('ff.apply',**self.args);key=self.r.runtime.ffSelectedKey
        self.h.reply('{"ok":false,"status":"busy","jobId":99,"message":"Other job","errorCode":"TARGET_BUSY"}')
        record=self.r.accountDB.ffJobs[key];self.assertEqual(record.state,'rejected');self.assertIsNone(record.jobId)
        self.dispatch('ff.status',key=key);self.h.reply(native_job('queued','other-key',99))
        self.assertEqual(record.state,'rejected');self.assertIsNone(record.jobId)
        self.dispatch('ff.status',key=key);self.h.reply(native_job('queued',key,17,characterGuid=43))
        self.assertEqual(record.state,'rejected');self.assertEqual(record.guid,42)

    def test_reservation_uses_account_and_class_then_binds_first_login(self):
        self.specs('paladin')
        args=dict(self.args,account='MYACCOUNT',**{'class':'paladin'})
        op=self.dispatch('ff.reserve',**args);key=self.r.runtime.ffSelectedKey
        self.assertIn('ff reserve MYACCOUNT --class paladin',op.command)
        self.h.reply(native_job('reserved',key,18,0,items=[],talents=[],planHash='0'))
        record=self.r.accountDB.ffJobs[key];self.assertEqual(record.state,'reserved');self.assertEqual(record.guid,0)
        self.dispatch('ff.status',key=key);self.h.reply(native_job('completed',key,18,99))
        self.assertEqual(record.guid,99);self.assertEqual(record.state,'completed');self.assertIsNone(record.planChanged)
        self.assertIsNone(record.account);self.assertIsNone(record.command);self.assertIsNone(record.name);self.assertIsNone(record.error)

    def test_reservation_rejects_invalid_account_class_and_role(self):
        self.specs('paladin');args=dict(self.args,account='ACCOUNT',**{'class':'paladin'})
        for account in ['', 'A B','--bad','A;ff apply','x'*33]:
            self.error('ff.reserve','invalid_name',**dict(args,account=account))
        self.error('ff.reserve','invalid_name',**dict(args,**{'class':'monk'}))
        self.error('ff.reserve','invalid_spec',**dict(args,spec='protection'))
        self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_mixed_class_spec_response_never_authorizes_a_profile(self):
        self.ff.ReadSpecs(self.ff,'Otherchar')
        self.h.reply(['paladin: --role heal --spec holy (configured Playerbots PvE template 0)',
                      'priest: --role heal --spec holy (configured Playerbots PvE template 0)'])
        self.error('ff.preview','ff_resolving',**dict(self.args,name='Otherchar'))
        self.assertEqual(len(self.r.runtime.ffSpecs.entries),0)

    def test_cancel_requires_fresh_queued_status_and_tracks_native_result(self):
        _,key,record=self.apply();self.h.lua.globals().clock=31
        self.error('ff.cancel','ff_status_required',key=key)
        self.dispatch('ff.status',key=key);self.h.reply(native_job('queued',key,17))
        self.dispatch('ff.cancel',key=key);self.assertEqual(record.state,'uncertain')
        self.h.reply('{"ok":true,"status":"cancelled","jobId":17,"errorCode":"","message":"Cancelled"}')
        self.assertEqual(record.state,'cancelled');self.error('ff.cancel','ff_status_required',key=key)

    def test_applying_and_untracked_jobs_cannot_be_cancelled(self):
        _,key,record=self.apply(state='applying')
        self.error('ff.cancel','ff_status_required',key=key)
        self.dispatch('ff.status',key='untracked');self.h.reply(native_job('queued','untracked',19))
        self.error('ff.cancel','ff_unknown_job',key='untracked')
        self.assertEqual(record.state,'applying');self.assertIsNone(self.r.accountDB.ffJobs.untracked)

    def test_numeric_status_and_failed_expired_states_are_native_observations(self):
        _,key,record=self.apply()
        self.dispatch('ff.status',key='17');self.h.reply(native_job('failed',key,17,planHash='0',errorCode='PREPARATION_FAILED'))
        self.assertEqual(record.state,'failed');self.assertEqual(record.errorCode,'PREPARATION_FAILED')
        self.dispatch('ff.status',key=key);self.h.reply(native_job('expired',key,17))
        self.assertEqual(record.state,'expired');self.error('ff.cancel','ff_status_required',key=key)
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,'OnUpdate'))

    def test_cancel_timeout_remains_uncertain_and_never_resends(self):
        _,key,record=self.apply();self.dispatch('ff.cancel',key=key);count=len(self.h.lua.globals().sent)
        self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(record.state,'uncertain');self.assertEqual(len(self.h.lua.globals().sent),count)
        self.error('ff.cancel','ff_status_required',key=key)

    def test_future_schema_keeps_tracking_data_untouched(self):
        saved=dict(schema=99,ffJobs={'opaque':{'future':True}},ffSerial=99)
        h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),saved=saved);h.connect();h.rt.Open(h.rt,'fastforward')
        self.assertTrue(h.rt.readOnly);self.assertTrue(h.lua.globals().MortoizesRealmToolsDB.ffJobs.opaque.future)
        self.assertEqual(h.lua.globals().MortoizesRealmToolsDB.ffSerial,99)
        self.assertEqual(h.build('ff.reserve',account='ACCOUNT',**{'class':'paladin'})[1],'readonly')
        self.assertEqual(len(h.lua.globals().sent),0)

    def test_malformed_status_and_wrong_cancel_id_never_report_success(self):
        _,key,record=self.apply();self.dispatch('ff.cancel',key=key)
        self.h.reply('{"ok":true,"status":"cancelled","jobId":999}')
        self.assertEqual(record.state,'uncertain')
        for body in ['not json',native_job('queued',key,17,jobId='17'),native_job('queued',key,18),native_job('alien',key,17)]:
            self.dispatch('ff.status',key=key);self.h.reply(body)
            self.assertEqual(record.state,'uncertain');self.assertEqual(record.jobId,17)

    def test_unsent_stop_and_duplicate_preview_cannot_add_jobs(self):
        self.preview();first=self.prepare('ff.apply',**self.args);second=self.prepare('ff.apply',**self.args)
        self.dispatch('gm.pinfo',name='Tester');self.r.Execute(self.r,first);self.r.Broker.Stop(self.r.Broker)
        self.assertEqual(len(list(self.ff.Journal(self.ff)[0].keys())),0)
        self.h.reply();self.r.Execute(self.r,second);key=self.r.runtime.ffSelectedKey
        self.h.reply(native_job('queued',key,17));count=len(self.h.lua.globals().sent)
        self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),1)
        self.assertEqual(first.state,'cancelled');self.assertEqual(len(self.h.lua.globals().sent),count)

    def test_queued_apply_uses_preview_only_once(self):
        self.preview();one=self.prepare('ff.apply',**self.args);two=self.prepare('ff.apply',**self.args)
        self.dispatch('gm.pinfo',name='Tester');self.r.Execute(self.r,one);self.r.Execute(self.r,two)
        self.h.reply();key=self.r.runtime.ffSelectedKey;count=len(self.h.lua.globals().sent)
        self.h.reply(native_job('queued',key,17))
        self.assertEqual(one.state,'handler_complete');self.assertEqual(two.state,'ff_preview_required')
        self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),1);self.assertEqual(len(self.h.lua.globals().sent),count)

    def test_send_failure_keeps_uncertain_record_and_does_not_retry(self):
        self.preview();self.h.lua.execute('SendAddonMessage=function() error("send failed") end')
        op=self.prepare('ff.apply',**self.args);result=self.r.Execute(self.r,op);key=self.r.runtime.ffSelectedKey
        self.assertEqual(result,(None,'send_failed'));self.assertEqual(op.state,'send_failed');self.assertEqual(self.r.accountDB.ffJobs[key].state,'uncertain')
        self.assertIsNone(self.r.Broker.active)
        self.error('ff.apply','ff_preview_required',**self.args)

    def test_second_job_for_unresolved_character_is_blocked_at_dispatch(self):
        self.apply();self.preview();op=self.prepare('ff.apply',**self.args);result=self.r.Execute(self.r,op)
        self.assertEqual(result,(None,'ff_target_busy'));self.assertEqual(op.state,'ff_target_busy');self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),1)

    def test_full_or_corrupt_journal_never_evicts_records(self):
        self.preview();self.ff.Journal(self.ff);self.h.lua.execute('for i=1,32 do MortoizesRealmToolsAccountDB.ffJobs["key-"..i]={abi=1,key="key-"..i,owner="owner",state="completed",expected={level=80,gear="pre-raid",role="heal",spec="paladin.holy",raid="icc"},guid=i} end')
        self.error('ff.apply','ff_jobs_full',**self.args);self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),32)
        self.r.accountDB.ffJobs['key-1'].abi=99
        self.error('ff.apply','ff_storage_error',**self.args);self.assertEqual(self.r.accountDB.ffJobs['key-1'].abi,99)

    def test_forget_is_explicit_local_only_and_preserves_foreign_records(self):
        _,key,record=self.apply();count=len(self.h.lua.globals().sent)
        self.ff.Forget(self.ff,key);self.assertIsNone(self.r.accountDB.ffJobs[key]);self.assertEqual(len(self.h.lua.globals().sent),count)
        self.r.accountDB.ffJobs[key]=record;record.realm='Otherrealm'
        self.assertEqual(self.ff.Forget(self.ff,key)[1],'ff_unknown_job');self.assertIsNotNone(self.r.accountDB.ffJobs[key])

    def test_forget_ui_is_local_single_click_and_sends_no_command(self):
        from test_ff_management import job,listing
        _,key,_=self.apply();self.r.Open(self.r,'fastforward');self.r.Navigate(self.r,'ff','jobs')
        self.h.reply(json.dumps(listing([job(requestId=key)])))
        self.r.runtime.drafts.fastforward.serverDetail=True;self.ff.ReadServerStatus(self.ff,17);self.h.reply(json.dumps(job(requestId=key)))
        count=len(self.h.lua.globals().sent);self.r.Render(self.r)
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'ff_forget'))
        button.callback();self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.assertIsNone(self.r.accountDB.ffJobs[key]);self.assertEqual(len(self.h.lua.globals().sent),count)

    def test_fastforward_ui_switches_class_dropdown_without_server_requests(self):
        self.r.Open(self.r,'fastforward');count=len(self.h.lua.globals().sent)
        def find(label):
            return next(w for _,w in self.r.Widgets.active.items() if w.label and w.label.GetText(w.label)==label)
        self.r.Navigate(self.r,'ff','reserve')
        classes=find('Class');self.assertEqual(classes.kind,'select');self.assertEqual(len(classes.options),10)
        account=find(self.r.Text(self.r,'ff_account'));self.assertEqual(account.kind,'input')
        classes.callback('mage');self.assertEqual(self.r.runtime.drafts.fastforward['class'],'mage')
        self.r.Navigate(self.r,'ff','apply')
        self.assertFalse(any(w.kind=='select' and w.label.GetText(w.label)=='Class' for _,w in self.r.Widgets.active.items() if w.label))
        self.assertEqual(len(self.h.lua.globals().sent),count)


class JSONTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.j=self.h.rt.JSON

    def test_json_preserves_false_null_arrays_and_unicode(self):
        data=self.j.Decode('{"ok":false,"null":null,"list":[],"word":"\\u00e1\\ud83d\\ude00","hash":"18446744073709551615"}')
        self.assertFalse(data.ok);self.assertTrue(self.j.IsArray(data.list));self.assertTrue(self.j.IsObject(data))
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(data.null,self.j.null))
        self.assertEqual(data.word,'á😀');self.assertEqual(data.hash,'18446744073709551615')
        self.assertFalse(self.j.Decode('false'));self.assertEqual(self.j.Decode('1.25e+2'),125)

    def test_json_rejects_duplicates_trailing_data_invalid_numbers_and_surrogates(self):
        for text in ['{"ok":true,"ok":false}','{} true','[1,]','{"a":1,}','01','1.','1e','1e9999','NaN','"\\ud800"','"\\udc00"','"\\ud800\\u0041"','"bad\nline"']:
            with self.subTest(text=text):
                result=self.j.Decode(text);self.assertIsInstance(result,tuple);self.assertIsNone(result[0])

    def test_json_size_depth_and_value_count_are_bounded(self):
        self.assertIsNotNone(self.j.Decode('"'+'x'*65534+'"'))
        for text in ['"'+'x'*65535+'"','['*25+'0'+']'*25,'['+','.join(['0']*8192)+']']:
            result=self.j.Decode(text);self.assertEqual(result[1],'json_limit')
