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
MAX_PNG = 1_500_000
MAX_TOTAL = 8_000_000
# Godot's libpng output uses 8192-byte IDAT blocks, plus at most the
# three framing chunks. Match the existing per-file byte cap; no new
# chunk types, dimensions, metadata, or bytes are allowed.
MAX_CHUNKS = (MAX_PNG + 8191) // 8192 + 3

def demand(condition, fixed_error):
    if not condition:
        raise ValueError(fixed_error)

# These are emitted only as a closed status enum, never as exception text
# or derived values. Scope names come only from the fixed four-case loop.
class SealStatus(ValueError):
    def __init__(self, scope, kind):
        self.scope=scope
        self.kind=kind

DETAILS = {
    "invalid evidence file type/size":"FILE_LIMIT_OR_TYPE",
    "PNG chunk count":"PNG_CHUNK_LIMIT",
    "invalid PNG chunks":"PNG_STRUCTURE",
    "unexpected PNG chunk":"PNG_CHUNK_NOT_ALLOWED",
    "PNG dimensions/format":"PNG_DIMENSIONS_OR_FORMAT",
    "PNG signature/size/digest":"PNG_SIGNATURE_OR_DIGEST",
    "PNG CRC":"PNG_INTEGRITY",
    "PNG framebuffer empty or malformed":"PNG_FRAMEBUFFER",
    "duplicate A/B framebuffer":"PAIR_IDENTICAL_FRAMEBUFFER",
}
ERRORS = (OSError,ValueError,TypeError,KeyError,OverflowError,RecursionError,struct.error,zlib.error)

def checked(scope, common, action, *args):
    try:
        return action(*args)
    except ERRORS as ex:
        # Only demand()'s static messages can match; do not emit ex, a path,
        # serialized input, payload lengths, timings, or any receipt field.
        kind=DETAILS.get(ex.args[0],common) if type(ex) is ValueError and len(ex.args)==1 and type(ex.args[0]) is str else common
        raise SealStatus(scope,kind) from None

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
        demand(count<=MAX_CHUNKS,"PNG chunk count")
        demand(end+4<=len(data),"invalid PNG chunks")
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

def scalar(value, low, high):
    # bool is an int subclass; never use isinstance for receipt numbers.
    return type(value) in (int,float) and low<=value<=high

def integer(value, expected):
    return type(value) is int and value==expected

def vector(value, n, low, high):
    return type(value) is list and len(value)==n and all(scalar(v,low,high) for v in value)

def declared(value, literal):
    return type(value) is str and value==literal

def unique_object(pairs):
    result={}
    for key,value in pairs:
        demand(key not in result,"duplicate receipt field")
        result[key]=value
    return result

def refuse_constant(_):
    raise ValueError("nonfinite JSON constant")

def fields(a, names):
    demand(type(a) is dict and set(a) == set(names.split()), "unexpected receipt fields")

def delta(a,b):
    return math.dist(a,b)

def within(vec,window):
    return vector(vec,2,0,max(window)) and all(p < limit for p,limit in zip(vec,window))

TOP="spec arm layout mode display binding window version fps seed day trace frames"
TRACE="landing hatch pressure_steps rear back rear_cutaway before_rear_slots on_foot"
FRAME="steam_visible steam_emitting budget cutaway nozzle needle slots player phase day_clock tick pressure open claim camera light png_sha256"
CAMERA="axes origin fov projection"
LIGHT="sun ambient sun_rgb ambient_rgb fog sky"
ANCHOR="spec patch_sha256 binding"
STATES=("cold","pressure")
SPEC="calderas-capture-v1"
KIT=Path(__file__).absolute().parent

def hspan(s,n):
    return type(s) is str and bool(re.fullmatch(r"[a-f0-9]{"+str(n)+"}",s))

def anchor(path):
    d=json.loads(bounded_file(path,4096).decode(),object_pairs_hook=unique_object,parse_constant=refuse_constant)
    fields(d,ANCHOR)
    m=json.loads((KIT/"manifest.json").read_text())
    b=d["binding"]
    demand(declared(d["spec"],SPEC) and declared(d["patch_sha256"],m["patch_sha256"])
           and type(b) is list and len(b)==4 and all(hspan(v,n) for v,n in zip(b,(40,40,40,64)))
           and b[3]==hashlib.sha256((KIT/"capture.gd").read_bytes()).hexdigest() and b[1]!=b[2],
           "anchor does not bind this kit and approved patch")
    return b

