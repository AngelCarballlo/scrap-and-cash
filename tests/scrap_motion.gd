extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")
var landed: Array[int] = []
var w
var y: Yard

func sync() -> void:
	w.update_yard(y,1./60.,y.nearest_site(),Vector2.ZERO)

func exercise() -> void:
	root.size = Vector2i(390,844)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://scrap-motion-%d.json" % Time.get_ticks_usec()
	game.state.field.seed_value = 48732
	root.add_child(game)
	await frames(3)
	game.set_process(false)
	y = game.state
	w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	w.scrap_landed.connect(func(kg: int): landed.append(kg))
	y.intro_step = Yard.Intro.DONE
	y.zone = 3
	y.tool = 3
	y.magnet_level = 3
	y.position = y.field.points[0][3]
	w.snap_camera_next = true
	sync()
	var holder: Node3D = w.site_visuals[0]
	var cash := y.cash
	var energy := y.energy
	var stock := y.stock[0]
	var mask := y.field.masks[0]
	var poses := []
	for child in holder.get_children():
		poses.append(child.global_transform)
	game._process(1./60.)
	game._flush_event()
	sync()
	var carried: Node3D = w.cargo
	var fx: Node3D = w.economy_fx
	check(y.bag[0]==4 and y.stock[0]==stock-4 and y.pickup_points.size()==4,"Ordinary walk-over takes four cans, once")
	var removed := 0
	for i in poses.size():
		if mask & (1<<i) and not (y.field.masks[0] & (1<<i)):
			removed += 1
			var matches := fx.get_children().filter(func(item): return item.global_transform.is_equal_approx(poses[i]))
			check(not holder.get_child(i).visible and matches.size()==1,"Each vacated terrain pose becomes exactly one moving mesh")
	check(y.energy==energy-4 and y.cash==cash,"Animation never changes payment or pickup energy")
	check(removed==4 and fx.get_child_count()==4 and carried.get_child_count()==0 and landed.is_empty(),"Never show a piece in hand AND in the air")
	print("WALK bag=",y.kg()," mask=",mask,"->",y.field.masks[0]," removed=",removed," flying=",fx.get_child_count()," carried=",carried.get_child_count())
	var copy := Yard.new()
	check(game.good_save and Save.read(game.save_path,copy) and copy.bag==y.bag and PackedInt32Array(copy.field.saved_masks)==y.field.masks and copy.stock==y.stock,"Save during flight keeps the new bag and depleted slots")
	await frames(32)
	sync()
	check(landed==[1,1,1,1] and fx.get_child_count()==0 and carried.get_child_count()==4,"All four individual arrivals settle without duplicates")
	landed.clear()

	# Double-tap a real dropped item immediately after working a different pile.
	y.position = Vector2(1,9.5)
	y.heading = Vector2.RIGHT
	w.snap_camera_next = true
	check(y.drop_piece(0),"Drop from the same bag")
	game._flush_event()
	sync()
	var pile: Node3D = w.drop_nodes[0]
	var from: Transform3D = pile.get_child(0).global_transform
	var pixel: Vector2 = w.cam.unproject_position(from.origin)*w.size/Vector2(w.viewport.size)
	check(game._object_at(pixel)=="drop_0","The actual rendered scrap can be tapped")
	for finger in [3,4]:
		touch(pixel,finger,true)
		touch(pixel,finger,false)
	sync()
	check(y.ground_drops.is_empty() and w.drop_nodes.is_empty() and y.bag[0]==4,"Two taps must only transfer one part")
	check(fx.get_child_count()==1 and fx.get_child(0).global_transform.is_equal_approx(from),"A manual pickup starts on the loose part, not at the previous pile")
	print("TAP bag=",y.kg()," drops=",y.ground_drops.size()," launch=",from.origin," active=",fx.get_child_count())
	y.reduced = true
	sync()
	await frames(32)
	sync()
	check(fx.get_child_count()==0 and landed==[1] and carried.get_child_count()==4,"Reduced motion mid-lift settles once, without a late repeat")
	landed.clear()

	y.reduced = false
	y.fast_render = true
	w.set_fluency(true)
	y.position = y.field.points[0][2]
	y.car_position = y.position
	y.car_repaired = true
	y.bag[0] = y.capacity()-1
	y.reset_work()
	check(y.board_car(),"Mount the real bike")
	sync()
	stock = y.stock[0]
	game._process(1./60.)
	var seated: bool = not carried.visible and w.bike_seated
	check(not w.mover.is_playing(),"Do not replay the standing pickup gesture on the bike")
	check(seated and fx.get_child_count()==1 and y.kg()==y.capacity(),"Fast rendering keeps a readable lift to the rider, hands on handlebars")
	for i in 36:
		game._process(1./60.)
		await frames(1)
	check(landed==[1] and fx.get_child_count()==0 and y.stock[0]==stock-1,"Full bag prevents further pickups, sounds and effects")
	print("RIDE kg=",y.kg()," stock=",stock,"->",y.stock[0]," seated=",seated," landed=",landed)

	# Change spaces during a lift, then hand a second pickup to the press immediately.
	landed.clear()
	check(y.exit_car(),"Leave the bike")
	game._flush_event()
	y.bag.fill(0)
	y.position = Yard.REST
	y.ground_drops.append({"part":0,"count":2,"at":Yard.REST+Vector2(.5,.5)})
	sync()
	var top: Transform3D = w.drop_nodes[0].get_child(1).global_transform
	game._start_action("drop_0")
	sync()
	check(y.ground_drops[0].count==1 and fx.get_child_count()==1 and fx.get_child(0).global_transform.is_equal_approx(top),"Lift the top piece of a loose stack")
	y.enter_cabin()
	sync()
	check(landed==[1] and fx.get_child_count()==0 and carried.get_child_count()==1 and y.kg()==1,"Never drag a flight across the cabin threshold")
	y.leave_cabin()
	y.position = Yard.REST
	sync()
	game._start_action("drop_0")
	y.position = Yard.SCALE
	check(y.unload_if_ready()==2,"Feed both pieces on the frame the second one was collected")
	game._flush_event()
	sync()
	check(y.kg()==0 and y.mass_pending==2 and y.ground_drops.is_empty() and landed==[1,1],"Settle the second piece on immediate handoff")
	await frames(36)
	sync()
	check(fx.get_child_count()==0 and carried.get_child_count()==0 and landed==[1,1],"No stale tween, mesh or landing after a change of scene")
	var before := y.cash
	var pending := y.money_pending
	y.tick(5.)
	check(y.cash==before+pending and y.mass_pending==0 and pending>0,"Press credits the transferred weight once")
	print("HANDOFF amount=",pending," landed=",landed," bag=",y.kg()," fx=",fx.get_child_count())
	# More units than the displayed loose stack must not leave a copy under the arc.
	landed.clear()
	y.position = Yard.REST
	y.bag.fill(0)
	for n in 6:
		y.bag[0] += 1
		check(y.drop_piece(0),"Build a stack of six loose pieces")
		game._flush_event()
	sync()
	check(y.ground_drops.size()==1 and y.ground_drops[0].count==6,"Six drops form one stack")
	var tip := Yard.Loader.VISIBLE_DROP_PIECES-1
	var loose: Transform3D = w.drop_nodes[0].get_child(tip).global_transform
	game._start_action("drop_0")
	sync()
	var refill: MeshInstance3D = w.drop_nodes[0].get_child(tip)
	check(y.ground_drops[0].count==5 and y.bag[0]==1 and fx.get_child_count()==1,"Transfer a single loose piece at the five-mesh limit")
	check(not refill.visible and fx.get_child(0).global_transform.is_equal_approx(loose),"No duplicate top piece while six becomes five")
	print("SATURATED stock=",y.ground_drops[0].count," visible_tip=",refill.visible," flights=",fx.get_child_count())
	await frames(34)
	sync()
	check(w.drop_nodes[0].get_child(tip).visible and fx.get_child_count()==0 and carried.get_child_count()==1 and landed==[1],"Reveal the fifth piece after the lift, once")
	game.queue_free()
	await frames(2)
	quit(int(failed))
