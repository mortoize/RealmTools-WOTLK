"""Client-only JSON samples. No native encoder, server build or wire-capture claim."""
import copy
import hashlib
import json
from pathlib import Path

ROOT=Path(__file__).parent


def reply_samples(*args,blueprint=''):
    specs=json.loads((ROOT/'spec-input.json').read_text(encoding='utf-8'))['specs']
    if args==('--matrix',):
        return [reply_samples(row['class']+'.'+row['spec'],str(level),'queued')[0] for row in specs for level in [60,70,80]]
    profile,level,state=args[:3];level=int(level)
    row=next(row for row in specs if row['class']+'.'+row['spec']==profile)
    request=args[3] if len(args)>3 else 'rt-sample';guid=int(args[4]) if len(args)>4 else 42
    result=dict(ok=state!='failed',requestId=request,jobId=0 if state=='preview' else 7,status=state,characterGuid=guid,
                level=level,gear='pre-raid',raid={60:'molten-core',70:'karazhan',80:'icc'}[level],role={'Damage':'dd','Tank':'tank','Heal':'heal'}[row['role']],spec=profile,
                planHash='18446744073709551615',error='',errorCode='',items=[dict(slot=0,item=12345,source=1)],
                talents=[dict(talent=1449+point//5,rank=point%5+1) for point in range(level-9)],enhancements=[],statReady=True,stats={},notes='',itemJournal=[])
    if blueprint:
        plans=json.loads((ROOT/'Fixtures/ff-client-plans.json').read_text(encoding='utf-8'))['plans'];digest=hashlib.sha256(blueprint.encode()).hexdigest()
        result.update(copy.deepcopy(next({k:v for k,v in plan.items() if k!='blueprint_sha256'} for plan in plans if plan['blueprint_sha256']==digest)))
    return [result]
