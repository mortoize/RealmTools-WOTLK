"""Original-client group unit model shared by group workflow tests."""
CLASSES={'warrior':'WARRIOR','paladin':'PALADIN','hunter':'HUNTER','rogue':'ROGUE',
         'priest':'PRIEST','dk':'DEATHKNIGHT','shaman':'SHAMAN','mage':'MAGE','warlock':'WARLOCK','druid':'DRUID'}


def install_group(h,members,raid=None):
    g=h.lua.globals();raid=(len(members)>5) if raid is None else raid
    units={'player':dict(members[0],**{'class':CLASSES[members[0]['class']]})}
    for i,row in enumerate(members if raid else members[1:],1):
        units[('raid' if raid else 'party')+str(i)]=dict(row,**{'class':CLASSES[row['class']]})
    g.teamUnits=h.lua.table_from(units,recursive=True);g.teamRaid=len(members) if raid else 0;g.teamParty=0 if raid else len(members)-1
    h.lua.execute('''
        function UnitGUID(unit) return teamUnits[unit] and teamUnits[unit].guid end
        function UnitName(unit) return teamUnits[unit] and teamUnits[unit].name end
        function UnitClass(unit) if teamUnits[unit] then return teamUnits[unit].class,teamUnits[unit].class end end
        function GetNumRaidMembers() return teamRaid end
        function GetNumPartyMembers() return teamParty end
    ''')
