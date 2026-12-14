"""Compile reviewed command grammars into a small index and lazy native form groups."""
import json
from collections import defaultdict
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
KINDS={'variant','literal','integer','id','uint64','float','bool','player','name','account','quoted','token','enum','secret','tail','link','teleport','array','vector','duration','prefixed','range','pattern'}


def lua(value):
    if value is None:return 'nil'
    if value is True:return 'true'
    if value is False:return 'false'
    if isinstance(value,(int,float)):return str(value)
    if isinstance(value,str):return json.dumps(value,ensure_ascii=False)
    if isinstance(value,list):return '{'+','.join(lua(v) for v in value)+'}'
    return '{'+','.join('['+lua(k)+']='+lua(v) for k,v in value.items())+'}'


def field(spec):
    if spec['kind'] not in KINDS:raise ValueError('unreviewed field kind '+spec['kind'])
    result={k:v for k,v in spec.items() if k not in ['cpp']}
    if 'choices' in result:result['choices']=[field(c) for c in result['choices']]
    if 'element' in result:result['element']=field(result['element'])
    return result


def generate():
    data=json.loads((ROOT/'Development/native-input.json').read_text(encoding='utf-8'))
    catalog=json.loads((ROOT/'Development/catalog-input.json').read_text(encoding='utf-8'))
    if set(x['command'] for x in data['entries'])!=set(x['command'] for x in catalog['entries']):raise ValueError('native/index route coverage drift')
    groups=defaultdict(list);index=[];ids=set()
    for row in data['entries']:
        if row['id'] in ids:raise ValueError('duplicate command id')
        ids.add(row['id'])
        forms=[];form_ids=set()
        for form in row.get('forms',[{'id':'default','prefix':'','fields':row['fields']}]):
            if form['id'] in form_ids:raise ValueError('duplicate native subform '+row['command'])
            form_ids.add(form['id']);copy=dict(form);copy['fields']=[field(f) for f in form['fields']];forms.append(copy)
        runtime={k:row[k] for k in ['id','command','group','permission','selection','sensitive','readonly','scope','confirmation','delegate','unavailable','output','syntax'] if k in row}
        runtime['forms']=forms;groups[row['group']].append(runtime)
        index.append({k:runtime[k] for k in ['id','command','group','permission','syntax','delegate','unavailable'] if k in runtime})
    lines=['-- Generated from reviewed source protocol facts. Never edit generated output.','local _,ns=...','local RT=ns.RT','RT.NativeIndex='+lua(index),'RT.NativeFactories={']
    for group,entries in groups.items():lines.append(' ['+lua(group)+']=function() return '+lua(entries)+' end,')
    lines.append('}')
    output='\n'.join(lines)+'\n'
    for char in '→←↔⇒⇐':output=output.replace(char,'->' if char not in '←⇐' else '<-')
    (ROOT/'Source/Mortoizes_RealmTools/Data/NativeForms.lua').write_text(output,encoding='utf-8',newline='\n')


if __name__=='__main__':generate()
