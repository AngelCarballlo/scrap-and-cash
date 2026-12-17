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
	# The two towers are horizontal-axis rigs with vertical rotor planes with three tapered airfoils
	# in a single baked surface per LOD. Existing footprints are retained.
	var art = game.world.art
	check(art.turbines.size()==2 and art.fans.size()==2,"Two wind turbines; two original axial coolers")
	var previous_position := y.position
	var previous_phase := y.phase
	var previous_fast := y.fast_render
	var previous_reduced := y.reduced
	var previous_indoors := y.indoors
	y.phase = "day"
	y.fast_render = false
	y.reduced = false
	y.indoors = false
	for turbine in art.turbines:
		var p := Vector2(turbine.site.position.x,turbine.site.position.z)
		var footprint := Rect2(p-Vector2(1.6,1.6),Vector2(3.2,3.2)).grow(.18)
		check(y.solids.has(footprint),"Original tower collision")
		check(turbine.site.mesh.get_surface_count()==1,"Baked tower")
		check(turbine.rotor.get_parent()==turbine.yaw,"Separate yaw and rotor")
		check(turbine.high.mesh.get_surface_count()==1 and turbine.low.mesh.get_surface_count()==1,"Single rotor surface per LOD")
		check(turbine.high.mesh.surface_get_array_len(0)>turbine.low.mesh.surface_get_array_len(0),"Lower vertex count at distance")
		check(turbine.high.mesh.get_aabb().size.z<1.0 and turbine.high.mesh.get_aabb().size.y>3.0,"Vertical rotor has physical depth")
		y.position = p
		turbine.tick(y,1.0)
		var initial: float = turbine.rotor.rotation.z
		for i in range(1,21):
			turbine.tick(y,1.0+i*.1)
		check(turbine.high.visible and not turbine.low.visible and turbine.detail.visible,"Near LOD")
		check(not is_equal_approx(turbine.rotor.rotation.z,initial),"Rotor accelerates")
		var frozen: float = turbine.rotor.rotation.z
		y.reduced = true
		turbine.tick(y,3.1)
		check(is_equal_approx(turbine.rotor.rotation.z,frozen),"Reduced motion freezes rotor")
		y.reduced = false
		y.fast_render = true
		turbine.tick(y,3.2)
		check(turbine.low.visible and not turbine.high.visible and not turbine.detail.visible and is_equal_approx(turbine.rotor.rotation.z,frozen),"Fluency freezes and lowers LOD")
		y.fast_render = false
		y.position = p+Vector2(50,0)
		turbine.tick(y,3.3)
		check(turbine.low.visible and is_equal_approx(turbine.rotor.rotation.z,frozen),"Distant rotor sleeps")
		print("Turbine mesh vertices near/far: ",turbine.high.mesh.surface_get_array_len(0),"/",turbine.low.mesh.surface_get_array_len(0))
	var coastal := 0
	for node in game.world.stage.get_children():
		var hull := node.get_node_or_null("BakedWorkboat") as MeshInstance3D
		if hull==null:
			continue
		coastal += 1
		check(hull.mesh.get_surface_count()==1 and hull.get_aabb().size.z>7.5,"Baked shaped workboat")
		var p := Vector2(node.position.x,node.position.z)
		check(y.solids.has(Rect2(p-Vector2(3.75,1.625),Vector2(7.5,3.25)).grow(.18)),"Original wreck collision")
	check(coastal==2,"Both historic coastal wrecks replaced")
	y.position = previous_position
	y.phase = previous_phase
	y.fast_render = previous_fast
	y.reduced = previous_reduced
	y.indoors = previous_indoors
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
