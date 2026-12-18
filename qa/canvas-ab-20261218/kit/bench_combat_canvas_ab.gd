extends "res://tools/test_input.gd"

const Perf := preload("res://tools/perf_route_fixture.gd")
const SEED_SHA := "546fa7adee51090b256e46764cc3262b1f224624779a3a919d50939b50d31925"
const PHASES := ["day_idle","night_idle","active","cleanup","night_after"]
var mode := ""
var quiet_phase := ""
var had_ink := false
var pending_clear := false
var previous_kind := ""
var previous_us := 0
var samples := {"day_idle":[],"night_idle":[],"active":[],"cleanup":[],"night_after":[]}
var native_draws := {"day_idle":0,"night_idle":0,"active":0,"cleanup":0,"night_after":0}
var photographed := {}
var output := ""
var raid = null
# Capture-only anchors on the real frame (not part of measured timing).
var shot_target := -1
var shot_time := -1.
var shot_clear := -1.
const POST_CLEAR_AT := .12

func option(name_: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name_+"="):
			return a.substr(name_.length()+1)
	return default

func observe_canvas() -> void:
	var ink: bool = raid.combat_fx.any(func(fx): return fx.kind=="blade")
	var tag := quiet_phase
	if ink:
		tag = "active"
		had_ink = true
	elif had_ink:
		tag = "cleanup"
		had_ink = false
		pending_clear = true
		if mode=="capture":
			shot_clear = raid.time
	if native_draws.has(tag):
		native_draws[tag] += 1

func observe_frame() -> void:
	var kind := quiet_phase
	if pending_clear:
		kind = "cleanup"
	elif raid.combat_fx.any(func(fx): return fx.kind=="blade"):
		kind = "active"
	if mode=="timing":
		var now := Time.get_ticks_usec()
		# Drop phase boundary intervals. The single cleanup interval is
		# stamped by the native canvas callback and kept on its own.
		if previous_us>0 and now>previous_us and samples.has(kind) and (kind==previous_kind or kind=="cleanup"):
			samples[kind].append((now-previous_us)/1000.)
		previous_us = now
		previous_kind = kind
	elif mode=="capture" and kind in ["day_idle","active","cleanup","night_after"] and not photographed.has(kind):
		if kind!="night_after" or (shot_clear>=0. and raid.time>=shot_clear+POST_CLEAR_AT):
			capture_frame(kind)
	pending_clear = false

