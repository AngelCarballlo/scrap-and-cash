extends "res://tests/first_hire_route.gd"

func exercise() -> void:
	var invest:=OS.get_cmdline_user_args().has("light")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://early-workshop-prep.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	check(await earn_boots(),"Entire test starts with zero cash and earns the actual boots")
	var light_piles := [Vector2(4.3,6.0),Vector2(-1.7,3.8),Vector2(8.2,6.3),Vector2(-4.2,6.4),Vector2(13.2,7.3)]
	for pile:Vector2 in light_piles:
		if y.cash>=86:
			break
		await earn_trip(pile)
	await buy_equipment("86","Equipo")
	check(y.tool==1,"Actual raw material funds early Palanca")
	var entrance:= [Vector2(4.6,3.7),Vector2(4.6,3.7),Vector2(4.6,3.7),Vector2(-7.3,9.3),Vector2(13.2,7.3)]
	for pile:Vector2 in entrance:
		if y.cash>=215 or y.energy<=0:
			break
		await earn_trip(pile)
		print("ENTRY cash=",y.cash," energy=",y.energy," stock4=",y.stock[4])
	if y.cash>=215 and y.energy>0:
		await open_workshop()
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night","Actual bed starts the first raid")
	await go(Vector2(1.0,8.55))
	await stop_wave(0)
	await wait_for_dawn()
	check(y.day==2 and y.last_shift.repelled==1,"First night is really played and defended")
	if y.zone==0:
		for i in range(10):
			if y.cash>=215:
				break
			await earn_trip(entrance[i%entrance.size()])
		await open_workshop()
	check(y.zone==1 and y.day==2,"Fresh workshop is genuinely available before night two")
	if y.zone!=1 or y.day!=2:
		quit(1)
		return
	var piles:=[Vector2(-4.3,1.45),Vector2(4.4,1.0),Vector2(-2.9,-1.4),Vector2(4.4,3.7)]
	for trip in range(9):
		if y.cash>=200 and y.can_close():
			break
		await earn_trip(piles[trip%piles.size()])
	check(y.day==2 and y.cash>=200 and y.can_close(),"Physical higher-value stock earns first prep and meets second quota")
	var before_spend:int=y.cash
	if invest:
		await buy_equipment("120","Valla")
		check(y.lights and y.cash==before_spend-120,"Actual shop purchase uses the original light")
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night" and y.day==2 and y.raid_schedule.size()==2,"Second bed starts first two-wave live raid")
	var before_night:int=y.cash
	# Hold one spot near the safe. When the second flank is telegraphed, compare the earliest actionable time.
	await go(Vector2(-.9,9.25))
	await go(Vector2(-4.0,9.25))
	await stop_wave(0)
	await stop_wave(1)
	await wait_for_dawn()
	print("WORKSHOP night2 lights=",y.lights," cash before shop=",before_spend," pre-night=",before_night," dawn=",y.cash," raid=",y.last_shift," gate=",y.zone)
	check(y.day==3,"Actual day three starts")
	if y.day==3:
		await after_second_night()
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func stop_wave(index: int) -> void:
	var y=game.state
	var strikes:=0
	var first:float=-1
	var warning:float=-1
	for i in range(430):
		if y.wave_cursor>index or (y.wave_cursor==index and y.deterred) or y.phase!="night":
			break
		if y.wave_cursor==index and y.is_warning() and warning<0:
			warning=y.night_clock
		if y.wave_cursor==index and y.can_strike() and game._context()=="hit":
			if first<0:
				first=y.night_clock
			var hp:int=y.raid_hp
			await strike()
			if y.raid_hp<hp:
				strikes+=1
		else:
			await process_frame
	print("WAVE ",index," first=",first," warning=",warning," hits=",strikes," player=",y.position," t=",y.night_clock)

func open_workshop() -> void:
	var y=game.state
	var money:int=y.cash
	await go(Vector2(.2,5.15))
	# Approach the funded wall from the real heavy pile, well outside its entrance.
	await go(Vector2(4.6,3.7))
	print("SIDE gate visible=",game.gate_card.visible," cash=",y.cash," position=",y.position)
	check(not game.gate_card.visible,"Approaching nearby heavy stock must not overlay a buy control for the distant gate")
	await _touch_button(game.gate_pay)
	check(y.zone==0 and y.cash==money,"A real tap beside the wall cannot pay for the gate")
	print("SIDE after tap zone=",y.zone," cash=",y.cash)
	if y.zone==0:
		await go(Vector2(.2,5.15))
		await go(Vector2(.2,3.6))
		check(game.gate_card.visible and game.gate_pay.visible and not game.gate_pay.disabled,"The central gate still accepts the same earned cash")
		if game.gate_pay.visible and not game.gate_pay.disabled:
			await _touch_button(game.gate_pay)
		check(y.zone==1 and y.cash==money-215,"Actual center crossing still pays exactly $215 once")
	print("GATE zone=",y.zone," cash=",y.cash," day=",y.day)

func after_second_night() -> void:
	pass
