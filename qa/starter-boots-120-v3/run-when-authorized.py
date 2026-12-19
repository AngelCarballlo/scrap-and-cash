#!/usr/bin/env python3
"""Run only after root reserves the Godot slot. One import; no GitHub/CI, no user save."""
import argparse,hashlib,json,os,re,shutil,signal,subprocess,sys,tempfile
os.umask(0o077)
from pathlib import Path
src=Path(__file__).resolve().parent
ap=argparse.ArgumentParser()
ap.add_argument("--authorized-slot",action="store_true")
ap.add_argument("--godot",required=True,help="Exact approved Godot 4.8 stable Linux binary")
ap.add_argument("--repo",required=True,help="Existing checkout containing the pinned Git object, read-only")
ap.add_argument("--scratch",help="Existing empty-capacity work volume for the isolated result")
a=ap.parse_args()
if not a.authorized_slot: sys.exit("STOP: pass --authorized-slot only after the parent explicitly reserves an engine slot")
tgt=Path(tempfile.mkdtemp(prefix="scrapyard-boots-readback-",dir=a.scratch))
print("BOOT QA staging:",tgt,flush=True)
rows=json.loads((src/"runtime-blobs.json").read_text())
expected={p:(h,n) for p,h,n in rows}
pin="1c178ddfe4de199d5cd616094eae1fac85ea0380"
tree="ce90af8f25d60ee1cde2345260ff71932a2de0a5"
repo=Path(a.repo).resolve(strict=True)
if not Path(a.godot).is_absolute():sys.exit("absolute engine path required")
godot=Path(a.godot).resolve(strict=True)
if not godot.is_file():sys.exit("missing pinned engine")
clean={"PATH":"/usr/bin:/bin","LANG":"C.UTF-8","TZ":"UTC","GIT_CONFIG_NOSYSTEM":"1","GIT_TERMINAL_PROMPT":"0","GIT_NO_LAZY_FETCH":"1","GIT_OPTIONAL_LOCKS":"0"}
pin_home=tgt/"git-home";pin_home.mkdir(mode=0o700)
genv={**clean,"HOME":str(pin_home)}
project=tgt/"project";project.mkdir()
STAGES=["PIN","ARCHIVE","PATCH","IMPORT","RED","GREEN","PLAYBACK","DONE"]
def stage(code):
 if code not in STAGES:raise ValueError(code)
 (tgt/"stage.txt").write_text(code+"\n")
 print("BOOT_QA_STAGE="+code,flush=True)
def git_out(*args):
 return subprocess.check_output(["git","-C",str(repo),*args],env=genv,timeout=10,text=True).strip()
stage("PIN")
if git_out("rev-parse","HEAD")!=pin or git_out("rev-parse",pin+"^{tree}")!=tree:sys.exit("wrong checkout HEAD/tree (no verdict)")
def digest(path):
 h=hashlib.sha256()
 with open(path,"rb") as f:
  for b in iter(lambda:f.read(1024*1024),b""):h.update(b)
 return h.hexdigest()
if digest(godot)!="282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a":sys.exit("wrong exact Godot binary (no verdict)")
if len(expected)!=366:sys.exit("wrong manifest scope")
import tarfile
stage("ARCHIVE")
paths=["assets","scripts","main.tscn","project.godot","tools/test_input.gd","tests/cinema_playback.gd"]
seen=set()
with subprocess.Popen(["git","-C",str(repo),"archive","--format=tar",pin,*paths],stdout=subprocess.PIPE,env=genv) as archive:
 with tarfile.open(fileobj=archive.stdout,mode="r|") as tf:
  for ent in tf:
   if ent.isdir():continue
   name=ent.name
   if name not in expected or name in seen or not ent.isfile() or Path(name).is_absolute() or ".." in Path(name).parts:sys.exit("unexpected archive member "+name)
   h,n=expected[name]
   if ent.size!=n:sys.exit("wrong archive size for "+name)
   data=tf.extractfile(ent).read()
   if hashlib.sha1(f"blob {n}\0".encode()+data).hexdigest()!=h:sys.exit("wrong Git blob "+name)
   dest=project/name;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data);seen.add(name)
 if archive.wait()!=0:sys.exit("git archive failed (no verdict)")
