extends "res://tests/dawn_salvage_touch.gd"

const RADIATOR := Vector2(4.6,3.7)

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://first-prybar-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	check(await earn_boots(),"Start with zero cash, earn $500, and buy boots by real touch")
	await sell_bag()
	await go(Vector2(.2,5.15))
	await go(RADIATOR)
	await frames(65)
	var hint:=game.world.stage.find_child("PrybarPileHint",true,false) as Sprite3D
	check(y.zone==0 and y.tool==0 and y.bag[3]==0 and game.overlay_name=="","The real reachable radiator is unavailable with hands, without inventing interaction")
	check(hint!=null and hint.visible and Vector2(hint.position.x,hint.position.z).distance_to(y.sites[4].at)<.1,"A single physical prybar marker identifies the specific blocked pile")
	await go(Vector2(.2,5.15))
	await sell_bag()
	var light_piles := [Vector2(4.3,6.0),Vector2(-1.7,3.8),Vector2(8.2,6.3),Vector2(-4.2,6.4),Vector2(13.2,7.3)]
	for pile: Vector2 in light_piles:
		if y.cash>=86:
			break
		await go(Vector2(.2,5.15))
		await go(pile)
		await frames(120)
		await sell_bag()
		print("LIGHT pile=",pile," cash=",y.cash," energy=",y.energy)
	check(y.cash>=86 and y.kg()==0,"Normal light stock funds the first $86 tool")
	if y.cash<86:
		quit(1)
		return
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	var purchase:=_find_button("Comprar  $86")
	var icon:=game.overlay.find_child("PrybarShopHint",true,false) as TextureRect
	check(purchase!=null and not purchase.disabled and icon!=null and hint!=null and icon.texture==hint.texture,"The exact same world symbol identifies the actual tool for sale")
	var cash_before:int=y.cash
	if purchase and not purchase.disabled:
		await _touch_button(purchase)
	check(y.tool==1 and y.cash==cash_before-86,"The ordinary purchase uses the original price")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.15))
	await go(RADIATOR)
	check(hint!=null and not hint.visible,"The lock marker is gone with the needed tool")
	await frames(65)
	check(y.bag[3]>=1 and y.capacity()==10 and y.zone==0,"One real Palanca pass unlocks nearby heavy stock before passing the gate")
	print("FIRST TOOL cash before=",cash_before," after=",y.cash," radiators=",y.bag[3]," kg=",y.kg())
	await sell_bag()
	var after_tool:int=y.cash
	await go(Vector2(.2,5.15))
	await go(RADIATOR)
	await frames(85)
	await sell_bag()
	check(y.cash>after_tool and y.mass_total>=20,"Second actual heavy haul earns progression toward the gate")
	await go(Vector2(.2,5.15))
	await go(Vector2(-.15,3.8))
	check(game.gate_pay.visible and game.gate_cost.text=="$215" and not game.gate_hint.text.contains("Palanca"),"The physical Taller gate recognizes the purchased first tool and keeps its price")
	print("TALLER threshold cash=",y.cash," processed=",y.mass_total," energy=",y.energy)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func sell_bag() -> void:
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	await wait_for_press()