func xyz(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func frame_evidence(kind: String) -> Dictionary:
	var w = game.world
	var cam: Camera3D = w.cam
	var subject: Node3D = w.worker
	var stage_state: String = w.anim
	var stamp: float = raid.time
	var relative: float = stamp
	if kind!="day_idle":
		if shot_target<0 or shot_target>=w.night_view.agents.size():
			return {}
		subject = w.night_view.agents[shot_target][0]
		stage_state = raid.enemies[shot_target].state
		relative = stamp-(shot_time if kind=="active" else shot_clear)
	var at: Vector3 = subject.global_position+Vector3.UP*.85
	var viewport_at: Vector2 = cam.unproject_position(at)*w.size/Vector2(w.viewport.size)+w.global_position
	# The 1056x594 window uses a larger logical canvas in expand mode; report
	# coordinates in the actual PNG's pixel space, not game-input coordinates.
	var pixel := root.get_stretch_transform()*viewport_at
	if not subject.is_visible_in_tree() or cam.is_position_behind(at) or not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(pixel):
		return {}
	var transform := cam.get_camera_transform()
	var lens := cam.fov if cam.projection==Camera3D.PROJECTION_PERSPECTIVE else cam.size
	return {"phase":game.state.phase,"watch_s":stamp,
		"offset_s":relative,"blade":raid.combat_fx.any(func(fx): return fx.kind=="blade"),
		"camera":{"projection":cam.projection,"lens":lens,"position":xyz(transform.origin),
			"axes":[xyz(transform.basis.x),xyz(transform.basis.y),xyz(transform.basis.z)]},
		"anchor":{"kind":"robot" if kind=="day_idle" else raid.enemies[shot_target].kind,
			"state":stage_state,"world":xyz(at),"pixel":[pixel.x,pixel.y],
			"yaw":subject.global_rotation.y}}

func capture_frame(kind: String) -> void:
	var evidence := frame_evidence(kind)
	if evidence.is_empty():
		failed = true
		return
	var path := output.path_join(kind+".png")
	var image := root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png(path)!=OK:
		failed = true
		return
	evidence["size"] = [image.get_width(),image.get_height()]
	evidence["sha256"] = FileAccess.get_sha256(path)
	photographed[kind] = evidence

func exercise() -> void:
	mode = option("mode","")
	output = option("output","")
	if DisplayServer.get_name()=="headless" or mode not in ["timing","capture"] or output.is_empty():
		printerr("Bench requires actual rendering and explicit mode/output; never time headless.")
		quit(2)
		return
	var orientation := option("orientation","")
	if orientation not in ["portrait","wide"] or Engine.max_fps!=0:
		printerr("Bench requires explicit orientation and no Engine FPS cap.")
		quit(2)
		return
	var target := Vector2i(1056,594) if orientation=="wide" else Vector2i(390,844)
	root.size = target
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var initial_file := "user://ab-canvas-%s-%d.json"%[orientation,Time.get_ticks_usec()]
	if not Perf.seed_save(initial_file,"night") or FileAccess.get_sha256(initial_file)!=SEED_SHA:
		printerr("The exact approved night seed did not reproduce.")
		quit(2)
		return
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes=false
	game.save_path=initial_file
	root.add_child(game)
	await frames(5)
	var y: Yard = game.state
	var w = game.world
	raid = y.watch
	check(root.size==target and not y.fast_render and not y.reduced,"Exact quality preset and window")
	check(y.day==3 and y.phase=="day" and y.indoors and y.at_bed() and y.energy>0,"Real save starts beside the cot on day 3")
	var warmup_s := maxf(1.0,option("warmup_s","3").to_float())
	var warm_until := Time.get_ticks_usec()+roundi(warmup_s*1000000.)
	while Time.get_ticks_usec()<warm_until:
		await RenderingServer.frame_post_draw
	game.combat_canvas.draw.connect(observe_canvas)
	RenderingServer.frame_post_draw.connect(observe_frame)
	quiet_phase = "day_idle"
	var day_idle_end := Time.get_ticks_usec()+roundi(maxf(2.,option("quiet_s","3").to_float())*1000000.)
	while Time.get_ticks_usec()<day_idle_end:
		await RenderingServer.frame_post_draw
	quiet_phase = ""
	check(await tap_cot(),"The real cot starts a playable night")
	if y.phase!="night" or y.passive_watch or y.blackout_left>0.:
		printerr("Playable night did not start.")
		quit(1)
		return
	var source: Dictionary = {}
	var source_index := -1
	var start := Vector2.ZERO
	var finish := Vector2.ZERO
	while y.phase=="night" and y.night_clock<8. and source.is_empty():
		await process_frame
		quiet_phase = "night_idle" if raid.time>=1.4 else ""
		if raid.time<3. or raid.enemies.is_empty():
			continue
		for i in raid.enemies.size():
			var enemy: Dictionary = raid.enemies[i]
			if enemy.state in ["waiting","done"]:
				continue
			var at: Vector2 = enemy.at
			var a: Vector2 = game._combat_screen(at-Vector2(.9,0.))
			var b: Vector2 = game._combat_screen(at+Vector2(.9,0.))
			if not game._combat_ui(a) and not game._combat_ui(b) and a.distance_to(b)>16.:
				source = enemy
				source_index = i
				start = a
				finish = b
				break
	if source.is_empty() or raid.wave<1 or w.night_view.agents.is_empty() or game.fast_night or game.pause_reasons!=0 or game.overlay_name!="":
		printerr("No equivalent natural night target at active 1×.")
		quit(1)
		return
	quiet_phase = ""
	var hp_before: int = source.hp
	var energy_before: float = raid.combat_energy
	var impact_time: float = raid.time
	if mode=="capture":
		shot_target = source_index
		shot_time = impact_time
	touch(start,9,true)
	touch(finish,9,false)
	var hp_after: int = source.hp
	var energy_spent: float = energy_before-raid.combat_energy
	check(hp_before==3 and hp_after==1 and is_equal_approx(energy_spent,5.) and raid.actions.size()==1,"Exact baseline swipe workload")
	if failed or not raid.combat_fx.any(func(fx): return fx.kind=="blade"):
		printerr("Real input did not produce the reference effect.")
		quit(1)
		return
	while y.phase=="night" and raid.combat_fx.any(func(fx): return fx.kind=="blade"):
		await RenderingServer.frame_post_draw
	var cleared_at: float = raid.time
	check(y.phase=="night" and raid.combat_fx.is_empty() and not raid.charging_firefly(),"Clear occurs during the live night")
	quiet_phase = "night_after"
	while y.phase=="night" and raid.time<cleared_at+1.:
		await RenderingServer.frame_post_draw
	quiet_phase = ""
	check(native_draws.active>=1 and native_draws.cleanup==1,"Native draw and last clear both occurred")
	check(y.phase=="night" and not game.fast_night and game.night_bottom.visible,"The active real guard persists after clear")
	if mode=="capture":
		check(is_equal_approx(shot_clear,cleared_at),"Capture and run agree on the native last clear")
		for phase in ["day_idle","active","cleanup","night_after"]:
			check(photographed.has(phase),"Missing screenshot: "+phase)
	var row := {"schema":2,"mode":mode,"orientation":orientation,"window":[root.size.x,root.size.y],
		"preset":"quality","seed_sha256":SEED_SHA,"godot":Engine.get_version_info().string,
		"renderer":RenderingServer.get_current_rendering_method(),"gpu":RenderingServer.get_video_adapter_name(),
		"refresh_hz":DisplayServer.screen_get_refresh_rate(),"vsync":DisplayServer.window_get_vsync_mode(),
		"max_fps":Engine.max_fps,"warmup_s":warmup_s,"samples_ms":samples,"native_draws":native_draws,
		"photos":photographed,"enemy_index":source_index,"enemy_kind":source.kind,
		"hp_before":hp_before,"hp_after":hp_after,"energy_spent":snappedf(energy_spent,.001),
		"impact_s":impact_time,"clear_s":cleared_at,"phase_after":y.phase,"failed":failed}
	RenderingServer.frame_post_draw.disconnect(observe_frame)
	game.combat_canvas.draw.disconnect(observe_canvas)
	var report := FileAccess.open(output.path_join("run.json"),FileAccess.WRITE)
	if report==null:
		quit(1)
		return
	report.store_string(JSON.stringify(row))
	report.close()
	print("COMBAT_AB completed "+mode+" "+orientation+" (use the saved run.json)")
	game.queue_free()
	await frames(2)
	quit(int(failed))

func tap_cot() -> bool:
	var w = game.world
	for mesh: MeshInstance3D in w.interact_meshes.get("cot",[]):
		var screen: Vector2 = w.cam.unproject_position(mesh.global_transform*mesh.get_aabb().get_center())
		var at: Vector2 = screen*w.size/Vector2(w.viewport.size)+w.global_position
		if game.get_viewport_rect().has_point(at) and game._object_at(at)=="cot":
			touch(at,1,true)
			touch(at,1,false)
			await frames(2)
			return true
	return false
