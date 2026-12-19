"""Native Pala/Fundición lighting comparison. Never executes Godot."""
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shutil
import stat
import struct
import sys
import zlib

BASE="0892c37496235ba83a2a48fab736502458140db7"
TREE="0855d8f0d8d59d568b07e72af41cf5a4a3db806e"
BLOBS={"A":"e1d803b86094f3f9d94f2995b362fc3b62678827","B":"b193449c80111b1eed44a0b6aee0d1c4fe1a5e95"}
SIZE={"H":(768,432),"V":(390,844),"R":(390,844)}
PROFILES=tuple((a,p) for a in BLOBS for p in SIZE)
MARKS={"loader":(101,140,181,212,217,222),"build_foundry":(85,86,101,109,112)}
REDUCED={"loader":(101,181),"build_foundry":(85,101,109)}
TOTAL=8<<20
PNG_LIMIT=1258291
DRAW_LIMIT=32768
ROW_KEYS={"tick","file","pose","fixture","fov","canvas","source","match","uv","shape_angle","stream_visible","skip_h_px","key","rim","lights","grade"}
SAFE_ANCILLARY = {b"sRGB":1,b"gAMA":4,b"cHRM":32,b"pHYs":9,b"sBIT":4}

class Bad(Exception):
    pass

def need(ok,code):
    if not ok:
        raise Bad(code)

def read_file(path,cap):
    mode=path.lstat()
    need(stat.S_ISREG(mode.st_mode) and mode.st_nlink==1,"FILES")
    need(0<mode.st_size<=cap,"BUDGET")
    data=path.read_bytes()
    need(len(data)==mode.st_size,"FILES")
    return data


CACHE_LIMIT=1<<30
CACHE_FILES=32768
CACHE_PASSES=13
CACHE_KEYS={"uid_cache_sha256","global_classes_sha256","source_mappings_sha256","imported_sha256","project_sha256",
            "uid_entries","global_entries","source_mappings","imported_files","imported_bytes","inventory_sha256"}

def linkfree_file(path):
    info=path.lstat()
    need(stat.S_ISREG(info.st_mode) and info.st_nlink==1,"CACHE_ALIAS")
    return info

def inventory_rows(paths,base):
    need(len(paths)<=CACHE_FILES,"CACHE_LIMIT")
    digest=hashlib.sha256()
    total=0
    for p in sorted(paths,key=lambda v:v.relative_to(base).as_posix().encode()):
        entry=linkfree_file(p)
        total+=entry.st_size
        need(total<=CACHE_LIMIT,"CACHE_LIMIT")
        with p.open("rb") as f:
            value=hashlib.file_digest(f,"sha256").hexdigest()
        need(entry.st_size==p.stat().st_size,"CACHE_DRIFT")
        key=p.relative_to(base).as_posix()
        digest.update((key+"\0"+str(entry.st_size)+"\0"+value+"\0").encode())
    return digest.hexdigest(),total

def audit_paths(base):
    paths={}
    folded={}
    seen=0
    def walk_failed(error):
        raise error
    for parent,dirs,names in os.walk(base,followlinks=False,onerror=walk_failed):
        root=Path(parent)
        if root==base and ".git" in dirs:
            dirs.remove(".git")
        file_names=set(names)
        for name in dirs+names:
            p=root/name
            key=p.relative_to(base).as_posix()
            kind=key.casefold()
            seen+=1
            need(seen<=50000 and not p.is_symlink() and (kind not in folded or key==folded[kind]),"CACHE_ALIAS")
            folded[kind]=key
            ext=p.name.casefold()
            need(not ext.endswith((".gdc",".remap")) and kind not in {"override.cfg","project.binary"},"CACHE_ALIAS")
            if name in file_names:
                paths[key]=p
    return paths

def cache_absent(base):
    need(base.is_dir() and not os.path.lexists(base/".godot"),"CACHE_PREEXISTING")
    audit_paths(base)

