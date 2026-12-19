"""Seal our 4.8 RGB8/RGBA8 frame envelope, not arbitrary PNG formats."""
import hashlib
import json
import math
from pathlib import Path
import shutil
import stat
import struct
import sys
import zlib

BASE = "78368d6a4d4f804b3e33fa2aeb51399337830a6d"
TREE = "36cc496255f348ce19833010a2a2ce2d7d86b7c2"
PATCH = "d4765c0efa6ef2bd1a7661396f95140414dafafcf3294cf15bedfb2a794375c5"
BLOBS = {"A": "0f6f071d6326b2dad69bc23824040f61a2083ab6", "B": "6d0d897c97eedbe5800042f4dfa34ee3b5061b15"}
SIZE = {"H": (768,432), "V": (390,844)}
SAMPLES = ((1620,"01-dormido"),(1992,"02-sol"),(2070,"03-despierto"))
BFLAGS = ((False,False,False),(False,False,True),(True,True,True))
FLAGS = ("eye_pair_visible","beacon_visible","charge_visible")
POINTS = "helmet_and_eye_uv"
PITCH = "head_pitch_delta_rad"
WARM = "warm_light_energy"
META_KEYS = set(("file","tick","t_seconds","width","height","camera",*FLAGS,PITCH,WARM,"sun_energy",POINTS,"fixture_seed","field_seed","canvas_wh","source_wh","viewport_matches"))
SEED = 621362024
PNG_LIMIT = 1258291
TOTAL_LIMIT = 12582912
# Pixel data is lossless and comes from a new Godot Image, not imported images.
# Accept codec color/physical metadata; reject arbitrary original text/payloads.
SAFE_ANCILLARY = {b"sRGB":1,b"gAMA":4,b"cHRM":32,b"pHYs":9,b"sBIT":4}

class Bad(Exception):
    pass

def need(ok,code):
    if not ok:
        raise Bad(code)

def read_file(path,cap):
    mode=path.lstat()
    need(stat.S_ISREG(mode.st_mode),"FILES")
    need(0<mode.st_size<=cap,"BUDGET")
    data=path.read_bytes()
    need(len(data)==mode.st_size,"FILES")
    return data

