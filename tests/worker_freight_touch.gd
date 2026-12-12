extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var freight:=OS.get_cmdline_user_args().has("freight")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://worker-freight-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established route: bought Expedición and a helper in prior shifts, one compressor
	# short on this recipe. No cargo, stock, or money injected after play starts.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.boots=1
	y.pack=2
	y.cash=2550
	y.workers=1
	y.worker_focus=Yard.WORKER_KIT
	y.projects["dispatch"]=true
	y.warehouse[8]=4
	y.warehouse[2]=2
	y.warehouse[9]=1
	var before:int=y.stock[18]
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	await _touch_button(game.overlay.get_node("Card/ProjectMap_sorter_09"))
	check(game.overlay_name=="chart" and game.overlay.get_node("Card/ModalTitle").text=="Compresor","The physical recipe remains locatable through actual touch")
	var action:=_find_button("Enviar ayudante · 1 pieza")
	check(action!=null and not action.disabled and root.get_visible_rect().encloses(action.get_global_rect()),"The existing physical recipe chart can assign one stocked part to an available hired worker")
	if freight and action:
		await _touch_button(action)
		var cancel:=_find_button("Cancelar viaje")
		check(cancel!=null and y.warehouse[9]==1 and y.stock[18]==before,"Assignment is reversible and neither gives nor reserves a phantom piece")
		if cancel:
			await _touch_button(cancel)
			check(_find_button("Enviar ayudante · 1 pieza")!=null and y.warehouse[9]==1 and y.stock[18]==before,"Explicit cancellation leaves real materials where they were")
			await _touch_button(_find_button("Enviar ayudante · 1 pieza"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(78)
	var path:String=game.save_path
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=path
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y=game.state
	check(y.worker_freight==(9 if freight else -1) and y.stock[18]==before,"A real disk reload keeps only the selected dispatch, with no premature delivery")
	var shown_load:=false
	for trip in range(3):
		await go(Vector2(1.0,8.7))
		await go(Vector2(.2,5.15))
		await go(Vector2(2.1,3.8))
		for i in range(180):
			if game.world.staff_loads[0].visible and game.world.staff_loads[0].get_meta("part_kind",-1)==9:
				shown_load=true
			await process_frame
		await go(Vector2(.2,5.15))
		await go(Vector2(-.9,8.35))
		await go(y.SCALE)
		await wait_for_press()
	check(y.cash>2550 and y.day_mass>0,"Player works and sells unrelated actual stock in parallel")
	check(y.warehouse[9]==(2 if freight else 1) and y.stock[18]==before-int(freight),"One literal compressor arrives only on the assigned trip")
	if freight:
		check(shown_load,"Return trip visibly carries a real compressor")
	check(y.worker_focus==Yard.WORKER_KIT,"The ordinary maintenance assignment continues afterward")
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	if freight:
		await _touch_button(game.overlay.get_node("Card/ProjectMap_sorter_09"))
		check(game.overlay_name=="chart" and _find_button("Enviar ayudante · 1 pieza")==null,"A fulfilled recipe slot cannot request another piece")
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
	var install:=_find_button("Instalar $2.450")
	check(install!=null and install.disabled==(not freight),"Targeted hauling prepares a project the same control route cannot buy")
	if freight and install and not install.disabled:
		await _touch_button(install)
		check(y.projects["sorter"] and y.warehouse[9]==0,"An actual tap installs the existing project using physical delivered stock")
	print("FREIGHT mode=",freight," kg=",y.day_mass," cash=",y.cash," compressor at warehouse=",y.warehouse[9]," remaining pile=",y.stock[18]," project=",y.projects["sorter"])
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.15))
	await go(Vector2(4.3,6.0))
	await frames(155)
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	var base:=0
	var cargo:int=y.kg()
	for part in range(y.bag.size()):
		base+=y.bag[part]*int(Yard.PARTS[part][2])
	var before_sale:int=y.cash
	await go(y.SCALE)
	var credited:int=y.money_pending
	check(cargo>0 and credited==int(float(base)*(1.1 if freight else 1.0)),"A genuinely played second sale gets only the existing separator bonus if that project could be built")
	print("SECOND HAUL mode=",freight," kg=",cargo," payout=",credited)
	await wait_for_press()
	check(y.cash==before_sale+credited,"Normal sale pays exactly once, separate from the freight trip")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
