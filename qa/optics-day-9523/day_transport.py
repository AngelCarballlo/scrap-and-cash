"""Glue for the sealed day-only QA job. The reviewed fixture/packer stay byte-identical."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import stat
import subprocess
import sys
from zipfile import ZIP_STORED, ZipFile

KIT=Path(__file__).resolve().parent
sys.path.insert(0,str(KIT/"optics-day"))
import seal_sources as s

PRODUCT_TREE="39c3284236af1e431e88e889c77ece2814f2617d"
TABLE_SHA="5cfc7c7372c558466a50211e3984ddaaecd2bd14d9f4d8119db0f1db922c54ff"
ENGINE="4.8.stable.official.6b1d9928d"
ARCHIVE="df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893"
LIMIT=5*1024**2
PATHS=("obras-H.jpg","obras-V.jpg","recibo.json")
SIGS=re.compile(r"^\s*(?:class_name\b|@tool\b|@icon\b|extends\b)")

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def table():
    raw=s.TABLE.read_bytes()
    rows=[line.split("\t") for line in raw.decode().splitlines()]
    s.need(sha(raw)==TABLE_SHA and len(rows)==21,"wrong sealed product table")
    return rows

def script_reuse(root):
    # Reuse imports only when changed committed paths are plain GDScript,
    # no resource/conversion metadata or named/editor script signature moves.
    for status,_,path in table():
        s.need(path.endswith(".gd") and not Path(path).is_absolute(),"import surface changed")
        before=subprocess.check_output(["git","-C",str(root),"show",f"HEAD:{path}"]).decode() if status=="M" else ""
        after=(root/path).read_text()
        sig=lambda t:[line.strip() for line in t.splitlines() if SIGS.match(line)]
        if status=="A":
            s.need(not any(line.startswith(("class_name","@tool","@icon")) for line in sig(after)),"added editor/global script")
        else:
            s.need(sig(before)==sig(after),"editor/global script signature changed")
        for dep in re.findall(r'\b(?:preload|load)\(\s*"res://([^"]+)"',after):
            s.need((root/dep).is_file(),"candidate introduces absent literal resource: "+dep)

def source(root,arm):
    rows=table()
    s.verify(root,arm,s.BASE,rows) # before import creates local .uid sidecars
    tree=s.git(root,"write-tree")
    s.need(tree==(s.BASE_TREE if arm=="A" else PRODUCT_TREE),"wrong actual product-only index tree")
    if arm=="B":
        script_reuse(root)
    return {"base":s.BASE,"base_tree":s.BASE_TREE,"product_tree":tree,"soundstage_blob":s.SOUNDSTAGE,
            "cinema_blob":s.CINEMA,"cinema_sha256":s.CINEMA_SHA256,"construction_manifest_sha256":TABLE_SHA,
            "capture_fixture_blob":s.git_blob(root/s.FIXTURE),"arms":[arm]}

def present(path,message):
    try:
        return path.lstat()
    except OSError:
        raise SystemExit(message) from None

def plain_dir(path,label):
    s.need(stat.S_ISDIR(present(path,label).st_mode),label)
    return path.resolve(strict=True)

def regular(path,root,label):
    metadata=present(path,label)
    s.need(stat.S_ISREG(metadata.st_mode) and metadata.st_nlink==1,label)
    s.need(path.resolve(strict=True).is_relative_to(root),label+" (outside proof root)")

def tree_files(directory,root):
    # Check before following anything; no glob traversal through directory links.
    pending=[directory]
    files=[]
    while pending:
        for path in pending.pop().iterdir():
            mode=present(path,"invalid cache descendant").st_mode
            if stat.S_ISDIR(mode):
                s.need(plain_dir(path,"invalid cache descendant directory").is_relative_to(root),
                       "cache directory outside cache root")
                pending.append(path)
            else:
                regular(path,root,"invalid cache descendant file (symlink, alias or special file)")
                files.append(path)
    return files

def cache(root):
    project=plain_dir(root,"project must be a real directory")
    godot=root/".godot"
    logical_cache=plain_dir(godot,"cache root must be a real directory")
    imported=godot/"imported"
    imported_real=plain_dir(imported,"imported root must be a real directory")
    s.need(imported_real.is_relative_to(logical_cache) and logical_cache.is_relative_to(project),"cache directories outside project")
    all_files=tree_files(godot,logical_cache)
    paths=[p for p in all_files if p.is_relative_to(imported)]
    s.need(paths,"no actual editor imports")
    s.need(not any(p.suffix==".gdc" for p in all_files),"unsupported cached resource or compiled scripts")
    paths += [godot/"global_script_class_cache.cfg",godot/"uid_cache.bin"]
    extra=s.git(root,"ls-files","--others","--exclude-standard").splitlines()
    for name in extra:
        if name==s.FIXTURE:
            continue
        p=root/name
        regular(p,project,"invalid generated script UID (symlink, alias or special file)")
        s.need(name.endswith((".gd.uid",".gdshader.uid")) and p.with_suffix("").is_file()
               and re.fullmatch(r"uid://[a-z0-9]+",p.read_text().strip()) is not None,"unexpected generated file "+name)
        paths.append(p)
    rows=[]
    for p in sorted(paths):
        regular(p,project,"missing/aliased cached file")
        rows.append((p.relative_to(root).as_posix(),sha(p.read_bytes())))
    # Only checked import inventory and generated script UID metadata are
    # fingerprinted. Normal shader cache and all user:// data are excluded.
    return {"files":len(rows),"sha256":sha(json.dumps(rows,separators=(",",":")).encode())}

def check_raw(raw,plates):
    root=plain_dir(raw,"raw root must be a real directory")
    cases={f"{arm}-{side}" for arm in "AB" for side in plates.SZ}
    s.need({p.name for p in raw.iterdir()}==cases,"unexpected raw profiles")
    for case in sorted(cases):
        arm, _=case.split("-")
        directory=raw/case
        target=plain_dir(directory,"raw profile must be a real directory")
        s.need(target.is_relative_to(root),"raw profile outside proof root")
        variants=("mundo","ficha") if arm=="B" else ("mundo",)
        filenames={f"{site}-{kind}.png" for site in plates.ROWS for kind in variants}|{"receipt.json"}
        s.need({p.name for p in directory.iterdir()}==filenames,"unexpected raw receipt/PNG paths")
        for filename in sorted(filenames):
            regular(directory/filename,root,"raw receipt/PNG must be regular and unlinked")


def pack(raw,out,a,b,cache_receipt,commit,tree):
    import package_plates as plates
    for value in (commit,tree):
        s.need(re.fullmatch(r"[a-f0-9]{40}",value) is not None,"invalid QA commit/tree")
    s.need(a["arms"]==["A"] and b["arms"]==["B"] and a["product_tree"]==s.BASE_TREE and b["product_tree"]==PRODUCT_TREE,
           "wrong variant receipts")
    s.need({k:v for k,v in a.items() if k not in ("arms","product_tree")}==
           {k:v for k,v in b.items() if k not in ("arms","product_tree")},"A/B source receipts differ")
    s.need(cache_receipt["files"]>2 and re.fullmatch(r"[a-f0-9]{64}",cache_receipt["sha256"]) is not None,"missing verified import receipt")
    check_raw(raw,plates)
    inner=out.with_name("inner-local.zip")
    plates.LIMIT=LIMIT-4096 # reserve room for the build/runner certificate
    joint=a|{"arms":["A","B"]}
    plates.pack(raw,joint,inner,False)
    with ZipFile(inner) as z:
        s.need(tuple(z.namelist())==PATHS,"unexpected evidence paths")
        chunks={p:z.read(p) for p in PATHS}
    receipt=json.loads(chunks["recibo.json"])
    s.need(receipt["scope"]=="A/B de día","a confirmatory package cannot be labelled A/B")
    for p in PATHS[:2]:
        expected=receipt["sheets"][p]
        s.need(sha(chunks[p])==expected["sha256"] and len(chunks[p])==expected["bytes"],"sheet/hash mismatch")
    receipt["transport"]={"qa_commit":commit,"qa_tree":tree,"product_only_A_tree":a["product_tree"],
                          "product_only_B_tree":b["product_tree"],"godot":ENGINE,"godot_archive_sha256":ARCHIVE,
                          "cache_reused_in_place":True,"import_inventory":cache_receipt,"native_profiles":["A-H","A-V","B-H","B-V"]}
    chunks["recibo.json"]=json.dumps(receipt,ensure_ascii=False,separators=(",",":")).encode()
    from io import BytesIO
    data=BytesIO()
    with ZipFile(data,"w",compression=ZIP_STORED) as z:
        for p in PATHS:
            z.writestr(p,chunks[p])
    s.need(data.tell()<=LIMIT,"final A/B exceeds 5 MiB")
    with out.open("xb") as f:
        f.write(data.getvalue())
    inner.unlink()
    print("DAY_OPTICS_ZIP_OK",out.stat().st_size,sha(out.read_bytes()))

def main():
    p=argparse.ArgumentParser()
    sub=p.add_subparsers(dest="cmd",required=True)
    src=sub.add_parser("source")
    src.add_argument("project",type=Path)
    src.add_argument("arm",choices=("A","B"))
    c=sub.add_parser("cache")
    c.add_argument("project",type=Path)
    m=sub.add_parser("pack")
    for name in ("raw","output","A","B","cache"):
        m.add_argument(name,type=Path)
    m.add_argument("commit")
    m.add_argument("tree")
    b=p.parse_args()
    if b.cmd=="source":
        print(json.dumps(source(b.project,b.arm),sort_keys=True))
    elif b.cmd=="cache":
        print(json.dumps(cache(b.project),sort_keys=True))
    else:
        pack(b.raw,b.output,*(json.loads(x.read_text()) for x in (b.A,b.B,b.cache)),b.commit,b.tree)

if __name__=="__main__":
    main()