def decode_png(data,size):
    need(data[:8]==b"\x89PNG\r\n\x1a\n","PNG_HEADER")
    pos=8
    ihdr=None
    idat=[]
    closed_idat=False
    ended=False
    ancillary=set()
    # No tiny arbitrary IDAT chunk or chunk count limit: enforce total bytes.
    while pos<len(data):
        need(pos+12<=len(data),"PNG_LAYOUT")
        n,kind=struct.unpack_from(">I4s",data,pos)
        stop=pos+8+n
        need(stop+4<=len(data),"PNG_LAYOUT")
        block=data[pos+8:stop]
        need(zlib.crc32(kind+block)==struct.unpack_from(">I",data,stop)[0],"PNG_CRC")
        pos=stop+4
        if ihdr is None:
            need(kind==b"IHDR" and n==13,"PNG_HEADER")
            ihdr=struct.unpack(">IIBBBBB",block)
            width,height,depth,color,comp,filt,interlace=ihdr
            need((width,height)==size,"PNG_SIZE")
            need(depth==8 and color in (2,6) and comp==filt==interlace==0,"PNG_FORMAT")
        elif kind==b"IDAT":
            need(not closed_idat,"PNG_LAYOUT")
            idat.append(block)
        elif kind==b"IEND":
            need(n==0 and idat and pos==len(data),"PNG_LAYOUT")
            ended=True
        else:
            need(kind in SAFE_ANCILLARY and kind not in ancillary,"PNG_METADATA")
            limit=3 if kind==b"sBIT" and color==2 else SAFE_ANCILLARY[kind]
            need(n==limit,"PNG_METADATA")
            ancillary.add(kind)
            closed_idat=bool(idat)
    need(ended,"PNG_LAYOUT")
    bpp=3 if color==2 else 4
    row_size=width*bpp
    expected=(row_size+1)*height
    decoder=zlib.decompressobj()
    decoded=decoder.decompress(b"".join(idat),expected+1)
    need(len(decoded)==expected and decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail,"PNG_DECODE")
    previous=bytearray(row_size)
    colors=set()
    def paeth(a,b,c):
        da,db,dc=abs(b-c),abs(a-c),abs(a+b-2*c)
        return a if da<=db and da<=dc else (b if db<=dc else c)
    for y in range(height):
        offset=y*(row_size+1)
        mode=decoded[offset]
        need(mode<=4,"PNG_FILTER")
        line=bytearray(decoded[offset+1:offset+1+row_size])
        if mode==1:
            for j in range(bpp,row_size):
                line[j]=(line[j]+line[j-bpp])&255
        elif mode==2:
            line=bytearray((a+b)&255 for a,b in zip(line,previous))
        elif mode==3:
            for j in range(row_size):
                line[j]=(line[j]+((line[j-bpp] if j>=bpp else 0)+previous[j])//2)&255
        elif mode==4:
            for j in range(row_size):
                left=line[j-bpp] if j>=bpp else 0
                above_left=previous[j-bpp] if j>=bpp else 0
                line[j]=(line[j]+paeth(left,previous[j],above_left))&255
        previous=line
        if height//6<=y<5*height//6 and y%11==0:
            for x in range(width//6,5*width//6,11):
                i=x*bpp
                if bpp==3 or line[i+3]>=240:
                    colors.add(tuple(line[i:i+3]))
    need(len(colors)>=8 and max((sum(c) for c in colors),default=0)-min((sum(c) for c in colors),default=0)>=24,"PNG_FLAT")

def fname(edition,orientation,index):
    return f"{edition}-{orientation}-{SAMPLES[index][1]}.png"

def known_raw_names():
    return {f"{a}-{o}.json" for a in BLOBS for o in SIZE} | {fname(a,o,i) for a in BLOBS for o in SIZE for i in range(3)}

def finite(value):
    return type(value) in (int,float) and math.isfinite(value)

def check_rows(rows,edition,orientation):
    size=SIZE[orientation]
    need(type(rows) is list and len(rows)==3,"META")
    for i,row in enumerate(rows):
        need(type(row) is dict and set(row)==META_KEYS,"META")
        tick=SAMPLES[i][0]
        need(row["file"]==fname(edition,orientation,i) and type(row["tick"]) is int and row["tick"]==tick,"TICK")
        need(finite(row["t_seconds"]) and row["t_seconds"]==tick/24,"TICK")
        need(tuple(row[k] for k in ("width","height"))==size and all(type(row[k]) is int for k in ("width","height")),"META")
        need(type(row["fixture_seed"]) is int and row["fixture_seed"]==SEED,"SEED")
        need(type(row["field_seed"]) is int and 0<row["field_seed"]<=2147483646,"SEED")
        canvas=row["canvas_wh"]
        factor=min(size[0]/390,size[1]/844)
        need(type(canvas) is list and len(canvas)==2 and all(finite(v) and abs(v-p/factor)<=2 for v,p in zip(canvas,size)),"CANVAS")
        source=row["source_wh"]
        need(type(source) is list and len(source)==2 and all(type(v) is int and 0<v<=4096 for v in source),"SOURCE")
        need(abs(source[0]/source[1]-size[0]/size[1])<=.008,"SOURCE")
        match=row["viewport_matches"]
        need(type(match) is list and len(match)==2 and all(type(x) is int for x in match) and 18<=match[0]<=20 and 2<=match[1]<=4 and match[0]<=16+match[1] and match[0]>=5*match[1],"COMPOSITE")
        need(row["camera"]=="intro_lens" and all(type(row[k]) is bool for k in FLAGS),"STATE")
        need(all(finite(row[k]) for k in (PITCH,WARM,"sun_energy")),"STATE")
        need(-math.pi-.001<=row[PITCH]<=math.pi+.001 and 0<=row[WARM]<=8 and 0<=row["sun_energy"]<=32,"STATE")
        uv=row[POINTS]
        need(type(uv) is list and len(uv)==3,"META")
        for pt in uv:
            need(type(pt) is list and len(pt)==3 and type(pt[2]) is bool and all(finite(v) and abs(v)<=100 for v in pt[:2]),"META")
        if edition=="B":
            need(tuple(row[k] for k in FLAGS)==BFLAGS[i],"STATE")
            need(all(in_front and .02<=x<=.98 and .02<=y<=.98 for x,y,in_front in uv),"FRAMING")

def plan_proof(data):
    need(len({r["field_seed"] for rows in data.values() for r in rows})==1,"SEED")
    for o in SIZE:
        a,b=data[("A",o)],data[("B",o)]
        need(all(b[i][PITCH]-a[i][PITCH]>=.20 for i in (0,1)),"POSE")
        need(b[1][PITCH]-b[2][PITCH]>=.08 and b[1][WARM]>b[0][WARM]+.2 and b[1]["sun_energy"]>b[0]["sun_energy"],"POSE")
        need(all(a[i]["sha256"]!=b[i]["sha256"] for i in range(3)),"FRAMES")
        for rows in (a,b):
            need(len({r["sha256"] for r in rows})==3,"FRAMES")

def unique_keys(items):
    result={}
    for k,v in items:
        need(k not in result,"META")
        result[k]=v
    return result

def seal(raw,out):
    need(not raw.is_symlink() and raw.is_dir() and not out.exists() and not out.is_symlink(),"FILES")
    need({p.name for p in raw.iterdir()}==known_raw_names(),"FILES")
    frames={}
    total=0
    verified={}
    for a in BLOBS:
        for o in SIZE:
            rows=json.loads(read_file(raw/f"{a}-{o}.json",16384),object_pairs_hook=unique_keys)
            check_rows(rows,a,o)
            for row in rows:
                data=read_file(raw/row["file"],PNG_LIMIT)
                total+=len(data)
                need(total<=TOTAL_LIMIT,"BUDGET")
                decode_png(data,SIZE[o])
                row.update(edition=a,orientation=o,cinema_blob=BLOBS[a],sha256=hashlib.sha256(data).hexdigest())
                verified[row["file"]]=data
            frames[a,o]=rows
    plan_proof(frames)
    receipt={
        "schema":"scrapyard.intro-v2.native-ab.receipt.v2","base_commit":BASE,"base_tree":TREE,
        "candidate_patch_sha256":PATCH,"engine_version":"4.8.stable.official.6b1d9928d",
        "renderer":"gl_compatibility","fps":24,"locale":"es","reduced":False,"fixture_seed":SEED,
        "frames":[r for a in BLOBS for o in SIZE for r in frames[a,o]],
    }
    encoded=(json.dumps(receipt,sort_keys=True,allow_nan=False,separators=(",",":"))+"\n").encode()
    need(len(encoded)<=16384 and total+len(encoded)<=TOTAL_LIMIT,"BUDGET")
    out.mkdir()
    try:
        for name,data in verified.items():
            (out/name).write_bytes(data)
        (out/"receipt.json").write_bytes(encoded)
    except OSError:
        shutil.rmtree(out)
        raise
    print("INTRO_AB_SEAL:OK")

def main(argv):
    if len(argv)!=3:
        print("INTRO_AB_SEAL:ARGS")
        return 2
    try:
        seal(Path(argv[1]),Path(argv[2]))
    except Bad as e:
        print(f"INTRO_AB_SEAL:{e}")
        return 1
    except (ValueError,TypeError,KeyError,OverflowError,zlib.error):
        print("INTRO_AB_SEAL:INVALID")
        return 1
    except OSError:
        print("INTRO_AB_SEAL:IO")
        return 1
    return 0

if __name__=="__main__":
    sys.exit(main(sys.argv))
