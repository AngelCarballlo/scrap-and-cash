extends "res://tests/two_shift_tradeoff.gd"

func after_two_shifts() -> void:
	var y=game.state
	await buy_equipment("86","Equipo")
	check(y.tool==1,"Earned savings buy the first useful tool")
	# Visit the known optional shore cache while the new day still has energy.
	await go(Vector2(1.0,8.7))
	await go(Yard.HOME)
	await go(Vector2(0,9.52))
	var coast_guide := game.world.stage.get_node_or_null("WestCacheApproach") as Node3D
	check(coast_guide != null and not coast_guide.visible,"No guide badge follows the player from the yard")
	await go(Vector2(-7.6,9.52))
	check(coast_guide != null and coast_guide.visible,"The southern approach around the van is marked when it matters")
	await go(Vector2(-10.7,9.52))
	await go(Vector2(-10.7,6.48))
	check(y.crew_parts()>=1,"Walking the coast uncovers the first real component and earns its reward")
	await go(Vector2(-10.7,9.52))
	check(coast_guide != null and not coast_guide.visible,"The route cue retires after finding the component")
	await go(Vector2(0,9.52))
	await go(Yard.HOME)
	var entrance := [Vector2(4.3,6.0),Vector2(-1.7,3.8),Vector2(2.1,3.8)]
	for trip in range(10):
		if y.cash>=215:
			break
		await earn_trip(entrance[trip%entrance.size()])
	check(y.cash>=215,"A real route saves the gate fee")
	await go(Vector2(.2,5.15))
	await go(Vector2(.2,3.60))
	check(game.gate_pay.visible and not game.gate_pay.disabled,"The actual opening prompt accepts the earned cash and tool")
	if game.gate_pay.visible and not game.gate_pay.disabled:
		await _touch_button(game.gate_pay)
	check(y.zone==1,"Opening the gate reaches the workshop")
	if y.zone!=1:
		return
	print("HIRE_STAGE workshop day=",y.day," cash=",y.cash," kg=",y.mass_total," workshop_tubes=",y.warehouse[2])
	var workshop := [Vector2(-4.3,1.45),Vector2(4.4,1.0),Vector2(-2.9,-1.4),Vector2(4.4,3.7)]
	for trip in range(17):
		if y.cash>=420:
			break
		await earn_trip(workshop[trip%workshop.size()])
	check(y.cash>=420,"The better material route can fund the real first hire")
	if y.cash>=420:
		await buy_equipment("420","Patio")
		check(y.workers==1,"Actual shop touch hires the worker from a run that began with zero cash")
		var tubes:=_find_button("Tubos")
		check(tubes!=null,"The earned first employee has the material assignment control")
		if tubes:
			await _touch_button(tubes)
			await _touch_button(game.overlay.get_node("Card/CloseModal"))
			for i in range(940):
				if y.warehouse[2]>0:
					break
				await process_frame
			check(y.worker_focus==2 and y.warehouse[2]>0,"The earned worker brings the requested material")
	print("HIRE_STAGE hired=",y.workers," day=",y.day," cash=",y.cash," kg=",y.mass_total," workshop_tubes=",y.warehouse[2])

func buy_equipment(price: String, tab: String) -> void:
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.70))
	await go(Yard.SHOP)
	await open_action("shop")
	var page:=_find_button(tab)
	if page:
		await _touch_button(page)
	var button:=_find_button("Comprar  $"+price)
	check(button!=null and not button.disabled,"The actual purchase "+price+" is available, not injected")
	if button and not button.disabled:
		await _touch_button(button)
	if game.overlay_name!="" and price!="420":
		await _touch_button(game.overlay.get_node("Card/CloseModal"))

func earn_trip(pile: Vector2) -> void:
	var y=game.state
	if y.energy<=0:
		await night_and_report("repeat")
	await go(Vector2(.2,5.15))
	if pile.y<3.0:
		await go(Vector2(.2,2.4))
	await go(pile)
	await frames(110)
	if pile.y<3.0:
		await go(Vector2(.2,2.4))
	await sell_bag()
