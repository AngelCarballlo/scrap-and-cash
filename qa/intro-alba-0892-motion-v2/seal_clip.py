"""One private lossless spool -> one silent clip and closed receipt."""
from fractions import Fraction
from hashlib import sha256
import json
from pathlib import Path
import re
import shutil
import stat
import struct
import subprocess as sp
import sys
import zlib

BASE="0892c37496235ba83a2a48fab736502458140db7"
TREE="0855d8f0d8d59d568b07e72af41cf5a4a3db806e"
CINEMA="597b92bbb19942825d1364d82593d0e0560b94fd"
STILL_SOURCE={"base":"95231dad552a4c74461027918794de42a076472f","tree":"292952767a2887f4190fa1d82962746bc1b52ade","cinema_blob":"6d875e690df58dffd3a4e5d908bbfcfe3e9cffce","profile":"B-V"}
PATCH="5e38c1635aa8bfc41af4d5b893f7493a2efbe6fb365a3864dd9fc94aac3a2fb6"
ENGINE="4.8.stable.official.6b1d9928d"
FFMPEG="/usr/bin/ffmpeg"
FFPROBE="/usr/bin/ffprobe"
FIRST,LAST=1836,2087
COUNT=LAST-FIRST+1
W,H,FPS=390,844,24
DURATION=Fraction(COUNT,FPS)
FRAME_BYTES=W*H*3
MAGIC=b"SCRPALB\2"
PACKET_CAP=1<<20
SPOOL_CAP=256<<20
FINAL_CAP=6<<20
CLIP="intro-alba-B-V-v2.mp4"
COMPOSITE=(1836,1870,1908,1992,2028,2038,2039,2040,2070,2087)
MASKS={1836:0,1870:0,1908:0,1992:4,2028:6,2038:6,2039:6,2040:7,2043:7,2070:7,2087:7}
# Compare live light readings against the exact earlier B/V receipt, not A or a predicted image.
LIGHTS={'1870':(0.0, 0.06739, 0.57),
        '1908':(0.69216, 0.09112, 0.57),
        '1992':(1.04, 0.14306, 0.5722),
        '2028':(1.04, 0.22532, 0.62397),
        '2038':(1.04, 0.26141, 0.64786),
        '2039':(1.04, 0.26528, 0.65042),
        '2043':(1.04, 0.28113, 0.66094),
        '2070':(1.00873, 0.4001, 0.74086)}
BACKEND={'audio_driver': 'Dummy', 'display': 'X11', 'engine_build': 'official', 'engine_hash': '6b1d9928daae3867beddb1110a99468b4b09cf34', 'engine_major': 4, 'engine_minor': 8, 'engine_patch': 0, 'engine_status': 'stable', 'render_driver': 'opengl3', 'render_method': 'gl_compatibility'}
SILENCE={'film_effect_player': False, 'film_score_cues': 0, 'film_score_player': False, 'master_muted': True, 'music_muted': True, 'muted': True, 'reduced': False, 'world_fx_playing': 0, 'world_score_playing': 0}

