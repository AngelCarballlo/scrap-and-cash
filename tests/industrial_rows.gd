extends "res://tools/test_input.gd"

const Rows := preload("res://scripts/industrial_rows.gd")

func exercise():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(4)
	var y: Yard = game.state
	for i in Rows.CENTERS.size():
		var block: MeshInstance3D = game.world.stage.get_node(Rows.NAMES[i])
		var center: Vector2 = Rows.CENTERS[i]
		var front := Vector2.DOWN*float(Rows.FRONT[i])
		check(block.mesh.get_surface_count()==1,"Single baked mesh per row")
		check(block.position==Vector3(center.x,0,center.y),"District anchor")
		var hits := 0
		for rect in y.solids:
			if rect.has_point(center):
				hits+=1
			check(not rect.has_point(center+front*2.6),"Clear apron")
		check(hits==1,"Single solid footprint")
		for x in range(-18,19):
			for z in range(-7,8):
				var p := center+Vector2(x,z)*.25
				check(Yard.Road.region(p)==i+1 and not Yard.Road.reserved(p),"Road clearance at "+str(p))
		check(not Rows.on_apron(Yard.Freight.STATIONS[i]),"Clear station")
	for entry in Yard.COAST.CACHES:
		check(not Rows.on_apron(entry[0]),"Clear cache")
	for slots in y.field.points:
		for p in slots:
			check(not Rows.on_apron(p),"Clear scrap spawn")
	print("Industrial rows ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
