"""Read pagination and native240-byte deferred replies; no live client/server calls."""
import importlib
import json
import os
import unittest
from unittest.mock import patch
from harness import Harness
from test_ff_management import job,listing,history
from test_r11_admin import bot


class BoundedReplyContract:
    def setUp(self):
        with patch('harness.LuaRuntime',importlib.import_module('lupa.'+self.backend).LuaRuntime):self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'))
        self.r=self.h.rt;self.h.connect();self.ff=self.r.modules.fastforward

    def reply(self,data):
        raw=json.dumps(data,separators=(',',':'));self.h.reply(raw);return len(raw)

    def test_twenty_ui_jobs_use_twenty_small_native_replies(self):
        rows=[job(i) for i in range(40,20,-1)]
        self.assertGreater(len(json.dumps(listing(rows))),15000)
        self.ff.ReadServerList(self.ff);sizes=[]
        for i,row in enumerate(rows):
            self.assertIn('--limit 1',self.r.Broker.active.command)
            if i:self.assertIn('--before '+str(rows[i-1]['jobId']),self.r.Broker.active.command)
            page=listing([row],True,row['jobId']);page.update(limit=1,total=33,states={'reserved':33})
            sizes.append(self.reply(page))
        c=self.ff.ServerCache(self.ff);self.assertEqual(len(c.rows),20);self.assertEqual(c.nextBefore,21);self.assertTrue(c.hasMore)
        self.assertEqual(len(self.h.lua.globals().sent),20);self.assertIsNone(self.r.Broker.active);self.assertLess(max(sizes),4096)
        self.assertEqual(len(self.r.runtime.history),1);self.assertEqual(self.r.runtime.history[1].action,'ff.list')

    def test_zero_and_last_partial_page_finish_without_extra_reads(self):
        self.ff.ReadServerList(self.ff);d=listing([]);d['limit']=1;self.reply(d);self.assertEqual(len(self.ff.ServerCache(self.ff).rows),0)
        self.ff.ReadServerList(self.ff)
        for i in [3,2,1]:
            d=listing([job(i)],i>1,i if i>1 else None);d.update(limit=1,total=3);self.reply(d)
        self.assertEqual(len(self.ff.ServerCache(self.ff).rows),3);self.assertEqual(len(self.h.lua.globals().sent),4)

    def test_stop_or_navigation_prevents_remaining_list_requests(self):
        self.r.Open(self.r,'fastforward');self.r.Navigate(self.r,'ff','jobs')
        d=listing([job(30)],True,30);d['limit']=1;self.reply(d);self.assertIn('--before 30',self.r.Broker.active.command)
        self.r.Navigate(self.r,'gm','quick');count=len(self.h.lua.globals().sent)
        d=listing([job(29)],True,29);d['limit']=1;self.reply(d)
        self.assertEqual(len(self.h.lua.globals().sent),count);self.assertIsNone(self.r.Broker.active)

    def test_oversized_count_cursor_loop_and_mid_batch_failure_do_not_publish_partial_page(self):
        self.ff.ReadServerList(self.ff);d=listing([job(30)],True,30);d['limit']=1;self.reply(d)
        d=listing([job(30)],True,30);d['limit']=1;self.reply(d)
        self.assertEqual(len(self.ff.ServerCache(self.ff).rows),0);self.assertEqual(len(self.h.lua.globals().sent),2)
        self.ff.ReadServerList(self.ff);d=listing([job(29),job(28)]);d['limit']=1;self.reply(d)
        self.assertEqual(len(self.ff.ServerCache(self.ff).rows),0)

    def test_twenty_history_events_are_assembled_from_single_record_replies(self):
        c=self.ff.ServerCache(self.ff);c.selected=17;self.ff.ReadServerHistory(self.ff,17)
        for i in range(40,20,-1):
            self.assertIn('--limit 1',self.r.Broker.active.command)
            d=history();d['events'][0]['eventId']=i;d.update(hasMore=True,nextBefore=i);self.reply(d)
        self.assertEqual(len(c.history.events),20);self.assertEqual(c.history.nextBefore,21);self.assertEqual(len(self.h.lua.globals().sent),20)

    def filters(self):
        self.h.lua.execute('''
          systemFilter=nil; visibleSystem={}
          function ChatFrame_AddMessageEventFilter(_,callback) systemFilter=callback end
          statusFrame=CreateFrame("Frame")
          statusFrame:SetScript("OnEvent",function(frame,event,message,...)
            if not systemFilter(frame,event,message,...) then visibleSystem[#visibleSystem+1]=message end
          end)
        ''')
        self.r.Deferred.InstallChatFilter(self.r.Deferred);return self.h.lua.globals().statusFrame

    def status(self):
        self.r.Access.ProbeOwn(self.r.Access,'playerbots');self.h.reply()
        return json.dumps(dict(schemaVersion=1,ok=True,realmId='1',evaluatedAt='2026-12-20T11:00:00Z',data=dict(module='Playerbots.Use',accountId='1',ownAccess=True,gmBypass=True,moduleState='enabled',runtimeReady=True,padding='x'*180)),separators=(',',':'))

    def event(self,frame,text,first):
        callback=frame.GetScript(frame,'OnEvent');driver=self.r.Broker.driver;event=driver.GetScript(driver,'OnEvent')
        if first:callback(frame,'CHAT_MSG_SYSTEM',text);event(driver,'CHAT_MSG_SYSTEM',text)
        else:event(driver,'CHAT_MSG_SYSTEM',text);callback(frame,'CHAT_MSG_SYSTEM',text)

    def test_real_native_chunk_size_is_suppressed_in_both_event_orders(self):
        for first in [True,False]:
            self.setUp();frame=self.filters();body=self.status();self.assertGreater(len(body),240)
            for start in range(0,len(body),240):self.event(frame,body[start:start+240],first)
            self.assertEqual(len(self.h.lua.globals().visibleSystem),0);self.assertTrue(self.r.Access.Use(self.r.Access,'playerbots'))

    def test_unrelated_interleaved_system_message_is_immediately_visible(self):
        frame=self.filters();body=self.status();self.event(frame,body[:240],True)
        self.event(frame,'Ordinary system message',True);self.event(frame,body[240:],True)
        self.assertEqual(list(self.h.lua.globals().visibleSystem.values()),['Ordinary system message']);self.assertTrue(self.r.Access.Use(self.r.Access,'playerbots'))

    def test_timeout_releases_held_unverified_chunks_to_chat_owner(self):
        frame=self.filters();body=self.status();self.event(frame,body[:240],True)
        self.h.lua.globals().clock=36;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(list(self.h.lua.globals().visibleSystem.values()),[body[:240]])

    def test_utf8_native_boundaries_are_reconstructed_in_both_event_orders(self):
        short=False
        for first in [True,False]:
            for lead in range(4):
                self.setUp();frame=self.filters();body=json.loads(self.status())
                body['data']['padding']='x'*lead+'\U0001f642'*180
                raw=json.dumps(body,ensure_ascii=False,separators=(',',':')).encode('utf-8');parts=[]
                while raw:
                    end=min(240,len(raw))
                    while end<len(raw) and 128<=raw[end]<192:end-=1
                    parts.append(raw[:end].decode('utf-8'));raw=raw[end:]
                short=short or any(237<=len(part.encode('utf-8'))<240 for part in parts)
                for part in parts:self.event(frame,part,first)
                self.assertEqual(len(self.h.lua.globals().visibleSystem),0);self.assertTrue(self.r.Access.Use(self.r.Access,'playerbots'))
                self.assertIsNone(self.r.Deferred.statusHold)
        self.assertTrue(short)

    def test_timeout_replays_each_chat_frames_own_held_messages_once(self):
        frame=self.filters();body=self.status()
        self.h.lua.execute('''
          otherFrame=CreateFrame("Frame");otherVisible={}
          otherFrame:SetScript("OnEvent",function(frame,event,message,...)
            if not systemFilter(frame,event,message,...) then otherVisible[#otherVisible+1]=message end
          end)
        ''')
        other=self.h.lua.globals().otherFrame
        frame.GetScript(frame,'OnEvent')(frame,'CHAT_MSG_SYSTEM',body[:240])
        other.GetScript(other,'OnEvent')(other,'CHAT_MSG_SYSTEM',body[:240])
        driver=self.r.Broker.driver;driver.GetScript(driver,'OnEvent')(driver,'CHAT_MSG_SYSTEM',body[:240])
        self.event(frame,'x'*240,True)
        self.h.lua.globals().clock=36;self.r.Broker.Tick(self.r.Broker)
        self.assertEqual(list(self.h.lua.globals().visibleSystem.values()),[body[:240],'x'*240])
        self.assertEqual(list(self.h.lua.globals().otherVisible.values()),[body[:240]])

    def test_chunked_admin_inventory_is_validated_and_hidden_without_foreign_storage(self):
        frame=self.filters();self.r.Run(self.r,'admin.list',self.h.table());self.h.reply()
        body=json.dumps(dict(schemaVersion=1,ok=True,realmId='1',evaluatedAt='2026-12-20T11:00:00Z',data=dict(snapshotId='s1',total=2,items=[bot(),bot(guid='19',name='Second')],nextCursor=None)),separators=(',',':'))
        for start in range(0,len(body),240):self.event(frame,body[start:start+240],True)
        self.assertEqual(len(self.h.lua.globals().visibleSystem),0);self.assertEqual(self.r.Admin.pages[1].total,2)

    def test_background_capability_reads_do_not_fill_user_result_history(self):
        self.r.Access.Read(self.r.Access,'commands','access.commands',self.h.lua.eval('function() end'))
        self.h.reply(['Available commands:','|- help'])
        self.assertEqual(len(self.r.runtime.history),0);self.assertIsNone(self.r.runtime.lastOperation)


class Lua51BoundedReplyTests(BoundedReplyContract,unittest.TestCase):backend='lua51'
class LuaJITBoundedReplyTests(BoundedReplyContract,unittest.TestCase):backend='luajit21'

if __name__=='__main__':unittest.main()
