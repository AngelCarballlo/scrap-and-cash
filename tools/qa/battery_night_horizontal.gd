extends SceneTree
## Diagnostic only. Uses the real main scene, Yard clock, World, HUD, and camera.
const Yard := preload("res://scripts/yard.gd")
const NATIVE := Vector2i(640,360)
const WORLD_RASTER := Vector2i(750,422)
const CHECKPOINTS := ["late-blackout","battery-210"]
var game
var yard: Yard
var world
var view_3d: SubViewport

func _initialize() -> void:
	run.call_deferred()

func fail(reason: String) -> void:
	printerr("QA FAIL: ",reason)
	quit(1)

func coords(value: Vector3) -> Array:
	return [value.x,value.y,value.z]

func box_value(value: Vector2) -> Array:
	return [value.x,value.y]

func setup_yard() -> void:
	yard.position = Yard.HOME
	yard.intro_step = Yard.Intro.DONE
	yard.day = 3
	yard.central_awake = true
	yard.reduced = false
	yard.bag[0] = 3
	yard.battery_tier = 3
	yard.energy = yard.max_energy()
	world.snap_camera_next = true

func reach_blackout() -> bool:
	yard.day_clock = Yard.DAY_LIMIT-2.
	var visual_elapsed := 0.
	for tick in 220:
		yard.tick(1./60.)
		visual_elapsed += 1./60.
		var reached := yard.blackout_left>0. and yard.blackout_left<=.48
		if tick%6==5 or reached:
			world.update_yard(yard,visual_elapsed,-1,Vector2.ZERO)
			visual_elapsed = 0.
		if reached:
			break
	return yard.phase=="night" and yard.passive_watch and yard.blackout_left>0. 		and yard.blackout_left<=.49 and yard.night_clock==0. and yard.energy==0 		and yard.max_energy()==280 and yard.bag[0]==3 and world.worker.visible 		and world.sun.light_energy<=.32 and world.gait.hips.position.y<.54 		and absf(world.worker.rotation.x)<.15 and not world.eyes[0].visible

func reach_battery() -> bool:
	yard.day_clock = Yard.DAY_LIMIT*.56
	yard.energy = 210
	for tick in 3:
		world.update_yard(yard,.10,-1,Vector2.ZERO)
	return yard.phase=="day" and yard.energy==210 and yard.max_energy()==280 		and world.worker.visible and world.helmet_wells.size()==4 		and world.helmet_wells[0].visible and world.helmet_wells[1].visible 		and world.helmet_wells[2].visible and world.helmet_wells[3].visible 		and world.helmet_bars[0].visible and world.helmet_bars[1].visible 		and world.helmet_bars[2].visible and not world.helmet_bars[3].visible

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[0] not in CHECKPOINTS:
		fail("Usage: <late-blackout|battery-210> <native png> <metadata json>")
		return
	var checkpoint := args[0]
	root.size = NATIVE
	game = preload("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://qa-battery-night-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 68131
	game.state.fast_render = true
	root.add_child(game)
	game.set_process(false)
	yard = game.state
	world = game.world
	view_3d = world.viewport
	view_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await process_frame
	print("QA READY: native=",root.size," canvas=",world.size," viewport=",view_3d.size)
	if root.size!=NATIVE or world.size.x<=world.size.y or view_3d.size!=WORLD_RASTER 		or not yard.fast_render or world.stretch_shrink!=2:
		fail("Expected native landscape with Fluidez and 750×422 3D viewport")
		return
	setup_yard()
	var good := reach_blackout() if checkpoint=="late-blackout" else reach_battery()
	if not good:
		fail("Gameplay did not reach the requested checkpoint")
		return
	game._hud()
	view_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await process_frame
	var lit: Array[bool] = []
	for bar in world.helmet_bars:
		lit.append(bar.visible)
	var info := {
		"checkpoint":checkpoint,
		"preset":"Fluidez",
		"native": [NATIVE.x,NATIVE.y],
		"canvas":box_value(world.size),
		"viewport":[view_3d.size.x,view_3d.size.y],
		"game_camera":{"projection":world.cam.projection,"fov":world.cam.fov,
			"position":coords(world.cam.position),"rotation":coords(world.cam.rotation)},
		"fixture":{"save":"fresh","seed":68131,"phase":yard.phase,"day":yard.day,
			"position":box_value(yard.position),"day_clock":yard.day_clock,"night_clock":yard.night_clock,
			"blackout_left":yard.blackout_left,"passive":yard.passive_watch,"cargo_fixture":yard.bag[0]},
		"helmet":{"energy":yard.energy,"capacity":yard.max_energy(),"lit":lit},
		"appearance":{"direct_light":world.sun.light_energy,"ambient_light":world.env.ambient_light_energy,
			"hips_height":world.gait.hips.position.y,"eye_lit":world.eyes[0].visible},
		"engine":Engine.get_version_info().get("string","unknown"),
		"viewport_updates":1
	}
	print("QA ONE FRAME: ",JSON.stringify(info))
	view_3d.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	view_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if frame==null or frame.is_empty() or frame.get_size()!=NATIVE:
		fail("No native root viewport PNG")
		return
	var head := world.worker.find_child("Head",true,false) as Node3D
	var marker: Vector2 = world.cam.unproject_position(head.to_global(Vector3(0,.508,.024)))
	marker *= Vector2(frame.get_size())/Vector2(view_3d.size)
	info["head_marker"] = box_value(marker)
	if frame.save_png(args[1])!=OK:
		fail("Cannot write PNG")
		return
	var f := FileAccess.open(args[2],FileAccess.WRITE)
	if f==null:
		fail("Cannot write proof metadata")
		return
	f.store_string(JSON.stringify(info,"  ")+"\n")
	f.close()
	quit()
