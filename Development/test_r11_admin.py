"""Source-shaped PB inventory/access DTOs through the real Lua dispatcher."""
import copy
import json
import os
import unittest
from harness import Harness


def bot(**changes):
    row=dict(guid="42",name="Testbot",accountId="8",accountName="BOTACC",kind="random",
             state="offline",control="autonomous",masterGuid="0",incarnation="inc-1",revision="3",
             sessionEpoch="0",aiEpoch="0",level=80,**{"class":2},race=1,faction=0,map="0",zone="12",instance="0",
             aiState="none",position=dict(x=1,y=2,z=3,orientation=0),humanClient=False,identityReady=True,held=False)
    row.update(changes);return row


class AdminTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get("REALMTOOLS_TEST_SOURCE"));self.r=self.h.rt;self.h.connect()
        self.m=self.r.Admin
        self.h.lua.execute('local f=UnitGUID;UnitGUID=function(u) if u=="player" then return "0x0000000000000001" end;return f(u) end')
        self.h.authorize()

    def data(self,value):
        return self.r.JSON.Decode(json.dumps(value,separators=(",",":")))

    def business(self,value):
        text=json.dumps(dict(schemaVersion=1,ok=True,realmId="1",evaluatedAt="2026-12-14T12:00:00Z",data=value),separators=(",",":"))
        self.h.reply()
        for i in range(0,len(text),240):self.r.Deferred.Receive(self.r.Deferred,text[i:i+240])

    def select(self,**changes):
        self.m.detail=self.data(bot(**changes));self.m.detailIdentity=self.r.Identity(self.r);self.m.detailAt=0

    def dispatch(self,action,**args):return self.r.Run(self.r,action,self.h.table(**args))

    def runtime(self,record,status="queued",operation="op-1"):
        return dict(operationId=operation,status=status,requestId=record.requestId,action=record.action,
                    source="ingame",guid=record.guid,accountId=record.targetAccount,incarnation=record.incarnation,
                    bindingRevision=record.revision,sessionEpoch=record.sessionEpoch,aiEpoch=record.aiEpoch)

    def stored(self,record,status="completed",**extra):
        if record.family=="bot":
            data=dict(operationId="op-1",status=status,requestId=record.requestId,action=record.action,source="ingame",
                      actor="account:1",identity=self.runtime(record),result=self.runtime(record,status),
                      payload=json.dumps(dict(action=record.action,target="guid:"+record.guid,
                          options={record.optionKey:record.optionValue} if record.optionKey else {}),separators=(",",":")))
        else:data=dict(operationId="op-1",status=status,requestId=record.requestId,action=record.action,actor="account:1",accountId=record.targetAccount,payload=record.payload,result=None)
        data.update(extra);return data

    def test_inventory_pages_are_twenty_rows_snapshot_bound_and_ram_bounded(self):
        for n in range(1,5):
            args={} if n==1 else dict(cursor=f"cursor-{n-1}")
            op=self.dispatch("admin.list",**args);self.assertEqual(op.command.count("--page-size 20"),1)
            self.business(dict(snapshotId="snapshot-1",total=80,items=[bot(guid=str(n))],nextCursor=f"cursor-{n}"))
            self.assertEqual(self.m.pages[n]["items"][1].guid,str(n))
        self.assertIsNone(self.m.pages[1]);self.assertEqual(len(list(self.m.pages.items())),3)
        self.assertEqual(len(self.r.accountDB.adminOperations),0)
        for change in ["combat","actor"]:
            self.setUp();self.select();prepared=self.r.Prepare(self.r,"admin.login",self.h.table(guid="42"))
            if change=="combat":self.h.lua.globals().combat=True
            else:self.h.lua.execute('UnitGUID=function() return "0x0000000000000099" end')
            self.assertEqual(self.r.Execute(self.r,prepared)[1],"r11_bot_stale" if change=="combat" else "session_changed")
            self.assertEqual(len(self.h.lua.globals().sent),0);self.assertEqual(len(self.r.accountDB.adminOperations),0)

    def test_cursor_conflict_expiry_foreign_snapshot_and_human_dto_are_not_mutations(self):
        self.dispatch("admin.list",state="online");self.business(dict(snapshotId="s1",total=2,items=[bot(humanClient=True,state="human_online")],nextCursor="c1"))
        self.assertEqual(self.m.pages[1]["items"][1].state,"human_online")
        wire=len(self.h.lua.globals().sent)
        self.assertEqual(self.dispatch("admin.list",cursor="c1",state="offline")[1],"r11_cursor_expired")
        self.h.lua.globals().clock=61
        self.assertEqual(self.dispatch("admin.list",cursor="c1",state="online")[1],"r11_cursor_expired")
        self.assertEqual(len(self.h.lua.globals().sent),wire)
        self.assertFalse(self.r.AdminProtocol.List(self.data(dict(snapshotId="s1",total=22,items=[bot(guid=str(n)) for n in range(1,22)],nextCursor=None))))

    def test_cursor_lease_is_rechecked_after_queue_wait_and_failed_detail_revokes_actions(self):
        self.dispatch("admin.list");self.business(dict(snapshotId="s1",total=2,items=[bot()],nextCursor="c1"))
        self.dispatch("gm.pinfo",name="Tester")
        queued=self.dispatch("admin.list",cursor="c1")
        self.h.lua.globals().clock=60;self.h.reply()
        self.assertEqual(queued.state,"r11_cursor_expired")
        self.assertEqual(len(self.h.lua.globals().sent),2)
        self.h.lua.globals().clock=0;self.select()
        self.dispatch("admin.show",guid="42");self.h.reply("detail denied","f")
        self.assertFalse(self.m.SafeBot(self.m,self.m.detail,"login"))

    def test_four_basic_actions_have_exact_self_selectors_and_never_adopt_into_roster(self):
        for action in ["login","logout","summon","revive"]:
            with self.subTest(action=action):
                self.setUp();self.select(state="offline" if action=="login" else "online")
                self.assertIsNone(self.m.last)
                op=self.dispatch("admin."+action,guid="42")
                self.assertEqual(op.state,"sent");r=self.m.last
                self.assertIn("--request-id "+r.requestId,op.command)
                self.assertEqual(op.command,"playerbots admin "+action+" guid:42"+(" --to guid:1" if action=="summon" else "")+" --request-id "+r.requestId+" --format json")
                self.assertEqual("--to guid:1" in op.command,action=="summon")
                self.business(self.runtime(r));self.assertEqual(r.state,"queued")
                self.assertIsNone(self.r.modules.playerbots.roster)
                self.assertIsNone(self.r.runtime.botSelection)

    def test_human_unknown_held_stale_combat_and_identity_changes_block_before_wire(self):
        for changes in [dict(humanClient=True),dict(identityReady=False),dict(held=True),dict(state="unknown_session")]:
            self.select(**changes);wire=len(self.h.lua.globals().sent)
            self.assertEqual(self.dispatch("admin.login",guid="42")[1],"r11_bot_stale")
            self.assertEqual(len(self.h.lua.globals().sent),wire)
        self.select();self.h.lua.globals().clock=31
        self.assertEqual(self.dispatch("admin.login",guid="42")[1],"r11_bot_stale")
        self.h.lua.globals().clock=0;self.select()
        prepared=self.r.Prepare(self.r,"admin.login",self.h.table(guid="42"))
        self.m.detail.revision="9"
        self.assertEqual(self.r.Execute(self.r,prepared)[1],"r11_bot_stale")
        self.assertEqual(len(self.r.accountDB.adminOperations),0)

    def test_nonrandom_login_requires_current_human_master_and_instance_only_blocks_summon_revive(self):
        self.select(kind="addclass");op=self.dispatch("admin.login",guid="42")
        self.assertIn("--master guid:1",op.command)
        self.h.reply("denied","f")
        self.setUp()  # A separate instance-context scenario, without an unresolved login.
        self.select(state="online",instance="123")
        self.assertFalse(self.m.SafeBot(self.m,self.m.detail,"summon"))
        self.assertFalse(self.m.SafeBot(self.m,self.m.detail,"revive"))
        self.assertTrue(self.m.SafeBot(self.m,self.m.detail,"logout"))

    def test_queued_is_not_done_and_logout_requires_both_native_save_receipts(self):
        self.select(state="online");self.dispatch("admin.logout",guid="42");r=self.m.last;self.business(self.runtime(r))
        self.assertEqual(r.state,"queued")
        self.dispatch("admin.operation",requestId=r.requestId);self.business(self.stored(r,saveReceipts=dict(character=True,ai=False)))
        self.assertEqual(r.state,"uncertain");self.assertEqual(r.reason,"SAVE_RECEIPTS_UNVERIFIED")
        self.dispatch("admin.operation",requestId=r.requestId);self.business(self.stored(r,saveReceipts=dict(character=True,ai=True)))
        self.assertEqual(r.state,"completed")

    def test_foreign_request_actor_payload_and_identity_cannot_complete_operation(self):
        self.select();self.dispatch("admin.login",guid="42");r=self.m.last;self.business(self.runtime(r))
        for edit in [dict(requestId="other"),dict(actor="account:9"),dict(payload='{"action":"logout","target":"guid:42","options":{}}'),dict(identity=self.runtime(r,operation="other"))]:
            self.assertFalse(self.r.AdminProtocol.Operation(self.data(self.stored(r,**edit)),r))
        self.dispatch("admin.operation",requestId=r.requestId);self.business(self.stored(r))
        self.assertEqual(r.state,"completed")

    def test_uncertain_timeout_and_stop_never_replay_or_cancel_native_mutation(self):
        self.select();self.dispatch("admin.login",guid="42");r=self.m.last;self.h.reply()
        self.h.lua.globals().clock=36;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(r.state,"uncertain");self.assertIsNone(r.operationId)
        wire=len(self.h.lua.globals().sent)
        self.r.Broker.Stop(self.r.Broker);self.h.lua.globals().clock=200;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.h.lua.globals().sent),wire)

    def test_access_distinguishes_effective_and_local_and_verifies_queued_receipt(self):
        self.dispatch("module_access.status",module="dungeonmaster",account="Example")
        status=dict(module="DM.Use",accountId="25",accountName="EXAMPLE",ownAccess=True,gmBypass=False,moduleState="enabled",localGrant=False,localDeny=False)
        self.business(status)
        self.assertTrue(self.m.account.data.ownAccess);self.assertFalse(self.m.account.data.localGrant)
        self.assertEqual(self.dispatch("module_access.revoke",module="dungeonmaster",account="Example")[1],"r11_access_stale")
        op=self.dispatch("module_access.grant",module="dungeonmaster",account="Example");r=self.m.last
        self.assertIn("access grant id:25",op.command);self.assertEqual(r.payload,"100001:grant:ID:25")
        self.business(dict(operationId="op-1",status="queued"));self.assertEqual(r.state,"uncertain")
        self.assertFalse(self.r.AdminProtocol.Operation(self.data(self.stored(r,payload="100002:grant:ID:25")),r))
        self.dispatch("module_access.operation",module="dungeonmaster",requestId=r.requestId);self.business(self.stored(r))
        self.assertEqual(r.state,"completed")

    def test_use_and_command_permission_alone_never_authorize_global_admin(self):
        self.r.modules.playerbots.access.gmBypass=False
        self.assertFalse(self.r.PageAvailable(self.r,"bots","catalog"))
        self.assertEqual(self.dispatch("admin.list")[1],"r12_no_permission")
        self.assertEqual(self.dispatch("module_access.status",module="playerbots",account="X")[1],"r12_no_permission")

    def test_operation_journal_is_additive_bounded_private_and_future_schema_readonly(self):
        self.select();self.dispatch("admin.login",guid="42");r=self.m.last;self.business(self.runtime(r))
        row={k:v for k,v in r.items()}
        self.assertNotIn("name",row);self.assertNotIn("command",row);self.assertNotIn("accountName",row)
        saved={"schema":1,"ffJobs":{},"adminSerial":self.r.accountDB.adminSerial,"adminOperations":{r.requestId:row}}
        restored=Harness(os.environ.get("REALMTOOLS_TEST_SOURCE"),account_saved=saved)
        self.assertFalse(restored.rt.Admin.storageError)
        self.assertEqual(restored.rt.accountDB.adminOperations[r.requestId].state,"queued")
        newer=Harness(os.environ.get("REALMTOOLS_TEST_SOURCE"),account_saved={"schema":2,"custom":"preserve"})
        self.assertTrue(newer.rt.Admin.storageError);self.assertEqual(newer.rt.accountDB.custom,"preserve")

    def test_new_ui_routes_render_live_inventory_and_compact_access_without_role_selector(self):
        self.r.Open(self.r)
        # Drain only incidental module reads from Open.
        while self.r.Broker.active:self.h.reply()
        self.r.Navigate(self.r,"bots","catalog")
        self.assertEqual(self.r.Broker.active.action,"admin.list")
        self.business(dict(snapshotId="s1",total=1,items=[bot()],nextCursor=None))
        self.assertEqual(self.r.uiPage,"catalog")
        self.r.Navigate(self.r,"gm","rights")
        labels=[w.GetText(w) for _,w in self.r.Widgets.active.items() if w.kind=="button"]
        self.assertIn(self.r.Text(self.r,"r11_query"),labels)
        self.assertNotIn("Admin mode",labels)

    def test_incomplete_legacy_identity_is_listed_but_never_managed(self):
        value=bot(identityReady=False,incarnation="",aiState="",accountName="")
        self.dispatch("admin.list");self.business(dict(snapshotId="s1",total=1,items=[value],nextCursor=None))
        self.assertEqual(self.m.pages[1]["items"][1].guid,"42")
        self.select(**value)
        self.assertEqual(self.dispatch("admin.login",guid="42")[1],"r11_bot_stale")

    def test_stop_after_sent_mutation_keeps_late_receipt_without_restart_or_second_click(self):
        self.r.Open(self.r);self.select();self.dispatch("admin.login",guid="42");r=self.m.last
        self.assertEqual(self.dispatch("admin.login",guid="42")[1],"r11_bot_stale")
        self.r.Broker.Stop(self.r.Broker);self.business(self.runtime(r))
        self.assertEqual(r.state,"queued");self.assertEqual(len(list(self.m.watches.items())),0)
        wire=len(self.h.lua.globals().sent);self.h.lua.globals().clock=200;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.h.lua.globals().sent),wire)

    def test_polling_is_seven_read_only_checks_then_idle(self):
        self.r.Open(self.r);self.select();self.dispatch("admin.login",guid="42");r=self.m.last;self.business(self.runtime(r))
        for at in [2,5,10,20,40,80,125]:
            self.h.lua.globals().clock=at;self.r.Broker.Tick(self.r.Broker)
            self.assertEqual(self.r.Broker.active.command,"playerbots admin operation op-1 --format json")
            self.business(self.stored(r,status="running"))
        wire=len(self.h.lua.globals().sent);self.h.lua.globals().clock=126;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.h.lua.globals().sent),wire);self.assertEqual(r.state,"running")
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,"OnUpdate"))

    def test_full_unresolved_journal_blocks_before_send_without_evicting_any_record(self):
        self.select()
        for i in range(16):
            r=self.m.NewRecord(self.m,"bot","login");r.targetAccount="8";r.guid=str(100+i)
            self.assertTrue(self.m.Reserve(self.m,r))
        wire=len(self.h.lua.globals().sent);result=self.dispatch("admin.login",guid="42")
        self.assertEqual(result[1],"queue_full");self.assertEqual(len(self.h.lua.globals().sent),wire)
        self.assertEqual(len(list(self.r.accountDB.adminOperations.items())),16)


if __name__=="__main__":unittest.main()
