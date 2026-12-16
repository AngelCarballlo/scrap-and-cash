extends SceneTree
const Foley := preload("res://scripts/pickup_foley.gd")

func _initialize() -> void:
	var f := Foley.new()
	root.add_child(f)
	assert(f.cue(1000,1,false) == 0)
	assert(f.cue(1020,1,false) == -1)
	assert(f.cue(1043,1,false) == 1)
	assert(f.cue(1086,1,false) == 2)
	assert(f.cue(1129,1,false) == 5)
	assert(f.cue(1200,7,false) == 4)
	assert(f.cue(1300,1,true) == 4)
	assert(f.cue(1600,1,false) == 0)
	for stream in Foley.SAMPLES:
		assert(stream.get_length() > .06 and stream.get_length() < .19)
	quit()
