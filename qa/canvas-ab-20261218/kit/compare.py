#!/usr/bin/env python3
"""Describe verified paired frame samples; no performance claim from a pilot."""
import argparse
import hashlib
import json
import math
import os
import re
import stat
from pathlib import Path
import struct
import zlib
from statistics import median
import tempfile

PHASES = ("day_idle", "night_idle", "active", "cleanup", "night_after")
QUIET = ("day_idle", "night_idle")
ARMS = {
    "A": "3d7b8ba318d46fe60101dca4066c134dd49b5e56",
    "B": "facac9a67ba8594a79e6fa52682b8c3084dc18b7",
}
SEED = "546fa7adee51090b256e46764cc3262b1f224624779a3a919d50939b50d31925"
METADATA = ("orientation", "window", "seed_sha256", "preset", "godot",
            "renderer", "gpu", "refresh_hz", "vsync", "max_fps", "warmup_s")
WORK = ("enemy_index", "enemy_kind", "hp_before", "hp_after", "energy_spent", "phase_after")
ORDER = (("0-A", "A"), ("1-B", "B"), ("2-B", "B"), ("3-A", "A"))
MAIN = "scripts/main.gd"
MAIN_SHA256 = {
    "A": "f687485699e3f9c062f38949895daa00480da214992c26a660024df35eefda98",
    "B": "6d9c08d3457dcf7b5700b8d8c438973b23075736e370bf3df3e04c74d37aeb44",
}
FIXTURE_SHA256 = {
    "tools/perf_route_fixture.gd": "e1d035b626590bb7a6e2168584dab6fcac1f816626904cf2f42da06e0dc45d22",
    "tools/verify_perf_night.gd": "fa0ec901357ed764462d29177184823c0796ed4308d217860271620b96d6d6df",
    "tools/verify_perf_routes.gd": "32576bf520cbd33bcff38af6cf7c66bc1d9a2867843e06da9a1342ded23bcd56",
    "tools/bench_combat_canvas_ab.gd": "dc6247a349f09109c7dccd540a1d67b782ea21b1b197d81fe30d793b4e153795",
}
SOURCE_STAGES = ("exported","A-before","B-before","A-after","B-after")
PHOTO_WINDOWS = {"day_idle":(-.001,.001),"active":(-.001,.055),
                 "cleanup":(-.001,.001),"night_after":(.119,.176)}


def snapshot_source(root):
    """Fingerprint every regular file outside the root's generated .godot directory."""
    if root.is_symlink() or not root.is_dir():
        raise ValueError(f"{root}: not a private project directory")
    records={}
    for folder,dirs,files in os.walk(root,followlinks=False):
        at=Path(folder)
        for directory in dirs:
            if (at/directory).is_symlink():
                raise ValueError(f"{at/directory}: directory link in the source")
        if at==root and ".godot" in dirs:
            dirs.remove(".godot")
        for name in files:
            path=at/name
            attrs=path.lstat()
            if not stat.S_ISREG(attrs.st_mode) or attrs.st_nlink!=1:
                raise ValueError(f"{path}: non-regular or linked source file")
            rel=path.relative_to(root).as_posix()
            with path.open("rb") as source:
                sha=hashlib.file_digest(source,"sha256").hexdigest()
            info={"sha256":sha,"bytes":attrs.st_size,"mode":stat.S_IMODE(attrs.st_mode)}
            if rel.endswith((".gd.uid",".gdshader.uid",".gdshaderinc.uid")) and attrs.st_size<64:
                if re.fullmatch(rb"uid://[a-z0-9]{1,14}\n?",path.read_bytes()):
                    info["generated"]="uid"
            elif rel.endswith(".import") and attrs.st_size<65536:
                data=path.read_bytes()
                if all(section in data.splitlines() for section in (b"[remap]",b"[deps]",
                          ("source_file="+json.dumps("res://"+rel.removesuffix(".import"),ensure_ascii=False)).encode())):
                    info["generated"]="import"
            records[rel]=info
    return records


