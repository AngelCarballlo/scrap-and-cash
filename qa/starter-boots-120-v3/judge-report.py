import json,re,sys
from pathlib import Path
job,path,wrap,rcode,done=Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3],int(sys.argv[4]),sys.argv[5]
names={"PIN","ARCHIVE","PATCH","IMPORT","RED","GREEN","PLAYBACK","DONE"}
cases=list((job/"cases").glob("scrapyard-boots-readback-*"))
case=cases[0] if len(cases)==1 else None
def tail(p):
 if not p or not p.is_file():return ""
 with p.open("rb") as f:
  f.seek(max(0,p.stat().st_size-50000));return f.read().decode("utf-8","replace")
stage=(tail(case/"stage.txt").strip() if case else "") or "NONE"
stage=stage if stage in names or stage=="NONE" else "INVALID"
run=tail(job/"result.log")
files={"IMPORT":"01-import.log","RED":"02-red.log","GREEN":"03-green.log","PLAYBACK":"04-playback.log"}
tail_log=tail(case/files[stage]) if case and stage in files else ""
code=re.findall(r"BOOT_QA_EXIT=(-?\d+);",run);code=int(code[-1]) if code else None
accepted=done=="yes" and rcode==0 and wrap=="COMPLETE" and stage=="DONE" and run.splitlines().count("PASS: A failed only on unwanted home premiere. B passed purchase/reload/jump and eight existing control/skip cases in two sizes. Logical only; no native visual, acoustic or physical-mobile assessment.")==1
if accepted:reason="verified"
elif wrap!="RUNNER":reason="wrapper_gate"
elif "TIMEOUT" in run:reason="timeout"
elif code is not None and (code<0 or code in (124,137)):reason="process_terminated"
elif "File too large" in tail_log or "file size limit" in tail_log.lower():reason="file_size_limit"
elif "No space left" in tail_log:reason="disk"
elif re.search(r"ObjectDB instance[^\n]*leak|Leaked instance|RID[^\n]*leak|leak[^\n]*RID|resources? still in use at exit",tail_log,re.I):reason="engine_resource_leak"
elif "Parse Error" in tail_log or "SCRIPT ERROR:" in tail_log:reason="engine_script"
elif "Refusing to overwrite" in tail_log or "Could not allocate" in tail_log:reason="fixture_isolation"
elif stage=="RED" and code==0:reason="baseline_did_not_reproduce"
elif "CHECK:" in tail_log and not accepted:reason="fixture_checks"
elif "ERROR:" in tail_log:reason="engine_error"
else:reason="stage_validation"
out={"product":"Scrapyard","base":"1c178ddfe4de199d5cd616094eae1fac85ea0380","candidate_patch_sha256":"448ce017a85522de4ccd9b34024d71cf5196e1589220c288f1b7c6103c4832ba","scope":"logical_headless_no_visual_or_mobile_claim","status":"pass" if accepted else "not_validated","wrapper_stage":wrap,"stage":stage,"reason":reason,"wrapper_exit":rcode,"last_engine_exit":code,"cases_verified":8 if accepted else None}
path.write_text(json.dumps(out,sort_keys=True)+"\n")
print("BOOT_RECEIPT",out["status"],wrap,stage,reason)
if rcode==0 and not accepted:sys.exit(1)
