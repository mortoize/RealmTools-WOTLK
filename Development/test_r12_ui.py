"""Actual native UI entry points share current capability evidence."""
import json
import os
import unittest
from harness import Harness
from group_fixture import install_group


class AvailabilityUITests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get("REALMTOOLS_TEST_SOURCE"));self.r=self.h.rt
        self.a=self.r.Access;self.a.BuildRegistry(self.a)

    def pb_player(self):
        self.r.runtime.connection="present"
        e=self.r.JSON.Decode(json.dumps({"realmId":"1","data":{"module":"Playerbots.Use","accountId":"1",
            "ownAccess":True,"gmBypass":False,"moduleState":"enabled","runtimeReady":True}}))
        self.a.ApplyOwn(self.a,"playerbots",e.data,e)
        self.a.ParseHelp(self.a,"playerbots",self.h.table(state="handler_complete",
            lines=self.h.lua.table_from(["Possible subcommands:","|- bot","|- access"])))

    def visible_modules(self):
        return {k for k,b in self.r.window.moduleButtons.items() if b.IsShown(b)}

    def buttons(self):
        return [f.GetText(f) for _,f in self.r.Widgets.active.items() if f.kind=="button" and f.IsShown(f)]

    def test_unknown_and_saved_gm_pref_show_only_core_without_operational_tabs(self):
        self.r.db.gmView=True;self.r.Open(self.r,"quick")
        self.assertEqual(self.r.uiModule,"core")
        self.assertEqual(self.visible_modules(),set())
        self.assertFalse(self.r.window.gmCheck.IsShown(self.r.window.gmCheck))
        self.r.Navigate(self.r,"ff","apply")
        self.assertEqual(self.r.uiModule,"core")
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_player_use_shows_pb_only_without_global_admin_or_ff_builder_tab(self):
        self.pb_player();self.r.Open(self.r,"playerbots")
        self.assertEqual(self.visible_modules(),{"bots"})
        self.assertFalse(self.r.window.gmCheck.IsShown(self.r.window.gmCheck))
        self.r.Navigate(self.r,"bots","team")
        self.assertNotIn(self.r.Text(self.r,"team_preparation"),self.buttons())
        self.assertFalse(self.r.PageAvailable(self.r,"bots","catalog"))
        self.assertFalse(self.r.PageAvailable(self.r,"gm","quick"))

    def test_gm_mode_off_keeps_granted_tools_and_gm_rank_hides_admin_ff(self):
        self.h.connect();self.a.rank=2;self.r.runtime.gmMode=False
        self.r.Open(self.r,"fastforward")
        self.assertIn("ff",self.visible_modules())
        self.assertNotIn("reserve",{k for k in self.r.window.navigation})
        self.assertIn("apply",{k for k in self.r.window.navigation})
        self.r.SetGMView(self.r,False)
        self.assertEqual(self.r.uiModule,"ff")
        self.assertTrue(self.r.window.gmCheck.IsShown(self.r.window.gmCheck))

    def test_native_search_and_direct_forms_respect_internal_ff_rank_and_dm_use(self):
        self.h.connect();self.a.rank=2;self.r.Open(self.r,"fastforward")
        for path in ["ff reserve","ff restore"]:
            route=self.r.Native.byCommand[path]
            self.assertFalse(self.a.Native(self.a,self.r.Native.byId[route]))
            self.assertEqual(self.r.OpenNative(self.r,route)[1],"r12_no_permission")
            self.assertEqual(self.r.uiModule,"ff")
        self.a.rank=3
        self.assertTrue(self.a.Native(self.a,self.r.Native.byId[self.r.Native.byCommand["ff reserve"]]))
        access=self.r.modules.dungeonmaster.access;access.ownAccess=False;access.groupCoverage=False
        self.assertFalse(self.a.Native(self.a,self.r.Native.byId[self.r.Native.byCommand["dm start"]]))

    def test_partial_rbac_hides_checkbox_and_money_without_hiding_other_grants(self):
        self.h.connect()
        for path in ["gm on","gm off","modify money"]:self.a.commands[path].allowed=False
        self.r.Open(self.r,"quick")
        self.assertFalse(self.r.window.gmCheck.IsShown(self.r.window.gmCheck))
        self.assertIn(self.r.Text(self.r,"revive"),self.buttons())
        self.r.Navigate(self.r,"gm","character")
        self.assertNotIn(self.r.Text(self.r,"money"),self.buttons())
        self.r.SetGMMode(self.r,True)
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_expired_gm_checkbox_renews_native_help_before_exactly_one_toggle(self):
        self.h.connect();self.a.ttl=30;self.r.Open(self.r,"quick")
        self.h.lua.globals().clock=31
        self.r.SetGMMode(self.r,True)
        self.assertEqual(self.r.Broker.active.command,"help gm")
        self.assertIsNone(self.r.runtime.gmMode)
        self.h.reply(["Possible subcommands:","|- on","|- off"])
        self.assertEqual(self.r.Broker.active.command,"gm on")
        self.h.reply();self.assertTrue(self.r.runtime.gmMode)
        self.assertEqual([row[2][5:] for _,row in self.h.lua.globals().sent.items()],["help gm","gm on"])

    def test_stop_during_gm_permission_renewal_clears_pending_without_toggle(self):
        self.h.connect();self.a.ttl=30;self.r.Open(self.r,"quick");self.h.lua.globals().clock=31
        self.r.SetGMMode(self.r,True);self.r.Broker.Stop(self.r.Broker)
        self.h.reply(["Possible subcommands:","|- on","|- off"])
        self.assertFalse(self.r.runtime.gmModePending);self.assertIsNone(self.r.runtime.gmMode)
        self.assertEqual([row[2][5:] for _,row in self.h.lua.globals().sent.items()],["help gm"])

    def test_dm_group_changes_debounce_and_late_coverage_cannot_restore_in(self):
        self.h.connect();self.r.db.dmActivity=self.h.table(owner=self.r.Identity(self.r),active=True)
        self.r.modules.dungeonmaster.access.ownAccess=False
        self.r.modules.playerbots.rosterAt=0  # This scenario changes only DM group coverage.
        self.r.modules.fastforward.observedAt=0;self.r.modules.treasure.observedAt=0
        self.r.Open(self.r,"dungeonmaster")
        for _ in range(3):self.a.GroupChanged(self.a)
        self.h.lua.globals().clock=.49;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.h.lua.globals().sent),0)
        self.h.lua.globals().clock=.51;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.Broker.active.command,"dm access status --format json")
        self.a.GroupChanged(self.a)
        def finish(coverage):
            data=dict(module="DM.Use",accountId="1",ownAccess=False,gmBypass=True,moduleState="enabled",groupCoverage=coverage)
            self.h.reply();body=json.dumps(dict(schemaVersion=1,ok=True,realmId="1",evaluatedAt="2026-12-14T12:00:00Z",data=data),separators=(",",":"))
            for i in range(0,len(body),240):self.r.Deferred.Receive(self.r.Deferred,body[i:i+240])
        finish(True)
        self.assertFalse(self.a.Allowed(self.a,"dm.in")[0])
        self.h.lua.globals().clock=1.02;self.r.Broker.Tick(self.r.Broker);finish(False)
        self.assertFalse(self.a.Allowed(self.a,"dm.in")[0]);self.assertTrue(self.a.Allowed(self.a,"dm.leave"))
        self.assertEqual(len(self.h.lua.globals().sent),2)
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,"OnUpdate"))

    def test_expired_group_control_renews_access_and_roster_then_dispatches_once(self):
        for changed in [False,True]:
            self.setUp();self.h.connect();self.a.ttl=30
            install_group(self.h,[dict(name="Tester",guid="Player-1",**{"class":"paladin"}),dict(name="Botname",guid="Player-2",**{"class":"mage"})])
            pb=self.r.modules.playerbots;pb.ReadRoster(pb);self.h.reply("Bot roster: +Botname Mage")
            self.r.Open(self.r,"playerbots")
            self.r.runtime.botSelection=self.h.table(**{"Player-2":self.h.table(name="Botname",guid="Player-2",**{"class":"mage"},identity=self.r.Identity(self.r))})
            self.h.lua.globals().clock=31;self.r.DispatchSelectedBots(self.r,"follow")
            self.assertEqual(self.r.Broker.active.command,"help playerbots")
            if changed:self.r.runtime.inputRevision=(self.r.runtime.inputRevision or 0)+1
            while self.r.Broker.active and self.r.Broker.active.action!="bots.list":self.assertTrue(self.h.discovery_reply())
            self.assertEqual(self.r.Broker.active.action,"bots.list");self.h.reply("Bot roster: +Botname Mage")
            self.assertEqual(len(self.h.lua.globals().chat),0 if changed else 1)
            if not changed:self.assertEqual(tuple(self.h.lua.globals().chat[1][i] for i in range(1,5)),("follow","WHISPER",None,"Botname"))

    def test_missing_module_hides_tab_search_favorite_and_direct_native_entry(self):
        self.h.connect();self.r.modules.fastforward.presence="unknown"
        route=self.r.Native.byCommand["ff apply"];self.r.db.favorites=self.h.table()
        self.r.db.favorites[route]=True
        self.r.Open(self.r,"quick");self.assertNotIn("ff",self.visible_modules())
        self.assertNotIn("ff apply",self.buttons())
        self.r.OpenNative(self.r,route)
        self.assertNotEqual(self.r.page,"native")
        self.r.Navigate(self.r,"gm","catalog")
        self.r.runtime.drafts.catalog.query="ff"
        self.r.Render(self.r)
        self.assertFalse(any(s.startswith("ff ") for s in self.buttons()))
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_saved_admin_child_falls_back_to_first_permitted_child(self):
        self.h.connect();self.a.rank=2;self.r.db.ui.modules=self.h.table(ff="reserve")
        self.r.Open(self.r,"quick")
        b=self.r.window.moduleButtons.ff;b.GetScript(b,"OnClick")(b)
        self.assertEqual((self.r.uiModule,self.r.uiPage),("ff","apply"))

    def test_expired_original_click_renews_read_only_then_sends_once(self):
        self.h.connect();self.a.ttl=30;self.r.Open(self.r,"quick")
        self.r.window.name.edit.SetText(self.r.window.name.edit,"Other")
        self.h.lua.globals().clock=31
        ticket=self.r.Perform(self.r,"gm.revive",self.h.table(name="Other"))
        self.assertEqual(ticket.state,"checking")
        self.assertEqual(self.r.Broker.active.command,"commands")
        self.assertTrue(self.h.discovery_reply())
        # Discovery may queue other read-only scopes; the explicit write has priority.
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertEqual(commands.count("revive Other"),1)
        self.assertEqual(self.r.Broker.active.command,"revive Other")

    def test_target_change_during_permission_renewal_cancels_original_intent(self):
        self.h.connect();self.a.ttl=30;self.r.Open(self.r,"quick")
        self.r.window.name.edit.SetText(self.r.window.name.edit,"Other")
        self.h.lua.globals().clock=31
        self.r.Perform(self.r,"gm.revive",self.h.table(name="Other"))
        self.h.lua.globals().targetGUID="Changed"
        self.h.discovery_reply()
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertFalse(any(c.startswith("revive ") for c in commands))

    def test_denial_during_renewal_never_sends_original_mutation(self):
        self.h.connect();self.a.ttl=30;self.r.Open(self.r,"quick")
        self.r.window.name.edit.SetText(self.r.window.name.edit,"Other")
        self.h.lua.globals().clock=31
        self.r.Perform(self.r,"gm.revive",self.h.table(name="Other"))
        self.h.reply(["Available commands:","|- help"])
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertFalse(any(c.startswith("revive ") for c in commands))
        self.assertIsNone(self.r.runtime.permissionIntent)

    def test_stop_during_renewal_cancels_original_intent(self):
        self.h.connect();self.a.ttl=30;self.r.Open(self.r,"quick")
        self.r.window.name.edit.SetText(self.r.window.name.edit,"Other")
        self.h.lua.globals().clock=31
        self.r.Perform(self.r,"gm.revive",self.h.table(name="Other"))
        self.r.Broker.Stop(self.r.Broker);self.h.discovery_reply()
        commands=[row[2][5:] for _,row in self.h.lua.globals().sent.items()]
        self.assertFalse(any(c.startswith("revive ") for c in commands))
        self.assertIsNone(self.r.runtime.permissionIntent)
