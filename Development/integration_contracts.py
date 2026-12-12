"""Use actual reviewed peer installer code; keep client primitives explicitly modelled."""
import hashlib
import json
import os
import re
import urllib.request
import zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


def prepare_peer(peer_zip=None):
    lock=json.loads((ROOT/'Development/integration-lock.json').read_text(encoding='utf-8'))
    peer=lock['required_peers']['ElvUI']
    folder=ROOT/'Development/Build/peers';folder.mkdir(parents=True,exist_ok=True)
    package=Path(peer_zip) if peer_zip else folder/'ElvUI.zip'
    if not package.exists():
        request=urllib.request.Request(peer['url'],headers={'User-Agent':'RealmTools-compatibility-CI'})
        with urllib.request.urlopen(request,timeout=60) as response:
            data=response.read(12_000_001)
        if len(data)>12_000_000:raise ValueError('peer installer limit exceeded')
        package.write_bytes(data)
    digest=hashlib.sha256(package.read_bytes()).hexdigest()
    if digest!=peer['sha256']:raise ValueError('peer installer hash mismatch')
    with zipfile.ZipFile(package) as archive:
        if archive.testzip():raise ValueError('peer installer CRC failure')
        raw=archive.read(peer['installer_path'])
        engine=archive.read(peer['engine_path'])
    source=raw.decode('utf-8-sig');methods=[]
    for name in peer['tested_methods']:
        match=re.search(r'function S:'+re.escape(name)+r'\([^\n]*\).*?\nend',source,re.S)
        if not match:raise ValueError('native skin method missing: '+name)
        methods.append(match.group())
    path=folder/'native-skins.lua'
    registration=re.search(r'function E:RegisterModule\([^\n]*\).*?\nend',engine.decode('utf-8-sig'),re.S)
    if not registration:raise ValueError('native registration method missing')
    path.write_text('local S=nativeSkins\nlocal E=ElvUI[1]\n'+'\n'.join(methods)+'\n'+registration.group()+'\n',encoding='utf-8',newline='\n')
    os.environ['REALMTOOLS_ELVUI_SKINS']=str(path)
    return {'peer_installer_sha256':digest,'skin_source_sha256':hashlib.sha256(raw).hexdigest(),'engine_source_sha256':hashlib.sha256(engine).hexdigest(),'registration':'actual_E_RegisterModule',
            'methods':peer['tested_methods'],'native_client_primitives':'modelled','native_game_acceptance':False}
