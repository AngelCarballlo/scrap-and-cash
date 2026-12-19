"""Produce two real-frame contact sheets plus a clean receipt; do not touch Godot."""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import re
from zipfile import ZIP_STORED, ZipFile

from PIL import Image, ImageDraw

from seal_sources import BASE, BASE_TREE, CINEMA, CINEMA_SHA256, SOUNDSTAGE, HERE, TABLE, git_blob, need

SZ = {"H":(1056,594),"V":(390,844)}
ROWS = ("rampa","almacen","darsena")
NAMES = ("Rampa por acceso sur","Almacén tapiado","Dársena sin instalar")
LIMIT = 5 * 1024**2
ENGINE_FIELDS = {"major":4,"minor":8,"patch":0,"status":"stable","build":"official"}
RENDER_FIELDS = ("engine","display","render_method","render_driver","adapter","main_unpaused","locale","quality",
                 "seed","field_seed","day","day_clock")
TAPS = {
    "rampa":[("quicio","civic_ramp","civic_ramp"),("riel","civic_ramp","civic_ramp"),("antiguo-poste","",""),("agua","","")],
    "almacen":[("tablon-izquierda","stockroom","civic_warehouse"),("tablon-derecha","stockroom","civic_warehouse"),
               ("persiana","stockroom","civic_warehouse"),("placa-fachada","stockroom","civic_warehouse"),("suelo","","")],
    "darsena":[("cimiento","dispatch","work_dispatch"),("suelo","",""),("agua","","")],
}

def sha(x):
    return hashlib.sha256(x).hexdigest()

def validate(receipt_dir, arm, profile):
    row = json.loads((receipt_dir/"receipt.json").read_text())
    w,h = SZ[profile]
    need(row.get("base")==BASE and row.get("cinema_sha256")==CINEMA_SHA256,"stale capture: only Test #117 Cinema Grid")
    need(row["arm"]==arm and row["profile"]==profile and row["physical"]==[w,h],"wrong arm/profile")
    engine=row.get("engine")
    need(isinstance(engine,dict) and all(type(engine.get(k)) is type(v) and engine[k]==v for k,v in ENGINE_FIELDS.items())
         and isinstance(engine.get("hash"),str) and re.fullmatch(r"6b1d9928d[0-9a-f]{0,31}",engine["hash"]),
         "unapproved engine: fields/build hash required, not the display string")
    need(isinstance(row.get("display"),str) and row["display"].lower() not in ("headless","")
         and row.get("render_method")=="gl_compatibility" and row.get("render_driver")=="opengl3"
         and row.get("main_unpaused") is True,"unapproved engine or backend/focus")
    need(row["seed"]==row["field_seed"]==114203 and row["day"]==4 and row["day_clock"]==210,
         "non-reproducible day/seed")
    need([c["scene"] for c in row["cases"]]==list(ROWS),"wrong worksite set")
    expected = {f"{s}-mundo" for s in ROWS} | ({f"{s}-ficha" for s in ROWS} if arm=="B" else set())
    frames={}
    evidence=[]
    for f in row["frames"]:
        key=f["key"]
        need(key in expected and f["file"]==f"{key}.png" and f["pixel_dims"]==[w,h]
             and f.get("camera")=="world.cam","invalid frame filename or geometry/camera")
        need(key not in frames,"duplicate frame")
        raw=(receipt_dir/f["file"]).read_bytes()
        digest=sha(raw)
        need(f.get("sha256")==digest,"raw PNG SHA-256 disagrees with capture receipt")
        with Image.open(BytesIO(raw)) as im:
            need(im.format=="PNG" and im.size==(w,h),"received image disagrees with native capture geometry")
            rgb=im.convert("RGB")
            sample=rgb.resize((9,9))
            need(len({sample.getpixel((x,y)) for x in range(9) for y in range(9)})>6,"blank image")
        frames[key]=rgb
        evidence.append({"key":key,"pixel_dims":[w,h],"camera":f["camera"],"raw_png_sha256":digest})
    need(set(frames)==expected,"missing evidence frames")
    cases=[]
    for c in row["cases"]:
        key=c["scene"]
        need(c["cash"]==3234,"unexpected balance")
        summary={k:c[k] for k in ("scene","pose","heading","camera","camera_fov","cash")}
        summary["taps"]=[]
        for t in c["taps"]:
            x,y=t["pixel"]
            need(0<=x<w and 0<=y<h,"offscreen physical sample")
            need(t.get("press_received") is True and t.get("release_received") is True,"physical press/release not received")
            summary["taps"].append({k:t[k] for k in ("label","world","pixel","hit","overlay","press_received","release_received")})
        if key=="rampa":
            need(c["walk"]["steps"]>0 and c["walk"]["distance_to_site"]<=1.65
                 and c["independent_sign"]==(arm=="A"),"wrong approach or sign")
            summary["walk"]={k:c["walk"][k] for k in ("from","steps","distance_to_site")}
            summary["independent_sign"]=c["independent_sign"]
        if arm=="B":
            actual=[(t["label"],t["hit"],t["overlay"]) for t in summary["taps"]]
            need(actual==TAPS[key] and c["closed_without_cost"] and not c["quote"]["enabled"],f"Bad hit/quote evidence: {key}")
            permitted=("title","enabled","fee") if key=="darsena" else ("title","enabled","materials")
            summary["quote"]={k:c["quote"][k] for k in permitted}
            need(key!="darsena" or summary["quote"]["fee"]==3235,"wrong dispatch fee")
            summary["closed_without_cost"]=True
        else:
            need(len(summary["taps"])==1,"baseline needs one physical matching tap per site")
        cases.append(summary)
    clean={k:row[k] for k in (*RENDER_FIELDS,"base","cinema_sha256","arm","profile","physical","canvas")}
    clean["engine"]={k:engine[k] for k in (*ENGINE_FIELDS,"hash")}
    return frames, clean | {"cases":cases,"frames":evidence}

