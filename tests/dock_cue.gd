extends "res://tools/test_input.gd"

const Route := preload("res://scripts/route.gd")
const Save := preload("res://scripts/local_save.gd")
const Art := preload("res://scripts/part_art.gd")
var y: Yard

func _load_slot(path: String) -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = path
	game.play_cutscenes = false
	game.state.field.seed_value = 161226
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	y = game.state

func _hint(dt := 0.) -> void:
	if game.get("west_mark"):
		game._update_intro_target(dt)
	else:
		# On the version before the hint, fail on missing behaviour, not on an unknown signature.
		game._update_intro_target()

func _camera() -> void:
	game.world.snap_camera_next = true
	game.world.update_yard(y,1./60.,-1,Vector2.ZERO)
	game._hud()

# Pay through the same button as a normal game; only the fixture inventory varies.
func _repair(balance: int, tool := 0, day := 2, cables := 0) -> void:
	y.day = day
	y.intro_step = Yard.Intro.DONE
	y.boots = 1
	y.central_awake = true
	y.arms_port_day = 0
	y.cash = Yard.ARMS_PORT_PRICE + balance
	y.energy = 91
	y.tool = tool
	y.bag.fill(0)
	y.bag[1] = cables
	y.mass_total = 25
	y.position = Yard.ARMS_PORT
	_camera()
	game.route.cancel()
	game._start_action("arms_port")
	var repair: Button = game.overlay.find_child("RepairPort",true,false)
	check(is_instance_valid(repair) and not repair.disabled,"Repair is available in actual port menu")
	if not repair:
		return
	await _touch_button(repair)
	game._hud()
	_hint(9.)
	var mark: Panel = game.get("west_mark")
	check(not game.intro_pointer.visible and (not mark or not mark.is_visible_in_tree()),"No hint in the port menu or skipped by waiting")
	check(y.arms_port_day==day and y.cash==balance and y.energy==91,"Wrong price, day or energy")
	await _touch_button(game.overlay.get_node("Card/CloseModal") as Button)
	check(game.overlay_name=="","Dismiss port modal through its close control")
	_camera()
	var snapshot := JSON.stringify(y.snapshot())
	_hint(1./60.)
	check(game.route.path.is_empty() and JSON.stringify(y.snapshot())==snapshot,"Hint does not create a route or change the saved state")
	check(not game.intro_card.visible,"Repair completes the day-two objective without adding another HUD card")

