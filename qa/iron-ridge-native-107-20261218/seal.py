"""Close the four native cases; admit only the six named PNGs and fixed receipts."""
import hashlib
import json
import math
from pathlib import Path
import re
import stat
import struct
import sys
import zlib

DIMS = {'compact':(320,568),'wide':(1056,594)}
BASE = '54ad1a72c18d08035503b83a520311cbbc8084ad'
BASE_TREE = 'dfc451c4deb82b1cd57e346ced9063ba157e9afc'
CANDIDATE = 'b32eb45cbf2edbac43628b288ad7f01fdbca1754'
ENGINE = '4.8.stable.official.6b1d9928d'
COMMON = set('camera fov projection robot robot_node feet visor day day_clock world_tick phase sim_tick sun_rot sun_rgb sun_energy ambient_rgb ambient_energy fog fog_density weather ground_coating size canvas_size scale world_viewport sha256'.split())
CORE = set('cache phase_ticks mask_before mask saved_mask cash_before cash chest prize prize_screen shown chest_visible prize_visible effect title icon badge'.split())
ROAD = set('start walk_ticks ahead east west outdoor walking'.split())
HISTORIC_CAMERA = [49.3578,10.236,-47.6192,0.9847,0.,-0.1745,-0.1252,0.6965,-0.7066,0.1215,0.7176,0.6858]

# Physical limits, selected for six lossless scene images and a small receipt.
# Block count and individual IDAT sizes do not limit otherwise valid PNGs.
LIMITS = {(320,568): 1_000_000, (1056,594): 3_000_000}
JSON_LIMIT = 4*8192+2048
MAX_TOTAL = 14_000_000 + JSON_LIMIT



def need(ok,code):
    if not ok: raise ValueError(code)


def directory(p):
    p = Path(p)
    need(p.is_absolute() and '..' not in p.parts,'DIRECTORY')
    for item in (p,*p.parents): need(stat.S_ISDIR(item.lstat().st_mode),'DIRECTORY')
    return p


def bounded(p,limit):
    directory(p.parent)
    s = p.lstat()
    need(stat.S_ISREG(s.st_mode) and s.st_nlink==1 and 0<s.st_size<=limit,'FILE')
    return p.read_bytes()


def attributes(obj):
    d={}
    for k,v in obj:
        need(k not in d,'DUPLICATE_KEY'); d[k]=v
    return d


def number(v,lo,hi):
    return type(v) in (float,int) and math.isfinite(v) and lo<=v<=hi


def vector(v,n,lo,hi):
    return type(v) is list and len(v)==n and all(number(x,lo,hi) for x in v)


def near(v,ref,tol=.001):
    return vector(v,len(ref),-5000,5000) and max(abs(x-y) for x,y in zip(v,ref))<=tol


def in_view(v,dims):
    return vector(v,2,0,max(dims)) and all(.25<=q<d-.25 for q,d in zip(v,dims))


def screen(pt,canvas,dims,scale):
    return (type(pt) is dict and pt.keys()=={'virtual','pixel'} and in_view(pt['virtual'],canvas)
            and in_view(pt['pixel'],dims) and all(abs(v*s-p)<=.12 for v,s,p in zip(pt['virtual'],scale,pt['pixel'])))


def equivalent(v,w):
    if type(v) is float:
        return number(w,v-.0003,v+.0003)
    if type(v) is list:
        return near(w,v,.001)
    if type(v) is dict:
        return type(w) is dict and w.keys()==v.keys() and all(equivalent(v[k],w[k]) for k in v)
    return type(v) is type(w) and v==w


