import os
import unittest
from harness import Harness
from group_fixture import install_group
from test_fastforward import native_job


class TeamPreparationTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.pb=self.r.modules.playerbots;self.h.connect()
        self.members=[dict(name='Tester',guid='0x0000000000000001',**{'class':'paladin'})];install_group(self.h,self.members)
        self.h.authorize()  # Bind fixture evidence to the final actor GUID.
        self.roles=self.h.table(**{self.members[0]['guid']:'tank'})

    def plan(self,enabled=True,**changes):
        counts,roles,size=self.pb.DefaultRecipe(self.pb,'party5',self.roles)
        options=dict(enabled=enabled,level=80,gear='pre-raid');options.update(changes)
        result=self.pb.PlanTeam(self.pb,size,counts,roles,self.roles,self.h.table(**options));self.assertNotIsInstance(result,tuple,result);return result

    def recruit(self):
        job=self.pb.StartTeam(self.pb,self.plan());self.assertNotIsInstance(job,tuple,job)
        member=dict(name='Newbot',guid='0x0000000000000002',**{'class':job.slot['class']})
        self.members.append(member);install_group(self.h,self.members)
        self.h.reply('Add class '+job.slot['class']);self.h.reply('Bot roster: +Newbot '+self.pb.classNames[member['class']])
        self.assertEqual(self.r.Broker.active.action,'ff.specs');return job

    def specs(self,job):
        role={'tank':'tank','healer':'heal','dps':'dd'}[job.slot.role]
        token='death-knight' if job.slot['class']=='dk' else job.slot['class']
        self.h.reply(token+': --role '+role+' --spec '+job.slot.spec+' (configured Playerbots PvE template 2)')
        self.assertEqual(self.r.Broker.active.action,'ff.preview')

    def response(self,job,state='preview',request='',jobid=0,**changes):
        values=dict(level=job.plan.ff.level,gear=job.plan.ff.gear,role={'tank':'tank','healer':'heal','dps':'dd'}[job.slot.role],spec=('death-knight' if job.slot['class']=='dk' else job.slot['class'])+'.'+job.slot.spec)
        values.update(changes);return native_job(state,request,jobid,guid=2,**values)

    def apply(self,job):
        self.specs(job);self.h.reply(self.response(job));self.assertEqual(self.r.Broker.active.action,'ff.apply')
        self.assertIn('--role heal --spec restoration',self.r.Broker.active.command)
        key=self.r.runtime.ffSelectedKey;self.h.reply(self.response(job,'queued',key,23))
        self.assertEqual(self.r.Broker.active.action,'ff.status');return key

    def test_optional_ff_is_never_run_in_preserve_mode(self):
        plan=self.plan(enabled=False);job=self.pb.StartTeam(self.pb,plan)
        self.members.append(dict(name='Newbot',guid='0x0000000000000002',**{'class':job.slot['class']}));install_group(self.h,self.members)
        self.h.reply('Add class '+job.slot['class']);self.h.reply('Bot roster: +Newbot '+self.pb.classNames[job.slot['class']])
        self.assertEqual(self.r.Broker.active.action,'bots.addclass');self.assertEqual(len(self.r.accountDB.ffJobs),0)

    def test_new_bot_receives_one_coherent_role_spec_gear_profile_before_next_recruit(self):
        job=self.recruit();slot=job.slot;key=self.apply(job)
        self.assertEqual(job.confirmed,1);self.assertEqual(job.state,'ff_checking')
        self.h.reply(self.response(job,'completed',key,23,statReady=False))
        self.assertEqual(slot.preparation,'completed');self.assertFalse(slot.statReady);self.assertEqual(slot.ffKey,key)
        self.assertEqual(self.r.Broker.active.action,'bots.addclass')
        commands=[packet[2] for _,packet in self.h.lua.globals().sent.items()]
        self.assertFalse(any('ff apply Tester ' in command for command in commands))
        self.assertFalse(job.plan.actualRolesVerified)

    def test_preview_guid_must_match_native_group_player_low_guid_before_apply(self):
        job=self.recruit();self.specs(job);self.h.reply(self.response(job,characterGuid=999))
        self.assertEqual(job.state,'ff_uncertain');self.assertIsNone(self.r.Broker.active)
        self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),0)

    def test_failed_or_uncertain_preparation_never_recruits_another_bot(self):
        job=self.recruit();key=self.apply(job);count=len(self.h.lua.globals().sent)
        self.h.reply(self.response(job,'failed',key,23,errorCode='PREPARATION_FAILED'))
        self.assertEqual(job.state,'ff_failed');self.assertEqual(len(self.h.lua.globals().sent),count)
        self.assertIsNone(self.r.Broker.active);self.assertEqual(self.r.accountDB.ffJobs[key].state,'failed')

    def test_changed_accepted_hash_stops_future_mutations_without_rollback_claim(self):
        job=self.recruit();self.specs(job);self.h.reply(self.response(job));key=self.r.runtime.ffSelectedKey
        self.h.reply(self.response(job,'queued',key,23,planHash='987654321'))
        self.assertEqual(job.state,'ff_changed');self.assertIsNone(self.r.Broker.active)
        self.assertTrue(self.r.accountDB.ffJobs[key].planChanged);self.assertEqual(self.r.accountDB.ffJobs[key].state,'queued')

    def test_ff_job_polling_is_bounded_and_timeout_keeps_ledger(self):
        job=self.recruit();key=self.apply(job);self.h.reply(self.response(job,'applying',key,23))
        for now in [2,10,18,26]:
            self.h.lua.globals().clock=now;self.pb.TeamTick(self.pb)
            if self.r.Broker.active:self.h.reply(self.response(job,'applying',key,23))
        self.assertEqual(job.ffReads,4);count=len(self.h.lua.globals().sent)
        self.h.lua.globals().clock=30;self.pb.TeamTick(self.pb)
        self.assertEqual(job.state,'ff_uncertain');self.assertEqual(len(self.h.lua.globals().sent),count)
        self.assertEqual(self.r.accountDB.ffJobs[key].state,'applying')

    def test_stop_during_ff_preserves_native_job_and_never_resumes_on_late_reply(self):
        job=self.recruit();key=self.apply(job);self.pb.StopTeam(self.pb);count=len(self.h.lua.globals().sent)
        self.h.reply(self.response(job,'completed',key,23))
        self.assertEqual(job.state,'stopped');self.assertEqual(self.r.accountDB.ffJobs[key].state,'completed')
        self.assertEqual(len(self.h.lua.globals().sent),count)

    def test_absent_ff_and_insufficient_ledger_capacity_block_before_first_login(self):
        plan=self.plan();self.r.modules.fastforward.presence='unknown'
        self.assertEqual(self.pb.StartTeam(self.pb,plan)[1],'module_note');self.r.modules.fastforward.presence='present'
        self.h.lua.execute('MortoizesRealmToolsAccountDB.ffJobs={};for i=1,29 do local key="key-"..i;MortoizesRealmToolsAccountDB.ffJobs[key]={key=key,abi=1,owner="owner",state="completed",guid=i,expected={level=80,gear="pre-raid",role="heal",spec="paladin.holy",raid="icc"}} end')
        self.assertEqual(self.pb.StartTeam(self.pb,plan)[1],'ff_jobs_full');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_slot_spec_edits_preserve_role_and_require_a_new_server_preview(self):
        plan=self.plan();index=next(i for i,s in plan.slots.items() if s['class']=='shaman')
        self.assertTrue(self.pb.SetTeamSpec(self.pb,plan,index,'elemental'));self.assertEqual(plan.slots[index].spec,'elemental')
        self.assertEqual(self.pb.SetTeamSpec(self.pb,plan,index,'restoration')[1],'invalid_spec')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_original_player_guid_mapping_rejects_creatures_unknown_formats_and_zero(self):
        self.assertEqual(self.r.Validate.PlayerGUIDLow('0x000000000000ABCD'),0xABCD)
        self.assertEqual(self.r.Validate.PlayerGUIDLow('0x00000000FFFFFFFF'),4294967295)
        for value in ['0xF13000000000ABCD','Player-1','0x0000000000000000','x','0x00000000000000001']:
            self.assertIsNone(self.r.Validate.PlayerGUIDLow(value))

    def test_edited_ff_mode_invalidates_previously_generated_ui_plan(self):
        self.h.lua.execute('function GetTalentTabInfo(i) return "Tree", "icon", i==2 and 71 or 0 end')
        self.r.Open(self.r,'playerbots');self.r.runtime.drafts.playerbots.panel='team';self.r.Render(self.r)
        def button(key):return next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,key))
        button('simple_reset').callback();old=self.pb.teamPlan;self.assertIsNotNone(old)
        mode=next(w for _,w in self.r.Widgets.active.items() if w.kind=='check')
        mode.callback(True);self.assertIsNotNone(self.pb.teamPlan.ff)
        self.assertEqual(self.pb.StartTeam(self.pb,old)[1],'team_plan_changed');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_entire_party_prepares_only_four_new_bots_and_waits_for_each_completion(self):
        job=self.pb.StartTeam(self.pb,self.plan());steps=0
        while self.r.Broker.active:
            steps+=1;self.assertLess(steps,40)
            action=self.r.Broker.active.action;slot=job.slot;low=len(self.members)
            if action=='bots.addclass':
                self.members.append(dict(name='Bot'+chr(65+len(self.members)),guid='0x00000000'+format(len(self.members)+1,'08x'),**{'class':slot['class']}));install_group(self.h,self.members)
                self.h.reply('Add class '+slot['class'])
            elif action=='bots.list':self.h.reply('Bot roster: '+', '.join('+'+r['name']+' '+self.pb.classNames[r['class']] for r in self.members[1:]))
            elif action=='ff.specs':
                token='death-knight' if slot['class']=='dk' else slot['class'];role={'tank':'tank','healer':'heal','dps':'dd'}[slot.role]
                self.h.reply(token+': --role '+role+' --spec '+slot.spec+' (configured Playerbots PvE template 0)')
            elif action=='ff.preview':self.h.reply(self.response(job,characterGuid=low))
            elif action=='ff.apply':
                key=self.r.runtime.ffSelectedKey;self.h.reply(self.response(job,'queued',key,20+low,characterGuid=low))
            elif action=='ff.status':self.h.reply(self.response(job,'completed',job.ffKey,20+low,characterGuid=low))
            else:self.fail('Unexpected step '+action)
        self.assertEqual(job.state,'prepared_membership_complete');self.assertEqual(job.confirmed,4)
        self.assertEqual(len(list(self.r.accountDB.ffJobs.keys())),4);self.assertEqual(steps,24)
        self.assertTrue(all(s.preparation=='completed' for _,s in job.plan.slots.items() if s.member.guid!=self.members[0]['guid']))
        self.assertIsNone(next(s for _,s in job.plan.slots.items() if s.member.guid==self.members[0]['guid']).preparation)
