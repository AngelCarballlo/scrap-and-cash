extends "res://tests/dawn_salvage_touch.gd"

const BENCH := Vector2(-2.44,-9.6)

func exercise() -> void:
	var sell:=OS.get_cmdline_user_args().has("sell")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://dock-dismantle-%s.json" % str(sell)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Existing Muelle, partial quota, relay restored. No initial cargo/repair inventory.
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.day=5
	y.tool=2
	y.pack=1
	y.boots=1
	y.cash=22
	y.integrity=45
	y.day_mass=29
	y.mass_total=166
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.position=Vector2(.2,-8.60)
	await go(Vector2(-3.9,-8.2))
	await frames(125)
	check(y.bag[6]==2 and y.kg()==14 and y.stored()==0,"Two real dock motors come from ordinary collection, with no free reserve")
	var before_energy:int=y.energy
	var quote:int=0
	if sell:
		await go(Vector2(.2,-8.60))
		await go(Vector2(-.15,-10.65))
		await go(Yard.COAST.RELAY)
		quote=y.money_pending
		check(y.mass_pending==14 and quote==136,"Original east pad is the actual full cash alternative")
		await wait_sale()
	else:
		await go(Vector2(-2.55,-8.20))
		await go(BENCH)
		check(y.kg()==14 and y.mass_pending==0 and y.cash==22,"West bank is outside the intake; no sale before choice")
		await open_action("dismantle")
		var dismantle:=_find_button("Desmontar motor") if game.overlay else null
		check(dismantle!=null and not dismantle.disabled and root.get_visible_rect().encloses(dismantle.get_global_rect()),"Existing service side offers one explicit compact motor exchange")
		if not dismantle:
			print("DOCK BASELINE no exchange; shelf pos=",y.position," actual context=",game._context())
			quit(1)
			return
		var copy:=str(game.overlay.get_node("Card/ModalKicker").text)
		check(copy.contains("6 de energía") and copy.contains("$68"),"The physical exchange quotes real energy and forgone base value before touching")
		check(y.energy==before_energy and y.bag[6]==2,"Reading the offer has no hidden use")
		var at:=dismantle.get_global_rect().get_center()
		await _touch_button(dismantle)
		touch(at,8,true)
		await frames(1)
		touch(at,8,false)
		await frames(2)
		check(game.overlay_name=="","A repeated tap does not reuse the completed modal")
		check(y.bag[6]==1 and y.bag[1]==1 and y.bag[2]==1 and y.kg()==12 and y.cash==22 and y.energy==before_energy-6 and y.warehouse[2]==0 and y.mass_pending==0,"One motor becomes just the two usable carried parts; no payment or quota")
		var restored:=Yard.new()
		check(restored.restore(y.snapshot()) and restored.bag==y.bag and restored.energy==y.energy,"Existing save already records exactly what was exchanged")
		await go(Vector2(-2.55,-8.20))
		await go(Vector2(.2,-8.60))
	await go(Vector2(-.15,-10.65))
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	await open_action("machine")
	var full:Button
	var rate:Label=game.overlay.find_child("RepairRateService",true,false) as Label
	if rate:
		for option:Node in rate.get_parent().get_children():
			if option is Button and not option.disabled:
				full=option
	check((full==null)==sell,"Cash route has no complete kit; exchange route can actually review the press on this return")
	if full:
		var old:int=y.integrity
		await _touch_button(full)
		check(y.integrity==mini(old+38,100) and y.bag[6]==1 and y.bag[2]==0 and y.cash==22,"The dock exchange gives a genuine free full repair, not another sale")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	if not sell:
		await go(y.SCALE)
		quote=y.money_pending
		check(quote>=68 and y.mass_pending>=7,"The other motor can still be sold through the ordinary physical press")
		await wait_sale()
	check(y.can_close() and y.cash==22+quote,"Only the later normal sale adds cash and quota")
	dismantle_guards()
	print("DOCK sell=",sell," cash=",y.cash," kg=",y.day_mass," energy=",y.energy," press=",y.integrity," immediate_price=",quote)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func wait_sale() -> void:
	for i in range(1100):
		if game.state.mass_pending==0:
			break
		await process_frame


func dismantle_guards() -> void:
	for case in ["one motor","full sack","exact energy","earlier yard","wrong tool","insufficient energy","outside bench","day ended"]:
		var yard:=Yard.new()
		yard.intro_step=Yard.Intro.DONE
		yard.zone=1 if case=="earlier yard" else 2
		yard.tool=1 if case=="wrong tool" else 2
		yard.position=Yard.SCALE if case=="outside bench" else BENCH
		yard.phase="night" if case=="day ended" else "day"
		yard.energy=5 if case=="insufficient energy" else (6 if case=="exact energy" else 20)
		yard.bag[6]=1
		yard.bag[0]=5 if case=="full sack" else 0
		var loaded:int=yard.kg()
		var energy:int=yard.energy
		var allowed:bool=case in ["one motor","full sack","exact energy"]
		check(yard.dismantle_motor()==allowed,"Guard real material exchange: "+case)
		check(yard.kg()==loaded-(2 if allowed else 0) and yard.energy==energy-(6 if allowed else 0) and yard.bag[0]==(5 if case=="full sack" else 0) and yard.cash==0 and yard.day_mass==0,"No phantom cargo or sale for "+case)
