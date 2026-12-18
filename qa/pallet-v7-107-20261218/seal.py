"""Seal only six known native framebuffers and one numeric receipt. No runner data."""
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

BASE = "54ad1a72c18d08035503b83a520311cbbc8084ad"
BASE_TREE = "dfc451c4deb82b1cd57e346ced9063ba157e9afc"
CANDIDATE = "1190b6a32c76594d6df80586898af8aec0d12e77"
CASES = {
    "A-wide": ("h-A-old",),
    "B-wide": ("h-B-old", "h-B-intact", "h-B-open"),
    "B-compact": ("v-B-intact", "v-B-open"),
}
W, V = (1056,594), (320,568)
LIMIT = {W: 3_200_000, V: 1_200_000}
TOTAL_BYTES = 15_200_000
# An unfiltered 1056x594 RGBA buffer is ~2.51 MB; even 4 KiB
# chunks for the full file cap use < 800 IDAT chunks. Allow 1024
# (vs about 307 for an 8 KiB similarly sized normal encoder stream)
# without allowing thousands of pathologically tiny chunks.
IDAT_LIMIT = 1024
SIG = b"\x89PNG\r\n\x1a\n"
SHA_RE = re.compile(r"[0-9a-f]{64}")
TOP = "schema id mode window seed day day_clock phase motion_reduced actor camera light pallet world_sha256 png_sha256"

class Rejected(ValueError):
    def __init__(self, status):
        self.status = status

def ok(test, status):
    if not test:
        raise Rejected(status)

def integer(value, expected):
    return type(value) is int and value == expected

def scalar(value, low, high):
    return type(value) in (int,float) and low <= value <= high

def vec(value, length, low, high):
    return type(value) is list and len(value) == length and all(scalar(v,low,high) for v in value)

def near(a, b, tol=.002):
    return len(a) == len(b) and math.dist(a,b) < tol

def digest(value):
    return type(value) is str and SHA_RE.fullmatch(value) is not None

def exact(a, keys):
    ok(type(a) is dict and set(a) == set(keys.split()), "JSON_SCHEMA")

def plain(path):
    full = Path(os.path.abspath(path))
    for node in (full, *full.parents):
        ok(stat.S_ISDIR(node.lstat().st_mode),"FILE_TYPE")
    return full

