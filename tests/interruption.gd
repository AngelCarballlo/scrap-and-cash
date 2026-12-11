extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool,msg: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",msg)

func exercise() -> void:
	var model = load("res://scripts/yard.gd")
	var yard = model.new()
	yard.stock.fill(0)
	yard.tick(.1)
	check(yard.best_site(0) >= 0,"aborted and empty yard can always scavenge basic repair material")
	yard.position = yard.SCALE
	yard.bag[0] = 4
	check(yard.feed() == 4 and yard.cash == 0,"starting batch consumes hand stock, payout pending")
	yard.tick(.16)
	var resumed = model.new()
	check(resumed.restore(yard.snapshot()) and resumed.mass_pending == 4 and resumed.cash == 0,"resume exact mid-batch state")
	resumed.tick(10)
	check(resumed.cash == 16 and resumed.mass_total == 4,"in-flight batch pays only once after resume")
	resumed.tick(9000)
	check(resumed.cash == 16 and resumed.mass_total == 4,"idle time cannot repeat payment")
	var file := load("res://scripts/local_save.gd") as GDScript
	if not file:
		printerr("FAIL: atomic local store does not exist")
		quit(1)
		return
	var path := "user://yard-local-proof.json"
	for suffix in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	check(file.write(path,resumed),"writes valid atomic commitment")
	resumed.cash = 21
	check(file.write(path,resumed),"previous valid save survives a second commitment")
	var half := FileAccess.open(path+".tmp",FileAccess.WRITE)
	half.store_string('{"cash":')
	half.close()
	var from_disk = model.new()
	check(file.read(path,from_disk) and from_disk.cash==21,"a half-written pending file is ignored after restart")
	var torn := FileAccess.open(path,FileAccess.WRITE)
	torn.store_string('{"version":')
	torn.close()
	check(file.read(path,from_disk) and from_disk.cash==16,"a torn newer principal restores the last valid backup")
	for suffix in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Yard recovery: ", "all checks passed." if failures == 0 else str(failures)+" failed")
	quit(0 if failures == 0 else 1)
