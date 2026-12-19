"""Close two original native Master WAVs and one receipt, never logs or raw extras."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import stat
import subprocess as sp
import sys
import wave
import io

WAVS = ("primer-sol-entry-master.wav", "primer-sol-exit-master.wav")
RAW_RECEIPTS = ("primer-sol-entry-master.json", "primer-sol-exit-master.json")
CAP = 6 << 20
BASE = "0892c37496235ba83a2a48fab736502458140db7"
BASE_TREE = "0855d8f0d8d59d568b07e72af41cf5a4a3db806e"
AUDIO = "43c73ecc0f650cad29ebb9ac6db790555f8b1130"
STEM = "7b781a26023f614bfd5e846870e1809677346cb5"
V3 = "a46d2ac5825e2278b6854628b059ab32e1e0d687"
FALLBACK = "PRIMER_SOL_NATIVE:PASS without-stem"
CANDIDATE = "PRIMER_SOL_NATIVE:PASS record"
PCM_OK = "PRIMER_SOL_NATIVE_PCM:PASS — source identity and both seams; not listening"

def need(ok, reason):
    if not ok:
        raise ValueError(reason)

def read_one(p,cap):
    mode=p.lstat()
    need(stat.S_ISREG(mode.st_mode) and mode.st_nlink==1 and 0<mode.st_size<=cap,"RAW_FILES")
    data=p.read_bytes()
    need(len(data)==mode.st_size,"RAW_FILES")
    return data

def seal(raw,out,stock,asset,commit,tree,imported,versions,fallback_log,candidate_log):
    need(raw.is_dir() and not raw.is_symlink() and not out.exists() and not out.is_symlink(),"DIRS")
    need({p.name for p in raw.iterdir()}==set(WAVS+RAW_RECEIPTS),"RAW_NAMES")
    need(all(re.fullmatch(r"[a-f0-9]{40}",n) for n in (commit,tree)),"TRANSPORT")
    need(re.fullmatch(r"[a-f0-9]{64}",imported) is not None,"IMPORT_HASH")
    versions_json=json.loads(read_one(versions,2048))
    need(type(versions_json)==dict and set(versions_json)=={"engine","ffmpeg","numpy","scipy"},"VERSIONS")
    need(versions_json["engine"]=="4.8.stable.official.6b1d9928d","VERSIONS")
    need(all(re.fullmatch(r"[A-Za-z0-9~:+.-]{1,60}",v) for v in versions_json.values()),"VERSIONS")
    for f,marker in ((fallback_log,FALLBACK),(candidate_log,CANDIDATE)):
        messages=read_one(f,262144).decode().splitlines()
        need([s for s in messages if s.startswith("PRIMER_SOL_NATIVE:")]==[marker],"MARKERS")
        need(not any(re.search(r"SCRIPT ERROR:|^ERROR:|Parse Error|ObjectDB instances leaked",s,re.I) for s in messages),"MARKERS")
    raw_json=[json.loads(read_one(raw/n,8192)) for n in RAW_RECEIPTS]
    recordings={}
    for n,r in zip(WAVS,raw_json,strict=True):
        data=read_one(raw/n,CAP)
        with wave.open(io.BytesIO(data),"rb") as wav:
            sr,count=wav.getframerate(),wav.getnframes()
            need(wav.getnchannels()==2 and wav.getsampwidth()==2 and sr in (44100,48000),"FORMAT")
            need(hashlib.sha256(wav.readframes(count)).hexdigest()==r["pcm_sha256"],"PCM_SHA")
        recordings[n]={"bytes_file":len(data),"sample_rate":sr,"sample_count":count,
                       "wav_sha256":hashlib.sha256(data).hexdigest(),"receipt":r}
    need(len({x["sample_rate"] for x in recordings.values()})==1,"MIX_RATE")
    # Use the exact independently reviewed verifier on the raw files; its JSON
    # and marker are sealed, not accepted from an arbitrary input file.
    checker=Path(__file__).with_name("verify_master.py")
    checked=sp.run([sys.executable,"-B",str(checker),str(stock),str(raw),"--asset",str(asset)],
                   stdout=sp.PIPE, stderr=sp.PIPE,check=False,text=True,timeout=22)
    need(checked.returncode==0 and not checked.stderr and len(checked.stdout)<16384,"PCM_GATE")
    metrics,mark=checked.stdout.rsplit("\n",2)[:2]
    need(mark==PCM_OK,"PCM_MARKER")
    findings=json.loads(metrics)
    need(type(findings)==dict and set(findings)=={"entry","exit"},"PCM_METRICS")
    report={"schema":"scrapyard.intro-primer-sol.seam-master-transport.1","base":BASE,
            "base_tree":BASE_TREE,"candidate_commit":commit,"candidate_tree":tree,
            "cinema":V3,"cinema_audio":AUDIO,"score_asset_git_blob":STEM,
            "score_imported_bytes_sha256":imported,"runtime_versions":versions_json,
            "capture":"Native Master score only in the two cue seams; no audiovisual mix nor listening judgment.",
            "fallback_marker":FALLBACK,"candidate_marker":CANDIDATE,
            "pcm_marker":PCM_OK,"measurements":findings,"files":recordings}
    envelope=(json.dumps(report,indent=2,ensure_ascii=False,allow_nan=False)+"\n").encode()
    need(len(envelope)<=65536 and len(envelope)+sum(r["bytes_file"] for r in recordings.values())<=CAP,"OUTPUT_BUDGET")
    out.mkdir()
    try:
        for n in WAVS:
            data=read_one(raw/n,CAP)
            need(hashlib.sha256(data).hexdigest()==recordings[n]["wav_sha256"],"SOURCE_CHANGED")
            (out/n).write_bytes(data)
        (out/"receipt.json").write_bytes(envelope)
    except BaseException:
        shutil.rmtree(out)
        raise
    print(mark)
    print("PRIMER_SOL_TRANSPORT:SEALED 2 WAV + closed receipt")

if __name__=="__main__":
    try:
        need(len(sys.argv)==11,"ARGS")
        raw,out,stock,asset,commit,tree,imported,versions,fallback,candidate=sys.argv[1:]
        seal(Path(raw),Path(out),Path(stock),Path(asset),commit,tree,imported,Path(versions),Path(fallback),Path(candidate))
    except (OSError,ValueError,TypeError,KeyError,AttributeError,wave.Error,sp.TimeoutExpired):
        print("PRIMER_SOL_SEAL:REJECT",file=sys.stderr)
        raise SystemExit(1)
