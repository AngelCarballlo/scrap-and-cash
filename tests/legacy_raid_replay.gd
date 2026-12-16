extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Save := preload("res://scripts/local_save.gd")
const World := preload("res://scripts/world.gd")
const FIXTURE := "res://tests/fixtures/pre_aurora_night_15.json"

func _initialize() -> void:
	replay.call_deferred()

func replay() -> void:
	# Pre-Aurora browser save, captured after a rocket's knockback and the
	# follow-up blade that stopped the east-lane skimmer at 11 seconds.
	var y := Yard.new()
	if Save._read_browser_payload(FileAccess.get_file_as_string(FIXTURE),y)!=Save.BrowserRead.OK:
		printerr("FAIL: Load the pre-Aurora night 15 save")
		quit(1)
		return
	var world := World.new()
	root.add_child(world)
	world.setup(y)
	y.tick(42.)
	var ok: bool = y.day==16 and y.last_shift.get("repelled")==1 and y.last_shift.get("stolen")==1374 and y.cash==126
	if not ok:
		printerr("FAIL: Reload changed the outcome of the saved blade hit: ",y.last_shift,", cash ",y.cash)
	world.queue_free()
	await process_frame
	quit(0 if ok else 1)
