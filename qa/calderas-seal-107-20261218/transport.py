"""One-shot gate and exact Git filesystem witness; all reported errors are enums."""
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import subprocess
import sys
import tarfile
import zipfile

MODES={b"100644",b"100755"}
MAX_ASSET_BYTES=512*1024*1024
MAX_ONE=100*1024*1024
MAX_CACHE_BYTES=512*1024*1024
MAX_COUNT=2000
ZIP_NAMES={
    "Scrappyard-Cinematicas.zip":{"Scrappyard-Horizontal.mp4","Scrappyard-Vertical.mp4"},
    "Scrappyard-Moto.zip":{"Moto-Horizontal.mp4","Moto-Vertical.mp4"},
    "Scrappyard-PR28-cinematics.zip":{"assets/cinematics/landscape.ogv","assets/cinematics/portrait.ogv"},
}

def verify(condition):
    if not condition:
        raise ValueError

def number_path(p):
    items=p.parts
    return items and not p.is_absolute() and all(x not in (".","..",".git",".godot") and
        not any(ord(ch)<32 for ch in x) for x in items)

def regular(path):
    s=path.lstat()
    verify(stat.S_ISREG(s.st_mode) and s.st_nlink==1 and s.st_size<=MAX_ONE)
    return s

def filehash(path, size=None):
    s=regular(path)
    if size is not None:
        verify(s.st_size==size)
    d=hashlib.sha1(f"blob {s.st_size}\0".encode())
    with path.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024),b""):
            d.update(chunk)
    return d.hexdigest(),s.st_size

def argv_git(repo,*args):
    return ["git","-C",str(repo),*args]

def leaves(repo,tree):
    verify(re.fullmatch(r"[a-f0-9]{40}",tree) is not None)
    raw=subprocess.check_output(argv_git(repo,"ls-tree","-r","-z","--full-tree",tree))
    l={}
    verify(len(raw)<2*1024*1024)
    for row in raw.rstrip(b"\0").split(b"\0"):
        hdr,key=row.split(b"\t",1)
        mode,kind,oid=hdr.split()
        name=key.decode("utf-8")
        p=PurePosixPath(name)
        verify(str(p)==name and number_path(p) and name not in l and kind==b"blob" and mode in MODES
               and re.fullmatch(rb"[a-f0-9]{40}",oid) is not None)
        l[name]=(mode==b"100755",oid.decode("ascii"))
    verify(20<=len(l)<=MAX_COUNT)
    return l

def archives(root):
    for name,expected in ZIP_NAMES.items():
        with zipfile.ZipFile(root/name) as z:
            seen=set()
            for f in z.infolist():
                p=PurePosixPath(f.filename)
                verify(number_path(p) and f.filename not in seen and not p.name.startswith(".git"))
                seen.add(f.filename)
                verify(f.file_size<=MAX_ONE and len(seen)<=100)
            verify(seen==expected and sum(i.file_size for i in z.infolist())<=MAX_ASSET_BYTES and z.testzip() is None)
    # No need to transcode the tracked cinematic masters: this replay explicitly
    # disables all cutscene playback. No extras are expected from those ZIPs.

def allowed_cache(name,tracked):
    if name.startswith(".godot/"):
        return True
    for suffix in (".uid",".import"):
        if name.endswith(suffix):
            return name[:-len(suffix)] in tracked
    return False

