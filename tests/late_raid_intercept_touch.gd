extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var automatic:=OS.get_cmdline_user_args().has("automatic")
	var patrol:=OS.get_cmdline_user_args().has("patrol")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://late-lanes.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late save with today's quota already earned. No positions/clock edited during raid.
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
	y.foam=automatic
	y.turret=automatic
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed opens the late left/right/left raid")
	# Route chosen before warning: either stand at the same spot near the vault
	# for all three waves, or cross toward each silhouette via real drag.
	var thumb: Vector2=game.stick_track.get_global_rect().get_center()
	await go(Vector2(-.9,9.25))
	await go(Vector2(-4.2,9.25))
	var idle_spot:Vector2=y.position
	var positions: Array[Vector2]=[]
	var struck: Array[int]=[0,0,0]
	var held:=false
	var saw_shop_warning:=false
	var mirrored:=false
	var saw_safe_warning:=false
	for n in range(600):
		if y.phase!="night":
			break
		if y.wave_cursor==0 and y.deterred:
			saw_shop_warning = saw_shop_warning or (game.world.shop_warning.visible and game.intro_pointer.visible and game.status_label.text=="Siguiente · Tienda")
		if y.wave_cursor==1 and y.deterred:
			saw_safe_warning = saw_safe_warning or (not game.world.shop_warning.visible and game.intro_pointer.visible and game.status_label.text=="Siguiente · Caja")
		if y.wave_cursor==1 and y.raid_in_view() and automatic:
			mirrored = mirrored or (game.world.till_defenses["trap"].is_visible_in_tree() and game.world.till_defenses["foam"].is_visible_in_tree() and game.world.till_defenses["turret"].is_visible_in_tree())
		if patrol and (y.raid_in_view() or y.previews_next_raid_target()):
			if not held:
				touch(thumb,4,true)
				held=true
			var destination:Vector2=y.raid_position()+Vector2(0,1.10)
			if y.deterred:
				# Get a head start between waves by using the clear aisle beside the bed.
				var go_shop:bool=game.status_label.text=="Siguiente · Tienda"
				destination=Vector2(3.2 if go_shop else -4.2,9.45)
			elif y.wave_cursor==1 and y.position.x<1.6:
				destination=Vector2(3.2,9.45)
			var target:Vector2=destination-y.position
			var b:Basis=game.world.cam.global_transform.basis
			var right:=Vector2(b.x.x,b.x.z).normalized()
			var down:=Vector2(b.z.x,b.z.z).normalized()
			var drag:=InputEventScreenDrag.new()
			drag.index=4
			drag.position=thumb+Vector2(target.dot(right),target.dot(down)).limit_length(.8)*60
			root.push_input(drag,true)
		elif held:
			touch(thumb,4,false)
			held=false
		if not automatic and y.can_strike() and game._context()=="hit":
			var wave:int=y.wave_cursor
			var hp:int=y.raid_hp
			var at:Vector2=y.position
			await strike()
			if y.wave_cursor==wave and y.raid_hp<hp:
				positions.append(at)
				struck[wave]+=1
		else:
			await process_frame
	if held:
		touch(thumb,4,false)
	check(y.phase=="day" and y.day==9,"All real waves resolve to the next day")
	check(saw_shop_warning,"The safe defender sees next counter before committing to the cross-yard route")
	if patrol or automatic:
		check(saw_safe_warning,"The same preview points back to the safe before the third wave")
	if automatic:
		check(mirrored and y.last_shift.repelled==3 and y.cash==2900 and struck==[0,0,0],"A visible second installation preserves successful fully automatic protection")
	elif patrol:
		check(y.last_shift.repelled==3 and y.cash==2900 and struck[1]>0,"Active cross-yard intercept can still repel all three")
	else:
		check(y.last_shift.repelled==2 and struck[1]==0 and y.last_shift.waves[1]>0,"Watching only the vault concedes the distant runner but stops both vault attackers")
	print("LATE mode=",patrol," idle=",idle_spot," strikes=",struck," positions=",positions," receipt=",y.last_shift," cash=",y.cash)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
