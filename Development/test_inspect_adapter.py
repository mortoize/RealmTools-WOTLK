"""Actual InspectData API3 installer producer -> Realm Tools consumer, with client primitives modelled."""
import os
import unittest
from pathlib import Path
from harness import Harness
from group_fixture import install_group


class InspectAdapterTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.a=self.r.InspectAdapter;self.h.connect()
        self.members=[dict(name='Tester',guid='Player-1',**{'class':'paladin'}),dict(name='Botname',guid='Player-2',**{'class':'mage'})];install_group(self.h,self.members)
        peer=os.environ.get('REALMTOOLS_INSPECTDATA_CORE');self.assertTrue(peer,'required actual optional-peer installer fixture')
        self.h.lua.execute(Path(peer).read_text(encoding='utf-8'));self.i=self.r.E.InspectData
        self.h.lua.execute('''
          local I=ElvUI[1].InspectData
          nativeRecord={guid="Player-2",name="Botname",class="MAGE",level=80,stamp=100000,activeGroup=1,pointsText="0/53/18",points={0,53,18},ranks="1,2",gear="16=50704",equipment={},gems={},gearComplete=true,talentsComplete=true,captureVerified=true}
          for slot=1,18 do if slot~=4 then nativeRecord.equipment[slot]="item:"..(50700+slot)..":0:0:0:0:0:0:0:0" end end
          I.group={members={["Player-2"]={guid="Player-2",name="Botname",unit="party1",data=nativeRecord,state="U"}},order={"Player-2"}};I.wanted={}
          assert(I:SetProfessions("Player-2",{[171]=450},"native-report",false))
          nativeFingerprint=I:Fingerprint(nativeRecord)
          assert(I:SetMetric("Player-2","GearScore",{value=5123,version=1,snapshot=nativeFingerprint,signature="native-gs-v1",profile="mage",partial=false}))
          assert(I:SetMetric("Player-2","GearLensScore",{value=242000,version=1,snapshot=nativeFingerprint,signature="native-gls-v1",profile="mage",partial=false}))
          function NotifyInspect() error("Realm Tools must not start a parallel inspect") end
        ''')

    def test_actual_native_bundle_keeps_gs_gls_build_and_profession_provenance_separate(self):
        record=self.a.Read(self.a,'Botname')
        self.assertEqual(record.gs.value,5123);self.assertEqual(record.gls.value,242000)
        self.assertTrue(record.verified);self.assertEqual(list(record.points.values()),[0,53,18]);self.assertEqual(len(record['items']),17)
        self.assertEqual(record.professions[1].name,'Alchemy');self.assertEqual(record.professions[1].rank,450);self.assertEqual(record.professionSource,'native-report')
        self.assertEqual(record.gs.signature,'native-gs-v1');self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertIsNone(self.r.db.inspectCache);self.assertIsNone(self.r.db.scores)

    def test_explicit_request_is_handed_to_native_owner_queue_without_parallel_inspect(self):
        self.assertTrue(self.a.Request(self.a,'Botname'));self.assertEqual(self.i.wanted['Player-2'].unit,'party1');self.assertEqual(self.i.foreground.guid,'Player-2')
        self.assertIsNone(self.a.current);self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertEqual(self.a.Request(self.a,'Tester')[1],'inspect_self')
        self.h.lua.globals().combat=True;self.assertEqual(self.a.Request(self.a,'Botname')[1],'combat')

    def test_missing_incompatible_and_replaced_owner_block_without_taking_over(self):
        old=self.i;self.a.Read(self.a,'Botname');self.r.E.InspectData=None
        self.assertEqual(self.a.Request(self.a,'Botname')[1],'inspect_missing');self.assertIsNone(old.listeners[self.a])
        self.r.E.InspectData=self.h.table(apiVersion=2);self.assertEqual(self.a.Read(self.a,'Botname')[1],'inspect_missing')
        self.r.E.InspectData=old;self.assertEqual(self.a.Read(self.a,'Botname').gs.value,5123)

    def test_guid_class_identity_and_future_stamp_do_not_accept_wrong_observation(self):
        for field,value in [('guid','Player-9'),('class','PRIEST'),('name','Other'),('stamp',100001),('activeGroup',0),('level','80')]:
            with self.subTest(field=field):
                original=self.h.lua.globals().nativeRecord[field];self.h.lua.globals().nativeRecord[field]=value
                self.assertEqual(self.a.Read(self.a,'Botname')[1],'inspect_unknown')
                self.h.lua.globals().nativeRecord[field]=original
        self.a.Read(self.a,'Botname');self.h.lua.execute('function GetRealmName() return "Different" end');self.assertIsNone(self.a.Current(self.a,'Botname'))

    def test_partial_mismatched_dirty_and_incomplete_metrics_stay_unknown_not_zero(self):
        self.h.lua.execute('ElvUI[1].InspectData.metricTemp.GearScore["Player-2"]=ElvUI[1].InspectData.metricTemp.GearScore["Player-2"]:gsub("0$","1")')
        record=self.a.Read(self.a,'Botname');self.assertIsNone(record.gs);self.assertEqual(record.gls.value,242000)
        self.h.lua.globals().nativeRecord.gearComplete=False;record=self.a.Read(self.a,'Botname');self.assertIsNone(record.gs);self.assertIsNone(record.gls)
        self.h.lua.globals().nativeRecord.gearComplete=True;self.h.lua.globals().nativeRecord.captureVerified=False
        record=self.a.Read(self.a,'Botname');self.assertFalse(record.verified);self.assertIsNone(record.gls)

    def test_older_native_observation_is_labelled_and_callback_invalidates_only_own_view(self):
        self.h.lua.globals().clock=120;record=self.a.Read(self.a,'Botname');self.assertEqual(record.stamp,100000)
        self.assertIn('120',self.a.Summary(self.a,'Botname'));self.i.Emit(self.i,'UPDATE','Player-2');self.assertIsNone(self.a.current)
        self.assertEqual(self.i.group.members['Player-2'].data.stamp,100000);self.assertIsNotNone(self.i.metricTemp.GearScore['Player-2'])

    def test_native_profession_fingerprint_change_invalidates_old_metric_values(self):
        self.assertTrue(self.i.SetProfessions(self.i,'Player-2',self.h.lua.table_from({171:425}),'native-report',False))
        record=self.a.Read(self.a,'Botname');self.assertIsNone(record.gs);self.assertIsNone(record.gls)
        self.assertEqual(record.professions[1].rank,425)

    def test_ff_invalidation_and_ui_read_do_not_write_native_records_or_submit_requests(self):
        self.a.Read(self.a,'Botname');self.r.modules.playerbots.InvalidateObservations(self.r.modules.playerbots,'Botname');self.assertIsNone(self.a.current)
        self.r.Open(self.r,'playerbots');self.r.window.name.edit.SetText(self.r.window.name.edit,'Botname');self.r.runtime.drafts.playerbots.panel='inspect';self.r.Render(self.r)
        button=next(w for _,w in self.r.Widgets.active.items() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,'inspect_read'))
        button.callback();self.assertEqual(self.a.current.gs.value,5123);self.assertEqual(len(self.h.lua.globals().sent),0)
        self.assertEqual(len(list(self.i.wanted.keys())),0);self.assertEqual(self.h.lua.globals().nativeRecord.equipment[16],'item:50716:0:0:0:0:0:0:0:0')


if __name__=='__main__':unittest.main()