if seen!=set(expected):sys.exit("incomplete archive (no verdict)")
patch=src/"starter-boots.patch"
if digest(patch)!="448ce017a85522de4ccd9b34024d71cf5196e1589220c288f1b7c6103c4832ba":sys.exit("wrong reviewed patch")
stage("PATCH")
def proc(cmd,env,log,limit):
 print("BOOT_QA_LOG="+str(log),flush=True)
 with log.open("wb") as stream:
  p=subprocess.Popen(cmd,cwd=project,env=env,stdout=stream,stderr=subprocess.STDOUT,start_new_session=True)
  try:rc=p.wait(timeout=limit)
  except subprocess.TimeoutExpired:
   os.killpg(p.pid,signal.SIGKILL);p.wait()
   sys.exit(f"TIMEOUT {log} (no verdict)")
 txt=log.read_text(errors="replace")
 print("BOOT_QA_EXIT=%s; log=%s (%s bytes)"%(rc,log.name,log.stat().st_size),flush=True)
 if rc:
  print("\n".join(txt.splitlines()[-15:]),flush=True)
 return rc,txt
def env_for(name):
 root=tgt/("env-"+name)
 env=dict(clean)
 for var,key in [("HOME","home"),("XDG_DATA_HOME","data"),("XDG_CONFIG_HOME","config"),("XDG_CACHE_HOME","cache"),("XDG_STATE_HOME","state"),("XDG_RUNTIME_DIR","runtime"),("TMPDIR","tmp")]:
  d=root/key;d.mkdir(mode=0o700,parents=True,exist_ok=False);env[var]=str(d)
 return env
env=env_for("import")
# Add the same regression probe on both sides. Only B gets the game fix.
subprocess.run(["git","apply","--check",str(patch)],cwd=project,env=env,check=True)
subprocess.run(["git","apply","--include=tests/starter_boots_no_home_premiere.gd",str(patch)],cwd=project,env=env,check=True)
shutil.copyfile(src/"local-playback.gd",project/"tests/local_boots_playback.gd")
base=[str(godot),"--headless","--audio-driver","Dummy","--path",str(project)]
def critical(s):
 return bool(re.search(r"(?:SCRIPT ERROR:|(?:^|\n)\s*ERROR:|ObjectDB instance[^\n]*leak|Leaked instance|RID[^\n]*leak|leak[^\n]*RID|resources? still in use at exit)",s,re.I))
def exactly(s,marker):
 return s.splitlines().count(marker)==1
stage("IMPORT")
rc,s=proc(base+["--editor","--import"],env,tgt/"01-import.log",180)
if rc or critical(s):sys.exit(f"import failed, rc={rc}; {tgt}/01-import.log (no verdict)")
neg="CHECK: leaving shop after tutorial boots does not premiere Desguace"
def test(script,envname,log):
 return proc(base+["--fixed-fps","60","--script",script],env_for(envname),tgt/log,120)
stage("RED")
rc,s=test("res://tests/starter_boots_no_home_premiere.gd","red","02-red.log")
if rc!=1 or [x.strip() for x in s.splitlines() if x.strip().startswith("CHECK:")]!=[neg] or critical(s) or "STARTER BOOTS DISCOVERY PASS" in s.splitlines():sys.exit(f"unexpected RED, rc={rc}; {tgt}/02-red.log (no verdict)")
subprocess.run(["git","apply","--exclude=tests/starter_boots_no_home_premiere.gd",str(patch)],cwd=project,env=env,check=True)
for script,name,log,target in [("starter_boots_no_home_premiere","green","03-green.log","STARTER BOOTS DISCOVERY PASS"),("local_boots_playback","playback","04-playback.log","FOCAL PLAYBACK PASS: 8")]:
 stage("GREEN" if name=="green" else "PLAYBACK")
 rc,s=test("res://tests/"+script+".gd",name,log)
 if rc or not exactly(s,target) or critical(s) or any(line.strip().startswith("CHECK:") for line in s.splitlines()):sys.exit(f"{name} failed, rc={rc}; {tgt}/{log} (no acceptance)")
stage("DONE")
print("PASS: A failed only on unwanted home premiere. B passed purchase/reload/jump and eight existing control/skip cases in two sizes. Logical only; no native visual, acoustic or physical-mobile assessment.")
