extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://freight-east-compressor.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Late save: western pile nearly exhausted; eastern source untouched. All later cargo is physical.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.tool=3
	y.pack=2
	y.boots=1
	y.day=8
	y.cash=2550
	y.workers=1
	y.worker_focus=Yard.WORKER_KIT
	y.projects["dispatch"]=true
	y.warehouse[8]=4
	y.warehouse[2]=2
	y.warehouse[9]=1
	y.stock[18]=1
	y.salvage=1 << Yard.COAST.RELAY_COMPONENT
	y.position=Vector2(-.15,-17.85)
	var east_before:int=y.stock[21]
	await go(Vector2(-3.4,-18))
	await frames(100)
	check(y.stock[18]==0 and y.bag[9]==1 and y.stock[21]==east_before,"The marked first source is physically exhausted by the player")
	await go(Vector2(-.15,-17.85))
	await go(Vector2(-.15,-10.65))
	await go(Yard.COAST.RELAY)
	await wait_for_press()
	check(y.bag[9]==0 and y.warehouse[9]==1 and y.cash>2550,"Real ordinary sale leaves the recipe still one compressor short")
	await go(Vector2(-.15,-10.65))
	await go(Vector2(.2,5.15))
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	await _touch_button(game.overlay.get_node("Card/ProjectMap_sorter_09"))
	var map:Control=game.overlay.get_node("Card/CoastChart")
	check(map.pile_points()==[Vector2(4.25,-20.4)],"Only the stocked eastern physical source is on the map")
	var order:=_find_button("Enviar ayudante · 1 pieza")
	var quote:=game.overlay.find_child("FreightSource",true,false) as Label
	check(quote!=null and quote.text.contains("Este") and root.get_visible_rect().encloses(quote.get_global_rect()),"The compact source quote tells the player it is the east trip")
	check(order!=null and not order.disabled,"An actual route to stocked east can be selected when west is depleted")
	if not order or order.disabled:
		print("EAST baseline physical=",map.pile_points()," disabled=",true)
		quit(1)
		return
	await _touch_button(order)
	check(y.worker_freight==9 and y.worker_site()==21,"The worker takes the explicitly quoted real source")
	var route:=Yard.freight_route(y.worker_site())
	for seg in range(1,route.size()):
		for sample in range(101):
			var along:=route[seg-1].lerp(route[seg],float(sample)/100)
			for solid:Rect2 in y.solids:
				check(not solid.grow(.35).has_point(along),"The animated route has physical clearance on this source")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(87)
	var path:String=game.save_path
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=path
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	y=game.state
	check(y.worker_freight==9 and y.worker_site()==21 and y.stock[18]==0 and y.stock[21]==east_before,"Real disk restore pins east without reserving or removing phantom cargo")
	var east_seen:=false
	for i in range(1250):
		if y.worker_freight<0:
			break
		var rack:Node3D=game.world.staff_loads[0]
		var point:=Vector2(rack.global_position.x,rack.global_position.z)
		east_seen=east_seen or (rack.visible and rack.get_meta("part_kind",-1)==9 and point.x>1.0 and point.y<-19.5)
		await process_frame
	check(east_seen and y.warehouse[9]==2 and y.stock[21]==east_before-1 and y.stock[18]==0 and y.worker_freight==-1 and y.worker_focus==Yard.WORKER_KIT,"The worker visibly returns from east with one literal compressor and resumes its previous job")
	await go(Vector2(1.0,8.7))
	await go(y.SHOP)
	await open_action("shop")
	await _touch_button(_find_button("Obras"))
	var install:=_find_button("Instalar $2.450")
	check(install!=null and not install.disabled,"Honest alternate freight can fund the original recipe requirement")
	if install:
		await _touch_button(install)
	check(y.projects["sorter"] and y.warehouse[9]==0,"Project consumes exact delivered materials")
	print("EAST finish seen=",east_seen," remaining=",y.stock[21]," cash=",y.cash)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)