def png_bytes(path,dims,sha):
    # Bounded by pixel geometry, not by an arbitrary count or IDAT block size.
    data=bounded(path,LIMITS[dims])
    need(data.startswith(b'\x89PNG\r\n\x1a\n') and hashlib.sha256(data).hexdigest()==sha,'PNG_HASH')
    cursor=8; stride=0; encoded=bytearray(); started=False; srgb=False
    while cursor+12<=len(data):
        length,kind=struct.unpack_from('>I4s',data,cursor)
        end=cursor+8+length
        need(end+4<=len(data),'PNG_BOUNDS')
        body=data[cursor+8:end]
        need(zlib.crc32(kind+body)==struct.unpack_from('>I',data,end)[0],'PNG_CRC')
        if cursor==8:
            need(kind==b'IHDR' and length==13,'PNG_HEADER')
            width,height,depth,mode,c,f,i=struct.unpack('>IIBBBBB',body)
            need((width,height)==dims and depth==8 and mode in (2,6) and c==f==i==0,'PNG_FORMAT')
            stride=1+width*(3 if mode==2 else 4)
        elif kind==b'sRGB':
            need(not srgb and not started and length==1 and body[0]<=3,'PNG_SRGB'); srgb=True
        elif kind==b'IDAT':
            started=True; encoded.extend(body)
        elif kind==b'IEND':
            need(length==0 and end+4==len(data) and bool(encoded),'PNG_END')
            inflater=zlib.decompressobj()
            expected=stride*dims[1]
            scan=inflater.decompress(encoded,expected+1)
            need(inflater.eof and not inflater.unused_data and not inflater.unconsumed_tail and len(scan)==expected,'PNG_DEFLATE')
            need(max(scan[::stride])<=4 and len(set(scan))>=24,'PNG_EMPTY')
            return data
        else:
            raise ValueError('PNG_CHUNK_NOT_ALLOWED')
        cursor=end+4
    raise ValueError('PNG_END')


def read_receipt(path,arm,layout):
    d=json.loads(bounded(path,8192),object_pairs_hook=attributes)
    need(type(d) is dict and d.keys()=={'arm','layout','mode','fixture','frames'},'RECEIPT')
    need((d['arm'],d['layout'],d['mode'],d['fixture'])==(arm,layout,'native-post-draw','iron-ridge-stock-06-core'),'FIXTURE')
    dims=DIMS[layout]; required={'06-core','north-road'} if layout=='wide' else {'06-core'}
    need(type(d['frames']) is dict and d['frames'].keys()==required,'CASES')
    for case,x in d['frames'].items():
        core=case=='06-core'; need(type(x) is dict and x.keys()==COMMON|(CORE if core else ROAD),'FRAME_KEYS')
        need(x['size']==list(dims) and all(type(i) is int for i in x['size']) and type(x['projection']) is int and x['projection']==0,'SIZE_CAMERA')
        need(type(x['sha256']) is str and re.fullmatch('[a-f0-9]{64}',x['sha256']),'DIGEST')
        need(vector(x['camera'],12,-500,500) and vector(x['robot'],2,-100,100) and vector(x['robot_node'],3,-100,100),'POSE')
        need(near(x['robot_node'],[x['robot'][0],.03,x['robot'][1]],.001),'ROBOT_NODE')
        canvas=x['canvas_size']; scale=x['scale']; world=x['world_viewport']
        need(vector(canvas,2,1,4096) and vector(scale,2,.15,8) and vector(world,2,1,4096)
             and all(type(n) is int for n in world),'CANVAS')
        need(all(abs(v*s-p)<.18 for v,s,p in zip(canvas,scale,dims)) and abs(scale[0]-scale[1])<.01,'SCALE')
        # Compute effective ratios independently of the serialized, rounded values.
        ratio=[p/v for p,v in zip(dims,canvas)]
        need(number(x['fov'],20,120) and all(screen(x[k],canvas,dims,ratio) for k in ('feet','visor')),'FRAMING')
        need(x['phase']=='day' and type(x['day']) is int and x['day']==6 and number(x['day_clock'],.01,3600) and number(x['world_tick'],.5,30),'DAY')
        need(type(x['sim_tick']) is int and x['sim_tick']==(161 if core else 186),'SIM_TICK')
        need(vector(x['sun_rot'],3,-360,360) and vector(x['sun_rgb'],3,0,1) and vector(x['ambient_rgb'],3,0,1),'LIGHT')
        need(number(x['sun_energy'],.05,10) and number(x['ambient_energy'],.05,10) and type(x['fog']) is bool and number(x['fog_density'],0,1),'AMBIENCE')
        need(type(x['weather']) is int and -1<=x['weather']<=12 and number(x['ground_coating'],0,1),'WEATHER')
        if core:
            ints={'cache':11,'phase_ticks':22,'mask_before':0,'mask':2048,'saved_mask':2048,'cash_before':0,'cash':0}
            need(all(type(x[k]) is int and x[k]==v for k,v in ints.items()),'CORE_STATE')
            need(near(x['robot'],[48,-55.15]) and near(x['chest'],[48,.107,-56],.005) and near(x['prize'],[48,1.7079,-56.0863],.005),'CORE_POSE')
            need(all(x[s] is True for s in ('shown','chest_visible','prize_visible','icon')) and screen(x['prize_screen'],canvas,dims,ratio),'CORE_VISIBLE')
            need((x['title'],x['effect'],x['badge'])==('Pinza de caudal','Extracción con pinza +15%','PLANO'),'CORE_COPY')
            if layout=='compact': need(near(x['camera'],HISTORIC_CAMERA,.004) and abs(x['fov']-57.0329)<.02,'HISTORICAL_FRAME')
        else:
            need(near(x['start'],[36.,-64.15]) and type(x['walk_ticks']) is int and x['walk_ticks']==24 and x['outdoor'] is True and x['walking'] is True,'ROAD_MOTION')
            need(35.9<=x['robot'][0]<=36.2 and -66.5<=x['robot'][1]<-65.2,'ROAD_POSE')
            need(all(screen(x[k],canvas,dims,ratio) for k in ('ahead','east','west')),'ROAD_FRAMING')
    return d


