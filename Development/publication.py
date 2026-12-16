"""Portable checks and deterministic local installer. Never deploys or publishes."""
import argparse
import fnmatch
import hashlib
import io
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
BUILD=ROOT/'Development/Build'


def sha(data):return hashlib.sha256(data).hexdigest()


def read(name):return json.loads((ROOT/name).read_text(encoding='utf-8-sig'))


def validate():
    release=read('release-manifest.json')
    release_channel(release)
    source=ROOT/'Source/Mortoizes_RealmTools'
    toc=(source/'Mortoizes_RealmTools.toc').read_text(encoding='utf-8')
    metadata=dict(re.findall(r'^## ([^:]+):\s*(.*?)$',toc,re.M))
    if metadata['Interface']!='30300' or metadata['Version']!=release['version']:raise ValueError('TOC/version mismatch')
    bootstrap=(source/'Core/Bootstrap.lua').read_text(encoding='utf-8')
    if 'RT.E, RT.addon, RT.version = E, addon, "'+release['version']+'"' not in bootstrap:raise ValueError('runtime version mismatch')
    contract=read('Development/integration-architecture.json')['products']['Mortoizes_RealmTools']['roots']['Mortoizes_RealmTools']
    if contract['dependencies']!=['ElvUI'] or metadata['Dependencies']!='ElvUI':raise ValueError('dependency drift')
    if re.findall(r'[^,\s]+',metadata.get('OptionalDeps',''))!=contract['optional_dependencies']:raise ValueError('optional dependency drift')
    if contract['character_saved_variables']!=[metadata['SavedVariablesPerCharacter']]:raise ValueError('storage drift')
    if re.findall(r'[^,\s]+',metadata.get('SavedVariables',''))!=contract['account_saved_variables']:raise ValueError('account storage drift')
    expected_mapping={'Mortoizes_RealmTools/Mortoizes_RealmTools.toc':'Source/Mortoizes_RealmTools/Mortoizes_RealmTools.toc','Mortoizes_RealmTools/LICENSE':'LICENSE'}
    payload={'Mortoizes_RealmTools/Mortoizes_RealmTools.toc':(source/'Mortoizes_RealmTools.toc').read_bytes()}
    for line in toc.splitlines():
        if not line or line.startswith('#'):continue
        relative=line.replace('\\','/');path=source/relative
        expected_mapping['Mortoizes_RealmTools/'+relative]='Source/Mortoizes_RealmTools/'+relative
        if not path.resolve().is_relative_to(source.resolve()) or not path.is_file():raise ValueError('invalid TOC path')
        raw=path.read_bytes()
        if re.search('[\u2190-\u21ff\u27f0-\u27ff\u2900-\u297f]',raw.decode('utf-8')):raise ValueError('runtime Unicode arrow')
        payload['Mortoizes_RealmTools/'+relative]=raw
    payload['Mortoizes_RealmTools/LICENSE']=(ROOT/'LICENSE').read_bytes()
    for relative in release.get('assets',[]):
        path=source/relative
        if not relative.endswith('.tga') or not path.resolve().is_relative_to(source.resolve()) or not path.is_file():raise ValueError('invalid asset path')
        raw=path.read_bytes()
        if len(raw)>262144:raise ValueError('asset size limit')
        name='Mortoizes_RealmTools/'+relative
        expected_mapping[name]='Source/Mortoizes_RealmTools/'+relative;payload[name]=raw
    if release['files']!=expected_mapping:raise ValueError('explicit runtime mapping drift')
    policy=read('publication-manifest.json')
    for path in ROOT.rglob('*'):
        if not path.is_file():continue
        relative=path.relative_to(ROOT).as_posix()
        if any(fnmatch.fnmatch(relative,p) for p in policy['excluded']) or '.git' in path.relative_to(ROOT).parts:continue
        if not any(fnmatch.fnmatch(relative,p) for p in policy['allowed']):raise ValueError('unreviewed public input: '+relative)
    from lua_compat import validate_lua
    validate_lua(payload)
    return release,payload


