extends SceneTree
const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for i in 4:
		var y := Yard.new()
		y.zone = [1,2,3,3][i]
		y.ridge_open = i==3
		y.tool = [1,2,3,3][i]
		y.intro_step = Yard.Intro.DONE
		y.position = [Yard.CAR_HOME+Vector2.RIGHT*1.7,y.shovel.at,y.boat.PIER,y.digger.at][i]
		var repair: Callable = [y.repair_car,y.use_loader,y.boat.use.bind(y),y.digger.use.bind(y)][i]
		var recipe: Dictionary = [{1:1,2:2},{2:1,3:1},{6:1,7:1},{6:1,9:1}][i]
		y.cash = 1000
		check(not repair.call() and y.cash==1000,"Coins alone cannot repair vehicle %d"%i)
		var first: int = recipe.keys()[0]
		y.bag[first] = recipe[first]
		y.cash = 0
		check(not repair.call() and y.bag[first]==recipe[first],"Missing parts never remove partial stock")
		for part: int in recipe:
			if part!=first:
				y.warehouse[part] = recipe[part]
		check(repair.call() and y.cash==0 and not y.driving,"Pieces repair vehicle at zero cash")
		check(y.bag[first]==0 and y.stored()==0,"Consumes exact pieces across both inventories")
		var restored := Yard.new()
		check(restored.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Restores the repaired vehicle")
		var fully: Array = [restored.car_repaired,restored.shovel.repaired,restored.boat.repaired,restored.digger.repaired]
		check(fully[i],"Repaired state stays recorded")
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://repair-parts-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	var y = game.state
	y.zone = 1
	y.intro_step = Yard.Intro.DONE
	y.position = Yard.CAR_HOME+Vector2.RIGHT*1.7
	y.cash = 0
	y.bag[1] = 1
	y.warehouse[2] = 2
	game._start_action("car")
	check(game.overlay_name=="vehicle_repair" and not y.car_repaired,"Touching a broken bike only opens its repair sheet")
	var action := game.overlay.get_node_or_null("Card/RepairVehicle") as Button
	check(action!=null and action.text=="Reparar" and not action.disabled and action.icon==null,
		"The repair button has no currency and uses parts availability")
	if action:
		action.pressed.emit()
	check(y.car_repaired and y.cash==0 and y.bag[1]==0 and y.warehouse[2]==0 and not y.driving,
		"Confirm once, consume pieces and leave the bike ready to board")
	game.queue_free()
	await process_frame
	print("Vehicle repairs: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
