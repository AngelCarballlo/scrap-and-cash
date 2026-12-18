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

DIMS = {"compact": (320, 568)}
MAX_PNG = 1_500_000
MAX_TOTAL = 1_600_000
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

CASES={"06-core":(11,22,0,2048)}
FIELDS=set("cache size sim_tick phase_ticks mask_before mask saved_mask cash_before cash camera fov robot chest prize shown chest_visible prize_visible effect title icon badge sha256".split())
MATCH=FIELDS-{"effect","title","icon","badge","sha256"}

def receipt(path,arm,layout,state_only=False):
    a=json.loads(bounded_file(path,8192))
    demand(type(a)==dict and set(a)=={"arm","layout","mode","fixture","frames"},"wrong receipt fields")
    demand((a["arm"],a["layout"],a["mode"],a["fixture"]) ==
           (arm,layout,"state-only" if state_only else "native-post-draw","stock-post-ore-minigame"),"wrong fixture")
    demand(type(a["frames"])==dict and a["frames"].keys()==CASES.keys(),"wrong frames")
    for name,row in a["frames"].items():
        cache,phase,start,end=CASES[name]
        demand(type(row)==dict and row.keys()==FIELDS,"wrong frame schema")
        demand((row["cache"],row["size"],row["phase_ticks"])==(cache,list(DIMS[layout]),phase),"wrong instant or viewport")
        demand(type(row["sim_tick"]) is int and row["sim_tick"]==(161 if name=="06-core" else 228),"invalid tick")
        demand((row["mask_before"],row["mask"],row["saved_mask"])==(start,end,end),"no real award or incorrect save")
        demand(type(row["cash"]) is int and 0<=row["cash"]==row["cash_before"]<100000,"unexpected payment")
        for key,length in (("camera",12),("robot",2),("chest",3),("prize",3),("fov",1)):
            demand(numbers([row[key]] if length==1 else row[key],length),"non-finite geometry")
        demand(row["shown"] is True and row["chest_visible"] is True and row["prize_visible"] is True,"prize or receipt not visible")
        expected_title,expected_effect={
           "06-core":("Pinza de caudal","Extracción con pinza +15%"),
           "08-field-core":("Servomotor ligero","Velocidad a pie +0,60 m/s"),
        }[name]
        demand(isinstance(row["effect"],str) and 1<=len(row["effect"])<=200,"missing label")
        demand(isinstance(row["title"],str) and isinstance(row["badge"],str),"incorrect title")
        if arm=="B":
            demand(row["title"]==expected_title and row["effect"]==expected_effect and row["icon"] is True
                and row["badge"]==("PLANO" if cache==11 else ""),"candidate title/effect/icon mismatch")
        else:
            demand(row["title"]==row["badge"]=="" and row["icon"] is False,"control has a candidate card")
        demand(isinstance(row["sha256"],str) and (row["sha256"]=="" if state_only else bool(re.fullmatch(r"[a-f0-9]{64}",row["sha256"]))),"bad digest")
    return a

def compare(a,b):
    for frame in CASES:
        left,right=(x["frames"][frame] for x in (a,b))
        demand(all(left[k]==right[k] for k in MATCH),"A/B camera, phase or award differs")

BASE="f95a21cdeee7328b4ed931aeac31d73ef58d86f4"
NEW="0931fd4bde4b3413ad4f5f294f3a43607e8aa292"

def seal(job,historical_path):
    job=plain_directory(job)
    raw=plain_directory(job/"raw")
    demand({p.name for p in raw.iterdir()}=={"B-compact"},"unexpected raw case")
    path=plain_directory(raw/"B-compact")
    demand({p.name for p in path.iterdir()}=={"06-core.png","receipt.json"},"unexpected raw output")
    fresh=receipt(path/"receipt.json","B","compact")
    historical=json.loads(bounded_file(historical_path,4096))
    demand(historical["artifact_id"]==17213344235 and set(historical)=={
        "acquisition","archive_sha256","artifact_id","original_receipts_sha256","original_case"},"wrong historical provenance")
    before=historical["original_case"]
    after=fresh["frames"]["06-core"]
    # The sole intended delta is layout pixels. The two genuine frames must
    # agree exactly on every observable field including badge, effect and title.
    demand(before.keys()==after.keys() and all(before[key]==after[key] for key in FIELDS-{"sha256"}),"historical frame, camera or grant mismatch")
    demand(re.fullmatch(r"[a-f0-9]{64}",before["sha256"]) and before["sha256"]!=after["sha256"],"not a fresh corrected framebuffer")
    image=png_bytes(path/"06-core.png",DIMS["compact"],after["sha256"])
    proof=dict(fresh,base=BASE,candidate_tree=NEW,historical_artifact_id=historical["artifact_id"],
               historical_frame_sha256=before["sha256"],historical_receipts_sha256=historical["original_receipts_sha256"])
    encoded=(json.dumps(proof,ensure_ascii=False,indent=2,sort_keys=True)+"\n").encode()
    demand(len(image)+len(encoded)<=MAX_TOTAL,"single-frame evidence budget")
    out=job/"validated"
    demand(not out.exists() and not out.is_symlink(),"existing output")
    out.mkdir(mode=0o700)
    (out/"B-compact-06-core.png").write_bytes(image)
    (out/"receipt.json").write_bytes(encoded)
    print("One sealed native frame, matching historical camera/phase/grant; optics remain for judge.")

if __name__=="__main__":
    try:
        if len(sys.argv)!=3:
            raise ValueError("wrong invocation")
        seal(Path(sys.argv[1]),Path(sys.argv[2]))
    except (OSError,ValueError,TypeError,KeyError,struct.error,zlib.error):
        raise SystemExit("Native proof rejected (missing, invalid or mismatched allowlisted evidence)")
