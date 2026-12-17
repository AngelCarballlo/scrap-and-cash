extends "res://tools/test_input.gd"

const BUILDINGS := ["ramp","foundry","robotics"]
const OLD_POST := Vector2(0,2.4)

func exercise():
	root.size = Vector2i(1056,594) if "wide" in OS.get_cmdline_user_args() else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://repair-order-%s.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y: Yard = game.state
	var w = game.world
	check(y.day==1 and not y.civic.has("warehouse"),"Fresh day 1 and warehouse still boarded")
	check(w.civic_view.find_child("ExpansionSite",true,false)==null and not w.interact_meshes.has("civic_expansion"),"No metal expansion sign or interaction in the yard")
	for id: String in BUILDINGS:
		y.position = Yard.Civic.site(id)
		load_recipe(y,id)
		check(not y.civic.can_build(y,id),"Keep first-sale/boots introduction for "+id)
	y.position = Yard.SHOP
	y.intro_step = Yard.Intro.BOOTS
	y.cash = Yard.INTRO_GOAL+Yard.COST_TOOL[1]
	check(y.buy("boots") and y.buy("tool"),"Finish intro and acquire 10 kg carrying capacity through existing purchases")
	for id: String in BUILDINGS:
		var site := Yard.Civic.site(id)
		check(walk_to(y,site),"Walk from the previous site to "+id+" in the starting zone before expanding")
		load_recipe(y,id)
		check(y.kg()<=y.capacity(),"Existing recipe fits the player's purchased capacity")
		await sync_scene(y)
		var repair_site: Node3D = w.civic_view.sites[id]
		check(repair_site.visible and "civic_"+id in game._available_objects(),"Repair "+id+" available at its own site, before expansion or warehouse")
		if not repair_site.visible or not await tap_site("civic_"+id):
			continue
		check(game.overlay_name=="civic_"+id,"Real world tap opens recipe for "+id)
		if game.overlay_name!="civic_"+id:
			continue
		var button := game.overlay.find_child("CivicBuild_"+id,true,false) as Button
		check(button!=null and not button.disabled,"Repair confirm is available with its own parts")
		if button==null or button.disabled:
			game._close()
			continue
		var cash := y.cash
		await _touch_button(button)
		check(y.civic.has(id) and not y.civic.has("warehouse") and not y.civic.has("expansion"),"Repair "+id+" does not complete either unrelated project")
		check(y.bag.all(func(n: int): return n==0) and y.cash==cash,"The repair only takes its original pieces")
		check(not y.civic.build(y,id),"No repeat charges for "+id)
		if not game.overlay_name.is_empty():
			game._close()
		await sync_scene(y)
		check(w.civic_view.additions.get(id)!=null and w.civic_view.additions[id].visible and not w.civic_view.ruins[id].site.visible,"Early repair displays the finished "+id+" model instead of ruins")
		check(w.civic_view.perimeter==null and not w.civic_view.ground_marked and w.old_quay.visible,"Repair does not silently expand the district")
		check(not blocking_door(y,id),"Clear approach and retreat at the repaired "+id+" site")
	test_models_in_other_order()
	y.day = 2
	y.position = OLD_POST
	load_recipe(y,"expansion")
	check(not y.civic.can_build(y,"expansion") and "civic_expansion" not in game._available_objects(),"Old sign position no longer builds the expansion")
	y.position = Yard.SHOP
	await sync_scene(y)
	check(await tap_site("shop") and game.overlay_name=="shop","Tap the existing shop")
	var tab := _find_button("Guardia")
	check(tab!=null,"The shop has its existing Guardia tab")
	if tab:
		await _touch_button(tab)
	var expand := game.overlay.find_child("CivicExpandPerimeter",true,false) as Button if game.overlay_name=="shop" else null
	check(expand!=null and not expand.disabled,"Optional perimeter is available in Guardia from day 2 without a warehouse")
	if expand:
		await _touch_button(expand)
		check(game.overlay_name=="civic_expansion","Shop access opens the existing recipe")
		var confirm := game.overlay.find_child("CivicBuild_expansion",true,false) as Button
		check(confirm!=null and not confirm.disabled,"Expansion recipe available with bag pieces")
		if confirm:
			await _touch_button(confirm)
		check(game.overlay_name.is_empty() and y.civic.has("expansion") and not y.civic.has("warehouse"),"Optional expansion builds once and closes its sheet without repairing the warehouse")
		await sync_scene(y)
		check(w.civic_view.perimeter!=null and w.civic_view.ground_marked and not w.old_quay.visible,"Real expanded fence and roads are still built")
		var reloaded := Yard.new()
		check(reloaded.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and reloaded.civic.has("expansion") and not reloaded.civic.has("warehouse"),"The new independent expansion survives reload")
	game.queue_free()
	await frames(2)
	print("Independent workshop repairs: ","FAIL" if failed else "PASS")
	quit(int(failed))

