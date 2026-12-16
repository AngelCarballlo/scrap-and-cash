extends SceneTree
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var fixture_path := "user://scrap-yard-cot-%d.json" % int(Time.get_unix_time_from_system()*1000000.)
	game.save_path = fixture_path
	root.add_child(game)
	await process_frame
	var y = game.state
	var bed: Vector2 = y.REST
	check(y.has_method("rest_if_ready"),"A shelter entrance, not a HUD button, must close the shift")
	check(not "end_button" in game,"No duplicate global close button")
	if not y.has_method("rest_if_ready"):
		quit(1)
		return
	y.position = bed
	check(not y.rest_if_ready(.7) and y.phase=="day","A fit worker can't end a fresh turn by brushing the bed")
	y.energy = 0
	y.position = bed + Vector2(1.05,0)
	game._hud()
	check(game.intro_card.visible and game.intro_title.text.contains("energía") and game.intro_line.text.contains("cobertizo"),"First exhaustion should tell the player what changed and where to go")
	check(not y.rest_if_ready(1.0),"Approaching does not close until you walk inside")
	y.position = bed
	check(not y.rest_if_ready(.13),"Passing near the cot for one frame must not end the shift")
	y.position.x += 1.05
	y.rest_if_ready(.04)
	y.position = bed
	check(not y.rest_if_ready(.23),"Leaving the doorway resets the short rest confirmation")
	y.mass_pending = 2
	check(not y.rest_if_ready(.65),"Do not end a shift before the current sale pays")
	y.mass_pending = 0
	y.central_awake = true # The sale above has now paid, so test an active raid.
	for i in range(10):
		if y.rest_if_ready(.05):
			break
	check(y.phase=="night" and y.position==bed,"The bed alone closes the shift in place, with no press or button")
	y.tick(1.12)
	check(y.watch.wave==1,"Shelter does not skip the first night")
	y.tick(42)
	check(y.day==2 and y.energy==100 and y.phase=="day","Dawn restores energy")
	check(not y.rest_if_ready(.5) and y.phase=="day","Standing beside the bed cannot start another night at dawn")
	# A fresh battery and zero sales don't block an intentional cot interaction.
	game.pause_reasons = 0
	y.enter_cabin()
	y.room_position = Vector2(-.95,0.)
	y.energy = 76
	y.day_mass = 0
	y.bag[0] = 2
	y.mass_pending = 2
	check("cot" not in game._available_objects(),"Don't offer the cot while a sale is still pending")
	y.mass_pending = 0
	check("cot" in game._available_objects(),"The cot offers intentional rest with battery remaining and no sales")
	game.world.update_yard(y,1./60.,-1,Vector2.ZERO)
	var pillow: Vector3 = y.Cabin.ORIGIN+Vector3(-2.19,.78,-.95)
	check(game.world.interaction_at(game.world.cam.unproject_position(pillow),game._available_objects())=="cot",
		"Tapping the in-world pillow targets the cot")
	game._start_action("cot")
	check(y.phase=="night" and not y.passive_watch and y.bag[0]==2,
		"Using the cot starts a normal night and retains unsold pieces")
	game.queue_free()
	await process_frame
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(fixture_path+suffix)
	print("Shelter: entrance, first exhaustion guidance, no duplicate CTA, night/dawn: ", "PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
