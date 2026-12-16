"""Optional. Check or fetch the 33 original CC0 photos. Never used by the game."""
from pathlib import Path
import json
import sys
import hashlib
import urllib.request

base=Path(__file__).resolve().parent / 'assets'
records=json.loads((base/'polyhaven.json').read_text())
fetch = sys.argv[1:]==['--fetch']
missing = 0
for item in records:
    path = base / item['file']
    if path.parent!=base or not item['url'].startswith('https://dl.polyhaven.org/file/ph-assets/'):
        raise ValueError('Unexpected manifest record')
    if path.is_file() and hashlib.sha256(path.read_bytes()).hexdigest()==item['sha256']:
        print('present',path.name)
        continue
    if not fetch:
        missing+=1
        continue
    request=urllib.request.Request(item['url'],headers={'User-Agent':'FallTraceGame/0.3 (optional offline texture rebuild)'})
    with urllib.request.urlopen(request,timeout=90) as remote:
        content=remote.read(item['bytes']+1)
    if hashlib.sha256(content).hexdigest()!=item['sha256']:
        raise ValueError('Unexpected source content for '+path.name)
    path.write_bytes(content)
    print('verified',path.name)
if missing:
    print(missing,'originals not in tools/assets. All processed game assets are included. To rebuild the texture atlas, run this script with --fetch.')
