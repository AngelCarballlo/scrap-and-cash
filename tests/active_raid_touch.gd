extends "res://tests/two_shift_tradeoff.gd"

func after_two_shifts() -> void:
	var y = game.state
	var piles := [Vector2(4.3,6.0),Vector2(-1.7,3.8),Vector2(2.1,3.8),Vector2(8.2,6.3)]
	for trip in range(16):
		if y.can_close():
			break
		await go(Vector2(.2,5.15))
		await go(piles[trip%piles.size()])
		await frames(95)
		await sell_bag()
	check(y.day==3 and y.can_close() and y.cash>0,"A real stake and shift three are earned")
	await go(Vector2(1.0,8.7))
	await go(Yard.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the third night")
	check(game.raid_pips[0].visible and game.raid_pips[1].visible and not game.raid_pips[2].visible,"Two approach windows are visible before either silhouette")
	var cash: int=y.cash
	await go(Vector2(2.4,7.45))
	await defend(0,true)
	await go(Vector2(-.9,7.45))
	await go(Vector2(-4.65,7.4))
	await defend(1)
	await wait_for_dawn()
	print("RAID_RESULT ",y.last_shift, " cash=",cash,"->",y.cash)
	check(not game.raid_pips[0].visible and not game.intro_pointer.visible,"The raid UI retires at dawn after the defended shift")
	check(y.last_shift.repelled==2 and y.last_shift.stolen==0 and y.cash==cash,"Two attacks repelled by touch with no cash loss")
	var wear: int=y.integrity
	await go(Vector2(-.9,7.45))
	await go(Vector2(-.9,9.35))
	await go(Yard.DAWN_SALVAGE)
	check(y.bag[1]==1 and y.bag[2]==1 and not y.raid_salvage,"The two waves leave one recoverable parcel, not duplicated rewards")
	await go(Vector2(-.9,9.35))
	await go(Vector2(-.9,8.35))
	await go(Yard.SERVICE)
	check(y.integrity==wear and y.bag[1]==1 and y.bag[2]==1,"Nothing is spent by approaching the damaged press")
	await open_action("machine")
	var full: Button
	for button: Button in game.overlay.find_children("*","Button",true,false):
		if button.text=="Reparar" and not button.disabled:
			full=button
	check(full!=null and wear<100,"The full service is funded by the defended shift")
	if full:
		await _touch_button(full)
	check(y.integrity==100 and y.bag[1]==0 and y.bag[2]==0 and y.cash==cash,"Spend recovered parts on repair without selling or losing cash")
	print("DAWN_REPAIR ",wear," -> ",y.integrity," cash=",y.cash)

func defend(index: int, pursue := false) -> void:
	var y = game.state
	var strikes := 0
	var signs: Array[float] = []
	var preview:=false
	var thumb: Vector2=game.stick_track.get_global_rect().get_center()
	if pursue:
		touch(thumb,4,true)
	for n in range(240):
		if y.wave_cursor>index or (y.wave_cursor==index and y.deterred):
			break
		if pursue and y.wave_cursor==index and y.is_warning():
			var target: Vector2=(y.raid_position()+Vector2(0,1.10))-y.position
			var b: Basis=game.world.cam.global_transform.basis
			var right:=Vector2(b.x.x,b.x.z).normalized()
			var down:=Vector2(b.z.x,b.z.z).normalized()
			var drag:=InputEventScreenDrag.new()
			drag.index=4
			drag.position=thumb+Vector2(target.dot(right),target.dot(down)).limit_length(.8)*60
			root.push_input(drag,true)
		if y.wave_cursor==index and game.world.thief.visible and not y.is_warning():
			preview = preview or (game.intro_pointer.visible and game.raid_arrow.visible and not game.action_panel.visible)
		if y.wave_cursor==index and game.raid_arrow.visible and (signs.is_empty() or signs.back()!=game.raid_arrow.rotation):
			signs.append(game.raid_arrow.rotation)
		if y.wave_cursor==index and y.can_strike() and game._context()=="hit":
			var hp:int = y.raid_hp
			var stamp:float = y.night_clock
			await strike()
			if y.raid_hp<hp:
				strikes += 1
			print("RAID_HIT ",index," t=",stamp," hp=",hp,"->",y.raid_hp," player=",y.position)
		else:
			await process_frame
	check(preview,"The intruder flank is signposted before the striking window on wave "+str(index))
	check(not signs.is_empty() and signf(signs.front())==float(1-2*index),"The raider signals change sides")
	if pursue:
		touch(thumb,4,false)
	print("RAID_WINDOW ",index," done=",y.deterred," time=",y.night_clock," strikes=",strikes," player=",y.position," enemy=",y.raid_position()," HUD=",signs)
