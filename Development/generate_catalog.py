"""Compile reviewed planning metadata, never raw server databases or credentials."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def quote(value):
    # JSON string quoting is valid for this controlled, control-free UTF-8 data.
    if any(ord(c) < 32 for c in value):
        raise ValueError('control character in catalog')
    return json.dumps(value, ensure_ascii=False)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('planning_manifest', type=Path)
    args = parser.parse_args()
    raw = args.planning_manifest.read_bytes()
    data = json.loads(raw.decode('utf-8-sig'))
    rows = data['entries']
    if sum(r['core'] for r in rows) != 665 or len(rows) != 709:
        raise ValueError('unexpected source registration inventory; review before generation')
    lines = ['-- Generated factual command index; no unreviewed execution descriptors.',
             'local _,ns=...', 'ns.RT.Catalog={']
    for row in rows:
        lines.append('{command=' + quote(row['command']) + ',route=' + quote(row['planned_ui_route']) +
                     ',core=' + str(row['core']).lower() + '},')
    lines.append('}')
    out = ROOT / 'Source/Mortoizes_RealmTools/Data/Catalog.lua'
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text('\n'.join(lines) + '\n', encoding='utf-8',newline='\n')
    provenance = {'schema': 1, 'source_manifest_sha256': hashlib.sha256(raw).hexdigest(),
                  'core_commit': '6025dc86979916964ecfc71b388d29cfde2b83d8',
                  'source_repository': 'https://github.com/mortoize/azerothcore-wotlk',
                  'core_registrations': 665, 'module_registrations': 44,
                  'runtime_availability_inferred': False,
                  'catalog_sha256': hashlib.sha256(out.read_bytes()).hexdigest()}
    (ROOT / 'Development/catalog-provenance.json').write_text(json.dumps(provenance, indent=2) + '\n', encoding='utf-8',newline='\n')


if __name__ == '__main__':
    main()
