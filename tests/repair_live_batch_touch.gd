extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	check_small_batch()
	var options:=OS.get_cmdline_user_args()
	var repair:=not options.has("keep")
	var relay:=options.has("relay")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://repair-live-batch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Workshop/Muelle save. Cash, existing repair parts and wear predate the trip.
	y.intro_step=Yard.Intro.DONE
	y.zone=2 if relay else 1
	y.tool=2
	y.pack=2
	y.boots=1
	y.day=5
	y.cash=180
	y.integrity=45
	y.warehouse[1]=1
	y.warehouse[2]=1
	y.position=Vector2(.2,-8.6) if relay else Vector2(1.3,6.2)
	if relay:
		y.salvage=1 << Yard.COAST.RELAY_COMPONENT
		await go(Vector2(-3.9,-8.2))
		await frames(125)
		await go(Vector2(.2,-8.6))
		await go(Vector2(-.15,-10.65))
		await go(Yard.COAST.RELAY)
	else:
		await go(Vector2(4.6,4.4))
		await frames(100)
		await go(Vector2(1.3,6.2))
		await go(Vector2(-.9,8.35))
		await go(Yard.SCALE)
	var lot:int=y.mass_pending
	var credit:int=y.money_pending
	check(lot>=14 and credit>0 and y.cash==180 and y.kg()==0,"Physical intake starts the only batch and doesn't pay yet")
	check(y.batch_port==(Yard.Port.RELAY if relay else Yard.Port.MAIN),"The chosen port feeds the existing press")
	if relay:
		await go(Vector2(-.15,-10.65))
		await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(Yard.SERVICE)
	await open_action("machine")
	check(game.overlay_name=="machine" and y.mass_pending==lot and y.process_left>1.0,"Actual repair bench reached while the batch is still in progress")
	if not game.overlay:
		quit(1)
		return
	var before:float=y.process_left
	var before_wear:int=y.wear_kg
	var rate:float=y.throughput()
	await frames(30)
	check(y.process_left==before and y.cash==180,"Opening or holding the modal can't advance the queue")
	var hint:=game.overlay.find_child("RepairTimeService",true,false) as Label
	var options_repair:Array=game.overlay.find_children("*","Button",true,false).filter(func(b):return b.text=="Reparar" and not b.disabled)
	check(options_repair.size()==2,"Both repair alternatives are still available without changing inventory")
	if repair and options_repair.size()==2:
		check(hint!=null and hint.text.contains("−") and hint.text.contains(" s") and root.get_visible_rect().encloses(hint.get_global_rect()),"Existing card shows the seconds saved before spending")
		if hint:
			for line: String in hint.text.split("\n"):
				var width:=hint.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,hint.get_theme_font_size("font_size")).x
				check(width<=119 and hint.size.x<=119 and hint.size.y<=29,"Actual preview text fits each line within the original compact card")
				print("PREVIEW ",line," width=",width," box=",hint.size)
		await _touch_button(options_repair[1])
	var expected:float=before*rate/y.throughput() if repair else before
	print("LIVE relay=",relay," repair=",repair," old_seconds=",before," new_seconds=",y.process_left," expected=",expected," lot=",lot," quote=",credit," integrity=",y.integrity)
	check(is_equal_approx(y.process_left,expected) and (y.process_left<before)==repair,"Repair changes only the work still in the press")
	check(y.mass_pending==lot and y.money_pending==credit and y.wear_kg==before_wear and y.cash==180 and y.warehouse[1]==(0 if repair else 1),"No early payment, extra material or change to work done")
	var restored:=Yard.new()
	check(restored.restore(y.snapshot()) and restored.process_left==y.process_left and restored.mass_pending==lot and restored.money_pending==credit,"Exact same time and batch restore in existing format")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	if repair:
		var filepath:String=game.save_path
		await frames(78)
		var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(filepath))
		check(saved.integrity==83 and saved.mass_pending==lot and saved.money_pending==credit and saved.warehouse[1]==0,"Ordinary autosave records the paid repair and the live clock together")
		game.queue_free()
		await frames(3)
		game=(load("res://main.tscn") as PackedScene).instantiate()
		game.save_path=filepath
		root.add_child(game)
		await frames(4)
		game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		y=game.state
		check(y.mass_pending==lot and y.cash==180 and y.warehouse[1]==0 and y.process_left<=saved.process_left+.001 and y.process_left>=saved.process_left-.15,"Reopening resumes the stored seconds without a second speedup or payment")
	for i in range(900):
		if y.mass_pending==0:
			break
		await process_frame
	@warning_ignore("integer_division")
	var wear: int=(before_wear+lot)/18
	check(y.cash==180+credit and y.day_mass==lot and y.mass_pending==0 and y.integrity==(83 if repair else 45)-wear,"Full settlement pays once, same wear and real quota")
	print("FINISH relay=",relay," repair=",repair," cash=",y.cash," kg=",y.day_mass," elapsed=",y.elapsed)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func check_small_batch() -> void:
	var y:=Yard.new()
	y.intro_step=Yard.Intro.DONE
	y.integrity=45
	y.position=Yard.SCALE
	y.bag[0]=1
	y.warehouse[0]=1
	check(y.unload_if_ready()==1 and y.process_left==.72,"A minimum single-can processing window starts normally")
	y.position=Yard.SERVICE
	y.tick(.7)
	var remaining:float=y.process_left
	check(y.repair() and is_equal_approx(y.process_left,remaining) and y.cash==0,"A minimum-floor batch nearly finished neither restarts nor pays on repair")
	y.tick(.03)
	check(y.cash==4 and y.mass_pending==0 and y.day_mass==1,"Minimum-floor batch still pays its exact original amount once")
