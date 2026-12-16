"""Optional: regenerate the bundled variable Chinese UI subset from Noto Sans SC.
Usage: python tools/scripts/glyphs.py path/to/NotoSansSC[wght].ttf
Use the same OFL license; see game/licenses/TrailSC-OFL.txt.
"""
from pathlib import Path
import sys,hashlib
from fontTools import subset
from fontTools.ttLib import TTFont
project=Path(__file__).resolve().parents[2]/'game'
file=Path(sys.argv[1]);data=file.read_bytes()
assert hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()=='fb0637bafbcd804fe32152370a1225990745b4bc'
font=TTFont(file)
texts=''.join(p.read_text() for p in (project/'game').iterdir() if p.suffix in ['.gd','.json'])
required=set(range(32,127))|set(map(ord,texts))|set(map(ord,'×→←•世界很大一路顺风'))
missing={chr(k) for k in required if k>126 and k not in font.getBestCmap()};print('Fallback:',missing)
opts=subset.Options();opts.name_IDs=['*'];opts.name_languages=['*'];opts.layout_features=['kern','liga','locl','mark']
sub=subset.Subsetter(options=opts);sub.populate(unicodes=required);sub.subset(font)
for record in font['name'].names:
    names={1:'Trail SC',2:'Regular',3:'Trail SC UI 0.3',4:'Trail SC Regular',6:'TrailSC-Regular',16:'Trail SC',17:'Regular',25:'TrailSC'}
    if record.nameID in names:record.string=names[record.nameID].encode(record.getEncoding())
font.save(project/'ui'/'TrailSC.ttf');print(len(required),'glyph candidates')
