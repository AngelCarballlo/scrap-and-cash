extends "res://tests/two_shift_tradeoff.gd"

func invest_in_jig() -> bool:
	return true

func gather_and_store(part: int, piles: Array) -> void:
	var y=game.state
	for pile in piles:
		if y.warehouse[part]>=2:
			break
		await go(Vector2(.2,5.15))
		await go(pile)
		await frames(95)
		await go(Vector2(.2,5.15))
		await go(Yard.STASH)
		await open_action("jobs")
		var store:=_find_button("Guardar lo que llevas")
		if store and not store.disabled:
			await _touch_button(store)
		if game.overlay_name=="jobs":
			await _touch_button(game.overlay.get_node("Card/CloseModal"))

func after_two_shifts() -> void:
	var y=game.state
	check(y.service_jig and y.integrity<100 and y.day==3,"Earn the guide and wear the press during the first two real shifts")
	if not y.service_jig:
		return
	await gather_and_store(1,[Vector2(-1.7,3.8),Vector2(-.1,5.3),Vector2(-1.7,3.8)])
	await gather_and_store(2,[Vector2(4.3,6.0),Vector2(4.4,6.0)])
	check(y.warehouse[1]>=2 and y.warehouse[2]>=2 and y.kg()==0,"Two real deposits create stock to keep or sell")
	await go(Yard.STASH)
	await open_action("jobs")
	var physical: Button=game.overlay.get_node_or_null("Card/WithdrawSurplus")
	check(physical!=null and not physical.disabled,"Surplus action appears after the earned maintenance guide")
	if not physical or physical.disabled:
		return
	var before_cash: int=y.cash
	var quote: int=y.surplus_load_kg()
	check(physical.text.contains(str(quote)+" kg") and root.get_visible_rect().encloses(physical.get_global_rect()),"The exact loaded mass reads before choosing on the short viewport")
	await _touch_button(physical)
	check(y.cash==before_cash and y.kg()==quote and y.warehouse[1]>=1 and y.warehouse[2]>=1,"A touch transfers only the previewed mass and protects the review stock")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await sell_bag()
	check(y.kg()==0 and y.cash>before_cash and y.warehouse[1]>=1 and y.warehouse[2]>=1,"Real press pays the sale without taking stored materials")
	var before_cable:int=y.warehouse[1]
	var before_tube:int=y.warehouse[2]
	var before_integrity:int=y.integrity
	await go(Yard.SERVICE)
	await open_action("machine")
	var full: Button
	if game.overlay_name=="machine":
		for child in game.overlay.find_children("*","Button",true,false):
			if child.text=="Reparar" and not child.disabled:
				full=child
	check(full!=null,"The reserved parts really enable complete repair")
	if full:
		await _touch_button(full)
	check(y.integrity>before_integrity and y.warehouse[1]==before_cable-1 and y.warehouse[2]==before_tube-1,"Use both reserved materials for the actual service")
	print("RESERVE day=",y.day," moved_kg=",quote," sale=",y.cash-before_cash," integrity=",before_integrity,"->",y.integrity)