def near2(v,point,lim):
    return vector(v,2,-100,100) and delta(v,point)<lim

def read(path, arm, layout, mode, bound):
    v=json.loads(bounded_file(path,12_288).decode(),object_pairs_hook=unique_object,parse_constant=refuse_constant)
    fields(v,TOP)
    dims=list(DIMS[layout])
    for key,expected in [("spec",SPEC),("arm",arm),("layout",layout),("mode",mode),
                          ("display","headless" if mode=="state-only" else "x11")]:
        demand(declared(v[key],expected),"scope")
    fields(v["frames"],"cold pressure")
    demand(v["binding"]==bound and vector(v["window"],2,1,1600) and v["window"]==dims
           and type(v["version"]) is str and bool(re.fullmatch(r"4\.8\.stable\.official(\.[a-f0-9]{7,16})?",v["version"]))
           and integer(v["fps"],60) and integer(v["seed"],61374) and integer(v["day"],6),"fixture/settings")
    t=v["trace"]
    fields(t,TRACE)
    demand(near2(t["landing"],[-43,25.9],.01) and near2(t["hatch"],[-45,31.25],.53)
           and near2(t["rear"],[-46.4,27.8],.53) and near2(t["back"],[-45,31.25],.53)
           and type(t["pressure_steps"]) is list and len(t["pressure_steps"])==4
           and all(integer(x,p) for x,p in zip(t["pressure_steps"],(0,100,200,300)))
           and t["rear_cutaway"] is True and t["on_foot"] is True
           and (t["before_rear_slots"] is None if arm=="A" else vector(t["before_rear_slots"],3,0,1)),
           "real route")
    for key,goal in zip(STATES,(0,300)):
        f=v["frames"][key]
        fields(f,FRAME)
        visible=(arm=="A" or goal==300)
        crc=f["png_sha256"]
        demand(integer(f["pressure"],goal) and integer(f["budget"],18)
               and f["open"] is False and f["claim"] is False and f["cutaway"] is False
               and f["steam_emitting"] is visible and f["steam_visible"] is visible
               and vector(f["nozzle"],3,-100,100)
               and delta(f["nozzle"],[-44.16,3.54,29.25])<.025
               and scalar(f["phase"],.89,.971) and scalar(f["tick"],.89,90) and abs(f["tick"]%4-f["phase"])<.0002
               and scalar(f["day_clock"],0,600) and near2(f["player"],t["hatch" if goal==0 else "back"],.002)
               and (declared(crc,"") if mode=="state-only" else hspan(crc,64)),"shutter state")
        if arm=="B":
            target=1.16 if goal==0 else -.78
            expected=([73,64,73] if goal==0 else [238,113,87])
            demand(scalar(f["needle"],target-.001,target+.001) and vector(f["slots"],3,0,1)
                   and delta(f["slots"],[n/255 for n in expected])<.004,"dial/slots")
        else:
            demand(f["needle"] is None and f["slots"] is None,"legacy references")
        c,l=f["camera"],f["light"]
        fields(c,CAMERA); fields(l,LIGHT)
        axes=c["axes"]
        demand(type(axes) is list and len(axes)==3 and all(vector(a,3,-1.001,1.001) for a in axes)
               and all(abs(math.hypot(*a)-1)<.001 for a in axes)
               and all(abs(sum(i*j for i,j in zip(axes[x],axes[y])))<.001 for x in range(3) for y in range(x))
               and vector(c["origin"],3,-100,100) and scalar(c["fov"],1,179) and integer(c["projection"],0),
               "standard camera")
        demand(scalar(l["sun"],0,6) and scalar(l["ambient"],0,6) and vector(l["sun_rgb"],3,0,1)
               and vector(l["ambient_rgb"],3,0,1) and type(l["fog"]) is bool and type(l["sky"]) is int
               and 0<=l["sky"]<=5,"game light")
    demand(v["frames"]["cold"]["day_clock"]<v["frames"]["pressure"]["day_clock"] and
           (arm=="A" or delta(t["before_rear_slots"],v["frames"]["pressure"]["slots"])<.004),
           "ordered natural two-state sequence")
    return v

