import json
import os
import unittest
from pathlib import Path
from harness import Harness
from ff_fixtures import reply_samples as produce


class FFProtocolTests(unittest.TestCase):
    def setUp(self):
        self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.r=self.h.rt;self.ff=self.r.modules.fastforward

    def decode(self,value):
        return self.r.JSON.Decode(json.dumps(value,separators=(',',':')))

    def test_client_samples_all31_profiles_and_levels_preserve_point_steps(self):
        rows=produce('--matrix');self.assertEqual(len(rows),93)
        profiles=set()
        for data in rows:
            with self.subTest(spec=data['spec'],level=data['level']):
                profiles.add(data['spec']);decoded=self.decode(data)
                self.assertTrue(self.ff.ValidEnvelope(self.ff,decoded))
                self.assertTrue(self.ff.ValidPlan(self.ff,decoded,True))
                self.assertEqual(len(data['talents']),data['level']-9)
                self.assertEqual(data['talents'][:3],[{'talent':1449,'rank':1},{'talent':1449,'rank':2},{'talent':1449,'rank':3}])
                self.assertEqual(data['planHash'],'18446744073709551615')
                self.assertGreater(sum(x['rank'] for x in data['talents']),71)
        self.assertEqual(len(profiles),31)

    def test_real_native_paladin_and_priest_blueprints_accept_repeated_talent_ids(self):
        source=json.loads((Path(__file__).parent/'Fixtures/ff-native-blueprints.json').read_text())
        for row in source['blueprints']:
            name={2:'paladin',5:'priest'}[row['class']]+'.'+row['spec']
            data=produce(name,str(row['level']),'completed',blueprint=row['blueprint'])[0]
            with self.subTest(spec=name):
                decoded=self.decode(data);self.assertTrue(self.ff.ValidPlan(self.ff,decoded,bool(data['items'])))
                self.assertEqual(len(data['talents']),71)
                summary=self.ff.TalentSummary(self.ff,decoded.talents)
                self.assertLess(len(summary),71);self.assertEqual(sum(r.rank for _,r in summary.items()),71)
                self.assertGreater(sum(x['rank'] for x in data['talents']),71)

    def test_step_validation_rejects_repeated_reversed_skipped_and_overbudget_ranks(self):
        base=produce('--matrix')[0]
        variants=[[{'talent':1,'rank':1},{'talent':1,'rank':1}],[{'talent':1,'rank':2}],[{'talent':1,'rank':1},{'talent':1,'rank':3}],[{'talent':1,'rank':1},{'talent':1,'rank':2},{'talent':1,'rank':1}]]
        for steps in variants:
            data=dict(base,talents=steps)
            self.assertFalse(self.ff.ValidPlan(self.ff,self.decode(data),False))
        data=dict(base,talents=[{'talent':n,'rank':1} for n in range(1,53)])
        self.assertFalse(self.ff.ValidPlan(self.ff,self.decode(data),False))

    def test_state_envelope_survives_unknown_details_and_empty_errors_have_fallback(self):
        base=produce('--matrix')[0];data=dict(base,status='completed',talents='future-format',talentFormat='future')
        decoded=self.decode(data);self.assertTrue(self.ff.ValidEnvelope(self.ff,decoded));self.assertFalse(self.ff.ValidPlan(self.ff,decoded,True))
        self.assertEqual(self.ff.ResponseError(self.ff,self.decode({'message':'','error':''})),self.r.Text(self.r,'ff_invalid_response'))
        self.assertEqual(self.ff.ResponseError(self.ff,self.decode({'message':'','error':'Exact native error'})),'Exact native error')