func sync_scene(y: Yard) -> void:
	var w = game.world
	w.snap_camera_next = true
	w.update_yard(y,.01,-1,Vector2.ZERO)
	await frames(2)

func tap_site(key: String) -> bool:
	var w = game.world
	for mesh: MeshInstance3D in w.interact_meshes.get(key,[]):
		var screen: Vector2 = w.cam.unproject_position(mesh.global_transform*mesh.get_aabb().get_center())
		var at: Vector2 = screen*w.size/Vector2(w.viewport.size)+w.global_position
		if root.get_visible_rect().has_point(at) and game._object_at(at)==key:
			touch(at,1,true)
			touch(at,1,false)
			await frames(2)
			return true
	return false

func load_recipe(y: Yard,id: String) -> void:
	y.bag.fill(0)
	var recipe := y.civic.recipe(id)
	for part: int in recipe:
		y.bag[part] = recipe[part]

func walk_to(y: Yard,at: Vector2) -> bool:
	var route = preload("res://scripts/route.gd").new()
	route.plan(y,at)
	for step in 850:
		if y.near(at):
			return true
		if route.path.is_empty():
			break
		y.walk(route.steer(y,1./60.),1./60.)
	printerr("Could not reach ",at,"; last position ",y.position)
	return false

func blocking_door(y: Yard,id: String) -> bool:
	var door := Yard.Civic.site(id)
	y.position = door+Vector2.DOWN*.55
	y.walk(Vector2.UP,.07)
	var approached := y.position.distance_to(door)<.55
	var at := y.position
	y.walk(Vector2.DOWN,.09)
	return not approached or y.position.distance_to(at)<.1

func test_models_in_other_order() -> void:
	var y := Yard.new()
	y.begin_intro()
	y.intro_step = Yard.Intro.DONE
	y.tool = 1
	for id: String in ["robotics","ramp","foundry"]:
		load_recipe(y,id)
		y.position = Yard.Civic.site(id)
		y.phase = "night"
		check(not y.civic.can_build(y,id),"No building at night")
		y.phase = "day"
		y.position = Yard.SHOP
		check(not y.civic.can_build(y,id),"No wrong-shops builds")
		y.position = Yard.Civic.site(id)
		check(y.civic.build(y,id),"Alternate repair order at "+id)
		var restored := Yard.new()
		check(restored.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and restored.civic.has(id) and not restored.civic.has("warehouse") and not restored.civic.has("expansion"),"Restore a day 1 repair without its former prerequisites: "+id)
		var old := Yard.Civic.new()
		check(old.unpack(y,{"enabled":true,"built":31},0,2,0) and old.has("warehouse") and old.has("expansion") and old.has("ramp"),"Existing expanded save masks still load unchanged")
	load_recipe(y,"tower")
	check(not y.civic.can_build(y,"tower"),"A new tower cannot be built onto a wall that does not exist")
	y.day = 2
	y.position = Yard.SHOP
	load_recipe(y,"expansion")
	check(y.civic.build(y,"expansion"),"Build perimeter without warehouses even after other repairs")
	y.zone = 1
	load_recipe(y,"collector_1")
	y.position = Yard.Civic.site("collector_1")
	check(not y.civic.can_build(y,"collector_1"),"A collector cannot deposit parts in a boarded warehouse")
