"""Whitelisted evidence only. No raw logs, saves, environment, or runtime assets."""
import hashlib
import math
import json
import math
import os
from pathlib import Path
import re
import stat
import struct
import sys
import zlib

DIMS = {"compact": (320, 568), "wide": (1056, 594)}
MAX_PNG = 1_500_000
MAX_TOTAL = 6_000_000

def demand(condition, fixed_error):
    if not condition:
        raise ValueError(fixed_error)

def plain_directory(path):
    path = Path(os.path.abspath(path))
    for item in (path, *path.parents):
        demand(stat.S_ISDIR(item.lstat().st_mode), "non-directory or linked evidence ancestor")
    return path

def bounded_file(path, limit):
    parent = plain_directory(path.parent)
    p = parent/path.name
    s = p.lstat()
    demand(stat.S_ISREG(s.st_mode) and s.st_nlink == 1 and 0 < s.st_size <= limit, "invalid evidence file type/size")
    return p.read_bytes()

def png_bytes(file, size, digest):
    data = bounded_file(file, MAX_PNG)
    demand(len(data)>=4096 and data[:8]==b"\x89PNG\r\n\x1a\n" and hashlib.sha256(data).hexdigest()==digest, "PNG signature/size/digest")
    cursor=8
    stride=0
    count=0
    encoded=bytearray()
    srgb_seen=False
    while cursor <= len(data)-12:
        count += 1
        length, chunk = struct.unpack_from(">I4s",data,cursor)
        end=cursor+8+length
        demand(count<=187 and end+4<=len(data),"invalid PNG chunks")
        body=data[cursor+8:end]
        demand(zlib.crc32(chunk+body)==struct.unpack_from(">I",data,end)[0],"PNG CRC")
        if count==1:
            demand(chunk==b"IHDR" and length==13,"PNG header")
            width,height,depth,kind,compression,filter_,interlace=struct.unpack(">IIBBBBB",body)
            demand((width,height)==size and depth==8 and kind in (2,6) and compression==filter_==interlace==0,"PNG dimensions/format")
            stride=1+width*(3 if kind==2 else 4)
        elif chunk==b"sRGB":
            demand(count==2 and not srgb_seen and not encoded and length==1 and body[0] in range(4),
                   "invalid PNG colour declaration")
            srgb_seen=True
        elif chunk==b"IDAT":
            demand(length>0,"empty PNG data chunk")
            encoded.extend(body)
        elif chunk==b"IEND":
            demand(length==0 and end+4==len(data) and encoded and stride,"PNG end")
            decoder=zlib.decompressobj()
            raw=decoder.decompress(encoded,stride*size[1]+1)
            demand(decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail
                   and len(raw)==stride*size[1] and max(raw[::stride])<=4
                   and len(set(raw))>=24,"PNG framebuffer empty or malformed")
            return data
        else:
            raise ValueError("unexpected PNG chunk")
        cursor=end+4
    raise ValueError("missing PNG end")

def fields(a, names):
    demand(type(a) is dict and set(a)==set(names.split()),"incorrect fields")

def unique(pairs):
    a={}
    for k,v in pairs:
        demand(k not in a,"duplicate field")
        a[k]=v
    return a

def integer(x,low,high):
    return type(x) is int and low<=x<=high

