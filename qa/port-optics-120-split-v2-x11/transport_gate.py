"""Private log admission and a closed five-file visual deliverable; no execution."""
import json
from hashlib import sha256
from pathlib import Path
import re
import shutil
import stat
import sys

from verify import BASE, CASES, SIZE, TREES, CAP, verify

ENGINE = re.compile(r"Godot Engine v4\.8\.stable\.official\.6b1d9928d(?: - https://godotengine\.org)? *")
DISPLAY = "PORT_OPTICS_X11_WRAPPER_STARTED requested=1280x1024x24"
RENDER = re.compile(r"OpenGL API [ -~]{1,200} - Compatibility - Using Device: [ -~]{1,140}llvmpipe[ -~]{0,160}")
ERROR = re.compile(
    r"(^\s*ERROR(?::|\s)|SCRIPT ERROR:|Parse Error:|ObjectDB instances (?:were )?leaked|"
    r"resources? still in use|Segmentation fault|SIGSEGV|\bRIDs?\b[^\r\n]*\bleaked\b|\bleaked instances?\b)",re.I)
OID = re.compile(r"[0-9a-f]{40}")

def need(ok, marker):
    if not ok:
        raise ValueError(marker)

def read_log(p, cap):
    st=p.lstat()
    need(stat.S_ISREG(st.st_mode) and st.st_nlink==1 and st.st_size<=cap,"LOG_FILE")
    data=p.read_bytes()
    need(len(data)==st.st_size,"LOG_SIZE")
    lines=[line.strip() for line in data.decode("utf-8").splitlines() if line.strip()]
    need(not any(ERROR.search(line) for line in lines),"LOG_ENGINE_ERROR_OR_LEAK")
    return lines

def import_log(out, err):
    o=read_log(out,2*1024*1024)
    e=read_log(err,128*1024)
    need(sum(bool(ENGINE.fullmatch(line)) for line in o)==1,"IMPORT_ENGINE")
    need(not any(line.startswith("PORT_OPTICS") for line in o+e),"IMPORT_SCOPE")

def capture_log(out, err, case):
    need(case in CASES,"CASE")
    o=read_log(out,128*1024)
    e=read_log(err,128*1024)
    wrap=[i for i,line in enumerate(o) if line.startswith("PORT_OPTICS_X11_WRAPPER_STARTED")]
    engine=[i for i,line in enumerate(o) if ENGINE.fullmatch(line)]
    render=[i for i,line in enumerate(o) if RENDER.fullmatch(line)]
    marks=[i for i,line in enumerate(o) if line.startswith("PORT_OPTICS:")]
    need(all(len(x)==1 for x in (wrap,engine,render,marks)),"LOG_PROOF_MARKERS")
    need(o[wrap[0]]==DISPLAY and o[marks[0]]==f"PORT_OPTICS:PASS {case}" and wrap[0]<engine[0]<render[0]<marks[0],"LOG_PROOF_ORDER")
    need(not any(line.startswith("PORT_OPTICS") for line in e),"LOG_TEST_ERROR")

def seal(raw, out, commit, tree):
    need(OID.fullmatch(commit) and OID.fullmatch(tree) and not out.exists() and not out.is_symlink(),"PUBLISH_SCOPE")
    rows=verify(raw)
    report={"schema":"scrapyard-port-optical-transport/1","base":BASE,"product_trees":TREES,
            "transport_commit":commit,"transport_tree":tree,
            "scope":"Real native A/B framebuffer; different from functional GREEN, not mobile hardware.",
            "views":{
                f"dock-{case}.png": {"physical_px":SIZE[row["orientation"]],"repair_visible":row["repair"]["present"],
                                     "repair_enabled":row["repair"]["enabled"],"sha256":row["png_sha256"],
                                     "visible_safe_hit_px":({"RepairPort":row["repair"]["hit_px"],
                                                             "PortTrade":row["nav"]["PortTrade"],
                                                             "PortBack":row["nav"]["PortBack"]} if row["arm"]=="B" else {})}
                for case,row in sorted(rows.items())}}
    envelope=(json.dumps(report,indent=2,allow_nan=False)+"\n").encode()
    full=0
    out.mkdir(mode=0o700)
    try:
        for case,row in sorted(rows.items()):
            data=(raw/case/"dock.png").read_bytes()
            need(sha256(data).hexdigest()==row["png_sha256"],"SOURCE_CHANGED")
            full+=len(data)
            need(full+len(envelope)<=CAP,"OVER_BUDGET")
            (out/f"dock-{case}.png").write_bytes(data)
        (out/"receipt.json").write_bytes(envelope)
    except BaseException:
        shutil.rmtree(out)
        raise

if __name__=="__main__":
    try:
        if len(sys.argv)==4 and sys.argv[1]=="import":
            import_log(Path(sys.argv[2]),Path(sys.argv[3]))
        elif len(sys.argv)==5 and sys.argv[1]=="capture":
            capture_log(Path(sys.argv[3]),Path(sys.argv[4]),sys.argv[2])
        elif len(sys.argv)==6 and sys.argv[1]=="seal":
            seal(Path(sys.argv[2]),Path(sys.argv[3]),sys.argv[4],sys.argv[5])
            print("PORT_OPTICS_TRANSPORT:SEALED four exact PNGs and one receipt; not functional GREEN")
        else:
            raise ValueError("ARGS")
    except (OSError,ValueError,TypeError):
        print("PORT_OPTICS_GATE:REJECT",file=sys.stderr)
        raise SystemExit(1)
