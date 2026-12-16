extends SceneTree

func _initialize() -> void:
	var path := "res://scripts/pickup_foley.gd"
	if not FileAccess.file_exists(path):
		printerr("No separate pickup scheduler")
		quit(1)
		return
	var f = load(path).new()
	root.add_child(f)
	assert(f.cue(1000,1,false) == 0)
	assert(f.cue(1020,1,false) == -1)
	assert(f.cue(1060,1,false) == 2)
	assert(f.cue(1120,1,false) == 1)
	assert(f.cue(1200,7,false) == 4)
	assert(f.cue(1300,1,true) == 4)
	assert(f.cue(1600,1,false) == 0)
	for stream in f.SAMPLES:
		assert(stream.get_length() > .06 and stream.get_length() < .19)
	quit()
