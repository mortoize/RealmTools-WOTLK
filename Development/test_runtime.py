import os
import unittest
from pathlib import Path
from harness import Harness


class RuntimeTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'))
        self.r=self.h.rt
        self.h.authorize()  # Stable command-rights fixture; module presence stays unknown.

    def prepare(self,action,**args):
        result=self.h.build(action,**args)
        self.assertNotIsInstance(result,tuple,result)
        return result

    def error(self,action,expected,**args):
        result=self.h.build(action,**args)
        self.assertIsInstance(result,tuple)
        self.assertIsNone(result[0]);self.assertEqual(result[1],expected)

    def test_idle_and_window_open_send_no_server_requests(self):
        self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,'OnUpdate'))
        self.r.Open(self.r,'items')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_late_elvui_registration_waits_for_complete_addon(self):
        h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),late=True)
        self.assertTrue(h.rt.initialized)
        self.assertIsNotNone(h.rt.E.Options.args.mortoizesRealmTools)
        self.assertEqual(len(h.lua.globals().sent),0)
        h.rt.Open(h.rt,'items')
        self.assertEqual(len(h.lua.globals().sent),0)

    def test_ping_requires_own_sender_prefix_and_counter(self):
        b=self.r.Broker;b.Ping(b)
        counter=b.active.counter
        for prefix,channel,sender,body in [('Other','WHISPER','Tester','a'+counter),('AzerothCore','PARTY','Tester','a'+counter),('AzerothCore','WHISPER','Stranger','a'+counter),('AzerothCore','WHISPER','Tester','affff' if counter!='ffff' else 'a0000')]:
            b.Receive(b,prefix,body,channel,sender)
            self.assertIsNotNone(b.active)
        b.Receive(b,'AzerothCore','a'+counter,'WHISPER','Tester-TestRealm')
        self.assertIsNone(b.active);self.assertEqual(self.r.runtime.connection,'present')

    def test_packet_envelope_and_utf8_byte_limit(self):
        self.h.connect();b=self.r.Broker
        op=self.h.table(action='fixture',command='x'*238)
        self.assertIsNotNone(b.Submit(b,op))
        packet=self.h.lua.globals().sent[1]
        self.assertEqual(packet[1],'AzerothCore');self.assertEqual(packet[3],'WHISPER');self.assertEqual(packet[4],'Tester')
        self.assertEqual(len((packet[1]+'\t'+packet[2]).encode()),255)
        self.assertEqual(b.Submit(b,self.h.table(command='x'*239))[1],'packet_too_long')
        self.assertEqual(b.Submit(b,self.h.table(command='á'*120))[1],'packet_too_long')

    def test_timeout_never_retries_and_ignores_late_response(self):
        self.h.connect();b=self.r.Broker
        op=self.prepare('gm.item',name='Tester',item='36912',count=1,direction='give');self.r.Execute(self.r,op)
        old=b.active.counter;self.h.lua.globals().clock=6;b.Tick(b)
        self.assertEqual(op.state,'timeout');self.assertEqual(len(self.h.lua.globals().sent),1)
        b.Receive(b,'AzerothCore','o'+old,'WHISPER','Tester')
        self.assertEqual(op.state,'timeout');self.assertIsNone(b.active)
        self.assertIsNone(b.driver.GetScript(b.driver,'OnUpdate'))

    def test_unacknowledged_final_does_not_complete(self):
        self.h.connect();op=self.prepare('gm.level',name='Tester',value=80);self.r.Execute(self.r,op)
        self.h.reply(ack=False);self.assertIsNotNone(self.r.Broker.active)
        self.h.reply();self.assertEqual(op.state,'handler_complete')

    def test_response_limit_is_not_success(self):
        self.h.connect();op=self.prepare('gm.level',name='Tester',value=80);self.r.Execute(self.r,op)
        self.h.reply('x'*65537)
        self.assertEqual(op.state,'response_limit');self.assertEqual(len(op.lines),0)

    def test_queue_limit_and_stop_preserve_active_operation(self):
        self.h.connect();b=self.r.Broker
        for _ in range(32):
            op=self.prepare('gm.pinfo',name='Tester');self.assertNotIsInstance(self.r.Execute(self.r,op),tuple)
        result=self.r.Execute(self.r,self.prepare('gm.pinfo',name='Tester'))
        self.assertEqual(result[1],'queue_full')
        active=b.active;b.Stop(b)
        self.assertEqual(len(b.queue),0);self.assertEqual(b.active.counter,active.counter)

    def test_counter_exhaustion_does_not_reuse_identifier(self):
        self.h.connect();b=self.r.Broker;b.issued=65535
        op=self.prepare('gm.pinfo',name='Tester');self.r.Execute(self.r,op);self.h.reply()
        result=self.r.Execute(self.r,self.prepare('gm.pinfo',name='Tester'))
        self.assertEqual(result[1],'counter_exhausted');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_selected_target_change_blocks_queued_mutation(self):
        self.h.connect();self.r.Execute(self.r,self.prepare('gm.pinfo',name='Tester'))
        op=self.prepare('gm.setskill',name='Tester',skill=171,value=450,maximum=450);self.r.Execute(self.r,op)
        self.h.lua.globals().targetGUID='Player-2';self.h.reply()
        self.assertEqual(op.state,'stale_target');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_named_target_does_not_depend_on_native_selection(self):
        self.h.connect();self.h.lua.globals().targetName='Other'
        op=self.prepare('gm.item',name='Tester',item=36912,count=20,direction='give')
        self.r.Execute(self.r,op)
        self.assertEqual(op.command,'additem Tester 36912 20');self.assertEqual(op.state,'sent')

    def test_selected_target_never_silently_falls_back_to_self(self):
        self.h.lua.globals().targetGUID=None
        self.error('gm.setskill','select_player',skill=171,value=1,maximum=75,name='Tester')
        self.h.lua.globals().targetGUID='Creature-1';self.h.lua.globals().targetNPC=True
        self.error('gm.talentpoints','select_player',name='Tester',value=71)

    def test_action_argument_injection_and_invalid_quantities_rejected(self):
        for name in ['Tester\nserver shutdown 0','Tester other','|Hplayer:Tester|h','Tester;']:
            self.error('gm.level','invalid_name',name=name,value=80)
        for amount in [0,-1,'nan','inf',1.5,100001]:
            self.error('gm.item','invalid_item_amount',name='Tester',item=36912,count=amount,direction='give')

    def test_item_link_converts_to_id_and_removal_is_signed(self):
        link='|cffffffff|Hitem:36912:0:0:0:0:0:0:0|h[Saronite Ore]|h|r'
        op=self.prepare('gm.item',name='Tester',item=link,count=2,direction='remove')
        self.assertEqual(op.command,'additem Tester 36912 -2')

    def test_item_results_are_bounded_observations_not_full_catalog(self):
        gm=self.r.modules.gm
        result=gm.ParseItems(gm,self.h.lua.table_from(['36912 - |cffffffff|Hitem:36912:0|h[Saronite Ore]|h|r','36912 - |cffffffff|Hitem:36912:0|h[Saronite Ore]|h|r','Maximum number of matches reached!']))
        self.assertEqual(len(result["items"]),1);self.assertEqual(result["items"][1].id,36912)
        self.assertTrue(result.capped);self.assertFalse(result.complete)

    def test_old_item_query_cannot_replace_newer_query(self):
        self.h.connect();self.r.SearchItems(self.r,'Saronite');self.r.SearchItems(self.r,'Cobalt')
        self.h.reply('36912 - |cffffffff|Hitem:36912:0|h[Saronite Ore]|h|r')
        self.assertIsNone(self.r.runtime.itemResults)
        self.h.reply('36909 - |cffffffff|Hitem:36909:0|h[Cobalt Ore]|h|r')
        self.assertEqual(self.r.runtime.itemResults.query,'Cobalt')

    def test_returned_item_pages_do_not_send_new_lookup_or_change_target(self):
        self.r.Open(self.r,'items')
        rows=self.h.lua.table_from([self.h.table(id=36900+i,name='Sample '+str(i)) for i in range(12)])
        self.r.runtime.itemResults=self.h.table(query='Sample',items=rows,capped=False)
        self.r.Render(self.r,'items');name=self.r.window.name.edit.GetText(self.r.window.name.edit)
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'r7_next'))
        button.callback()
        self.assertEqual(self.r.runtime.drafts['items'].itemOffset,self.r.VisibleRows(self.r,215,8))
        self.assertEqual(self.r.window.name.edit.GetText(self.r.window.name.edit),name)
        self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertTrue(any(w.kind=='button' and ('Sample '+str(self.r.runtime.drafts['items'].itemOffset)) in w.GetText(w) for _,w in self.r.Widgets.active.items()))

    def test_level_set_delta_and_talent_pool_are_distinct(self):
        self.assertEqual(self.prepare('gm.level',name='Tester',value=80).command,'character level Tester 80')
        self.assertEqual(self.prepare('gm.level_delta',name='Tester',value=-5).command,'levelup Tester -5')
        self.assertEqual(self.prepare('gm.talentpoints',name='Tester',value=71).command,'modify talentpoints 71')
        self.error('gm.talentpoints','invalid_talents',name='Tester',value=0)

    def test_profession_skill_and_all_recipes_are_distinct(self):
        skill=self.prepare('gm.setskill',name='Tester',skill=171,value=1,maximum=75)
        recipes=self.prepare('gm.recipes',name='Tester',skill=171)
        self.assertEqual(skill.command,'setskill 171 1 75');self.assertEqual(recipes.command,'learn all recipes Alchemy')
        self.error('gm.setskill','invalid_skill',name='Tester',skill=171,value=76,maximum=75)
        self.error('gm.setskill','invalid_skill',name='Tester',skill=171,value=0,maximum=75)

    def test_all_crafts_always_targets_invoker(self):
        op=self.prepare('gm.crafts',name='Other')
        self.assertEqual(op.target.mode,'self');self.assertEqual(op.target.name,'Tester')
        self.assertEqual(op.command,'learn all crafts')

    def test_money_gold_silver_copper_and_cap_guard(self):
        self.h.connect();op=self.prepare('gm.money',name='Tester',gold=1,silver=2,copper=3,direction='give')
        self.assertEqual(op.command,'modify money 10203')
        self.h.lua.globals().money=2147483640
        self.r.Execute(self.r,op)
        self.assertEqual(op.state,'boundary');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_other_player_money_grant_blocked_removal_explicit(self):
        self.h.lua.globals().targetName='Other';self.h.lua.globals().targetGUID='Player-2'
        self.error('gm.money','boundary',name='Other',gold=1,silver=0,copper=0,direction='give')
        op=self.prepare('gm.money',name='Other',gold=1,silver=0,copper=0,direction='remove')
        self.assertEqual(op.command,'modify money -10000')

    def test_money_guard_does_not_follow_mutated_draft_direction(self):
        args=self.h.table(name='Tester',gold=1,silver=0,copper=0,direction='give')
        op=self.r.Prepare(self.r,'gm.money',args);args.direction='remove'
        self.h.lua.globals().money=2147483640
        self.assertEqual(op.guard(),(False,'boundary'))

    def test_dungeonmaster_in_out_leave_and_named_travel(self):
        self.h.connect()
        for action,command in [('in','dm in'),('out','dm out'),('leave','dm leave')]:
            self.assertEqual(self.prepare('dm.'+action).command,command)
        self.assertEqual(self.prepare('dm.travel',name='Tester',direction='out').command,'dm travel Tester out')
        self.error('dm.end','invalid_session',session=0)

    def test_probe_denied_is_unknown_not_absent(self):
        self.h.connect();dm=self.r.modules.dungeonmaster;dm.Probe(dm)
        self.h.reply('Permission denied','f')
        self.assertEqual(dm.presence,'unknown');self.assertEqual(dm.authority,'unknown')

    def test_module_detection_requires_own_positive_response(self):
        self.h.connect();dm=self.r.modules.dungeonmaster;dm.Probe(dm)
        self.h.reply('=== Dungeon Master Status ===')
        self.assertEqual(dm.presence,'present')

    def test_disabled_module_cannot_execute_already_queued_action(self):
        self.h.connect();self.r.Execute(self.r,self.prepare('gm.pinfo',name='Tester'))
        op=self.prepare('dm.out');self.r.Execute(self.r,op);self.r.db.modules.dungeonmaster=False;self.h.reply()
        self.assertEqual(op.state,'disabled');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_unknown_module_does_not_enable_mutations(self):
        self.error('dm.out','module_note')
        self.error('dm.status','module_note')

    def test_playerbot_addclass_and_size_role_preview(self):
        self.h.connect();self.assertEqual(self.prepare('bots.addclass',**{'class':'paladin'}).command,'playerbots bot addclass paladin')
        self.error('bots.addclass','invalid_class',**{'class':'paladin remove all'})
        pb=self.r.modules.playerbots
        plan=pb.Composition(pb,25,'dps',self.h.lua.table())
        self.assertEqual((plan.missing.tank,plan.missing.healer,plan.missing.dps),(2,5,17))
        self.assertFalse(plan.automatic)

    def test_playerbot_existing_members_reduce_missing_slots(self):
        pb=self.r.modules.playerbots
        members=self.h.lua.table_from([self.h.table(role='tank'),self.h.table(role='healer')])
        plan=pb.Composition(pb,5,'dps',members)
        self.assertEqual((plan.missing.tank,plan.missing.healer,plan.missing.dps),(0,0,2))
        self.assertEqual(plan.existing,3)

    def test_bot_whisper_requires_fresh_positive_roster_and_is_throttled(self):
        self.h.connect();pb=self.r.modules.playerbots;pb.Probe(pb);self.h.reply('Bot roster: +Botname Paladin, -Offline Priest')
        self.assertTrue(pb.Whisper(pb,'Botname','follow'))
        self.assertEqual(len(self.h.lua.globals().chat),1)
        self.assertEqual(pb.Whisper(pb,'Botname','stay')[1],'throttled')
        self.h.lua.globals().clock=31
        self.assertEqual(pb.Whisper(pb,'Botname','stay')[1],'bot_roster_stale')
        self.assertEqual(pb.Whisper(pb,'Human','follow')[1],'bot_roster_stale')

    def test_fastforward_preview_uses_native_role_and_spec_tokens(self):
        self.h.connect();ff=self.r.modules.fastforward;ff.ReadSpecs(ff,'Tester')
        self.h.reply(['paladin: --role heal --spec holy (configured Playerbots PvE template 0)','paladin: --role tank --spec protection (configured Playerbots PvE template 1)'])
        op=self.prepare('ff.preview',name='Tester',level=80,gear='pre-raid',role='heal',spec='holy')
        self.assertIn('--role heal --spec holy',op.command);self.assertIn('--raid icc --format json',op.command)
        self.error('ff.preview','invalid_role',name='Tester',level=80,gear='normal',role='healer',spec='holy')
        self.error('ff.preview','invalid_gear',name='Tester',level=60,gear='heroic',role='tank',spec='protection')
        self.assertIn('ff apply Tester',self.prepare('ff.apply',name='Tester',level=80,gear='pre-raid',role='heal',spec='holy').command)

    def test_fastforward_cannot_pair_holy_role_with_protection_spec(self):
        self.h.connect();ff=self.r.modules.fastforward;ff.ReadSpecs(ff,'Tester')
        self.h.reply(['paladin: --role heal --spec holy (configured Playerbots PvE template 0)','paladin: --role tank --spec protection (configured Playerbots PvE template 1)'])
        self.error('ff.preview','invalid_spec',name='Tester',level=80,gear='normal',role='heal',spec='protection')
        self.h.lua.globals().clock=61
        self.assertIn('--spec holy',self.prepare('ff.preview',name='Tester',level=80,gear='normal',role='heal',spec='holy').command)

    def test_changing_character_invalidates_ff_selection_without_requests(self):
        self.h.connect();self.r.Open(self.r,'fastforward');ff=self.r.modules.fastforward
        ff.ReadSpecs(ff,'Tester');self.h.reply('paladin: --role heal --spec holy (configured Playerbots PvE template 0)')
        self.r.Render(self.r,'fastforward');self.assertEqual(len(self.r.window.ffChoice.options),3)
        self.r.ShowDetails(self.r,'Read result');self.assertTrue(self.r.window.review.IsShown(self.r.window.review))
        self.r.window.name.edit.SetText(self.r.window.name.edit,'Other')
        self.assertEqual(len(self.r.window.ffChoice.options),0);self.assertIsNone(self.r.modules.fastforward.ClassForName(self.r.modules.fastforward,'Other'))
        self.assertFalse(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_group_plan_preserves_unknown_roles_and_excess(self):
        pb=self.r.modules.playerbots
        members=self.h.lua.table_from([self.h.table(role='tank'),self.h.table(role='unknown')])
        plan=pb.Composition(pb,5,'tank',members)
        self.assertEqual(plan.missing.tank,0);self.assertEqual(plan.excess.tank,1)
        self.assertEqual(plan.unknown,1);self.assertEqual(plan.openSlots,2)

    def test_future_saved_schema_is_preserved_and_mutations_rejected(self):
        future=self.h.table(schema=99,secret='preserve')
        self.h.lua.globals().MortoizesRealmToolsDB=future;self.r.LoadSettings(self.r)
        self.assertTrue(self.r.readOnly);self.assertEqual(self.h.lua.globals().MortoizesRealmToolsDB.secret,'preserve')
        self.error('gm.level','readonly',name='Tester',value=80)

    def test_duplicate_prepared_operation_is_not_sent_twice(self):
        self.h.connect();op=self.prepare('gm.level',name='Tester',value=80)
        self.r.Execute(self.r,op);result=self.r.Execute(self.r,op)
        self.assertEqual(result[1],'already_submitted');self.assertEqual(len(self.h.lua.globals().sent),1)

    def test_full_catalog_index_does_not_execute_unreviewed_commands(self):
        self.assertEqual(len(self.r.Catalog),714)
        self.assertEqual(sum(bool(row.core) for _,row in self.r.Catalog.items()),665)
        self.error('server.shutdown','unreviewed')

    def test_input_focus_and_pool_release_restore_border_and_caret(self):
        self.r.Open(self.r,'items');w=next(w for _,w in self.r.Widgets.active.items() if w.kind=='input')
        self.assertEqual(w.kind,'input');original=tuple(w.edit.backdrop.border.values())
        w.edit.SetFocus(w.edit)
        self.assertAlmostEqual(w.edit.backdrop.border[1],118/255);self.assertEqual(w.edit.blink,.5)
        self.r.Widgets.ReleaseAll(self.r.Widgets)
        self.assertEqual(tuple(w.edit.backdrop.border.values()),original);self.assertFalse(w.edit.focus);self.assertEqual(w.edit.blink,.7)

    def test_options_widgets_restore_shared_native_border(self):
        gui=self.r.E.Libs.AceGUI;w=gui.Create(gui,'InlineGroup')
        self.r.StyleOptionGroups(self.r,self.h.table(children=self.h.lua.table_from([w])))
        self.assertAlmostEqual(w.border.border[1],215/255)
        gui.Release(gui,w);self.assertEqual(tuple(w.border.border.values()),(.2,.3,.4,1))
        edit=gui.Create(gui,'MRealmInput');edit.editbox.SetFocus(edit.editbox)
        self.assertAlmostEqual(edit.editbox.backdrop.border[1],118/255)
        gui.Release(gui,edit);self.assertEqual(tuple(edit.editbox.backdrop.border.values()),(.2,.3,.4,1))

    def test_repeated_page_switch_uses_bounded_widget_pool(self):
        self.r.Open(self.r,'items')
        for page in ['skills','level','money','catalog','dungeonmaster','playerbots','fastforward']:
            self.r.Render(self.r,page)
        count=len(self.h.lua.globals().frames)
        for _ in range(4):
            for page in ['items','skills','level','money','catalog','dungeonmaster','playerbots','fastforward']:
                self.r.Render(self.r,page)
        self.assertEqual(len(self.h.lua.globals().frames),count)

    def test_profile_font_refresh_includes_persistent_name_input(self):
        self.r.Open(self.r,'items');self.r.E.media.normFont='ChangedProfileFont';self.r.E.UpdateMedia(self.r.E)
        self.assertEqual(self.r.window.name.edit.font[1],'ChangedProfileFont')
        self.assertEqual(self.r.window.status.font[1],'ChangedProfileFont')

    def test_selected_navigation_border_survives_native_hover_restore(self):
        self.r.Open(self.r,'items');button=self.r.window.navigation['items']
        button.GetScript(button,'OnEnter')(button)
        button.GetScript(button,'OnLeave')(button)
        self.assertAlmostEqual(button.border[1],118/255)

    def test_empty_dropdown_clears_previous_pooled_selection(self):
        self.h.connect()
        self.r.Open(self.r,'skills');self.r.Render(self.r,'fastforward')
        self.r.window.name.edit.SetText(self.r.window.name.edit,'Unknownchar')
        selectors=[w for _,w in self.r.Widgets.active.items() if w.kind=='select']
        spec=next(w for w in selectors if len(w.options)==0)
        self.assertEqual(spec.menu.nativeText,self.r.Text(self.r,'ff_resolving'))

    def test_help_preserves_open_options_and_defers_in_combat(self):
        self.h.lua.globals().combat=True;self.r.OpenHelp(self.r)
        self.assertEqual(self.r.pendingPage,'help');self.assertIsNone(self.r.E.toggleCount)
        self.h.lua.globals().combat=False;self.r.OpenHelp(self.r);self.r.OpenHelp(self.r)
        self.assertEqual(self.r.E.toggleCount,1)
        self.assertEqual(self.r.E.Libs.AceConfigDialog.selected[3],'help')

    def test_manual_locales_and_search_describe_shipped_scope(self):
        self.r.db.language='huHU';text=self.r.Manual(self.r,'ff','')
        self.assertIn(self.r.version,text);self.assertIn('foglalás',text);self.assertNotIn('nem végrehajtható',text)
        self.r.db.language='deDE';self.assertIn('WotLK',self.r.Manual(self.r,'start',''))
        self.r.db.language='huHU';self.assertIn('Talent',self.r.Manual(self.r,'start','Talent'))


if __name__=='__main__':unittest.main()
