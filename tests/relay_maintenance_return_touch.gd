extends "res://tests/dock_dismantle_touch.gd"

func exercise() -> void:
	var service:=not OS.get_cmdline_user_args().has("relay")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://relay-maintenance-%s.json" % str(service)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Muelle; near wear floor, stored one complete kit from prior shifts.
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.day=5
	y.tool=3
	y.efficiency=1
	y.pack=1
	y.boots=1
	y.cash=22
	y.integrity=36
	y.day_mass=29
	y.mass_total=166
	y.warehouse[1]=1
	y.warehouse[2]=1
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.position=Vector2(.2,-8.60)
	var rates:Array[float]=[]
	var cash0:int=y.cash
	var units:int=0
	for trip in range(3):
		await go(Vector2(.2,-8.60))
		if trip<2:
			await go(Vector2(-3.9,-8.2))
		else:
			await go(Vector2(.2,-13.75))
			await go(Vector2(-4.2,-14.5))
		await frames(155)
		print("COLLECTED branch=",service," trip=",trip," motors=",y.bag[6]," cargo=",y.bag)
		check(y.bag[6]==3,"Same three actual motors each time")
		units+=y.bag[6]
		await go(Vector2(.2,-8.60))
		if service and trip==0:
			await go(Vector2(.45,3.8))
			await go(Vector2(.90,4.4))
			await go(Vector2(1.45,5.08))
			await go(Vector2(1.45,7))
			await go(Vector2(-.9,8.35))
			await go(y.SERVICE)
			await open_action("machine")
			var full:Button
			if game.overlay:
				var rate:Label=game.overlay.find_child("RepairRateService",true,false)
				if rate:
					for item:Node in rate.get_parent().get_children():
						if item is Button and not item.disabled:
							full=item
			check(full!=null and y.bag[6]==3 and y.mass_pending==0,"Physical main service opens with stock and without stealing the motor load")
			if full:
				await _touch_button(full)
				await _touch_button(game.overlay.get_node("Card/CloseModal"))
			check(y.integrity==74 and y.warehouse[1]==0 and y.warehouse[2]==0,"Real service spends just the stored kit")
			await go(y.SCALE)
		else:
			await go(Vector2(-.15,-10.65))
			await go(Yard.COAST.RELAY)
		var value:int=y.money_pending
		var mass:int=y.mass_pending
		var elapsed:float=y.process_left
		check(value==204 and mass==21,"Each port sells the same three motors at the original rate")
		rates.append(elapsed)
		await wait_sale()
		print("TRIP branch=",service," number=",trip," cash=",y.cash," gross=",value," kg=",mass," energy=",y.energy," t=",y.elapsed," processing=",elapsed," press=",y.integrity)
		if service and trip==0:
			await go(Vector2(-.9,8.35))
			# Curve around the outside of the two well-stocked piles; never bypass pickup.
			await go(Vector2(5.18,7.77))
			await go(Vector2(6.54,7.19))
			await go(Vector2(6.52,3.8))
			await go(Vector2(6.07,3.08))
			await go(Vector2(5.26,2.63))
			await go(Vector2(3.55,2.57))
			await go(Vector2(2.72,2.14))
			await go(Vector2(1.90,1.98))
			await go(Vector2(.24,1.98))
			check(y.kg()==0,"Outer route with Pinza and full stock keeps the sack empty")
			if y.kg()>0:
				print("RED cargo=",y.bag," position=",y.position)
				quit(1)
				return
		else:
			await go(Vector2(-.15,-10.65))
	await go(Vector2(.2,-8.60))
	check(y.cash==cash0+612 and units==9 and y.can_close(),"Actual sales settle and meet the closing quota")
	check(y.warehouse[1]==int(not service) and y.warehouse[2]==int(not service),"Only maintenance consumes reserve, not Relay")
	print("END branch=",service," cash=",y.cash," press=",y.integrity," energy=",y.energy," kgday=",y.day_mass," t=",y.elapsed," batch_seconds=",rates," end=",y.position)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
