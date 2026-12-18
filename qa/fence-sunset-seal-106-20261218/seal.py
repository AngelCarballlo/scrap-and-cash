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
MAX_TOTAL = 6_000_000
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

TOP = "mode arm profile png_sha256 window reduced panel_x fixed_span_z gesture common_pre_jump_camera dusk reloaded dawn"
GESTURE = "start hold_60hz_frames touch_px release_px left_at_release_s"
CAMERA = "basis_origin fov projection"
DUSK = "frame_after_release where phase day blocked remaining_jump blackout_left energy"
RELOAD = "where phase day blocked blackout_left"
DAWN = ("where phase day blocked day_clock night_ticks_20hz blackout_left visible robot_world_node cash field_seed "
        "sun_energy ambient_energy sun_rgb fill_rgb fog feet_px_natural feet_px_common body_px_common "
        "fence_bottom_px_common fence_top_px_common")
POINTS = ("feet_px_natural","feet_px_common","body_px_common","fence_bottom_px_common","fence_top_px_common")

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

def reading(section,positions):
    return vector(section["where"],2,-100,100) and section["where"]==positions

def read_receipt(path, arm, layout, state_only):
    a=json.loads(bounded_file(path,8192).decode("utf-8"),
                 object_pairs_hook=unique_object,parse_constant=refuse_constant)
    fields(a,TOP)
    demand(declared(a["arm"],arm) and declared(a["profile"],layout)
           and declared(a["mode"],"state-only" if state_only else "native-post-draw"),"wrong case/render mode")
    dims=list(DIMS[layout])
    demand(vector(a["window"],2,1,1600) and a["window"]==dims
           and a["reduced"] is (layout=="wide"),"dimensions/motion mismatch")
    digest=a["png_sha256"]
    demand(declared(digest,"") if state_only else
           (type(digest) is str and bool(re.fullmatch(r"[a-f0-9]{64}",digest))),"bad image digest")
    expected_x,expected_z=(-18.30,13.45) if layout=="wide" else (-14.45,11.45)
    demand(scalar(a["panel_x"],expected_x-.001,expected_x+.001)
           and scalar(a["fixed_span_z"],expected_z-.001,expected_z+.001),"wrong fixed fence")
    g=a["gesture"]
    fields(g,GESTURE)
    xstart=a["panel_x"]+(-1.65 if layout=="wide" else 1.65)
    demand(integer(g["hold_60hz_frames"],60) and scalar(g["left_at_release_s"],.25,.25)
           and vector(g["start"],2,-100,100) and delta(g["start"],[xstart,expected_z])<.001
           and within(g["touch_px"],dims) and within(g["release_px"],dims)
           and abs(delta(g["touch_px"],g["release_px"])-68)<.01,"touch proof mismatch")
    c=a["common_pre_jump_camera"]
    fields(c,CAMERA)
    basis=c["basis_origin"]
    demand(type(basis) is list and len(basis)==4 and all(vector(row,3,-1.001,1.001) for row in basis[:3])
           and vector(basis[3],3,-100,100) and scalar(c["fov"],.1,179)
           and integer(c["projection"],0),"camera proof mismatch")
    demand(all(abs(math.hypot(*axis)-1)<.001 for axis in basis[:3])
           and all(abs(sum(x*y for x,y in zip(basis[i],basis[j])))<.001
                   for i in range(3) for j in range(i)),"non-orthonormal camera receipt")

    dusk,r,day=a["dusk"],a["reloaded"],a["dawn"]
    fields(dusk,DUSK); fields(r,RELOAD); fields(day,DAWN)
    blackout=0.0 if layout=="wide" else 1.65
    demand(vector(dusk["where"],2,-100,100) and reading(r,dusk["where"]) and reading(day,dusk["where"])
           and declared(dusk["phase"],"night") and declared(r["phase"],"night") and declared(day["phase"],"day")
           and integer(dusk["day"],6) and integer(r["day"],6) and integer(day["day"],7)
           and integer(dusk["energy"],0) and scalar(dusk["remaining_jump"],0,0)
           and integer(dusk["frame_after_release"],16) and scalar(day["day_clock"],1.499,1.501)
           and integer(day["night_ticks_20hz"],588 if layout=="wide" else 463)
           and scalar(dusk["blackout_left"],blackout,blackout)
           and scalar(r["blackout_left"],blackout,blackout)
           and scalar(day["blackout_left"],0,0) and day["visible"] is True,
           "not the natural dawn of a saved night")
    demand(all(v["blocked"] is (arm=="A") for v in (dusk,r,day)),"unexpected collision outcome")
    off=day["where"][0]-a["panel_x"]
    side=-1 if layout=="wide" else 1
    demand((abs(off)<.1899 if arm=="A" else .19<off*side<.42)
           and abs(day["where"][1]-expected_z)<.001,"wrong settling face")
    demand(vector(day["robot_world_node"],3,-100,100)
           and delta(day["robot_world_node"],[day["where"][0],.03,day["where"][1]])<.001
           and all(within(day[p],dims) for p in POINTS)
           and vector(day["sun_rgb"],3,0,1) and vector(day["fill_rgb"],3,0,1)
           and scalar(day["sun_energy"],.7,5) and scalar(day["ambient_energy"],0,4)
           and type(day["fog"]) is bool and integer(day["cash"],0)
           and integer(day["field_seed"],386914665),"wrong robot framing, daylight or fixture counters")
    return a