def verify_sources(stages,main_sha,fixture_sha):
    exported,a,b,after_a,after_b=(stages[k] for k in SOURCE_STAGES)
    if MAIN not in exported or exported[MAIN]["sha256"]!=main_sha["A"]:
        raise ValueError("Unexpected baseline main source in Git export")
    if set(exported)&set(fixture_sha):
        raise ValueError("The exact fixture/measurement files must not replace exported source")
    for arm, before in (("A",a),("B",b)):
        if set(before)!=set(exported)|set(fixture_sha):
            raise ValueError(f"{arm}: source path set changed outside the listed QA additions")
        for name,item in exported.items():
            present=before[name]
            same=(present==item) if name!=MAIN or arm=="A" else (
                  present["sha256"]==main_sha["B"] and present["mode"]==item["mode"])
            if not same:
                raise ValueError(f"{arm}: source differs unexpectedly after staging: {name}")
        for name,sha in fixture_sha.items():
            if before[name]["sha256"]!=sha or a[name]!=b[name]:
                raise ValueError(f"{arm}: QA/fixture byte or mode mismatch: {name}")
    sidecars={}
    for arm,before,after in (("A",a,after_a),("B",b,after_b)):
        for name,item in before.items():
            if after.get(name)!=item:
                raise ValueError(f"{arm}: import changed or removed an existing source file: {name}")
        extras={name:item for name,item in after.items() if name not in before}
        for name,item in extras.items():
            uid=(item.get("generated")=="uid" and name.endswith((".gd.uid",".gdshader.uid",".gdshaderinc.uid"))
                 and name.removesuffix(".uid") in before)
            importer=(item.get("generated")=="import" and name.endswith(".import") and
                      name.removesuffix(".import") in before)
            if not (uid or importer):
                raise ValueError(f"{arm}: import created an unexpected file: {name}")
        sidecars[arm]=extras
    if set(sidecars["A"])!=set(sidecars["B"]):
        raise ValueError("Import generated different sidecar names in A and B")
    for name,item in sidecars["A"].items():
        other=sidecars["B"][name]
        if (item.get("generated")!=other.get("generated") or item["mode"]!=other["mode"] or
                item["generated"]=="import" and item!=other):
            raise ValueError(f"Import generated divergent companion metadata: {name}")
    return {"unchanged_exported_paths":len(exported)-1,
            "verified_fixture_paths":sorted(fixture_sha),"generated_sidecars":sorted(sidecars["A"]),
            "only_source_difference":MAIN}


def source_evidence(output):
    folder=output/"source-manifests"
    stages={}
    sums={}
    for stage in SOURCE_STAGES:
        path=folder/(stage+".json")
        if path.is_symlink():
            raise ValueError(f"{path}: unexpected manifest link")
        raw=path.read_bytes()
        sums[stage]=hashlib.sha256(raw).hexdigest()
        stages[stage]=json.loads(raw)
    result=verify_sources(stages,MAIN_SHA256,FIXTURE_SHA256)
    result["manifest_sha256"]=sums
    return result


def numeric(value):
    return type(value) in (float,int) and math.isfinite(value)


def vector(value, n):
    return isinstance(value,list) and len(value)==n and all(map(numeric,value))



def percentile(values, p):
    s = sorted(values)
    return s[max(0, math.ceil(len(s) * p) - 1)]


def stats(values):
    if not values:
        return None
    tail = sorted(values, reverse=True)[:max(1, math.ceil(.01 * len(values)))]
    return dict(n=len(values), median_ms=median(values), p95_ms=percentile(values, .95),
                p99_ms=percentile(values, .99), one_percent_low=1000 * len(tail) / sum(tail))


def cadence(samples, refresh):
    """Conservative cap suspicion, not an assurance of untethered timing."""
    values = samples["day_idle"] + samples["night_idle"] + samples["night_after"]
    if len(values) < 30:
        return {"status": "insufficient_to_check"}
    hawks = [60., 90., 120., 144., 165., 240.]
    if isinstance(refresh, (int, float)) and 20 < refresh < 500:
        hawks.append(float(refresh))
    for hz in hawks:
        period = 1000. / hz
        if median(values) < period * .9:
            continue
        def close(ms):
            n = max(1, round(ms / period))
            return abs(ms - n * period) <= max(.12, period * .017)
        fraction = sum(map(close, values)) / len(values)
        if fraction >= .85:
            return {"status": "suspected_cap", "possible_hz": hz, "fraction": fraction}
    return {"status": "no_common_cap_detected"}


