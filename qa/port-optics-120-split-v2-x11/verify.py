"""Validate exactly four genuine native PNGs plus private staged receipts. No rendering."""
from hashlib import sha256
import json
from pathlib import Path
import math
import sys

from png_gate_pinned import exact_keys, need, pairs_once, plain_file, png_bytes, HEX

SCHEMA="scrapyard-port-compare/3"
BASE="1c178ddfe4de199d5cd616094eae1fac85ea0380"
TREES={"A":"ce90af8f25d60ee1cde2345260ff71932a2de0a5",
       "B":"55c90fc3a783555e8fce6653624440a261579306"}
MAIN={"A":"1c71ab3e57e188a2e7349e700f3b87163235e034d66a8088ad78fae54bcbd493",
      "B":"b1205f7dcc3c5b32f89003c06ccb298a2a10f129f682a08a386c809ab132e57f"}
SIZE={"V":(320,568),"H":(568,320)}
CASES={f"{a}-{o}" for a in MAIN for o in SIZE}
FIXTURE={"day":3,"cash":335,"repair_price":120,"port_day":0,"visit_time":3,
         "merchant":"trading","seen":False,"intro_done":True,"boots":1,"day_clock":0,"field_seed":120}
TICK=60
CAP=4 * 1024 * 1024

def verify(raw):
    need(raw.is_dir() and not raw.is_symlink() and {p.name for p in raw.iterdir()}==CASES,"Unexpected staging paths")
    seen={}
    size_total=0
    for case in sorted(CASES):
        p=raw/case
        need(p.is_dir() and not p.is_symlink() and {q.name for q in p.iterdir()}=={"dock.png","receipt.json"},
             f"Unexpected files: {case}")
        for q in p.iterdir():
            need(plain_file(q).stat().st_nlink==1,"Linked output")
        meta=p/"receipt.json"
        need(meta.stat().st_size<=2048,"Receipt too large")
        row=json.loads(meta.read_bytes(),object_pairs_hook=pairs_once)
        exact_keys(row,"schema base product_tree arm orientation size main engine renderer display device tick fixture pre_view merchant_scene merchant_blend open_mode target repair secondary_control button_up nav png_sha256","receipt")
        arm,orientation=case.split("-")
        expected=(SCHEMA,BASE,TREES[arm],arm,orientation,list(SIZE[orientation]),MAIN[arm],
                  "4.8.stable.official.6b1d9928d","gl_compatibility","X11","llvmpipe",TICK)
        need(tuple(row[k] for k in ("schema","base","product_tree","arm","orientation","size","main","engine","renderer","display","device","tick"))==expected,"Wrong experiment stamp")
        need(row["fixture"]==FIXTURE and row["fixture"]["seen"] is False and row["fixture"]["intro_done"] is True and type(row["fixture"]["boots"]) in (int,float),
             "Nonce day 3 setup differs")
        need(row["target"]=="arms_port" and row["button_up"] is True and row["secondary_control"] is True,"Action never resolved in the native UI")
        merchant_blend=row["merchant_blend"]
        need(row["merchant_scene"] is (arm=="A") and type(merchant_blend) in (float,int)
             and math.isfinite(merchant_blend) and abs(merchant_blend-(1. if arm=="A" else 0.))<1e-5,
             "Unexpected merchant camera transition")
        need(row["open_mode"]==("greeting" if arm=="A" else "repair_sheet"),"Wrong panel")
        need(all(isinstance(row[k],str) and HEX.fullmatch(row[k]) for k in ("pre_view","png_sha256")),"Invalid digest receipt")
        repair=row["repair"]
        exact_keys(repair,"present enabled safe hit_px","repair")
        need(all(repair[k] is (arm=="B") for k in ("present","enabled","safe")),"Wrong native repair control")
        def valid_hit(metric):
            return type(metric) is list and len(metric)==2 and all(type(x) in (float,int) and math.isfinite(x) and
                   43.99<=x<=max(SIZE[orientation]) for x in metric)
        need(repair["hit_px"]==[] if arm=="A" else valid_hit(repair["hit_px"]),"Repair target too small or inconsistent")
        nav=row["nav"]
        if arm=="B":
            exact_keys(nav,"PortTrade PortBack returned","navigation")
            need(nav["returned"] is True and valid_hit(nav["PortTrade"]) and valid_hit(nav["PortBack"]),
                 "Dock shop/back navigation or hit target failed")
        else:
            need(nav=={},"Unexpected extra A interaction")
        img=png_bytes(p/"dock.png",SIZE[orientation])
        need(sha256(img).hexdigest()==row["png_sha256"],"Image bytes do not match engine receipt")
        size_total+=len(img)+meta.stat().st_size
        seen[case]=row
    need(size_total<=CAP,"Four-image budget exceeded")
    for orientation in SIZE:
        a,b=(seen[f"{arm}-{orientation}"] for arm in "AB")
        need(a["pre_view"]==b["pre_view"],"Pre-tap camera / target / size differs across A and B")
        need(a["png_sha256"]!=b["png_sha256"],"Same photo mislabeled as A/B")
    return seen

if __name__=="__main__":
    try:
        verify(Path(sys.argv[1]))
        print("PORT_OPTICS:SEALED four native PNG receipts; human comparison still required")
    except (IndexError,OSError,ValueError,TypeError) as err:
        print(f"PORT_OPTICS:REJECT {err}",file=sys.stderr)
        raise SystemExit(1)
