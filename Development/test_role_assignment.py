"""Coupled role assignment via actual UI/native UnitPopup and InspectData owner."""
import os
import unittest
from pathlib import Path
from group_fixture import install_group
from test_bot_spec_gear import SpecGearContract,F

class RoleContract:
 @classmethod
 def setUpClass(cls):
  from integration_contracts import prepare_peer
  if not os.environ.get('REALMTOOLS_UNIT_POPUP'):prepare_peer()
 setUp=SpecGearContract.setUp
 tick=SpecGearContract.tick
 reply=SpecGearContract.reply
 chat=SpecGearContract.chat
 answer=SpecGearContract.answer
 drive=SpecGearContract.drive
 def premade(self):
  self.h.lua.execute('function GetTalentTabInfo(i) return "Tree", "icon", i==2 and 71 or 0 end')
  self.r.Navigate(self.r,'bots','team');return self.r.runtime.drafts.playerbots
 def select(self,spec='holy'):
  self.premade();pick=next(w for w in self.r.Widgets.active.values() if w.kind=='select' and any(o[1]==spec for o in w.options.values()) and w.value=='protection')
  pick.callback(spec);self.assertIsNotNone(self.pb.specFlow);return self.pb.specFlow
 def test_existing_bot_spec_selection_automatically_rebuilds_talent_ai_and_gear(self):
  flow=self.select();self.drive(flow);self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb));self.assertTrue(flow.gearAcknowledged)
  self.assertEqual(self.chat().count('talents spec holy pve'),1);self.assertEqual(self.chat().count('autogear reset'),1)
  d=self.r.runtime.drafts.playerbots;row=next(row for row in d.premadeSlots.values() if row.guid=='Player-2');self.assertEqual(row.roleStatus,'observed');self.assertEqual(row.spec,'holy')
 def test_no_spec_change_is_claimed_when_gear_is_denied(self):
  flow=self.select();self.drive(flow,lambda r:r.gearSent)
  self.reply('autogear command is not allowed, please check the configuration.')
  self.assertEqual(flow.error,'spec_gear_denied');self.assertNotEqual(flow.state,'observed');self.assertEqual(self.chat().count('autogear reset'),1)
  self.tick(40);self.assertEqual(self.chat().count('autogear reset'),1)
 def test_missing_gear_ack_does_not_retry_or_claim_ready(self):
  flow=self.select();self.drive(flow,lambda r:r.gearSent);self.tick(13)
  self.assertEqual(flow.error,'spec_uncertain');self.assertFalse(flow.gearAcknowledged);self.assertEqual(self.chat().count('autogear reset'),1)
 def test_wrong_sender_cannot_acknowledge_gear(self):
  flow=self.select();self.drive(flow,lambda r:r.gearSent);self.reply(F['gear_start'],'Human');self.assertFalse(flow.gearAcknowledged)
  self.reply(F['gear_start']);self.drive(flow);self.assertEqual(flow.state,'observed')
 def test_server_altbot_rejection_is_visible(self):
  flow=self.select();self.drive(flow,lambda r:r.gearSent);self.reply('You cannot use autogear on alt bots.');self.assertEqual(flow.error,'spec_gear_denied')
 def test_raw_main_role_strategy_cannot_bypass_talent_and_gear(self):
  for role in ['ret','holy','holy heal','prot','heal','tank','dps','blood','shadow']:
   args=self.h.table(engine='co',change='add',strategy=role);self.assertEqual(self.pb.ControlCommand(self.pb,'strategy',args)[1],'role_use_spec')
  self.assertEqual(self.pb.ControlCommand(self.pb,'strategy',self.h.table(engine='co',change='add',strategy='icc')),'co +icc')
 def test_old_spec_workspace_selector_also_runs_the_full_flow(self):
  self.r.window.specChoice.callback('holy pve');flow=self.pb.specFlow;self.assertIsNotNone(flow);self.drive(flow);self.assertEqual(flow.state,'observed');self.assertTrue(flow.gearAcknowledged)
 def test_stale_guid_combat_humans_missing_owner_and_busy_block_before_mutation(self):
  for change in ['combat','owner','human']:
   self.setUp();self.premade();ticket=self.pb.RoleSnapshot(self.pb,'Botname')
   if change=='combat':self.h.lua.globals().combat=True
   elif change=='owner':self.r.E.InspectData=None
   else:ticket=self.pb.RoleSnapshot(self.pb,'Human');self.assertIsNone(ticket);continue
   self.assertIsNone(self.r.AssignBotRole(self.r,ticket,'holy pve')[0]);self.assertEqual(self.chat(),[])
 def test_manual_role_change_stops_on_navigation_and_does_not_replay(self):
  flow=self.select();self.drive(flow,lambda r:r.talentSent);self.r.Navigate(self.r,'bots','roster');count=len(self.chat());self.tick(40);self.assertEqual(len(self.chat()),count);self.assertNotEqual(flow.state,'observed')
 def test_full_existing_premade_still_configures_roles_and_waits_for_gear(self):
  members=[dict(name='Tester',guid='Player-1',**{'class':'paladin'}),dict(name='Botname',guid='Player-2',**{'class':'paladin'}),dict(name='Human',guid='Player-3',**{'class':'mage'}),dict(name='Rogue',guid='Player-4',**{'class':'rogue'}),dict(name='Druid',guid='Player-5',**{'class':'druid'})]
  install_group(self.h,members,False);d=self.premade();d.size=5
  d.premadeSlots=self.h.lua.table_from([dict(guid='Player-2',name='Botname',**{'class':'paladin'},spec='holy'),dict(guid='Player-3',name='Human',**{'class':'mage'},spec='fire'),dict(guid='Player-4',name='Rogue',**{'class':'rogue'},spec='combat'),dict(guid='Player-5',name='Druid',**{'class':'druid'},spec='balance')],recursive=True)
  self.r.RebuildPremade(self.r,d);p=self.r.PrepareUITeam(self.r,d);self.assertNotIsInstance(p,tuple,p);self.assertTrue(p.enforceRoles);self.assertEqual(p.missing,0)
  job=self.pb.StartTeam(self.pb,p);self.assertEqual(job.state,'reading_roles');self.h.reply('Bot roster: +Botname Paladin');self.assertEqual(job.state,'role_configuring');flow=self.pb.specFlow;self.drive(flow)
  self.assertEqual(flow.state,'observed',self.pb.SpecSummary(self.pb));self.assertEqual(job.state,'roles_complete');self.assertTrue(p.slots[2].roleReady)
  self.assertEqual(self.chat().count('autogear reset'),1);self.assertFalse(any(row[2].find('addclass')>=0 for row in self.h.lua.globals().sent.values()))
 def test_new_recruit_is_not_complete_until_talent_ai_and_gear_are_ready(self):
  members=[dict(name='Tester',guid='Player-1',**{'class':'paladin'}),dict(name='Human',guid='Player-3',**{'class':'mage'}),dict(name='Rogue',guid='Player-4',**{'class':'rogue'}),dict(name='Druid',guid='Player-5',**{'class':'druid'})]
  install_group(self.h,members,False);d=self.premade();d.size=5
  d.premadeSlots=self.h.lua.table_from([dict(guid='Player-3',name='Human',**{'class':'mage'},spec='fire'),dict(guid='Player-4',name='Rogue',**{'class':'rogue'},spec='combat'),dict(guid='Player-5',name='Druid',**{'class':'druid'},spec='balance'),dict(**{'class':'paladin'},spec='holy')],recursive=True)
  self.r.RebuildPremade(self.r,d);p=self.r.PrepareUITeam(self.r,d);job=self.pb.StartTeam(self.pb,p);self.assertEqual(self.r.Broker.active.action,'bots.list');self.h.reply('Bot roster: ');self.assertEqual(self.r.Broker.active.command,'playerbots bot addclass paladin')
  members.append(dict(name='Botname',guid='Player-2',**{'class':'paladin'}));install_group(self.h,members,False)
  self.h.reply('Add class paladin');self.h.reply('Bot roster: +Botname Paladin')
  self.assertEqual(job.state,'role_configuring');flow=self.pb.specFlow;self.assertIsNotNone(flow);self.drive(flow,lambda r:r.gearSent)
  self.assertNotEqual(job.state,'roles_complete');self.drive(flow);self.assertEqual(job.state,'roles_complete');self.assertEqual(self.chat().count('autogear reset'),1)
 def test_builder_requires_inspect_owner_before_any_recruitment(self):
  d=self.premade();p=self.r.PrepareUITeam(self.r,d);self.r.E.InspectData=None
  self.assertEqual(self.pb.StartTeam(self.pb,p)[1],'inspect_missing');self.assertIsNone(self.r.Broker.active);self.assertEqual(self.chat(),[])
 def test_native_batched_system_error_matches_only_the_active_bot(self):
  flow=self.select();self.drive(flow,lambda r:r.gearSent)
  driver=self.pb.botDriver;event=driver.GetScript(driver,'OnEvent')
  event(driver,'CHAT_MSG_SYSTEM','OtherBot|cfff00000: You cannot use autogear on alt bots.');self.assertEqual(flow.state,'running')
  event(driver,'CHAT_MSG_SYSTEM','Another, Botname|cfff00000: You cannot use autogear on alt bots.')
  self.assertEqual(flow.error,'spec_gear_denied');self.assertEqual(self.chat().count('autogear reset'),1)
 def test_unrelated_or_malformed_system_text_does_not_finish_the_role(self):
  flow=self.select();self.drive(flow,lambda r:r.gearSent)
  for text in ['Botname: Ordinary server message','Botnamex: You cannot use autogear on alt bots.','Botname, : You cannot use autogear on alt bots.']:
   self.pb.ReceiveSpecSystem(self.pb,text);self.assertEqual(flow.state,'running')
  self.reply(F['gear_start']);self.drive(flow);self.assertEqual(flow.state,'observed')
 def popup(self):
  self.h.lua.execute('\n   format=string.format;strmatch=string.match;strsub=string.sub;strlen=string.len\n   YES="Yes";NO="No";OPT_OUT_LOOT_TITLE="Opt out: %s"\n   UIDROPDOWNMENU_MENU_LEVEL=1;OPEN_DROPDOWNMENUS={};ITEM_QUALITY_COLORS={[2]={hex="ffffff"}}\n   function GetLootMethod() return "group" end\n   function GetLootThreshold() return 2 end\n   function HasLFGRestrictions() return false end\n   function GetOptOutOfLoot() return false end\n   function GetSummonFriendCooldown() return 0,0 end\n   function PlaySound() end\n   function UIDropDownMenu_CreateInfo() return {} end\n   nativeButtons={}\n   function UIDropDownMenu_AddButton(info,level) local row={};for k,v in pairs(info) do row[k]=v end;nativeButtons[#nativeButtons+1]=row end\n  ')
  self.h.lua.execute(Path(os.environ['REALMTOOLS_UNIT_POPUP']).read_text(encoding='utf-8-sig'))
  self.h.lua.execute('\n   function UnitPopup_HideButtons()\n    UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL]={}\n    for i in ipairs(UnitPopupMenus[UIDROPDOWNMENU_INIT_MENU.which]) do UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL][i]=1 end\n   end\n   popupFrame=CreateFrame("Frame");UIDROPDOWNMENU_INIT_MENU=popupFrame\n  ')
  self.r.InstallBotRoleMenu(self.r);self.h.lua.globals().UnitPopup_ShowMenu(self.h.lua.globals().popupFrame,'RAID','raid2')
  return list(self.h.lua.globals().nativeButtons.values())
 def test_actual_native_raid_menu_adds_only_class_specific_coupled_choices(self):
  rows=self.popup();self.assertEqual([r.text for r in rows if r.func and r.text and '+ gear' in r.text],['Holy · Healer + gear','Protection · Tank + gear','Retribution · DPS + gear'])
  button=next(r for r in rows if r.text and r.text.startswith('Holy ·'));button.func();flow=self.pb.specFlow;self.assertIsNotNone(flow);self.assertEqual(self.r.uiPage,'team');self.drive(flow)
  self.assertEqual(flow.state,'observed');self.assertEqual(self.chat().count('autogear reset'),1)
 def test_native_menu_does_not_add_roles_for_self_humans_or_outside_group(self):
  self.popup();g=self.h.lua.globals()
  for unit in ['player','raid3','target']:
   g.nativeButtons=self.h.lua.table();g.UnitPopup_ShowMenu(g.popupFrame,'RAID',unit)
   self.assertFalse(any(r.text and '+ gear' in r.text for r in g.nativeButtons.values()))
 def test_native_menu_stale_lease_cannot_target_a_replacement(self):
  rows=self.popup();button=next(r for r in rows if r.text and r.text.startswith('Holy ·'));self.h.lua.globals().clock+=21;button.func();self.assertIsNone(self.pb.specFlow);self.assertEqual(self.chat(),[])
 def test_native_menu_combat_disables_entries_and_forged_click_is_still_blocked(self):
  self.h.lua.globals().combat=True;rows=self.popup();entries=[r for r in rows if r.text and '+ gear' in r.text]
  self.assertTrue(all(r.disabled for r in entries));entries[0].func();self.assertIsNone(self.pb.specFlow);self.assertEqual(self.chat(),[])
 def test_native_menu_tables_and_native_callbacks_remain_owned_by_blizzard(self):
  rows=self.popup();self.assertTrue(any(r.value=='CANCEL' for r in rows));self.assertFalse(any(str(v).startswith('RealmTools') for v in self.h.lua.globals().UnitPopupMenus.RAID.values()))
  count=len(rows);self.r.InstallBotRoleMenu(self.r);self.h.lua.globals().nativeButtons=self.h.lua.table();self.h.lua.globals().UnitPopup_ShowMenu(self.h.lua.globals().popupFrame,'RAID','raid2');self.assertEqual(len(self.h.lua.globals().nativeButtons),count)

class Lua51RoleTests(RoleContract,unittest.TestCase):backend='lua51'
class LuaJITRoleTests(RoleContract,unittest.TestCase):backend='luajit21'
if __name__=='__main__':unittest.main()