def ref_path(value,paths,prefix=None):
    need(type(value) is str and value.startswith("res://"),"CACHE_ALIAS")
    name=value[6:]
    need(bool(name) and "\\" not in name and not any(ord(ch)<32 for ch in name) and all(t not in ("",".","..") for t in name.split("/")),"CACHE_ALIAS")
    need(prefix is None or name.startswith(prefix),"CACHE_ALIAS")
    need(name in paths,"CACHE_ALIAS")
    linkfree_file(paths[name])
    return name

def uid_map(data,paths):
    need(len(data)>=4,"CACHE_UID")
    count=struct.unpack_from("<I",data)[0]
    need(0<count<=CACHE_FILES,"CACHE_UID")
    index=4
    ids=set()
    targets=set()
    for _ in range(count):
        need(index+12<=len(data),"CACHE_UID")
        ident,n=struct.unpack_from("<QI",data,index)
        index+=12
        need(0<n<=4096 and index+n<=len(data) and ident not in ids and ident<2**63,"CACHE_UID")
        target=ref_path(data[index:index+n].decode("utf-8"),paths)
        need(not target.startswith(".godot/") and target not in targets,"CACHE_UID")
        targets.add(target)
        ids.add(ident)
        index+=n
    need(index==len(data),"CACHE_UID")
    return len(ids)

def classes_map(data,paths):
    txt=data.decode("utf-8")
    fields=re.findall(r'"path"\s*:\s*("(?:\\.|[^"\\])*")',txt)
    need(re.match(r"^\s*list\s*=\s*\[",txt) is not None and len(fields)==txt.count('"path"') and len(fields)<=CACHE_FILES,"CACHE_CLASSES")
    for field in fields:
        name=ref_path(json.loads(field),paths)
        need(name.endswith(".gd") and not name.startswith(".godot/"),"CACHE_CLASSES")
    return len(fields)

def source_import(path,key,paths):
    seen=set()
    for line in read_file(path,1<<20).decode("utf-8").splitlines():
        # Godot writes one value per line for source and destination mappings.
        k,sep,v=line.strip().partition("=")
        if not sep or not (k in {"source_file","dest_files","path"} or k.startswith("path.")):
            continue
        need(k not in seen,"CACHE_REMAP")
        seen.add(k)
        resource=json.loads(v)
        if k=="source_file":
            need(ref_path(resource,paths)==key.removesuffix(".import"),"CACHE_REMAP")
        elif k=="dest_files":
            need(type(resource) is list and len(resource)<=64,"CACHE_REMAP")
            for item in resource:
                ref_path(item,paths,".godot/imported/")
        else:
            ref_path(resource,paths,".godot/imported/")

def cache_inventory(base):
    need((base/".godot").is_dir() and (base/".godot/imported").is_dir(),"CACHE_REQUIRED")
    paths=audit_paths(base)
    mandatory=("project.godot",".godot/global_script_class_cache.cfg",".godot/uid_cache.bin")
    need(all(k in paths for k in mandatory),"CACHE_REQUIRED")
    project,classes,uids=[read_file(paths[k],4<<20) for k in mandatory]
    globals_count=classes_map(classes,paths)
    uids_count=uid_map(uids,paths)
    imported=[p for k,p in paths.items() if k.startswith(".godot/imported/")]
    mapping=[p for k,p in paths.items() if not k.startswith(".godot/") and k.endswith((".uid",".import"))]
    for path in mapping:
        key=path.relative_to(base).as_posix()
        if path.suffix==".import":
            source_import(path,key,paths)
        else:
            value=read_file(path,4096).strip().decode("ascii")
            need(re.fullmatch(r"uid://[0-9a-z]+",value) is not None,"CACHE_UID")
            ref_path("res://"+key.removesuffix(".uid"),paths)
    imp,byte_count=inventory_rows(imported,base)
    mapped,_=inventory_rows(mapping,base)
    record={"uid_cache_sha256":hashlib.sha256(uids).hexdigest(),"global_classes_sha256":hashlib.sha256(classes).hexdigest(),
            "source_mappings_sha256":mapped,"imported_sha256":imp,"project_sha256":hashlib.sha256(project).hexdigest(),
            "uid_entries":uids_count,"global_entries":globals_count,"source_mappings":len(mapping),
            "imported_files":len(imported),"imported_bytes":byte_count}
    record["inventory_sha256"]=cache_hash(record)
    return validate_cache(record)