# Samples are 7x7 averaged RGB8 of the stills' true root image, before H.264.
# Positions are fixed by the native B/V PNGs and their directly recorded receipt.
STILL_RECEIPT_SHA256='c19ddbd474c1f61565c600d266c89290b91c531de0a0869e6a8dd15e0029e92c'
POSE_FIELDS=('uv', 'visor', 'battery', 'head_pitch', 'fov', 'canvas', 'source')
PHOTO={'1908': {'png': 'da6178033ff36b9e76f46b950592b471b1142d0a2b82f112399c737bb14ecd5e',
          'pose': {'uv': [[0.411120146512985, 0.501051068305969],
                          [0.590501725673676, 0.498929649591446],
                          [0.494425296783447, 0.319659054279327],
                          [0.271480023860931, 0.263095051050186]],
                   'visor': [0.179503321647644, 0.349702954292297, 0.7852703332901, 0.460090070962906],
                   'battery': [0.291711241006851, 0.293601781129837, 0.695517301559448, 0.339772552251816],
                   'head_pitch': 0.569999966770411,
                   'fov': 42.8016395568848,
                   'canvas': [390.0, 844.0],
                   'source': [390, 844]},
          'composite': [20, 4],
          'samples': [(112, 345, 8, (255.0, 194.918367, 42.734694)),
                      (208, 410, 8, (4.0, 15.0, 27.0)),
                      (217, 477, 8, (8.387755, 31.571429, 54.428571)),
                      (296, 542, 8, (135.020408, 76.367347, 27.22449)),
                      (300, 489, 8, (8.0, 32.0, 55.0)),
                      (198, 273, 8, (29.653061, 33.530612, 29.857143)),
                      (336, 39, 8, (94.979592, 118.77551, 137.857143)),
                      (58, 625, 14, (69.77551, 48.0, 32.0))]},
 '2039': {'png': '0b2829c47d3be0c13e288a1b2a99a39af90406108bc7d6fc20e70f3e7e7f9334',
          'pose': {'uv': [[0.364309817552567, 0.504085719585419],
                          [0.636437773704529, 0.495891809463501],
                          [0.467840015888214, 0.24591101706028],
                          [0.12078645825386, 0.176360219717026]],
                   'visor': [0.0319631695747375, 0.287702053785324, 0.923304796218872, 0.439678162336349],
                   'battery': [0.177291765809059, 0.212780028581619, 0.756222546100616, 0.271023958921432],
                   'head_pitch': 0.569999966770411,
                   'fov': 50.1012916564941,
                   'canvas': [390.0, 844.0],
                   'source': [390, 844]},
          'composite': [20, 4],
          'samples': [(189, 413, 8, (0.0, 14.0, 29.0)),
                      (180, 201, 8, (113.0, 255.0, 143.0)),
                      (46, 145, 8, (120.0, 255.0, 248.0)),
                      (115, 306, 8, (255.0, 241.020408, 53.102041)),
                      (188, 503, 8, (6.0, 38.0, 66.0)),
                      (309, 544, 8, (7.0, 38.0, 66.285714)),
                      (310, 604, 8, (184.877551, 104.469388, 35.244898)),
                      (346, 64, 8, (104.530612, 139.714286, 163.469388)),
                      (40, 690, 14, (103.44898, 72.387755, 47.530612))]},
 '2070': {'png': 'f5687dc9dbb37f98b3a0de02852aeea80093134b95a5d0fa608a775b2bba8dfa',
          'pose': {'uv': [[0.363715589046478, 0.503249645233154],
                          [0.636707723140717, 0.496740192174911],
                          [0.477640271186829, 0.263249069452286],
                          [0.147566258907318, 0.203165724873543]],
                   'visor': [0.0435753762722015, 0.306622684001923, 0.923373579978943, 0.427503287792206],
                   'battery': [0.196650102734566, 0.23811936378479, 0.756413280963898, 0.28021040558815],
                   'head_pitch': 0.410580191761255,
                   'fov': 50.9583129882812,
                   'canvas': [390.0, 844.0],
                   'source': [390, 844]},
          'composite': [20, 4],
          'samples': [(138, 422, 8, (127.0, 255.0, 251.0)),
                      (246, 420, 8, (127.0, 255.0, 251.0)),
                      (180, 222, 8, (113.0, 255.0, 143.0)),
                      (55, 171, 8, (120.0, 255.0, 249.0)),
                      (115, 301, 8, (255.0, 253.55102, 66.081633)),
                      (198, 509, 8, (5.428571, 22.571429, 42.428571)),
                      (305, 556, 8, (8.285714, 41.0, 72.0)),
                      (310, 619, 8, (229.020408, 129.795918, 48.857143)),
                      (344, 69, 8, (112.306122, 150.734694, 175.653061)),
                      (42, 706, 14, (122.204082, 85.55102, 57.326531))]}}

