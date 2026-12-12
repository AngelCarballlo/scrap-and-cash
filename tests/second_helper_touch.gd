extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(844,390) if OS.get_cmdline_user_args().has("wide") else Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://workshop-two-helpers-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Muelle; neither hiring nor any handover bypasses the entry point.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=2
	y.tool=2
	y.day=6
	y.cash=1580
	y.integrity=54
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Patio"))
	await _touch_button(_find_button("Comprar  $420"))
	await _touch_button(_find_button("Kit"))
	await _touch_button(_find_button("Comprar  $1.100"))
	check(y.workers==2 and y.cash==60,"The second hire uses the real $1100 purchase")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	for i in range(1150):
		if y.warehouse[1]>0 and y.warehouse[2]>0:
			break
		await process_frame
	check(y.worker_interval()==8.5 and y.warehouse[1]==1 and y.warehouse[2]==1 and y.worker_site()==-1,"Baseline: two workers fill one kit quickly, but then both are idle")
	check(y.workshop_order_missing().has(1),"The order remains short of cable")
	await open_action("shop")
	var second: Button
	for control: Button in game.overlay.find_children("*","Button",true,false):
		if control.name=="SecondWorkerOrder":
			second=control
	check(second!=null,"The second hire can take a separate order in the existing shop")
	if not second:
		await finish()
		return
	check(root.get_visible_rect().encloses(second.get_global_rect()) and not second.get_global_rect().intersects(game.overlay.get_node("Card/CloseModal").get_global_rect()),"Specialization fits the handset and clears the close control")
	await _touch_button(second)
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(530)
	var carries: bool = "staff_loads" in game.world
	check(carries,"The second assignment has its own visible cargo rack")
	if carries:
		check(game.world.staff_loads[1].visible and game.world.staff_loads[1].get_meta("part_kind")==1 and not game.world.staff_loads[0].visible,"The second worker visibly carries the real cable while the primary kit sits complete")
	for i in range(2750):
		if y.warehouse[1]==3 and y.warehouse[2]==2:
			break
		await process_frame
	check(y.warehouse[1]==3 and y.warehouse[2]==2 and y.warehouse[0]==0,"The second worker sources one full order beyond the reserved kit")
	check(y.cash==60 and y.integrity==54 and not y.workshop_order_done,"Neither worker automatically acts on those materials")
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.2))
	await go(y.STASH)
	await open_action("jobs")
	var deliver:=_find_button("Entregar · $75") if game.overlay else null
	check(deliver!=null and not deliver.disabled,"The separately supplied order is ready")
	if deliver and not deliver.disabled:
		await _touch_button(deliver)
	check(y.workshop_order_done and y.cash==135 and y.warehouse[1]==1 and y.warehouse[2]==1,"Manual handover leaves the whole kit untouched")
	await go(Vector2(.2,5.2))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	await open_action("machine")
	var review:Button
	for b: Button in game.overlay.find_children("*","Button",true,false):
		if b.text=="Reparar" and not b.disabled:
			review=b
	check(review!=null,"The same stock still supports actual maintenance")
	if review:
		await _touch_button(review)
	check(y.integrity==92 and y.cash==135 and y.warehouse[1]==0 and y.warehouse[2]==0,"Manual service uses one kit without consuming the order payout")
	await finish()

func finish() -> void:
	game.queue_free()
	await frames(3)
	print("Second helper through two shop roles and real stock: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