def native_png(path, size):
    if path.is_symlink() or path.stat().st_size>32*1024*1024:
        raise ValueError(f"{path}: unsafe or oversized PNG")
    data=path.read_bytes()
    if data[:8]!=b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path}: invalid PNG signature")
    pos=8
    stride=0
    idat=[]
    finished=False
    while pos+12<=len(data):
        length,kind=struct.unpack_from(">I4s",data,pos)
        stop=pos+8+length
        if stop+4>len(data):
            raise ValueError(f"{path}: truncated PNG")
        payload=data[pos+8:stop]
        checksum,=struct.unpack_from(">I",data,stop)
        if zlib.crc32(kind+payload)!=checksum:
            raise ValueError(f"{path}: corrupt PNG chunk")
        if pos==8 and kind!=b"IHDR":
            raise ValueError(f"{path}: missing first PNG header")
        if kind==b"IHDR":
            if pos!=8 or length!=13:
                raise ValueError(f"{path}: invalid PNG header")
            w,h,depth,color,compression,filter_,interlace=struct.unpack(">IIBBBBB",payload)
            if [w,h]!=size or depth!=8 or color not in (2,6) or any((compression,filter_,interlace)):
                raise ValueError(f"{path}: wrong native dimensions or unsupported PNG pixel encoding")
            stride=1+w*(3 if color==2 else 4)
        elif kind==b"IDAT":
            idat.append(payload)
        elif kind==b"IEND":
            finished=length==0 and stop+4==len(data)
            break
        pos=stop+4
    if not finished or not idat or not stride:
        raise ValueError(f"{path}: incomplete PNG")
    expected=stride*size[1]
    decoder=zlib.decompressobj()
    raw=decoder.decompress(b"".join(idat),expected+1)
    if len(raw)!=expected or not decoder.eof or decoder.unused_data or any(n>4 for n in raw[::stride]):
        raise ValueError(f"{path}: invalid or incomplete PNG pixel stream")
    return hashlib.sha256(data).hexdigest()


def validate_photos(folder, raw):
    phases={"day_idle","active","cleanup","night_after"}
    photos=raw["photos"]
    if set(photos)!=phases or {f.stem for f in folder.glob("*.png")}!=phases:
        raise ValueError(f"{folder}: exactly four named native images are required")
    evidence={}
    for phase in sorted(phases):
        info=photos[phase]
        path=folder/(phase+".png")
        sha=native_png(path,raw["window"])
        stamp=info["watch_s"]
        if (info["size"]!=raw["window"] or info["sha256"]!=sha or
                type(stamp) not in (float,int) or not math.isfinite(stamp) or stamp<0 or
                info["phase"]!=("day" if phase=="day_idle" else "night") or
                type(info["blade"]) is not bool or info["blade"]!=(phase=="active")):
            raise ValueError(f"{folder}: mismatched pixel hash or stage metadata: {phase}")
        anchor_time = 0. if phase=="day_idle" else raw["impact_s"] if phase=="active" else raw["clear_s"]
        relative=info["offset_s"]
        low,high=PHOTO_WINDOWS[phase]
        if not numeric(relative) or abs(relative-(stamp-anchor_time))>.001 or not low<=relative<=high or (
                phase=="active" and stamp>raw["clear_s"]+.001):
            raise ValueError(f"{folder}: image is not from its nominal moment: {phase}")
        cam,subject=info["camera"],info["anchor"]
        if (cam["projection"]!=1 or
                not numeric(cam["lens"]) or cam["lens"]<=0 or not vector(cam["position"],3) or
                not isinstance(cam["axes"],list) or len(cam["axes"])!=3 or
                not all(vector(a,3) and abs(math.hypot(*a)-1.)<.003 for a in cam["axes"]) or
                subject["kind"]!=("robot" if phase=="day_idle" else raw["enemy_kind"]) or
                not isinstance(subject["state"],str) or not subject["state"] or
                not vector(subject["world"],3) or not vector(subject["pixel"],2) or not numeric(subject["yaw"]) or
                not all(0<=px<extent for px,extent in zip(subject["pixel"],raw["window"]))):
            raise ValueError(f"{folder}: missing or invalid camera or projected real subject: {phase}")
        evidence[phase]={**info,"file":path.name}
    if evidence["night_after"]["watch_s"]<evidence["cleanup"]["watch_s"]:
        raise ValueError(f"{folder}: captured cleanup order is reversed")
    return evidence


