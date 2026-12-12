extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var unattended:=OS.get_cmdline_user_args().has("unattended")
	var focus:=unattended or OS.get_cmdline_user_args().has("focus")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://placement-touch-proof.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established yard with purchased defenses, day's work already recorded.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=8
	y.tool=3
	y.boots=1
	y.cash=2900
	y.day_mass=41
	y.mass_total=485
	y.baton=true
	y.trap=true
	y.turret=true
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Pelea"))
	var concentrate:=_find_button("Caja ×2")
	var split:=_find_button("Repartir")
	var till:=_find_button("Tienda ×2")
	check(concentrate!=null and split!=null and till!=null,"The existing defense tab has an actual reversible compact placement control")
	if concentrate and split and till:
		for b: Button in [concentrate,split,till]:
			check(root.get_visible_rect().encloses(b.get_global_rect()),"Each real placement fits without covering the controls")
		await _touch_button(till)
		await _touch_button(_find_button("Repartir"))
		if focus:
			await _touch_button(_find_button("Caja ×2"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(78)
	check(y.cash==2900 and y.kg()==0,"Placement doesn't buy, spend, or invent materials")
	var path: String=game.save_path
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=path
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y=game.state
	var extra:Node3D=game.world.stage.find_child("ExtraVaultTrap",true,false)
	var extra_east:Node3D=game.world.stage.find_child("ExtraTillTrap",true,false)
	check(extra!=null and extra_east!=null and extra.is_visible_in_tree()==focus and not extra_east.is_visible_in_tree() and game.world.till_defenses["trap"].is_visible_in_tree()==(not focus),"Saved placement is physically visible on the correct side after a real restart")
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the matched night")
	await go(Vector2(4.02,8.56))
	var hits:=0
	for i in range(500):
		if y.phase!="night":
			break
		if not unattended and y.wave_cursor==1 and y.can_strike():
			var hp:int=y.raid_hp
			await strike()
			if y.raid_hp<hp:
				hits+=1
		else:
			await process_frame
	check(y.day==9,"Wait at the selected manual lane until dawn")
	var waves: Array=y.last_shift.get("waves",[])
	print("PLACEMENT mode=",focus," hits=",hits," waves=",waves," cash=",y.cash)
	if unattended:
		check(hits==0 and waves==[-1,188,-1] and y.cash==2712,"Concentrating but leaving the gap unattended only moves which attack gets through")
	elif focus:
		check(hits==1 and waves==[-1,-1,-1] and y.cash==2900,"Double safe traps stop the tougher sapper while the player actively covers the abandoned trap lane")
	else:
		check(hits==0 and waves==[-1,-1,188] and y.cash==2712,"Dividing the same traps keeps runner automatic but concedes the stronger sapper when standing east")
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
