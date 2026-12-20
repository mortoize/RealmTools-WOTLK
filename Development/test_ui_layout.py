"""Bounded original-API layout/state checks; not renderer or native font acceptance."""
import os
import unittest
from harness import Harness


class UILayoutTests(unittest.TestCase):
    def setUp(self):self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.h.connect()

    def test_small_viewport_clamps_window_and_reflows_controls_without_idle_update(self):
        parent=self.h.lua.globals().UIParent;parent.SetSize(parent,1024,720)
        self.r.Open(self.r,'skills');f=self.r.window
        self.assertEqual(f.GetWidth(f),900);self.assertEqual(f.GetHeight(f),560)
        self.assertLess(f.moduleBar.GetWidth(f.moduleBar),f.GetWidth(f))
        self.assertEqual(f.body.GetWidth(f.body),700)
        self.assertIsNone(f.GetScript(f,'OnUpdate'))
        self.assertEqual(f.scroll.anchors['TOPLEFT'][1],'TOPLEFT');self.assertEqual(f.scroll.anchors['BOTTOMRIGHT'][1],'BOTTOMRIGHT')
        f.SetSize(f,930,640);self.r.LayoutWindow(self.r,True)
        self.assertEqual(self.r.db.window.width,930);self.assertEqual(f.body.GetWidth(f.body),730)
        self.assertIsNone(f.GetScript(f,'OnUpdate'));self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_player_gm_mode_caption_click_waits_for_server_and_does_not_grant_rights(self):
        self.r.Open(self.r,'overview');f=self.r.window
        self.assertTrue(f.moduleButtons.gm.IsShown(f.moduleButtons.gm));self.assertTrue(f.moduleButtons.bots.IsShown(f.moduleButtons.bots))
        self.assertEqual(f.gmCheck.check.kind,'CheckButton');self.assertFalse(f.gmCheck.check.GetChecked(f.gmCheck.check))
        f.gmCheck.check.SetChecked(f.gmCheck.check,True);f.gmCheck.check.GetScript(f.gmCheck.check,'OnClick')()
        self.assertEqual(self.r.Broker.active.command,'gm on');self.h.reply()
        self.assertIsNone(self.r.db.gmView);self.assertTrue(self.r.runtime.gmMode);self.assertTrue(f.moduleButtons.gm.IsShown(f.moduleButtons.gm))
        self.r.Navigate(self.r,'gm','items');f.gmCheck.GetScript(f.gmCheck,'OnMouseDown')(f.gmCheck,'LeftButton')
        self.assertEqual(self.r.Broker.active.command,'gm off');self.h.reply()
        self.assertIsNone(self.r.db.gmView);self.assertFalse(self.r.runtime.gmMode);self.assertEqual(self.r.uiModule,'gm');self.assertTrue(f.moduleButtons.ff.IsShown(f.moduleButtons.ff))
        self.assertEqual(self.r.modules.gm.authority,'unknown');self.assertEqual(len(self.h.lua.globals().sent),2)

    def test_all_bot_subviews_are_reachable_and_drafts_survive_switching(self):
        self.r.Open(self.r,'playerbots');draft=self.r.runtime.drafts.playerbots;draft.strategy='frost'
        self.assertFalse(self.r.PageAvailable(self.r,'bots','invite'))  # Native owner is absent.
        views=['roster','team','advanced','world','control']
        for view in views:
            self.r.Navigate(self.r,'bots',view);self.assertEqual(draft.panel,view);self.assertEqual(draft.strategy,'frost')
        self.assertEqual(len(self.h.lua.globals().sent),0)
        peak=len(self.h.lua.globals().frames)
        self.assertLess(peak,400)  # Includes native skin frames for both selectors in each exact row.
        for _ in range(3):
            for view in views:self.r.Navigate(self.r,'bots',view)
        self.assertEqual(len(self.h.lua.globals().frames),peak)

    def test_long_notes_expand_sections_and_second_reflow_does_not_accumulate_height(self):
        self.r.Open(self.r,'overview');s=self.r.Section(self.r,'Long',100)
        note=self.r.Note(self.r,s,1,'X'*1800);self.r.ReflowSections(self.r)
        self.assertGreater(note.GetHeight(note),55);first=s.GetHeight(s)
        self.r.ReflowSections(self.r);self.assertEqual(s.GetHeight(s),first)
        self.assertGreaterEqual(s.GetHeight(s),note.GetHeight(note)+32)

    def test_language_change_refreshes_persistent_caption_and_preserves_input_focus_style(self):
        self.r.Open(self.r,'items');f=self.r.window
        edit=f.name.edit;edit.SetFocus(edit);self.assertAlmostEqual(edit.backdrop.border[1],118/255)
        self.r.db.language='enUS';self.r.Render(self.r)
        self.assertEqual(f.gmCheck.label.GetText(f.gmCheck.label),'GM mode (?)')
        self.assertEqual(f.useControl.GetText(f.useControl),self.r.Text(self.r,'selected'))
        self.assertEqual(f.navigation['items'].tooltip,self.r.Text(self.r,'items'))
        f.Hide(f);self.assertFalse(edit.HasFocus(edit));self.assertAlmostEqual(edit.backdrop.border[1],.2)

    def test_resize_debounces_once_and_defers_combat_reflow(self):
        self.r.Open(self.r,'overview');f=self.r.window
        f.GetScript(f,'OnSizeChanged')(f);self.assertIsNotNone(f.GetScript(f,'OnUpdate'))
        self.h.lua.globals().clock=.2;self.h.lua.globals().combat=True
        f.GetScript(f,'OnUpdate')(f);self.assertIsNone(f.GetScript(f,'OnUpdate'));self.assertTrue(self.r.pendingReflow)
        self.h.lua.globals().combat=False;driver=self.r.Broker.driver;driver.GetScript(driver,'OnEvent')(driver,'PLAYER_REGEN_ENABLED')
        self.assertIsNone(self.r.pendingReflow);self.assertIsNone(f.GetScript(f,'OnUpdate'));self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_native_item_tooltip_preserves_skin_hover_and_is_cleared_on_pool_reuse(self):
        self.h.lua.execute('''GameTooltip={SetOwner=function(self,owner) self.owner=owner end,SetHyperlink=function(self,link) self.link=link end,SetText=function(self,text) self.text=text end,Show=function(self) self.shown=true end,Hide=function(self) self.shown=false end}''')
        self.r.Open(self.r,'items');w=self.r.Widgets
        button=w.Button(w,self.r.window.body,'Item',self.h.eval('function() end'),240);button.itemLink='item:12345'
        button.GetScript(button,'OnEnter')(button);tip=self.h.lua.globals().GameTooltip
        self.assertEqual(tip.link,'item:12345');self.assertTrue(tip.shown);self.assertAlmostEqual(button.border[1],.5)
        button.GetScript(button,'OnLeave')(button);self.assertFalse(tip.shown)
        w.ReleaseAll(w);reused=w.Button(w,self.r.window.body,'Plain',self.h.eval('function() end'),240)
        self.assertIsNone(reused.itemLink);self.assertEqual(reused.tooltip,'Plain')

    def test_raw_input_uses_native_background_parent_and_recovers_after_pool_parent_level_change(self):
        self.r.Open(self.r,'items');w=self.r.Widgets
        field=next(f for _,f in w.active.items() if f.kind=='input');edit=field.edit;border=edit.backdrop
        self.assertTrue(self.h.eval('function(e,b,f) return e:GetParent()==b and b:GetParent()==f end')(edit,border,field))
        self.assertGreater(edit.GetFrameLevel(edit),border.GetFrameLevel(border))
        w.ReleaseAll(w);host=self.h.lua.globals().CreateFrame('Frame',None,self.r.window.body);host.SetFrameLevel(host,30)
        reused=w.Input(w,host,'Native','value',None,240)
        self.assertGreater(reused.edit.GetFrameLevel(reused.edit),reused.edit.backdrop.GetFrameLevel(reused.edit.backdrop))
        self.assertTrue(reused.edit.IsVisible(reused.edit));self.assertTrue(reused.edit.backdrop.IsVisible(reused.edit.backdrop))
        reused.Hide(reused);self.assertFalse(reused.edit.IsVisible(reused.edit));reused.Show(reused)
        self.assertTrue(reused.edit.IsVisible(reused.edit));self.assertEqual(reused.edit.GetText(reused.edit),'value')

    def test_profile_font_size_applies_to_dropdown_values_and_input_geometry_on_media_rebuild(self):
        self.r.Open(self.r,'skills');self.r.E.db.general.fontSize=20;self.r.E.UpdateMedia(self.r.E)
        for _,w in self.r.Widgets.active.items():
            if w.kind=='input':
                self.assertEqual(w.edit.font[2],20);self.assertGreaterEqual(w.GetHeight(w),w.label.GetHeight(w.label)+30)
            if w.kind=='select':
                text=self.h.lua.globals()[w.menu.GetName(w.menu)+'Text'];self.assertEqual(text.font[2],20)
        self.assertEqual(self.r.window.name.edit.font[2],20)
        self.assertEqual(self.r.window.name.GetHeight(self.r.window.name),31)
        self.assertTrue(self.r.window.name.inline)


if __name__=='__main__':unittest.main()