def paired_photos(a,b):
    for phase in PHOTO_WINDOWS:
        x,y=(row["validated_photos"][phase] for row in (a,b))
        if abs(x["offset_s"]-y["offset_s"])>.05:
            raise ValueError(f"A/B image offsets diverge: {phase}")
        c,d=x["camera"],y["camera"]
        if (c["projection"]!=d["projection"] or abs(c["lens"]-d["lens"])>.01 or
                math.dist(c["position"],d["position"])>.01 or
                any(math.dist(q,r)>.003 for q,r in zip(c["axes"],d["axes"]))):
            raise ValueError(f"A/B image framing diverges: {phase}")
        u,v=x["anchor"],y["anchor"]
        if (u["kind"]!=v["kind"] or u["state"]!=v["state"] or
                math.dist(u["world"],v["world"])>.24 or math.dist(u["pixel"],v["pixel"])>8. or
                abs(math.remainder(u["yaw"]-v["yaw"],math.tau))>.18):
            raise ValueError(f"A/B image subject pose or projection diverges: {phase}")


def load_run(folder, arm, orientation, mode="timing"):
    raw=json.loads((folder/"run.json").read_text())
    if (folder/"source-main.txt").read_text().strip()!=ARMS[arm]:
        raise ValueError(f"{folder}: unexpected production hash for arm {arm}")
    size=[390,844] if orientation=="portrait" else [1056,594]
    if (raw["schema"]!=2 or raw["failed"] or raw["mode"]!=mode or
            raw["orientation"]!=orientation or raw["window"]!=size or raw["preset"]!="quality" or
            raw["renderer"]!="gl_compatibility" or raw["seed_sha256"]!=SEED or
            raw["phase_after"]!="night" or raw["hp_before"]!=3 or raw["hp_after"]!=1 or
            raw["energy_spent"]!=5 or raw["max_fps"]!=0 or raw["vsync"]!=0 or raw["warmup_s"]<1):
        raise ValueError(f"{folder}: timing, workload, preset, window or VSync/cap mismatch")
    for field in ("impact_s","clear_s"):
        if type(raw[field]) not in (int,float) or not math.isfinite(raw[field]) or raw[field]<=0:
            raise ValueError(f"{folder}: invalid simulation timestamp {field}")
    if raw["clear_s"]<=raw["impact_s"]:
        raise ValueError(f"{folder}: invalid effect life")
    if set(raw["samples_ms"])!=set(PHASES):
        raise ValueError(f"{folder}: missing or unknown timing phase")
    for phase,seq in raw["samples_ms"].items():
        if not isinstance(seq,list) or (mode=="timing" and not seq) or (mode=="capture" and seq) or any(
                type(x) not in (int,float) or not math.isfinite(x) or x<=0 for x in seq):
            raise ValueError(f"{folder}: invalid phase data {phase}")
    draws=raw["native_draws"]
    if draws["active"]<1 or draws["cleanup"]!=1:
        raise ValueError(f"{folder}: active canvas draw or first clear missing")
    if arm=="B" and max(draws[p] for p in ("day_idle","night_idle","night_after"))!=0:
        raise ValueError(f"{folder}: optimized canvas unexpectedly redraws during idle")
    if mode=="timing":
        if raw["photos"] or list(folder.glob("*.png")):
            raise ValueError(f"{folder}: timing run contained captures")
        raw["cap_check"]=cadence(raw["samples_ms"],raw["refresh_hz"])
    else:
        raw["validated_photos"]=validate_photos(folder,raw)
    return raw


