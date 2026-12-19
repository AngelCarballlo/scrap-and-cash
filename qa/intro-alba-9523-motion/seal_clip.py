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

BASE="95231dad552a4c74461027918794de42a076472f"
TREE="292952767a2887f4190fa1d82962746bc1b52ade"
CINEMA="6d875e690df58dffd3a4e5d908bbfcfe3e9cffce"
PATCH="5e38c1635aa8bfc41af4d5b893f7493a2efbe6fb365a3864dd9fc94aac3a2fb6"
ENGINE="4.8.stable.official.6b1d9928d"
FFMPEG="/usr/bin/ffmpeg"
FFPROBE="/usr/bin/ffprobe"
FIRST,LAST=1836,2087
COUNT=LAST-FIRST+1
W,H,FPS=390,844,24
DURATION=Fraction(COUNT,FPS)
FRAME_BYTES=W*H*3
MAGIC=b"SCRPALB\1"
PACKET_CAP=1<<20
SPOOL_CAP=256<<20
FINAL_CAP=6<<20
CLIP="intro-alba-B-V.mp4"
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

def capture_receipt(data):
    def intish(v):
        # Godot may serialize exactly integral values as JSON numbers with decimals.
        return type(v) in (float,int) and abs(v)<=2147483648 and int(v)==v
    need(len(data)<=4096,"DRAW_META")
    r=json.loads(data)
    need(type(r)==dict and set(r)=={"schema","ticks","canvas","matches","marks","field_seed","preroll_ticks","lights","backend","runtime"},"DRAW_META")
    need(type(r["schema"]) is int and r["schema"]==2 and intish(r["ticks"]) and r["ticks"]==COUNT,"DRAW_META")
    need(r["canvas"]==[W,H] and all(intish(x) for x in r["canvas"]) and intish(r["field_seed"]) and r["field_seed"]==1403604847,"DRAW_META")
    need(r["marks"]=={str(k):v for k,v in MASKS.items()} and all(intish(x) for x in r["marks"].values()),"MARKS")
    m=r["matches"]
    need(type(m)==dict and set(m)=={str(k) for k in COMPOSITE},"COMPOSITE")
    need(all(type(v)==list and len(v)==2 and all(intish(x) for x in v) and 18<=v[0]<=20 and 2<=v[1]<=4 for v in m.values()),"COMPOSITE")
    need(intish(r["preroll_ticks"]) and r["preroll_ticks"]==FIRST-1,"PREROLL")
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
    with raw.open("rb") as f, log.open("ab") as stderr, sp.Popen(command,stdin=sp.PIPE,stdout=sp.DEVNULL,stderr=stderr) as encoder:
        try:
            for tick,pixels in enumerate(frames(f), FIRST):
                if tick in COMPOSITE:
                    # Reject blank capture, not genuine dark scenery. No minimum luminance.
                    grid=[pixels[i:i+3] for i in range(0,len(pixels)-3,127*3)]
                    need(len(set(grid))>1,"FLAT")
                    highlights.add(sha256(pixels).digest())
                need(encoder.stdin.write(pixels)==FRAME_BYTES,"ENCODER")
            need(len(highlights)>=3,"STALE")
            encoder.stdin.close()
            need(encoder.wait(timeout=25)==0,"ENCODER")
        except Exception:
            encoder.kill()
            raise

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
    size(meta,4096)
    checks=capture_receipt(meta.read_bytes())
    staging=root/"private"/CLIP
    encode(spool,staging,root/"private"/"ffmpeg.stderr")
    byte_count=size(staging,FINAL_CAP)
    probe(staging)
    clip_receipt={"schema":2,"base":BASE,"tree":TREE,"cinema_blob":CINEMA,"alba_patch":PATCH,
        "transport":{"commit":commit,"tree":tree},"arm":"B","reduced":False,
        "godot":ENGINE,"ffmpeg_package":apt_version,"ffmpeg_sha256":digest(Path(FFMPEG)),
        "ffprobe_sha256":digest(Path(FFPROBE)),"orientation":"V","width":W,"height":H,"fps":FPS,
        "first_tick":FIRST,"last_tick":LAST,"duration_s":float(DURATION),"frame_count":COUNT,"audio":False,
        "natural_canvas":True,"frame_post_draw":True,"checks":checks,"sha256":digest(staging),"bytes":byte_count}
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
        print(f"INTRO_ALBA_MOTION_SEAL:{e}",file=sys.stderr)
        sys.exit(1)
    except (OSError,ValueError,TypeError,KeyError,AttributeError,sp.SubprocessError):
        print("INTRO_ALBA_MOTION_SEAL:INVALID",file=sys.stderr)
        sys.exit(1)
    print("INTRO_ALBA_MOTION_SEAL:OK")
