extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var service := OS.get_cmdline_user_args().has("service")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://repair-rate-choice-proof-%s.json" % str(service)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Worn workshop save with stock from previous trips. Choices/processing are actual scene input.
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.zone=1
	y.tool=1
	y.pack=1
	y.day=4
	y.cash=180
	y.integrity=54
	y.position=Vector2(-.9,8.35)
	y.bag[5]=2
	y.warehouse[0]=1
	y.warehouse[1]=1
	y.warehouse[2]=1
	await frames(3)
	await go(Yard.SERVICE)
	await open_action("machine")
	check(game.overlay!=null and y.integrity==54 and y.kg()==12 and y.cash==180,"Both repair choices use the same held load, money and tired press")
	var quick: Label=game.overlay.find_child("RepairRateQuick",true,false)
	var full: Label=game.overlay.find_child("RepairRateService",true,false)
	check(quick!=null and full!=null,"The existing repair cards show their distinct resulting rates")
	if quick and full:
		check(quick.text.contains("2.6") and full.text.contains("3.0") and quick.text.contains("kg/s"),"Can compare the actual post-repair rates at 54 percent")
		check(root.get_visible_rect().encloses(quick.get_global_rect()) and root.get_visible_rect().encloses(full.get_global_rect()),"Both fit the short handset inside the repair screen")
	var candidates: Array=game.overlay.find_children("*","Button",true,false).filter(func(b):return b.text=="Reparar" and not b.disabled)
	check(candidates.size()==2,"Both repair decisions remain available")
	if candidates.size()<2:
		quit(1)
		return
	var actual_choice: Label=full if service else quick
	var preview := actual_choice.text if actual_choice else ""
	await _touch_button(candidates[1 if service else 0])
	check(y.integrity==(92 if service else 69) and y.cash==180 and preview.contains("%.1f" % y.throughput()),"The chosen preview agrees with the real confirmed press and costs no cash")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Yard.SCALE)
	check(y.mass_pending==12 and y.money_pending==90,"The predicted throughput applies to a real same-sized load with no changed cash price")
	await wait_for_press()
	check(y.cash==270 and y.kg()==0 and y.day_mass==12,"The ordinary sale still pays once")
	game.queue_free()
	await frames(3)
	print("Compare real resulting rates before committing repair stock: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
