extends "res://tests/first_hire_route.gd"

func after_two_shifts() -> void:
	var y=game.state
	var buy_light:=OS.get_cmdline_user_args().has("light")
	var piles := [Vector2(4.3,6.0),Vector2(-1.7,3.8),Vector2(2.1,3.8),Vector2(8.2,6.3),Vector2(13.2,7.3)]
	for trip in range(15):
		if y.cash>=270 and y.can_close():
			break
		await earn_trip(piles[trip%piles.size()])
	check(y.day==3 and y.cash>=270,"Play funds a real defensive choice on shift 3")
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.70))
	await go(Yard.SHOP)
	await open_action("shop")
	var page:=_find_button("Valla")
	if not page:
		check(false,"Reach the defense shop through the actual menu")
		return
	await _touch_button(page)
	var risk: int=y.passive_loss_quote()
	var saving: int=risk-y.passive_loss_quote("lights")
	var note:=game.overlay.find_child("DefenseSavingLights",true,false) as Label
	check(note!=null and note.text.contains(str(saving)) and saving>0,"Budget card exposes the matched-cash passive saving")
	if note:
		var price:=_find_button("Comprar  $120")
		check(root.get_visible_rect().encloses(note.get_global_rect()) and price!=null and not note.get_global_rect().intersects(price.get_global_rect()),"Saving and actual button fit without hiding cost")
	var balance:=game.overlay.find_child("DefenseBalanceLights",true,false) as Label
	var price_button:=_find_button("Comprar  $120")
	check(balance!=null and balance.text.contains(str(y.remaining_after_passive_night("lights"))),"The same purchase card includes the after-price minimum")
	if balance:
		check(root.get_visible_rect().encloses(balance.get_global_rect()) and price_button!=null and not balance.get_global_rect().intersects(price_button.get_global_rect()),"The remaining-balance number is a label, not a second purchase action")
	if buy_light:
		var origin:int=y.cash
		var button:=_find_button("Comprar  $120")
		if button:
			await _touch_button(button)
		check(y.lights and y.cash==origin-120,"The user really buys the light at listed price")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.70))
	for expected_day in [3,4]:
		for i in range(17):
			if y.can_close():
				break
			await earn_trip(piles[i%piles.size()])
		await wait_for_press()
		check(y.can_close(),"Physical routes meet the next shift quota: "+str(y.day_mass)+"/"+str(y.close_quota()))
		var forecast: int=y.passive_loss_quote()
		var cash_before: int=y.cash
		await go(Vector2(1.0,8.70))
		await go(Yard.REST)
		await frames(24)
		check(y.phase=="night","Actual bed starts the tested raid, at "+str(y.position))
		await wait_for_dawn()
		check(y.day==expected_day+1 and y.last_shift.stolen==forecast and y.cash==cash_before-forecast,"The real vault debit agrees with the pre-night upper bound when not intervening")
		print("EXPOSURE shift=",expected_day," lights=",y.lights," cash_before=",cash_before," forecast=",forecast," stolen=",y.last_shift.stolen)