func _verify(action: String) -> void:
	var cue = game.get("west")
	if not cue:
		check(false,"Missing next action after fixing port: "+("collect" if action=="" else action))
		return
	var point: Vector2 = cue.at
	var reach := y.pickup_radius()
	var expected: Texture2D
	match action:
		"prybar":
			check(y.price("tool")==86 and y.requirement("tool").is_empty() and point==Yard.SHOP,"Palanca is unlocked for 86 at the shop")
			reach = Yard.REACH
			expected = game.GLYPHS["prybar"]
		"repair":
			check(y.price("zone")==215 and y.requirement("zone").is_empty() and point==Yard.Road.GATES[0],"215-coin bridge is unlocked west")
			reach = 1.95
			expected = game.GLYPHS["repair"]
		"press":
			check(y.kg()>0 and point==Yard.SCALE,"The press only appears with a load to sell")
			reach = Yard.REACH
			expected = game.GLYPHS["press"]
		_:
			check(y.can_work(cue.source,false),"Player cannot collect the indicated part")
			expected = Art.icon(y.sites[cue.source].part) if cue.source>=0 else null
	var mark: Panel = game.get("west_mark")
	var icon: TextureRect = game.get("west_icon")
	check(cue.glyph==action and game.intro_pointer.visible and mark.is_visible_in_tree(),"Not indicating "+action)
	check(mark.mouse_filter==Control.MOUSE_FILTER_IGNORE and icon.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Artwork must not eat touches")
	check(icon.texture==expected and icon.texture!=null,"Hint uses the matching shop/pickup artwork")
	var screen := Rect2(Vector2.ZERO,game.size)
	check(screen.encloses(mark.get_global_rect()),"Clipped hint icon")
	var arrow: TextureRect = game.intro_pointer
	var world_point := Vector3(point.x,.3,point.y)
	var projected: Vector2 = game.world.cam.unproject_position(world_point)*game.world.size/Vector2(game.world.viewport.size)
	var bounded := Vector2(clampf(projected.x,22.,game.size.x-24.),clampf(projected.y,game.top.position.y+157.*game.top.scale.y,game.size.y-135.))
	check((arrow.position+Vector2(13,25)).is_equal_approx(bounded),"Wrong arrow position for current viewport/preset")
	var probe := Route.new()
	probe.plan(y,point)
	# The hint's endpoint must be attainable with real walk collisions.
	for i in 950:
		if y.position.distance_to(point)<=reach or probe.path.is_empty():
			break
		y.walk(probe.steer(y,1./60.),1./60.)
	print("D2 ",game.size," ",action if action!="" else "collect"," ",point," gap=",y.position.distance_to(point)," fluidez=",y.fast_render)
	check(y.position.distance_to(point)<=reach,"Cannot walk to "+action)
	_hint()
	check(not game.get("west") and not mark.is_visible_in_tree(),"No cue retained after reaching destination")

func exercise() -> void:
	root.size = Vector2i(390,844)
	var path := "user://dock-cue-%d.json"%Time.get_ticks_usec()
	await _load_slot(path)
	for screen in [Vector2i(390,844),Vector2i(1056,594),Vector2i(320,568)]:
		root.size = screen
		await frames(2)
		y.fast_render = screen.x==320
		game.world.set_fluency(y.fast_render)
		await _repair(14)
		_verify("")
		await _repair(14,0,2,4)
		_verify("press")
		await _repair(86)
		_verify("prybar")
		await _repair(215,1,6)
		_verify("repair")
	await _repair(14)
	_hint(6.1)
	check(not game.get("west") and not game.intro_pointer.visible,"One-shot hint did not expire")
	await _repair(14)
	y.energy = 0
	game._hud()
	_hint()
	check(not game.get("west") and game.intro_card.visible and game.intro_title.text=="Sin energía","Tired notice keeps priority")
	await _repair(14)
	game.route.plan(y,Yard.REST)
	var prior: PackedVector2Array = game.route.path.duplicate()
	_hint()
	check(not prior.is_empty() and game.route.path==prior and not game.get("west") and not game.intro_pointer.visible,"A chosen route is not overridden or drawn behind a hint")
	game.route.cancel()
	await _repair(14)
	game.world.bridge_following = true
	_hint()
	check(not game.get("west") and not game.intro_pointer.visible,"No hint over a construction shot")
	game.world.bridge_following = false
	await _repair(14)
	var reel := VideoStreamPlayer.new()
	game.add_child(reel)
	game.opening_video = reel
	game._process(.5)
	var mark: Panel = game.get("west_mark")
	check(not game.get("west") and not game.intro_pointer.visible and (not mark or not mark.visible),"No hint over a cinematic")
	game.opening_video = null
	reel.queue_free()
	await _repair(14)
	game._save()
	game.queue_free()
	await frames(2)
	await _load_slot(path)
	check(y.cash==14 and y.arms_port_day==2 and not game.get("west"),"New cue replayed or payment lost after load")
	check(not game.intro_pointer.visible and not game.intro_card.visible,"Dock mission restarted after load")
	y.zone = 1
	y.tool = 1
	y.day = 6
	y.position = Yard.ARMS_PORT
	var old := y.snapshot()
	old.erase("arms_port_day")
	var legacy_path := "user://dock-legacy-%d.json"%Time.get_ticks_usec()
	check(Save._write_text(legacy_path,JSON.stringify(old)),"Can write an old save with no dock field")
	game.queue_free()
	await frames(2)
	await _load_slot(legacy_path)
	check(y.zone==1 and y.day==6 and not game.get("west"),"Old save loaded without relocking the west or replaying a cue")
	await _repair(14,1,6)
	check(not game.get("west"),"Repairing the dock on a save already beyond the bridge creates an obsolete cue")
	game.queue_free()
	await frames(2)
	print("West cue: ", "FAIL" if failed else "PASS")
	quit(int(failed))
