"""Exercise the shipped RealmTools language selector and locale load order."""
from pathlib import Path
import os,unittest
from lupa import lua51,luajit21
ROOT=Path(__file__).resolve().parents[1]
SOURCE=Path(os.environ.get('REALMTOOLS_TEST_SOURCE',ROOT/'Source/Mortoizes_RealmTools'))
if (SOURCE/'Mortoizes_RealmTools').is_dir():SOURCE=SOURCE/'Mortoizes_RealmTools'

def load(model):
    vm=model.LuaRuntime(unpack_returned_tuples=True)
    vm.execute('ElvUI={{NewModule=function()return{}end}};function GetLocale()return "enUS"end')
    ns=vm.table();loader=vm.eval('function(code,ns)return assert(loadstring(code))("Mortoizes_RealmTools",ns)end')
    loader((SOURCE/'Core/Bootstrap.lua').read_text(encoding='utf-8-sig'),ns)
    for name in ['Messages','Bots','Native','Workflows','Compact','Access','BotSpecs']:
        loader((SOURCE/'Locales'/f'{name}.lua').read_text(encoding='utf-8-sig'),ns)
    ns.RT.db=vm.table(language='huHU')
    return vm,ns.RT

class RealmHungarianReviewTests(unittest.TestCase):
    def test_authored_item_actions_use_the_original_game_term(self):
        expected={'give':'Item adása','inspect_equipment':'Megfigyelt felszerelés; egérrel natív Item-tooltip','related_send_items':'Itemek postázása','bot_advanced':'Stratégiák, Itemek és helyezkedés'}
        for model in [lua51,luajit21]:
            vm,rt=load(model)
            for key,hu in expected.items():
                with self.subTest(vm=model.__name__,key=key):self.assertEqual(rt.Text(rt,key),hu)
            rt.db.language='enUS';self.assertEqual(rt.Text(rt,'give'),'Give item')
            rt.db.language='auto';self.assertEqual(rt.Text(rt,'give'),'Give item')
            self.assertEqual(vm.eval('GetLocale()'),'enUS')

    def test_native_identity_and_unknown_user_values_are_not_rewritten(self):
        for model in [lua51,luajit21]:
            _,rt=load(model)
            for value in ['Stormwind','Shadowmourne','USER Search / Main 749172','|Hitem:49623:0:0:0:0:0:0:0|h[Shadowmourne]|h']:
                with self.subTest(vm=model.__name__,value=value):self.assertEqual(rt.Text(rt,value),value)
            self.assertEqual(rt.Text(rt,'bot_action_release'),'Lélek elengedése')

if __name__=='__main__':unittest.main()