class Bad(Exception):
    pass

def need(ok,code):
    if not ok:
        raise Bad(code)

def official_version(ver):
    return re.fullmatch(r"7:6\.1\.1-3ubuntu5(?:\.[0-9]+)?",ver) is not None

def size(path,cap):
    info=path.lstat()
    need(stat.S_ISREG(info.st_mode) and info.st_nlink==1 and 0<info.st_size<=cap,"FILES")
    return info.st_size

def read_exact(reader, n):
    data=reader.read(n)
    need(len(data)==n,"SPOOL")
    return data

def frames(reader, start=FIRST, last=LAST, frame_bytes=FRAME_BYTES):
    need(read_exact(reader,len(MAGIC))==MAGIC,"SPOOL")
    for tick in range(start,last+1):
        mark,n=struct.unpack("<II",read_exact(reader,8))
        need(mark==tick and 1<=n<=PACKET_CAP,"SPOOL")
        inner=zlib.decompressobj()
        try:
            frame=inner.decompress(read_exact(reader,n),frame_bytes+1)
        except zlib.error:
            raise Bad("DEFLATE") from None
        need(len(frame)==frame_bytes and inner.eof and not inner.unused_data and not inner.unconsumed_tail,"DEFLATE")
        yield frame
    need(reader.read(1)==b"","SPOOL")

def check_pose(tick, observed):
    limits={"uv":.00055,"visor":.00055,"battery":.00055,"head_pitch":.002,"fov":.025,"canvas":0,"source":0}
    need(type(observed) is dict and set(observed)==set(POSE_FIELDS),"STILL_POSE")
    def matches(got,want,tol):
        if type(want) is list:
            return type(got) is list and len(got)==len(want) and all(matches(a,b,tol) for a,b in zip(got,want))
        return type(got) in (float,int) and abs(got-want)<=tol
    need(all(matches(observed[k],v,limits[k]) for k,v in PHOTO[tick]["pose"].items()),"STILL_POSE")
    return True

def photo_match(tick,pixels):
    need(len(pixels)==FRAME_BYTES,"STILL_SIZE")
    target=PHOTO[tick]
    peak=0.
    for x,y,tol,rgb in target["samples"]:
        indexes=[(W*j+i)*3 for j in range(y-3,y+4) for i in range(x-3,x+4)]
        observed=[sum(pixels[k+c] for k in indexes)/49 for c in range(3)]
        delta=max(abs(a-b) for a,b in zip(observed,rgb))
        need(delta<=tol,"STILL_PIXELS")
        peak=max(peak,delta)
    return {"png_reference_sha256":target["png"],"frame_rgb_sha256":sha256(pixels).hexdigest(),
            "compared_rgb_boxes":len(target["samples"]),"max_rgb_delta":round(peak,4)}

