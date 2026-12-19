"""Produce two real-frame contact sheets plus a clean receipt; do not touch Godot."""
import argparse
import hashlib
from io import BytesIO
import json
from pathlib import Path
import re
import stat
from zipfile import ZIP_STORED, ZipFile

from PIL import Image, ImageChops, ImageDraw

BASE = "c525c7961a8b62ef1626d6a2c4d22bb561cf00da"
BASE_TREE = "c0ec9d7625f9c8e98a9fc72370a8b0856354b3c3"
CANDIDATE_TREE = "661426c0f1ef097cd350d52de01f3bd1e9090864"
CINEMA_SHA256 = "0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb"
FIXTURE_SHA256 = "3f824b7e974b311b1d8893e0b2146d6e520cd6bfb0b5702eeeb2ac90525fa268"

def need(ok,message):
    if not ok:
        raise ValueError(message)

def regular(root,name,cap):
    need(root.is_absolute() and root.is_dir() and root.resolve(strict=True)==root,"noncanonical evidence directory")
    path=root/name
    need(path.resolve(strict=True)==path,"aliased evidence path")
    meta=path.lstat()
    need(stat.S_ISREG(meta.st_mode) and meta.st_nlink==1 and 0<meta.st_size<=cap,"unexpected evidence file shape")
    return path.read_bytes()

SZ = {"H":(1056,594),"V":(390,844)}
ROWS = ("rampa","almacen","cruce","darsena")
NAMES = ("Rampa por acceso sur","Almacén tapiado","Cruce sin cartel flotante","Dársena sin instalar")
LIMIT = 5 * 1024**2
ENGINE_FIELDS = {"major":4,"minor":8,"patch":0,"status":"stable","build":"official"}
RENDER_FIELDS = ("engine","display","render_method","render_driver","adapter","main_unpaused","locale","quality",
                 "seed","field_seed","day","day_clock")
TAPS = {
    "rampa":[("quicio","civic_ramp","civic_ramp"),("riel","civic_ramp","civic_ramp"),("antiguo-poste","",""),("agua","","")],
    "almacen":[("tablon-izquierda","stockroom","civic_warehouse"),("tablon-derecha","stockroom","civic_warehouse"),
               ("persiana","stockroom","civic_warehouse"),("placa-fachada","stockroom","civic_warehouse"),("suelo","","")],
    "cruce":[("barrera","gate","work_gate")],
    "darsena":[("cimiento","dispatch","work_dispatch"),("suelo","",""),("agua","","")],
}

def sha(x):
    return hashlib.sha256(x).hexdigest()

def verified_portrait_quote(image, control, title_rect):
    w,h=image.size
    need(isinstance(title_rect,list) and len(title_rect)==4 and all(type(v) is int for v in title_rect),
         "portrait quote title rectangle missing")
    left,top,width,height=title_rect
    need(18<=width<=360 and 12<=height<=100 and 0<=left<=w-width and 0<=top<=h-height,
         "portrait quote title outside actual frame")
    def changed_at(x,y,pixel):
        return max(abs(a-b) for a,b in zip(pixel,control.getpixel((x,y)),strict=True))>=20
    colors=set()
    changed=0
    for j in range(1,32):
        for i in range(1,32):
            x,y=(w*i+16)//32,(h*j+16)//32
            rgb=image.getpixel((x,y))
            colors.add(rgb)
            changed+=changed_at(x,y,rgb)
    need(len(colors)>=32 and changed>=50,"portrait quote blank or still shows the unchanged world")
    ink=shade=new_ink=0
    for y in range(top,top+height,2):
        for x in range(left,left+width,2):
            r,g,b=image.getpixel((x,y))
            light=(r*54+g*183+b*19)>>8
            if light>=145:
                ink+=1
                new_ink+=changed_at(x,y,(r,g,b))
            shade+=light<=95
    need(ink>=8 and shade>=12 and new_ink>=6,"portrait quote missing readable title contrast")
    return {"title_rect":title_rect,"dense_rgb":len(colors),"changed_samples":changed,"title_ink":ink,
            "title_shadow":shade,"title_new_ink":new_ink}


