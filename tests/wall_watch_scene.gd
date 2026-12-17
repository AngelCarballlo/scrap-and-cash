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
		var view = game.world.night_view
		check(not y.dog and y.watch.towers.count(0)==5,"No free guard")
		y.position = Yard.SHOP
		y.cash = 800
		await check_store(y)
		y.central_awake = true
		y.position = Yard.REST
		y.energy = 0
		check(y.close_shift(),"Opening night")
		game._story_frame(9.7)
		await frames(2)
		var cam: Camera3D = game.world.cam
		var focus := cam.unproject_position(game.world.vault_body.position+Vector3.UP*.65)/Vector2(game.world.viewport.size)
		check(focus.distance_to(Vector2(.5,.5))<.18 and "caja" in game.line.text,"The third shot shows the safe at risk")
		check(not view.legacy_posts.visible and view.towers.is_empty(),"No broken starter in the opening story")
		game._end_story()
		y.tick(42.)
		y.position = Yard.SHOP
		check(y.day==2 and y.watch.stopped==0 and y.watch.told,"Skipping the tale does not provide guards")
		await frames(2)
		await check_store(y)
		# A save from an unfinished watch still needs its paid guards until dawn.
		y.position = Yard.REST
		y.energy = 0
		check(y.close_shift(),"Second night")
		var legacy := y.snapshot()
		legacy.watch.posts = [1,0,2,0,0]
		legacy.watch.disabled_posts = 4
		check(y.restore(legacy),"Load a night with paid legacy guards")
		y.reduced = true
		await frames(3)
		check(view.legacy_posts.is_visible_in_tree() and view.towers.size()==2,"Each old guard has a visible model during replay")
		check(view.towers.has(2) and view.towers[2].has_node("Outage"),"A disabled paid device remains identifiable in a saved night")
		y.tick(42.)
		y.position = Yard.SHOP
		await frames(2)
		check(not view.legacy_posts.visible and view.towers.is_empty(),"No old guards remain at dawn")
		y.zone = 3
		y.day = 7
		y.civic._built = 1279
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

func check_store(y: Yard) -> void:
	game._shop_page("security")
	await frames(2)
	var view = game.world.night_view
	check(view.legacy_posts.get_child_count()==0 and not view.legacy_posts.visible,"No starter model by day")
	for old in ["Bobina","Foco","Sirena","Sur O.","Sur E."]:
		check(_find_button(old)==null,"No device or post selector: "+old)
	var labels := PackedStringArray()
	for label: Label in game.overlay.find_children("*","Label",true,false):
		labels.append(label.text)
	var copy := " ".join(labels)
	check("desliza" in copy and "Bobina" not in copy,"Teach manual combat without advertising retired guards")
	if y.day==1:
		check("día 2" in copy and "ampliar la valla" in copy,"Day one previews the perimeter unlock")
		check(game.overlay.find_child("CivicExpandPerimeter",true,false)==null,"No perimeter CTA before the unlock")
	check(_find_button("1")!=null and _find_button("7")!=null,"The fence remains accessible")
	if y.day==2:
		var price := y.fence_repair_cost(1)
		var repair := _find_button("Reparar · "+str(price))
		var before := y.cash
		check(repair!=null and not repair.disabled and price>0,"Repairing a breach is available at dawn")
		if repair:
			await _touch_button(repair)
			check(y.watch.panels[1]==y.watch.fence_hp() and y.cash==before-price,"Touch repairs exactly the chosen section")
		var expand := game.overlay.find_child("CivicExpandPerimeter",true,false) as Button
		check(expand!=null and expand.is_visible_in_tree() and not expand.disabled,"Day two offers the perimeter action at the Guard shop")
		if expand!=null and not expand.disabled:
			await _touch_button(expand)
			check(game.overlay_name=="civic_expansion" and game.overlay.find_child("CivicBuild_expansion",true,false)!=null,"Touch opens the perimeter recipe")
	game._close()
