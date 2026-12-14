"""Deferred native replies: actual addon Lua, source-derived wire samples."""
import json
import os
import unittest
from harness import Harness


class DeferredProtocolTests(unittest.TestCase):
    def setUp(self):
        self.h = Harness(os.environ.get("REALMTOOLS_TEST_SOURCE"))
        self.r = self.h.rt
        self.h.lua.execute('received={};function matchReply(d) return d.accountId=="42" end')

    def submit(self, mutates=False):
        return self.r.Broker.Submit(self.r.Broker, self.h.table(
            command="dm access status --format json", action="access.test",
            mutates=mutates, deferred=self.h.table(match=self.h.lua.globals().matchReply),
            callback=self.h.eval('function(op) received[#received+1]=op end')))

    def body(self, account="42", **extra):
        data={"module":"DM.Use", "accountId":account, "ownAccess":True, **extra}
        return json.dumps({"schemaVersion":1,"ok":True,"realmId":"1",
                          "evaluatedAt":"2026-12-14T12:00:00Z","data":data},
                         ensure_ascii=False,separators=(",",":"))

    def system(self, text):
        self.r.Deferred.Receive(self.r.Deferred,text)

    def test_transport_ok_waits_for_matching_business_json(self):
        op=self.submit();self.h.reply()
        self.assertEqual(op.state,"awaiting_result")
        self.assertEqual(len(self.h.lua.globals().received),0)
        self.system(self.body())
        self.assertEqual(op.state,"handler_complete")
        self.assertEqual(op.data.accountId,"42")
        self.assertEqual(len(self.h.lua.globals().received),1)
        self.assertIsNone(self.r.Broker.active)

    def test_chunked_utf8_and_escaped_braces_are_reassembled_without_newlines(self):
        op=self.submit();self.h.reply()
        body=self.body(note='Árvíztűrő { "idézet" } '+("ő"*700))
        # Native formatter never splits a UTF-8 code point.
        chunks=[];part=""
        for ch in body:
            if len((part+ch).encode("utf-8"))>240:chunks.append(part);part=""
            part+=ch
        chunks.append(part)
        for part in chunks:self.system(part)
        self.assertEqual(op.state,"handler_complete")
        self.assertEqual(op.data.note,'Árvíztűrő { "idézet" } '+("ő"*700))

    def test_foreign_target_and_non_json_noise_cannot_complete_request(self):
        op=self.submit();self.h.reply()
        self.system("Ordinary unrelated system notice")
        self.system(self.body("777"))
        self.assertEqual(op.state,"awaiting_result")
        self.assertIsNone(op.data)
        self.system(self.body())
        self.assertEqual(op.data.accountId,"42")

    def test_inline_correlated_business_error_uses_envelope_not_transport_ok(self):
        op=self.submit(True)
        error=json.dumps({"schemaVersion":1,"ok":False,"realmId":"1","evaluatedAt":"2026-12-14T12:00:00Z",
                          "error":{"code":"ACCESS_DENIED","message":"Exact native denial","details":{}}})
        self.h.reply(error)
        self.assertEqual(op.state,"handler_failed")
        self.assertEqual(op.businessError,"ACCESS_DENIED")
        self.assertTrue(op.businessCorrelated)

    def test_unframed_generic_error_keeps_mutation_outcome_uncertain(self):
        op=self.submit(True);self.h.reply()
        self.system(json.dumps({"schemaVersion":1,"ok":False,"realmId":"1","evaluatedAt":"2026-12-14T12:00:00Z",
                                "error":{"code":"DATABASE_ERROR","message":"Unknown outcome","details":{}}}))
        self.assertEqual(op.state,"uncertain")
        self.assertFalse(op.businessCorrelated)
        self.assertIsNone(op.data)

    def test_timeout_never_replays_mutation_and_releases_idle_driver(self):
        op=self.submit(True);self.h.reply();wire=len(self.h.lua.globals().sent)
        self.h.lua.globals().clock=36
        self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(op.state,"timeout")
        self.assertEqual(len(self.h.lua.globals().sent),wire)
        self.assertIsNone(self.r.Broker.driver.GetScript(self.r.Broker.driver,"OnUpdate"))

    def test_stream_and_json_decoder_bounds_do_not_expand_legacy_default(self):
        text=json.dumps({"note":"x"*70000})
        self.assertEqual(self.r.JSON.Decode(text)[1],"json_limit")
        self.assertEqual(len(self.r.JSON.Decode(text,131072).note),70000)
        op=self.submit();self.h.reply()
        self.system('{"schemaVersion":1,"note":"'+("x"*131072))
        self.assertEqual(op.state,"response_limit")
        self.assertIsNone(op.data)

    def test_wrong_schema_realm_and_trailing_text_cannot_supply_data(self):
        op=self.submit();op.realmId="1";self.h.reply()
        self.system(self.body().replace('"realmId":"1"','"realmId":"2"'))
        self.system(self.body()+" trailing")
        self.system(self.body().replace('"schemaVersion":1','"schemaVersion":2'))
        self.assertEqual(op.state,"awaiting_result")
        self.assertIsNone(op.data)