def capture_receipt(data):
    def intish(v):
        # Godot may serialize exactly integral values as JSON numbers with decimals.
        return type(v) in (float,int) and abs(v)<=2147483648 and int(v)==v
    need(len(data)<=8192,"DRAW_META")
    r=json.loads(data)
    need(type(r)==dict and set(r)=={"schema","ticks","canvas","matches","marks","field_seed","preroll_ticks","preroll_draws","lights","backend","runtime","poses"},"DRAW_META")
    need(type(r["schema"]) is int and r["schema"]==3 and intish(r["ticks"]) and r["ticks"]==COUNT,"DRAW_META")
    need(r["canvas"]==[W,H] and all(intish(x) for x in r["canvas"]) and intish(r["field_seed"]) and r["field_seed"]==1403604847,"DRAW_META")
    need(r["marks"]=={str(k):v for k,v in MASKS.items()} and all(intish(x) for x in r["marks"].values()),"MARKS")
    m=r["matches"]
    need(type(m)==dict and set(m)=={str(k) for k in COMPOSITE},"COMPOSITE")
    need(all(type(v)==list and len(v)==2 and all(intish(x) for x in v) and 18<=v[0]<=20 and 2<=v[1]<=4 for v in m.values()),"COMPOSITE")
    need(intish(r["preroll_ticks"]) and r["preroll_ticks"]==FIRST-1 and intish(r["preroll_draws"]) and r["preroll_draws"]==0,"PREROLL")
    need(type(r["backend"]) is dict and r["backend"]==BACKEND
         and all(intish(r["backend"][k]) for k in ("engine_major","engine_minor","engine_patch")),"BACKEND")
    runtime=r["runtime"]
    need(type(runtime) is dict and set(runtime)=={"entry","last","checked_ticks","checked_after_draw"},"RUNTIME")
    for marker in ("entry","last"):
        got=runtime[marker]
        need(type(got) is dict and got==SILENCE,"MUTE")
        for k,v in SILENCE.items():
            need(type(got[k]) is bool if type(v) is bool else intish(got[k]),"MUTE")
    need(intish(runtime["checked_ticks"]) and runtime["checked_ticks"]==LAST
         and intish(runtime["checked_after_draw"]) and runtime["checked_after_draw"]==COUNT,"RUNTIME")
    f=r["lights"]
    need(type(f) is dict and set(f)==set(LIGHTS),"LIGHT")
    for k,target in LIGHTS.items():
        v=f[k]
        need(type(v) is list and len(v)==3 and all(type(x) in (float,int) and abs(x-y)<=.003 for x,y in zip(v,target)),"LIGHT")
    need(type(r["poses"]) is dict and set(r["poses"])==set(PHOTO),"STILL_POSE")
    for tick in PHOTO:
        check_pose(tick,r["poses"][tick])
        need(m[tick]==PHOTO[tick]["composite"],"STILL_COMPOSITE")
    return r

def validate_probe(p):
    ss=p["streams"]
    need(len(ss)==1,"STREAM")
    s=ss[0]
    need([s[k] for k in ("codec_type","codec_name","pix_fmt","width","height","avg_frame_rate","r_frame_rate")]==["video","h264","yuv420p",W,H,"24/1","24/1"],"STREAM")
    base=Fraction(s["time_base"])
    need(base>0 and s["duration_ts"]*base==DURATION and Fraction(p["format"]["duration"])==DURATION,"DURATION")
    rendered=p["frames"]
    need(len(rendered)==COUNT,"FRAMES")
    need(all(type(f["pts"]) is int and f["pts"]*base==Fraction(i,FPS) for i,f in enumerate(rendered)),"PTS")

def digest(path):
    with path.open("rb") as f:
        from hashlib import file_digest
        return file_digest(f,"sha256").hexdigest()

def encode(raw, output, log):
    command=[FFMPEG,"-nostdin","-hide_banner","-loglevel","error","-nostats","-xerror",
             "-protocol_whitelist","pipe","-f","rawvideo","-pixel_format","rgb24","-video_size","390x844",
             "-framerate","24","-i","pipe:0","-map","0:v:0","-an","-sn","-dn","-map_metadata","-1","-map_chapters","-1",
             "-c:v","libx264","-preset","veryfast","-crf","18","-maxrate","1800k","-bufsize","3600k","-threads","2",
             "-pix_fmt","yuv420p","-movflags","+faststart","-n",str(output)]
    highlights=set()
    references={}
    with raw.open("rb") as f, log.open("ab") as stderr, sp.Popen(command,stdin=sp.PIPE,stdout=sp.DEVNULL,stderr=stderr) as encoder:
        try:
            for tick,pixels in enumerate(frames(f), FIRST):
                if tick in COMPOSITE:
                    # Reject blank capture, not genuine dark scenery. No minimum luminance.
                    grid=[pixels[i:i+3] for i in range(0,len(pixels)-3,127*3)]
                    need(len(set(grid))>1,"FLAT")
                    highlights.add(sha256(pixels).digest())
                if str(tick) in PHOTO:
                    references[str(tick)]=photo_match(str(tick),pixels)
                need(encoder.stdin.write(pixels)==FRAME_BYTES,"ENCODER")
            need(len(highlights)>=3 and set(references)==set(PHOTO),"STALE")
            encoder.stdin.close()
            need(encoder.wait(timeout=25)==0,"ENCODER")
        except Exception:
            encoder.kill()
            raise
    return references

