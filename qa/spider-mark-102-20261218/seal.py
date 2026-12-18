"""Whitelisted evidence only. No raw logs, saves, environment, or runtime assets."""
import hashlib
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
MAX_PNG = 3_000_000
MAX_TOTAL = 14_000_000
FIELDS = {"mode", "arm", "layout", "motion", "size", "pulse_tick", "hold_tick", "distance",
          "tap", "mark", "center", "bounds", "sha256"}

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

def numbers(row, size):
    return isinstance(row, list) and len(row) == size and all(type(v) in (int,float) and math.isfinite(v) for v in row)

def png_bytes(file, size, digest):
    data = bounded_file(file, MAX_PNG)
    demand(len(data)>=4096 and data[:8]==b"\x89PNG\r\n\x1a\n" and hashlib.sha256(data).hexdigest()==digest, "PNG signature/size/digest")
    cursor=8
    stride=0
    count=0
    encoded=bytearray()
    while cursor <= len(data)-12:
        count += 1
        length, chunk = struct.unpack_from(">I4s",data,cursor)
        end=cursor+8+length
        demand(count<=96 and end+4<=len(data),"invalid PNG chunks")
        body=data[cursor+8:end]
        demand(zlib.crc32(chunk+body)==struct.unpack_from(">I",data,end)[0],"PNG CRC")
        if count==1:
            demand(chunk==b"IHDR" and length==13,"PNG header")
            width,height,depth,kind,compression,filter_,interlace=struct.unpack(">IIBBBBB",body)
            demand((width,height)==size and depth==8 and kind in (2,6) and compression==filter_==interlace==0,"PNG dimensions/format")
            stride=1+width*(3 if kind==2 else 4)
        elif chunk==b"IDAT":
            encoded.extend(body)
        elif chunk==b"IEND":
            demand(length==0 and end+4==len(data) and encoded and stride,"PNG end")
            decoder=zlib.decompressobj()
            raw=decoder.decompress(encoded,stride*size[1]+1)
            demand(decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail
                   and len(raw)==stride*size[1] and max(raw[::stride])<=4
                   and len(set(raw))>=24,"PNG framebuffer empty or malformed")
            return data
        cursor=end+4
    raise ValueError("missing PNG end")

def read_receipt(path, arm, layout, motion, state_only=False):
    a=json.loads(bounded_file(path,2048))
    want_mode="state-only" if state_only else "native-post-draw"
    demand(type(a)==dict and set(a)==FIELDS,"unexpected receipt shape")
    demand((a["arm"],a["layout"],a["motion"],a["mode"])==(arm,layout,motion,want_mode),"wrong case/render mode")
    size=DIMS[layout]
    demand(a["size"]==list(size) and a["pulse_tick"]==519 and a["hold_tick"]==549,"wrong window or timeline")
    demand(numbers([a["distance"]],1) and 0<a["distance"]<6,"pulse did not reach tower")
    tap=a["tap"]
    demand(numbers(tap,8) and tap[:4]==[528,528,0,1] and 0<=tap[5]<tap[4]<=35
           and abs(tap[6]-tap[7]-16)<.001 and 0<=tap[7]<tap[6]<=100,"no real player hit/charge")
    demand(type(a["mark"]) is bool and a["mark"]==(arm=="B"),"incorrect mark state")
    center=a["center"]
    demand(numbers(center,2) and 0<center[0]<size[0] and 0<center[1]<size[1],"mark center outside viewport")
    box=a["bounds"]
    if arm=="B":
        demand(numbers(box,4) and 0<=box[0]<center[0]<box[2]<=size[0] and 0<=box[1]<center[1]<box[3]<=size[1]
               and 10<=box[2]-box[0]<=55 and 10<=box[3]-box[1]<=55,"marker bounds")
    else:
        demand(box==[],"control unexpectedly has a marker")
    demand(isinstance(a["sha256"],str) and (a["sha256"]=="" if state_only else bool(re.fullmatch(r"[a-f0-9]{64}",a["sha256"]))),"bad image digest")
    return a

def compare(a,b):
    demand(a["tap"]==b["tap"] and a["center"]==b["center"] and a["distance"]==b["distance"],
           "A/B simulation, input or camera differs")

def seal(job):
    job=plain_directory(job)
    raw=plain_directory(job/"raw")
    groups={f"{a}-{l}-{m}" for a in ("A","B") for l in DIMS for m in ("normal","reduced")}
    demand({p.name for p in raw.iterdir()}==groups,"unexpected raw case")
    receipts={}
    blobs={}
    for arm in ("A","B"):
        for layout,size in DIMS.items():
            for motion in ("normal","reduced"):
                key=f"{arm}-{layout}-{motion}"
                path=plain_directory(raw/key)
                demand({p.name for p in path.iterdir()}=={"hold.png","receipt.json"},"unexpected raw file")
                a=read_receipt(path/"receipt.json",arm,layout,motion)
                receipts[key]=a
                blobs[key+".png"]=png_bytes(path/"hold.png",size,a["sha256"])
    demand(sum(map(len,blobs.values()))<=MAX_TOTAL,"capture budget exceeded")
    for layout in DIMS:
        for motion in ("normal","reduced"):
            a,b=(receipts[f"{arm}-{layout}-{motion}"] for arm in ("A","B"))
            compare(a,b)
            demand(a["sha256"]!=b["sha256"],"duplicate A/B framebuffer")
    out=job/"validated"
    demand(not out.exists() and not out.is_symlink(),"evidence destination not empty")
    out.mkdir(mode=0o700)
    for name,data in blobs.items():
        (out/name).write_bytes(data)
    # Strict receipt fields validated above; no raw output copied.
    (out/"receipts.json").write_text(json.dumps(receipts,sort_keys=True,indent=2)+"\n")
    print("Validated 8 native frames and one allowlisted receipt file; visual judgment still required.")

if __name__=="__main__":
    try:
        if len(sys.argv)!=2:
            raise ValueError("wrong invocation")
        seal(Path(sys.argv[1]))
    except (OSError,ValueError,TypeError,KeyError,struct.error,zlib.error):
        raise SystemExit("Native proof rejected (missing, invalid or mismatched allowlisted evidence)")
