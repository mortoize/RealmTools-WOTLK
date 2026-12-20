-- Exact native Playerbots preset/AI names; never FastForward spec identifiers.
local _,ns=...
local RT=ns.RT
RT.BotSpecs={
 warrior={{"arms pve","Arms","dps","arms",1},{"fury pve","Fury","dps","fury",2},{"prot pve","Protection","tank","prot",3}},
 paladin={{"holy pve","Holy","healer","holy",1},{"prot pve","Protection","tank","prot",2},{"ret pve","Retribution","dps","ret",3}},
 hunter={{"bm pve","Beast Mastery","dps","bm",1},{"mm pve","Marksmanship","dps","mm",2},{"surv pve","Survival","dps","surv",3}},
 rogue={{"as pve","Assassination","dps","assassin",1},{"combat pve","Combat","dps","combat",2}},
 priest={{"disc pve","Discipline","healer","disc",1},{"holy pve","Holy","healer","holy heal",2},{"shadow pve","Shadow","dps","shadow",3}},
 dk={{"blood pve","Blood","tank","blood",1},{"frost pve","Frost","dps","frost",2},{"unholy pve","Unholy","dps","unholy",3},{"double aura blood pve","Blood (double aura)","tank","blood",1}},
 shaman={{"ele pve","Elemental","dps","ele",1},{"enh pve","Enhancement","dps","enh",2},{"resto pve","Restoration","healer","resto",3}},
 mage={{"arcane pve","Arcane","dps","arcane",1},{"fire pve","Fire","dps","fire",2},{"frost pve","Frost","dps","frost",3},{"frostfire pve","Frostfire","dps","frostfire",2}},
 warlock={{"affli pve","Affliction","dps","affli",1},{"demo pve","Demonology","dps","demo",2},{"destro pve","Destruction","dps","destro",3}},
 druid={{"balance pve","Balance","dps","balance",1},{"bear pve","Feral (Bear)","tank","bear",2},{"resto pve","Restoration","healer","resto",3},{"cat pve","Feral (Cat)","dps","cat",2}}
}
