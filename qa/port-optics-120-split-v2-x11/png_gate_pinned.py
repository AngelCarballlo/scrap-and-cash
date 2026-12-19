"""Offline gate for exactly four sealed captures; never sends or renders anything."""
import hashlib
import json
import re
import struct
import sys
import zlib
from pathlib import Path

BASE = "78368d6a4d4f804b3e33fa2aeb51399337830a6d"
SIZES = {"H": (768,432), "V": (390,844)}
PROOF_LIMIT = 8_388_608
MARKS = {"loader": (101,181), "biome_3": (15,115), "port": (65,101)}
SHA = {
    "A":"53e2cd5f8de05e962e199d3c7a1d7545ce2715202d027b82993389fc3eca91c0",
    "B":"f6140b6db477e20106295c754f71a27677c26adb1987cd5c4458f29a150dd207",
}
CASES = {f"{v}-{o}" for v in SHA for o in SIZES}
EXPECTED = {f"{scene}-{tick:03}.png": (scene,tick) for scene,ticks in MARKS.items() for tick in ticks}
HEX = re.compile(r"[0-9a-f]{64}")
SIGNATURE = b"\x89PNG\r\n\x1a\n"

def need(ok, explanation):
    if not ok:
        raise ValueError(explanation)

def plain_file(path):
    need(path.is_file() and not path.is_symlink(), "Nonregular or linked output")
    return path

def exact_keys(obj, keys, label):
    need(isinstance(obj,dict) and set(obj)==set(keys.split()), f"Unexpected fields in {label}")

def pairs_once(pairs):
    out = {}
    for key,value in pairs:
        need(key not in out, "Duplicate JSON property")
        out[key]=value
    return out