def compare(entries, arms):
    all_rec=[receipt for _,receipt in entries.values()]
    lead=all_rec[0]
    for rec in all_rec[1:]:
        need(all(lead[k]==rec[k] for k in RENDER_FIELDS),"quality/renderer/time changed between captures")
    if len(arms)==2:
        for profile in SZ:
            A=entries[("A",profile)][1]["cases"]
            B=entries[("B",profile)][1]["cases"]
            for a,b in zip(A,B,strict=True):
                need(a["scene"]==b["scene"] and a["heading"]==b["heading"] and a["camera_fov"]==b["camera_fov"],
                     "not a paired scene")
                for name in ("pose","camera"):
                    need(max(abs(x-y) for x,y in zip(a[name],b[name],strict=True))<.055,"A/B viewpoints differ")

def plate(entries, profile, arms, quality):
    w,h=SZ[profile]
    cols=[("B","mundo","DESPUÉS · mundo"),("B","ficha","DESPUÉS · ficha")]
    if "A" in arms:
        cols.insert(0,("A","mundo","ANTES · mundo"))
    banner="TEST · "+profile+(" · ANTES / DESPUÉS" if "A" in arms else " · CONFIRMATORIO B · SIN ANTES")
    sheet=Image.new("RGB",(len(cols)*w,40+len(ROWS)*(h+28)),(22,28,30))
    draw=ImageDraw.Draw(sheet)
    draw.text((10,12),banner,fill="white")
    for j,key in enumerate(ROWS):
        y=40+j*(h+28)
        for i,(arm,view,label) in enumerate(cols):
            x=i*w
            draw.text((x+10,y+5),NAMES[j]+" · "+label,fill="white")
            sheet.paste(entries[(arm,profile)][0][key+"-"+view],(x,y+28))
    stream=BytesIO()
    sheet.save(stream,format="JPEG",quality=quality,subsampling=0,optimize=True)
    return stream.getvalue()

def pack(roots, seal, out, confirm_only):
    need((seal.get("base"),seal.get("base_tree"),seal.get("soundstage_blob"),seal.get("cinema_blob"),seal.get("cinema_sha256"))
         ==(BASE,BASE_TREE,SOUNDSTAGE,CINEMA,CINEMA_SHA256),"unexpected base manifest: requires Test #117 Cinema Grid")
    need(seal["construction_manifest_sha256"]==sha(TABLE.read_bytes())
         and seal["capture_fixture_blob"]==git_blob(HERE/"day_work_optics.gd"),"wrong construction/fixture seal")
    need(set(seal["arms"]) in ({"A","B"},{"B"}),"invalid source arms")
    arms=("B",) if confirm_only else ("A","B")
    need(set(arms)<=set(seal["arms"]),"missing source arm seal")
    entries={(a,o):validate(roots/f"{a}-{o}",a,o) for a in arms for o in SZ}
    compare(entries,arms)
    header={k:seal[k] for k in ("base","base_tree","soundstage_blob","cinema_blob","cinema_sha256","construction_manifest_sha256","capture_fixture_blob")}
    header["scope"]="B confirmatorio, sin antes" if confirm_only else "A/B de día"
    header["captures"]=[receipt for _,receipt in entries.values()]
    for quality in (82,76,70,64):
        images={f"obras-{o}.jpg":plate(entries,o,arms,quality) for o in SZ}
        final=header | {"sheets":{name:{"sha256":sha(x),"bytes":len(x)} for name,x in images.items()}}
        z=BytesIO()
        with ZipFile(z,"w",compression=ZIP_STORED) as zip_:
            for name,img in images.items():
                zip_.writestr(name,img)
            zip_.writestr("recibo.json",json.dumps(final,ensure_ascii=False,separators=(",",":")))
        if z.tell()<=LIMIT:
            with out.open("xb") as f:
                f.write(z.getvalue())
            return
    raise SystemExit("Over 5 MiB. No ZIP written; use --confirm-only for a clearly labelled B-only proof.")

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--captures",type=Path,required=True)
    p.add_argument("--source-seal",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--confirm-only",action="store_true")
    opt=p.parse_args()
    need(not opt.output.exists(),"output already exists")
    pack(opt.captures,json.loads(opt.source_seal.read_text()),opt.output,opt.confirm_only)

if __name__=="__main__":
    main()
