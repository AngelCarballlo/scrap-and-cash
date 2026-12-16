extends "res://tools/test_input.gd"

# Verify the actual game textures, not just the nominal TextureRect size.
func portraits() -> void:
	for part in Yard.PARTS.size():
		var thumb: Texture2D = load("res://assets/parts/thumbs/%02d.png" % part)
		var img := thumb.get_image()
		var ink := img.get_used_rect()
		var fill := float(maxi(ink.size.x,ink.size.y))/img.get_width()
		check(fill>=.75 and fill<=.90 and ink.get_center().distance_to(img.get_size()/2)<=2.,
			"Uncropped, centred part %02d occupies 75–90%% (%.0f%%)" % [part,100.*fill])

func recipe(ids: Array,edge: int) -> void:
	var panel := game.overlay.get_node("Card/ModalPanel") as Panel
	var pieces := game.overlay.find_children("Piece","TextureRect",true,false) as Array
	check(pieces.size()==ids.size(),"Recipe tile count: "+game.overlay_name)
	for i in mini(pieces.size(),ids.size()):
		var icon: TextureRect = pieces[i]
		var rect := icon.get_global_rect()
		var tile := icon.get_parent() as Control
		var count := tile.get_node("Count") as Label
		check(icon.texture.resource_path.ends_with("/%02d.png"%ids[i]),"Tile uses the right item ID")
		check(minf(icon.size.x,icon.size.y)>=edge and not rect.intersects(count.get_global_rect()),"Large unobstructed icon")
		check(panel.get_global_rect().encloses(tile.get_global_rect()) and tile.get_global_rect().encloses(rect),"Portrait within card")
		check(tile.accessibility_name.contains(Yard.PARTS[ids[i]][0]) and tile.find_children("*","Label",true,false).size()==1,
			"Only a count is shown; screen readers keep the name")

func coin(caption: String,value: int) -> void:
	for b: Button in game.overlay.find_children("*","Button",true,false):
		if b.text.begins_with(caption) and b.text.ends_with(str(value)):
			check(b.icon==game.GLYPHS.cash and b.get_theme_color("icon_normal_color")==Color.WHITE and "●" not in b.text,
				"Gold artwork on recipe action: "+caption)
			return
	check(false,"Accessible recipe action: "+caption)

func ready_art(y: Yard) -> void:
	# The finished clue must follow the stage, not always show ID 23.
	root.size = Vector2i(390,844)
	y.position = Yard.Dynamo.FRONT
	y.bag.fill(0)
	for stage in 3:
		y.dynamo.level = stage
		y.warehouse.fill(0)
		for part in y.dynamo.RECIPES[stage]:
			y.warehouse[part] += 1
		game._dynamo_menu()
		await frames(3)
		var menu = game.cargo_menu
		for slot in menu.slots:
			var at: Vector2 = slot.control.get_global_rect().get_center()
			touch(at,0,true)
			touch(at,0,false)
		var result := menu.clue.get_node("Part") as TextureRect
		check(not menu.confirm.disabled and result.texture.resource_path.ends_with("/%02d.png"%[23,24,20][stage]),
			"Ready portrait at stage %d"%(stage+1))
		game._close()

func exercise() -> void:
	portraits()
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://portrait-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	var y: Yard = game.state
	y.intro_step = Yard.Intro.DONE
	y.day = 6
	y.zone = 3
	y.cash = 2000
	y.civic._built = 15
	y.workers = 1
	y.boots = 1
	y.tool = 3
	for resolution in [Vector2i(320,568),Vector2i(390,844),Vector2i(844,390)]:
		root.size = resolution
		await frames(2)
		for id in Yard.VEHICLE_REPAIR_PARTS:
			game.vehicle_repair_menu(id)
			recipe(Yard.VEHICLE_REPAIR_PARTS[id].keys(),100)
		y.position = Yard.Civic.FOUNDRY
		game._civic_menu("foundry")
		var ids := []
		for id in ["tower","mortar","coil","flak"]:
			ids.append_array(y.civic.recipe(id).keys())
		recipe(ids,44)
		y.position = Yard.Civic.ROBOTICS
		game._civic_menu("robotics")
		recipe(y.civic.recipe("collector_2").keys(),90)
		game._crew_menu()
		ids.clear()
		for id in game.CREW_UPGRADES:
			ids.append_array(y.worker_upgrade_recipe(id).keys())
		recipe(ids,44)
		y.position = Yard.SHOP
		game.jobs()
		recipe(Yard.WORKSHOP_ORDER.keys(),100)
		coin("Entregar",Yard.WORKSHOP_REWARD)
		game._shop_page("projects")
		recipe([],0) # These quotes include materials, no collection required.
		game._shop_page("plant")
		recipe([1,6,8],60)
		game._shop_page("plans")
		recipe([5,2],60)
		game._close()
	y.crane = true
	y.position = Yard.COAST.BARGE_MOOR
	game.moor_menu()
	coin("Amarrar",Yard.BARGE_REPAIR_COST)
	game._close()
	y.position = Yard.SHOP
	y.bag.fill(0)
	y.warehouse.fill(0)
	y.bag[0] = y.capacity()
	var cash := y.cash
	for n in [0,2,4]:
		y.warehouse[1] = n
		game._shop_page("plant")
		var mount := game.overlay.get_node("Card/UpgradeAction_battery") as Button
		var count := game.overlay.get_node("Card/UpgradeMaterials_battery/Part01/Count") as Label
		check(count.text=="%d/4"%n and mount.disabled==(n<4),"Battery count and action %d/4"%n)
		check(y.kg()==y.capacity() and y.warehouse[1]==n,"No provisional debit")
		if n==4:
			await _touch_button(mount)
			check(y.cash==cash and y.battery_tier==1 and y.kg()==y.capacity() and y.warehouse[1]==0,"One purchase from storage with a full bag")
	game._close()
	await ready_art(y)
	game.queue_free()
	await frames(2)
	print("Part portraits and recipes: ","FAIL" if failed else "PASS")
	quit(int(failed))
