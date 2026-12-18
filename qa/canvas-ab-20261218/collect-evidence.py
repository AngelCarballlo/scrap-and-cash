#!/usr/bin/env python3
"""Collect only this private synthetic-workload job's bounded public QA outputs."""
import hashlib
import json
from pathlib import Path
import stat
import sys

MIB = 1 << 20
BUDGET = 60 * MIB
ORIENTATIONS = ("portrait", "wide")
SLOTS = ("0-A", "1-B", "2-B", "3-A")
ARMS = ("A", "B")
PHOTOS = ("day_idle", "active", "cleanup", "night_after")


def is_local_regular(root, path):
    return (path.is_file() and not any(p.is_symlink() for p in (path, *path.parents)
                                      if p == root or root in p.parents)
            and path.stat().st_nlink==1 and stat.S_ISREG(path.stat().st_mode))


def collect(job):
    if job.is_symlink() or not job.is_dir():
        raise ValueError("Missing or linked isolated QA job path")
    evidence=job/"evidence"
    if evidence.is_symlink() or not evidence.is_dir():
        raise ValueError("Missing or linked evidence directory")
    validated=job/"raw/validated-smoke.json"
    ok=False
    if is_local_regular(job,validated) and validated.stat().st_size<=4*MIB:
        report=json.loads(validated.read_bytes())
        ok=(report.get("conclusion")=="SMOKE_ONLY" and report.get("performance_gain_evaluated") is False
            and set(report.get("orientations",{}))==set(ORIENTATIONS))
    files=["provenance.txt","pilot.log","dependencies.log","engine.log","raw/environment.txt",
           "raw/import-A.log","raw/import-B.log"]
    if ok:
        files.append("raw/validated-smoke.json")
    files.extend(f"raw/source-manifests/{name}.json" for name in (
                 "exported","A-before","B-before","A-after","B-after","A-final","B-final"))
    want_photos=set()
    for orientation in ORIENTATIONS:
        for slot in SLOTS:
            prefix=f"raw/timing/{orientation}/block-01/{slot}/"
            files.extend(prefix+n for n in ("run.log","run.json","source-main.txt"))
        for arm in ARMS:
            prefix=f"raw/capture/{orientation}/{arm}/"
            files.extend(prefix+n for n in ("run.log","run.json","source-main.txt"))
            want_photos.update(prefix+f+".png" for f in PHOTOS)
    if ok:
        files.extend(sorted(want_photos))
    copied={}
    truncated=[]
    missing=[]
    total=0
    for name in files:
        src=job/name
        if not is_local_regular(job,src):
            missing.append(name)
            continue
        size=src.stat().st_size
        tail=name.endswith(".log")
        cap=512*1024 if tail else 4*MIB
        count=min(size,cap) if tail else size
        if count>cap or total+count>BUDGET:
            missing.append(name)
            continue
        if tail and size>cap:
            truncated.append(name)
        with src.open("rb") as f:
            if tail and size>cap:
                f.seek(-cap,2)
            payload=f.read(cap+1)
        if len(payload)!=count:
            raise ValueError("QA output changed while collecting bounded evidence")
        # No checkout, save, environment dumps, home directories or caches are exported.
        if tail:
            payload=payload.replace(str(job).encode(),b"<qa-job>")
        target=evidence/name
        target.parent.mkdir(parents=True,exist_ok=True)
        with target.open("xb") as f:
            f.write(payload)
        copied[name]={"size":len(payload),"sha256":hashlib.sha256(payload).hexdigest()}
        total+=count
    manifest=(want_photos|{f"raw/source-manifests/{stage}.json" for stage in (
                           "exported","A-before","B-before","A-after","B-after","A-final","B-final")}
              | {"raw/validated-smoke.json"})
    full=ok and not (manifest-set(copied))
    selection={"state":"SMOKE_ONLY" if full else "INCOMPLETE_EVIDENCE",
               "device_performance_measured":False,"gain_evaluated":False,"copied":copied,
               "missing_or_refused_in_allowlist":missing,"tail_truncated":truncated,
               "scope":"Synthetic gameplay fixture on the CI software renderer only."}
    with (evidence/"artifact-inventory.json").open("x") as f:
        json.dump(selection,f,indent=2)
        f.write("\n")
    return 1 if ok and not full else 0


if __name__=="__main__":
    if len(sys.argv)!=2:
        raise SystemExit("Pass the private job directory")
    raise SystemExit(collect(Path(sys.argv[1])))