def validate(receipt_dir, arm, profile):
    row = json.loads(regular(receipt_dir,"receipt.json",40*1024))
    w,h = SZ[profile]
    need(row.get("base")==BASE and row.get("cinema_sha256")==CINEMA_SHA256,"stale capture: only Test #122 Cinema Grid")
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
    portrait_meta={}
    for f in row["frames"]:
        key=f["key"]
        need(key in expected and f["file"]==f"{key}.png" and f["pixel_dims"]==[w,h]
             and f.get("camera")=="world.cam","invalid frame filename or geometry/camera")
        need(key not in frames,"duplicate frame")
        raw=regular(receipt_dir,f["file"],2*1024**2)
        digest=sha(raw)
        need(f.get("sha256")==digest,"raw PNG SHA-256 disagrees with capture receipt")
        with Image.open(BytesIO(raw)) as im:
            need(im.format=="PNG" and im.size==(w,h),"received image disagrees with native capture geometry")
            rgb=im.convert("RGB")
            if arm=="B" and profile=="V" and key.endswith("-ficha"):
                portrait_meta[key]=f.get("title_rect")
            else:
                sample=rgb.resize((9,9))
                need(len({sample.getpixel((x,y)) for x in range(9) for y in range(9)})>6,"blank image")
        frames[key]=rgb
        evidence.append({"key":key,"pixel_dims":[w,h],"camera":f["camera"],"raw_png_sha256":digest})
    need(set(frames)==expected,"missing evidence frames")
    if portrait_meta:
        for witnessed in evidence:
            key=witnessed["key"]
            if key in portrait_meta:
                before=frames[key.removesuffix("-ficha")+"-mundo"]
                witnessed["portrait_quote"]=verified_portrait_quote(frames[key],before,portrait_meta[key])
    need({f.name for f in receipt_dir.iterdir()}=={"receipt.json"}|{f"{key}.png" for key in expected},"extra evidence files")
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
        if key=="cruce":
            need(c["floating_notice"]==(arm=="A"),"wrong A/B gate notice")
            summary["floating_notice"]=c["floating_notice"]
        if arm=="B":
            actual=[(t["label"],t["hit"],t["overlay"]) for t in summary["taps"]]
            need(actual==TAPS[key] and c["closed_without_cost"] and not c["quote"]["enabled"],f"Bad hit/quote evidence: {key}")
            permitted=("title","enabled","fee") if key in ("darsena","cruce") else ("title","enabled","materials")
            summary["quote"]={k:c["quote"][k] for k in permitted}
            need(key not in ("darsena","cruce") or summary["quote"]["fee"]=={"darsena":3235,"cruce":215}[key],"wrong existing work fee")
            summary["closed_without_cost"]=True
        else:
            need(len(summary["taps"])==1,"baseline needs one physical matching tap per site")
            if key in ("cruce","darsena"):
                expect=("barrera","gate","") if key=="cruce" else ("cimiento","","")
                t=summary["taps"][0]
                need((t["label"],t["hit"],t["overlay"])==expect,"old physical baseline cannot be replaced by an arbitrary tap")
            else:
                summary["baseline_scope"]="comparación de aspecto, no de interacción"
        cases.append(summary)
    clean={k:row[k] for k in (*RENDER_FIELDS,"base","cinema_sha256","arm","profile","physical","canvas")}
    clean["engine"]={k:engine[k] for k in (*ENGINE_FIELDS,"hash")}
    expected_pay={} if arm=="A" else {key:{"kind":"gui_touch","fee":fee,"closed":True} for key,fee in (("darsena",3235),("cruce",215))}
    need(row["paid_touch"]==expected_pay,"missing funded GUI touch result")
    return frames, clean | {"cases":cases,"frames":evidence,"paid_touch":expected_pay}

def compare(entries, arms, profiles=tuple(SZ)):
    all_rec=[receipt for _,receipt in entries.values()]
    lead=all_rec[0]
    for rec in all_rec[1:]:
        need(all(lead[k]==rec[k] for k in RENDER_FIELDS),"quality/renderer/time changed between captures")
    if len(arms)==2:
        for profile in profiles:
            # Required visible deltas must not be byte/RGB-identical. Motion or
            # noise differences may still pass this gate; human review required.
            for scene in ("rampa","cruce","darsena"):
                key=scene+"-mundo"
                a=entries[("A",profile)][0][key]
                b=entries[("B",profile)][0][key]
                need(ImageChops.difference(a,b).getbbox() is not None,"identical visible delta: manual inspection required")
            A=entries[("A",profile)][1]["cases"]
            B=entries[("B",profile)][1]["cases"]
            for a,b in zip(A,B,strict=True):
                need(a["scene"]==b["scene"] and a["heading"]==b["heading"] and a["camera_fov"]==b["camera_fov"],
                     "not a paired scene")
                for name in ("pose","camera"):
                    need(max(abs(x-y) for x,y in zip(a[name],b[name],strict=True))<.055,"A/B viewpoints differ")

def plate(entries, profile, arms, quality, partial=False):
    w,h=SZ[profile]
    cols=[("B","mundo","DESPUÉS · mundo"),("B","ficha","DESPUÉS · ficha")]
    if "A" in arms:
        cols.insert(0,("A","mundo","ANTES · mundo"))
    banner="TEST · "+profile+(" · ANTES / DESPUÉS" if "A" in arms else " · CONFIRMATORIO B · SIN ANTES")
    if partial:
        banner="PARCIAL H · SOLO REVISOR · NO ENTREGA"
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

def pack(roots, seal, out, *, h_review_only=False):
    need((seal.get("base"),seal.get("base_tree"),seal.get("candidate_tree"),seal.get("fixture_sha256"))
         ==(BASE,BASE_TREE,CANDIDATE_TREE,FIXTURE_SHA256),"unexpected exact source attestation")
    need(re.fullmatch(r"[a-f0-9]{40}",seal["transport"]),"unsealed transport")
    arms=("A","B")
    profiles=("H",) if h_review_only else tuple(SZ)
    need(roots.resolve(strict=True)==roots and {d.name for d in roots.iterdir()}=={f"{a}-{o}" for a in arms for o in profiles},
         "unexpected raw profile set")
    entries={(a,o):validate(roots/f"{a}-{o}",a,o) for a in arms for o in profiles}
    compare(entries,arms,profiles)
    header={k:seal[k] for k in ("base","base_tree","candidate_tree","fixture_sha256","transport")}
    header["status"]="partial_h_review_only" if h_review_only else "complete_hv_review_required"
    header["scope"]=("PARCIAL H · solo revisión · no valida V ni autoriza entrega o mezcla. " if h_review_only else "") \
        +"A/B de día; guardado, Brecha, iPhone y FPS no verificados"
    header["captures"]=[receipt for _,receipt in entries.values()]
    for quality in (82,76,70,64):
        images={f"obras-{o}.jpg":plate(entries,o,arms,quality,h_review_only) for o in profiles}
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
    raise SystemExit("Over 5 MiB. No ZIP written; no automatic fallback.")

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--captures",type=Path,required=True)
    p.add_argument("--source-seal",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--h-review-only",action="store_true")
    opt=p.parse_args()
    need(not opt.output.exists(),"output already exists")
    pack(opt.captures,json.loads(opt.source_seal.read_text()),opt.output,h_review_only=opt.h_review_only)

if __name__=="__main__":
    main()
