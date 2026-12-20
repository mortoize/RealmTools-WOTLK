"""Class quotas and serial native PB group readback; modeled client, no server writes."""
import os
import unittest
from lupa.lua51 import lua_type
from harness import Harness
from group_fixture import CLASSES,install_group


CLASSES={'warrior':'WARRIOR','paladin':'PALADIN','hunter':'HUNTER','rogue':'ROGUE',
         'priest':'PRIEST','dk':'DEATHKNIGHT','shaman':'SHAMAN','mage':'MAGE','warlock':'WARLOCK','druid':'DRUID'}


class TeamTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.pb=self.r.modules.playerbots
        self.h.connect();self.members=[dict(name='Tester',guid='Player-1',**{'class':'paladin'})]
        self.install_group()

    def install_group(self,raid=None):
        install_group(self.h,self.members,raid)

    def roles(self,own='tank'):
        return self.h.table(**{'Player-1':own})

    def plan(self,profile='party5',own='tank'):
        values=self.pb.DefaultRecipe(self.pb,profile,self.roles(own));self.assertEqual(len(values),3,values)
        counts,roles,size=values
        plan=self.pb.PlanTeam(self.pb,size,counts,roles,self.roles(own));self.assertNotIsInstance(plan,tuple,plan)
        return plan

    def start(self,profile='party5'):
        plan=self.plan(profile);job=self.pb.StartTeam(self.pb,plan);self.assertNotIsInstance(job,tuple,job);return job

    def add_member(self,job,**changes):
        row=dict(name='Bot'+chr(65+len(self.members)),guid='Player-'+str(len(self.members)+1),**{'class':job.slot['class']})
        row.update(changes);self.members.append(row);self.install_group();return row

    def roster(self):
        return 'Bot roster: '+', '.join('+'+r['name']+' '+self.pb.classNames[r['class']] for r in self.members[1:])

    def confirm_one(self,job):
        self.add_member(job);self.h.reply('Add class '+job.slot['class'])
        self.assertEqual(self.r.Broker.active.action,'bots.list');self.h.reply(self.roster())

    def test_long_build_renews_read_only_access_between_original_class_steps(self):
        self.r.Access.ttl=30;self.h.lua.globals().clock=20
        job=self.start();first=job.slot['class'];self.add_member(job)
        self.h.reply('Add class '+first)
        self.assertEqual(self.r.Broker.active.action,'bots.list')
        self.h.lua.globals().clock=31;self.h.reply(self.roster())
        self.assertEqual(self.r.Broker.active.command,'help playerbots')
        self.assertEqual(job.confirmed,0)
        for _ in range(5):
            if self.r.Broker.active.action.startswith('bots.'):break
            self.assertTrue(self.h.discovery_reply())
        self.assertEqual(job.confirmed,1)
        self.assertEqual(self.r.Broker.active.command,'playerbots bot addclass '+job.slot['class'])
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertEqual(sum(c.startswith('playerbots bot addclass ') for c in commands),2)
        self.assertEqual(commands[2:4],['help playerbots','playerbots access status --format json'])

    def test_native_roster_preserves_online_offline_classes_and_duplicate_random_bot(self):
        rows,online=self.pb.ParseRoster(self.pb,'Bot roster: +Botname DeathKnight, -Offline Priest, +Botname DeathKnight')
        self.assertEqual(rows.Botname['class'],'dk');self.assertTrue(online.Botname);self.assertFalse(rows.Offline.online)
        self.assertEqual(len(list(rows.keys())),2)
        empty=self.pb.ParseRoster(self.pb,'Bot roster: ');self.assertEqual(len(list(empty[0].keys())),0)
        for body in ['Error: Bot roster: ', 'Bot roster: +Bad Monk','Bot roster: +Same Mage, -Same Mage','Bot roster: +Bad Mage\nextra','Bot roster: +Bad Mage, ']:
            self.assertIsNone(self.pb.ParseRoster(self.pb,body)[0])

    def test_failed_roster_keeps_observations_but_revokes_freshness(self):
        self.pb.ReadRoster(self.pb);self.h.reply('Bot roster: +Botname Mage')
        self.pb.ReadRoster(self.pb);self.h.reply('permission denied',final='f')
        self.assertEqual(self.pb.records.Botname['class'],'mage');self.assertFalse(self.pb.rosterValid)
        self.assertEqual(self.pb.Whisper(self.pb,'Botname','follow')[1],'unavailable')

    def test_party_plan_counts_player_and_preserves_existing_humans(self):
        self.members.append(dict(name='Human',guid='Player-2',**{'class':'mage'}));self.install_group()
        plan=self.plan();self.assertEqual(plan.size,5);self.assertEqual(plan.missing,3)
        existing=[s.member.name for _,s in plan.slots.items() if s.member]
        self.assertEqual(sorted(existing),['Human','Tester']);self.assertFalse(plan.actualRolesVerified)
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_raid25_suggestion_keeps_spec_variety_as_intent_not_verified_roles(self):
        plan=self.plan('raid25');classes={};specs={}
        for _,slot in plan.slots.items():
            classes[slot['class']]=classes.get(slot['class'],0)+1
            if slot.role=='dps':specs.setdefault(slot['class'],[]).append(slot.spec)
            allowed=self.r.PreparationSpecs[slot['class']][slot.role]
            self.assertIn(slot.spec,list(allowed.values()))
        self.assertEqual(classes,dict(paladin=4,dk=3,shaman=3,druid=3,priest=2,warlock=3,mage=2,hunter=2,rogue=2,warrior=1))
        self.assertEqual(sorted(specs['shaman']),['elemental','enhancement']);self.assertEqual(sorted(specs['druid']),['balance','cat'])
        self.assertEqual(sorted(specs['warlock']),['affliction','affliction','demonology']);self.assertFalse(plan.actualRolesVerified)

    def test_profile_adapts_to_priest_player_without_adding_a_sixth_member(self):
        self.members[0]['class']='priest';self.install_group();plan=self.plan(own='healer')
        own=next(s for _,s in plan.slots.items() if s.member)
        self.assertEqual((own['class'],own.role,own.spec),('priest','healer','discipline'))
        self.assertEqual(plan.missing,4);self.assertEqual(len(plan.slots),5)

    def test_all_six_profiles_fit_exact_size_and_requested_role_counts(self):
        for _,profile in self.pb.teamProfiles.items():
            with self.subTest(profile=profile.id):
                plan=self.plan(profile.id);roles={'tank':0,'healer':0,'dps':0}
                for _,slot in plan.slots.items():roles[slot.role]+=1
                self.assertEqual(roles,{r:profile[r] for r in roles});self.assertEqual(len(plan.slots),profile.size)
                self.assertEqual(plan.missing,profile.size-1)

    def test_invalid_quota_role_and_overfull_group_never_send(self):
        counts,roles,size=self.pb.DefaultRecipe(self.pb,'party5',self.roles())
        counts.mage=2;self.assertEqual(self.pb.PlanTeam(self.pb,size,counts,roles,self.roles())[1],'team_classes_invalid')
        counts.mage=1;roles.dps=4;self.assertEqual(self.pb.PlanTeam(self.pb,size,counts,roles,self.roles())[1],'team_roles_invalid')
        roles.dps=3;counts.paladin=0;counts.mage=2
        self.assertEqual(self.pb.PlanTeam(self.pb,size,counts,roles,self.roles())[1],'team_class_overflow')
        for i in range(5):self.members.append(dict(name='Human'+chr(65+i),guid='Other-'+str(i),**{'class':'mage'}))
        self.install_group();self.assertEqual(self.pb.PlanTeam(self.pb,5,counts,roles,self.roles())[1],'roster_overfull')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_impossible_role_recipe_is_rejected_without_claiming_class_is_spec(self):
        counts={c:0 for c in CLASSES};counts['paladin']=1;counts['mage']=4
        result=self.pb.PlanTeam(self.pb,5,self.h.table(**counts),self.h.table(tank=1,healer=1,dps=3),self.roles())
        self.assertEqual(result[1],'team_roles_impossible')
        self.assertEqual(self.pb.PlanTeam(self.pb,5,self.h.table(**counts),self.h.table(tank=1,healer=1,dps=3),self.roles('bad'))[1],'team_role_class')

    def test_unknown_guid_class_and_duplicate_name_do_not_form_a_snapshot(self):
        self.members.append(dict(name='Tester',guid='Other',**{'class':'mage'}));self.install_group()
        self.assertEqual(self.pb.GroupSnapshot(self.pb)[1],'team_snapshot_unknown')
        self.members.pop();self.install_group();self.h.lua.globals().teamUnits.player['class']='MONK'
        self.assertEqual(self.pb.GroupSnapshot(self.pb)[1],'team_snapshot_unknown')

    def test_serial_party_build_requires_a_group_join_and_fresh_bot_readback(self):
        job=self.start();self.assertEqual(len(self.h.lua.globals().sent),1)
        self.h.reply('Add class '+job.slot['class']);self.h.reply('Bot roster: ')
        self.assertEqual(job.state,'waiting');self.assertEqual(job.confirmed,0)
        self.assertEqual(len(self.h.lua.globals().sent),2)
        self.add_member(job);self.pb.RequestTeamReadback(self.pb,job);self.h.reply(self.roster())
        self.assertEqual(job.confirmed,1);self.assertEqual(self.r.Broker.active.action,'bots.addclass')
        while job.state!='membership_complete':self.confirm_one(job)
        self.assertEqual(job.confirmed,4);self.assertEqual(len(self.members),5)
        self.assertIsNone(self.r.db.teamRecovery);self.assertFalse(job.plan.actualRolesVerified)
        self.assertIsNone(self.pb.teamDriver.GetScript(self.pb.teamDriver,'OnUpdate'))

    def test_serial_raid_build_observes_native_party_to_raid_conversion(self):
        job=self.start('raid10')
        while job.state!='membership_complete':self.confirm_one(job)
        self.assertEqual(job.confirmed,9);self.assertEqual(self.h.lua.globals().teamRaid,10)
        self.assertEqual(len(self.h.lua.globals().sent),18)
        self.assertFalse(job.plan.actualRolesVerified)

    def test_full_raid25_recruits24_unique_members_with_no_extra_request_at_capacity(self):
        job=self.start('raid25')
        for _ in range(24):self.confirm_one(job)
        self.assertEqual(job.state,'membership_complete');self.assertEqual(job.confirmed,24)
        self.assertEqual(len(self.members),25);self.assertEqual(self.h.lua.globals().teamRaid,25)
        self.assertEqual(len(self.h.lua.globals().sent),48);self.assertIsNone(self.r.Broker.active);self.assertIsNone(self.r.db.teamRecovery)

    def test_all_supported_player_class_roles_can_adapt_every_suggested_profile(self):
        for _,profile in self.pb.teamProfiles.items():
            for class_token in CLASSES:
                for role in self.pb.teamSpecs[class_token].keys():
                    with self.subTest(profile=profile.id,player_class=class_token,role=role):
                        self.members[0]['class']=class_token;self.install_group()
                        counts,wanted,size=self.pb.DefaultRecipe(self.pb,profile.id,self.roles(role))
                        plan=self.pb.PlanTeam(self.pb,size,counts,wanted,self.roles(role));self.assertNotIsInstance(plan,tuple)
                        actual={key:0 for key in ['tank','healer','dps']}
                        for _,slot in plan.slots.items():actual[slot.role]+=1
                        self.assertEqual(actual,dict(tank=profile.tank,healer=profile.healer,dps=profile.dps));self.assertEqual(plan.missing,profile.size-1)
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_handler_completion_without_a_matching_login_never_advances(self):
        job=self.start();self.h.reply(['Failure: control denied','Add class '+job.slot['class']]);self.h.reply('Bot roster: ')
        self.h.lua.globals().clock=31;self.pb.TeamTick(self.pb)
        self.assertEqual(job.state,'uncertain');self.assertEqual(job.confirmed,0)
        self.assertEqual(len(self.h.lua.globals().sent),2);self.assertIsNotNone(self.r.db.teamRecovery)

    def test_wrong_class_or_multiple_joiners_stop_without_another_request(self):
        for mode in ['wrong_class','two_joiners']:
            with self.subTest(mode=mode):
                self.setUp();job=self.start();self.add_member(job,**({'class':'rogue'} if mode=='wrong_class' else {}))
                if mode=='two_joiners':self.add_member(job)
                self.h.reply('Add class '+job.slot['class']);self.h.reply(self.roster())
                self.assertEqual(job.state,'changed');self.assertEqual(job.confirmed,0)
                self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_group_join_without_positive_native_bot_roster_is_not_success(self):
        job=self.start();self.add_member(job);self.h.reply('Add class '+job.slot['class']);self.h.reply('Bot roster: ')
        self.assertEqual(job.state,'waiting');self.assertEqual(job.confirmed,0)

    def test_timeout_keeps_recovery_and_never_resends_class_request(self):
        job=self.start();self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(job.state,'uncertain');self.assertIsNotNone(self.r.db.teamRecovery)
        self.assertEqual(len(self.h.lua.globals().sent),1)
        self.assertEqual(self.pb.StartTeam(self.pb,self.plan())[1],'team_recovery_required')
        self.assertIsNone(self.pb.teamDriver.GetScript(self.pb.teamDriver,'OnUpdate'))

    def test_reload_recovers_one_observed_bot_without_resuming_assembly(self):
        job=self.start();self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        def plain(v):return {k:plain(x) for k,x in v.items()} if lua_type(v)=='table' else v
        saved=plain(self.r.db);self.assertNotIn('name',saved['teamRecovery']);self.assertNotIn('command',saved['teamRecovery'])
        self.add_member(job)
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),saved=saved);self.r=self.h.rt;self.pb=self.r.modules.playerbots;self.h.connect();self.install_group()
        self.assertEqual(len(self.h.lua.globals().sent),0);self.pb.RecoverTeam(self.pb);self.h.reply(self.roster())
        self.assertIsNone(self.r.db.teamRecovery);self.assertIsNone(self.pb.teamJob)
        self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_stop_preserves_sent_request_and_cancels_only_own_queued_step(self):
        job=self.start();self.pb.StopTeam(self.pb);self.assertEqual(job.state,'stopped')
        self.h.reply('Add class '+job.slot['class']);self.assertEqual(len(self.h.lua.globals().sent),1)
        self.assertIsNotNone(self.r.db.teamRecovery)
        self.pb.ForgetTeamRecovery(self.pb);self.assertIsNone(self.r.db.teamRecovery)
        self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_global_stop_halts_team_without_undoing_active_login(self):
        job=self.start();self.r.Broker.Stop(self.r.Broker);self.assertEqual(job.state,'stopped')
        self.assertIsNotNone(self.r.Broker.active);self.assertIsNotNone(self.r.db.teamRecovery)

    def test_combat_leader_lfg_and_context_gates_block_start(self):
        for script,error in [('combat=true','combat'),('GetPartyLeaderIndex=function() return 1 end','team_leader_required'),
                             ('IsPartyLFG=function() return true end','team_context_blocked'),
                             ('GetInstanceInfo=function() return "Arena","arena",1 end','team_context_blocked')]:
            with self.subTest(error=error):
                self.setUp();self.members.append(dict(name='Human',guid='Player-2',**{'class':'mage'}));self.install_group()
                plan=self.plan();self.h.lua.execute(script)
                self.assertEqual(self.pb.StartTeam(self.pb,plan)[1],error);self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_expired_mutated_and_changed_group_plans_are_not_sent(self):
        plan=self.plan();self.h.lua.globals().clock=30.001
        self.assertEqual(self.pb.StartTeam(self.pb,plan)[1],'team_plan_changed')
        self.h.lua.globals().clock=0;plan.slots[1]['class']='mage'
        self.assertEqual(self.pb.StartTeam(self.pb,plan)[1],'team_plan_changed')
        plan=self.plan();self.members.append(dict(name='Human',guid='Player-2',**{'class':'mage'}));self.install_group()
        self.assertEqual(self.pb.StartTeam(self.pb,plan)[1],'team_plan_changed');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_mid_run_leader_or_member_loss_stops_further_mutations(self):
        job=self.start();self.add_member(job);self.h.reply('Add class '+job.slot['class'])
        self.h.lua.execute('GetPartyLeaderIndex=function() return 1 end');self.h.reply(self.roster())
        self.assertEqual(job.state,'uncertain');self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_readback_queries_are_bounded_and_stop_at_deadline(self):
        job=self.start();self.h.reply('Add class '+job.slot['class']);self.h.reply('Bot roster: ')
        for now in [2,10,18,26]:
            self.h.lua.globals().clock=now;self.pb.TeamTick(self.pb)
            if self.r.Broker.active:self.h.reply('Bot roster: ')
        self.assertEqual(job.reads,4);self.assertEqual(len(self.h.lua.globals().sent),5)
        self.h.lua.globals().clock=30;self.pb.TeamTick(self.pb);self.assertEqual(job.state,'uncertain')

    def test_team_ui_defaults_and_planning_send_nothing_and_long_review_scrolls(self):
        self.h.lua.execute('function GetTalentTabInfo(i) return "Talent", "icon", i==2 and 71 or 0 end')
        self.r.Open(self.r,'playerbots');self.r.runtime.drafts.playerbots.panel='team';self.r.Render(self.r)
        def button(key):return next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,key))
        self.assertEqual(len(self.h.lua.globals().sent),0)
        if not os.environ.get('REALMTOOLS_INSPECTDATA_CORE'):
            from integration_contracts import prepare_peer
            prepare_peer()
        from pathlib import Path
        self.h.lua.execute(Path(os.environ['REALMTOOLS_INSPECTDATA_CORE']).read_text(encoding='utf-8'))
        button('simple_build').callback();self.assertEqual(self.r.Broker.active.action,'bots.list');self.h.reply('Bot roster: ')
        self.assertEqual(self.pb.teamPlan.missing,9);self.assertEqual(len(self.h.lua.globals().sent),2)
        self.r.ShowDetails(self.r,'X'*5000)
        self.assertGreater(self.r.window.review.content.GetHeight(self.r.window.review.content),260)
        self.assertEqual(len(self.h.lua.globals().sent),2)
