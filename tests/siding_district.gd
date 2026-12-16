extends "res://tests/siding_touch.gd"

const S := Yard.Siding

func walk_leg(p:Vector2):
	var at:=screen(Vector3(p.x,0.,p.y))
	check(game.get_global_rect().has_point(at) and game._object_at(at)=="","Ground reachable at "+str(p)+" "+str(at))
	var from:Vector2=y.position
	tap(at)
	await settle()
	check(y.position.distance_to(p)<.21 and not y.indoors,"Actual tap walked "+str(from)+" -> "+str(y.position)+" wanted "+str(p))
	print("ROUTE ",from," -> ",y.position)

func slot(i:int) -> Vector2:
	return screen(w.siding_room.anchor(i))

func exercise():
	await start()
	# Repaired loader parked in the hatch line must not return a player
	# inside its body. It is moved here only in this refusal fixture.
	var parked:Vector2=y.shovel.at
	y.shovel.repaired=true
	y.shovel.at=S.DOOR+Vector2.DOWN*.48
	await frames(3)
	check(not S.at_door(y) and not y.enter_siding() and not y.indoors,"Parked loader blocks both hint and entry")
	y.shovel.repaired=false
	y.shovel.at=parked
	y.bag[0]=y.capacity()-y.kg()
	check(y.kg()==y.capacity(),"A full backpack is allowed to move the selector, without a reward")
	await frames(3)
	# An open hatch does not grant a belt or a free reserve.
	y.belt=0
	tap(target("siding_door"))
	await frames(3)
	check(y.in_siding and w.siding_room.unlinked.visible,"No coupling without a belt")
	tap(slot(1))
	await settle()
	check(y.belt_reserve==-1 and not y.reserve_belt(6) and y.conveyor.source==-1,"Unbought selector cannot reserve or withdraw")
	verify_save(-1)
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.is_equal_approx(STAND),"Return at the same unblocked apron")
	# Arm a shipment before visiting, then actually use the detent inside
	# with its pending deposit. Fixture advances just that pre-existing
	# batch, not a scripted payout.
	y.belt=1
	y.position=PANEL
	check(y.conveyor.toggle(y),"Seed the already-dispatched batch")
	y.conveyor.tick(y,1./60.)
	y.conveyor.tick(y,2.7)
	check(y.conveyor.source==12 and y.stock[12]==1,"One motor already withdrawn")
	y.conveyor.toggle(y)
	await arrive(STAND)
	tap(target("siding_door"))
	await frames(3)
	tap(slot(1))
	await settle()
	check(y.belt_reserve==6 and y.conveyor.source==12 and y.stock[12]==1 and y.stock[16]==1,"Changing reservation does not return a motor already in flight")
	verify_save(6)
	var before:Vector2i=root.size
	touch(slot(1),7,true)
	drag(slot(3))
	root.size=Vector2i(548,960) if before.x>before.y else Vector2i(940,585)
	await frames(4)
	touch(slot(3),7,false)
	check(game.move_finger==-2 and y.belt_reserve==6 and w.siding_room.preview<0.,"Resizing cancels a drag")
	root.size=before
	y.energy=0
	await frames(4)
	tap(target("siding_exit"))
	await settle()
	check(not y.indoors and y.position.is_equal_approx(STAND),"Can return with no energy")
	# Walk with no energy only to isolate belt extraction from ordinary
	# automatic pickups; this does not change the player's walking speed.
	for p:Vector2 in [Vector2(57.9,.18),Vector2(55.,.15),Vector2(52.4,-1.7),
			Vector2(49.5,-3.15),Vector2(47.35,-5.4),Vector2(45.7,-7.5),PANEL]:
		await walk_leg(p)
	check(y.conveyor.can_reach(y),"Reached the real power switch")
	tap(screen(w.power_switch.global_position))
	await frames(10)
	check(y.conveyor.source==12 and y.stock[12]==1 and y.stock[16]==1,"Live motor still in flight after selector and walk")
	for i in 198:
		await frames(1)
		if y.cash>0:
			break
	check(y.cash==72 and y.mass_total==7 and y.stock[12]==1 and y.stock[16]==1,"First and only payment of the already en-route motor")
	for i in 15:
		if y.conveyor.source==13:
			break
		await frames(1)
	check(y.conveyor.source==13 and y.stock[12]==1 and y.stock[16]==1,"Next choice is the alternator, not either protected motor")
	tap(screen(w.power_switch.global_position))
	var save_path: String = game.save_path
	var packed: Array = y.bag.duplicate()
	game.queue_free()
	await frames(2)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path=save_path
	root.add_child(game)
	await frames(4)
	y=game.state
	w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	check(y.belt_reserve==6 and y.conveyor.source==13 and y.cash==72 and y.stock[12]==1 and y.stock[16]==1 and y.bag==packed and not y.indoors and y.position.distance_to(PANEL)<.12,"Reload playable scene after sale, full bag and paused alternator")
	check(w.siding.held.mesh==w.batches.part(w,6) and w.belt_piece.mesh==w.batches.part(w,7) and w.siding.clamp_mesh.visible and w.belt_piece.visible,"Visible retained motor and suspended alternator come from save, no UI")
	tap(screen(w.power_switch.global_position))
	for i in 405:
		await frames(1)
		if y.cash>72:
			break
	check(y.cash==156 and y.mass_total==15 and y.belt_reserve==6 and y.stock[12]==1 and y.stock[16]==1 and y.bag==packed,"The restored alternator is credited exactly once")
	print("LIVE cash=",y.cash," kg=",y.mass_total," reserve=",y.belt_reserve," motors=",y.stock[12],"/",y.stock[16]," full_bag=",y.kg(),"/",y.capacity())
	await finish()
