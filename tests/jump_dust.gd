extends "res://tools/test_input.gd"

func puffs() -> Array[Node]:
	return game.world.fx.find_children("JumpDust*","CPUParticles3D",false,false)

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://jump-dust-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.jump_boots = 1
	y.position = Vector2(-12.72,9.)
	check(y.start_jump(Vector2.LEFT,1.),"Start the charged jump beside the defensive fence")
	y.tick(.30)
	check(puffs().is_empty(),"No dust at takeoff or in the air")
	y.tick(.40)
	var ground := puffs()
	check(ground.size()==1,"A completed landing emits exactly one puff")
	if not ground.is_empty():
		var puff := ground[0] as CPUParticles3D
		check(Vector2(puff.position.x,puff.position.z).distance_to(y.position)<.01,"Puff follows the resolved landing position")
		check(puff.position.y<.2 and puff.amount<=12 and puff.one_shot,"Puff stays at the ground and respects the particle cap")
	y.tick(.04)
	check(puffs().size()==1,"An idle frame cannot trigger a second puff")
	await frames(45)
	check(puffs().is_empty(),"Landing particles are freed after their short fade")

	y.zone = 2
	y.position = Vector2(67.6,-11.8)+Vector2.LEFT*3.1
	check(y.start_jump(Vector2.RIGHT,1.),"Start the platform jump")
	y.tick(Yard.JUMP_TIME)
	var raised := puffs()
	check(y.raised_level(y.position)>.7 and raised.size()==1,"This jump lands on the elevated platform")
	if not raised.is_empty():
		check(absf(raised[0].position.y-y.raised_level(y.position))<.2,"Raised landing emits at boot level, not sea level")
	y.reduced = true
	await frames(45)
	check(y.start_jump(Vector2.LEFT,1.),"Start a jump in reduced-motion mode")
	y.tick(Yard.JUMP_TIME)
	check(puffs().is_empty(),"Reduced-motion mode skips extra particles")
	game.queue_free()
	await frames(3)
	print("Jump dust: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
