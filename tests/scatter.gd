extends SceneTree

const Yard = preload("res://scripts/yard.gd")

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://scatter-test.json"
	game.state.field.seed_value = 48732
	root.add_child(game)
	game.set_process(false)
	var y: Yard = game.state
	var field := y.field
	for i in y.sites.size():
		assert(field.points[i].size()==y.sites[i].limit)
		for p in field.points[i]:
			assert(y.area_at(p)==y.sites[i].zone)
			assert(field.clear_of_props(p,y))
	y.position = field.points[1][2]
	y.walk_and_collect(Vector2.ZERO,.016)
	assert(y.pickup_origin==y.position and y.stock[1]==5)
	assert(not (field.masks[1] & 4))
	var reach := y.pickup_radius()
	y.magnet_level=3
	assert(y.pickup_radius()>reach)
	for i in 45:
		y.tick(.033)
		y.walk_and_collect(Vector2.ZERO,.033)
	assert(y.kg()>Yard.PARTS[1][1] and y.kg()<=y.capacity())
	var copy := Yard.new()
	copy.solids.assign(y.solids)
	copy.solid_unlocks.assign(y.solid_unlocks)
	assert(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))))
	copy.field.build(copy)
	assert(copy.field.points==field.points and copy.field.masks==field.masks)
	assert(copy.magnet_level==3 and copy.pickup_radius()==y.pickup_radius())
	y.position = Yard.SCALE
	y.unload_if_ready()
	for i in 160:
		y.tick(.05)
	assert(y.kg()==0 and y.cash>0)
	print("Scatter, pickup, magnet, JSON restore and sale PASS")
	game.queue_free()
	await process_frame
	quit()
