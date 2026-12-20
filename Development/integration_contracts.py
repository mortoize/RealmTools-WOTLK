"""Use actual reviewed peer installer code; keep client primitives explicitly modelled."""
import hashlib
import json
import os
import re
import urllib.request
import zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


def prepare_inspect_peer(lock,folder):
    peer=lock['tested_optional_peers']['InspectData'];package=folder/'InspectData.zip'
    if not package.exists():
        request=urllib.request.Request(peer['url'],headers={'User-Agent':'RealmTools-compatibility-CI'})
        with urllib.request.urlopen(request,timeout=60) as response:data=response.read(12_000_001)
        if len(data)>12_000_000:raise ValueError('inspect peer installer limit exceeded')
        package.write_bytes(data)
    digest=hashlib.sha256(package.read_bytes()).hexdigest()
    if digest!=peer['sha256']:raise ValueError('inspect peer installer hash mismatch')
    with zipfile.ZipFile(package) as archive:
        if archive.testzip():raise ValueError('inspect peer CRC failure')
        raw=archive.read(peer['installer_path'])
    if hashlib.sha256(raw).hexdigest()!=peer['source_sha256']:raise ValueError('inspect owner source drift')
    path=folder/'native-inspectdata.lua';path.write_bytes(raw);os.environ['REALMTOOLS_INSPECTDATA_CORE']=str(path)
    return {'peer_installer_sha256':digest,'source_sha256':peer['source_sha256'],'methods':peer['tested_methods'],'runtime_optional':True,'native_client_primitives':'modelled'}


def prepare_invite_peer(lock,folder):
    peer=lock['tested_optional_peers']['RaidCooldowns']
    package=folder/'RaidCooldowns.zip'
    if not package.exists():
        request=urllib.request.Request(peer['url'],headers={'User-Agent':'RealmTools-compatibility-CI'})
        # The reviewed MRC installer includes encounter data and is about46MB.
        # Bound the download above its real size; the pinned hash stays authoritative.
        with urllib.request.urlopen(request,timeout=60) as response:data=response.read(64_000_001)
        if len(data)>64_000_000:raise ValueError('invite peer installer limit exceeded')
        package.write_bytes(data)
    digest=hashlib.sha256(package.read_bytes()).hexdigest()
    if digest!=peer['sha256']:raise ValueError('invite peer installer hash mismatch')
    with zipfile.ZipFile(package) as archive:
        if archive.testzip():raise ValueError('invite peer CRC failure')
        raw=archive.read(peer['installer_path'])
    if hashlib.sha256(raw).hexdigest()!=peer['source_sha256']:raise ValueError('invite owner source drift')
    path=folder/'native-invitations.lua';path.write_bytes(raw)
    os.environ['REALMTOOLS_MRC_INVITATIONS']=str(path)
    return {'peer_installer_sha256':digest,'source_sha256':peer['source_sha256'],'methods':peer['tested_methods'],'runtime_optional':True,'native_client_primitives':'modelled'}


def prepare_dock_peer(lock,folder):
    peer=lock['tested_optional_peers']['CarboniteDock'];package=folder/'CarboniteDock.zip'
    if not package.exists():
        request=urllib.request.Request(peer['url'],headers={'User-Agent':'RealmTools-compatibility-CI'})
        with urllib.request.urlopen(request,timeout=60) as response:data=response.read(16_000_001)
        if len(data)>16_000_000:raise ValueError('dock peer installer limit exceeded')
        package.write_bytes(data)
    digest=hashlib.sha256(package.read_bytes()).hexdigest()
    if digest!=peer['sha256']:raise ValueError('dock peer installer hash mismatch')
    with zipfile.ZipFile(package) as archive:
        if archive.testzip():raise ValueError('dock peer CRC failure')
        raw=archive.read(peer['installer_path'])
    if hashlib.sha256(raw).hexdigest()!=peer['source_sha256']:raise ValueError('dock owner source drift')
    path=folder/'native-dock.lua';path.write_bytes(raw);os.environ['REALMTOOLS_CARBONITE_DOCK']=str(path)
    return {'peer_installer_sha256':digest,'source_sha256':peer['source_sha256'],'methods':peer['tested_methods'],'runtime_optional':True,'native_client_primitives':'modelled'}


def prepare_peer(peer_zip=None):
    lock=json.loads((ROOT/'Development/integration-lock.json').read_text(encoding='utf-8'))
    peer=lock['required_peers']['ElvUI']
    folder=ROOT/'Development/Build/peers';folder.mkdir(parents=True,exist_ok=True)
    client=lock['original_client_sources']['SecureTemplates.lua']
    secure=folder/'SecureTemplates.lua'
    if not secure.exists():
        with urllib.request.urlopen(client['url'],timeout=30) as response:raw=response.read(500_001)
        if len(raw)>500_000:raise ValueError('client source size limit')
        secure.write_bytes(raw)
    if hashlib.sha256(secure.read_bytes()).hexdigest()!=client['sha256']:raise ValueError('client secure source drift')
    os.environ['REALMTOOLS_SECURE_TEMPLATES']=str(secure)
    popup_client=lock['original_client_sources']['UnitPopup.lua'];popup=folder/'UnitPopup.lua'
    if not popup.exists():
        with urllib.request.urlopen(popup_client['url'],timeout=30) as response:raw=response.read(500_001)
        if len(raw)>500_000:raise ValueError('client popup source size limit')
        popup.write_bytes(raw)
    if hashlib.sha256(popup.read_bytes()).hexdigest()!=popup_client['sha256']:raise ValueError('client popup source drift')
    os.environ['REALMTOOLS_UNIT_POPUP']=str(popup)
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
        broker_paths=[]
        for name,expected in peer['broker_sources'].items():
            body=archive.read(name)
            if hashlib.sha256(body).hexdigest()!=expected:raise ValueError('broker source drift')
            target=folder/Path(name).name;target.write_bytes(body);broker_paths.append(str(target))
        os.environ['REALMTOOLS_LDB_SOURCES']=json.dumps(broker_paths)
        option_paths={}
        for name,expected in peer['options_sources'].items():
            body=archive.read(name)
            if hashlib.sha256(body).hexdigest()!=expected:raise ValueError('native options source drift')
            target=folder/Path(name).name;target.write_bytes(body);option_paths[Path(name).stem]=str(target)
        os.environ['REALMTOOLS_OPTIONS_SOURCES']=json.dumps(option_paths)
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
    return {'original_client_sources':lock['original_client_sources'],'peer_installer_sha256':digest,'skin_source_sha256':hashlib.sha256(raw).hexdigest(),'engine_source_sha256':hashlib.sha256(engine).hexdigest(),'registration':'actual_E_RegisterModule','optional_invite_peer':prepare_invite_peer(lock,folder),'optional_inspect_peer':prepare_inspect_peer(lock,folder),'optional_dock_peer':prepare_dock_peer(lock,folder),'broker_source_hashes':peer['broker_sources'],'options_source_hashes':peer['options_sources'],
            'methods':peer['tested_methods'],'native_client_primitives':'modelled','native_game_acceptance':False}
