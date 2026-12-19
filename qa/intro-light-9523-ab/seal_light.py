"""Closed A/B light receipt and strict original native PNG envelope."""
import hashlib
import json
import math
import re
from pathlib import Path
import shutil
import stat
import struct
import sys
import zlib

BASE="95231dad552a4c74461027918794de42a076472f"
TREE="292952767a2887f4190fa1d82962746bc1b52ade"
BLOBS={"A":"ebb291eb8c5ff0cf689c6a39b7c057d76da56a0d","B":"6d875e690df58dffd3a4e5d908bbfcfe3e9cffce"}
PATCH="5e38c1635aa8bfc41af4d5b893f7493a2efbe6fb365a3864dd9fc94aac3a2fb6"
SIZE={"H":(768,432),"V":(390,844),"R":(390,844)}
PROFILES=tuple((a,p) for a in BLOBS for p in SIZE)
TICKS=(1620,1870,1908,1992,2028,2038,2039,2043,2070)
MASKS=(0,0,0,4,6,6,6,7,7)
SAMPLES={"H":(1620,1908,2039,2070),"V":(1620,1908,2039,2070),"R":(1908,2070)}
TOTAL=8<<20
PNG_LIMIT=1258291
DRAW_LIMIT=16384
ROW_KEYS={"tick","file","canvas","source","match","uv","head_pitch","fov","skip_h_px","visor","battery","mask","warm","sun","background","snow_visible"}
SAFE_ANCILLARY = {b"sRGB":1,b"gAMA":4,b"cHRM":32,b"pHYs":9,b"sBIT":4}

class Bad(Exception):
    pass

def need(ok,code):
    if not ok:
        raise Bad(code)

def read_file(path,cap):
    mode=path.lstat()
    need(stat.S_ISREG(mode.st_mode) and mode.st_nlink==1,"FILES")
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
    need(len(colors)>=4,"PNG_FLAT")

def png_name(arm,p,tick):
    return f"{arm}-{p}-{tick}.png" if tick in SAMPLES[p] else ""

def unique(items):
    result={}
    for k,v in items:
        need(k not in result,"META")
        result[k]=v
    return result

def finite(n,low,high):
    return type(n) in (float,int) and math.isfinite(n) and low<=n<=high

def vec(v,length,low,high):
    return type(v)==list and len(v)==length and all(finite(x,low,high) for x in v)

def check_live(backend,runtime,profile):
    wanted={"display":"X11","render_method":"gl_compatibility","render_driver":"opengl3","audio_driver":"Dummy",
            "engine_status":"stable","engine_build":"official","engine_major":4,"engine_minor":8,"engine_patch":0}
    need(type(backend)==dict and set(backend)==set(wanted)|{"engine_hash"},"BACKEND")
    need(all(type(backend[k]) is type(v) and backend[k]==v for k,v in wanted.items()),"BACKEND")
    need(type(backend["engine_hash"]) is str and re.fullmatch(r"6b1d9928d[0-9a-f]{0,31}",backend["engine_hash"]) is not None,"ENGINE")
    need(type(runtime)==dict and set(runtime)=={"entry","last","checked_ticks","checked_after_draw"},"RUNTIME")
    for key,count in (("checked_ticks",TICKS[-1]),("checked_after_draw",len(SAMPLES[profile]))):
        need(type(runtime[key]) is int and runtime[key]==count,"RUNTIME")
    want={"reduced":profile=="R","muted":True,"music_muted":True,"master_muted":True,"film_effect_player":False,
          "film_score_player":False,"film_score_cues":0,"world_score_playing":0,"world_fx_playing":0}
    for key in ("entry","last"):
        got=runtime[key]
        need(type(got)==dict and set(got)==set(want) and all(type(got[k]) is type(v) and got[k]==v for k,v in want.items()),"RUNTIME")

def check_trace(data,arm,p):
    x=json.loads(data,object_pairs_hook=unique)
    need(type(x)==dict and set(x)=={"seed","arm","profile","ticks","backend","runtime"},"META")
    need(x["arm"]==arm and x["profile"]==p and type(x["seed"]) is int and 0<x["seed"]<2147483647,"PROFILE")
    check_live(x["backend"],x["runtime"],p)
    need(type(x["ticks"])==list and len(x["ticks"])==len(TICKS),"TICK")
    physical=SIZE[p]
    factor=min(physical[0]/390,physical[1]/844)
    for i,row in enumerate(x["ticks"]):
        need(type(row)==dict and set(row)==ROW_KEYS,"META")
        tick=TICKS[i]
        need(type(row["tick"]) is int and row["tick"]==tick and row["file"]==png_name(arm,p,tick),"TICK")
        need(vec(row["canvas"],2,1,4096) and all(abs(v-phy/factor)<=2 for v,phy in zip(row["canvas"],physical)),"CANVAS")
        need(vec(row["source"],2,1,4096) and abs(row["source"][0]/row["source"][1]-physical[0]/physical[1])<=.008,"CANVAS")
        need(finite(row["skip_h_px"],43.5,250),"SKIP")
        if row["file"]:
            m=row["match"]
            need(vec(m,2,2,20) and 18<=m[0]<=20 and 2<=m[1]<=4 and m[0]<=16+m[1] and m[0]>=5*m[1],"COMPOSITE")
        else:
            need(row["match"]==[],"META")
        need(type(row["mask"]) is int and row["mask"]==MASKS[i],"ORDER")
        n=row["snow_visible"]
        need(type(n) is int and 0<=n<=20 and (n>0 if p!="R" and tick==1620 else n==0),"SNOW")
        need(finite(row["fov"],1,120) and finite(row["head_pitch"],-math.pi,math.pi),"GEOMETRY")
        need(type(row["uv"])==list and len(row["uv"])==4 and all(vec(v,2,-10,10) for v in row["uv"]),"GEOMETRY")
        # Cropping is reported, not filtered out: it is part of the visual judgement.
        for key in ("visor","battery"):
            r=row[key]
            need(vec(r,4,-10,10) and r[0]<=r[2] and r[1]<=r[3],"GEOMETRY")
        need(all(finite(row[k],0,32) for k in ("warm","sun","background")),"LIGHT")
    return x

