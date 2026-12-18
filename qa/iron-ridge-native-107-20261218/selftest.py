"""Purely synthetic transport fixtures; no game run and no evidence kept."""
import hashlib
import importlib.util
import json
from pathlib import Path
import random
import struct
import tempfile
import zlib

spec=importlib.util.spec_from_file_location('seal',Path(__file__).with_name('seal.py'))
seal=importlib.util.module_from_spec(spec); spec.loader.exec_module(seal)


def chunk(kind,data):
    return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data))


def sample(dims,seed,*,meta=False,junk=b'',oversize_decode=False):
    w,h=dims
    rng=random.Random(seed)
    png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))
    png+=chunk(b'sRGB',b'\x00')
    if meta: png+=chunk(b'tEXt',b'fake\x00not allowed')
    raw=b''.join(b'\x00'+rng.randbytes(w*3) for _ in range(h))
    encoded=zlib.compress(raw+(b'0' if oversize_decode else b''))
    # Deliberately use many blocks: valid split layout is not a security limit.
    png+=b''.join(chunk(b'IDAT',encoded[i:i+113]) for i in range(0,len(encoded),113))
    return png+chunk(b'IEND',b'')+junk


def receipt(arm,layout,pngs):
    wide=layout=='wide'; dims=list(seal.DIMS[layout]); frames={}
    canvas=[390.,692.25] if not wide else [1500.8,844.]
    ratios=[x/y for x,y in zip(dims,canvas)]
    def screen(x,y): return {'virtual':[x,y],'pixel':[x*ratios[0],y*ratios[1]]}
    for case,data in pngs.items():
        core=case=='06-core'; robot=[48.,-55.15] if core else [36.07,-65.85]
        f={'camera':seal.HISTORIC_CAMERA,'fov':57.0329,'projection':0,'robot':robot,'robot_node':[robot[0],.03,robot[1]],
           'feet':screen(150,300),'visor':screen(150,240),'day':6,'day_clock':10.1,'world_tick':4.0,'phase':'day','sim_tick':161 if core else 186,
           'sun_rot':[-42.,-35.,-8.],'sun_rgb':[.9,.8,.7],'sun_energy':.97,'ambient_rgb':[.6,.7,.8],
           'ambient_energy':.5,'fog':False,'fog_density':.01,'weather':-1,'ground_coating':1.,'size':dims,'canvas_size':canvas,'scale':ratios,'world_viewport':dims,'sha256':hashlib.sha256(data).hexdigest()}
        if core: f.update(cache=11,phase_ticks=22,mask_before=0,mask=2048,saved_mask=2048,cash_before=0,cash=0,
            chest=[48.,.107,-56.],prize=[48.,1.7079,-56.0863],prize_screen=screen(150,200),shown=True,chest_visible=True,prize_visible=True,
            effect='Extracción con pinza +15%',title='Pinza de caudal',icon=True,badge='PLANO')
        else: f.update(start=[36.,-64.15],walk_ticks=24,ahead=screen(150,220),east=screen(180,300),west=screen(120,300),outdoor=True,walking=True)
        frames[case]=f
    return {'arm':arm,'layout':layout,'mode':'native-post-draw','fixture':'iron-ridge-stock-06-core','frames':frames}


def reject(fn):
    try: fn()
    except (ValueError,OSError) as exc: return str(exc)
    raise AssertionError('Malformed synthetic test was accepted')


with tempfile.TemporaryDirectory(prefix='iron-offline-fixture-') as name:
    work=Path(name); raw=work/'raw'; raw.mkdir(); seed=0
    for arm in ('A','B'):
        for layout,dims in seal.DIMS.items():
            c=raw/f'{arm}-{layout}'; c.mkdir(); pngs={}
            for k in ('06-core','north-road') if layout=='wide' else ('06-core',):
                seed+=1; data=sample(dims,seed); pngs[k]=data; (c/(k+'.png')).write_bytes(data)
            (c/'receipt.json').write_text(json.dumps(receipt(arm,layout,pngs)))
    seal.run(raw,work/'sealed'); assert len(list((work/'sealed').iterdir()))==7
    print('Accepted four synthetic cases and >=16000 valid IDAT chunks on a wide test image')
    c=raw/'B-wide'; p=c/'receipt.json'; original=p.read_bytes(); report=json.loads(original)
    report['frames']['06-core']['robot'][0]='48.0';p.write_text(json.dumps(report))
    assert reject(lambda:seal.run(raw,work/'bad-number'))=='POSE';p.write_bytes(original)
    report=json.loads(original);report['frames']['06-core']['sun_rot'][0]+=.06;p.write_text(json.dumps(report))
    assert reject(lambda:seal.run(raw,work/'shifted-a-b'))=='A_B_DRIFT';p.write_bytes(original)
    report=json.loads(original);report['frames']['06-core']['feet']['pixel']=report['frames']['06-core']['feet']['virtual'];p.write_text(json.dumps(report))
    assert reject(lambda:seal.run(raw,work/'physical-as-virtual'))=='FRAMING';p.write_bytes(original)
    report=json.loads(original); old=report['frames']['06-core']['visor']['virtual'][0]; report['frames']['06-core']['visor']['virtual'][0]=old+10
    report['frames']['06-core']['visor']['pixel'][0]=report['frames']['06-core']['visor']['virtual'][0]*report['frames']['06-core']['scale'][0];p.write_text(json.dumps(report))
    assert reject(lambda:seal.run(raw,work/'shifted-projection'))=='A_B_DRIFT';p.write_bytes(original)
    report=json.loads(original);report['frames']['06-core']['scale'][0]+=0.025;p.write_text(json.dumps(report))
    assert reject(lambda:seal.run(raw,work/'wrong-scale'))=='SCALE';p.write_bytes(original)
    (c/'private.txt').write_text('must not leave the staging directory')
    assert reject(lambda:seal.run(raw,work/'extra-file'))=='CASE_FILES';(c/'private.txt').unlink()
    p.write_bytes(original.replace(b'"arm": "B"',b'"arm": "B", "arm": "B"'))
    assert reject(lambda:seal.run(raw,work/'duplicate-key'))=='DUPLICATE_KEY';p.write_bytes(original)
    file=work/'bad.png'; dims=(320,568)
    for data,code in ((sample(dims,9,meta=True),'PNG_CHUNK_NOT_ALLOWED'),(sample(dims,9,junk=b'forbidden'),'PNG_END'),(sample(dims,9,oversize_decode=True),'PNG_DEFLATE')):
        file.write_bytes(data);sha=hashlib.sha256(data).hexdigest()
        assert reject(lambda:seal.png_bytes(file,dims,sha))==code
    file.unlink(); file.symlink_to(c/'06-core.png')
    assert reject(lambda:seal.png_bytes(file,dims,'0'*64))=='FILE'
    print('Rejected extra file, text metadata, symlink, trailing byte, excess scanline, duplicate key, numeric text, lighting drift, virtual-as-physical, projection drift, and bad scale')
