extends "res://tools/test_input.gd"

func exercise() -> void:
	for size in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		root.size=size
		game = (load("res://main.tscn") as PackedScene).instantiate()
		game.play_cutscenes = false
		game.save_path = "user://wall-%d.json"%Time.get_ticks_usec()
		root.add_child(game)
		await frames(2)
		var y: Yard = game.state
		y.intro_step = Yard.Intro.DONE
		var starter: Node3D = game.world.night_view.towers[0]
		check(starter.has_node("Outage") and starter.position.y>1.3 and not y.rewire(),"First shift: unpowered starter on the rail")
		check(not y.dog and y.watch.towers.count(0)==5,"No free guard")
		y.central_awake = true
		y.position = Yard.REST
		y.energy = 0
		check(y.close_shift(),"Opening night")
		game._story_frame(9.7)
		await frames(2)
		var cam: Camera3D = game.world.cam
		var focus := cam.unproject_position(starter.position+Vector3.UP*.75)/Vector2(game.world.viewport.size)
		check(focus.distance_to(Vector2(.5,.5))<.18 and starter.has_node("Outage"),"Third shot shows the broken mount, not the empty plaza")
		game._end_story()
		y.tick(42.)
		check(y.day==2 and y.watch.stopped==0 and y.watch.told,"Skipping the tale does not provide guards")
		y.zone = 3
		y.day = 7
		y.central_awake = true
		y.position = Yard.SHOP
		y.cash = 5000
		check(y.rewire(),"Starter coil")
		for i in 4:
			check(y.install(i+1,[1,3,2,1][i]),"Install wall post")
		await frames(2)
		var view = game.world.night_view
		for i in Yard.Raids.PADS.size():
			var post: Node3D = view.towers[i]
			check(post.position.y>1.3 and Vector2(post.position.x,post.position.z)==Yard.Raids.PADS[i],"Wall seat matches gameplay")
		check(not starter.has_node("Outage"),"A paid repair removes the outage marker")
		y.watch.disabled_posts = 4
		y.reduced = true
		await frames(2)
		check(view.towers[2].has_node("Outage"),"Broken post reads in reduced motion")
		y.civic._built = 1279
		y.watch.towers.fill(0)
		y.watch.disabled_posts = 0
		y.position = Yard.REST
		y.energy = 0
		check(y.close_shift(),"Start expanded watch")
		y.tick(1.1)
		await frames(3)
		check(not view.legacy_posts.is_visible_in_tree(),"Retired posts stay hidden")
		for id in Yard.Raids.CIVIC_MOUNTS:
			var model: Node3D=game.world.civic_view.arms[id]
			var point: Vector2=game._combat_screen(Vector2(model.position.x,model.position.z),1.2)
			print(size," ",id,": ",point," vs ",game.night_top.get_global_rect()," and ",game.night_bottom.get_global_rect())
			check(model.is_visible_in_tree() and root.get_visible_rect().has_point(point) and not game._combat_ui(point),"No HUD hides "+id+" in "+str(size))
			check(model.has_node("Beacon"),"Static signature for "+id)
		game.queue_free()
		await frames(2)
	print("Wall touch and framing: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