def run_tests(source,report,peer=None):
    command=[sys.executable,'-X','utf8',str(ROOT/'Development/regression.py'),'--source',str(source),'--report-dir',str(report)]
    if peer:command+=['--peer-zip',str(peer)]
    result=subprocess.run(command,cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
    report.mkdir(parents=True,exist_ok=True)
    (report/'console.txt').write_text(result.stdout+result.stderr,encoding='utf-8',newline='\n')
    if result.returncode:raise RuntimeError('regression failed; see '+str(report/'console.txt'))
    data=json.loads((report/'results.json').read_text(encoding='utf-8'))
    if not data['passed'] or data['tests']==0 or data['skipped'] or not data['report_validated']:raise ValueError('incomplete test evidence')
    return data


def commit():
    result=subprocess.run(['git','-C',str(ROOT),'rev-parse','HEAD'],capture_output=True,text=True)
    if result.returncode:return None
    revision=result.stdout.strip()
    for source in read('release-manifest.json')['files'].values():
        blob=subprocess.run(['git','-C',str(ROOT),'show',revision+':'+source],capture_output=True)
        if blob.returncode or blob.stdout!=(ROOT/source).read_bytes():return None
    return revision


def ci(output,peer):
    from generate_manual import generate
    from generate_specs import generate as generate_specs
    specs=ROOT/'Source/Mortoizes_RealmTools/Data/PreparationSpecs.lua';before_specs=specs.read_bytes();generate_specs()
    if specs.read_bytes()!=before_specs:raise ValueError('generated specialization drift; review and commit generated files')
    from generate_native import generate as generate_native
    from generate_professions import generate as generate_professions
    from generate_trainers import generate as generate_trainers
    from generate_dungeonmaster import generate as generate_dungeonmaster
    for path,generator in [('Data/NativeForms.lua',generate_native),('Data/ProfessionRanks.lua',generate_professions),('Data/TrainerRecipes.lua',generate_trainers),('Data/DungeonMasterProfile.lua',generate_dungeonmaster)]:
        generated=ROOT/'Source/Mortoizes_RealmTools'/path;previous=generated.read_bytes();generator()
        if generated.read_bytes()!=previous:raise ValueError('generated native facts drift; review and commit '+path)
    manuals=[ROOT/'Source/Mortoizes_RealmTools/Help/Manual.lua']+list((ROOT/'docs').glob('*/Manual.md'))
    before={str(p):p.read_bytes() for p in manuals}
    generate()
    if any(p.read_bytes()!=before[str(p)] for p in manuals):raise ValueError('generated manual drift; review and commit generated files')
    catalog_files=[ROOT/'Source/Mortoizes_RealmTools/Data/Catalog.lua',ROOT/'Development/catalog-provenance.json']
    before_catalog=[p.read_bytes() for p in catalog_files]
    subprocess.run([sys.executable,str(ROOT/'Development/generate_catalog.py'),str(ROOT/'Development/catalog-input.json')],check=True,cwd=ROOT)
    if [p.read_bytes() for p in catalog_files]!=before_catalog:raise ValueError('generated catalog drift; review and commit generated files')
    release,payload=validate()
    subprocess.run([sys.executable,'-X','utf8','-B',str(ROOT/'Development/elvui7_gate.py')],cwd=ROOT,check=True)
    source_evidence=run_tests(ROOT/'Source/Mortoizes_RealmTools',BUILD/'source',peer)
    manifest={'schema':1,'product':release['product'],'version':release['version'],'interface':30300,'lua':'5.1',
              'source_commit':commit(),'native_acceptance':release['native_acceptance'],
              'files':{name:sha(raw) for name,raw in sorted(payload.items())},
              'architecture_sha256':sha((ROOT/'Development/integration-architecture.json').read_bytes()),
              'peer_contract':source_evidence['peer_contract']}
    manifest_raw=(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n').encode('utf-8')
    payload['Mortoizes_RealmTools/build-manifest.json']=manifest_raw
    stream=io.BytesIO()
    with zipfile.ZipFile(stream,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as archive:
        for name,raw in sorted(payload.items()):
            info=zipfile.ZipInfo(name,(1980,1,1,0,0,0));info.create_system=3;info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=0o100644<<16
            archive.writestr(info,raw,compresslevel=9)
    raw=stream.getvalue();digest=sha(raw)
    extracted=BUILD/'zip-runtime'/digest[:16]
    with zipfile.ZipFile(io.BytesIO(raw)) as archive:
        if archive.testzip() or set(archive.namelist())!=set(payload):raise ValueError('installer mapping/CRC mismatch')
        for name in archive.namelist():
            content=archive.read(name)
            if content!=payload[name]:raise ValueError('installer/source mismatch')
            target=extracted/name
            if not target.resolve().is_relative_to(extracted.resolve()):raise ValueError('unsafe archive path')
            target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(content)
    zip_evidence=run_tests(extracted/'Mortoizes_RealmTools',BUILD/'zip',peer)
    if source_evidence['cases']!=zip_evidence['cases']:raise ValueError('source/installer case mismatch')
    output.mkdir(parents=True,exist_ok=True)
    installer=output/('RealmTools-'+release['version']+'.zip')
    if installer.exists() and installer.read_bytes()!=raw:raise ValueError('refusing to overwrite an immutable installer; choose a fresh local candidate directory')
    installer.write_bytes(raw)
    (output/'build-manifest.json').write_bytes(manifest_raw)
    (output/'SHA256SUMS.txt').write_text(digest+'  '+installer.name+'\n'+sha(manifest_raw)+'  build-manifest.json\n',encoding='utf-8',newline='\n')
    evidence={'passed':True,'version':release['version'],'installer':str(installer),'installer_sha256':digest,
              'payload_files':len(payload),'source_tests':source_evidence['tests'],'installer_tests':zip_evidence['tests'],
              'native_game_acceptance':False,'peer_contract':source_evidence['peer_contract'],
              'architecture_sha256':manifest['architecture_sha256']}
    (BUILD/'ci-results.json').write_text(json.dumps(evidence,indent=2)+'\n',encoding='utf-8',newline='\n')
    print(json.dumps(evidence,indent=2))


def release_channel(release):
    version=release['version']
    candidate=bool(re.fullmatch(r'\d+\.\d+\.\d+-(?:alpha|beta|RC)[1-9]\d*',version))
    stable=bool(re.fullmatch(r'\d+\.\d+\.\d+',version))
    if not (candidate or stable) or release['prerelease']!=candidate:raise ValueError('release channel mismatch')
    if stable and release['native_acceptance']!='accepted':raise ValueError('stable release needs native acceptance')
    return 'prerelease' if candidate else 'stable'


def release_gate(tag):
    release,payload=validate();evidence=read('Development/Build/ci-results.json')
    if tag!='v'+release['version'] or not evidence['passed']:raise ValueError('release tag/evidence mismatch')
    channel=release_channel(release)
    path=Path(evidence['installer'])
    if sha(path.read_bytes())!=evidence['installer_sha256']:raise ValueError('candidate changed after verification')
    with zipfile.ZipFile(path) as archive:
        manifest=json.loads(archive.read('Mortoizes_RealmTools/build-manifest.json'))
        revision=manifest.get('source_commit')
        if not revision or not re.fullmatch(r'[0-9a-f]{40}',revision):raise ValueError('release needs a committed source revision')
        check=subprocess.run(['git','-C',str(ROOT),'merge-base','--is-ancestor',revision,'origin/main'],capture_output=True)
        if check.returncode:raise ValueError('release revision is not integrated into own origin/main')
        for name,raw in payload.items():
            if archive.read(name)!=raw:raise ValueError('source changed after verification')
    if evidence['architecture_sha256']!=sha((ROOT/'Development/integration-architecture.json').read_bytes()):raise ValueError('architecture changed after verification')
    print('Verified '+channel+' gate passed; native acceptance: '+release['native_acceptance'])


def main():
    parser=argparse.ArgumentParser();parser.add_argument('command',choices=['ci','release-gate']);parser.add_argument('--output',type=Path,default=BUILD/'artifacts');parser.add_argument('--peer-zip',type=Path);parser.add_argument('--tag')
    args=parser.parse_args()
    if args.command=='ci':ci(args.output,args.peer_zip)
    else:release_gate(args.tag)


if __name__=='__main__':main()
