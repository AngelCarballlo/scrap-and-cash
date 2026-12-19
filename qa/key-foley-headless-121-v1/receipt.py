"""Read only bounded private files; never output any log or save contents."""
from hashlib import md5, sha256
import json
from pathlib import Path
import re
import struct
import sys

phase, directory, head, derived = sys.argv[1:]
job = Path(directory)
private = job/"private"
project = job/"project"
banner = re.compile(r"^Godot Engine v4\.8\.stable\.official\.6b1d9928d(?: - https://godotengine\.org)? *$")
failure = re.compile(r"script error|^error[: ]|objectdb instances (?:were )?leaked|resources still in use|segmentation fault|\bRIDs?\b.*\bleaked\b|\bleaked instances?\b",re.I|re.M)
labels = {
    "assets/foley/gate.wav": "dff9cc035a69b44da931e0aa10d29748e874350177c9eca02063b8ec0a1478d5",
    "assets/foley/yard/break.wav": "fe59f90241ba0296d9d32e6b5cb2ba0d761908f767c0b66d3562d898c322083b",
    "assets/foley/yard/enemy_off.wav": "97ad00c1903477e74a2fc882d61cd60e5acbdec8ab128f1cb963dd668641ad57",
    "assets/foley/yard/land.wav": "acf3560bcde5d787e67bc34e12048ccbac7b681af454d96c338631c72bd965a8",
    "assets/foley/yard/smash.wav": "710637f15263dde6256786b386b7e64c585b90e3e60da7aa62b838e6de82ed49",
}

def require(condition, code):
    if not condition:
        raise SystemExit("KEY_FOLEY_RECEIPT_REJECT " + code)

def capped(path, lo, hi, code):
    require(path.is_file() and not path.is_symlink() and path.stat().st_nlink==1,
            code)
    require(lo<=path.stat().st_size<=hi, code)
    with path.open("rb") as file:
        raw = file.read(hi+1)
    require(lo<=len(raw)<=hi, code)
    return raw

def clean(raw, code):
    try:
        text=raw.decode("utf-8","strict")
    except UnicodeError:
        require(False,code)
    require(not failure.search(text),code)
    return [line for line in text.splitlines() if line.strip()]

def verify_import():
    raw=capped(private/"import.log",1,2_097_152,"IMPORT_LOG_CAP")
    lines=clean(raw,"IMPORT_LOG_ERROR")
    require(bool(lines) and bool(banner.fullmatch(lines[0])),"IMPORT_BANNER")
    for rel, expected in labels.items():
        path=project/rel
        source=capped(path,64,100_000,"WAV_SOURCE")
        require(sha256(source).hexdigest()==expected,"WAV_SHA")
        remap=capped(path.with_suffix(".wav.import"),1,4096,"WAV_REMAP_CAP").decode("ascii","strict")
        name=path.name+"-"+md5(("res://"+rel).encode()).hexdigest()
        res=".godot/imported/"+name+".sample"
        require(all(field in remap for field in ('importer="wav"','type="AudioStreamWAV"',
                f'source_file="res://{rel}"',f'path="res://{res}"',f'dest_files=["res://{res}"]')),
                "WAV_REMAP")
        sample=capped(project/res,64,100_000,"WAV_SAMPLE_CAP")
        require(sample[:4]==b"RSRC" and struct.unpack_from("<II",sample,12)==(4,8)
                and b"AudioStreamWAV" in sample[:96],"WAV_SAMPLE_TYPE")
        sums=capped((project/res).with_suffix(".md5"),1,256,"WAV_MD5_CAP").decode("ascii","strict")
        require(f'source_md5="{md5(source).hexdigest()}"' in sums and
                f'dest_md5="{md5(sample).hexdigest()}"' in sums,"WAV_MD5")
    return sha256(raw).hexdigest()

def cleanup_profile():
    # Only delete these exact synthetic save basenames from the private nonce.
    root=private/"test/data"
    permitted={"key-foley-synthetic.json"+s for s in ("",".bak",".tmp",".bak.tmp",".recovered",".recovered.tmp")}
    for label in ("import","test"):
        data=private/label/"data"
        require(data.is_dir() and data.resolve(strict=True)==data,"PROFILE_RESOLVE")
        for path in data.rglob("*"):
            require(not path.is_symlink(),"PROFILE_LINK")
            if ".json" not in path.name:
                continue
            require(label=="test" and data==root and path.name in permitted and path.is_file()
                    and path.stat().st_nlink==1 and path.stat().st_size<1_048_576,
                    "PROFILE_RESIDUE")
            path.unlink()
        require(all(".json" not in p.name for p in data.rglob("*")),"PROFILE_RESIDUE")

try:
    require(phase in ("import","verify"),"PHASE")
    require(all(re.fullmatch(r"[a-f0-9]{40}",v) for v in (head,derived)),"OBJECTS")
    import_hash=verify_import()
    if phase=="verify":
        out=capped(private/"test.stdout",1,4096,"TEST_STDOUT_CAP")
        err=capped(private/"test.stderr",0,4096,"TEST_STDERR_CAP")
        require(not err,"TEST_STDERR")
        lines=clean(out,"TEST_LOG_ERROR")
        require(len(lines)==2 and bool(banner.fullmatch(lines[0])) and lines[1]=="KEY_FOLEY PASS","TEST_MARKER")
        cleanup_profile()
        row={"schema":"scrapyard-key-foley-headless/1","backend":"headless_dummy",
             "base":"b21ef7e6e2e350c31e1d3b95079d59981a407981",
             "base_tree":"3e08c75cc77c26ca7f88b8760c97f9e933acdcb3","candidate_tree":derived,
             "transport":head,"godot":"4.8.stable.official.6b1d9928d",
             "fixture_blob":"b4f1a29522b95c17a236afa9cfb73af7042950e3",
             "fixture_exit":0,"imports":1,"runs":1,"verified_wavs":len(labels),
             "result":"PASS","web_export":"NOT_RUN","master_listening":"NOT_RUN","residual_saves":0,
             "import_log_sha256":import_hash,"test_stdout_sha256":sha256(out).hexdigest()}
        raw=(json.dumps(row,sort_keys=True,indent=2)+"\n").encode("ascii")
        require(len(raw)<1400,"RECEIPT_CAP")
        with (private/"verified.json").open("xb") as file:
            file.write(raw)
except (OSError,ValueError,UnicodeError,struct.error):
    require(False,"PRIVATE_FORMAT")
