"""Cold discovery from native full-path help; no Harness.connect permission seed."""
import json
import unittest
from test_access_recovery import RecoveryContract


class NativeDiscoveryContract:
    setUp=RecoveryContract.setUp
    commands=RecoveryContract.commands
    own_reply=RecoveryContract.own_reply
    answer=RecoveryContract.answer
    drain=RecoveryContract.drain
    discover=RecoveryContract.discover
    visible=RecoveryContract.visible

    def help(self,parent,*lines):
        self.a.BuildRegistry(self.a)
        return self.a.ParseHelp(self.a,parent,self.h.table(state='handler_complete',lines=self.h.lua.table_from(lines)))

    def own(self,module='playerbots',**changes):
        self.a.BuildRegistry(self.a);self.a.ProbeOwn(self.a,module);self.h.reply()
        data=dict(module='Playerbots.Use' if module=='playerbots' else 'DM.Use',accountId='1',ownAccess=True,gmBypass=True,moduleState='enabled')
        data.update(dict(runtimeReady=True) if module=='playerbots' else dict(groupCoverage=True));data.update(changes)
        return json.dumps(dict(schemaVersion=1,ok=True,realmId='1',evaluatedAt='2026-12-20T10:32:09Z',data=data),separators=(',',':'))

    def filter(self):
        self.h.lua.execute('''
          systemFilters={}
          function ChatFrame_AddMessageEventFilter(event,callback) systemFilters[event]=callback end
        ''')
        self.r.Deferred.InstallChatFilter(self.r.Deferred)
        return self.h.lua.globals().systemFilters.CHAT_MSG_SYSTEM

    def test_native_full_paths_restore_gm_pb_ff_and_dm_from_cold_login(self):
        self.discover();self.r.Open(self.r,'playerbots')
        self.assertTrue({'gm','bots','ff','dm'}<=self.visible())
        self.assertTrue(self.a.Feature(self.a,'gm.mode'));self.assertTrue(self.a.Feature(self.a,'pb.control'))
        self.assertTrue(self.a.Allowed(self.a,'ff.apply'));self.assertTrue(self.a.Allowed(self.a,'dm.in'))
        self.assertTrue(self.r.window.gmCheck.IsShown(self.r.window.gmCheck))
        self.assertFalse(any(c in ['gm on','gm off'] or c.startswith('ff apply ') for c in self.commands()))

    def test_actual_gm_checkbox_can_execute_once_after_native_discovery(self):
        self.discover();self.r.Open(self.r,'quick');self.r.SetGMMode(self.r,True)
        self.assertEqual(self.r.Broker.active.command,'gm on');self.assertTrue(self.r.runtime.gmModePending)
        self.h.reply('GM mode is ON');self.assertTrue(self.r.runtime.gmMode);self.assertEqual(self.commands().count('gm on'),1)

    def test_deep_full_path_is_bound_to_exact_parent_and_one_child(self):
        self.assertTrue(self.help('learn all','Possible subcommands:','|- learn all recipes','|- learn all crafts'))
        self.assertTrue(self.a.Command(self.a,'learn all recipes'));self.assertTrue(self.a.Command(self.a,'learn all crafts'))
        self.assertFalse(self.a.Command(self.a,'learn all'))

    def test_native_branch_ellipsis_is_not_permission_to_invoke_parent(self):
        self.assertTrue(self.help('playerbots','Possible subcommands:','|- playerbots bot ...','|- playerbots admin ...','|- playerbots access ...'))
        self.assertFalse(self.a.Command(self.a,'playerbots bot'));self.assertFalse(self.a.Command(self.a,'playerbots'))

    def test_invalid_full_paths_and_mixed_grammar_never_grant(self):
        for lines in [('|- other on',),('|- gm on off',),('|- gm on ... extra',),('|- gm  on',),('|- gm on','|- off'),('|- gm on','|- gm on'),('|- gm on;leave',),('|- gm on|r',)]:
            with self.subTest(lines=lines):
                self.assertFalse(self.help('gm',*lines));self.assertFalse(self.a.Command(self.a,'gm on'))

    def test_native_omission_revokes_previous_permission(self):
        self.help('gm','|- gm on','|- gm off');self.assertTrue(self.a.Command(self.a,'gm on'))
        self.help('gm','|- gm off');self.assertFalse(self.a.Command(self.a,'gm on'));self.assertTrue(self.a.Command(self.a,'gm off'))

    def test_consistent_legacy_short_reply_remains_supported(self):
        self.assertTrue(self.help('gm','|- on','|- off'));self.assertTrue(self.a.Command(self.a,'gm on'))

    def test_chat_filter_hides_only_own_matched_success_before_or_after_event(self):
        callback=self.filter();body=self.own()
        self.assertTrue(callback(None,'CHAT_MSG_SYSTEM',body));self.assertIsNone(self.r.modules.playerbots.access)
        driver=self.r.Broker.driver;driver.GetScript(driver,'OnEvent')(driver,'CHAT_MSG_SYSTEM',body)
        self.assertTrue(self.a.Use(self.a,'playerbots'))
        self.assertTrue(callback(None,'CHAT_MSG_SYSTEM',body));self.assertTrue(callback(None,'CHAT_MSG_SYSTEM',body))
        self.h.lua.globals().clock=1.01;self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',body))

    def test_dm_status_is_also_consumed_without_chat_noise(self):
        callback=self.filter();body=self.own('dungeonmaster')
        self.assertTrue(callback(None,'CHAT_MSG_SYSTEM',body));self.r.Deferred.Receive(self.r.Deferred,body)
        self.assertTrue(self.r.modules.dungeonmaster.access.groupCoverage);self.assertTrue(callback(None,'CHAT_MSG_SYSTEM',body))

    def test_chat_filter_preserves_errors_unrelated_messages_and_wrong_targets(self):
        callback=self.filter();body=self.own()
        for text in ['Ordinary system message',body.replace('"realmId":"1"','"realmId":"2"').replace('"module":"Playerbots.Use"','"module":"Other"'),body.replace('"module":"Playerbots.Use"','"module":"DM.Use"'),body[:-1],'{"schemaVersion":1,"ok":false,"realmId":"1","evaluatedAt":"now","error":{"code":"denied","message":"Denied"}}']:
            self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',text),text)
        self.assertIsNone(self.r.modules.playerbots.access)

    def test_manual_status_without_an_owned_pending_read_is_visible(self):
        callback=self.filter();body=self.own();self.r.Deferred.Receive(self.r.Deferred,body)
        self.h.lua.globals().clock=1.01;self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',body))
        self.assertFalse(callback(None,'CHAT_MSG_SYSTEM','{"schemaVersion":1,"ok":true}'))

    def test_known_other_realm_or_account_reply_stays_visible_and_unaccepted(self):
        callback=self.filter();self.a.realmId='1';self.a.accountId='1';body=self.own()
        for text in [body.replace('"realmId":"1"','"realmId":"2"'),body.replace('"accountId":"1"','"accountId":"2"')]:
            self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',text));self.r.Deferred.Receive(self.r.Deferred,text)
        self.assertIsNone(self.r.modules.playerbots.access)

    def test_recognized_denied_or_initializing_status_never_grants_control(self):
        callback=self.filter();body=self.own(ownAccess=False,runtimeReady=False)
        self.assertTrue(callback(None,'CHAT_MSG_SYSTEM',body));self.r.Deferred.Receive(self.r.Deferred,body)
        self.assertFalse(self.a.Feature(self.a,'pb.control'));self.assertFalse(self.r.modules.playerbots.access.ownAccess)

    def test_unrecognized_json_key_order_is_not_hidden(self):
        callback=self.filter();body=self.own();value=json.loads(body)
        reordered=json.dumps(dict(ok=True,schemaVersion=1,realmId='1',evaluatedAt=value['evaluatedAt'],data=value['data']),separators=(',',':'))
        self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',reordered));self.r.Deferred.Receive(self.r.Deferred,reordered)
        self.assertIsNone(self.r.modules.playerbots.access)

    def test_partial_json_is_not_silently_removed_and_still_reassembles(self):
        callback=self.filter();body=self.own();parts=[body[:100],body[100:]]
        for part in parts:
            self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',part));self.r.Deferred.Receive(self.r.Deferred,part)
        self.assertTrue(self.a.Use(self.a,'playerbots'));self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',parts[-1]))

    def test_filter_does_not_hide_unacked_or_other_action_json(self):
        callback=self.filter();body=self.own();self.r.Broker.active.acked=False
        self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',body));self.r.Broker.active.acked=True
        self.r.Broker.active.action='admin.show';self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',body))

    def test_filter_absence_and_repeated_install_do_not_change_discovery(self):
        self.r.Deferred.InstallChatFilter(self.r.Deferred);self.assertFalse(bool(self.r.Deferred.chatFilterInstalled))
        callback=self.filter();self.r.Deferred.InstallChatFilter(self.r.Deferred)
        self.assertTrue(self.h.lua.eval('systemFilters.CHAT_MSG_SYSTEM~=nil'))
        self.discover();self.assertTrue(self.a.Feature(self.a,'pb.control'))

    def test_receipt_identity_change_does_not_hide_new_session_output(self):
        callback=self.filter();body=self.own();self.r.Deferred.Receive(self.r.Deferred,body)
        self.h.lua.execute('function GetRealmName() return "Other realm" end')
        self.assertFalse(callback(None,'CHAT_MSG_SYSTEM',body))


class Lua51NativeDiscoveryTests(NativeDiscoveryContract,unittest.TestCase):backend='lua51'
class LuaJITNativeDiscoveryTests(NativeDiscoveryContract,unittest.TestCase):backend='luajit21'

if __name__=='__main__':unittest.main()