def verify_files(root,lookup,allow_cache):
    total=0; runtime_total=0; extras=0; visited=set()
    verify(root.is_dir() and not root.is_symlink())
    for directory,subdirs,files in os.walk(root,followlinks=False):
        for d in subdirs:
            q=Path(directory,d); s=q.lstat()
            verify(stat.S_ISDIR(s.st_mode) and not q.is_symlink())
            rel=q.relative_to(root).as_posix()
            verify(rel==".godot" and allow_cache or rel.startswith(".godot/") and allow_cache or
                   any(k.startswith(rel+"/") for k in lookup))
        for f in files:
            p=Path(directory,f)
            name=p.relative_to(root).as_posix()
            verify(name not in visited)
            visited.add(name)
            if name in lookup:
                git_hash,n=filehash(p)
                verify(git_hash==lookup[name][1])
                # Git's executable bit stays meaningful, normal archive modes may differ.
                verify(bool(p.stat().st_mode & stat.S_IXUSR)==lookup[name][0])
                total+=n
                if n<1024:
                    verify(not p.read_bytes().startswith(b"version https://git-lfs.github.com/spec/v1\n"))
            else:
                verify(allow_cache and allowed_cache(name,lookup))
                runtime_total+=regular(p).st_size
                extras+=1
                verify(extras<=MAX_COUNT)
            verify(total<=MAX_ASSET_BYTES and runtime_total<=MAX_CACHE_BYTES)
    verify(set(lookup).issubset(visited))
    if allow_cache:
        for n in (".godot/global_script_class_cache.cfg",".godot/uid_cache.bin"):
            verify(regular(root/n).st_size>0)
        verify((root/".godot/imported").is_dir() and any((root/".godot/imported").iterdir()))

def extract(repo,tree,dest):
    lookup=leaves(repo,tree)
    counts=0; seen=set(); dirs=set()
    dest.mkdir(mode=0o700,exist_ok=False)
    with subprocess.Popen(argv_git(repo,"archive","--format=tar",tree),stdout=subprocess.PIPE) as child:
        with tarfile.open(fileobj=child.stdout,mode="r|") as t:
            for m in t:
                name=m.name
                p=PurePosixPath(name)
                verify(str(p)==name and number_path(p))
                if m.isdir():
                    verify(name not in dirs and any(k.startswith(name+"/") for k in lookup))
                    dirs.add(name)
                    (dest/name).mkdir(mode=0o700,parents=True,exist_ok=True)
                    continue
                verify(m.isfile() and name in lookup and name not in seen and 0<=m.size<=MAX_ONE)
                counts+=m.size
                verify(counts<=MAX_ASSET_BYTES)
                seen.add(name)
                # data forbids traversal, symlink/device surprises and dangerous permissions.
                t.extract(m,dest,filter="data",set_attrs=False)
                (dest/name).chmod(0o700 if lookup[name][0] else 0o600)
        verify(child.wait()==0)
    verify(seen==set(lookup) and all(n in seen for n in (*ZIP_NAMES,"project.godot","main.tscn","tests/siding_touch.gd")))
    verify_files(dest,lookup,False)
    archives(dest)

def trigger(event,repo,ref,sha):
    verify(repo=="AngelCarballlo/scrap-and-cash" and ref=="refs/heads/nyx/qa-calderas-seal-107-20261218"
           and re.fullmatch(r"[a-f0-9]{40}",sha) is not None)
    def unique(pairs):
        d=dict(pairs)
        verify(len(d)==len(pairs))
        return d
    verify(regular(event).st_size<=1_000_000)
    o=json.loads(event.read_bytes(),object_pairs_hook=unique)
    verify(o.get("ref")==ref and o.get("after")==sha and o.get("before")=="0"*40
        and o.get("created") is True and o.get("forced") is False and o.get("deleted") is False
        and o.get("repository",{}).get("full_name")==repo)

if __name__=="__main__":
    try:
        mode,*a=sys.argv[1:]
        if mode=="trigger" and len(a)==4:
            trigger(Path(a[0]),*a[1:])
        elif mode=="extract" and len(a)==3:
            extract(Path(a[0]),a[1],Path(a[2]))
        elif mode=="audit-cache" and len(a)==3:
            verify_files(Path(a[2]),leaves(Path(a[0]),a[1]),True)
        else:
            raise ValueError
    except (ValueError,OSError,EOFError,KeyError,AttributeError,TypeError,tarfile.TarError,zipfile.BadZipFile,subprocess.SubprocessError):
        raise SystemExit("CALDERAS_TRANSPORT_REJECTED")
    print("CALDERAS_TRANSPORT_OK")