def check_pixels(compressed,w,h,color):
    bpp=3 if color==2 else 4
    row_size=w*bpp
    stride=row_size+1
    expected=stride*h
    decoder=zlib.decompressobj()
    try:
        # One sentinel byte detects overflow without an unbounded flush.
        decoded=decoder.decompress(compressed,expected+1)
    except zlib.error as exc:
        raise ValueError("Invalid PNG zlib stream") from exc
    need(len(decoded)==expected and decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail,
         "PNG scanline length or zlib terminator does not match")
    need(all(mode<=4 for mode in decoded[::stride]),"Invalid PNG row filter")
    previous=bytearray(row_size)
    first=None
    for y in range(5*h//6):
        offset=y*stride
        mode=decoded[offset]
        row=bytearray(decoded[offset+1:offset+stride])
        if mode==1:
            for i in range(bpp,row_size):
                row[i]=(row[i]+row[i-bpp])&255
        elif mode==2:
            row=bytearray((a+b)&255 for a,b in zip(row,previous))
        elif mode==3:
            for i in range(row_size):
                left=row[i-bpp] if i>=bpp else 0
                row[i]=(row[i]+((left+previous[i])//2))&255
        elif mode==4:
            for i in range(row_size):
                left=row[i-bpp] if i>=bpp else 0
                above=previous[i]
                diagonal=previous[i-bpp] if i>=bpp else 0
                da,db,dc=abs(above-diagonal),abs(left-diagonal),abs(left+above-2*diagonal)
                predictor=left if da<=db and da<=dc else (above if db<=dc else diagonal)
                row[i]=(row[i]+predictor)&255
        previous=row
        if y<h//6:
            continue
        # Central picture, not edge UI; no minimum brightness or color spread.
        for i in range((w//6)*bpp,(5*w//6)*bpp,bpp):
            rgb=tuple(row[i:i+3])
            if bpp==4 and row[i+3]!=255:
                rgb=tuple(c*row[i+3]//255 for c in rgb)
            if first is None:
                first=rgb
            elif rgb!=first:
                return
    raise ValueError("Uniform PNG picture (black, flat, or invisible central pixels)")

def png_bytes(path,expected_size):
    path = plain_file(path)
    need(path.stat().st_size <= 8_388_608,"Oversized PNG")
    raw = path.read_bytes()
    need(raw.startswith(SIGNATURE), "Invalid PNG signature")
    cursor = len(SIGNATURE)
    seen = set()
    compressed = bytearray()
    while cursor < len(raw):
        need(cursor+12<=len(raw), "Truncated PNG chunk")
        length,kind=struct.unpack_from(">I4s",raw,cursor)
        end=cursor+12+length
        need(end<=len(raw),"Truncated PNG data")
        payload=raw[cursor+8:end-4]
        need(zlib.crc32(kind+payload)==struct.unpack_from(">I",raw,end-4)[0],"Invalid PNG CRC")
        if not seen:
            need(kind==b"IHDR" and length==13,"Missing PNG dimensions")
            w,h,depth,color,comp,filt,interlace=struct.unpack(">IIBBBBB",payload)
            need((w,h)==expected_size and depth==8 and color in (2,6) and comp==filt==interlace==0,"Image dimensions or RGB encoding do not match")
        elif kind==b"IDAT":
            compressed.extend(payload)
        elif kind==b"IEND":
            need(length==0 and end==len(raw),"Trailing PNG data")
        else:
            safe={b"sRGB":1,b"gAMA":4,b"cHRM":32,b"pHYs":9,b"sBIT":3 if color==2 else 4}
            need(kind in safe and length==safe.get(kind) and kind not in seen and b"IDAT" not in seen,
                 "Unexpected metadata in PNG")
        seen.add(kind)
        cursor=end
    need(b"IEND" in seen and compressed,"Incomplete PNG")
    check_pixels(compressed,w,h,color)
    return raw

def read_case(root,case):
    p=root/case
    need(p.is_dir() and not p.is_symlink(),"Missing or linked variant folder")
    need({f.name for f in p.iterdir()}==set(EXPECTED)|{"receipt.json"},"Unexpected receipt folder contents")
    src=plain_file(p/"receipt.json")
    need(src.stat().st_size<=6144,"Oversized receipt")
    record=json.loads(src.read_text(encoding="utf-8"), object_pairs_hook=pairs_once)
    variant,orientation=case.split("-")
    size=SIZES[orientation]
    exact_keys(record,"schema base variant orientation size cinema_sha256 checks frames","receipt")
    need((record["schema"],record["base"],record["variant"],record["orientation"],record["size"],record["cinema_sha256"])==
         ("hitos-ab/1",BASE,variant,orientation,list(size),SHA[variant]),"Mismatch of variant, size or product bytes")
    need(type(record["size"]) is list and all(type(v) is int for v in record["size"]),"Invalid size types")
    checks=record["checks"]
    exact_keys(checks,"natural skip reduced","checks")
    need(all(type(v) is int for v in checks.values()) and checks=={"natural":3,"skip":3,"reduced":3 if orientation=="V" else 0},"Missing functional checks")
    need(isinstance(record["frames"],list) and len(record["frames"])==len(EXPECTED),"Missing or extra frame records")
    frames={}
    for frame in record["frames"]:
        exact_keys(frame,"file scene tick camera pose fixture sha256","frame")
        name=frame["file"]
        need(isinstance(name,str) and name in EXPECTED and name not in frames,"Unknown/duplicate name")
        need(type(frame["tick"]) is int and (frame["scene"],frame["tick"])==EXPECTED[name] and frame["camera"]=="lens","Wrong named shot, tick or lens")
        need(all(isinstance(frame[k],str) and HEX.fullmatch(frame[k]) for k in ("pose","fixture","sha256")),"Invalid digest")
        need(hashlib.sha256(png_bytes(p/name,size)).hexdigest()==frame["sha256"],"PNG differs from receipt")
        frames[name]=frame
    return frames

def verify(root):
    need(root.is_dir() and not root.is_symlink(),"Not a receipt root")
    need({p.name for p in root.iterdir()}==CASES,"Expected exactly A-H, A-V, B-H, B-V")
    total = 0
    for case in CASES:
        folder=root/case
        need(folder.is_dir() and not folder.is_symlink(),"Missing or linked variant folder")
        need({f.name for f in folder.iterdir()}==set(EXPECTED)|{"receipt.json"},"Unexpected receipt folder contents")
        for file in folder.iterdir():
            total+=plain_file(file).stat().st_size
    need(total<=PROOF_LIMIT,"Combined proof exceeds 8 MiB")
    for orientation in SIZES:
        before=read_case(root,f"A-{orientation}")
        after=read_case(root,f"B-{orientation}")
        for name,(scene,tick) in EXPECTED.items():
            a,b=before[name],after[name]
            need(a["fixture"]==b["fixture"],"A/B fixture mismatch")
            unchanged = (scene=="loader" and tick==101) or (orientation=="H" and scene!="loader")
            need((a["pose"]==b["pose"])==unchanged,"Pose control mismatch")
            if not unchanged:
                need(a["sha256"]!=b["sha256"],"Reframed scene reuses same image")

if __name__=="__main__":
    if len(sys.argv)!=2:
        raise SystemExit("usage: pair.py /path/to/receipts")
    try:
        verify(Path(sys.argv[1]))
    except (ValueError,OSError) as exc:
        raise SystemExit(f"PAIR FAIL: {exc}")
    print("PAIR PASS: 24 PNG, 4 receipts, matched ticks and controlled poses; visual QA still needed")
