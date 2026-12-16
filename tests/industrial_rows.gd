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
	var fx = game.world.district_effects
	var cam: Camera3D = game.world.cam
	cam.global_position = fx.coil.global_position+Vector3.UP*8
	fx.sync(cam,.1,false)
	check(fx.bolt.get_surface_count()==1 and fx.sparks[0].emitting,"Arc and sparks")
	fx.sync(cam,.2,true)
	check(not fx.coil.visible and not fx.sparks[0].emitting,"Reduced motion")
	cam.global_position = fx.outlet.global_position+Vector3.UP*8
	fx.sync(cam,.3,false)
	check(fx.spray[0].emitting and not fx.coil.visible,"Local spray only")
	cam.global_position = fx.surf.global_position+Vector3.UP*8
	fx.sync(cam,.8,false)
	check(fx.breakers[1].emitting and not fx.spray[0].visible,"Crest hits hull, distant spray sleeps")
	fx.sync(cam,.8,true)
	check(not fx.breakers[1].visible and not fx.breakers[1].emitting,"Reduced motion disables surf")
	check(Yard.Arch.water_at(Vector2(-63,8.18)),"Outflow reaches sea")
	for x in range(26):
		for z in range(9):
			check(Yard.Arch.water_at(Yard.Arch.WRECK.position+Vector2(x*.5,z*.475)),"Hull entirely offshore")
	var wreck: MeshInstance3D = game.world.stage.get_node("SunkenFreighter")
	check(wreck.position.y<-.65 and wreck.rotation.x>.2,"Listing below sea level")
	for obstacle:Rect2 in Yard.Arch.OBSTACLES:
		var old := Yard.new()
		old.zone = 3
		old.boat.repaired = true
		old.boat.occupied = true
		old.driving = true
		old.boat.at = Vector2(-63,6.6) if obstacle==Yard.Arch.OUTLET else obstacle.get_center()
		old.position = old.boat.at
		check(not Yard.Arch.navigable(old.position),"Sea obstacle")
		var loaded := Yard.new()
		check(loaded.restore(old.snapshot()) and loaded.position==loaded.boat.at and Yard.Arch.navigable(loaded.position),"Legacy boat moved into open water")
	print("Industrial rows ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
