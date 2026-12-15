extends SceneTree

const Save = preload("res://scripts/local_save.gd")

class State extends RefCounted:
	var coins := 31
	func snapshot() -> Dictionary:
		return {"coins":coins}
	func restore(data: Dictionary) -> bool:
		if not data.get("coins") is float or data.coins<0 or int(data.coins)!=data.coins:
			return false
		coins = int(data.coins)
		return true

var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var state := State.new()
	var result: Variant = Save._read_browser_payload("",state)
	expect(result==Save.BrowserRead.EMPTY and state.coins==31,"No prior payload is not incompatible")
	expect(Save._read_browser_payload(null,state)==Save.BrowserRead.EMPTY,"Missing payload is empty")
	for inval: Variant in [false,"broken","[]","{}",'{"version":true,"data":{"coins":20}}','{"version":2,"data":{"coins":20}}','{"version":1,"data":[]}','{"version":1,"data":{"coins":-1}}',"x".repeat(Save.MAX_BYTES+1)]:
		expect(Save._read_browser_payload(inval,state)==Save.BrowserRead.INCOMPATIBLE and state.coins==31,"Reject invalid payload without reopening disk")
	var serial: Variant=Save._encode_browser_snapshot(state)
	var decoded: Dictionary = JSON.parse_string(serial)
	expect(decoded.version==1 and decoded.data.coins==31,"Encode same versioned snapshot")
	state.coins=0
	expect(Save._read_browser_payload(serial,state)==Save.BrowserRead.OK and state.coins==31,"Restore valid snapshot")
	var path := "user://browser-save-offline-proof.json"
	expect(Save.write(path,state),"Offline write unchanged")
	state.coins=0
	expect(Save.read(path,state) and state.coins==31,"Offline FileAccess round trip unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".bak"))
	print("Browser save envelope failures ",failures)
	quit(int(failures>0))
