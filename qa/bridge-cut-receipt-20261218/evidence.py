"""Validate and collect only known one-shot QA evidence; no images made here."""
import hashlib
import json
import math
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import zlib

BASE = "f379ec4ba8d6af1b370a462e4d5606b3bd78f7cb"
BLOBS_B = {"scripts/world.gd": "d905681c996c2c1a6922b1ae25c0e7d35f7d1b64",
           "scripts/island_view.gd": "07bc0e96dae01ea9313625fdc32594619c00fb5f"}
RES = {"wide": (1056, 594), "compact": (320, 568)}
TICK = 1 / 60
VERSION = "4.8-stable (official)"
PHOTOS = ["matched.png"] + [f"cut-{i:02}.png" for i in range(12)]
GROUPS = [f"{arm}-{layout}" for arm in "AB" for layout in RES]
MAX_PNG = 3 * 1024 * 1024
MAX_LOG = 128 * 1024


def demand(ok, reason):
    if not ok:
        raise ValueError(reason)


def read_file(path, limit):
    demand(path.is_file() and not path.is_symlink() and 0 < path.stat().st_size <= limit, f"Invalid size/type: {path.name}")
    return path.read_bytes()


def sha(buf):
    return hashlib.sha256(buf).hexdigest()


def blob(buf):
    return hashlib.sha1(b"blob " + str(len(buf)).encode() + b"\x00" + buf).hexdigest()


def inventory(repo, copy, arm, phase):
    current = subprocess.check_output(["git", "-C", repo, "ls-tree", "-rz", BASE])
    expected = {}
    for item in current.split(b"\0")[:-1]:
        info, raw = item.split(b"\t", 1)
        mode, kind, digest = info.decode().split()
        demand(mode in ("100644", "100755") and kind == "blob", "Nonregular source entry")
        expected[raw.decode()] = digest
    demand(len(expected) == 681, "Exact base revision expected")
    if arm == "B":
        expected.update(BLOBS_B)
    proof = Path(__file__).parent
    for name in ("verify_outer_cut.gd", "capture_outer_cut.gd"):
        expected[f"tools/{name}"] = blob((proof/name).read_bytes())
    actual = {}
    for root, dirs, files in os.walk(copy):
        for child in dirs.copy():
            p = Path(root)/child
            demand(not p.is_symlink(), "Unexpected project directory symlink")
            if p == copy/".godot":
                demand(phase == "after", "Stale cache before import")
                dirs.remove(child)
        for child in files:
            p = Path(root)/child
            rel = p.relative_to(copy).as_posix()
            demand(not p.is_symlink(), f"Unexpected symlink: {rel}")
            if rel not in expected:
                generated = phase == "after" and any(rel.endswith(ext) and rel[:-len(ext)] in expected for ext in (".uid", ".import"))
                demand(generated, f"Unexpected untracked source or asset: {rel}")
                continue
            data = p.read_bytes()
            demand(blob(data) == expected[rel], f"Unexpected source bytes: {rel}")
            actual[rel] = sha(data)
    demand(set(actual) == set(expected), "Missing expected source files")
    content = "".join(f"{actual[x]}  {x}\n" for x in sorted(actual))
    print(json.dumps({"base":BASE,"arm":arm,"tracked_count":len(actual),"sha256":sha(content.encode()),
        "changed_only_in_B":list(BLOBS_B),"world":actual["scripts/world.gd"],
        "island":actual["scripts/island_view.gd"],"probe":actual["tools/capture_outer_cut.gd"],
        "approved_witness":actual["tools/verify_outer_cut.gd"]},sort_keys=True))


def png(path, expected, digest):
    data = read_file(path, MAX_PNG)
    demand(sha(data) == digest and data.startswith(b"\x89PNG\r\n\x1a\n"), f"PNG digest/signature: {path.name}")
    pos, info, chunks, end = 8, None, [], False
    while pos < len(data):
        demand(pos + 12 <= len(data), f"PNG truncated: {path.name}")
        n, tag = struct.unpack(">I4s", data[pos:pos+8])
        demand(n <= len(data) - pos - 12, f"PNG truncated chunk: {path.name}")
        raw = data[pos+8:pos+8+n]
        want = struct.unpack(">I", data[pos+8+n:pos+n+12])[0]
        demand(zlib.crc32(tag + raw) == want, f"PNG CRC: {path.name}")
        if info is None:
            demand(tag == b"IHDR" and n == 13, f"PNG header: {path.name}")
            info = struct.unpack(">IIBBBBB", raw)
        if tag == b"IDAT":
            chunks.append(raw)
        pos += 12 + n
        if tag == b"IEND":
            end = n == 0 and pos == len(data)
            break
    demand(end and info[:2] == expected and info[2] == 8 and info[3] in (2,6) and info[4:] == (0,0,0), f"PNG native format/dimensions: {path.name}")
    stride = 1 + expected[0] * (4 if info[3] == 6 else 3)
    size = stride * expected[1]
    decoder = zlib.decompressobj()
    pixels = decoder.decompress(b"".join(chunks), size+1)
    demand(len(pixels) == size and decoder.eof and not decoder.unused_data and max(pixels[::stride]) <= 4, f"Invalid PNG rows: {path.name}")


