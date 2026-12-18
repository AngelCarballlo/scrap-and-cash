extends "res://tests/southern_workshop_cues.gd"

func exercise():
	await start()
	await enter(S.SALT)
	var dust:=part("SaltDust") as MultiMeshInstance3D
	check(dust!=null and not dust.visible,"Salt crystal dust exists but is off before the drive starts")
	await push(0)
	await push(1)
	check(dust!=null and not dust.visible,"Engaging idle gears does not shed dust")
	await push(2)
	check(dust!=null and dust.visible and dust.multimesh.instance_count<=12,"Live transmission sheds bounded salt dust")
	y.reduced=true
	await frames(4)
	check(dust!=null and not dust.visible,"Reduced motion keeps salt dust still")
	y.reduced=false
	await expect_open_and_exit(S.SALT)

	# Check the same machinery from outside before entering the real shutter.
	y.position=S.DOORS[S.REED]+Vector2.DOWN*.48
	y.fast_render=false
	w.snap_camera_next=true
	await frames(6)
	var mill:Node3D=w.stage.get_node("ReedMill")
	var wheel:=mill.get_node("Paddles") as Node3D
	var wake:=mill.get_node("Wake") as CPUParticles3D
	var rest:=wheel.rotation.z
	await frames(18)
	check(is_equal_approx(wheel.rotation.z,rest) and not wake.emitting and not wake.visible,
		"Blocked Acequia leaves the exterior paddle wheel and spray motionless")
	await enter(S.REED)
	var surface:=part("ReedSurface") as MeshInstance3D
	var foam:=part("ReedFoam") as MultiMeshInstance3D
	var material:=surface.material_override as ShaderMaterial if surface!=null else null
	check(material!=null and foam!=null and not foam.visible,"The still stone canal has a surface but no spill foam")
	await push(2)
	await push(0)
	check(material!=null and material.get_shader_parameter("running")==false,"Water stays still until sluice opens")
	await push(1)
	check(material!=null and material.get_shader_parameter("running")==true,"The opened sluice sends water through the channel")
	check(foam!=null and foam.visible and foam.multimesh.instance_count<=12,"Spill has bounded, visible foam")
	y.reduced=true
	await frames(6)
	var epoch:float=material.get_shader_parameter("shift") if material!=null else -1.
	await frames(12)
	check(material!=null and is_equal_approx(material.get_shader_parameter("shift"),epoch) and foam.visible,"Reduced motion freezes surface and foam without hiding the flow")
	y.reduced=false
	await expect_open_and_exit(S.REED)
	check(wake.emitting and wake.visible and not is_equal_approx(wheel.rotation.z,rest),
		"Opening the sluice starts the exterior wheel and spray on return")
	var save:=y.snapshot()
	check(y.restore(save) and y.station_open(S.REED),"Reload preserves the repaired mill")
	y.position=S.DOORS[S.REED]+Vector2.DOWN*.48
	w.snap_camera_next=true
	await frames(10)
	check(wake.emitting,"Reload preserves the visible exterior effect")
	y.reduced=true
	await frames(4)
	rest=wheel.rotation.z
	await frames(8)
	check(is_equal_approx(wheel.rotation.z,rest) and not wake.emitting,
		"Repaired exterior still honors reduced motion")
	game.queue_free()
	await frames(2)
	print("Salinas and Acequia state-linked art ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
