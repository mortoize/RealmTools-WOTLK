"""Actual addon flow with independently transcribed server-shaped replies."""
import importlib
import json
import os
import unittest
from pathlib import Path
from unittest.mock import patch

from harness import Harness

FIXTURE = json.loads((Path(__file__).parent / 'Fixtures/server-capabilities-20261220.json').read_text(encoding='utf-8'))
CONTRACTS = json.loads((Path(__file__).parent / 'server-contracts.json').read_text(encoding='utf-8'))


class RecoveryContract:
    def setUp(self):
        vm = importlib.import_module('lupa.' + self.backend).LuaRuntime
        with patch('harness.LuaRuntime', vm):
            self.h = Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'))
        self.r = self.h.rt
        self.a = self.r.Access
        self.pb_ready = True
        self.pb_allowed = True
        self.dm_ready = True
        self.dm_allowed = True

    def commands(self):
        return [row[2][5:] for _, row in self.h.lua.globals().sent.items()]

    def visible(self):
        return {key for key, button in self.r.window.moduleButtons.items() if button.IsShown(button)}

    def own_reply(self, module, **changes):
        data = dict(module='Playerbots.Use' if module == 'playerbots' else 'DM.Use', accountId='1',
                    ownAccess=self.pb_allowed if module == 'playerbots' else self.dm_allowed,
                    gmBypass=self.pb_allowed if module == 'playerbots' else self.dm_allowed,
                    moduleState='enabled' if module == 'playerbots' or self.dm_ready else 'not_ready')
        data.update(dict(runtimeReady=self.pb_ready) if module == 'playerbots' else dict(groupCoverage=False))
        data.update(changes)
        body = json.dumps(dict(schemaVersion=1, ok=True, realmId='1', evaluatedAt='2026-12-20T08:00:00Z', data=data), separators=(',', ':'))
        self.h.reply()
        for start in range(0, len(body), 240):
            self.r.Deferred.Receive(self.r.Deferred, body[start:start+240])

    def answer(self):
        op = self.r.Broker.active
        self.assertIsNotNone(op)
        if op.action == 'connection.ping': self.h.reply()
        elif op.action == 'access.commands':
            parent = '' if op.command == 'commands' else op.command[5:]
            self.assertIn(parent, FIXTURE['help'])
            self.h.reply(FIXTURE['help'][parent])
        elif op.action == 'access.rank': self.h.reply(FIXTURE['account'])
        elif op.action == 'access.playerbots': self.own_reply('playerbots')
        elif op.action == 'access.dungeonmaster': self.own_reply('dungeonmaster')
        elif op.action == 'bots.list': self.h.reply(FIXTURE['roster'])
        elif op.action == 'ff.profiles': self.h.reply(FIXTURE['profiles'])
        elif op.action == 'ff.catalog': self.h.reply(FIXTURE['specs'])
        else: self.fail('unexpected native request: ' + str(op.action))

    def drain(self):
        for _ in range(100):
            if self.r.Broker.active is not None:
                self.answer()
            elif self.a.recovery is not None:
                self.r.Broker.Tick(self.r.Broker)
            else:
                self.r.Broker.Tick(self.r.Broker)
                if self.r.Broker.active is None: return
        self.fail('unbounded discovery')

    def discover(self):
        self.r.ProbeModules(self.r)
        self.drain()

    def test_expired_open_view_recovers_at_each_age_without_mutation(self):
        self.discover()
        self.r.Open(self.r, 'playerbots')
        for age in [31, 62, 124]:
            self.h.lua.globals().clock = age
            self.r.Render(self.r)
            if self.a.recovery is not None:
                self.assertEqual(self.r.uiModule, 'bots')
                self.assertTrue(self.r.window.accessWait.IsShown(self.r.window.accessWait))
            self.drain()
            self.assertEqual(self.r.uiModule, 'bots')
            self.assertTrue(self.a.Feature(self.a, 'pb.control'))
            self.assertTrue({'bots', 'ff', 'dm'} <= self.visible())
            self.assertFalse(self.r.window.accessWait.IsShown(self.r.window.accessWait))
        self.assertFalse(any(c.startswith(('gm on', 'gm off', 'ff apply ', 'playerbots bot add')) for c in self.commands()))

    def test_overview_and_history_also_refresh_expired_capability_tabs(self):
        self.discover(); self.r.Open(self.r, 'overview')
        self.h.lua.globals().clock = 31; self.r.Render(self.r)
        self.assertIsNotNone(self.a.recovery)
        self.drain()
        self.assertTrue({'bots', 'ff', 'dm'} <= self.visible())
        self.r.Navigate(self.r, 'history', 'history')
        self.h.lua.globals().clock = 62; self.r.RequestRender(self.r); self.drain()
        self.assertEqual(self.r.uiModule, 'history')
        self.assertTrue({'bots', 'ff', 'dm'} <= self.visible())

    def test_reopening_expired_window_does_not_duplicate_full_discovery(self):
        self.discover(); self.r.Open(self.r, 'overview'); self.r.window.Hide(self.r.window)
        self.h.lua.globals().clock = 31; self.r.Open(self.r, 'overview'); self.drain()
        self.assertEqual(self.commands().count('commands'), 2)
        self.assertEqual(self.commands().count('playerbots access status --format json'), 2)

    def test_expiry_preserves_focused_input_and_draft_while_refreshing(self):
        self.discover(); self.r.Open(self.r, 'items')
        edit = next(w.edit for _, w in self.r.Widgets.active.items() if w.kind == 'input')
        edit.SetText(edit, 'Cobalt'); edit.SetFocus(edit)
        self.r.runtime.drafts['items']['query'] = 'kept'
        self.h.lua.globals().clock = 31
        self.r.RequestRender(self.r)
        self.assertTrue(edit.HasFocus(edit)); self.assertEqual(edit.GetText(edit), 'Cobalt')
        self.drain()
        self.assertTrue(edit.HasFocus(edit)); self.assertEqual(edit.GetText(edit), 'Cobalt')
        self.assertEqual(self.r.runtime.drafts['items']['query'], 'kept')
        self.assertTrue(self.r.runtime.uiPending)

    def test_revocation_during_refresh_hides_pb_and_never_grants_control(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.pb_allowed = False
        self.h.lua.globals().clock = 31; self.r.Render(self.r); self.drain()
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.assertNotIn('bots', self.visible())
        self.assertIsNone(self.a.recovery)
        self.assertIsNone(self.r.runtime.accessResume)
        self.assertEqual(len(self.h.lua.globals().chat), 0)

    def test_busy_broker_coalesces_refresh_without_replaying_original_write(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.r.Run(self.r, 'gm.revive', self.h.table(name='Other'))
        self.h.lua.globals().clock = 31
        for _ in range(8): self.r.Render(self.r)
        self.r.Broker.Tick(self.r.Broker)
        # A timed-out original write is not replayed; pending reads still recover.
        self.drain()
        self.assertEqual(self.commands().count('revive Other'), 1)
        self.assertEqual(self.commands().count('commands'), 2)
        self.assertTrue(self.a.Feature(self.a, 'pb.control'))
        self.assertIsNone(self.a.recovery)

    def test_initializing_pb_becomes_ready_after_one_own_read(self):
        self.pb_ready = False
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.assertEqual(self.a.readyRecovery.attempts, 0)
        self.h.lua.globals().clock = 2
        self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.Broker.active.command, 'playerbots access status --format json')
        self.pb_ready = True; self.drain()
        self.assertTrue(self.a.Feature(self.a, 'pb.control'))
        self.assertEqual(self.r.uiModule, 'bots')
        self.assertEqual(self.commands().count('playerbots access status --format json'), 2)
        self.assertIsNone(self.a.readyRecovery)

    def test_initialization_retries_are_bounded_and_driver_stops(self):
        self.pb_ready = False
        self.discover(); self.r.Open(self.r, 'playerbots')
        for when in [2, 7, 17]:
            self.h.lua.globals().clock = when; self.r.Broker.Tick(self.r.Broker); self.drain()
        self.assertEqual(self.commands().count('playerbots access status --format json'), 4)
        self.assertIsNone(self.a.readyRecovery)
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver, 'OnUpdate'))
        count = len(self.commands())
        for when in [30, 60, 120, 180]:
            self.h.lua.globals().clock = when; self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.commands()), count)

    def test_close_cancels_initializing_retries(self):
        self.pb_ready = False
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.r.window.Hide(self.r.window)
        self.h.lua.globals().clock = 20; self.r.Broker.Tick(self.r.Broker)
        self.assertIsNone(self.a.readyRecovery)
        self.assertEqual(self.commands().count('playerbots access status --format json'), 1)

    def test_initialization_deadline_stops_even_when_native_read_is_slow(self):
        self.pb_ready = False
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.h.lua.globals().clock = 2; self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.Broker.active.action, 'access.playerbots')
        self.h.lua.globals().clock = 121; self.r.Broker.Tick(self.r.Broker)
        self.assertIsNone(self.a.readyRecovery)
        self.assertIsNone(self.r.Broker.active)
        self.assertEqual(self.commands().count('playerbots access status --format json'), 2)
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))

    def test_unsupported_help_cannot_cause_an_unbounded_refresh_loop(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.h.lua.globals().clock = 31; self.r.Render(self.r); self.r.Broker.Tick(self.r.Broker)
        self.h.reply('Unsupported help format')
        self.drain()
        before = len(self.commands())
        for when in [31, 62, 124, 180]:
            self.h.lua.globals().clock = when
            for _ in range(3): self.r.Render(self.r); self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.commands()), before)
        self.assertIsNone(self.a.recovery)
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.assertEqual(self.a.observations['commands'].code, 'unsupported')
        report = self.a.DiagnosticText(self.a)
        self.assertIn('[unsupported]', report)
        self.assertIn('[expired]', report)

    def test_invalid_own_response_revokes_freshness_and_reports_schema_failure(self):
        self.discover()
        self.a.ProbeOwn(self.a, 'playerbots')
        self.h.reply(json.dumps(dict(schemaVersion=1, ok=True, realmId='1', evaluatedAt='2026-12-20T08:00:00Z', data=dict(module='WRONG'))))
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.assertEqual(self.a.Diagnostic(self.a, 'playerbots')[0], 'unsupported')

    def test_reset_discards_old_identity_and_pending_view(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.h.lua.globals().clock = 31; self.r.Render(self.r); self.r.Broker.Tick(self.r.Broker)
        counter = self.r.Broker.active.counter
        self.r.Broker.Reset(self.r.Broker)
        self.r.Broker.Receive(self.r.Broker, 'AzerothCore', 'm'+counter+'|- playerbots ...', 'WHISPER', 'Tester')
        self.assertIsNone(self.r.runtime.accessResume); self.assertIsNone(self.a.recovery)
        self.assertIsNone(self.a.lastProbeAt)
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))

    def test_local_disable_suppresses_ready_retries_and_refreshes(self):
        self.pb_ready = False
        self.discover(); self.r.db.modules['playerbots'] = False
        self.r.Open(self.r, 'playerbots')
        self.assertIsNone(self.a.readyRecovery)
        self.h.lua.globals().clock = 31
        self.assertFalse(self.a.NeedsViewRefresh(self.a, 'bots'))
        self.assertEqual(self.a.Diagnostic(self.a, 'playerbots')[0], 'local_disabled')

    def test_stop_suppresses_late_discovery_callback_and_child_reads(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.h.lua.globals().clock = 31; self.r.Render(self.r); self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.Broker.active.command, 'commands')
        self.r.Broker.Stop(self.r.Broker)
        self.h.reply(FIXTURE['help'][''])
        self.assertIsNone(self.a.recovery); self.assertIsNone(self.a.readyRecovery)
        self.assertIsNone(self.r.Broker.active); self.assertEqual(len(self.a.queue), 0)
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.r.Render(self.r)
        self.assertIsNone(self.a.recovery)

    def test_new_navigation_is_not_replaced_by_late_refresh(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.h.lua.globals().clock = 31; self.r.Render(self.r)
        self.r.Navigate(self.r, 'history', 'history')
        self.drain()
        self.assertEqual(self.r.uiModule, 'history')
        self.assertIsNone(self.r.runtime.accessResume)

    def test_requested_stale_ff_page_is_not_replaced_by_current_pb_redraw(self):
        self.discover(); self.r.Open(self.r, 'playerbots')
        self.h.lua.globals().clock = 31
        self.r.Navigate(self.r, 'ff', 'apply')
        self.assertEqual(self.r.runtime.accessResume.module, 'ff')
        self.drain()
        self.assertEqual((self.r.uiModule, self.r.uiPage), ('ff', 'apply'))

    def test_initializing_dm_recovers_through_its_own_status_only(self):
        self.dm_ready = False
        self.discover(); self.r.Open(self.r, 'dungeonmaster')
        self.assertFalse(self.a.Feature(self.a, 'dm.player'))
        self.h.lua.globals().clock = 2; self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(self.r.Broker.active.command, 'dm access status --format json')
        self.dm_ready = True; self.drain()
        self.assertTrue(self.a.Feature(self.a, 'dm.player'))
        self.assertEqual(self.r.uiModule, 'dm')
        self.assertEqual(self.commands().count('commands'), 1)

    def test_explicit_reopen_starts_a_new_bounded_initialization_batch(self):
        self.pb_ready = False
        self.discover(); self.r.Open(self.r, 'playerbots')
        for when in [2, 7, 17]:
            self.h.lua.globals().clock = when; self.r.Broker.Tick(self.r.Broker); self.drain()
        self.assertIsNone(self.a.readyRecovery)
        self.r.Open(self.r, 'playerbots')
        self.assertIsNotNone(self.a.readyRecovery)
        self.pb_ready = True
        self.h.lua.globals().clock = 19; self.r.Broker.Tick(self.r.Broker); self.drain()
        self.assertTrue(self.a.Feature(self.a, 'pb.control'))
        self.assertEqual(self.commands().count('playerbots access status --format json'), 5)

    def test_removed_stance_is_not_encoded_or_implicitly_changed(self):
        self.discover(); self.r.Open(self.r, 'playerbots'); self.r.Navigate(self.r, 'bots', 'advanced')
        draft = self.r.runtime.drafts['playerbots']; draft.advancedTab = 'position'; draft.positionAction = 'stance'
        self.r.Render(self.r)
        value = self.r.modules.playerbots.ControlCommand(self.r.modules.playerbots, 'stance', self.h.table(value='near'))
        self.assertEqual(value, (None, 'invalid_bot_command'))
        self.assertEqual(draft.positionAction, 'stance')
        selectors = [w for _, w in self.r.Widgets.active.items() if w.kind == 'select' and w.value == 'stance']
        self.assertEqual(len(selectors), 1)
        self.assertNotIn('stance', [row[1] for _, row in selectors[0].options.items()])

    def test_fixed_controls_match_the_independent_reviewed_server_contract(self):
        native = CONTRACTS['playerbots']
        current = set(self.r.modules.playerbots.simpleCommands.keys())
        self.assertEqual(current, set(native['fixed_controls']))
        self.assertNotIn('stance', native['reviewed_controls'])
        for key in current:
            row = native['reviewed_controls'][key]
            self.assertTrue(row['action']); self.assertTrue(row['parser_source'])
            self.assertEqual(len(row['parser_sha256']), 64)

    def test_copyable_diagnostics_contains_no_accounts_or_raw_replies(self):
        self.discover(); self.r.Open(self.r, 'overview')
        self.r.modules.playerbots.access.accountId = 'SECRET_ACCOUNT_ID'
        self.r.modules.playerbots.detail = 'PRIVATE RAW REPLY'
        self.r.ShowAccessDiagnostics(self.r)
        frame = self.r.accessDiagnostics
        report = frame.input.edit.GetText(frame.input.edit)
        self.assertIn('RealmTools', report); self.assertIn('[available]', report)
        self.assertNotIn('SECRET', report); self.assertNotIn('PRIVATE', report)
        self.assertTrue(frame.input.edit.HasFocus(frame.input.edit))
        frame.Hide(frame)
        self.assertEqual(frame.input.edit.GetText(frame.input.edit), '')

    def test_partial_optional_wrath_namespaces_do_not_grant_permissions(self):
        self.h.lua.execute('C_PlayerInfo={}; C_UnitAuras={GetAuraDataByIndex=function() error("unrelated API") end}')
        self.assertFalse(self.a.Feature(self.a, 'pb.control'))
        self.discover(); self.r.Open(self.r, 'fastforward')
        self.h.lua.globals().clock = 31; self.r.Render(self.r); self.drain()
        self.assertTrue(self.a.Allowed(self.a, 'ff.apply'))
        self.assertEqual(self.r.uiModule, 'ff')


class RecoveryLua51(RecoveryContract, unittest.TestCase):
    backend = 'lua51'


class RecoveryLuaJIT(RecoveryContract, unittest.TestCase):
    backend = 'luajit21'


if __name__ == '__main__':
    unittest.main()
