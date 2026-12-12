extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://fresh-first-bed-landmark-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	var bed: Sprite3D=game.world.stations["bed"]
	check(bed.position.y>1.5,"The landmark stays above the physical shelter roof for the compact camera")
	check(y.cash==0 and y.energy==100 and y.intro_step==Yard.Intro.PICK,"Start from a fresh save without model writes")
	check(bed.visible and bed.modulate.a<.45 and game.intro_title.text.begins_with("1/3"),"The inactive bed remains a dim visual landmark, not a competing first action")
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(27)
	check(y.phase=="day" and not y.can_close(),"Actual entry cannot trigger night before collecting")
	await go(Vector2(1.0,8.7))
	var completed: bool=await earn_boots()
	if completed:
		await frames(2)
		check(y.can_close() and y.energy>0 and bed.visible and bed.modulate.a>.65 and not game.intro_card.visible,"After earning the first boots, the visible bed is a ready early-rest signal, not another tutorial")
		check(game.overlay_name=="" and y.phase=="day","Readiness never closes the day by itself")
		await go(Vector2(1.0,8.7))
		await go(y.REST)
		await frames(26)
		check(y.phase=="night" and y.at_bed() and not bed.visible and game.overlay_name=="","Only actual shed entry closes the shift and the badge retires")
	game.queue_free()
	await frames(3)
	print("Fresh first shift and actionable shed icon: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
