extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://strike-buffer.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Fixed encounter; the strikes are issued exclusively by scene fingers.
	y.intro_step=Yard.Intro.DONE
	y.day=3
	y.day_mass=35
	y.position=Yard.REST
	check(y.close_shift(),"The fixture starts a normal night")
	y.raid_schedule[0]["side"]=-1 # Match the slower approach past the vault.
	y.night_clock=y.warn_after()+.05
	y.position=y.raid_position()+Vector2(0,1.05)
	await frames(1)
	pulse()
	check(y.raid_hp==2,"A first physical press lands")
	pulse()
	await wait_near_ready()
	check(y.raid_hp==2 and y.hit_cooldown>0.0,"Mashing during early cooldown is never stored")
	pulse()
	check(y.raid_hp==2,"The second tap arrives slightly early, never bypasses cooldown")
	await frames(6)
	check(y.raid_hp==1,"A deliberate near-ready tap strikes once when ready")
	await wait_near_ready()
	pulse()
	game.notification(NOTIFICATION_APPLICATION_PAUSED)
	await frames(7)
	game.notification(NOTIFICATION_APPLICATION_RESUMED)
	await frames(8)
	check(y.raid_hp==1,"No queued strike survives backgrounding")
	y.position=y.raid_position()+Vector2(0,1.03)
	await frames(1)
	pulse()
	check(y.raid_hp==0 and y.deterred,"Only a new touch after resume finishes the wave")
	# Reset only the encounter in this fixture to exercise a second cancellation.
	y.phase="day"
	y.position=Yard.REST
	check(y.close_shift(),"Reopen the isolated encounter")
	y.raid_schedule[0]["side"]=-1
	y.night_clock=y.warn_after()+.05
	y.position=y.raid_position()+Vector2(0,1.05)
	await frames(1)
	pulse()
	await wait_near_ready()
	pulse()
	y.position+=Vector2(0,2.4)
	await frames(1)
	y.position=y.raid_position()+Vector2(0,1.05)
	await frames(8)
	check(y.raid_hp==2,"A tap that left range cannot be resurrected on the way back")
	pulse()
	check(y.raid_hp==1,"Returning to range still accepts the next intentional press")

	game.queue_free()
	await frames(3)
	print("Strike buffer through touch: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)


func pulse() -> void:
	var at: Vector2=game.action_panel.get_global_rect().get_center()
	touch(at,6,true)
	touch(at,6,false)

func wait_near_ready() -> void:
	for i in range(25):
		if game.state.hit_cooldown<=.074:
			return
		await process_frame