def run(raw,output):
    directory(raw); directory(output.parent)
    required={f'{a}-{l}' for a in ('A','B') for l in DIMS}
    need({p.name for p in raw.iterdir()}==required,'CASE_DIRS')
    all_receipts={}; pngs={}
    for group in sorted(required):
        arm,layout=group.split('-'); case_dir=directory(raw/group)
        cases={'06-core','north-road'} if layout=='wide' else {'06-core'}
        need({p.name for p in case_dir.iterdir()}=={'receipt.json'}|{name+'.png' for name in cases},'CASE_FILES')
        a=read_receipt(case_dir/'receipt.json',arm,layout)
        all_receipts[group]=a
        for name in sorted(cases):
            x=a['frames'][name]
            pngs[f'{group}-{name}.png']=png_bytes(case_dir/(name+'.png'),DIMS[layout],x['sha256'])
    for layout,dims in DIMS.items():
        a,b=(all_receipts[f'{arm}-{layout}']['frames'] for arm in ['A','B'])
        for name in a:
            need(a[name]['sha256']!=b[name]['sha256'],'IDENTICAL_PAIR')
            for k,v in a[name].items():
                if k=='sha256': continue
                need(equivalent(v,b[name][k]),'A_B_DRIFT')
    canonical=json.dumps({'base_commit':BASE,'base_tree':BASE_TREE,'candidate_tree':CANDIDATE,'engine':ENGINE,'visual_verdict':'pending-independent-review','cases':all_receipts},ensure_ascii=False,allow_nan=False,sort_keys=True).encode()+b'\n'
    need(len(pngs)==6 and len(canonical)<=JSON_LIMIT and sum(map(len,pngs.values()))+len(canonical)<=MAX_TOTAL,'AGGREGATE_SIZE')
    output.mkdir(mode=0o700,exist_ok=False)
    for fname,data in pngs.items():
        with (output/fname).open('xb') as f: f.write(data)
    with (output/'receipt.json').open('xb') as f: f.write(canonical)


REASONS = ['AGGREGATE_SIZE', 'AMBIENCE', 'ARGS', 'A_B_DRIFT', 'B', 'CANVAS', 'CASES', 'CASE_DIRS', 'CASE_FILES', 'CORE_COPY', 'CORE_POSE', 'CORE_STATE', 'CORE_VISIBLE', 'DAY', 'DIGEST', 'DIRECTORY', 'DUPLICATE_KEY', 'FILE', 'FIXTURE', 'FRAME_KEYS', 'FRAMING', 'HISTORICAL_FRAME', 'IDENTICAL_PAIR', 'LIGHT', 'PLANO', 'PNG_BOUNDS', 'PNG_CHUNK_NOT_ALLOWED', 'PNG_CRC', 'PNG_DEFLATE', 'PNG_EMPTY', 'PNG_END', 'PNG_FORMAT', 'PNG_HASH', 'PNG_HEADER', 'PNG_SRGB', 'POSE', 'RECEIPT', 'ROAD_FRAMING', 'ROAD_MOTION', 'ROAD_POSE', 'ROBOT_NODE', 'SCALE', 'SIM_TICK', 'SIZE_CAMERA', 'WEATHER']


if __name__=='__main__':
    try:
        need(len(sys.argv)==3,'ARGS'); run(Path(sys.argv[1]),Path(sys.argv[2]))
    except (OSError,ValueError,TypeError,KeyError,OverflowError,RecursionError,struct.error,zlib.error) as error:
        code=error.args[0] if type(error) is ValueError and error.args and error.args[0] in REASONS else 'INVALID_EVIDENCE'
        raise SystemExit('IRON_SEAL_REJECTED '+code) from None
    print('IRON_SEAL_OK')