def paired(a, b):
    if any(a[k] != b[k] for k in METADATA + WORK):
        raise ValueError("A/B metadata or gameplay workload mismatch")
    if abs(a["impact_s"]-b["impact_s"]) > .067 or abs(
            (a["clear_s"]-a["impact_s"])-(b["clear_s"]-b["impact_s"])) > .067:
        raise ValueError("A/B simulation timing mismatch")
    return a, b


def phase_description(blocks, phase):
    rows=[]
    for block in blocks:
        comparisons=[{"A":stats(a["samples_ms"][phase]),"B":stats(b["samples_ms"][phase])}
                     for a,b in block]
        deltas=[x["A"]["median_ms"]-x["B"]["median_ms"] for x in comparisons]
        rows.append({"within_block_comparisons":comparisons,
                     "single_block_median_delta_ms":median(deltas)})
    runs=[v for row in rows for v in row["within_block_comparisons"]]
    return {"role":"cleanup transient" if phase=="cleanup" else "descriptive only",
            "samples_per_arm":{arm:sum(x[arm]["n"] for x in runs) for arm in ARMS},
            "median_of_block_deltas_ms":median(row["single_block_median_delta_ms"] for row in rows),
            "blocks":rows}


def compare(directory):
    results={}
    for orientation in ("portrait","wide"):
        blocks=[]
        checks=[]
        directories=sorted((directory/"timing"/orientation).glob("block-*"))
        if not directories:
            raise ValueError(f"Missing ABBA block for {orientation}")
        anchor=None
        last=None
        for block in directories:
            rows=[load_run(block/name,arm,orientation) for name,arm in ORDER]
            for row in rows:
                if anchor is None:
                    anchor=row
                paired(anchor,row)
            blocks.append((paired(rows[0],rows[1]),paired(rows[3],rows[2])))
            checks.extend(row["cap_check"] for row in rows)
            last=rows
        captures={arm:load_run(directory/"capture"/orientation/arm,arm,orientation,"capture") for arm in ARMS}
        paired(captures["A"],captures["B"])
        paired_photos(captures["A"],captures["B"])
        paired(last[0],captures["A"])
        paired(captures["B"],last[1])
        results[orientation]={"independent_block_units":len(blocks),
                              "cap_checks":checks,
                              "phases":{phase:phase_description(blocks,phase) for phase in PHASES},
                              "capture_evidence":{arm:captures[arm]["validated_photos"] for arm in ARMS}}
    return {"conclusion":"SMOKE_ONLY","performance_gain_evaluated":False,
            "scope":"Executed paths and PNG/state provenance; not pixel equivalence, gain or device FPS.",
            "orientations":results}

