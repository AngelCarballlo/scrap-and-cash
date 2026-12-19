extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const MAIN: PackedScene = preload("res://main.tscn")
var failed := PackedStringArray()

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed.append(label)
		printerr("CHECK: ",label)

func open_game(path: String):
	var g = MAIN.instantiate()
	g.save_path = path
	g.play_cutscenes = true
	g.state.muted = true
	g.state.music_muted = true
	root.add_child(g)
	g.set_process(false)
	return g

func no_home(g, label: String) -> void:
	g._check_films()
	check(not is_instance_valid(g.opening_layer),label)
	if is_instance_valid(g.opening_layer):
		g._finish_opening()

func exercise() -> void:
	# A fresh save matters: resuming already marks the current biome as seen.
	if OS.has_feature("web"):
		printerr("Native fixture only; browsers do not honor a custom disk save.")
		quit(2)
		return
	var dir := "user://qa-cinema-boots-%s-%s" % [OS.get_process_id(),Time.get_ticks_usec()]
	var absolute := ProjectSettings.globalize_path(dir)
	if DirAccess.make_dir_absolute(absolute)!=OK:
		printerr("Could not allocate a fresh isolated fixture directory.")
		quit(2)
		return
	var path := dir+"/slot.json"
	var parts := ["",".bak",".tmp",".bak.tmp",".recovered",".recovered.tmp"]
	for suffix: String in parts:
		if FileAccess.file_exists(path+suffix):
			printerr("Refusing to overwrite an existing fixture")
			quit(2)
			return
	var g = open_game(path)
	check(is_instance_valid(g.cinema) and g.cinema.key=="intro","new game plays the original intro")
	if is_instance_valid(g.opening_layer):
		g.opening_layer.get_node("Skip").pressed.emit()
	check(not is_instance_valid(g.opening_layer),"skipping intro gives control back")
	var y = g.state
	y.intro_step = Yard.Intro.BOOTS
	y.position = Yard.SHOP
	y.cash = Yard.INTRO_GOAL
	y.cash_claim = 0
	check(Yard.Road.region(y.position)==0 and not y.films_seen.has("biome_0"),"fixture: starting district has not premiered")
	g.shop()
	g._buy("boots")
	check(y.intro_step==Yard.Intro.DONE and y.boots==1 and y.cash==0,"starter price, equipment and tutorial unchanged")
	check(g.overlay_name=="","purchase returns to play with no money for another tool")
	no_home(g,"leaving shop after tutorial boots does not premiere Desguace")
	y.cash = y.price("jump_boots")
	g.shop()
	g._buy("jump_boots")
	g._close()
	check(y.jump_boots==1 and y.cash==0,"jump upgrade still costs its listed price")
	no_home(g,"closing shop with jump boots does not start Desguace")
	g._save()
	check(g.good_save and FileAccess.file_exists(path),"valid disk save before reopening")
	g.queue_free()
	await process_frame
	await process_frame
	g = open_game(path)
	y = g.state
	check(not is_instance_valid(g.opening_layer),"continuing a save does not replay the intro")
	no_home(g,"returning home or reloading never delays a home premiere")
	check(y.boots==1 and y.jump_boots==1,"boot levels survive reload")
	check(y.start_jump(Vector2.RIGHT,.75) and y.jump_left>0.,"the equipped jump boots still jump")
	for step in 90:
		y.tick(1./60.)
	check(y.jump_left<=0.,"landed before probing a distinct region")
	y.zone = 1
	y.position = Vector2(-55.,6.)
	check(Yard.Road.region(y.position)==1 and Geometry2D.is_point_in_polygon(y.position,Yard.Road.contour(1)),"fixture: new dry district")
	g._check_films()
	check(is_instance_valid(g.cinema) and g.cinema.key=="biome_1","a genuine new discovery still premieres")
	if is_instance_valid(g.opening_layer):
		g._finish_opening()
		g._check_films()
		check(not is_instance_valid(g.opening_layer),"new district does not premiere twice")
	g.queue_free()
	await process_frame
	await process_frame
	for suffix: String in parts:
		if FileAccess.file_exists(path+suffix):
			check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))==OK,"cleanup owned sidecar")
	check(DirAccess.remove_absolute(absolute)==OK,"cleanup owned directory")
	if failed.is_empty():
		print("STARTER BOOTS DISCOVERY PASS")
	quit(0 if failed.is_empty() else 1)
