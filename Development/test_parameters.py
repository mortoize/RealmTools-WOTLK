import os
import unittest
from harness import Harness


class ParameterTests(unittest.TestCase):
    def setUp(self):self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'));self.p=self.h.rt.Parameters
    def encode(self,kind,input_value,**options):return self.p.Encode(self.h.table(kind=kind,**options),input_value)
    def error(self,kind,value,error,**options):
        result=self.encode(kind,value,**options);self.assertIsInstance(result,tuple,result);self.assertEqual(result[1],error)

    def test_integer_bounds_and_uint64_precision_are_preserved(self):
        self.assertEqual(self.encode('integer','-32768',minimum=-32768,maximum=32767),'-32768')
        self.error('integer',32768,'invalid_integer',minimum=-32768,maximum=32767)
        self.error('integer',self.h.table(a=1),'invalid_integer')
        self.assertEqual(self.encode('uint64','18446744073709551615'),'18446744073709551615')
        self.error('uint64','18446744073709551616','invalid_integer')
        self.error('uint64',9007199254740992,'invalid_integer')
        self.assertEqual(self.encode('uint64','000000000000000000001'),'1')
        self.error('id',0,'invalid_integer');self.assertEqual(self.encode('id',4294967295),'4294967295')

    def test_float_finite_ranges_bool_literals_and_optional_omission(self):
        self.assertEqual(self.encode('float','-1.25'),'-1.25')
        for value in ['nan','inf','1e9999',self.h.table(a=1)]:self.error('float',value,'native_invalid_float')
        self.assertEqual(self.encode('bool',False),'0');self.assertEqual(self.encode('bool','on'),'1')
        self.error('bool','toggle','native_invalid_boolean')
        self.assertEqual(self.encode('integer','',optional=True),'')
        self.assertEqual(self.encode('literal',None,value='all'),'all')
        self.assertEqual(self.encode('literal',False,optional=True,value='all'),'')

    def test_player_names_use_native_links_and_optional_guid_ambiguity_is_blocked(self):
        self.assertEqual(self.encode('player','Tester'),'|Hplayer:Tester|h[Tester]|h')
        self.assertEqual(self.encode('player','123'),'123')
        self.error('player','123','invalid_name',optional=True)
        self.error('player','Tester\nserver exit','invalid_name')
        self.assertEqual(self.encode('account','ACCOUNT@EXAMPLE.COM'),'ACCOUNT@EXAMPLE.COM')

    def test_quoted_text_escapes_native_delimiters_and_control_data_is_rejected(self):
        self.assertEqual(self.encode('quoted','A "title" \\ path'),'"A \\"title\\" \\\\ path"')
        self.error('quoted','bad\nline','native_invalid_text')
        self.error('tail','|Hplayer:Bad|h[Bad]|h','native_invalid_text')
        self.error('token','two words','native_invalid_token')
        self.assertEqual(self.encode('tail','A message with spaces'),'A message with spaces')
        self.assertEqual(self.encode('secret','p"as\'s'),'p"as\'s')

    def test_variants_keep_float_branch_and_reject_shadowed_numeric_token(self):
        spec=self.h.lua.table_from({'kind':'variant','choices':[{'kind':'integer'},{'kind':'float'},{'kind':'token'},{'kind':'quoted'}]},recursive=True)
        self.assertEqual(self.p.Encode(spec,self.h.table(branch=2,value='1')),'1.0')
        self.assertEqual(self.p.Encode(spec,self.h.table(branch=1,value='1')),'1')
        self.assertEqual(self.p.Encode(spec,self.h.table(branch=3,value='123'))[1],'native_ambiguous_value')
        self.assertEqual(self.p.Encode(spec,self.h.table(branch=4,value='123')),'"123"')
        self.assertEqual(self.p.Encode(spec,self.h.table(branch=99,value='x'))[1],'native_branch_required')

    def test_arrays_vectors_and_teleports_follow_native_token_grammar(self):
        self.assertEqual(self.encode('array','1 2.5 -3',count=3,element=self.h.table(kind='float')),'1 2.5 -3')
        self.error('array','1 2','native_invalid_array',count=3,element=self.h.table(kind='float'))
        self.assertEqual(self.encode('vector','Alice Bob',element=self.h.table(kind='name')),'Alice Bob')
        self.assertEqual(self.encode('teleport','123'),'|Htele:123|h[123]|h')
        self.assertEqual(self.encode('teleport','Stormwind'),'Stormwind')
        self.error('teleport','a place','native_invalid_token')

    def test_duration_zero_and_positive_seconds_do_not_accidentally_become_permanent(self):
        self.assertEqual(self.encode('duration','0'),'0');self.assertEqual(self.encode('duration','120'),'120s')
        self.assertEqual(self.encode('duration','1d2h30m'),'1d2h30m')
        for value in ['0d','1w','1day','-1','1d trailing','999999999d']:self.error('duration',value,'native_invalid_duration')

    def test_join_uses_reviewed_fields_only_and_reports_sensitive_metadata(self):
        fields=self.h.lua.table_from([{'key':'name','kind':'name'},{'key':'secret','kind':'secret','sensitive':True},{'key':'extra','kind':'integer','optional':True}],recursive=True)
        joined,err,key,sensitive=self.p.Join(fields,self.h.table(name='Tester',secret='Keyvalue',unknown='server exit'))
        self.assertEqual(joined,'Tester Keyvalue');self.assertIsNone(err);self.assertTrue(sensitive)