def selftest():
    assert abs(stats(list(range(1,201)))["one_percent_low"]-1000/199.5)<1e-8
    assert stats([1,2,3,4,50])["p95_ms"]==50
    assert cadence({k:[1000/60]*40 for k in PHASES},60)["status"]=="suspected_cap"
    def stub_png(size):
        w,h=size
        def chunk(name,payload):
            body=name+payload
            return struct.pack(">I",len(payload))+body+struct.pack(">I",zlib.crc32(body))
        raw=(b"\0"+b"\x77"*(w*3))*h
        return (b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))+
                chunk(b"IDAT",zlib.compress(raw))+chunk(b"IEND",b""))
    def write(folder,orientation,arm,mode):
        folder.mkdir(parents=True)
        size=[390,844] if orientation=="portrait" else [1056,594]
        samples={p:[8.21+((i*71)%57)*.173 for i in range(60)] for p in PHASES}
        samples["cleanup"]=[10.5]
        samples["active"]=[11.1,10.8,11.3]
        draw={p:0 for p in PHASES}
        draw.update(active=4,cleanup=1)
        photos={}
        if mode=="capture":
            samples={p:[] for p in PHASES}
            data=stub_png(size)
            for phase,t in (("day_idle",0),("active",3.06),("cleanup",3.23),("night_after",3.35)):
                (folder/(phase+".png")).write_bytes(data)
                day=phase=="day_idle"
                anchor=0. if day else 3.03 if phase=="active" else 3.23
                photos[phase]=dict(size=size,sha256=hashlib.sha256(data).hexdigest(),watch_s=t,
                                   blade=phase=="active",phase="day" if day else "night",offset_s=t-anchor,
                                   camera=dict(projection=1,lens=30,position=[0,5,4],
                                               axes=[[1,0,0],[0,1,0],[0,0,1]]),
                                   anchor=dict(kind="robot" if day else "runner", state="idle",
                                               world=[1,0,1],pixel=[120,300],yaw=.2))
        row=dict(schema=2,failed=False,mode=mode,orientation=orientation,preset="quality",
                 window=size,seed_sha256=SEED,godot="synthetic",renderer="gl_compatibility",gpu="synthetic",
                 refresh_hz=60.,vsync=0,max_fps=0,warmup_s=3.,samples_ms=samples,native_draws=draw,
                 photos=photos,enemy_index=0,enemy_kind="runner",hp_before=3,hp_after=1,energy_spent=5,
                 phase_after="night",impact_s=3.03,clear_s=3.23)
        (folder/"run.json").write_text(json.dumps(row))
        (folder/"source-main.txt").write_text(ARMS[arm])
    def reject(root,reason=None):
        try:
            compare(root)
        except ValueError as e:
            assert reason is None or reason in str(e), str(e)
        else:
            raise AssertionError("Invalid fixture or capture was accepted")
    with tempfile.TemporaryDirectory() as tmp:
        base=Path(tmp)
        for orientation in ("portrait","wide"):
            for name,arm in ORDER:
                write(base/"timing"/orientation/"block-01"/name,orientation,arm,"timing")
            for arm in ARMS:
                write(base/"capture"/orientation/arm,orientation,arm,"capture")
        result=compare(base)
        assert result["conclusion"]=="SMOKE_ONLY" and not result["performance_gain_evaluated"]
        for orientation in ("portrait","wide"):
            assert result["orientations"][orientation]["independent_block_units"]==1
            assert len(result["orientations"][orientation]["capture_evidence"]["B"])==4
        timing=base/"timing"/"wide"/"block-01"/"1-B"/"run.json"
        original=timing.read_text()
        row=json.loads(original)
        row["hp_after"]=2
        timing.write_text(json.dumps(row))
        reject(base)
        timing.write_text(original)
        capture=base/"capture"/"wide"/"B"
        png=capture/"active.png"
        data=png.read_bytes()
        png.write_bytes(stub_png([390,844]))
        reject(base)
        png.write_bytes(data)
        info=capture/"run.json"
        original=info.read_text()
        row=json.loads(original)
        row["photos"]["active"]["sha256"]="0"*64
        info.write_text(json.dumps(row))
        reject(base)
        info.write_text(original)
        # Exact same valid pixels; the rejects must come from provenance, not PNG corruption.
        for phase,key,value,reason in (
            ("night_after","stamp",9.0,"nominal moment"),
            ("night_after","stamp",3.403,"image offsets diverge"),
            ("active","camera",-1.0,"image framing diverges"),
            ("active","projected",20.0,"subject pose or projection diverges"),
            ("active","pose","strike","subject pose or projection diverges"),
        ):
            row=json.loads(original)
            shot=row["photos"][phase]
            if key=="stamp":
                shot["watch_s"]=value
                shot["offset_s"]=value-row["clear_s"]
            elif key=="camera":
                shot["camera"]["position"][0]=value
            elif key=="pose":
                shot["anchor"]["state"]=value
            else:
                shot["anchor"]["pixel"][0]+=value
            info.write_text(json.dumps(row))
            reject(base,reason)
        info.write_text(original)
        png.write_bytes(data[:-1])
        reject(base)
    print("SYNTHETIC validator only: tails, cadence, ABBA, gameplay, PNG integrity, late/unequal offsets, changed camera/anchor/pose PASS")


