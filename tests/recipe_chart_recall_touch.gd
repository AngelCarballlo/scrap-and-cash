extends "res://tests/workshop_order_touch.gd"

var partial := OS.get_cmdline_user_args().has("partial")

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://recipe-ground-recall.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Dársena save, no cargo or funds added during play.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=3
	y.tool=3
	y.pack=2
	y.day=8
	y.cash=100
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	await read_recipe()
	var first=game.overlay.get_node("Card/CoastChart")
	check(first.pile_points().size()==2,"Both current block piles are on the recipe chart")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	var common: Button=game.top.get_node("CoastChartButton")
	await _touch_button(common)
	var cleared: Button = game.overlay.get_node_or_null("Card/GeneralChart")
	check(cleared!=null,"The yard redraw keeps the recipe and offers the standard chart on demand")
	if cleared==null:
		await finish()
		return
	await _touch_button(cleared)
	check(game.overlay.get_node("Card/ModalTitle").text=="Dársena" and game.overlay.get_node("Card/CoastChart").pile_points().is_empty(),"Returning to the main chart is explicit and clears all recipe highlights")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await open_action("shop")
	await read_recipe()
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	await go(Vector2(-.15,5.15))
	await go(Vector2(-.15,-7.2))
	await _touch_button(common)
	var current=game.overlay.get_node("Card/CoastChart")
	var location: Vector2=current.closest_pile()
	var part_name := "Compresor" if partial else "Bloque"
	var farther := Vector2(4.25,-20.4) if partial else Vector2(-3.9,-24.3)
	check(game.overlay.get_node("Card/ModalTitle").text==part_name and current.pile_points().size()==2,"The yard chart recalls this recipe after actual walking")
	check(location in current.pile_points() and location.distance_to(y.position)<farther.distance_to(y.position),"The highlighted pile is the nearest actual candidate from this position")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	check(game.overlay_name=="","Closing the chart opened on the road returns to walking, not a remote shop")
	# Take the branch shown by the road map (only the rail path is known in advance).
	await go(Vector2(-.15,location.y))
	await go(location)
	await frames(100)
	check(y.bag[9 if partial else 10]==1 and y.cash==100,"Following the highlighted site gathers a literal part without a transaction")
	await _touch_button(common)
	var expected_title := "Compresor" if partial else "Dársena"
	check(game.overlay.get_node("Card/ModalTitle").text==expected_title,"The route stays while something is missing and clears only after collecting the requested amount")
	await finish()

func read_recipe() -> void:
	var node := "Card/ProjectMap_dispatch_%02d" % (9 if partial else 10)
	await _touch_button(game.overlay.get_node(node))
	check(game.overlay_name=="chart" and game.overlay.get_node("Card/ModalTitle").text==("Compresor" if partial else "Bloque"),"The same specific tile opens the map")

func finish() -> void:
	game.queue_free()
	await frames(3)
	print("Use a recipe chart on the road, clear or fulfill it: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
