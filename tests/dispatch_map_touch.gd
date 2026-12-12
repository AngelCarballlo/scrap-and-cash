extends "res://tests/workshop_order_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://darsena-recipe-map-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established workshop; all map interaction and the eventual installation are real.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=3
	y.tool=3
	y.pack=2
	y.day=8
	y.cash=2750
	y.warehouse[7]=3
	y.warehouse[9]=2
	y.warehouse[10]=1
	y.stock[18]=0 # Only the later compressor pile remains on the chart.
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	var source: Button=game.overlay.get_node_or_null("Card/ProjectMap_dispatch_09")
	check(source!=null,"From the real logistics recipe, a compressor tile opens a focused version of the same chart")
	if not source:
		await finish()
		return
	check(source.accessibility_name.contains("Compresor") and root.get_visible_rect().encloses(source.get_global_rect()),"The material reading target fits a short touchscreen and is named")
	await _touch_button(source)
	check(game.overlay_name=="chart" and game.overlay.get_node("Card/ModalTitle").text=="Compresor","The actual tap opens the existing chart with its specific part, not a generic tooltip")
	var map=game.overlay.get_node_or_null("Card/CoastChart")
	check(map!=null and map.pile_points()==[Vector2(4.25,-20.4)] and not map.shows_dispatch(),"The focused chart shows usable stock only, not a spent pile or unbuilt siding")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	check(game.overlay_name=="shop" and _find_button("Instalar $2.650")!=null,"Closing the focused map returns to the same Obras recipe")
	var buy:=_find_button("Instalar $2.650")
	if buy:
		await _touch_button(buy)
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	var common: Button=game.top.get_node_or_null("CoastChartButton")
	check(common!=null,"The normal chart is still accessible from the yard")
	if common:
		await _touch_button(common)
		map=game.overlay.get_node_or_null("Card/CoastChart")
		check(map!=null and map.pile_points().is_empty() and map.shows_dispatch(),"The ordinary chart shows the installed siding without unrelated material pins")
	await finish()

func finish() -> void:
	game.queue_free()
	await frames(3)
	print("Use the existing chart from a recipe and find the built siding: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
