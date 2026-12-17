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
	var stale := y.snapshot()
	y.tick(42.)
	var ok: bool = y.day==16 and y.last_shift.get("repelled")==1 and y.last_shift.get("stolen")==1374 and y.cash==126
	if not ok:
		printerr("FAIL: Reload changed the outcome of the saved blade hit: ",y.last_shift,", cash ",y.cash)
	# Even an inconsistent legacy save with a new perimeter cannot fire
	# hidden posts. The refund is outside the old unprotected dusk budget.
	stale.watch.posts = [1,0,2,0,0]
	stale.watch.disabled_posts = 4
	var expected := y.last_shift.duplicate()
	if not y.restore(stale):
		printerr("FAIL: Load an expanded save with stale guards")
		ok = false
	else:
		y.tick(.1)
		if y.watch.legacy_posts_active or y.cash!=1500 or not y.watch.shots.is_empty():
			printerr("FAIL: Expanded replay activated old posts or received its refund early")
			ok = false
		y.tick(42.)
		if y.last_shift!=expected or y.cash!=126+90+180 or y.watch.towers.count(0)!=5 or y.watch.disabled_posts!=0:
			printerr("FAIL: Stale devices changed losses or were not retired exactly once")
			ok = false
	if ok:
		print("Legacy night replay and retirement: PASS")
	world.queue_free()
	await process_frame
	quit(0 if ok else 1)
