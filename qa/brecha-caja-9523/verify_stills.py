"""Offline gate: four pass folders, ten genuine-size PNG and four receipts."""
import hashlib
import json
import math
from pathlib import Path
import re
import sys
from png_guard import png_bytes, need, exact_keys, pairs_once, plain_file

HERE=Path(__file__).resolve().parent
MANIFEST=json.loads((HERE/'pending-manifest.json').read_text())
SIZES={'H':(1056,594),'V':(390,844)}
ANCHORS={'A':(-14.45,9.),'B':(-18.3,10.75)}
CASES={f'{a}-{o}' for a in ANCHORS for o in SIZES}
LIMIT=5_242_880
BACKEND={'display':'X11','renderer':'gl_compatibility','driver':'opengl3','audio_driver':'Dummy'}
HEX=re.compile(r'[0-9a-f]{64}')

def number(v):
    return type(v) in (float,int) and math.isfinite(v)

def marks_for(case):
    marks={f'brecha-{case}-intacta.png':460,f'brecha-{case}-abierta.png':466}
    if case.startswith('B-'):
        marks[f'caja-{case}-665.png']=665
    return marks


def verify(root):
    need(root.is_dir() and not root.is_symlink() and {p.name for p in root.iterdir()}==CASES,
         "Expected only four capture folders")
    total=0
    for case in sorted(CASES):
        folder=root/case
        need(folder.is_dir() and not folder.is_symlink(),"Missing or linked variant folder")
        arm,orient=case.split('-')
        dims=SIZES[orient]
        receipt=f'recibo-{case}.json'
        marks=marks_for(case)
        need({p.name for p in folder.iterdir()}=={receipt,*marks},"Unexpected output file")
        total+=sum(plain_file(p).stat().st_size for p in folder.iterdir())
        need(total<=LIMIT,"Proof exceeds the 5 MiB cap")
        src=plain_file(folder/receipt)
        need(src.stat().st_size<=4096,"Oversized receipt")
        row=json.loads(src.read_text(encoding="utf-8"),object_pairs_hook=pairs_once)
        exact_keys(row,'schema base tree arm orientation physical cinema_sha256 backend engine seed bay_id anchor frames checks',case)
        need(row['schema']=='scrapyard-breach-ab/3' and row['base']==MANIFEST['base'] and row['tree']==MANIFEST['base_tree'] and
             (row['arm'],row['orientation'])==(arm,orient) and row['physical']==list(dims) and
             row['cinema_sha256']==MANIFEST['cinema_sha256'][arm] and row['engine']=='4.8.stable.official.6b1d9928d' and
             type(row['seed']) is int and row['seed']==114203 and type(row['bay_id']) is int and row['bay_id']==1,
             "Unexpected identity, candidate, geometry slot or seed")
        need(isinstance(row['anchor'],list) and len(row['anchor'])==2 and all(number(v) for v in row['anchor']) and
             all(abs(a-b)<.0002 for a,b in zip(row['anchor'],ANCHORS[arm])),
             "Wrong physical anchor")
        need(row['backend']==BACKEND,"Expected effective X11/gl_compatibility/opengl3/Dummy backend")
        exact_keys(row['checks'],'vault_framed ruin_state_unchanged skip_returned combat_resumed','control checks')
        need(all(v is True for v in row['checks'].values()),"Missing post-capture checks")
        need(isinstance(row['frames'],list) and len(row['frames'])==len(marks),"Wrong number of allowed breach and vault frames")
        seen=set()
        hashes=[]
        for frame in row['frames']:
            exact_keys(frame,'file centi story intact debris lens subject uv attacker_uv composite bytes sha256','frame')
            name=frame['file']
            need(isinstance(name,str) and name in marks and name not in seen,"Missing/duplicate frame")
            seen.add(name)
            n=marks[name]
            need(type(frame['centi']) is int and frame['centi']==n and number(frame['story']) and
                 abs(frame['story']-n/75)<.0003 and frame['lens']=='first_watch' and
                 frame['intact'] is (n==460) and frame['debris'] is (n==466) and
                 frame['subject']==('vault_dial' if n==665 else 'west_bay'),"Wrong time, lens, subject or breach state")
            for key in ('uv','attacker_uv'):
                uv=frame[key]
                need(isinstance(uv,list) and len(uv)==2 and all(number(x) and 0<=x<=1 for x in uv),"Active subject or raider outside frame")
            composite=frame['composite']
            need(isinstance(composite,list) and len(composite)==2 and all(type(v) is int for v in composite)
                 and 18<=composite[0]<=20 and 2<=composite[1]<=4,"Root screenshot does not match cinema")
            p=plain_file(folder/name)
            need(type(frame['bytes']) is int and frame['bytes']==p.stat().st_size<=900_000,"Unexpected PNG byte size")
            raw=png_bytes(p,dims)
            digest=hashlib.sha256(raw).hexdigest()
            need(isinstance(frame['sha256'],str) and HEX.fullmatch(frame['sha256']) is not None and frame['sha256']==digest,
                 "PNG differs from receipt")
            hashes.append(digest)
        need(len(set(hashes))==len(marks),"Same image reused across distinct beats")
    return total

if __name__=='__main__':
    if len(sys.argv)!=2:
        raise SystemExit("usage: verify_stills.py /path/to/four-passes")
    try:
        total=verify(Path(sys.argv[1]))
    except (ValueError,OSError) as exc:
        raise SystemExit(f'STILLS FAIL: {exc}')
    print(f'STILLS PROVENANCE PASS: ten PNG, four receipts, {total} B; visual review still required')