def finite(seq):
    return all(type(x) in (int,float) and math.isfinite(x) for x in seq)


def validate_row(row, layout, name, ordinal):
    w,h = RES[layout]
    demand(row["file"] == name and row["ordinal"] == ordinal, "Frame ordinal and filename")
    demand(type(row["remote"]) is bool and type(row["visible"]) is bool, "Camera stage and geometry visibility")
    demand(finite([row["elapsed_s"],row["above_water_m"]]) and 0 < row["elapsed_s"] < 3, "Natural construction clock")
    pos, forward, fov = row["camera"]
    demand(len(pos)==len(forward)==3 and finite([*pos,*forward,fov]) and 25<fov<100 and abs(math.hypot(*forward)-1)<0.002, "Actual camera pose")
    demand(len(row["corners"])==4, "Four tread corners")
    margins, framed = [], []
    for y, (px,py), behind in row["corners"]:
        demand(finite([y,px,py]) and type(behind) is bool, "Finite projected mesh")
        margins.append(y)
        framed.append(6<=px<w-6 and 6<=py<h-6 and not behind)
    demand(sum(y>0 and row["visible"] for y in margins)==row["corners_clear"] and sum(framed)==row["corners_framed"] and abs(min(margins)-row["above_water_m"])<=0.001, "Rendered-corner metadata not consistent")
    (left,top),(right,bottom) = row["skip_bounds"]
    demand(finite([left,top,right,bottom]) and row["skip"] is True and 6<=left<right<=w-6 and 6<=top<bottom<=h-6, "Complete native Skip")
    if ordinal>=0:
        demand(row["remote"] and row["corners_framed"]==4, "Remote framed tread")
    return margins


def pair(raw, layout, state_only=False):
    mode = "headless-state-only" if state_only else "native-post-draw"
    groups = [raw/f"{arm}-{layout}" for arm in "AB"]
    demand(not any(path.is_symlink() for group in groups for path in (group, *group.parents)), "Unexpected capture directory symlink")
    records = [json.loads(read_file(p/"capture.json",MAX_LOG)) for p in groups]
    for index,(p,c) in enumerate(zip(groups,records)):
        demand(c["mode"]==mode and tuple(c["window"])==RES[layout] and c["layout"]==layout, "Native window and capture mode")
        demand(c["seed"]==20261218 and c["preset"]=="Fluidez" and c["gate"]==2 and c["step_rate"]==60 and c["engine"]==VERSION, "Same agreed engine, gate, seed and settings")
        demand(c["real_crossing"] is c["normal_return"] is True and c["cash_after"]==10 and abs(c["sea_y"]+.58)<=.002, "Real purchase, route, and verified waterline")
        receipt=c["purchase"]
        demand(all(type(receipt[k]) is int for k in ("cash_before","cash_after","fee","zone_after"))
               and receipt["cash_before"]-receipt["cash_after"]==receipt["fee"]>0
               and receipt["cash_after"]==10 and receipt["zone_after"]==c["gate"]
               and receipt["build_before"]==0 and receipt["build_after"]==3,
               "Actual synchronous purchase receipt")
        elapsed=c["first_observed_build_s"]
        demand(finite([elapsed]) and 0<=elapsed<c["matched"]["elapsed_s"],
               "First sampled build observation precedes the comparison window")
        demand(len(c["frames"])==12, "Missing first 12 cut frames")
        clock = [f["elapsed_s"] for f in c["frames"]]
        demand(all(abs(b-a-TICK)<.001 for a,b in zip(clock,clock[1:])), "Skipped or repeated simulated frame")
        for i,row in enumerate(c["frames"]):
            margins = validate_row(row,layout,f"cut-{i:02}.png",i)
            if index==1:
                demand(min(margins)>.035 and row["corners_clear"]==4, "Candidate cuts before reading the first tread")
        validate_row(c["matched"],layout,"matched.png",-1)
        due=c["old_due_s"]
        demand(0<due<3 and 0<=c["matched"]["elapsed_s"]-due<=TICK+.001, "First qualifying old-schedule tick")
        demand(c["matched"]["remote"] is (index==0), "Matched frame must be A remote / B near")
        if index==0:
            demand(c["frames"][0]["corners_clear"]==0 and c["frames"][0]["above_water_m"]<0, "Baseline bug must reproduce in first cut")
            demand(abs(c["matched"]["elapsed_s"]-clock[0])<.001 and c["matched"]["camera"]==c["frames"][0]["camera"], "A must show the very first old cut")
        else:
            demand(clock[0]>c["matched"]["elapsed_s"], "Candidate starts after the old cut")
        if not state_only:
            for row in [c["matched"],*c["frames"]]:
                png(p/row["file"], RES[layout], row["png_sha256"])
            demand(len({f["png_sha256"] for f in c["frames"]})==12, "Duplicated rendered frames")
            if index==0:
                demand(c["matched"]["png_sha256"]==c["frames"][0]["png_sha256"], "A matched image must be the identical captured frame")
    a,b=records
    demand(a["purchase"]==b["purchase"], "A/B complete synchronous receipts differ")
    demand(a["seed_sha256"]==b["seed_sha256"] and len(a["seed_sha256"])==64 and all(x in "0123456789abcdef" for x in a["seed_sha256"]), "Synthetic input save does not match")
    demand(abs(a["matched"]["elapsed_s"]-b["matched"]["elapsed_s"])<=TICK+.001 and abs(a["old_due_s"]-b["old_due_s"])<.001, "A/B matched event is not on the same simulated tick")
    ap,bp=a["matched"]["camera"][0],b["matched"]["camera"][0]
    demand(math.dist(ap,bp)>2, "Matched images do not represent opposite camera shots")
    if not state_only:
        demand(a["matched"]["png_sha256"]!=b["matched"]["png_sha256"], "Matched A/B pictures are identical")
    return {"layout":layout, "mode":mode, "route":"natural touch/purchase, natural finish and live crossed",
        "A": a["frames"][0]["elapsed_s"], "B": b["frames"][0]["elapsed_s"],"matched":a["matched"]["elapsed_s"]}


