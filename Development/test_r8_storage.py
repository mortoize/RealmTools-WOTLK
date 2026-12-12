import copy
import json
import os
import unittest
from harness import Harness
from lupa.lua51 import lua_type


def plain(value):return {k:plain(v) for k,v in value.items()} if lua_type(value)=='table' else value

def record(key='rt-old',**changes):
    value=dict(abi=1,key=key,owner='Test Realm:Player-1',mode='reserve',guid=0,state='uncertain',created=100,expected=dict(level=80,gear='pre-raid',raid='icc',role='heal',spec='paladin.holy'))
    value.update(changes);return value


class FFStorageTests(unittest.TestCase):
    def harness(self,**kwargs):return Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'),**kwargs)

    def test_legacy_migration_is_idempotent_and_preserves_newer_account_state(self):
        legacy={'schema':1,'ffSerial':9,'ffJobs':{'rt-old':record()},'window':{'width':900}}
        account={'schema':1,'ffSerial':12,'ffJobs':{'rt-old':record(state='completed',guid=42,realm='Test Realm',host='')}}
        h=self.harness(saved=legacy,account_saved=account);r=h.rt;ff=r.modules.fastforward
        self.assertEqual(r.accountDB.ffJobs['rt-old'].state,'completed');self.assertEqual(r.accountDB.ffSerial,12)
        self.assertIsNone(h.lua.globals().MortoizesRealmToolsDB.ffJobs);self.assertIsNone(h.lua.globals().MortoizesRealmToolsDB.ffSerial)
        before=plain(r.accountDB);ff.LoadStorage(ff);self.assertEqual(plain(r.accountDB),before)
        self.assertEqual(len(h.lua.globals().sent),0)

    def test_legacy_migration_across_character_and_same_realm_keeps_request_without_replay(self):
        h=self.harness(saved={'schema':1,'ffSerial':3,'ffJobs':{'rt-old':record()}});r=h.rt
        self.assertEqual(r.accountDB.ffJobs['rt-old'].realm,'Test Realm');self.assertEqual(r.accountDB.ffJobs['rt-old'].host,'')
        saved=plain(r.accountDB);new=self.harness(account_saved=saved);new.lua.execute('local f=UnitGUID;UnitGUID=function(unit) if unit=="player" then return "Player-2" end;return f(unit) end')
        ff=new.rt.modules.fastforward;entry=new.rt.accountDB.ffJobs['rt-old'];self.assertTrue(ff.IsVisible(ff,entry))
        self.assertEqual(entry.owner,'Test Realm:Player-1');self.assertEqual(len(new.lua.globals().sent),0)
        self.assertEqual(new.rt.accountDB.ffSerial,3)

    def test_future_character_and_account_schemas_are_preserved_without_mutation(self):
        future={'schema':99,'ffJobs':{'opaque':{'future':True}},'ffSerial':99}
        h=self.harness(saved=future);self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsDB),future)
        account={'schema':99,'ffJobs':{'opaque':{'future':True}}};h=self.harness(account_saved=account);h.connect()
        self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsAccountDB),account)
        result=h.rt.Run(h.rt,'ff.reserve',h.table(account='ACCOUNT',**{'class':'paladin'},level=80,gear='pre-raid',role='heal',spec='holy'))
        self.assertEqual(result,(None,'readonly'));self.assertEqual(len(h.lua.globals().sent),0)
        self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsAccountDB),account)

    def test_capacity_and_collision_preserve_original_legacy_and_account_records(self):
        legacy={'schema':1,'ffJobs':{'rt-'+str(i):record('rt-'+str(i)) for i in range(33)}}
        h=self.harness(saved=legacy);self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsDB.ffJobs),legacy['ffJobs'])
        self.assertEqual(h.rt.modules.fastforward.Journal(h.rt.modules.fastforward),(None,'ff_jobs_full'))
        legacy={'schema':1,'ffJobs':{'rt-old':record(guid=1)}};account={'schema':1,'ffJobs':{'rt-old':record(guid=2)}}
        h=self.harness(saved=legacy,account_saved=account)
        self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsAccountDB),account)
        self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsDB.ffJobs),legacy['ffJobs'])
        self.assertEqual(h.rt.modules.fastforward.Journal(h.rt.modules.fastforward),(None,'ff_storage_error'))

    def test_host_and_realm_isolation_prevent_forgetting_other_scope(self):
        entry=record(realm='Test Realm',host='other.example')
        h=self.harness(account_saved={'schema':1,'ffJobs':{'rt-old':entry}});ff=h.rt.modules.fastforward
        self.assertFalse(ff.IsVisible(ff,h.rt.accountDB.ffJobs['rt-old']))
        self.assertEqual(ff.Forget(ff,'rt-old'),(None,'ff_unknown_job'))
        self.assertIsNotNone(h.rt.accountDB.ffJobs['rt-old']);self.assertEqual(len(h.lua.globals().sent),0)

    def test_reservation_persistence_omits_account_name_and_raw_command_response(self):
        h=self.harness();h.connect();r=h.rt
        r.Run(r,'ff.reserve',h.table(account='PRIVATEACCOUNT',**{'class':'paladin'},level=80,gear='pre-raid',role='heal',spec='holy'))
        text=json.dumps(plain(r.accountDB));self.assertNotIn('PRIVATEACCOUNT',text);self.assertNotIn('ff reserve',text);self.assertNotIn('talents',text)
        self.assertIsNone(r.db.ffJobs);self.assertEqual(len(plain(r.accountDB)['ffJobs']),1)

    def test_malformed_record_fields_are_preserved_and_block_tracking_without_ui_error(self):
        for changes in [dict(expected={}),dict(state='future'),dict(created='not-time'),dict(host=17)]:
            account={'schema':1,'ffJobs':{'rt-old':record(**changes)}}
            h=self.harness(account_saved=account);h.rt.Open(h.rt,'fastforward')
            self.assertEqual(plain(h.lua.globals().MortoizesRealmToolsAccountDB),account)
            self.assertEqual(h.rt.modules.fastforward.Journal(h.rt.modules.fastforward),(None,'ff_storage_error'))
