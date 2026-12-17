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
	game.queue_free()
	await frames(2)
	print("Salinas and Acequia state-linked art ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
