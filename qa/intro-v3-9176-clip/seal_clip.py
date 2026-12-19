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

BASE="9176cf8437523315fb74933ae0ff8e29a79ed6fb"
TREE="99bdf3e9fdd5514cc7fb1363dd8e047ca551d65f"
CINEMA="fc6eee76ea122efe27c4aeb7ef554fe9f047c88b"
ENGINE="4.8.stable.official.6b1d9928d"
FFMPEG="/usr/bin/ffmpeg"
FFPROBE="/usr/bin/ffprobe"
FIRST,LAST=1440,2135
COUNT=LAST-FIRST+1
W,H,FPS=390,844,24
FRAME_BYTES=W*H*3
MAGIC=b"SCRAPV3\1"
PACKET_CAP=1<<20
SPOOL_CAP=512<<20
FINAL_CAP=8<<20
CLIP="intro-v3-B-V.mp4"
COMPOSITE=(1440,1620,1872,1992,2038,2039,2040,2135)
MASKS={1440:7,1455:7,1532:0,1620:0,1728:0,1872:0,1968:4,1992:4,2026:6,2028:6,2038:6,2039:6,2040:7,2070:7,2135:7}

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
    need(type(r)==dict and set(r)=={"schema","ticks","canvas","matches","marks","field_seed"},"DRAW_META")
    need(type(r["schema"]) is int and r["schema"]==1 and intish(r["ticks"]) and r["ticks"]==COUNT,"DRAW_META")
    need(r["canvas"]==[W,H] and all(intish(x) for x in r["canvas"]) and intish(r["field_seed"]),"DRAW_META")
    need(r["marks"]=={str(k):v for k,v in MASKS.items()} and all(intish(x) for x in r["marks"].values()),"MARKS")
    m=r["matches"]
    need(type(m)==dict and set(m)=={str(k) for k in COMPOSITE},"COMPOSITE")
    need(all(type(v)==list and len(v)==2 and all(intish(x) for x in v) and 18<=v[0]<=20 and 2<=v[1]<=4 for v in m.values()),"COMPOSITE")
    return r

def validate_probe(p):
    ss=p["streams"]
    need(len(ss)==1,"STREAM")
    s=ss[0]
    need([s[k] for k in ("codec_type","codec_name","pix_fmt","width","height","avg_frame_rate","r_frame_rate")]==["video","h264","yuv420p",W,H,"24/1","24/1"],"STREAM")
    base=Fraction(s["time_base"])
    need(base>0 and s["duration_ts"]*base==29 and Fraction(p["format"]["duration"])==29,"DURATION")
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

def run(root, out, apt_version):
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
    clip_receipt={"schema":1,"base":BASE,"tree":TREE,"cinema_blob":CINEMA,
        "godot":ENGINE,"ffmpeg_package":apt_version,"ffmpeg_sha256":digest(Path(FFMPEG)),
        "ffprobe_sha256":digest(Path(FFPROBE)),"orientation":"V","width":W,"height":H,"fps":FPS,
        "first_tick":FIRST,"last_tick":LAST,"duration_s":29,"frame_count":COUNT,"audio":False,
        "natural_canvas":True,"frame_post_draw":True,"checks":checks,"sha256":digest(staging),"bytes":byte_count}
    record=(json.dumps(clip_receipt,separators=(",",":"),sort_keys=True,allow_nan=False)+"\n").encode()
    need(len(record)+byte_count<=FINAL_CAP,"FINAL_BUDGET")
    out.mkdir(mode=0o700,exist_ok=False)
    shutil.move(staging,out/CLIP)
    (out/"receipt.json").write_bytes(record)
    need(sorted(p.name for p in out.iterdir())==[CLIP,"receipt.json"],"FILES")

if __name__=="__main__":
    try:
        need(len(sys.argv)==4,"ARGS")
        run(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3])
    except Bad as e:
        print(f"INTRO_CLIP_SEAL:{e}",file=sys.stderr)
        sys.exit(1)
    except (OSError,ValueError,TypeError,KeyError,AttributeError,sp.SubprocessError):
        print("INTRO_CLIP_SEAL:INVALID",file=sys.stderr)
        sys.exit(1)
    print("INTRO_CLIP_SEAL:OK")