def cache_hash(record):
    value={k:v for k,v in record.items() if k!="inventory_sha256"}
    return hashlib.sha256(json.dumps(value,sort_keys=True,separators=(",",":")).encode()).hexdigest()

def validate_cache(record):
    need(type(record) is dict and set(record)==CACHE_KEYS,"CACHE_META")
    for name,value in record.items():
        if name.endswith("_sha256"):
            need(type(value) is str and re.fullmatch(r"[a-f0-9]{64}",value) is not None,"CACHE_META")
        else:
            cap=CACHE_LIMIT if name=="imported_bytes" else CACHE_FILES
            lowest=0 if name in ("global_entries","source_mappings") else 1
            need(type(value) is int and lowest<=value<=cap,"CACHE_META")
    need(record["inventory_sha256"]==cache_hash(record),"CACHE_META")
    return record

def decode_png(data,size):
    need(data[:8]==b"\x89PNG\r\n\x1a\n","PNG_HEADER")
    pos=8
    ihdr=None
    idat=[]
    closed_idat=False
    ended=False
    ancillary=set()
    # No tiny arbitrary IDAT chunk or chunk count limit: enforce total bytes.
    while pos<len(data):
        need(pos+12<=len(data),"PNG_LAYOUT")
        n,kind=struct.unpack_from(">I4s",data,pos)
        stop=pos+8+n
        need(stop+4<=len(data),"PNG_LAYOUT")
        block=data[pos+8:stop]
        need(zlib.crc32(kind+block)==struct.unpack_from(">I",data,stop)[0],"PNG_CRC")
        pos=stop+4
        if ihdr is None:
            need(kind==b"IHDR" and n==13,"PNG_HEADER")
            ihdr=struct.unpack(">IIBBBBB",block)
            width,height,depth,color,comp,filt,interlace=ihdr
            need((width,height)==size,"PNG_SIZE")
            need(depth==8 and color in (2,6) and comp==filt==interlace==0,"PNG_FORMAT")
        elif kind==b"IDAT":
            need(not closed_idat,"PNG_LAYOUT")
            idat.append(block)
        elif kind==b"IEND":
            need(n==0 and idat and pos==len(data),"PNG_LAYOUT")
            ended=True
        else:
            need(kind in SAFE_ANCILLARY and kind not in ancillary,"PNG_METADATA")
            limit=3 if kind==b"sBIT" and color==2 else SAFE_ANCILLARY[kind]
            need(n==limit,"PNG_METADATA")
            ancillary.add(kind)
            closed_idat=bool(idat)
    need(ended,"PNG_LAYOUT")
    bpp=3 if color==2 else 4
    row_size=width*bpp
    expected=(row_size+1)*height
    decoder=zlib.decompressobj()
    decoded=decoder.decompress(b"".join(idat),expected+1)
    need(len(decoded)==expected and decoder.eof and not decoder.unused_data and not decoder.unconsumed_tail,"PNG_DECODE")
    previous=bytearray(row_size)
    colors=set()
    def paeth(a,b,c):
        da,db,dc=abs(b-c),abs(a-c),abs(a+b-2*c)
        return a if da<=db and da<=dc else (b if db<=dc else c)
    for y in range(height):
        offset=y*(row_size+1)
        mode=decoded[offset]
        need(mode<=4,"PNG_FILTER")
        line=bytearray(decoded[offset+1:offset+1+row_size])
        if mode==1:
            for j in range(bpp,row_size):
                line[j]=(line[j]+line[j-bpp])&255
        elif mode==2:
            line=bytearray((a+b)&255 for a,b in zip(line,previous))
        elif mode==3:
            for j in range(row_size):
                line[j]=(line[j]+((line[j-bpp] if j>=bpp else 0)+previous[j])//2)&255
        elif mode==4:
            for j in range(row_size):
                left=line[j-bpp] if j>=bpp else 0
                above_left=previous[j-bpp] if j>=bpp else 0
                line[j]=(line[j]+paeth(left,previous[j],above_left))&255
        previous=line
        if height//6<=y<5*height//6 and y%11==0:
            for x in range(width//6,5*width//6,11):
                i=x*bpp
                if bpp==3 or line[i+3]>=240:
                    colors.add(tuple(line[i:i+3]))
    need(len(colors)>=4,"PNG_FLAT")

def unique(items):
    result={}
    for k,v in items:
        need(k not in result,"META")
        result[k]=v
    return result

def finite(n,low,high):
    return type(n) in (float,int) and math.isfinite(n) and low<=n<=high

def vec(v,length,low,high):
    return type(v)==list and len(v)==length and all(finite(x,low,high) for x in v)

def check_live(backend,got,profile):
    wanted={"display":"X11","render_method":"gl_compatibility","render_driver":"opengl3","audio_driver":"Dummy",
            "engine_status":"stable","engine_build":"official","engine_major":4,"engine_minor":8,"engine_patch":0}
    need(type(backend)==dict and set(backend)==set(wanted)|{"engine_hash"},"BACKEND")
    need(all(type(backend[k]) is type(v) and backend[k]==v for k,v in wanted.items()),"BACKEND")
    need(type(backend["engine_hash"]) is str and re.fullmatch(r"6b1d9928d[0-9a-f]{0,31}",backend["engine_hash"]) is not None,"ENGINE")
    want={"reduced":profile=="R","muted":True,"music_muted":True,"master_muted":True,"film_effect_player":False,
          "film_score_player":False,"film_score_cues":0,"world_score_playing":0,"world_fx_playing":0}
    need(type(got)==dict and set(got)==set(want) and all(type(got[k]) is type(v) and got[k]==v for k,v in want.items()),"RUNTIME")

def interest(profile,scene,tick):
    return tick==181 if scene=="loader" else tick==109 or (profile!="R" and tick==101)

def filename(a,p,s,t):
    return f"{a}-{p}-{s}-{t:03d}.png" if interest(p,s,t) else ""

def check_trace(data,a,p):
    x=json.loads(data,object_pairs_hook=unique)
    need(type(x)==dict and set(x)=={"arm","profile","backend","scenes"},"META")
    need(x["arm"]==a and x["profile"]==p and type(x["scenes"])==dict and set(x["scenes"])==set(MARKS),"PROFILE")
    physical=SIZE[p]
    factor=min(physical[0]/390,physical[1]/844)
    for s,record in x["scenes"].items():
        need(type(record)==dict and set(record)=={"seed","live","checked_ticks","checked_after_draw","restored","mode","ticks"},"META")
        check_live(x["backend"],record["live"],p)
        need(record["seed"]==1130903 and record["restored"] is True and record["mode"]==("escape" if p=="R" else "natural"),"EXIT")
        ticks=(REDUCED if p=="R" else MARKS)[s]
        required=ticks[-1] if p=="R" else (239 if s=="loader" else 143)
        # Production completion can cross its floating threshold on the 1st adjacent tick at most.
        need(type(record["checked_ticks"]) is int and required<=record["checked_ticks"]<=required+(p!="R"),"COUNT")
        n=sum(interest(p,s,t) for t in ticks)
        need(type(record["checked_after_draw"]) is int and record["checked_after_draw"]==n,"DRAW")
        need(type(record["ticks"]) is list and len(record["ticks"])==len(ticks),"TICK")
        for t,r in zip(ticks,record["ticks"]):
            need(type(r)==dict and set(r)==ROW_KEYS,"META")
            need(type(r["tick"]) is int and r["tick"]==t and r["file"]==filename(a,p,s,t),"TICK")
            for k in ("pose","fixture"):
                need(type(r[k]) is str and re.fullmatch(r"[a-f0-9]{64}",r[k]) is not None,"GEOMETRY")
            need(vec(r["canvas"],2,1,4096) and all(abs(v-phy/factor)<=2 for v,phy in zip(r["canvas"],physical)),"CANVAS")
            need(vec(r["source"],2,1,4096) and abs(r["source"][0]/r["source"][1]-physical[0]/physical[1])<=.008,"CANVAS")
            need(finite(r["skip_h_px"],43.5,250) and finite(r["fov"],1,125),"SKIP")
            if r["file"]:
                m=r["match"]
                need(vec(m,2,2,20) and 18<=m[0]<=20 and 2<=m[1]<=4 and m[0]<=16+m[1] and m[0]>=5*m[1],"COMPOSITE")
            else:
                need(r["match"]==[],"META")
            need(type(r["uv"])==list and len(r["uv"])==4 and all(type(v)==list and len(v)==3 and vec(v[:2],2,-512,512) and type(v[2]) is bool for v in r["uv"]),"GEOMETRY")
            need(finite(r["shape_angle"],-math.pi,math.pi) and type(r["stream_visible"]) is bool,"SHAPE")
            if s=="build_foundry":
                need(r["stream_visible"]==(t in (101,109)),"STREAM")
            else:
                need(not r["stream_visible"],"SHAPE")
            for k in ("key","rim"):
                need(vec(r[k],11,-1024,1024) and r[k][0]>=0 and r[k][10] in (0,1),"LIGHT")
            need(type(r["lights"]) is int and 2<=r["lights"]<=16 and vec(r["grade"],5,0,32),"GRADE")
    return x

def near(a,b):
    if type(a)==list:
        return type(b)==list and len(a)==len(b) and all(near(x,y) for x,y in zip(a,b))
    return abs(a-b)<=.0005

def compare(data):
    need(len({x["backend"]["engine_hash"] for x in data.values()})==1,"ENGINE")
    for p in SIZE:
        for scene in MARKS:
            a,b=[{x["tick"]:x for x in data[arm,p]["scenes"][scene]["ticks"]} for arm in BLOBS]
            for t in a:
                x,y=a[t],b[t]
                need(all(x[k]==y[k] for k in ("pose","fixture","lights","stream_visible")),"GEOMETRY_DIFF")
                need(all(near(x[k],y[k]) for k in ("fov","canvas","source","uv","shape_angle","grade","skip_h_px")),"GEOMETRY_DIFF")
                need(x["key"][-1]==y["key"][-1] and x["rim"][-1]==y["rim"][-1],"SHADOW")
                untargeted="key" if scene=="loader" else "rim"
                need(near(x[untargeted],y[untargeted]),"OTHER_LIGHT")
            if scene=="loader":
                need(near(a[101]["rim"],b[101]["rim"]),"EARLY_BOUNCE")
                r=b[181]["rim"]
                need(near(r[:4],[1.,2.75,1.25,0.]) and not near(a[181]["rim"],r),"BOUNCE")
                if p!="R":
                    need(near(a[222]["rim"],b[222]["rim"]) and 2.75<b[217]["rim"][1]<5.,"RIM_RETURN")
            else:
                need(near(a[85]["key"],b[85]["key"]),"EARLY_POUR")
                r=b[101]["key"]
                tail=b[109]["key"]
                need(near(r[1],1.16) and near(r[3],0.) and .74<r[0]<(1.21 if p!="R" else .85),"POUR")
                need(.18<tail[0]<r[0] and b[109]["stream_visible"],"POUR_TAIL")
                if p!="R":
                    need(b[86]["key"][0]<.10 and near(b[112]["key"][0],0.),"RAMP")

def seal(raw,out,commit,tree,inventory_path,checks):
    need(checks==str(CACHE_PASSES),"CACHE_CHECKS")
    inventory=validate_cache(json.loads(read_file(inventory_path,4096),object_pairs_hook=unique))
    need(all(re.fullmatch(r"[0-9a-f]{40}",v) is not None for v in (commit,tree)),"TRANSPORT")
    need(raw.is_dir() and not raw.is_symlink() and not out.exists() and not out.is_symlink(),"FILES")
    need({p.name for p in raw.iterdir()}=={f"{a}-{p}" for a,p in PROFILES},"FILES")
    data={}
    pics={}
    used=0
    for a,p in PROFILES:
        directory=raw/f"{a}-{p}"
        expected={filename(a,p,s,t) for s,ticks in (REDUCED if p=="R" else MARKS).items() for t in ticks}-{""}
        need(directory.is_dir() and not directory.is_symlink() and {f.name for f in directory.iterdir()}==expected|{"draw.json"},"FILES")
        x=check_trace(read_file(directory/"draw.json",DRAW_LIMIT),a,p)
        data[a,p]=x
        for scene in MARKS:
            for row in x["scenes"][scene]["ticks"]:
                if not row["file"]:
                    continue
                image=read_file(directory/row["file"],PNG_LIMIT)
                used+=len(image)
                need(used<=TOTAL,"BUDGET")
                decode_png(image,SIZE[p])
                row["sha256"]=hashlib.sha256(image).hexdigest()
                pics[row["file"]]=image
    compare(data)
    for p in SIZE:
        for s in MARKS:
            a,b=[data[arm,p]["scenes"][s]["ticks"] for arm in BLOBS]
            need(any(x["sha256"]!=y["sha256"] for x,y in zip(a,b) if x["file"]),"UNCHANGED_IMAGE")
    need(len(pics)==16,"FILES")
    r={"schema":"scrapyard.work-light-ab.v2","base":BASE,"tree":TREE,"transport":{"commit":commit,"tree":tree},"cinema":BLOBS,
       "cache":{"comparisons":int(checks),"inventory":inventory},"fps":24,"profiles":[data[a,p] for a,p in PROFILES]}
    note=(json.dumps(r,sort_keys=True,allow_nan=False,separators=(",",":"))+"\n").encode()
    need(len(note)<=65536 and used+len(note)<=TOTAL,"BUDGET")
    out.mkdir()
    try:
        for name,image in pics.items():
            (out/name).write_bytes(image)
        (out/"receipt.json").write_bytes(note)
    except OSError:
        shutil.rmtree(out)
        raise

if __name__=="__main__":
    try:
        if len(sys.argv)==3 and sys.argv[1]=="pre-cache":
            cache_absent(Path(sys.argv[2]))
            sys.exit(0)
        if len(sys.argv)==3 and sys.argv[1]=="cache":
            print(json.dumps(cache_inventory(Path(sys.argv[2])),sort_keys=True,separators=(",",":")))
            sys.exit(0)
        need(len(sys.argv)==7,"ARGS")
        seal(Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3],sys.argv[4],Path(sys.argv[5]),sys.argv[6])
    except Bad as e:
        print(f"WORK_LIGHT_SEAL:{e}",file=sys.stderr)
        sys.exit(1)
    except (OSError,ValueError,TypeError,KeyError,OverflowError,zlib.error):
        print("WORK_LIGHT_SEAL:INVALID",file=sys.stderr)
        sys.exit(1)
    print("WORK_LIGHT_SEAL:OK")