def near(a,b):
    if type(a)==list:
        return type(b)==list and len(a)==len(b) and all(near(x,y) for x,y in zip(a,b))
    return abs(a-b)<=.0005

def compare(data):
    need(len({x["seed"] for x in data.values()})==1,"SEED")
    need(len({x["backend"]["engine_hash"] for x in data.values()})==1,"ENGINE")
    for p in SIZE:
        a,b=[data[arm,p]["ticks"] for arm in BLOBS]
        for x,y in zip(a,b):
            need(all(near(x[k],y[k]) for k in ("uv","head_pitch","fov","visor","battery","canvas","source","skip_h_px")),"GEOMETRY_DIFF")
        need(all(abs(r["warm"])<=.00001 for r in b[:2]),"EARLY_KEY")
        need(.5<b[2]["warm"]<1.10 and b[2]["sun"]<.4*a[2]["sun"],"FIRST_RAY")
        need(b[0]["background"]<.72*a[0]["background"] and b[0]["sun"]<.4*a[0]["sun"],"WINTER")

def seal(raw,out,commit,tree):
    need(all(re.fullmatch(r"[0-9a-f]{40}",v) is not None for v in (commit,tree)),"TRANSPORT")
    need(raw.is_dir() and not raw.is_symlink() and not out.exists() and not out.is_symlink(),"FILES")
    need({p.name for p in raw.iterdir()}=={f"{a}-{p}" for a,p in PROFILES},"FILES")
    data={}
    pics={}
    used=0
    for a,p in PROFILES:
        directory=raw/f"{a}-{p}"
        expected={png_name(a,p,t) for t in SAMPLES[p]}|{"draw.json"}
        need(directory.is_dir() and not directory.is_symlink() and {f.name for f in directory.iterdir()}==expected,"FILES")
        x=check_trace(read_file(directory/"draw.json",DRAW_LIMIT),a,p)
        data[a,p]=x
        for row in x["ticks"]:
            if not row["file"]:
                continue
            image=read_file(directory/row["file"],PNG_LIMIT)
            used+=len(image)
            need(used<=TOTAL,"BUDGET")
            decode_png(image,SIZE[p])
            row["sha256"]=hashlib.sha256(image).hexdigest()
            pics[row["file"]]=image
    compare(data)
    for p in SIZE:
        for a,b in zip(data["A",p]["ticks"],data["B",p]["ticks"]):
            if a["file"]:
                need(a["sha256"]!=b["sha256"],"IDENTICAL_FRAME")
        for arm in BLOBS:
            need(len({r["sha256"] for r in data[arm,p]["ticks"] if r["file"]})==len(SAMPLES[p]),"STALE")
    need(len(pics)==20,"FILES")
    r={"schema":"scrapyard.intro-v3.light-ab.v2","base":BASE,"tree":TREE,"transport":{"commit":commit,"tree":tree},"cinema":BLOBS,"patch":PATCH,
       "fps":24,"seed_recipe":621362024,"profiles":[data[a,p] for a,p in PROFILES]}
    note=(json.dumps(r,sort_keys=True,allow_nan=False,separators=(",",":"))+"\n").encode()
    need(len(note)<=65536 and used+len(note)<=TOTAL,"BUDGET")
    out.mkdir()
    try:
        for name,image in pics.items():
            (out/name).write_bytes(image)
        (out/"receipt.json").write_bytes(note)
    except OSError:
        shutil.rmtree(out)
        raise

if __name__=="__main__":
    try:
        need(len(sys.argv)==5,"ARGS")
        seal(Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3],sys.argv[4])
    except Bad as e:
        print(f"INTRO_LIGHT_SEAL:{e}",file=sys.stderr)
        sys.exit(1)
    except (OSError,ValueError,TypeError,KeyError,OverflowError,zlib.error):
        print("INTRO_LIGHT_SEAL:INVALID",file=sys.stderr)
        sys.exit(1)
    print("INTRO_LIGHT_SEAL:OK")