def compare(a,b,state_only):
    for key in ("profile","mode","window","reduced","panel_x","fixed_span_z","gesture","common_pre_jump_camera"):
        demand(a[key]==b[key],"A/B fixture, event, daylight mode or camera differs")
    for key in ("frame_after_release","phase","day","remaining_jump","blackout_left","energy"):
        demand(a["dusk"][key]==b["dusk"][key],"A/B sunset timing differs")
    for key in ("day_clock","night_ticks_20hz","sun_energy","ambient_energy","sun_rgb","fill_rgb","fog","field_seed",
                "cash","fence_bottom_px_common","fence_top_px_common"):
        demand(a["dawn"][key]==b["dawn"][key],"A/B game tick, field, lighting or wall differs")
    separation=delta(a["dawn"]["feet_px_common"],b["dawn"]["feet_px_common"])
    demand(10<separation<60,"camera no longer distinguishes the two in-world positions")
    if not state_only:
        demand(a["png_sha256"]!=b["png_sha256"],"duplicate A/B framebuffer")
    return round(separation,2)

def load_cases(group_dir,state_only=False):
    group_dir=plain_directory(group_dir)
    groups={f"{a}-{l}" for a in ("A","B") for l in DIMS}
    # Exact file whitelisting. Runtime temp/home data must live elsewhere.
    demand({p.name for p in group_dir.iterdir()}==groups,"unexpected raw case folder")
    receipts={}
    blobs={}
    for arm in ("A","B"):
        for layout,size in DIMS.items():
            key=f"{arm}-{layout}"
            p=plain_directory(group_dir/key)
            demand({f.name for f in p.iterdir()}==({"receipt.json"} if state_only else {"dawn.png","receipt.json"}),"unexpected raw file")
            a=checked(key,"RECEIPT_SCHEMA",read_receipt,p/"receipt.json",arm,layout,state_only)
            receipts[key]=a
            if not state_only:
                blobs[key+".png"]=checked(key,"PNG_ENVELOPE",png_bytes,p/"dawn.png",size,a["png_sha256"])
    demand(sum(map(len,blobs.values()))<=MAX_TOTAL,"framebuffer budget exceeded")
    distances={l:checked(l,"PAIR_RECEIPT",compare,receipts["A-"+l],receipts["B-"+l],state_only) for l in DIMS}
    return receipts,blobs,distances

def seal(job):
    job=plain_directory(job)
    receipts,blobs,distances=load_cases(job/"raw")
    out=job/"validated"
    demand(not out.exists() and not out.is_symlink(),"evidence destination not empty")
    out.mkdir(mode=0o700)
    for name,data in blobs.items():
        (out/name).write_bytes(data)
    (out/"receipts.json").write_text(json.dumps({
        "kind":"native-framebuffer-awaiting-independent-visual-judgment",
        "base_commit":"0907168e2a2c040916ec444f329c2ca4c07fb653",
        "base_tree":"058a986e71a1eb93af64142a1e85ea19e78e2042",
        "candidate_tree":"dfc451c4deb82b1cd57e346ced9063ba157e9afc",
        "projection_delta_px":distances,"receipts":receipts,
    },sort_keys=True,indent=2)+"\n")
    print("Validated four native root framebuffers and one allowlisted receipt file. Optical review is still required.")

if __name__=="__main__":
    try:
        if len(sys.argv)!=2:
            raise ValueError("wrong invocation")
        seal(Path(sys.argv[1]))
    except SealStatus as ex:
        raise SystemExit(f"Native proof rejected [{ex.scope}:{ex.kind}]")
    except ERRORS:
        raise SystemExit("Native proof rejected [JOB:LAYOUT_OR_OUTPUT]")