def read_one(p, arm, profile):
    dims={"portrait":(320,568),"inset":(568,320),"wide":(1056,594)}[profile]
    usable={"portrait":320,"inset":480,"wide":1056}[profile]
    expected={"portrait":("core",0,0,True),"inset":("missile",2,1,False),"wide":("hold",1,3,False)}[profile]
    case=plain_directory(p/(arm+"-"+profile))
    demand({f.name for f in case.iterdir()}=={"shot.png","receipt.json"},"unexpected evidence file")
    a=json.loads(bounded_file(case/"receipt.json",2048).decode("utf-8"),object_pairs_hook=unique,parse_constant=lambda _:demand(False,"nonfinite JSON"))
    fields(a,"arm profile event window usable day zone wave phase tick energy_milli heat_milli selected active actions charging cooldown_milli aim_px aim_blocked camera fov_milli camera_size_milli projection scale_ppm hud_px fx_px radius_centi tracer_tip_px blocked_samples png_sha256")
    demand((a["arm"],a["profile"],a["event"])==(arm,profile,expected[0]),"incorrect stage")
    demand(type(a["window"]) is list and a["window"]==list(dims) and all(type(x) is int for x in a["window"]),"incorrect window")
    for k,lo,hi in (("usable",usable,usable),("day",10,10),("zone",2,2),("wave",1,3),("tick",85,1300),("fov_milli",1000,179999),("camera_size_milli",1,150000),("projection",1,1),("blocked_samples",0,8),("energy_milli",0,100000),("heat_milli",0,100000),("selected",expected[1],expected[1]),("active",1,100),("actions",expected[2],expected[2]),("cooldown_milli",0,3800)):
        demand(integer(a[k],lo,hi),"out of range state")
    demand(a["charging"] is expected[3],"wrong windup")
    demand(a["cooldown_milli"]>2500 if profile=="inset" else a["cooldown_milli"]==0,"wrong missile state")
    demand(0<a["heat_milli"]<100000 if profile=="wide" else a["heat_milli"]==0,"wrong held fire state")
    aim = a["aim_px"]
    demand(type(aim) is list and len(aim)==2 and all(integer(v,0,lim-1) for v,lim in zip(aim,dims)),"target outside scene")
    demand(a["phase"]=="night" and type(a["aim_blocked"]) is bool and (arm=="A" or not a["aim_blocked"]),"nonplayable aim")
    scale=a["scale_ppm"]
    demand(type(scale) is list and len(scale)==2 and all(integer(v,250000,2000000) for v in scale) and abs(scale[0]-scale[1])<=4000,"wrong pixel map")
    bounds=a["hud_px"]
    demand(type(bounds) is list and len(bounds)==4 and
           all(integer(v,0,dims[i%2]) for i,v in enumerate(bounds)) and bounds[0]<bounds[2] and bounds[1]<bounds[3],"HUD not on frame")
    radius=a["radius_centi"]
    demand(type(radius) is list and len(radius)==2 and all(integer(r,1,20000) for r in radius) and abs(radius[0]-radius[1])<=150,"projected radius")
    for marker in ("fx_px","tracer_tip_px"):
        pt=a[marker]
        demand(type(pt) is list and len(pt)==2 and all(integer(v,-200,lim+200) for v,lim in zip(pt,dims)),"fx outside expected overscan")
    cam=a["camera"]
    demand(type(cam) is list and len(cam)==4 and all(type(row) is list and len(row)==3 and all(integer(v,-cap,cap) for v in row) for row,cap in zip(cam,[100001]*3+[15000000])),"wrong camera payload")
    sha=a["png_sha256"]
    demand(type(sha) is str and bool(re.fullmatch(r"[a-f0-9]{64}",sha)),"bad frame hash")
    basis=cam[:3]
    demand(all(abs(math.hypot(*axis)-100000)<=3 for axis in basis) and
           all(abs(sum(x*y for x,y in zip(basis[i],basis[j])))<=550000
               for i in range(3) for j in range(i)),"invalid camera basis")
    return a,png_bytes(case/"shot.png",dims,sha)

def main():
    demand(len(sys.argv)==3,"usage")
    raw=plain_directory(Path(sys.argv[1]))
    validated=Path(os.path.abspath(sys.argv[2]))
    demand(validated.parent==raw.parent and validated.name=="validated","destination")
    profiles=("portrait","inset","wide")
    demand({p.name for p in raw.iterdir()}=={a+"-"+p for a in ("A","B") for p in profiles},"wrong six cases")
    # Keep validated bytes in memory and write only after every pair passes.
    receipts={}
    frames={}
    total=0
    for profile in profiles:
        a,abytes=read_one(raw,"A",profile)
        b,bbytes=read_one(raw,"B",profile)
        demand(a["png_sha256"]!=b["png_sha256"],"duplicate before/after")
        exclude=("arm","png_sha256","aim_blocked","blocked_samples","hud_px")
        demand({k:v for k,v in a.items() if k not in exclude}=={k:v for k,v in b.items() if k not in exclude},"unequal simulation/camera state")
        total+=len(abytes)+len(bbytes)
        demand(total<=MAX_TOTAL,"frame budget")
        for arm,receipt,frame in (("A",a,abytes),("B",b,bbytes)):
            name=arm+"-"+profile
            receipts[name]=receipt
            frames[name+".png"]=frame
    validated.mkdir(mode=0o700,parents=False,exist_ok=False)
    for name,png in frames.items():
        (validated/name).write_bytes(png)
    proof={
        "base_sha":"4e50ff1d20296b95ce6ff569f8c834dc882c0b1b",
        "base_tree":"7cf6e562fcb86060e6924749c3dc8717e4f4fea5",
        "candidate_tree":"78b45e5b83f4e8b5b38f341e9b65c39f2a648b07",
        "mode":"native_postdraw",
        "input":"prepared_simulation_not_tactile_proof",
        "cases":receipts,
    }
    receipt=json.dumps(proof,sort_keys=True,separators=(",",":"))+"\n"
    demand(len(receipt.encode("utf-8"))<=16384,"receipt budget")
    (validated/"receipt.json").write_text(receipt,encoding="utf-8")

if __name__=="__main__":
    try:
        main()
    except Exception:
        print("HUD_SEAL_REJECTED",file=sys.stderr)
        raise SystemExit(1) from None
