extends "res://tools/test_input.gd"

func exercise():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y:Yard = game.state
	var w = game.world
	y.zone=3
	y.ridge_open=true
	y.boat.repaired=true
	y.intro_step=Yard.Intro.DONE
	var mill: MeshInstance3D = w.stage.get_node("OreMill")
	check(mill.mesh.get_surface_count()==1,"The mill is one baked draw plus the moving assemblies")
	var gear: MeshInstance3D = mill.get_node("Flywheel")
	var ram: MeshInstance3D = mill.get_node("Hammer")
	var shower: CPUParticles3D = mill.get_node("Scale")
	y.position=Vector2(30,-45.5)
	w.cam.position=mill.position+Vector3(1,11,12)
	w.rows.sync(w.cam,.15,y)
	var angle := gear.rotation.z
	var up := ram.position.y
	w.rows.sync(w.cam,.61,y)
	check(not is_equal_approx(gear.rotation.z,angle) and ram.position.y<up-.43,"Transmission and hammer cycle")
	check(shower.emitting,"Sparks leave the billet at impact")
	w.rows.sync(w.cam,1.5,y)
	check(not shower.emitting,"No permanent spray")
	y.position=Vector2(30,-52.25)
	w.rows.sync(w.cam,2.61,y)
	check(mill.material_override is ShaderMaterial and gear.material_override==mill.material_override,"A shared cutaway keeps the robot legible on the loading side")
	y.position=Vector2(30,-45.5)
	y.reduced=true
	w.rows.sync(w.cam,2.62,y)
	check(not shower.visible and not shower.emitting and mill.material_override==null,"Reduced effects, no residual cutaway")
	angle=gear.rotation.z
	w.rows.sync(w.cam,4.61,y)
	check(is_equal_approx(gear.rotation.z,angle),"Reduced mode stops the wheels")
	y.reduced=false
	w.cam.position=Vector3.ZERO
	w.rows.sync(w.cam,6.61,y)
	check(not shower.emitting and not shower.visible,"No distant particles")
	for p in [Vector2(30,-52.7),Vector2(30,-47.6),Vector2(35.6,-50.5)]:
		for wall in y.solids:
			check(not wall.has_point(p),"Aprons and passage below the gantry stay walkable "+str(p))
	print("Living workshops ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
