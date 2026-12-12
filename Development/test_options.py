"""Actual original-ElvUI AceConfig producer; GUI/frame primitives stay modelled."""
import json
import os
import unittest
from pathlib import Path
from lupa.lua51 import LuaError
from harness import Harness


class NativeOptionsTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt
        self.h.lua.execute('LibStub=nil;strmatch=string.match;table.wipe=function(t) for k in pairs(t) do t[k]=nil end end')
        for path in json.loads(os.environ['REALMTOOLS_LDB_SOURCES']):
            self.h.lua.execute(Path(path).read_text(encoding='utf-8-sig'))
        self.h.lua.execute((Path(__file__).parent/'Fixtures/options.lua').read_text(encoding='utf-8'))
        sources=json.loads(os.environ['REALMTOOLS_OPTIONS_SOURCES'])
        self.h.lua.execute(Path(sources['AceConfigRegistry-3.0']).read_text(encoding='utf-8-sig'))
        self.h.lua.execute('LibStub.libs["AceGUI-3.0"]=ElvUI[1].Libs.AceGUI')
        self.h.lua.execute(Path(sources['AceConfigDialog-3.0']).read_text(encoding='utf-8-sig'))
        self.h.lua.execute('''nativeRegistry=LibStub("AceConfigRegistry-3.0-ElvUI");nativeDialog=LibStub("AceConfigDialog-3.0-ElvUI")
            ElvUI[1].Libs.AceConfigRegistry=nativeRegistry;ElvUI[1].Libs.AceConfigDialog=nativeDialog
            ElvUI[1].Options.type="group";ElvUI[1].Options.name="ElvUI"''')
        self.registry=self.h.lua.globals().nativeRegistry;self.dialog=self.h.lua.globals().nativeDialog
        self.r.InstallOptions(self.r)

    def validate(self):
        self.registry.ValidateOptionsTable(self.registry,self.r.E.Options,'ElvUI')

    def feed(self,*path):
        gui=self.r.E.Libs.AceGUI;container=gui.Create(gui,'InlineGroup')
        self.dialog.FeedGroup(self.dialog,'ElvUI',self.r.E.Options,container,container,self.h.lua.table_from(('mortoizesRealmTools',)+path))
        return container

    def test_native_registry_rejects_legacy_group_dialogcontrol_but_accepts_fixed_entire_tree(self):
        self.validate();group=self.r.E.Options.args.mortoizesRealmTools.args.help.args.controls
        group.dialogControl='MRealmGroup'
        with self.assertRaisesRegex(LuaError,r'ElvUI.args.mortoizesRealmTools.args.help.args.controls.dialogControl: unknown parameter'):
            self.validate()
        group.dialogControl=None;self.validate()
        self.assertEqual(group.type,'group');self.assertTrue(group.inline)
        self.assertEqual(group.args.search.dialogControl,'MRealmInput')
        self.registry.RegisterOptionsTable(self.registry,'ElvUI',self.r.E.Options)
        table=self.registry.GetOptionsTable(self.registry,'ElvUI','dialog','AceConfigDialog-3.0')
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(table,self.r.E.Options))

    def test_actual_dialog_feeds_every_own_page_after_locale_rebuild_with_native_groups(self):
        for locale in ['huHU','enUS','deDE','frFR','esES','esMX','ruRU','koKR','zhCN','zhTW']:
            self.r.db.language=locale;self.r.installOptions();self.validate()
            for path in [('appearance',),('general',),('responses',),('help',)]+[('help',p) for p in ['start','gm','bots','ff','dm','limits']]:
                with self.subTest(locale=locale,path=path):
                    container=self.feed(*path)
                    self.assertGreater(len(container.children),0)
                    for _,child in container.children.items():
                        if child.type=='InlineGroup':
                            self.assertAlmostEqual(child.border.border[1],215/255)
                            self.assertTrue(child.title.startswith('|cffd7b56d'))
                    container.ReleaseChildren(container)
        self.assertEqual(len(self.h.lua.globals().sent),0);self.assertEqual(len(self.h.lua.globals().chat),0)

    def test_native_group_style_lease_restores_callback_border_and_does_not_style_foreign_tree(self):
        gui=self.r.E.Libs.AceGUI;container=self.feed('general');group=container.children[1]
        self.assertTrue(group.mrealmBorderLease);gui.Release(gui,group)
        self.assertIsNone(group.mrealmBorderLease);self.assertEqual(tuple(group.border.border.values()),(.2,.3,.4,1))
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(group.OnRelease,group.nativeReleaseBaseline))
        foreign=gui.Create(gui,'InlineGroup');host=gui.Create(gui,'InlineGroup')
        self.h.lua.execute('ElvUI[1].Options.args.other={type="group",name="Other",args={section={type="group",name="Native",inline=true,args={body={type="description",name="Foreign"}}}}}')
        self.dialog.FeedGroup(self.dialog,'ElvUI',self.r.E.Options,host,host,self.h.lua.table_from(['other']))
        self.assertEqual(tuple(host.children[1].border.border.values()),(.2,.3,.4,1))
        self.assertIsNone(host.children[1].mrealmBorderLease);self.assertIsNone(foreign.mrealmBorderLease)

    def test_native_callbacks_search_input_and_module_preferences_survive_rebuilding_options(self):
        self.validate();args=self.r.E.Options.args.mortoizesRealmTools.args
        args.general.args.controls.args.playerbots.set(None,False);self.assertFalse(self.r.db.modules.playerbots)
        args.help.args.controls.args.search.set(None,'foglalás');self.assertEqual(self.r.runtime.helpSearch,'foglalás')
        args.help.args.controls.args.language.set(None,'huHU');self.validate()
        current=self.r.E.Options.args.mortoizesRealmTools.args
        self.assertEqual(current.help.args.controls.args.search.get(),'foglalás')
        self.assertFalse(current.general.args.controls.args.playerbots.get())
        self.assertIn('foglalás',self.r.Manual(self.r,'ff','foglalás'))
        args.help.args.controls.args.language.set(None,'enUS');self.validate()
        self.assertEqual(self.r.db.language,'enUS');self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_absent_private_widget_owner_falls_back_to_native_input_and_recovers(self):
        gui=self.r.E.Libs.AceGUI;self.r.E.Libs.AceGUI=None;self.r.InstallOptions(self.r);self.validate()
        search=self.r.E.Options.args.mortoizesRealmTools.args.help.args.controls.args.search
        self.assertIsNone(search.dialogControl);search.set(None,'Status');self.assertEqual(search.get(),'Status')
        self.r.E.Libs.AceGUI=gui;self.r.InstallOptions(self.r);self.validate()
        search=self.r.E.Options.args.mortoizesRealmTools.args.help.args.controls.args.search
        self.assertEqual(search.dialogControl,'MRealmInput');self.assertEqual(search.get(),'Status')
        self.assertEqual(len(self.h.lua.globals().sent),0)

    def test_missing_dialog_hook_recovers_when_native_owner_returns_without_duplicate_wrapper(self):
        native=self.dialog;self.r.E.Libs.AceConfigDialog=self.h.table();self.r.InstallOptions(self.r);self.validate()
        self.r.E.Libs.AceConfigDialog=native;self.r.InstallOptions(self.r)
        method=native.FeedGroup;self.r.InstallOptions(self.r)
        self.assertTrue(self.h.eval('function(a,b) return a==b end')(method,native.FeedGroup))
        self.assertTrue(self.feed('appearance').children[1].mrealmBorderLease)


if __name__=='__main__':unittest.main()
