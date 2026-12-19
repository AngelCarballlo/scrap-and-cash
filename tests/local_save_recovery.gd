extends SceneTree

const Save := preload("res://scripts/local_save.gd")

class State extends RefCounted:
	const VERSION := 6
	var day := 1
	func snapshot() -> Dictionary:
		return {"version":6,"day":day}
	func restore(data: Dictionary) -> bool:
		var version: Variant = data.get("version")
		var value: Variant = data.get("day")
		if not (version is float or version is int) or version<1 or version>6:
			return false
		if not (value is float or value is int) or value<1 or value!=int(value):
			return false
		day = int(value)
		return true

# Represents two releases with the same save schema but a newer validator.
class ExpandedReader extends State:
	static var accepts_101 := false
	func restore(data: Dictionary) -> bool:
		if data.get("old_report")==101 and not accepts_101:
			return false
		return super.restore(data)

var failures := 0
var checks := 0
var slot_root: String
func ck(ok: bool, label_: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ")+label_)
func path(id: String) -> String:
	return slot_root+"/"+id+".json"
func put(p: String,s: String) -> void:
	var f := FileAccess.open(p,FileAccess.WRITE)
	f.store_string(s)
	f.close()
func raw(p: String) -> String:
	return FileAccess.get_file_as_string(p)
func json_field(p: String,key: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	var parser := JSON.new()
	if parser.parse(raw(p))!=OK or not parser.data is Dictionary:
		return null
	return parser.data.get(key)
func fresh() -> State:
	return State.new()
func _initialize() -> void:
	slot_root = "user://qa-isolated-"+str(Time.get_ticks_usec())+"-"+str(OS.get_process_id())
	if DirAccess.make_dir_absolute(ProjectSettings.globalize_path(slot_root))!=OK:
		quit(2)
		return
	if "restart-write" in OS.get_cmdline_user_args() or "restart-read" in OS.get_cmdline_user_args():
		test_process_restart("restart-write" in OS.get_cmdline_user_args())
		return
	var s:=fresh()
	var good:="{\"version\":6,\"day\":9}"
	var future:="{\"version\":7,\"day\":999}"
	var p:=path("empty")
	ck(not Save.read(p,s) and Save.write(p,s),"fresh slot accepts first write")
	s.day=5
	ck(Save.write(p,s) and Save.read(p,s) and s.day==5 and json_field(p+".bak","day")==1,"normal rotation preserves old generation")
	p=path("unreadable")
	put(p,"{")
	ck(not Save.read(p,s),"unreadable primary does not load")
	ck(not Save.write(p,s) and raw(p)=="{" and not FileAccess.file_exists(p+".bak"),"an incompatible original survives immediate intro autosave")
	p=path("both_bad")
	put(p,"");put(p+".bak","{")
	ck(not Save.read(p,s) and not Save.write(p,s) and raw(p)=="" and raw(p+".bak")=="{","corrupt pair preserves both originals")
	p=path("recover")
	put(p,"broken");put(p+".bak",good)
	ck(Save.read(p,s) and s.day==9,"backed-up session can be recovered")
	s.day=10
	ck(Save.write(p,s) and raw(p)=="broken" and raw(p+".bak")==good and Save.read(p,s) and s.day==10,"save and reload recovered progress without rewriting corrupt primary")
	var last_good: String = raw(p+".recovered") if FileAccess.file_exists(p+".recovered") else "no recovery"
	s.day=-1
	ck(not Save.write(p,s) and raw(p)=="broken" and raw(p+".bak")==good and FileAccess.file_exists(p+".recovered") and raw(p+".recovered")==last_good and Save.read(p,s) and s.day==10,"reject an invalid recovery snapshot without rewriting any earlier generation")
	var reopened := fresh()
	ck(Save.read(p,reopened) and reopened.day==10 and raw(p+".bak")==good,"fresh state reads disk again and reads the recovered day 10, not the old backup day 9")
	put(p+".recovered","truncated recovery")
	var fallback := fresh()
	ck(Save.read(p,fallback) and fallback.day==9 and not Save.write(p,fallback) and raw(p+".recovered")=="truncated recovery" and raw(p)=="broken" and raw(p+".bak")==good,"bad recovery on fresh read falls back read-only without touching any generation")
	put(p+".recovered",future)
	fallback=fresh()
	ck(Save.read(p,fallback) and fallback.day==9 and not Save.write(p,fallback) and raw(p+".recovered")==future and raw(p+".bak")==good,"future recovery on disk is strictly preserved on fresh read")
	p=path("bad_first_recovery")
	put(p,"broken");put(p+".bak",good)
	ck(Save.read(p,s) and s.day==9,"prepare a real fallback for invalid first recovery")
	s.day=-1
	ck(not Save.write(p,s) and raw(p)=="broken" and raw(p+".bak")==good and not FileAccess.file_exists(p+".recovered"),"invalid first candidate must not replace sole readable backup")
	p=path("invalid_backup")
	put(p,good);put(p+".bak","broken backup")
	ck(Save.read(p,s) and s.day==9,"continue valid primary despite a damaged backup")
	s.day=12
	ck(Save.write(p,s) and raw(p)==good and raw(p+".bak")=="broken backup" and Save.read(p,reopened) and reopened.day==12,"new progress persists while keeping both valid primary and unreadable backup intact")
	p=path("oversize_backup")
	var oversize := "z".repeat(Save.MAX_BYTES+1)
	put(p,good);put(p+".bak",oversize)
	ck(Save.read(p,s) and s.day==9,"open current primary with oversize backup")
	s.day=-1
	ck(not Save.write(p,s) and raw(p)==good and raw(p+".bak")==oversize and not FileAccess.file_exists(p+".recovered"),"reject invalid candidate; the only valid primary and unknown backup stay byte-identical")
	s.day=18
	ck(Save.write(p,s) and raw(p)==good and raw(p+".bak")==oversize and Save.read(p,reopened) and reopened.day==18,"valid progress persists despite oversize backup; neither file replaced")
	p=path("more_compatible_release")
	var formerly_invalid := "{\"version\":6,\"day\":9,\"old_report\":101}"
	var older_backup := "{\"version\":6,\"day\":8}"
	put(p,formerly_invalid);put(p+".bak",older_backup)
	ExpandedReader.accepts_101=false
	var old_reader := ExpandedReader.new()
	ck(Save.read(p,old_reader) and old_reader.day==8,"older release recovers prior day from backup")
	old_reader.day=10
	ck(Save.write(p,old_reader) and FileAccess.file_exists(p+".recovered") and raw(p)==formerly_invalid and raw(p+".bak")==older_backup,"recovered day 10 committed separately")
	ExpandedReader.accepts_101=true
	var fixed_reader := ExpandedReader.new()
	ck(fixed_reader.restore(JSON.parse_string(formerly_invalid)) and fixed_reader.day==9,"control: updated release now genuinely accepts old primary")
	ck(Save.read(p,fixed_reader) and fixed_reader.day==10 and raw(p)==formerly_invalid and raw(p+".bak")==older_backup,"after update recovered progress wins without touching primary/backup")
	for has_backup in [false,true]:
		p=path("previous_reader_"+str(has_backup))
		var day9 := "{\"version\":6,\"day\":9}"
		var day10 := "{\"version\":6,\"day\":10,\"old_report\":101}"
		put(p,day9);put(p+".recovered",day10)
		if has_backup:
			put(p+".bak",older_backup)
		ExpandedReader.accepts_101=false
		var limited_reader := ExpandedReader.new()
		ck(Save.read(p,limited_reader) and limited_reader.day==9,"limited version may view older primary, backup="+str(has_backup))
		limited_reader.day=11
		ck(not Save.write(p,limited_reader) and raw(p)==day9 and raw(p+".recovered")==day10 and ((has_backup and raw(p+".bak")==older_backup) or (not has_backup and not FileAccess.file_exists(p+".bak"))),"downgrade is strictly read-only; newer recovery and other generations untouched, backup="+str(has_backup))
		ExpandedReader.accepts_101=true
		var upgraded_reader := ExpandedReader.new()
		ck(Save.read(p,upgraded_reader) and upgraded_reader.day==10 and raw(p)==day9 and raw(p+".recovered")==day10,"after reupgrade authoritative newer progress is visible, backup="+str(has_backup))
	p=path("legacy")
	var old := "{\"version\":5,\"day\":15}"
	put(p,old)
	ck(Save.read(p,s) and s.day==15 and Save.write(p,s) and json_field(p,"version")==6 and json_field(p+".bak","version")==5,"supported older format upgrades while retaining old version in backup")
	p=path("backup_only")
	put(p+".bak",good)
	ck(Save.read(p,s) and s.day==9 and Save.write(p,s) and raw(p+".bak")==good,"valid orphan backup restores and its original survives first save")
	p=path("future")
	put(p,future)
	ck(not Save.read(p,s) and not Save.write(p,s) and raw(p)==future,"future only preserved")
	p=path("future_with_backup")
	put(p,future);put(p+".bak",good)
	ck(Save.read(p,s) and s.day==9 and not Save.write(p,s) and raw(p)==future and raw(p+".bak")==good,"newer original plus compatible fallback both preserved")
	p=path("newer_backup")
	put(p,good);put(p+".bak",future)
	ck(Save.read(p,s) and s.day==9 and not Save.write(p,s) and raw(p+".bak")==future,"future backup not rotated over")
	p=path("unread")
	put(p,"retained")
	ck(not Save.write(p,s) and raw(p)=="retained","first native write without prior read cannot clobber")
	p=path("other")
	ck(Save.write(p,s) and Save.read(p,s) and s.day==9,"a protected slot does not lock a different save")
	p=path("missing_main_bad_backup")
	put(p+".bak","truncated")
	ck(not Save.read(p,s) and not Save.write(p,s) and not FileAccess.file_exists(p) and raw(p+".bak")=="truncated","unrecoverable orphan backup survives")
	ck(Save._read_browser_payload("not json",s)==Save.BrowserRead.INCOMPATIBLE and Save._read_browser_payload("",s)==Save.BrowserRead.EMPTY,"web envelope policy unchanged")
	print("RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))

# Caller sets a new, empty XDG_DATA_HOME used only for this A/B run. Two engine
# processes must use the same project's data folder only for these two phases.
func test_process_restart(writer: bool) -> void:
	var p := "user://scrapyard-synthetic-restart-probe.json"
	var original := "{\"version\":6,\"day\":9,\"old_report\":101}"
	var old := "{\"version\":6,\"day\":8}"
	var s:=ExpandedReader.new()
	ExpandedReader.accepts_101=not writer
	if writer:
		if FileAccess.file_exists(p) or FileAccess.file_exists(p+".bak") or FileAccess.file_exists(p+".recovered"):
			printerr("REFUSE NONEMPTY SYNTHETIC SLOT")
			quit(2)
			return
		put(p,original);put(p+".bak",old)
		ck(Save.read(p,s) and s.day==8,"process 1: load fallback day 8")
		s.day=10
		ck(Save.write(p,s) and raw(p)==original and raw(p+".bak")==old,"process 1: save day 10 without touching original or backup")
	else:
		ck(s.restore(JSON.parse_string(original)) and s.day==9,"process 2: old day 9 is valid under updated rules")
		ck(Save.read(p,s) and s.day==10 and raw(p)==original and raw(p+".bak")==old,"process 2: prioritizes day 10 and retains two original generations")
	print("RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))
