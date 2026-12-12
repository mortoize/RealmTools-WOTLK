import os
import unittest
from harness import Harness


class NativeFormTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.n=self.r.Native;self.h.connect()

    def entry(self,command):return self.n.Get(self.n,self.n.byCommand[command])
    def prepare(self,command,values=None,form='default',confirmation=None):
        entry=self.entry(command);action='gm.native.read' if entry.readonly else 'gm.native.write'
        args=self.h.table(route=entry.id,form=form,values=self.h.lua.table_from(values or {},recursive=True),confirmation=confirmation)
        return self.h.build(action,**dict(args.items()))

    def test_all709_native_paths_have_unique_routes_and_bounded_lazy_groups(self):
        self.assertEqual(len(self.r.NativeIndex),709);names=set()
        for _,row in self.r.NativeIndex.items():
            self.assertNotIn(row.command,names);names.add(row.command)
            entry=self.n.Get(self.n,row.id);self.assertEqual(entry.command,row.command);self.assertGreater(len(entry.forms),0)
            self.assertLessEqual(len(list(self.n.cache.keys())),3)
            for _,form in entry.forms.items():
                for _,field in form.fields.items():self.assertNotEqual(field.kind,'legacy')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_hungarian_task_aliases_and_accent_case_find_fixed_routes_without_loading_forms(self):
        entry=self.n.byId[self.n.byCommand['additem']]
        self.assertTrue(self.n.Search(self.n,entry,'TÁRGY ADÁSA'));self.assertFalse(self.n.Search(self.n,entry,'reputation'))
        self.assertEqual(len(list(self.n.cache.keys())),0);self.assertEqual(len(self.h.lua.globals().sent),0)
        self.r.db.language='enUS';self.assertTrue(self.n.Search(self.n,entry,'equipment'));self.assertEqual(self.n.searchLocale,'enUS')

    def test_local_module_disable_also_blocks_generic_native_form_before_queued_dispatch(self):
        self.r.db.modules.treasure=False
        self.assertEqual(self.prepare('treasure list',{'quality':'basic'},form='quality')[1],'disabled')
        self.r.db.modules.treasure=True;op=self.prepare('treasure list',{'quality':'basic'},form='quality')
        self.r.Broker.Ping(self.r.Broker);self.r.Execute(self.r,op);self.r.db.modules.treasure=False;self.h.reply()
        self.assertEqual(op.state,'disabled');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_every_form_renders_actual_controls_without_network_or_unbounded_pool_growth(self):
        count=0
        for _,row in self.r.NativeIndex.items():
            entry=self.n.Get(self.n,row.id)
            if entry.delegate:continue
            self.r.OpenNative(self.r,row.id);count+=1
            self.assertEqual(self.r.page,'native')
        self.assertEqual(count,697);self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertLess(len(self.h.lua.globals().frames),220)

    def test_every_native_subform_can_encode_its_reviewed_types_into_a_bounded_fixed_prefix(self):
        def sample(f):
            kind=f.kind
            if kind=='variant':return {'branch':1,'value':sample(f.choices[1])}
            if kind=='literal':return f.value
            if kind in ['integer','id']:return str(max(f.minimum or 1,min(1,f.maximum or 1)))
            if kind=='uint64':return '1'
            if kind=='float':return '1.5'
            if kind=='bool':return '1'
            if kind in ['player','name']:return 'Tester'
            if kind=='account':return 'TESTER'
            if kind=='link':return '1'
            if kind=='prefixed':return sample(f.element)
            if kind in ['array','vector']:return [sample(f.element) for _ in range(f.count or 1)]
            if kind=='duration':return '1h'
            if kind=='range':return '1-2'
            if kind=='pattern':return 'Bot%'
            if kind=='teleport':return 'Stormwind'
            return f['values'][1] if f['values'] else 'example'
        built=0
        for _,row in self.r.NativeIndex.items():
            entry=self.n.Get(self.n,row.id)
            if entry.delegate:continue
            for _,form in entry.forms.items():
                with self.subTest(command=entry.command,form=form.id):
                    values={field.key:sample(field) for _,field in form.fields.items()}
                    op=self.prepare(entry.command,values,form=form.id,confirmation=form.confirmation or entry.confirmation)
                    self.assertNotIsInstance(op,tuple,op);self.assertTrue(op.command.startswith(entry.command));self.assertLessEqual(len(op.command.encode('utf-8')),238);built+=1
        self.assertGreater(built,697);self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_native_build_uses_fixed_prefix_and_actual_parameter_types(self):
        op=self.prepare('npc add',{'id':12345});self.assertEqual(op.command,'npc add 12345')
        op=self.prepare('lookup item',{'namePart':'Saronite Ore'});self.assertEqual(op.command,'lookup item Saronite Ore')
        op=self.prepare('cast dest',{'spell':133,'x':'-1.25','y':'2','z':'3'})
        self.assertEqual(op.command,'cast dest 133 -1.25 2 3')
        op=self.prepare('titles set mask',{'mask':'18446744073709551615'})
        self.assertEqual(op.command,'titles set mask 18446744073709551615')

    def test_player_arguments_use_unambiguous_links_and_quotes_preserve_spaces(self):
        op=self.prepare('send mail',{'target':'Tester','subject':'A "test"','text':'Hello world'})
        self.assertEqual(op.command,'send mail |Hplayer:Tester|h[Tester]|h "A \\"test\\"" "Hello world"')
        self.assertEqual(self.prepare('character rename',{'player':'123','reserveName':'1'})[1],'invalid_name')

    def test_float_variant_literal_variant_and_optional_tail_match_native_grammar(self):
        op=self.prepare('debug setvalue',{'index':12,'value':{'branch':2,'value':'1'}})
        self.assertEqual(op.command,'debug setvalue 12 1.0')
        op=self.prepare('instance unbind',{'mapArg':{'branch':2,'value':''}})
        self.assertEqual(op.command,'instance unbind all')
        op=self.prepare('server shutdown',{'time':'30'},confirmation='SERVER')
        self.assertEqual(op.command,'server shutdown 30')

    def test_legacy_account_security_requires_explicit_realm_position(self):
        op=self.prepare('account set gmlevel',{'account':'OTHER','security':'1','realmId':'1'},form='named')
        self.assertEqual(op.command,'account set gmlevel OTHER 1 1')
        self.assertEqual(self.prepare('account set gmlevel',{'account':'OTHER','security':'1'},form='named')[1],'invalid_integer')
        op=self.prepare('account set gmlevel',{'security':'1','realmId':'1'},form='selected')
        self.assertEqual(op.command,'account set gmlevel 1 1');self.assertEqual(op.target.mode,'native')

    def test_legacy_treasure_waypoint_bg_and_random_bot_forms_are_structured(self):
        op=self.prepare('treasure additem',{'itemId':123,'countRange':'2-5','chance':'12.5','quality':'rare'},form='item')
        self.assertEqual(op.command,'treasure additem 123 2-5 12.5 rare')
        op=self.prepare('wp event',{'scriptGuid':12,'value':3.5},form='mod_posx')
        self.assertEqual(op.command,'wp event mod 12 posx 3.5')
        op=self.prepare('playerbots debug bg',{'index':5},form='showcreature_index')
        self.assertEqual(op.command,'playerbots debug bg showcreature=5')
        op=self.prepare('playerbots rndbot',{'namePattern':'World%'},form='refresh')
        self.assertEqual(op.command,'playerbots rndbot refresh World%')
        self.assertEqual(self.prepare('playerbots rndbot',{'namePattern':"x'OR'1'='1"},form='refresh')[1],'native_invalid_token')
        self.assertEqual(op.output,'server_log')

    def test_destructive_routes_require_exact_confirmation_and_passwords_must_match(self):
        self.assertEqual(self.prepare('account delete',{'account':'OTHER'},form='account')[1],'native_confirmation_required')
        op=self.prepare('account delete',{'account':'OTHER'},form='account',confirmation='DELETE')
        self.assertEqual(op.command,'account delete OTHER')
        self.assertEqual(self.prepare('account set password',{'account':'OTHER','password':'one','confirmation':'two'},form='set')[1],'native_confirmation_mismatch')
        self.assertEqual(self.prepare('playerbots rndbot',form='reset')[1],'native_confirmation_required')

    def test_generic_builder_cannot_bypass_money_guards_or_native_disabled_ff_routes(self):
        self.assertEqual(self.prepare('modify money',{'money':'2147483647'})[1],'native_use_specialized')
        self.assertEqual(self.prepare('ff prep',form='default')[1],'native_legacy_disabled')
        self.assertEqual(self.h.build('gm.native.write',route='server.shutdown',values=self.h.table(time=0))[1],'unreviewed')
        self.assertEqual(self.h.build('gm.native.write',route=self.entry('server info').id,values=self.h.table())[1],'unreviewed')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_native_selection_is_snapshotted_without_selecting_or_falling_back(self):
        op=self.prepare('debug setvalue',{'index':12,'value':{'branch':1,'value':1}})
        self.r.Run(self.r,'gm.pinfo',self.h.table(name='Tester'));self.r.Execute(self.r,op)
        self.h.lua.globals().targetGUID='Changed';self.h.reply()
        self.assertEqual(op.state,'stale_target');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_sensitive_wire_is_real_but_review_history_export_and_operation_are_redacted(self):
        entry=self.entry('account set password');op=self.prepare('account set password',{'account':'OTHER','password':'TopSecret','confirmation':'TopSecret'},form='set')
        self.assertTrue(op.sensitive);self.assertNotIn('TopSecret',op.reviewText);self.assertIn('OTHER',op.reviewText)
        self.r.Execute(self.r,op);self.assertIn('TopSecret',self.h.lua.globals().sent[1][2]);self.assertEqual(op.command,'<hidden>')
        self.h.reply('Secret output Keyvalue')
        self.assertEqual(len(self.r.runtime.lastOperation.lines),0);self.assertEqual(len(op.lines),0)
        self.assertEqual(self.r.runtime.history[1].action,'account set password')
        f=self.r.privateResult;self.assertEqual(f.input.edit.GetText(f.input.edit),'');self.assertIn('Keyvalue',f.privateValue)
        reveal=next(w for _,w in self.r.Widgets.persistent.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'native_private_reveal'))
        reveal.callback();self.assertIn('Keyvalue',f.input.edit.GetText(f.input.edit))
        self.h.lua.globals().clock=60;f.GetScript(f,'OnUpdate')()
        self.assertIsNone(f.privateValue);self.assertEqual(f.input.edit.GetText(f.input.edit),'');self.assertIsNone(f.GetScript(f,'OnUpdate'))

    def test_sensitive_input_drafts_are_cleared_on_navigation_and_pool_reuse(self):
        entry=self.entry('account set password');self.r.OpenNative(self.r,entry.id)
        draft=self.r.runtime.nativeDrafts[entry.id];draft['values'].password='TopSecret';draft['values'].confirmation='TopSecret'
        widgets=[w for _,w in self.r.Widgets.active.items() if w.sensitive]
        self.assertEqual(len(widgets),2);self.assertTrue(all(w.edit.password for w in widgets))
        self.r.Render(self.r,'items');self.assertIsNone(draft['values'].password);self.assertIsNone(draft['values'].confirmation)
        self.assertFalse(any(w.edit.password for _,w in self.r.Widgets.active.items() if w.edit))

    def test_sensitive_cancelled_unsent_command_is_wiped_without_a_packet(self):
        self.r.Run(self.r,'gm.pinfo',self.h.table(name='Tester'))
        op=self.prepare('account set password',{'account':'OTHER','password':'TopSecret','confirmation':'TopSecret'},form='set')
        self.r.Execute(self.r,op);self.r.Broker.Stop(self.r.Broker)
        self.assertEqual(op.state,'cancelled');self.assertEqual(op.command,'<hidden>');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_packet_size_and_malformed_structured_values_fail_without_execution(self):
        self.assertEqual(self.prepare('lookup item',{'namePart':'x'*239})[1],'native_invalid_text')
        self.assertEqual(self.prepare('lookup item',{'namePart':'Ăˇ'*120})[1],'native_invalid_text')
        entry=self.entry('npc add')
        self.assertEqual(self.h.build('gm.native.write',route=entry.id,values=123)[1],'native_invalid_arguments')
        self.assertEqual(self.prepare('npc add',{'id':'1\nserver exit'})[1],'invalid_integer')

    def test_favorite_storage_contains_route_ids_only(self):
        entry=self.entry('npc add');self.r.OpenNative(self.r,entry.id)
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'native_favorite_toggle'))
        button.callback();self.assertTrue(self.r.db.favorites[entry.id]);self.assertEqual(len(list(self.r.db.favorites.keys())),1)
        self.assertIsNone(self.r.db.nativeDrafts)
