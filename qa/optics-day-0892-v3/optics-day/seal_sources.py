"""Read-only preflight for two disposable product worktrees; prints one source receipt."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
TABLE = HERE.parent / "qa-test114-perimeter-dispatch/effective-blobs.tsv"
FIXTURE = "tools/day_work_optics.gd"
OLD = "78368d6a4d4f804b3e33fa2aeb51399337830a6d"
OLD_TREE = "36cc496255f348ce19833010a2a2ce2d7d86b7c2"
BASE115 = "9176cf8437523315fb74933ae0ff8e29a79ed6fb"
TREE115 = "99bdf3e9fdd5514cc7fb1363dd8e047ca551d65f"
PREVIOUS = "95231dad552a4c74461027918794de42a076472f"
BASE = "0892c37496235ba83a2a48fab736502458140db7"
PREVIOUS_TREE = "292952767a2887f4190fa1d82962746bc1b52ade"
BASE_TREE = "0855d8f0d8d59d568b07e72af41cf5a4a3db806e"
SOUNDSTAGE = "9c959a395fbc4f0e94c0ba77a57829111f5026eb"
VEHICLE_TEST = "tests/vehicle_contact_foley.gd"
VEHICLE_BLOB = "7614a042a518e3e4d814f443c913d2aca07ebd31"
CINEMA116 = "1ff1ebf1fddb3015ea50b3c7e4fd09f580d6bf94"
CINEMA = "e1d803b86094f3f9d94f2995b362fc3b62678827"
CINEMA_SHA256 = "0864944e013a42b52f3a0a9bc3b2e37cb64058d34e0200db1a3153292294c5eb"
COMMON = {
    "main.tscn": "3a3f433bc755f2be28cfdfea73c91271c182b35b",
    "project.godot": "3bb11ca64c8a76d63aaacef5ef7a2efec4264c4b",
    "tools/test_input.gd": "0ff558327da0bce6267b8cf6d02eab793956911e",
    "scripts/coast.gd": "da4c2dd4be88079e52edb6c00d86c0aa18fadc37",
    "scripts/yard_projects.gd": "ce8b370e94d831efe13bbe8a531ab975e0875d33",
    "scripts/cinema.gd": CINEMA,
    "scripts/watch_view.gd": "e0f0360548d4bb2b25b912d98112c8fb180a971b",
    "scripts/fence_finish.gd": "590b72570f5e7ce0c4a55087a5954a012ba14224",
}

def git(path, *args):
    return subprocess.check_output(["git", "--no-optional-locks", "-C", str(path), *args]).decode().strip()

def need(value, message):
    if not value:
        raise SystemExit(message)

def git_blob(path):
    need(path.is_file() and not path.is_symlink(), f"Missing or symlink: {path.name}")
    raw = path.read_bytes()
    return hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()

def verify_lineage(root):
    for commit, tree in ((OLD, OLD_TREE), (BASE115,TREE115), (PREVIOUS, PREVIOUS_TREE)):
        need(git(root, "rev-parse", f"{commit}^{{tree}}")==tree,"Historical Test tree mismatch")
    delta115 = git(root,"diff","--name-status","--no-renames",OLD,BASE115).splitlines()
    need(set(delta115)=={"M\tscripts/soundstage.gd","A\t"+VEHICLE_TEST},"Unexpected #114 to #115 delta")
    delta116 = git(root,"diff","--name-status","--no-renames",BASE115,PREVIOUS).splitlines()
    need(delta116==["M\tscripts/cinema.gd"],"Unexpected #115 to #116 delta (only Cinema B2 allowed)")
    need(git(root,"rev-parse",f"{PREVIOUS}:scripts/cinema.gd")==CINEMA116,"Test #116 must have the exact B2 Cinema blob")
    delta117 = git(root,"diff","--name-status","--no-renames",PREVIOUS,BASE).splitlines()
    need(delta117==["M\tscripts/cinema.gd"],"Unexpected #116 to #117 delta (only Cinema Grid allowed)")
    need(git(root,"rev-parse",f"{BASE}:scripts/cinema.gd")==CINEMA,"Test #117 must have the exact Grid Cinema blob")

def verify(root, arm, base, expected):
    need(base==BASE, "Only Test #117 is accepted by this optics kit")
    files = {path for status, sha, path in expected}
    need(git(root, "rev-parse", "HEAD") == base, f"{arm}: HEAD is not the selected Test SHA")
    need(git(root, "rev-parse", "HEAD^{tree}") == BASE_TREE, f"{arm}: wrong official base tree")
    verify_lineage(root)
    actual_paths = set(git(root,"diff","--no-renames","--name-only","HEAD","--").splitlines())
    actual_paths |= set(git(root,"ls-files","--others","--exclude-standard").splitlines())
    exact = ({FIXTURE} | files) if arm=="B" else {FIXTURE}
    need(actual_paths==exact, f"{arm}: missing/surplus paths: {sorted(exact ^ actual_paths)}")
    unchanged = COMMON | {"scripts/soundstage.gd":SOUNDSTAGE,VEHICLE_TEST:VEHICLE_BLOB}
    for path, sha in unchanged.items():
        need(git_blob(root/path)==sha, f"{arm}: changed input {path}")
    need(git_blob(root/FIXTURE)==git_blob(HERE/"day_work_optics.gd"),f"{arm}: wrong capture harness")
    if arm=="B":
        for status,sha,path in expected:
            need(git_blob(root/path)==sha,f"B: wrong content {path}")
            known = subprocess.run(["git","--no-optional-locks","-C",str(root),"cat-file","-e",f"HEAD:{path}"],
                                   stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode == 0
            need(known==(status=="M"), f"B: wrong baseline membership of {path}")

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--base", required=True, choices=(BASE,))
    p.add_argument("--A", type=Path)
    p.add_argument("--B", type=Path, required=True)
    opt=p.parse_args()
    expected=[s.split("\t") for s in TABLE.read_text().splitlines()]
    digest=hashlib.sha256(TABLE.read_bytes()).hexdigest()
    need(digest=="5cfc7c7372c558466a50211e3984ddaaecd2bd14d9f4d8119db0f1db922c54ff" and len(expected)==21,
         "Wrong sealed construction manifest")
    roots={"A":opt.A,"B":opt.B} if opt.A else {"B":opt.B}
    for arm, path in roots.items():
        verify(path,arm,opt.base,expected)
    print(json.dumps({"base":BASE,"base_tree":BASE_TREE,"soundstage_blob":SOUNDSTAGE,
        "cinema_blob":CINEMA,"cinema_sha256":CINEMA_SHA256,
        "construction_manifest_sha256":digest,"capture_fixture_blob":git_blob(HERE/"day_work_optics.gd"),
        "arms":list(roots)},indent=2))

if __name__=="__main__":
    main()
