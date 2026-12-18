extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Save := preload("res://scripts/local_save.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for portrait: bool in [true,false]:
		var scene := load("res://main.tscn") as PackedScene
		var game = scene.instantiate()
		game.save_path = "user://moto-cinematic-%d.json" % Time.get_ticks_usec()
		root.add_child(game)
		await process_frame
		game.size = Vector2(390,844) if portrait else Vector2(1024,576)
		game.play_cutscenes = true
		var y: Yard = game.state
		y.zone = 2
		y.intro_step = Yard.Intro.DONE
		y.position = y.shovel.at
		y.bag[2] = 1
		y.bag[3] = 1
		game._start_action("loader")
		var loader_repair := game.overlay.get_node("Card/RepairVehicle") as Button
		loader_repair.pressed.emit()
		check(y.shovel.repaired and game.cinema.key=="loader","Loader starts on repair")
		for i in 101:
			game._process(.1)
		check(not game.cinema,"Loader returns to play")

		y.position = Yard.CAR_HOME+Vector2.RIGHT*1.7
		game._start_action("car")
		var no_parts := game.overlay.get_node("Card/RepairVehicle") as Button
		check(no_parts.disabled and not is_instance_valid(game.cinema),"Missing parts do not open a cinematic")
		game._close()

		y.bag[1] = 1
		y.warehouse[2] = 2
		game._start_action("car")
		var repair := game.overlay.get_node("Card/RepairVehicle") as Button
		check(not is_instance_valid(game.cinema),"Opening the repair sheet does not play the clip")
		repair.pressed.emit()
		var orientation := "portrait" if portrait else "landscape"
		check(y.car_repaired and not y.driving,"Confirming the repair leaves the bike ready to mount")
		check(is_instance_valid(game.cinema) and game.cinema.key=="moto","The confirmed repair plays the "+orientation+" moto cinematic")
		var saved := Yard.new()
		check(Save.read(game.save_path,saved) and saved.car_repaired and saved.bag[1]==0 and saved.warehouse[2]==0,"Repair and parts consumption are saved before playback")
		await create_timer(.25).timeout
		check(is_instance_valid(game.cinema) and game.cinema.t>0.,"The real "+orientation+" engine scene advances")
		for i in 75:
			game._process(.1)
		game._finish_opening()
		check(y.driving and game.world.cam.current,"Mounted and camera restored")
		var save_path: String = game.save_path
		game.queue_free()
		await process_frame
		var resumed = scene.instantiate()
		resumed.save_path = save_path
		resumed.play_cutscenes = true
		root.add_child(resumed)
		await process_frame
		check(resumed.state.car_repaired and not is_instance_valid(resumed.cinema),"Continuing does not replay the repair clip")
		resumed.queue_free()
		await process_frame
	print("Moto cinematic: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
