import os
import unittest
from pathlib import Path
from harness import Harness


class InviteTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.pb=self.r.modules.playerbots;self.h.connect()
        self.h.lua.globals().targetName='Worldbot';self.h.lua.globals().targetGUID='World-1'
        self.h.lua.execute('ChatFrame_OpenChat=function(text) nativeDraft=text end;invites={};InviteUnit=function(name) invites[#invites+1]=name end')

    def owner(self):
        self.h.lua.execute('''
            MortoizesRaidCooldowns={db={enabled=true,sentinel="keep"},revision="different_release_label"}
            function MortoizesRaidCooldowns:ManagementGuildKey() return "TestGuild" end
            function MortoizesRaidCooldowns:UpdateRaidServiceEvents() self.wake=(self.wake or 0)+1 end
        ''')
        self.h.lua.execute(Path(os.environ['REALMTOOLS_MRC_INVITATIONS']).read_text(encoding='utf-8-sig'))
        return self.h.lua.globals().MortoizesRaidCooldowns

    def intent(self):
        result=self.pb.PrepareInvite(self.pb,'Worldbot',5);self.assertNotIsInstance(result,tuple,result);return result

    def test_missing_or_incompatible_owner_never_takes_over_invitation(self):
        self.assertEqual(self.pb.PrepareInvite(self.pb,'Worldbot',5)[1],'bot_invite_owner_missing')
        self.h.lua.execute('MortoizesRaidCooldowns={QueuePlayerInvite=function() error("must not call") end}')
        self.assertEqual(self.pb.PrepareInvite(self.pb,'Worldbot',5)[1],'bot_invite_owner_missing')
        self.assertEqual(len(self.h.lua.globals().invites),0)

    def test_actual_owner_queues_then_performs_native_invite_without_consumer_sv_writes(self):
        owner=self.owner();intent=self.intent();self.assertEqual(len(self.h.lua.globals().invites),0)
        result=self.pb.RunInvite(self.pb,intent);self.assertEqual(result.state,'queued')
        self.assertEqual(len(owner.inviteQueue),1);self.assertEqual(len(self.h.lua.globals().invites),0)
        self.assertEqual(owner.db.sentinel,'keep');owner.InvitationTick(owner,0)
        self.assertEqual(self.h.lua.globals().invites[1],'Worldbot');self.assertEqual(result.state,'queued')
        self.assertEqual(self.pb.ReadInvite(self.pb),'queued')

    def test_membership_is_confirmed_by_exact_native_guid(self):
        self.owner();self.pb.RunInvite(self.pb,self.intent())
        self.h.lua.execute('''
            oldUnitName=UnitName;oldUnitGUID=UnitGUID
            function GetNumPartyMembers() return 1 end
            function UnitName(unit) if unit=="party1" then return "Worldbot" end;return oldUnitName(unit) end
            function UnitGUID(unit) if unit=="party1" then return "World-1" end;return oldUnitGUID(unit) end
        ''')
        self.assertEqual(self.pb.ReadInvite(self.pb),'joined')

    def test_owner_replacement_or_disappearance_blocks_unsubmitted_intent_and_recovers(self):
        self.owner();intent=self.intent();self.h.lua.globals().MortoizesRaidCooldowns=None
        self.assertEqual(self.pb.RunInvite(self.pb,intent)[1],'team_plan_changed')
        self.owner();new_intent=self.intent();self.assertEqual(self.pb.RunInvite(self.pb,new_intent).state,'queued')
        self.assertEqual(len(self.h.lua.globals().invites),0)

    def test_stop_returns_to_original_owner_and_preserves_other_invite_sources(self):
        owner=self.owner();owner.QueuePlayerInvite(owner,'Otherperson','manual',5)
        self.pb.RunInvite(self.pb,self.intent());self.assertEqual(len(owner.inviteQueue),2)
        self.pb.StopInvites(self.pb);self.assertEqual(len(owner.inviteQueue),1)
        self.assertEqual(owner.inviteQueue[1].name,'Otherperson');self.assertEqual(self.pb.inviteRequest.state,'stopped')
        self.assertEqual(len(self.h.lua.globals().invites),0)

    def test_native_fallback_only_prefills_blizzard_chat_and_never_submits(self):
        self.assertTrue(self.pb.NativeInviteDraft(self.pb,'Worldbot'))
        self.assertEqual(self.h.lua.globals().nativeDraft,'/invite Worldbot')
        self.assertEqual(len(self.h.lua.globals().invites),0);self.assertEqual(len(self.h.lua.globals().chat),0)
        self.assertEqual(self.pb.NativeInviteDraft(self.pb,'A\n/run bad')[1],'unavailable')

    def test_changed_target_rights_and_future_schema_prevent_invite(self):
        owner=self.owner();intent=self.intent();self.h.lua.globals().targetGUID='Changed'
        self.assertEqual(self.pb.RunInvite(self.pb,intent)[1],'team_plan_changed')
        self.h.lua.globals().targetGUID='World-1';owner.db.enabled=False
        self.assertEqual(self.pb.PrepareInvite(self.pb,'Worldbot',5)[1],'team_leader_required')
        owner.db.enabled=True;intent=self.intent();self.r.readOnly=True
        self.assertEqual(self.pb.RunInvite(self.pb,intent)[1],'readonly');self.assertEqual(len(self.h.lua.globals().invites),0)

    def test_expired_invite_result_is_uncertain_not_automatically_requeued(self):
        owner=self.owner();self.pb.RunInvite(self.pb,self.intent());self.h.lua.globals().clock=30
        self.assertEqual(self.pb.ReadInvite(self.pb),'uncertain');self.assertEqual(len(owner.inviteQueue),1)
        self.assertEqual(len(self.h.lua.globals().invites),0)
