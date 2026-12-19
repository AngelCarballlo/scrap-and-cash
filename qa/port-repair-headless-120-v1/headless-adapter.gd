extends "res://tests/port_mission.gd"
# Isolated one-shot Greens use the exact repo fixture. This adapter does not touch Main or game state.
const DAY_OK := "Dock paid once without skipping visit on day "
const RELOAD_OK := {
	"Late port repair writes a synthetic save":"native_write",
	"The day-5 save retains paid dock, money, and unread greeting":"roundtrip",
	"Late first visit is available after reloading the paid dock":"visit_available",
	"Late first contact reads the repaired-dock greeting after real reload":"greeting"
}
const SUFFIXES := ["",".bak",".tmp",".bak.tmp",".recovered",".recovered.tmp"]
var paid: Array[int] = []
var reload_hits: Dictionary = {}
var main_boots := 0

func _initialize() -> void:
	if DisplayServer.get_name()!="headless" or not OS.get_cmdline_user_args().is_empty():
		printerr("PORT_HEADLESS_WRONG_MODE")
		quit(2)
		return
	node_added.connect(_observe_boot)
	super._initialize()

func _observe_boot(node: Node) -> void:
	if node.scene_file_path!="res://main.tscn":
		return
	var path: Variant = node.get("save_path")
	if path is String and path.begins_with("user://qa-port-mission-"):
		main_boots += 1
	else:
		super.check(false,"PORT_HEADLESS_NONCE_BOOT")

func check(ok: bool, why: String) -> void:
	super.check(ok,why)
	if not ok:
		return
	if why.begins_with(DAY_OK):
		var day_text := why.trim_prefix(DAY_OK)
		if day_text not in ["2","3","4","5"]:
			super.check(false,"PORT_HEADLESS_DAY_LABEL")
		else:
			paid.append(day_text.to_int())
	elif RELOAD_OK.has(why):
		var key: String = RELOAD_OK[why]
		reload_hits[key] = int(reload_hits.get(key,0))+1

func verify_dock_reload(game) -> void:
	var nonce: String = game.save_path
	await super.verify_dock_reload(game)
	if failures!=0:
		return
	var stages := {"native_write":1,"roundtrip":1,"visit_available":1,"greeting":1}
	super.check(main_boots==2 and paid==[2,3,4,5] and reload_hits==stages,"PORT_HEADLESS_CHECKS_INCOMPLETE")
	var xdg := OS.get_environment("XDG_DATA_HOME").simplify_path()
	var home := ProjectSettings.globalize_path("user://").simplify_path()
	# Directory and save scope are set by the launcher in its private temporary staging.
	super.check(xdg.is_absolute_path() and home.begins_with(xdg.path_join("godot/app_userdata")+"/")
		and nonce.begins_with("user://qa-port-mission-"),"PORT_HEADLESS_PROFILE")
	if failures!=0:
		return
	for suffix: String in SUFFIXES:
		super.check(not FileAccess.file_exists(nonce+suffix),"PORT_HEADLESS_SAVE_RESIDUE")
	var out := OS.get_environment("PORT_MISSION_RECEIPT_DIR").simplify_path()
	super.check(out.is_absolute_path() and out.get_file()=="receipt" and DirAccess.dir_exists_absolute(out)
		and DirAccess.get_directories_at(out).is_empty() and DirAccess.get_files_at(out).is_empty(),"PORT_HEADLESS_OUTPUT")
	if failures!=0:
		return
	var f := FileAccess.open(out.path_join("verified.json"),FileAccess.WRITE)
	super.check(f!=null,"PORT_HEADLESS_RECEIPT_OPEN")
	if not f:
		return
	f.store_string(JSON.stringify({"schema":"scrapyard-port-headless/1","backend":"headless","geometry":"not_run",
		"main_boots":main_boots,"paid_days":paid,"reload_checks":reload_hits,"residual_saves":0}))
	f.flush()
	super.check(f.get_error()==OK,"PORT_HEADLESS_RECEIPT_WRITE")
	f.close()
