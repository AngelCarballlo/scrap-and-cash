"""Private import/receipt guards for the night-only transport. No renderer here."""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import re
import stat
import subprocess
from zipfile import ZIP_DEFLATED, ZipFile

import verify_checkout as source
import verify_stills as stills

HERE=Path(__file__).resolve().parent
LIMIT=5*1024**2
B_TREE="ae5b4f74252e1efb32ece3bea85f7417f3c0c001"

def need(ok,msg):
    if not ok:
        raise ValueError(msg)

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def directory(path,label):
    need(stat.S_ISDIR(path.lstat().st_mode),label)
    return path.resolve(strict=True)

def regular(path,root,label):
    meta=path.lstat()
    need(stat.S_ISREG(meta.st_mode) and meta.st_nlink==1 and path.resolve(strict=True).is_relative_to(root),label)

def inventory(stage,arm):
    # Check every cache path before following it; hash actual resource imports
    # and UID state, but omit transient shader-cache bytes from the fingerprint.
    project=directory(stage,"project must be a real directory")
    godot=stage/".godot"
    cache=directory(godot,"cache root must be a real directory")
    imported=directory(godot/"imported","imported root must be a real directory")
    need(cache.is_relative_to(project) and imported.is_relative_to(cache),"import directory escapes stage")
    pending=[godot]
    imported_files=[]
    while pending:
        for p in pending.pop().iterdir():
            if stat.S_ISDIR(p.lstat().st_mode):
                need(directory(p,"unexpected cache directory").is_relative_to(cache),"cache directory escapes stage")
                pending.append(p)
                continue
            regular(p,cache,"cache descendant is linked, aliased or special")
            need(p.suffix!=".gdc","unexpected compiled script")
            if p.resolve().is_relative_to(imported):
                imported_files.append(p)
    need(bool(imported_files),"missing imported assets")
    assets=imported_files+[godot/"global_script_class_cache.cfg",godot/"uid_cache.bin"]
    m=source.MANIFEST
    overrides=m["combined_expected_blobs"] if arm=="B" else {}
    expected={**m["base_anchors"],**overrides}
    for path,sha in expected.items():
        regular(stage/path,project,"bad runtime source path")
        source.assert_blob(stage,path,sha)
    hook=stage/source.HOOK
    regular(hook,project,"bad fixture path")
    need(digest(hook.read_bytes())==digest((HERE/"first_watch_ab.gd").read_bytes()),"unsealed capture hook")
    status=source.git(stage,"diff","--name-status","--no-renames","HEAD").decode().splitlines()
    expected_tracked={f"M\t{p}" for p in overrides if p in m["base_anchors"]}
    need(set(status)==expected_tracked and len(status)==len(expected_tracked),"tracked source changed during import or capture")
    extras=set(source.git(stage,"ls-files","--others","--exclude-standard","-z").decode().strip("\0").split("\0"))-{source.HOOK}
    expected_extra=set(overrides)-set(m["base_anchors"])
    need(expected_extra<=extras,"missing approved new fixture")
    for p in sorted(extras-expected_extra):
        path=stage/p
        regular(path,project,"generated UID is linked, aliased or special")
        need(p.endswith((".gd.uid",".gdshader.uid")) and path.with_suffix("").is_file() and
             re.fullmatch(r"uid://[a-z0-9]+",path.read_text().strip()) is not None,"unexpected generated file")
        assets.append(path)
    rows=[]
    for p in sorted(assets):
        regular(p,project,"bad cache/UID source")
        rows.append((p.relative_to(stage).as_posix(),digest(p.read_bytes())))
    return {"arm":arm,"source_only_tree":m["base_tree"] if arm=="A" else B_TREE,
            "cache_files":len(rows),"cache_sha256":digest(json.dumps(rows,separators=(",",":")).encode())}

def paths(root):
    real=directory(root,"raw root must be a real directory")
    need({p.name for p in root.iterdir()}==stills.CASES,"wrong capture folders")
    result=[]
    for case in sorted(stills.CASES):
        folder=root/case
        need(directory(folder,"capture folder must be a real directory").is_relative_to(real),"capture folder escapes raw")
        needed=set(stills.marks_for(case))|{f"recibo-{case}.json"}
        need({p.name for p in folder.iterdir()}==needed,"wrong raw receipt/image allowlist")
        for name in sorted(needed):
            p=folder/name
            regular(p,real,"capture file is linked, aliased or special")
            result.append(p)
    return result

def package(root,out):
    expected=paths(root)
    need(len(expected)==14,"exactly 10 PNG and 4 receipts")
    # Keep every validated byte; the final downloadable inner ZIP's own size
    # is also bounded, including its central-directory overhead.
    stills.verify(root)
    data=BytesIO()
    with ZipFile(data,"w",compression=ZIP_DEFLATED,compresslevel=6) as z:
        for p in expected:
            z.writestr(p.relative_to(root).as_posix(),p.read_bytes())
    need(data.tell()<=LIMIT,"final ZIP exceeds 5 MiB")
    with out.open("xb") as f:
        f.write(data.getvalue())
    print("BREACH_ZIP_OK",out.stat().st_size,digest(out.read_bytes()))

def main():
    p=argparse.ArgumentParser()
    sub=p.add_subparsers(dest="cmd",required=True)
    c=sub.add_parser("inventory")
    c.add_argument("stage",type=Path)
    c.add_argument("arm",choices=("A","B"))
    k=sub.add_parser("package")
    k.add_argument("raw",type=Path)
    k.add_argument("output",type=Path)
    a=p.parse_args()
    if a.cmd=="inventory":
        print(json.dumps(inventory(a.stage,a.arm),sort_keys=True))
    else:
        package(a.raw,a.output)

if __name__=="__main__":
    main()
