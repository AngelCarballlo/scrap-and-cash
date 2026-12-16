extends "res://tools/test_input.gd"

func exercise():
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://water-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	var w = game.world
	var y: Yard = game.state
	var sea: ShaderMaterial = w.water
	check(sea.get_shader_parameter("wreck_center")==Yard.Arch.WRECK.get_center(),"Upper wreck anchor")
	check(sea.get_shader_parameter("drowned_center")==Yard.Arch.DROWNED.get_center(),"Lower wreck anchor")
	check(sea.get_shader_parameter("shore") is Texture2D,"Shore field available")
	y.zone = 3
	y.boat.repaired = true
	y.boat.occupied = true
	y.driving = true
	y.position = Vector2(57.,19.)
	y.boat.at = y.position
	y.boat.heading = -PI*.5
	y.boat.velocity = Vector2.LEFT*5.
	var vessel: Node3D = w.recovery_models[y.boat.id()][0]
	var hull := vessel.get_child(0) as MeshInstance3D
	for t in [PI*.25,PI*.75]:
		w.ticker = t
		w.update_yard(y,0.,-1,Vector2.ZERO)
		var bounds := hull.global_transform*hull.get_aabb()
		check(bounds.position.y<-.58 and bounds.end.y>-.58,"Keel stays in the water throughout the bob")
		check(is_equal_approx(sea.get_shader_parameter("tide"),t),"World clock drives the sea")
		var state = sea.get_shader_parameter("sea_state")
		check(state is Vector4 and state.w==1.,"Full wake underway")
		var wake = sea.get_shader_parameter("boat_wake")
		check(wake is Vector4 and Vector2(wake.x,wake.y)==y.position and wake.z<-.99 and absf(wake.w)<.001,"Wake follows boat")
	y.reduced = true
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(sea.get_shader_parameter("tide")==0. and sea.get_shader_parameter("sea_state").w==0.,"Reduced motion freezes surface and hides wake")
	y.reduced = false
	y.boat.velocity = Vector2.ZERO
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(sea.get_shader_parameter("sea_state").w==0.,"No moving wake while stopped")
	y.zone = 2
	w.update_yard(y,.05,-1,Vector2.ZERO)
	check(sea.get_shader_parameter("boat_wake")==Vector4.ZERO,"No phantom waterline before the boat appears")
	for peak in [.49,3.89,6.64,11.07,13.66,17.14]:
		check(w._breaker_phase(peak+.001)<.01 and w._breaker_phase(peak-.001)>.99,"Wave breaks with the surf")
		check(is_equal_approx(w._breaker_phase(peak+.5),w._breaker_phase(peak+19.75)),"Surf clock loops cleanly")
	print("Coast / wake ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
