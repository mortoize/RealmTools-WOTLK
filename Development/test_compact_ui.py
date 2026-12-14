"""R7 public interactions. Actual peer Lua, explicitly modelled client primitives."""
import hashlib
import json
import os
import struct
import unittest
from pathlib import Path
from harness import Harness
from group_fixture import install_group


class CompactUITests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect()

    def test_empty_native_button_font_is_explicitly_bound_before_styling_and_reuse(self):
        raw=self.h.lua.globals().CreateFrame('Button',None,self.h.lua.globals().UIParent)
        raw.SetNormalFontObject(raw,self.h.lua.globals().GameFontNormal);raw.SetText(raw,'')
        self.assertIsNone(raw.GetFontString(raw))
        self.r.Open(self.r,'playerbots');w=self.r.Widgets
        for _,button in self.r.window.navSlots.items():self.assertIsNotNone(button.GetFontString(button))
        button=w.Button(w,self.r.window.body,'',None,90);text=button.GetFontString(button)
        self.assertIsNotNone(text);self.assertEqual(text.font[2],13)
        button.SetText(button,'Visible');self.assertEqual(text.GetText(text),'Visible')
        w.ReleaseAll(w);reused=w.Button(w,self.r.window.body,'Again',None,90)
        self.assertEqual(reused.GetFontString(reused).GetText(reused.GetFontString(reused)),'Again')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_native_checkbox_sends_gm_on_off_and_checks_only_after_server_completion(self):
        self.r.Open(self.r,'playerbots');f=self.r.window;check=f.gmCheck.check
        self.assertEqual(check.kind,'CheckButton');self.assertTrue(check.isSkinned)
        self.assertEqual(check.GetCheckedTexture(check).GetTexture(check.GetCheckedTexture(check)),r'Interface\Buttons\UI-CheckBox-Check')
        check.SetChecked(check,True);check.GetScript(check,'OnClick')()
        self.assertIsNotNone(self.r.Broker.active);self.assertEqual(self.r.Broker.active.command,'gm on')
        self.assertFalse(check.GetChecked(check));self.assertTrue(check.disabled)
        self.h.reply()
        self.assertTrue(check.GetChecked(check));self.assertIsNone(self.r.db.gmView)
        self.r.Navigate(self.r,'ff','apply')
        check.SetChecked(check,False);check.GetScript(check,'OnClick')()
        self.assertEqual(self.r.Broker.active.command,'gm off');self.assertTrue(check.GetChecked(check))
        self.h.reply()
        self.assertFalse(check.GetChecked(check));self.assertIsNone(self.r.db.gmView);self.assertEqual(self.r.uiModule,'ff')
        self.assertEqual(self.r.modules.gm.authority,'unknown')
        self.assertEqual(len(self.h.lua.globals().sent),2);self.assertEqual(len(self.h.lua.globals().chat),0)

    def test_saved_gm_view_cannot_remove_verified_rights_and_future_schema_stays_untouched(self):
        self.r.Open(self.r,'playerbots')
        for module,page in [('gm','quick'),('ff','apply'),('bots','accounts'),('dm','gm'),('more','treasure')]:
            self.r.Navigate(self.r,module,page);self.assertEqual(self.r.uiModule,module);self.assertEqual(self.r.uiPage,page)
        h=Harness(saved={'schema':99,'gmView':True,'ui':{'minimap':{'hide':True}}})
        h.rt.Open(h.rt,'playerbots');h.rt.SetGMView(h.rt,False)
        saved=h.lua.globals().MortoizesRealmToolsDB
        self.assertTrue(saved.gmView);self.assertTrue(saved.ui.minimap.hide);self.assertEqual(saved.schema,99)
        self.assertIsNone(saved.window)

    def test_layout_migrates_once_keeps_recovery_and_respects_small_screen(self):
        h=Harness(saved={'schema':1,'gmView':True,'window':{'width':1380,'height':945,'x':8,'y':9},'ffSerial':14,'favorites':{'r6-0001':True}})
        r=h.rt;r.Open(r,'items');self.assertEqual(r.window.GetWidth(r.window),900)
        self.assertEqual(r.db.ui.previousWindow.width,1380);self.assertEqual(r.accountDB.ffSerial,14);self.assertTrue(r.db.favorites['r6-0001'])
        r.window.SetSize(r.window,820,510);r.LayoutWindow(r,True);r.window.Hide(r.window);r.Open(r)
        self.assertEqual(r.window.GetWidth(r.window),820);self.assertEqual(r.db.ui.previousWindow.width,1380)
        h.lua.globals().UIParent.SetSize(h.lua.globals().UIParent,640,480);r.LayoutWindow(r,True)
        self.assertLessEqual(r.window.GetWidth(r.window),616);self.assertLessEqual(r.window.GetHeight(r.window),456)
        self.assertIsNone(r.window.GetScript(r.window,'OnUpdate'));self.assertEqual(len(h.lua.globals().sent),0)

    def test_target_scope_self_selected_named_never_selects_or_keeps_vanished_target(self):
        self.r.Open(self.r,'items');f=self.r.window;choice=f.scopeChoice
        choice.callback('self');self.assertEqual(f.name.edit.GetText(f.name.edit),'Tester');self.assertFalse(f.name.IsShown(f.name))
        self.h.lua.globals().targetName='Other';self.h.lua.globals().targetGUID='Player-2'
        choice.callback('selected');self.assertEqual(f.name.edit.GetText(f.name.edit),'Other')
        self.h.lua.globals().targetName=None;self.h.lua.globals().targetGUID=None;self.r.RefreshStatus(self.r)
        self.assertEqual(f.name.edit.GetText(f.name.edit),'')
        choice.callback('named');f.name.edit.SetText(f.name.edit,'Typedname');self.r.RefreshStatus(self.r)
        self.assertEqual(f.name.edit.GetText(f.name.edit),'Typedname');self.assertTrue(f.name.IsShown(f.name))
        self.assertIsNone(self.h.lua.globals().targetGUID);self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_picker_shows_native_value_arrow_scrolls_all_options_and_rejects_reused_lease(self):
        self.r.Open(self.r,'skills');w=self.r.Widgets
        select=next(f for _,f in w.active.items() if f.kind=='select' and len(f.options)>10)
        self.assertNotEqual(select.valueText.GetText(select.valueText),'');self.assertEqual(select.arrow.GetText(select.arrow),'v')
        select.menu.GetScript(select.menu,'OnClick')();p=w.picker
        self.assertTrue(p.IsShown(p));self.assertEqual(len(p.rows),10)
        for _ in range(20):p.GetScript(p,'OnMouseWheel')(p,-1)
        self.assertEqual(p.offset,len(select.options)-10)
        expected=select.options[len(select.options)][1];p.rows[10].GetScript(p.rows[10],'OnClick')()
        self.assertEqual(self.r.runtime.drafts.skills.skill,expected);self.assertFalse(p.IsShown(p))
        select=next(f for _,f in w.active.items() if f.kind=='select');w.OpenSelect(w,select)
        select.lease+=1;before=self.r.runtime.drafts.skills.skill;p.rows[1].GetScript(p.rows[1],'OnClick')()
        self.assertEqual(self.r.runtime.drafts.skills.skill,before);self.assertFalse(p.IsShown(p))
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_picker_escape_outside_click_navigation_and_profile_fonts_release_it(self):
        self.r.Open(self.r,'skills');w=self.r.Widgets
        select=next(f for _,f in w.active.items() if f.kind=='select');w.OpenSelect(w,select);p=w.picker
        p.GetScript(p,'OnKeyDown')(p,'ESCAPE');self.assertFalse(p.IsShown(p))
        w.OpenSelect(w,select);p.dismiss.GetScript(p.dismiss,'OnClick')();self.assertFalse(p.IsShown(p))
        w.OpenSelect(w,select);self.r.E.db.general.fontSize=20;w.LayoutSelect(w)
        self.assertEqual(p.rows[1].GetFontString(p.rows[1]).font[2],20)
        self.assertEqual(p.rows[1].GetHeight(p.rows[1]),31)
        self.r.Navigate(self.r,'gm','character');self.assertFalse(p.IsShown(p));self.assertIsNone(p.owner)

    def test_incoming_data_preserves_focused_text_picker_and_open_review(self):
        self.r.Open(self.r,'items');w=self.r.Widgets
        edit=next(f.edit for _,f in w.active.items() if f.kind=='input');edit.SetText(edit,'Cobalt');edit.SetFocus(edit)
        count=len(self.h.lua.globals().frames);self.r.RequestRender(self.r,'items')
        self.assertTrue(edit.HasFocus(edit));self.assertEqual(edit.GetText(edit),'Cobalt');self.assertTrue(self.r.runtime.uiPending)
        self.assertEqual(len(self.h.lua.globals().frames),count)
        edit.ClearFocus(edit);select=next(f for _,f in w.active.items() if f.kind=='select');w.OpenSelect(w,select)
        self.r.RequestRender(self.r);self.assertTrue(w.picker.IsShown(w.picker));w.CloseSelect(w)
        self.r.ShowDetails(self.r,'Read result');self.r.RequestRender(self.r)
        self.assertTrue(self.r.window.review.IsShown(self.r.window.review));self.assertEqual(self.r.window.review.text.GetText(self.r.window.review.text),'Read result')
        self.r.window.review.Hide(self.r.window.review);self.r.window.refreshControl.callback()
        self.assertIsNone(self.r.runtime.uiPending);self.assertFalse(self.r.window.refreshControl.IsShown(self.r.window.refreshControl))

    def test_module_local_workspaces_reuse_frames_without_queries_and_restore_only_valid_pages(self):
        self.r.Open(self.r,'items')
        routes=[(m,row[1]) for m,rows in self.r.uiMenus.items() for _,row in rows.items()]
        for _ in range(2):
            for module,page in routes:self.r.Navigate(self.r,module,page)
        baseline=len(self.h.lua.globals().frames)
        for _ in range(3):
            for module,page in routes:self.r.Navigate(self.r,module,page)
        self.assertEqual(len(self.h.lua.globals().frames),baseline)
        self.assertEqual(len(self.h.lua.globals().sent),1);self.assertEqual(sorted([self.r.Broker.active.action]+[op.action for _,op in self.r.Broker.queue.items()]),['admin.list','ff.list']);self.assertEqual(len(self.h.lua.globals().chat),0)
        h=Harness(saved={'schema':1,'gmView':False,'ui':{'lastModule':'dm','lastPage':'gm'}})
        h.rt.Open(h.rt);self.assertEqual(h.rt.uiModule,'core');self.assertEqual(h.rt.uiPage,'modules')

    def test_catalog_money_search_is_specific_and_native_back_returns_to_origin(self):
        n=self.r.Native
        self.assertTrue(n.Search(n,n.byId[n.byCommand['modify money']],'pénz'))
        self.assertFalse(n.Search(n,n.byId[n.byCommand['modify hp']],'pénz'))
        self.assertTrue(n.Search(n,n.byId[n.byCommand['modify money']],'PÉNZ'))
        self.r.Open(self.r,'items');self.r.Navigate(self.r,'dm','gm');self.r.OpenNative(self.r,n.byCommand['dm status'])
        self.assertEqual(self.r.uiModule,'dm');self.assertEqual(self.r.page,'native')
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'r7_previous'))
        button.callback();self.assertEqual(self.r.uiModule,'dm');self.assertEqual(self.r.uiPage,'gm')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_bot_selection_is_guid_bound_filter_is_local_and_controls_use_only_checked_bots(self):
        members=[{'name':'Tester','guid':'Player-1','class':'paladin'},{'name':'Botname','guid':'Player-2','class':'mage'},{'name':'Second','guid':'Player-3','class':'druid'},{'name':'Human','guid':'Player-4','class':'priest'}]
        install_group(self.h,members);pb=self.r.modules.playerbots;pb.ReadRoster(pb);self.h.reply('Bot roster: +Botname Mage, +Second Druid')
        self.r.Open(self.r,'playerbots');listing=self.r.window.botList
        self.assertEqual(len(listing.records),2)
        listing.rows[1].check.callback(True)
        self.assertEqual(list(self.r.runtime.botSelection.keys()),['Player-2'])
        search=next(w for _,w in self.r.Widgets.active.items() if w.kind=='input');search.edit.SetFocus(search.edit)
        count=len(self.h.lua.globals().frames);wire=len(self.h.lua.globals().sent);search.edit.SetText(search.edit,'Druid')
        self.assertEqual(len(listing.filtered),1);self.assertEqual(listing.rows[1].record.name,'Second')
        self.assertTrue(search.edit.HasFocus(search.edit));self.assertEqual(len(self.h.lua.globals().frames),count)
        self.r.DispatchSelectedBots(self.r,'follow');self.assertEqual(len(self.h.lua.globals().sent),wire)
        self.assertEqual(len(self.h.lua.globals().chat),1);self.assertEqual(self.h.lua.globals().chat[1][4],'Botname')
        members[1]['guid']='Player-9';install_group(self.h,members)
        result=self.r.BotScope(self.r,self.h.table(botScope='selected'));self.assertEqual(result[1],'bot_unit_unknown')


class LauncherTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt
        self.h.lua.execute('Minimap=CreateFrame("Frame","Minimap",UIParent);Minimap:SetSize(140,140)')
        self.r.CreateLauncher(self.r);self.b=self.r.launcher

    def test_launcher_initializes_before_options_failure_without_server_requests(self):
        h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));r=h.rt
        h.lua.execute('Minimap=CreateFrame("Frame","Minimap",UIParent);Minimap:SetSize(140,140)')
        r.initialized=None;r.InstallOptions=h.eval('function() error("deliberate native options failure") end')
        ok,error=h.eval('function(r) return pcall(r.Initialize,r) end')(r)
        self.assertFalse(ok);self.assertIn('deliberate native options failure',error)
        self.assertIsNotNone(r.launcher);self.assertTrue(r.launcher.IsShown(r.launcher))
        self.assertEqual(r.launcher.GetWidth(r.launcher),32);self.assertEqual(len(h.lua.globals().sent),0)

    def test_late_minimap_creation_recovers_on_native_world_event_without_polling(self):
        h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));r=h.rt;self.assertIsNone(r.launcher)
        h.lua.execute('Minimap=CreateFrame("Frame","Minimap",UIParent);Minimap:SetSize(140,140)')
        driver=r.Broker.driver;driver.GetScript(driver,'OnEvent')(driver,'PLAYER_ENTERING_WORLD')
        self.assertIsNotNone(r.launcher);self.assertTrue(r.launcher.IsShown(r.launcher))
        count=len(h.lua.globals().frames);driver.GetScript(driver,'OnEvent')(driver,'PLAYER_ENTERING_WORLD')
        self.assertEqual(len(h.lua.globals().frames),count);self.assertIsNone(r.launcher.GetScript(r.launcher,'OnUpdate'))
        self.assertEqual(len(h.lua.globals().sent),1);self.assertEqual(r.Broker.active.action,'connection.ping')

    def test_show_icon_reports_native_dock_hidden_and_visible_without_moving_owner(self):
        self.r.db.ui.minimap.hide=True;self.r.UpdateLauncher(self.r)
        self.assertEqual(self.r.LauncherLocation(self.r),self.r.Text(self.r,'r7_icon_hidden'))
        self.h.lua.execute('tray=CreateFrame("Frame",nil,UIParent);tray:Hide()');tray=self.h.lua.globals().tray
        self.b.SetParent(self.b,tray);self.b.ClearAllPoints(self.b);self.b.SetPoint(self.b,'CENTER',tray,'CENTER',9,11)
        self.h.lua.globals().SlashCmdList.MORTOIZEREALMTOOLS('minimap')
        self.assertFalse(self.r.db.ui.minimap.hide);self.assertTrue(self.b.IsShown(self.b));self.assertFalse(self.b.IsVisible(self.b))
        self.assertEqual(self.r.LauncherLocation(self.r),self.r.Text(self.r,'r7_icon_dock_closed'))
        self.assertEqual((self.b.anchor[4],self.b.anchor[5]),(9,11));tray.Show(tray)
        self.assertEqual(self.r.LauncherLocation(self.r),self.r.Text(self.r,'r7_icon_dock'))
        self.b.SetParent(self.b,self.h.lua.globals().Minimap)
        self.assertEqual(self.r.LauncherLocation(self.r),self.r.Text(self.r,'r7_icon_minimap'))
        self.assertEqual(len(self.h.lua.globals().sent),0);self.assertIsNone(self.b.GetScript(self.b,'OnUpdate'))

    def test_original_full32_icon_has_provenance_and_runtime_payload(self):
        raw=(self.h.source/'Media/RealmTools.tga').read_bytes();header=struct.unpack('<BBBHHBHHHHBB',raw[:18])
        self.assertEqual(header[2],2);self.assertEqual(header[8:11],(32,32,32))
        provenance=json.loads((Path(__file__).parent/'media-provenance.json').read_text(encoding='utf-8'))
        self.assertIn(hashlib.sha256(raw).hexdigest(),json.dumps(provenance))
        self.assertEqual((self.b.GetWidth(self.b),self.b.GetHeight(self.b)),(32,32))
        self.assertEqual(self.b.icon.texCoord[1],0);self.assertEqual(self.b.icon.texCoord[2],1)

    def test_native_launcher_direct_left_toggle_right_settings_has_no_menu_or_idle_update(self):
        self.b.GetScript(self.b,'OnClick')(self.b,'LeftButton');self.assertTrue(self.r.window.IsShown(self.r.window))
        self.b.GetScript(self.b,'OnClick')(self.b,'LeftButton');self.assertFalse(self.r.window.IsShown(self.r.window))
        self.b.GetScript(self.b,'OnClick')(self.b,'RightButton');selected=self.r.E.Libs.AceConfigDialog.selected
        self.assertEqual(selected[len(selected)],'appearance')
        self.assertIsNone(self.b.GetScript(self.b,'OnUpdate'));self.assertIsNone(self.r.Widgets.picker)
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_launcher_drag_lock_combat_hide_and_dock_parent_keep_owner_geometry(self):
        b=self.b;start=b.GetScript(b,'OnDragStart');start(b);self.assertTrue(b.dragging)
        b.GetScript(b,'OnUpdate')(b);self.assertEqual(self.r.db.ui.minimap.minimapPos,0)
        b.GetScript(b,'OnDragStop')(b);self.assertIsNone(b.GetScript(b,'OnUpdate'))
        self.r.db.ui.minimap.lock=True;start(b);self.assertIsNone(b.dragging)
        self.r.db.ui.minimap.lock=False;self.h.lua.globals().combat=True;start(b);self.assertIsNone(b.dragging)
        self.h.lua.globals().combat=False;self.h.lua.execute('tray=CreateFrame("Frame",nil,UIParent)')
        b.SetParent(b,self.h.lua.globals().tray);b.ClearAllPoints(b);b.SetPoint(b,'CENTER',self.h.lua.globals().tray,'CENTER',4,7)
        self.r.PlaceLauncher(self.r);self.assertEqual(b.anchor[4],4);self.assertEqual(b.anchor[5],7);start(b);self.assertIsNone(b.dragging)
        b.SetParent(b,self.h.lua.globals().Minimap);start(b);b.Hide(b);self.assertIsNone(b.GetScript(b,'OnUpdate'))
        self.r.db.ui.minimap.hide=True;self.r.UpdateLauncher(self.r);self.assertFalse(b.IsShown(b))
        self.r.db.ui.minimap.hide=False;self.r.UpdateLauncher(self.r);self.assertTrue(b.IsShown(b))

    def test_actual_ldb_absence_incompatible_and_return_preserves_one_native_icon(self):
        self.assertIsNone(self.r.launcherObject)
        self.h.lua.execute('function LibStub() return {} end');self.r.RefreshLauncherBroker(self.r);self.assertIsNone(self.r.launcherObject)
        paths=json.loads(os.environ['REALMTOOLS_LDB_SOURCES']);self.h.lua.execute('LibStub=nil;strmatch=string.match')
        for path in paths:self.h.lua.execute(Path(path).read_text(encoding='utf-8-sig'))
        self.r.RefreshLauncherBroker(self.r);obj=self.r.launcherObject;self.assertEqual(obj.type,'launcher')
        self.assertEqual(obj.icon,self.b.icon.GetTexture(self.b.icon));obj.OnClick(self.b,'LeftButton')
        self.assertTrue(self.r.window.IsShown(self.r.window));count=len(self.h.lua.globals().frames)
        self.r.RefreshLauncherBroker(self.r);self.r.CreateLauncher(self.r)
        self.assertEqual(len(self.h.lua.globals().frames),count)
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(self.b,self.r.launcher))

    def test_actual_carbonite_dock_register_place_release_preserves_direct_bindings(self):
        self.h.lua.execute('''MortoizeCarboniteRevisited={blocked=false};Nx={Map={Doc={},MDF1=function()end},NXMiniMapBut={NXOnClick=function()end}}''')
        self.h.lua.execute(Path(os.environ['REALMTOOLS_CARBONITE_DOCK']).read_text(encoding='utf-8-sig'))
        dock=self.h.lua.globals().MortoizeCarboniteRevisited.MinimapDock
        self.assertTrue(dock.IsLauncher(dock,self.b));dock.RegisterButton(dock,self.b)
        self.assertEqual(len(dock.ordered),1)
        self.h.lua.execute('testTray=CreateFrame("Frame",nil,UIParent)');tray=self.h.lua.globals().testTray
        item=dock.ordered[1];item.target=self.h.table(parent=tray,scale=1,x=16,y=16);item.owned=True
        dock.Place(dock,item);self.r.PlaceLauncher(self.r)
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(self.b.GetParent(self.b),tray))
        self.b.GetScript(self.b,'OnClick')(self.b,'LeftButton');self.assertTrue(self.r.window.IsShown(self.r.window))
        dock.UpdateMover=self.h.eval('function()end');dock.Release(dock)
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(self.b.GetParent(self.b),self.h.lua.globals().Minimap))
        self.assertIsNone(item.target);self.r.PlaceLauncher(self.r);self.assertIsNone(self.b.GetScript(self.b,'OnUpdate'))

    def test_botbar_requires_explicit_selection_survives_main_close_without_polling(self):
        self.h.connect()
        self.r.ToggleBotbar(self.r);bar=self.r.botbar
        self.assertTrue(bar.IsShown(bar));self.assertTrue(bar.buttons.follow.disabled)
        self.r.Open(self.r,'playerbots');self.r.window.Hide(self.r.window);self.assertTrue(bar.IsShown(bar))
        bar.buttons.follow.callback();self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertIsNone(bar.GetScript(bar,'OnUpdate'));self.r.ToggleBotbar(self.r);self.assertFalse(bar.IsShown(bar))


if __name__=='__main__':unittest.main()
