from pathlib import Path
import re
base=Path(__file__).resolve().parents[2]/'game'
for f in base.glob('art/*.import'):
    t=f.read_text();new=t.replace('mipmaps/generate=false','mipmaps/generate=true').replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
    if 'needles' in f.name:new=new.replace('mipmaps/preserve_alpha_test_coverage=false','mipmaps/preserve_alpha_test_coverage=true').replace('mipmaps/alpha_test_threshold=0.5','mipmaps/alpha_test_threshold=0.42').replace('process/fix_alpha_border=true','process/fix_alpha_border=false')
    if t!=new:f.write_text(new)
for f in base.glob('audio/*.ogg.import'):
    t=f.read_text();new=t.replace('loop=false','loop=true') if f.name.startswith('lp_')else t
    if t!=new:f.write_text(new)
