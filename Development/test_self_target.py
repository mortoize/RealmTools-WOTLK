"""Actual pinned 3.3.5a secure dispatcher, modelled hardware/C/server replies."""
import os
import unittest
from harness import Harness
from integration_contracts import prepare_peer


class SelfTargetTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):prepare_peer()

    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect()
        self.h.lua.execute('local f=UnitGUID;UnitGUID=function(u) if u=="player" then return "0x000000000000002A" end;return f(u) end;targetName="Other";targetGUID="0x0000000000000063"')
        self.h.authorize()  # Bind fixture evidence to the final actor GUID.
        self.r.Open(self.r,'money');self.r.runtime.targetScope='self';self.r.runtime.drafts.money.gold=10;self.r.Render(self.r)

    def button(self,key):return next(f for _,f in self.r.Widgets.active.items() if f.kind=='button' and f.GetText(f)==self.r.Text(self.r,key))
    def click(self,key='money_add'):self.h.lua.globals().HardwareClick(self.button(key))
    def prove(self,guid='0x000000000000002a'):self.h.reply('GUID Full: '+guid+' Type: Player Low: 42')

    def test_self_money_uses_native_secure_click_guid_proof_and_original_command(self):
        button=self.button('money_add');self.assertTrue(button.secure)
        self.click();self.assertEqual(self.r.Broker.active.command,'guid');self.assertEqual(self.h.lua.globals().targetGUID,'0x000000000000002A')
        self.assertEqual(len(self.h.lua.globals().sent),1);self.prove()
        self.assertEqual(self.r.Broker.active.command,'modify money 100000');self.assertEqual(len(self.h.lua.globals().sent),2)
        self.h.reply();self.assertIsNone(self.r.SelfTarget.pending);self.assertIsNone(self.r.SelfTarget.driver.GetScript(self.r.SelfTarget.driver,'OnUpdate'))
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review))
        self.assertTrue(self.r.window.selfRestore.IsVisible(self.r.window.selfRestore))
        self.h.lua.globals().HardwareClick(self.r.window.selfRestore)
        self.assertEqual(self.h.lua.globals().targetGUID,'0x0000000000000063');self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_self_without_initial_target_needs_no_manual_target_and_has_no_restore(self):
        self.h.lua.globals().targetGUID=None;self.h.lua.globals().targetName=None
        self.click();self.prove();self.h.reply();self.assertEqual(len(self.h.lua.globals().sent),2)
        self.assertFalse(self.r.window.selfRestore.IsShown(self.r.window.selfRestore))

    def test_multiple_self_actions_keep_the_original_previous_target(self):
        self.click();self.prove();self.h.reply();self.h.lua.globals().clock=1
        self.click();self.prove();self.h.reply();self.h.lua.globals().HardwareClick(self.r.window.selfRestore)
        self.assertEqual(self.h.lua.globals().targetGUID,'0x0000000000000063');self.assertEqual(len(self.h.lua.globals().sent),4)

    def test_server_selection_lag_retries_only_read_proof_three_times(self):
        self.click()
        for i in range(3):
            self.prove('0x0000000000000063')
            if i<2:self.h.lua.globals().clock=(i+1)*.21;self.r.SelfTarget.Tick(self.r.SelfTarget)
        self.assertIsNone(self.r.Broker.active);self.assertIsNone(self.r.SelfTarget.pending)
        self.assertEqual(len(self.h.lua.globals().sent),3);self.assertEqual(self.r.runtime.uiError,self.r.Text(self.r,'r9_self_unverified'))

    def test_lagged_guid_then_matching_guid_sends_mutation_once(self):
        self.click();self.prove('0x0000000000000063');self.assertTrue(self.r.window.stopControl.IsShown(self.r.window.stopControl));self.h.lua.globals().clock=.21;self.r.SelfTarget.Tick(self.r.SelfTarget)
        self.prove();self.assertEqual(self.r.Broker.active.command,'modify money 100000');self.h.reply()
        self.assertEqual(len(self.h.lua.globals().sent),3)

    def test_target_form_identity_reuse_close_combat_and_stop_abort_unsent_mutation(self):
        for change in ['target','input','identity','lease','close','combat','stop']:
            with self.subTest(change=change):
                self.setUp();self.click()
                if change=='target':self.h.lua.globals().targetGUID='0x0000000000000063';self.r.SelfTarget.TargetChanged(self.r.SelfTarget)
                elif change=='input':self.r.runtime.inputRevision=(self.r.runtime.inputRevision or 0)+1
                elif change=='identity':self.h.lua.execute('GetRealmName=function() return "Other realm" end')
                elif change=='lease':self.button('money_add').lease+=1
                elif change=='close':self.r.window.Hide(self.r.window)
                elif change=='combat':self.h.lua.globals().combat=True
                else:self.r.Broker.Stop(self.r.Broker)
                self.r.SelfTarget.Tick(self.r.SelfTarget);self.prove();self.assertEqual(len(self.h.lua.globals().sent),1);self.assertIsNone(self.r.SelfTarget.pending)

    def test_combat_click_and_direct_programmatic_self_never_send_or_target(self):
        self.h.lua.globals().combat=True;self.click();self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertEqual(self.h.lua.globals().targetGUID,'0x0000000000000063')
        self.h.lua.globals().combat=False
        op=self.h.build('gm.money',targetScope='self',gold=10,silver=0,copper=0,direction='give')
        result=self.r.Execute(self.r,op);self.assertIsNone(result[0]);self.assertEqual(result[1],'r9_self_click')
        self.h.lua.globals().SlashCmdList.MORTOIZEREALMSELF();self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_double_click_and_timeout_never_replay_mutation(self):
        self.click();self.click();self.assertEqual(len(self.h.lua.globals().sent),1)
        self.prove();self.h.lua.globals().clock=6;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(len(self.h.lua.globals().sent),2);self.assertIsNone(self.r.Broker.active)
        self.r.SelfTarget.Tick(self.r.SelfTarget);self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_self_skill_and_profession_use_existing_selected_native_routes(self):
        for action,args,command in [('gm.setskill',dict(skill=171,value=450,maximum=450),'setskill 171 450 450'),('gm.profession_rank',dict(skill=171,rank=6),'learn 51304'),('gm.talentpoints',dict(value=71),'modify talentpoints 71')]:
            with self.subTest(action=action):
                self.setUp();self.h.lua.globals().clock=1
                callback=self.h.eval('function(r,a,v) return function() r:Perform(a,v) end end')(self.r,action,self.h.lua.table_from(args))
                b=self.r.Widgets.Button(self.r.Widgets,self.r.window.body,'Action',callback,120,True)
                self.h.lua.globals().HardwareClick(b);self.assertEqual(self.r.Broker.active.command,'guid')
                self.prove();self.assertEqual(self.r.Broker.active.command,command);self.h.reply()

    def test_self_native_player_route_uses_same_secure_path_but_npc_route_is_excluded(self):
        route=self.r.Native.byCommand['modify talentpoints'];self.r.runtime.nativeSelected=route;self.r.Open(self.r,'native');self.r.runtime.targetScope='self';self.r.Render(self.r)
        self.assertTrue(self.r.UseTargetMode(self.r));self.assertFalse(self.r.IsSelfRoute(self.r,'npc set level'))
        self.assertFalse(self.r.IsSelfRoute(self.r,'learned 1'));self.assertTrue(self.r.IsSelfRoute(self.r,'learn all recipes Alchemy'))
        entry=self.r.Native.Get(self.r.Native,route);draft=self.r.runtime.nativeDrafts[route]
        draft['values'][entry.forms[1].fields[1].key]='71';self.r.Render(self.r)
        b=self.button('review');self.assertTrue(b.secure);self.h.lua.globals().HardwareClick(b)
        self.assertEqual(self.r.Broker.active.command,'guid');self.prove();self.assertEqual(self.r.Broker.active.command,'modify talentpoints 71')

    def test_named_item_command_stays_direct_without_target_change(self):
        self.r.Open(self.r,'items');self.r.runtime.targetScope='self';self.r.Render(self.r)
        self.r.Perform(self.r,'gm.item',self.h.table(item='12345',count=1,direction='give'))
        self.assertEqual(self.r.Broker.active.command,'additem Tester 12345 1')
        self.assertEqual(self.h.lua.globals().targetGUID,'0x0000000000000063');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_named_subcommand_does_not_inherit_parent_self_route(self):
        route=self.r.Native.byCommand['learn all default'];self.r.OpenNative(self.r,route)
        self.r.runtime.targetScope='self';self.r.runtime.nativeDrafts[route]['values'].player='Other';self.r.Render(self.r)
        self.assertFalse(self.r.UseTargetMode(self.r));self.assertFalse(self.r.window.scopeChoice.IsShown(self.r.window.scopeChoice))
        self.assertFalse(self.r.IsSelfRoute(self.r,'learn all default',True));self.assertTrue(self.r.IsSelfRoute(self.r,'learn',True))
        self.h.lua.globals().HardwareClick(self.button('review'))
        self.assertEqual(self.r.Broker.active.command,'learn all default |Hplayer:Other|h[Other]|h');self.assertEqual(self.r.Broker.active.target.mode,'native')
        self.assertEqual(self.h.lua.globals().targetGUID,'0x0000000000000063');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_readonly_selected_player_form_also_uses_proof_and_rejects_fast_second_click(self):
        route=self.r.Native.byCommand['lookup skill'];self.r.OpenNative(self.r,route);self.r.runtime.nativeDrafts[route]['values'].namePart='Alchemy';self.r.runtime.targetScope='self';self.r.Render(self.r)
        b=self.button('r7_actions');self.h.lua.globals().HardwareClick(b);self.assertEqual(self.r.Broker.active.command,'guid')
        self.prove();self.assertEqual(self.r.Broker.active.command,'lookup skill Alchemy');self.h.reply('Skills')
        self.h.lua.globals().HardwareClick(b);self.assertEqual(len(self.h.lua.globals().sent),2)
