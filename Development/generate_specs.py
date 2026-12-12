"""Compile reviewed native specialization facts; server readback remains authoritative."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]


def generate():
    data=json.loads((ROOT/'Development/spec-input.json').read_text(encoding='utf-8'))
    roles={'Tank':'tank','Heal':'healer','Damage':'dps'};classes={}
    for row in data['specs']:
        token='dk' if row['class']=='death-knight' else row['class']
        classes.setdefault(token,{}).setdefault(roles[row['role']],[]).append(row['spec'])
    quote=lambda s:json.dumps(s,ensure_ascii=False)
    lines=['-- Generated from reviewed native specialization facts; do not edit.','local _,ns=...','ns.RT.PreparationSpecs={']
    for token,groups in classes.items():
        lines.append(' ['+quote(token)+']={'+','.join('['+quote(role)+']={'+','.join(quote(s) for s in values)+'}' for role,values in groups.items())+'},')
    lines.append('}')
    (ROOT/'Source/Mortoizes_RealmTools/Data/PreparationSpecs.lua').write_text('\n'.join(lines)+'\n',encoding='utf-8',newline='\n')


if __name__=='__main__':generate()