def probe(path):
    c=sp.run([FFPROBE,"-v","error","-protocol_whitelist","file","-format_whitelist","mov,mp4,m4a,3gp,3g2,mj2",
              "-show_streams","-show_frames","-show_format","-show_entries",
              "stream=codec_type,codec_name,pix_fmt,width,height,avg_frame_rate,r_frame_rate,time_base,duration_ts:frame=pts:format=duration",
              "-of","json",str(path)],capture_output=True,timeout=25)
    need(c.returncode==0 and not c.stderr and 0<len(c.stdout)<=1000000,"DECODE")
    validate_probe(json.loads(c.stdout))

def run(root, out, apt_version, commit, tree):
    need(all(re.fullmatch(r"[a-f0-9]{40}",v) for v in (commit,tree)),"TRANSPORT")
    need(official_version(apt_version),"UBUNTU_FFMPEG")
    source=root/"raw"
    need(not source.is_symlink() and sorted(p.name for p in source.iterdir())==["draw.json","frames.pack"],"FILES")
    spool=source/"frames.pack"
    size(spool,SPOOL_CAP)
    meta=source/"draw.json"
    size(meta,8192)
    checks=capture_receipt(meta.read_bytes())
    staging=root/"private"/CLIP
    comparisons=encode(spool,staging,root/"private"/"ffmpeg.stderr")
    byte_count=size(staging,FINAL_CAP)
    probe(staging)
    clip_receipt={"schema":3,"base":BASE,"tree":TREE,"cinema_blob":CINEMA,"alba_patch":PATCH,
        "transport":{"commit":commit,"tree":tree},"arm":"B","reduced":False,
        "godot":ENGINE,"ffmpeg_package":apt_version,"ffmpeg_sha256":digest(Path(FFMPEG)),
        "ffprobe_sha256":digest(Path(FFPROBE)),"orientation":"V","width":W,"height":H,"fps":FPS,
        "first_tick":FIRST,"last_tick":LAST,"duration_s":float(DURATION),"frame_count":COUNT,"audio":False,
        "natural_canvas":True,"frame_post_draw":True,"checks":checks,
        "still_reference_source":STILL_SOURCE,"still_reference_receipt_sha256":STILL_RECEIPT_SHA256,"raw_reference_comparisons":comparisons,"sha256":digest(staging),"bytes":byte_count}
    record=(json.dumps(clip_receipt,separators=(",",":"),sort_keys=True,allow_nan=False)+"\n").encode()
    need(len(record)+byte_count<=FINAL_CAP,"FINAL_BUDGET")
    out.mkdir(mode=0o700,exist_ok=False)
    shutil.move(staging,out/CLIP)
    (out/"receipt.json").write_bytes(record)
    need(sorted(p.name for p in out.iterdir())==[CLIP,"receipt.json"],"FILES")

if __name__=="__main__":
    try:
        need(len(sys.argv)==6,"ARGS")
        run(Path(sys.argv[1]), Path(sys.argv[2]), *sys.argv[3:])
    except Bad as e:
        print(f"INTRO_ALBA_MOTION_V2_SEAL:{e}",file=sys.stderr)
        sys.exit(1)
    except (OSError,ValueError,TypeError,KeyError,AttributeError,sp.SubprocessError):
        print("INTRO_ALBA_MOTION_V2_SEAL:INVALID",file=sys.stderr)
        sys.exit(1)
    print("INTRO_ALBA_MOTION_V2_SEAL:OK")
