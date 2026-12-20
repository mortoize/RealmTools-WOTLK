"""Exact Class/Spec/count planner and native own Talents; no gameplay automation."""
import importlib
import os
import unittest
from unittest.mock import patch
from harness import Harness
from group_fixture import install_group

class SimpleTeamContract:
 def setUp(self):
  with patch('harness.LuaRuntime',importlib.import_module('lupa.'+self.backend).LuaRuntime):self.h=Harness(os.environ.get('REALMTOOLS_TEST_SOURCE'))
  self.r=self.h.rt;self.pb=self.r.modules.playerbots;self.h.connect()
  self.members=[dict(name='Tester',guid='Player-1',**{'class':'dk'})];install_group(self.h,self.members)
  self.h.lua.execute('talentPoints={0,0,71}; activeTalents=1; function GetActiveTalentGroup() return activeTalents end; function GetTalentTabInfo(i,inspect,pet,group) assert(inspect==false and pet==false and group==activeTalents); return "Tree", "icon", talentPoints[i] end')
  self.d=self.h.table();self.r.runtime.drafts.playerbots=self.d
  self.r.SyncOwnTeamTalent(self.r,self.d);self.r.TeamSuggestion(self.r,self.d,'raid10')
 def plan(self):
  value=self.r.PrepareUITeam(self.r,self.d);self.assertNotIsInstance(value,tuple,value);return value
 def widgets(self):return list(self.r.Widgets.active.values())
 def show(self):self.r.Open(self.r,'playerbots');self.r.Navigate(self.r,'bots','team')
 def button(self,key):return next(w for w in self.widgets() if w.kind=='button' and w.GetText(w)==self.r.Text(self.r,key))
 def counts(self,plan):
  result={}
  for s in plan.slots.values():result[(s['class'],s.spec)]=result.get((s['class'],s.spec),0)+1
  return result
 def test_requested_raid10_is_exact_and_includes_detected_player(self):
  p=self.plan();self.assertEqual(p.size,10);self.assertEqual(p.missing,9);self.assertFalse(p.actualRolesVerified)
  self.assertEqual(self.counts(p),{('hunter','marksmanship'):1,('priest','shadow'):1,('druid','balance'):1,('paladin','protection'):1,('paladin','retribution'):1,('paladin','holy'):1,('shaman','restoration'):1,('warlock','demonology'):1,('dk','blood'):1,('dk','unholy'):1})
  self.assertEqual([s.role for s in p.slots.values()].count('tank'),2);self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_counts_and_specs_remain_exact_across_rebuilds(self):
  self.d.simpleRows[1].count=2;self.d.simpleRows[2].count=0;self.d.simpleRows[1].spec='survival'
  for _ in range(3):
   p=self.plan();c=self.counts(p);self.assertEqual(c[('hunter','survival')],2);self.assertNotIn(('priest','shadow'),c);self.assertNotIn(('hunter','marksmanship'),c)
 def test_invalid_total_count_spec_or_class_never_sends(self):
  for key,bad in [('count',''),('count',-1),('count',25),('count','1x'),('spec','unknown'),('class','monk')]:
   row=self.d.simpleRows[1];old=row[key];row[key]=bad
   self.assertIsNone(self.r.PrepareUITeam(self.r,self.d)[0]);row[key]=old
  self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_no_role_quota_overrides_an_exact_custom_composition(self):
  self.d.simpleRows=self.h.lua.table_from([dict(**{'class':'mage'},spec='fire',count=9)],recursive=True)
  p=self.plan();self.assertEqual(self.counts(p),{('dk','unholy'):1,('mage','fire'):9});self.assertTrue(all(s.role=='dps' for s in p.slots.values()))
 def test_existing_members_consume_matching_slots_and_are_never_recruited_again(self):
  self.members.append(dict(name='Hunter',guid='Player-2',**{'class':'hunter'}));install_group(self.h,self.members)
  p=self.plan();self.assertEqual(p.missing,8);slot=next(s for s in p.slots.values() if s.member and s.member.name=='Hunter');self.assertEqual(slot.spec,'marksmanship')
 def test_ambiguous_existing_paladin_needs_an_explicit_planned_spec(self):
  self.members.append(dict(name='Paladin',guid='Player-2',**{'class':'paladin'}));install_group(self.h,self.members)
  self.assertEqual(self.r.PrepareUITeam(self.r,self.d)[1],'simple_member_unknown')
  self.d.memberSpecs['Player-2']='holy';p=self.plan();slot=next(s for s in p.slots.values() if s.member and s.member.name=='Paladin');self.assertEqual(slot.spec,'holy');self.assertEqual(p.missing,8)
 def test_already_full_group_does_not_add_a_bot(self):
  specs=list(self.d.simpleRows.values())
  for i,s in enumerate(specs):self.members.append(dict(name='Bot'+chr(65+i),guid='Player-'+str(i+2),**{'class':s['class']}));self.d.memberSpecs['Player-'+str(i+2)]=s.spec
  install_group(self.h,self.members,True);p=self.plan();self.assertEqual(p.missing,0)
  self.pb.StartTeam(self.pb,p);self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_edit_invalidates_review_and_queued_dispatch(self):
  p=self.plan();self.d.simpleRows[1].spec='survival'
  self.assertEqual(self.pb.StartTeam(self.pb,p)[1],'team_plan_changed');self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_edit_during_build_stops_unsent_steps_without_retry(self):
  p=self.plan();job=self.pb.StartTeam(self.pb,p);self.assertEqual(self.r.Broker.active.command,'playerbots bot addclass hunter')
  self.d.simpleRows[1].spec='survival';self.pb.TouchTeamDraft(self.pb,self.d);self.assertEqual(job.state,'stopped')
  self.h.reply('Add class hunter');self.assertEqual(len(self.h.lua.globals().sent),1);self.assertIsNone(self.r.Broker.active)
 def test_ff_uses_the_exact_chosen_first_slot(self):
  self.d.teamFF=True;self.d.teamLevel=80;self.d.teamGear='pre-raid';self.d.simpleRows[1].spec='survival';p=self.plan()
  self.assertEqual(p.slots[2].spec,'survival');self.assertEqual(p.ff.level,80)
  job=self.pb.StartTeam(self.pb,p);self.assertEqual(job.slot.spec,'survival');self.assertEqual(job.slot['class'],'hunter')
 def test_fresh_group_readback_binds_the_exact_spec_intent_to_each_new_guid(self):
  self.d.simpleRows=self.h.lua.table_from([dict(**{'class':'paladin'},spec='holy',count=1),dict(**{'class':'paladin'},spec='protection',count=1),dict(**{'class':'paladin'},spec='retribution',count=1),dict(**{'class':'mage'},spec='fire',count=6)],recursive=True)
  job=self.pb.StartTeam(self.pb,self.plan())
  for i,spec in enumerate(['holy','protection','retribution'],2):
   self.assertEqual(job.slot.spec,spec);self.members.append(dict(name='Bot'+chr(63+i),guid='Player-'+str(i),**{'class':'paladin'}));install_group(self.h,self.members)
   self.h.reply('Add class paladin');self.h.reply('Bot roster: '+', '.join('+'+m['name']+' Paladin' for m in self.members[1:]))
   self.assertEqual(self.d.memberSpecs['Player-'+str(i)],spec);self.assertEqual(self.plan().missing,10-len(self.members))
  self.assertEqual(job.confirmed,3);self.pb.StopTeam(self.pb)
 def test_model_small_window_and_large_font_keep_inline_columns_separate(self):
  self.show();self.r.window.SetSize(self.r.window,700,460);self.r.E.db.general.fontSize=22;self.r.LayoutWindow(self.r,False);self.r.Render(self.r)
  rows={}
  for w in self.widgets():
   if w.inline:
    point=w.GetPoint(w);parent=w.GetParent(w);key=str(parent)+':'+str(point[4]);rows.setdefault(key,[]).append((point[3],w.GetWidth(w)))
  for row in rows.values():
   row.sort()
   for left,right in zip(row,row[1:]):self.assertLessEqual(left[0]+left[1],right[0])
  self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_primary_tree_all_classes_and_active_talent_group_are_local_reads(self):
  expected={'warrior':['arms','fury','protection'],'paladin':['holy','protection','retribution'],'hunter':['beast-mastery','marksmanship','survival'],'rogue':['assassination','combat','subtlety'],'priest':['discipline','holy','shadow'],'dk':['blood','frost','unholy'],'shaman':['elemental','enhancement','restoration'],'mage':['arcane','fire','frost'],'warlock':['affliction','demonology','destruction'],'druid':['balance',None,'restoration']}
  for cls,choices in expected.items():
   self.members[0]['class']=cls;install_group(self.h,self.members)
   for tree,spec in enumerate(choices,1):
    self.h.lua.globals().talentPoints=self.h.lua.table_from([71 if i==tree else 0 for i in [1,2,3]])
    self.assertEqual(self.pb.OwnTalentSpec(self.pb)[1],spec)
  self.h.lua.globals().activeTalents=2;self.assertIn(':2:',self.pb.OwnTalentSpec(self.pb)[2]);self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_unknown_tied_zero_invalid_or_missing_talents_do_not_invent_a_spec(self):
  for values in [[0,0,0],[35,35,0],[72,0,0],[40,40,0]]:
   self.h.lua.globals().talentPoints=self.h.lua.table_from(values);self.assertIsNone(self.pb.OwnTalentSpec(self.pb)[1])
  self.h.lua.execute('GetTalentTabInfo=nil');self.r.SyncOwnTeamTalent(self.r,self.d,True);self.assertEqual(self.r.PrepareUITeam(self.r,self.d)[1],'simple_own_unknown')
  self.d.ownSpec='unholy';self.d.ownSpecManual=True;self.assertEqual(self.plan().slots[1].spec,'unholy')
 def test_absent_active_group_api_preserves_legacy_talent_read(self):
  self.h.lua.execute('GetActiveTalentGroup=nil');self.assertEqual(self.pb.OwnTalentSpec(self.pb)[1],'unholy')
 def test_talent_change_updates_automatic_spec_but_preserves_manual_choice(self):
  self.h.lua.globals().talentPoints=self.h.lua.table_from([0,71,0]);self.r.SyncOwnTeamTalent(self.r,self.d);self.assertEqual(self.d.ownSpec,'frost')
  self.d.ownSpec='unholy';self.d.ownSpecManual=True;self.h.lua.globals().talentPoints=self.h.lua.table_from([71,0,0]);self.r.SyncOwnTeamTalent(self.r,self.d);self.assertEqual(self.d.ownSpec,'unholy')
  self.r.SyncOwnTeamTalent(self.r,self.d,True);self.assertEqual(self.d.ownSpec,'blood')
 def test_talent_change_between_review_and_send_is_rejected(self):
  p=self.plan();self.h.lua.globals().talentPoints=self.h.lua.table_from([0,71,0]);self.assertEqual(self.pb.StartTeam(self.pb,p)[1],'team_plan_changed')
 def test_ui_count_typing_updates_the_current_plan_without_focus_loss(self):
  self.show();inputs=[w for w in self.widgets() if w.kind=='input' and w.inline]
  self.assertTrue(inputs);first=inputs[0];first.edit.SetFocus(first.edit);first.edit.SetText(first.edit,'2');self.assertEqual(self.d.simpleRows[1].count,'2');self.assertTrue(first.edit.HasFocus(first.edit))
  self.assertIsNone(self.pb.teamPlan);self.assertTrue(self.r.window.simpleTeamStart.disabled)
  first.edit.SetText(first.edit,'1');self.assertIsNotNone(self.pb.teamPlan);self.assertTrue(first.edit.HasFocus(first.edit));self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_ui_spec_selection_persists_after_render_and_paging(self):
  self.show();hunter=next(w for w in self.widgets() if w.kind=='select' and w.value=='marksmanship');hunter.callback('survival');self.assertEqual(self.d.simpleRows[1].spec,'survival')
  self.r.Render(self.r);self.assertEqual(self.counts(self.pb.teamPlan)[('hunter','survival')],1);self.assertEqual(len(self.h.lua.globals().sent),0)
 def test_size_switch_restores_each_edited_draft(self):
  self.show();self.d.simpleRows[1].spec='survival'
  next(w for w in self.widgets() if w.kind=='button' and w.GetText(w)=='Party 5').callback()
  next(w for w in self.widgets() if w.kind=='button' and w.GetText(w)=='Raid 10').callback()
  self.assertEqual(self.d.simpleRows[1].spec,'survival')
 def test_world_inventory_navigation_never_whispers_to_player(self):
  self.r.Open(self.r,'playerbots');self.r.Navigate(self.r,'bots','world');self.assertFalse(any(w.kind=='button' and w.GetText(w)=='Who' for w in self.widgets()))
  self.button('simple_open_inventory').callback();self.assertEqual(self.r.uiPage,'catalog');self.assertEqual(len(self.h.lua.globals().chat),0);self.assertEqual(self.r.Broker.active.action,'admin.list')
 def test_self_who_is_rejected_both_by_name_and_guid(self):
  self.assertEqual(self.pb.Observe(self.pb,'Tester','who')[1],'simple_who_self');self.assertEqual(len(self.h.lua.globals().chat),0);self.assertIsNone(self.pb.query)
  self.h.lua.execute('''local name,guid,class=UnitName,UnitGUID,UnitClass
    function UnitName(u) if u=="target" then return "Alias" end;return name(u) end
    function UnitGUID(u) if u=="target" then return guid("player") end;return guid(u) end
    function UnitClass(u) return class(u=="target" and "player" or u) end''')
  self.assertEqual(self.pb.Observe(self.pb,'Alias','who')[1],'simple_who_self');self.assertEqual(len(self.h.lua.globals().chat),0)

class Lua51SimpleTeamTests(SimpleTeamContract,unittest.TestCase):backend='lua51'
class LuaJITSimpleTeamTests(SimpleTeamContract,unittest.TestCase):backend='luajit21'
if __name__=='__main__':unittest.main()
