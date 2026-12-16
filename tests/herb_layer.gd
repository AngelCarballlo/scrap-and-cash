extends "res://tools/test_input.gd"

const Bank := preload("res://scripts/workyard_art.gd")

func exercise():
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://herb-layer-%d.json"%Time.get_ticks_usec()
	game.state.field.seed_value=161226
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	var w=game.world
	var y:Yard=game.state
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var herb:Node3D=w.stage.get_node_or_null("HerbLayer")
	check(herb!=null,"Missing shared herb layer in the playable world")
	if herb:
		var material:ShaderMaterial
		var triangles:=0
		var wear: Image=w.island.road_mask.get_image()
		check(herb.get_child_count()==5,"One foliage batch per mainland district")
		for batch:MeshInstance3D in herb.get_children():
			check(batch.mesh.get_surface_count()==1 and batch.cast_shadow==0,"Opaque one-surface, non-shadow batch")
			if material:
				check(material==batch.material_override,"One shared wind material")
			material=batch.material_override
			var arrays:Array=batch.mesh.surface_get_arrays(0)
			var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var weights:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
			triangles+=floori(points.size()/3.)
			var district:=int(str(batch.name).trim_prefix("District"))
			var outline:=Yard.Road.contour(district)
			var dry:=true
			var routes_clear:=true
			var fixed:=false
			var moveable:=false
			for i in points.size():
				fixed=fixed or (weights[i].x==0. and points[i].y<.06)
				moveable=moveable or (weights[i].x>.5 and points[i].y>.18)
				var at:=Vector2(points[i].x,points[i].z)
				if weights[i].x==0.:
					dry=dry and Geometry2D.is_point_in_polygon(at,outline)
				if district==1:
					var uv:=Vector2i((at+Vector2(80.,86.))*8.)
					routes_clear=routes_clear and not Yard.Pump.reserved(at) and not Yard.Wrecks.reserved(at) and not Bank.bank_floor(at) and wear.get_pixelv(uv).b==0.
			check(dry and routes_clear,"Roots on dry land, no leaves in the bay or the actual painted pump service lanes")
			check(fixed and moveable,"Roots stay pinned while blade tips can bend")
			check(batch.mesh.get_aabb().size.y>0.2 and batch.mesh.get_aabb().size.y<1.46,"Plants are scaled below standing eye level")
		check(triangles<17000,"Geometry cap, all five districts")
		print("Herb triangles over five districts: ",triangles)
		check(material and material.shader and "TIME" not in material.shader.code,"Wind shares the yard clock and can freeze")
		if material:
			w.update_yard(y,.4,-1,Vector2.ZERO)
			check(float(material.get_shader_parameter("wind_clock"))>0.,"Yard advances the shared wind")
			y.reduced=true
			w.update_yard(y,.4,-1,Vector2.ZERO)
			check(float(material.get_shader_parameter("wind_clock"))==0.,"Reduce motion freezes wind")
			y.reduced=false
			y.fast_render=true
			w.update_yard(y,.4,-1,Vector2.ZERO)
			check(float(material.get_shader_parameter("wind_clock"))==0.,"Fluency freezes wind")
	game.queue_free()
	await frames(3)
	print("Herb layer ","FAIL" if failed else "PASS")
	quit(int(failed))