def bounded(path, limit):
    parent = plain(path.parent)
    desc = os.open(parent/path.name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with os.fdopen(desc, "rb") as f:
        meta = os.fstat(f.fileno())
        ok(stat.S_ISREG(meta.st_mode) and meta.st_nlink == 1, "FILE_TYPE")
        ok(0 < meta.st_size <= limit, "BYTE_BUDGET")
        data = f.read(limit+1)
        ok(len(data) == meta.st_size <= limit, "BYTE_BUDGET")
        return data

def files_only(path, names):
    ok({f.name for f in plain(path).iterdir()} == set(names), "FILE_ALLOWLIST")

def unique_object(items):
    output = {}
    for key,value in items:
        ok(key not in output,"JSON_SCHEMA")
        output[key] = value
    return output

def reject_special(_):
    raise Rejected("JSON_SCHEMA")

def dims_for(case):
    return W if case.startswith("h-") else V

def read_receipt(path, case):
    a = json.loads(bounded(path,4096).decode("utf-8"),
                   object_pairs_hook=unique_object,parse_constant=reject_special)
    exact(a,TOP)
    dims = dims_for(case)
    old = case.endswith("-old")
    legacy = case == "h-A-old"
    opened = case.endswith("-open")
    position = (-20.,-38.68) if old else (-25.68,-46.17)
    pallet_position = (-20.,-40.) if legacy else (-25.68,-47.)
    origin = (-18.35,12.4,-29.28) if old else (-24.03,12.4,-36.77)
    basis = [(0.984658,0.,-.174496),(-.125219,.696456,-.70659),(.121529,.7176,.685771)]
    ok(integer(a["schema"],1) and a["id"] == case and a["mode"] == "native-post-draw"
       and type(a["window"]) is list and len(a["window"]) == 2
       and all(integer(v,w) for v,w in zip(a["window"],dims))
       and integer(a["seed"],61374) and integer(a["day"],6)
       and scalar(a["day_clock"],0.,0.) and a["phase"] == "day" and a["motion_reduced"] is False
       and digest(a["png_sha256"]) and digest(a["world_sha256"]),"JSON_SCHEMA")
    ok(vec(a["actor"],2,-100,100) and near(a["actor"],position),"SCENE_MISMATCH")
    c = a["camera"]
    exact(c,"basis origin fov projection")
    ok(vec(c["origin"],3,-100,100) and near(c["origin"],origin)
       and type(c["basis"]) is list and len(c["basis"]) == 3
       and all(vec(v,3,-1.001,1.001) and near(v,ref) for v,ref in zip(c["basis"],basis))
       and scalar(c["fov"],25,85) and integer(c["projection"],0),"CAMERA_MISMATCH")
    light = a["light"]
    exact(light,"sun ambient sun_rgb fill_rgb fog")
    ok(scalar(light["sun"],0.05,6) and scalar(light["ambient"],0,6)
       and vec(light["sun_rgb"],3,0,1.001) and vec(light["fill_rgb"],3,0,1.001)
       and type(light["fog"]) is bool,"LIGHT_MISMATCH")
    p = a["pallet"]
    exact(p,"position visible cleared event_frames target_px")
    ok(vec(p["position"],2,-100,100) and near(p["position"],pallet_position)
       and type(p["visible"]) is bool and p["visible"] is not opened
       and integer(p["cleared"],16 if opened else 0)
       and integer(p["event_frames"],38 if opened else 0)
       and vec(p["target_px"],2,0,max(dims))
       and all(0 <= px < dim for px,dim in zip(p["target_px"],dims)),"SCENE_MISMATCH")
    return a

def paeth(a, b, c):
    p = a+b-c
    da, db, dc = abs(p-a),abs(p-b),abs(p-c)
    return a if da <= db and da <= dc else b if db <= dc else c

def pixels_digest(raw, stride, channels, height):
    previous = bytearray(stride-1)
    output = hashlib.sha256()
    for line in range(height):
        offset = line*stride
        f = raw[offset]
        out = bytearray(raw[offset+1:offset+stride])
        if f == 1:
            for i in range(channels,len(out)):
                out[i]=(out[i]+out[i-channels])&255
        elif f == 2:
            out=bytearray((x+y)&255 for x,y in zip(out,previous))
        elif f in (3,4):
            for i in range(len(out)):
                a = out[i-channels] if i >= channels else 0
                b = previous[i]
                c = previous[i-channels] if i >= channels else 0
                out[i]=(out[i]+((a+b)//2 if f==3 else paeth(a,b,c)))&255
        output.update(out)
        previous=out
    return output.hexdigest()

def validate_png(path, dims, expected):
    data = bounded(path,LIMIT[dims])
    ok(len(data) >= 4096 and data[:8] == SIG and hashlib.sha256(data).hexdigest() == expected,"PNG_SIGNATURE_OR_DIGEST")
    cursor, count, idats = 8, 0, 0
    stride, channels = 0, 0
    encoded = bytearray()
    while cursor <= len(data)-12:
        count += 1
        size, chunk = struct.unpack_from(">I4s",data,cursor)
        end = cursor+8+size
        ok(end+4 <= len(data) and count <= IDAT_LIMIT+3,"PNG_CHUNK_LIMIT")
        body = data[cursor+8:end]
        ok(zlib.crc32(chunk+body) == struct.unpack_from(">I",data,end)[0],"PNG_CRC")
        if count == 1:
            ok(chunk == b"IHDR" and size == 13,"PNG_STRUCTURE")
            w,h,depth,kind,compression,filter_,interlace=struct.unpack(">IIBBBBB",body)
            ok((w,h)==dims and depth==8 and kind in (2,6) and compression==filter_==interlace==0,"PNG_FORMAT")
            channels = 4 if kind == 6 else 3
            stride = 1+w*channels
        elif chunk == b"sRGB":
            ok(count == 2 and not encoded and size == 1 and body[0] in range(4),"PNG_STRUCTURE")
        elif chunk == b"IDAT":
            idats += 1
            ok(size > 0 and idats <= IDAT_LIMIT,"PNG_CHUNK_LIMIT")
            encoded.extend(body)
        elif chunk == b"IEND":
            ok(size == 0 and end+4 == len(data) and bool(encoded) and stride > 0,"PNG_STRUCTURE")
            decoder = zlib.decompressobj()
            raw = decoder.decompress(encoded,stride*dims[1]+1)
            ok(decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail
               and len(raw)==stride*dims[1] and max(raw[::stride])<=4
               and len(set(raw))>=24,"PNG_FRAME")
            return data,pixels_digest(raw,stride,channels,dims[1])
        else:
            raise Rejected("PNG_CHUNK_NOT_ALLOWED")
        cursor=end+4
    raise Rejected("PNG_STRUCTURE")

def pairing(a,b,px1,px2):
    ok(all(a[k] == b[k] for k in ("window","seed","day","day_clock","phase","actor","motion_reduced",
                                  "world_sha256","camera","light")),
       "PAIR_SCENE_OR_CAMERA")
    ok(near(a["pallet"]["target_px"],b["pallet"]["target_px"],.05),"PAIR_PROJECTION")
    ok(px1 != px2,"PAIR_IDENTICAL_PIXELS")

BUILTIN_ERRORS = (OSError,ValueError,TypeError,KeyError,OverflowError,RecursionError,struct.error,zlib.error)

def seal(folder):
    job = plain(folder)
    raw = job/"raw"
    files_only(raw,CASES)
    status = "JOB"
    cases, frames, pixels = {},{},{}
    try:
        for group,ids in CASES.items():
            status = group
            dest = raw/group
            files_only(dest, (case+ext for case in ids for ext in (".json",".png")))
            for case in ids:
                status = case
                receipt = read_receipt(dest/(case+".json"),case)
                blob,decoded = validate_png(dest/(case+".png"),dims_for(case),receipt["png_sha256"])
                cases[case],frames[case],pixels[case] = receipt,blob,decoded
        status = "JOB"
        ok(sum(len(b) for b in frames.values()) <= TOTAL_BYTES,"BYTE_BUDGET")
        ok(len({c["world_sha256"] for c in cases.values()})==1,"WORLD_MISMATCH")
        for a,b in (("h-A-old","h-B-old"),("h-B-intact","h-B-open"),("v-B-intact","v-B-open")):
            status = a
            pairing(cases[a],cases[b],pixels[a],pixels[b])
        status = "JOB"
        out=job/"validated"
        out.mkdir(mode=0o700,exist_ok=False)
        for case,blob in frames.items():
            with (out/(case+".png")).open("xb") as f:
                f.write(blob)
        with (out/"receipts.json").open("x",encoding="utf-8") as f:
            json.dump({"kind":"native-framebuffer-awaiting-independent-visual-judgment",
                       "base_commit":BASE,"base_tree":BASE_TREE,"candidate_tree":CANDIDATE,
                       "cases":cases},f,ensure_ascii=True,sort_keys=True,allow_nan=False)
            f.write("\n")
    except Rejected as ex:
        # scope and status only come from hard-coded allowlists, never raw values.
        raise SystemExit(f"PALLET_QA_REJECT {status} {ex.status}") from None
    except BUILTIN_ERRORS:
        raise SystemExit(f"PALLET_QA_REJECT {status} INVALID_ENVELOPE") from None
    print("PALLET_QA_SEALED awaiting-independent-visual-review")

if __name__ == "__main__":
    try:
        ok(len(sys.argv)==2,"INVOCATION")
        seal(Path(sys.argv[1]))
    except (Rejected,*BUILTIN_ERRORS):
        raise SystemExit("PALLET_QA_REJECT JOB INVALID_ENVELOPE") from None
