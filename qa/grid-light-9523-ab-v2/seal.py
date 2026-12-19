"""Offline-only seal for Grid native proof. Checks bytes and context, not optics."""
import hashlib
import json
import math
import sys
from pathlib import Path

from png_gate_pinned import HEX, exact_keys, need, pairs_once, plain_file, png_bytes

BASE = "95231dad552a4c74461027918794de42a076472f"
TREE = "292952767a2887f4190fa1d82962746bc1b52ade"
VERSION = "4.8.stable.official.6b1d9928d"
SHA = {
    "A":"edf10367ec88ba1cdd228e96c09208d2b1871bd02da813fe5692cbece5da3a45",
    "B":"0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb",
}
SIZES = {"H":(768,432),"V":(390,844)}
MARKS = (104,193,265)
CASES = {f"{arm}-{side}" for arm in SHA for side in SIZES}
LIMIT = 6 * 1024 * 1024
NAMES = {f"grid-{tick:03}.png" for tick in MARKS} | {"receipt.json"}


def no_constants(text):
    raise ValueError(f"Unexpected JSON numeric token: {text}")


def parse_case(root,case):
    arm, side = case.split("-")
    size = SIZES[side]
    path = root/case
    src = plain_file(path/"receipt.json")
    need(src.stat().st_size <= 4096,"Oversize receipt")
    data = json.loads(src.read_text(encoding="utf-8"), object_pairs_hook=pairs_once,
                      parse_constant=no_constants)
    exact_keys(data,"schema base tree godot renderer variant orientation size cinema_sha256 hz checks frames","receipt")
    expected = ("grid-native/1",BASE,TREE,VERSION,"gl_compatibility",arm,side,list(size),SHA[arm],24)
    fields = "schema base tree godot renderer variant orientation size cinema_sha256 hz".split()
    need(tuple(data[k] for k in fields)==expected,"Wrong source, engine, viewport, case or clock")
    need(type(data["hz"]) is int and all(type(v) is int for v in data["size"]),"Wrong viewport/clock types")
    checks = data["checks"]
    exact_keys(checks,"natural reduced_route reduced_no_flash skip","checks")
    reduced = case=="B-V"
    need(all(type(v) is bool for v in checks.values()) and
         checks=={"natural":True,"reduced_route":reduced,"reduced_no_flash":reduced,"skip":reduced},
         "Missing or unexpected functional coverage")
    need(type(data["frames"]) is list and len(data["frames"])==len(MARKS),"Wrong frame list size")
    for frame,tick in zip(data["frames"],MARKS):
        exact_keys(frame,"file tick camera pose state exposure arc_visible flash_energy rim rim_energy sha256","frame")
        filename = f"grid-{tick:03}.png"
        need(type(frame["tick"]) is int and (frame["file"],frame["tick"],frame["camera"])==(filename,tick,"lens"),
             "Wrong filename, order, tick or lens")
        need(all(type(frame[k]) is str and HEX.fullmatch(frame[k]) for k in ("pose","state","exposure","sha256")),
             "Invalid digest")
        need(type(frame["arc_visible"]) is bool and
             all(type(frame[k]) in (int,float) and math.isfinite(frame[k]) for k in ("flash_energy","rim_energy")),
             "Invalid light trace")
        if tick==104:
            time=tick/24.
            need(frame["arc_visible"] and abs(frame["flash_energy"]-(2.+.55*math.sin(time*9.)))<.001,
                 "Normal dramatic arc differs at control tick")
            need(frame["rim"]=="99dfff" and abs(frame["rim_energy"]-(1.+1.8*math.exp(-3.*(time-4.3))))<.001,
                 "Normal arc fill differs at control tick")
        else:
            need((frame["rim"]=="99dfff" and abs(frame["rim_energy"]-1.)<.001) if arm=="A" else
                 (frame["rim"]=="ffce89" and abs(frame["rim_energy"]-.84)<.001),"Wrong fill for distribution or chest")
        need(hashlib.sha256(png_bytes(path/filename,size)).hexdigest()==frame["sha256"],"PNG differs from receipt")
    return data["frames"]


def verify(root):
    need(root.is_dir() and not root.is_symlink() and {p.name for p in root.iterdir()}==CASES,
         "Expected exactly A-H, A-V, B-H, B-V")
    total = 0
    for case in sorted(CASES):
        path = root/case
        need(path.is_dir() and not path.is_symlink() and {p.name for p in path.iterdir()}==NAMES,
             "Unexpected proof folder entries")
        for file in path.iterdir():
            total += plain_file(file).stat().st_size
    need(total<=LIMIT,"Proof exceeds 6 MiB")
    parsed = {case:parse_case(root,case) for case in sorted(CASES)}
    identical = []
    for side in SIZES:
        for a,b in zip(parsed[f"A-{side}"],parsed[f"B-{side}"]):
            tick = a["tick"]
            need(all(a[k]==b[k] for k in ("pose","state","exposure")),"A/B lens, synthetic state or exposure differ")
            need(a["arc_visible"]==b["arc_visible"] and abs(a["flash_energy"]-b["flash_energy"])<.001,
                 "Normal district arc/light differs")
            if a["sha256"]==b["sha256"]:
                identical.append(f"{side}:{tick}")
    return identical


if __name__=="__main__":
    if len(sys.argv)!=2:
        raise SystemExit("usage: seal.py /path/to/proof")
    try:
        identical = verify(Path(sys.argv[1]))
    except (OSError,ValueError) as exc:
        raise SystemExit(f"GRID SEAL FAIL: {exc}")
    print("GRID SEAL PASS: 12 native PNGs, 4 receipts, matched context; visual review still required")
    print("Byte-identical A/B PNG pairs:",",".join(identical) or "none")
