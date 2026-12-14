"""Permission evidence, not GM presentation preferences."""
import json
import os
import unittest
from harness import Harness


class AccessEvidenceTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get("REALMTOOLS_TEST_SOURCE"));self.r=self.h.rt
        self.a=self.r.Access;self.a.BuildRegistry(self.a)

    def help(self,parent,*lines,state="handler_complete"):
        return self.a.ParseHelp(self.a,parent,self.h.table(state=state,lines=self.h.lua.table_from(lines)))

    def own(self,module="playerbots",allowed=True,gm=False,**fields):
        d={"module":"Playerbots.Use" if module=="playerbots" else "DM.Use","accountId":"42",
           "ownAccess":allowed,"gmBypass":gm,"moduleState":"enabled",
           **({"runtimeReady":True} if module=="playerbots" else {"groupCoverage":False}),**fields}
        e=self.r.JSON.Decode(json.dumps({"realmId":"1","data":d}))
        return self.a.ApplyOwn(self.a,module,e.data,e)

    def test_unknown_and_saved_gm_view_never_grant_command_permission(self):
        self.r.db.gmView=True;self.r.runtime.gmMode=True
        self.assertFalse(self.a.Command(self.a,"gm on"))
        self.assertFalse(self.a.Feature(self.a,"gm.mode"))
        self.assertFalse(self.a.Allowed(self.a,"gm.money")[0])

    def test_complete_native_help_grants_exact_leaves_not_ellipsis_parent(self):
        self.assertTrue(self.help("","Available commands:","|- gm ...","|- revive"))
        self.assertFalse(self.a.Command(self.a,"gm"))
        self.assertTrue(self.a.Command(self.a,"revive"))
        self.assertTrue(self.help("gm","Possible subcommands:","|- on","|- off"))
        self.assertTrue(self.a.Feature(self.a,"gm.mode"))
        self.assertFalse(self.a.Command(self.a,"gm fly"))

    def test_transport_success_empty_invalid_and_incomplete_help_are_not_grants(self):
        for lines,state in [(("Invalid command.",),"handler_complete"),(("|- on",),"timeout"),
                            (("|- on unexpected suffix",),"handler_complete")]:
            self.assertFalse(self.help("gm",*lines,state=state))
            self.assertFalse(self.a.Command(self.a,"gm on"))

    def test_use_permission_does_not_grant_global_bot_admin_or_gm_checkbox(self):
        self.assertTrue(self.own())
        self.help("playerbots","Possible subcommands:","|- bot","|- access")
        self.assertTrue(self.a.Feature(self.a,"pb.control"))
        self.assertFalse(self.a.Feature(self.a,"pb.admin"))
        self.assertFalse(self.a.Feature(self.a,"gm.mode"))

    def test_gm_bypass_mode_off_does_not_imply_admin_ff_permissions(self):
        self.own(gm=True);self.r.modules.fastforward.presence="present"
        self.help("ff","Possible subcommands:","|- apply","|- preview","|- reserve","|- restore")
        self.r.runtime.gmMode=False;self.a.rank=2;self.a.rankAt=0
        self.assertTrue(self.a.Allowed(self.a,"ff.apply"))
        self.assertFalse(self.a.Allowed(self.a,"ff.reserve")[0])
        self.a.rank=3
        self.assertTrue(self.a.Allowed(self.a,"ff.reserve"))
        self.r.modules.fastforward.presence="unknown"
        self.assertFalse(self.a.Allowed(self.a,"ff.apply")[0])

    def test_dm_guest_and_own_run_exit_survive_coverage_loss_separately(self):
        self.own("dungeonmaster",False,groupCoverage=True)
        self.help("dm","Possible subcommands:","|- in","|- out","|- leave")
        self.assertTrue(self.a.Feature(self.a,"dm.player"))
        self.assertTrue(self.a.Allowed(self.a,"dm.in"))
        self.own("dungeonmaster",False,groupCoverage=False)
        self.r.modules.dungeonmaster.MarkActive(self.r.modules.dungeonmaster,True)
        self.assertTrue(self.a.Feature(self.a,"dm.player"))
        self.assertFalse(self.a.Allowed(self.a,"dm.in")[0])
        self.assertTrue(self.a.Allowed(self.a,"dm.leave"))

    def test_explicit_foreign_account_and_cross_realm_do_not_replace_own_access(self):
        self.own()
        self.assertFalse(self.own(accountId="777"))
        self.assertFalse(self.own(accountName="OTHER",localGrant=True))
        self.assertEqual(self.r.modules.playerbots.access.accountId,"42")
        self.assertEqual(self.a.realmId,"1")

    def test_stale_evidence_and_identity_change_revoke_permissions(self):
        self.own();self.help("playerbots","Possible subcommands:","|- bot")
        self.assertTrue(self.a.Feature(self.a,"pb.control"))
        self.h.lua.globals().clock=31
        self.assertFalse(self.a.Feature(self.a,"pb.control"))
        self.help("gm","Possible subcommands:","|- on","|- off")
        self.h.lua.execute('UnitGUID=function() return "Player-other" end')
        self.assertFalse(self.a.Feature(self.a,"gm.mode"))

    def test_action_and_before_wire_guard_reject_revoked_permission(self):
        self.h.connect()
        self.r.Broker.Ping(self.r.Broker)
        op=self.h.build("gm.revive",name="Other")
        self.r.Execute(self.r,op)
        self.a.commands["revive"].allowed=False
        self.h.reply()
        self.assertEqual(op.state,"r12_no_permission")
        self.assertEqual(len(self.h.lua.globals().sent),1)
        self.assertFalse(self.h.build("gm.revive",name="Other")[0])

    def test_cold_native_discovery_is_read_only_and_resolves_real_leaf_permissions(self):
        self.r.ProbeModules(self.r)
        for _ in range(64):
            if not self.r.Broker.active:break
            action=self.r.Broker.active.action
            self.assertTrue(self.h.discovery_reply(),action)
        self.assertIsNone(self.r.Broker.active)
        self.assertTrue(self.a.Feature(self.a,"gm.mode"))
        self.assertTrue(self.a.Feature(self.a,"pb.control"))
        self.assertTrue(self.a.Allowed(self.a,"ff.reserve"))
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertFalse(any(c in ["gm on","gm off"] or c.startswith("ff apply ") for c in commands))
        self.assertLess(len(commands),32)