def source_selftest():
    from shutil import copytree
    with tempfile.TemporaryDirectory() as tmp:
        base=Path(tmp)
        exported=base/"export"
        (exported/"scripts").mkdir(parents=True)
        (exported/MAIN).write_bytes(b"baseline")
        (exported/"scripts/world.gd").write_bytes(b"same world")
        (exported/"asset.svg").write_bytes(b"same asset")
        a,b=(copytree(exported,base/arm) for arm in ("A","B"))
        qa_names=list(FIXTURE_SHA256)
        for root in (a,b):
            (root/"tools").mkdir()
            for name in qa_names:
                (root/name).write_text(name)
        (b/MAIN).write_bytes(b"only this source may differ")
        stages={"exported":snapshot_source(exported),"A-before":snapshot_source(a),"B-before":snapshot_source(b)}
        main_sha={arm:stages[arm+"-before"][MAIN]["sha256"] for arm in ARMS}
        fixture_sha={name:stages["A-before"][name]["sha256"] for name in qa_names}
        for arm, root in (("A",a),("B",b)):
            (root/".godot").mkdir()
            (root/".godot"/"cache").write_text(arm)
            (root/"scripts/world.gd.uid").write_text("uid://synthetic"+arm.lower()+"\n")
            (root/"asset.svg.import").write_text('[remap]\n[deps]\nsource_file="res://asset.svg"\n')
        def check():
            stages.update({"A-after":snapshot_source(a),"B-after":snapshot_source(b)})
            return verify_sources(stages,main_sha,fixture_sha)
        assert len(check()["generated_sidecars"])==2
        for path,data,reason in (
            (b/"scripts/world.gd",b"mutated non-main source","changed or removed"),
            (b/qa_names[0],b"mutated fixture","changed or removed"),
            (a/"asset.svg",None,"changed or removed"),
            (a/"unknown.cfg",b"injected file","unexpected file"),
            (a/"scripts/absent.gd.uid",b"uid://validshape\n","unexpected file"),
            (a/"scripts/world.gd.uid",b"invalid uid data","unexpected file"),
            (b/"scripts/world.gd.uid",None,"different sidecar names"),
            (b/"asset.svg.import",b'[remap]\n[deps]\nsource_file="res://asset.svg"\nmutated=yes\n',"divergent"),
        ):
            original=path.read_bytes() if path.exists() else None
            if data is None:
                path.unlink()
            else:
                path.write_bytes(data)
            try:
                check()
            except ValueError as e:
                assert reason in str(e), str(e)
            else:
                raise AssertionError(f"Import mutation was accepted: {path}")
            if original is None:
                path.unlink()
            else:
                path.write_bytes(original)
        (b/"scripts/world.gd").write_bytes(b"only change outside main before import")
        stages["B-before"]["scripts/world.gd"]=snapshot_source(b)["scripts/world.gd"]
        try:
            check()
        except ValueError as e:
            assert "differs unexpectedly after staging" in str(e)
        else:
            raise AssertionError("Different staged source was accepted")
    print("SYNTHETIC source provenance only: full A/B SHA/mode inventories, .godot cache and recognized additions, non-main/fixture modification, removal, new source and sidecar mismatches PASS")


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("output_dir",type=Path,nargs="?")
    parser.add_argument("--selftest",action="store_true")
    parser.add_argument("--source-selftest",action="store_true")
    parser.add_argument("--source-snapshot",type=Path)
    parser.add_argument("--check-source",action="store_true")
    args=parser.parse_args()
    if args.selftest:
        selftest()
    elif args.source_selftest:
        source_selftest()
    elif args.source_snapshot is not None:
        print(json.dumps(snapshot_source(args.source_snapshot),sort_keys=True,indent=2))
    else:
        if args.output_dir is None:
            parser.error("Provide the output directory containing timing, capture and source manifests.")
        evidence=source_evidence(args.output_dir)
        print(json.dumps(evidence if args.check_source else {**compare(args.output_dir),"source_evidence":evidence},indent=2))