def bounded_trace(source, group):
    # Failure proof is reconstructed from fixed typed fields. It contains no
    # paths, filenames, hashes of saves, dumps, arbitrary strings or PNG bytes.
    data=json.loads(read_file(source,MAX_LOG))
    _,layout=group.split("-",1)
    demand(data["mode"]=="native-post-draw" and data["layout"]==layout
           and tuple(data["window"])==RES[layout], "Trace capture shape")
    receipt=data["purchase"]
    fields=("cash_before","cash_after","fee","build_before","build_after","zone_after")
    demand(finite(receipt[k] for k in fields) and all(0<=receipt[k]<=10_000_000 for k in fields), "Receipt trace numbers")
    rows=data["frames"]
    demand(isinstance(rows,list) and len(rows)==12, "Trace frame count")
    clock=[row["elapsed_s"] for row in rows]
    metrics=[data["first_observed_build_s"],data["old_due_s"],data["matched"]["elapsed_s"],*clock]
    demand(finite(metrics) and all(0<=v<=3 for v in metrics), "Trace clocks")
    return {"scope":"unvalidated diagnostics; not visual proof", "layout":layout,
            "window":RES[layout],"purchase":{k:receipt[k] for k in fields},
            "first_observed_build_s":metrics[0],"old_due_s":metrics[1],"matched_elapsed_s":metrics[2],
            "elapsed_s_by_first_remote_ordinal":clock}


def collect(job):
    dst = job/"evidence"
    demand(dst.is_dir() and not dst.is_symlink(), "Expected bounded evidence directory")
    for name in ("provenance.txt","engine.log","dependencies.log","pilot.log",
                 "source-A.json","source-B.json","import-A.log","import-B.log",
                 *(f"render-{g}.log" for g in GROUPS)):
        p=job/name
        if p.is_file() and not p.is_symlink():
            with p.open("rb") as stream:
                stream.seek(max(0, p.stat().st_size-MAX_LOG))
                (dst/name).write_bytes(stream.read(MAX_LOG))
    if not (dst/"validated-native").is_dir():
        for group in GROUPS:
            p=job/"raw"/group/"capture.json"
            if not any(path.is_symlink() for path in (p, *p.parents)) and p.is_file():
                try:
                    details=bounded_trace(p,group)
                except (ValueError,TypeError,KeyError,AttributeError,OverflowError,OSError):
                    continue
                (dst/f"trace-{group}.json").write_text(json.dumps(details,sort_keys=True)+"\n")



def main():
    command=sys.argv[1]
    if command=="inventory":
        return inventory(Path(sys.argv[2]),Path(sys.argv[3]),sys.argv[4],sys.argv[5])
    job=Path(sys.argv[2])
    if command=="collect":
        return collect(job)
    demand(command in ("seal","state-only"), "Unknown command")
    state_only=(command=="state-only")
    raw = job if state_only else job/"raw"
    reports=[pair(raw,o,state_only) for o in RES]
    if state_only:
        print(json.dumps(reports,sort_keys=True))
        return
    # Only this sealed publication step is allowed to copy PNGs into the artifact.
    staging=job/"sealed"
    staging.mkdir(mode=0o700)
    for g in GROUPS:
        (staging/g).mkdir()
        for name in ["capture.json",*PHOTOS]:
            shutil.copyfile(raw/g/name,staging/g/name)
    report={"scope":"Software-rendered native Godot game pixels, not FPS or device performance",
            "requires_human_visual_review":True,"pairs":reports}
    (staging/"validation.json").write_text(json.dumps(report,sort_keys=True,indent=2)+"\n")
    paths=sorted(p for p in staging.rglob("*") if p.is_file())
    (staging/"sha256.txt").write_text("".join(f"{sha(p.read_bytes())}  {p.relative_to(staging)}\n" for p in paths))
    staging.rename(job/"evidence"/"validated-native")


if __name__=="__main__":
    main()
