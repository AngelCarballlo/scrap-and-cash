extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	var shape := OS.get_cmdline_user_args()
	root.size = Vector2i(844,390) if shape.has("wide") else Vector2i(320,568) if shape.has("short") else Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://scrap-sort-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var yard = game.state
	if not await earn_boots():
		quit(1)
		return
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.15))
	await go(Vector2(-1.7,3.8))
	for i in range(90):
		if yard.bag[1]>=2:
			break
		await process_frame
	await go(Vector2(.2,5.15))
	await go(Vector2(2.1,3.8))
	for i in range(90):
		if yard.bag[0]>0:
			break
		await process_frame
	await go(Vector2(.2,5.15))
	await go(Vector2(-3.0,4.2))
	await open_action("jobs")
	var cable := part_button(1)
	var carried_cable: int = yard.bag[1]
	var carried_cans: int = yard.bag[0]
	check(carried_cable>=2 and carried_cans>0,"A real mixed load reaches the storehouse")
	if cable==null:
		check(false,"No tappable tile for reserving a single cable")
		quit(1)
		return
	var order := _find_button("Entregar · $75")
	check(order!=null and not cable.get_global_rect().intersects(order.get_global_rect()),"Single-piece access and workshop order keep separate touch areas")
	check(root.get_visible_rect().encloses(cable.get_global_rect()),"The item is reachable inside the device bounds")
	var tile_pos := cable.position
	await _touch_button(cable)
	check(yard.bag[1]==carried_cable-1 and yard.warehouse[1]==1 and yard.bag[0]==carried_cans,"One touch reserves precisely one cable")
	check(part_button(1).position==tile_pos,"The item stays in place after transfer")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(yard.SCALE)
	for i in range(500):
		if yard.mass_pending==0:
			break
		await process_frame
	check(yard.bag[0]==0 and yard.bag[1]==0 and yard.warehouse[1]==1 and yard.cash>0,"Another trip sells the carried stock, never the reserved cable")
	await go(Vector2(-.9,8.35))
	await go(Vector2(.2,5.15))
	await go(Vector2(-3.0,4.2))
	await open_action("jobs")
	await _touch_button(_find_button("Retirar una"))
	await _touch_button(part_button(1))
	check(yard.bag[1]==1 and yard.warehouse[1]==0,"Retire only the reserved cable through the other mode")
	# Fixture: verify the catalog's second page with the assorted late-game inventory.
	yard.pack = 1
	for i in range(7):
		yard.warehouse[i] = 1
	game.jobs()
	var next := _find_button("Siguiente")
	check(next!=null and not next.disabled,"A full row set can advance to the next page")
	if next:
		await _touch_button(next)
	check(part_button(6)!=null and part_button(1)==null,"A seventh type is accessible on page two")
	if part_button(6)!=null:
		await _touch_button(part_button(6))
		check(yard.bag[6]==1 and yard.warehouse[6]==0,"The selected second-page item transfers independently")
	game.queue_free()
	await frames(3)
	print("Shop sorting by actual touch: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func part_button(part: int) -> Button:
	return game.overlay.find_child("WarehousePart%02d" % part,true,false) as Button