def pair(a,b,native):
    demand(a["version"]==b["version"],"engine mismatch")
    for p in ("landing","hatch","rear","back"):
        demand(delta(a["trace"][p],b["trace"][p])<.06,"different route")
    for k in STATES:
        f,g=a["frames"][k],b["frames"][k]
        l,r=f["light"],g["light"]
        c,d=f["camera"],g["camera"]
        demand(abs(f["day_clock"]-g["day_clock"])<.034 and abs(f["tick"]-g["tick"])<.034
               and abs(f["phase"]-g["phase"])<.04
               and delta(f["player"],g["player"])<=.06 and delta(c["origin"],d["origin"])<=.06
               and abs(c["fov"]-d["fov"])<=.05 and delta(f["nozzle"],g["nozzle"])<.002
               and all(delta(u,v)<.008727 for u,v in zip(c["axes"],d["axes"])), "unmatched shutter")
        demand(l["fog"] is r["fog"] and l["sky"]==r["sky"]
               and abs(l["sun"]-r["sun"])<.03 and abs(l["ambient"]-r["ambient"])<.03
               and delta(l["sun_rgb"],r["sun_rgb"])<.028 and delta(l["ambient_rgb"],r["ambient_rgb"])<.028,
               "unmatched game light")
        if native:
            demand(f["png_sha256"]!=g["png_sha256"],"duplicate A/B framebuffer")

def validate(group,mode,anch):
    bound=checked("anchor","ANCHOR_SCHEMA",anchor,Path(anch))
    native=mode=="native-post-draw"
    root=plain_directory(group)
    demand({p.name for p in root.iterdir()}=={f"{a}-{l}" for a in ("A","B") for l in DIMS},
           "incorrect case names")
    receipts={}; images={}
    for arm in ("A","B"):
        for layout,size in DIMS.items():
            case=f"{arm}-{layout}"
            p=plain_directory(root/case)
            demand({f.name for f in p.iterdir()}==({"receipt.json","cold.png","pressure.png"} if native else {"receipt.json"}),
                   "unexpected raw file")
            v=checked(case,"RECEIPT_SCHEMA",read,p/"receipt.json",arm,layout,mode,bound)
            receipts[case]=v
            if native:
                for k in STATES:
                    images[case+"-"+k+".png"]=checked(case,"PNG_ENVELOPE",png_bytes,p/(k+".png"),size,
                                                      v["frames"][k]["png_sha256"])
    demand(sum(map(len,images.values()))<=MAX_TOTAL,"framebuffer budget exceeded")
    for layout in DIMS:
        checked(layout,"PAIR_RECEIPT",pair,receipts["A-"+layout],receipts["B-"+layout],native)
    if native:
        demand(len({hashlib.sha256(v).digest() for v in images.values()})==8,"duplicate evidence")
    return bound,receipts,images

def seal(group,mode,anch,dest=None):
    binding,receipts,images=validate(group,mode,anch)
    if dest is not None:
        demand(mode=="native-post-draw","headless receipts are not PNG")
        dest=Path(dest).absolute()
        plain_directory(dest.parent)
        dest.mkdir(mode=0o700,exist_ok=False)
        for k,b in images.items():
            with (dest/k).open("xb") as f:
                f.write(b)
        for k,r in receipts.items():
            with (dest/(k+".json")).open("x",encoding="utf-8") as f:
                f.write(json.dumps(r,separators=(",",":"),allow_nan=False)+"\n")
    return len(receipts),len(images)

if __name__=="__main__":
    if len(sys.argv) not in (4,5) or sys.argv[2] not in ("native-post-draw","state-only"):
        raise SystemExit("usage: seal.py RAW_DIR MODE ANCHOR_JSON [NEW_VALIDATED_DIR]")
    try:
        cases,png=seal(sys.argv[1],sys.argv[2],sys.argv[3],None if len(sys.argv)==4 else sys.argv[4])
    except SealStatus as e:
        print(f"CALDERAS_SEAL_REJECTED {e.scope} {e.kind}",file=sys.stderr)
        raise SystemExit(1)
    except ERRORS:
        raise SystemExit("CALDERAS_SEAL_REJECTED FORMAT_OR_PATH")
    print(f"CALDERAS_SEAL_OK {cases} cases, {png} PNG")
