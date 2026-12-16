"""Build one or all playable stages. Zero-based route IDs; no external images required."""
import sys,os,json,subprocess,concurrent.futures
from pathlib import Path
from geometry import art
from tour import GROUPS

def one(n):
    env=dict(os.environ,FALLTRACE_ROUTE=str(n),OPENBLAS_NUM_THREADS='1')
    for script in ['course','biome']:
        subprocess.run([sys.executable,str(Path(__file__).with_name(script+'.py'))],env=env,check=True)
    print('Finished course %02d'%(n+1),flush=True)

def index():
    import zstandard as zstd,struct,numpy as np,hashlib
    tours=[];all_paths=set()
    for k,(name,code,sections,hint,profiles) in enumerate(GROUPS):
        out={'name':name,'code':code,'sectors':sections.split(),'hint':hint,'trails':[]}
        for n,stage in enumerate(profiles):
            idx=k*8+n;suffix='_%02d'%(idx+1) if idx else '';path=art/('ridge'+suffix+'.ride')
            row={'name':stage.name,'drop':0,'plan':[],'difficulty':1}
            if path.is_file():
                data=path.read_bytes()
                if data[:4]==b'FTZ3':data=zstd.ZstdDecompressor().decompress(data[8:])
                h=json.loads(data[8:8+struct.unpack('<I',data[4:8])[0]])['data']
                q=np.frombuffer(data[-5089*18*4:],dtype='<f4').reshape(-1,18)[96:4897]
                sha=hashlib.sha256(q[:,[0,1,2,3]].tobytes()).hexdigest();assert sha not in all_paths;all_paths.add(sha)
                assert len(h['gates'])==31 and len(h['ramps'])==11 and h.get('route',0)==idx
                row.update(drop=h['drop'],plan=[int(round(v)) for v in q[::32,0]],difficulty=max(1,min(5,round((h['drop']-300)/93.+(stage.amplitude-21)*.065+int(k==1)*.7+int(k==2)*.4+.45))))
            out['trails'].append(row)
        tours.append(out)
    (art.parent/'game'/'trails.json').write_text(json.dumps(tours,ensure_ascii=False,indent=1)+'\n');print('Unique layouts',len(all_paths))
if __name__=='__main__':
    todo=list(map(int,sys.argv[1:])) if sys.argv[1:] else list(range(32))
    with concurrent.futures.ThreadPoolExecutor(max_workers=4)as pool:list(pool.map(one,todo))
    index()
