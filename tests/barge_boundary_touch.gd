extends "res://tests/crane_return_touch.gd"

const MOOR := Vector2(-3.1,-40.65)
const LOCKER := Vector2(-3.1,-44.18)

func exercise() -> void:
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://barge-boundary-touch.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Existing crane, standard empty sack and no mooring. Everything thereafter is actual touch.
	y.intro_step=Yard.Intro.DONE
	y.zone=3
	y.day=9
	y.tool=3
	y.pack=1
	y.boots=1
	y.efficiency=1
	y.cash=440
	y.day_mass=30
	y.mass_total=540
	y.salvage=15
	y.crane=true
	y.position=Vector2(-3.0,-37.8)
	await go(MOOR)
	await touch_action()
	var unavailable:=_find_button("Necesitas un ancla en el saco") if game.overlay else null
	check(unavailable!=null and unavailable.disabled and y.barge_state==0,"No shortcut or disabled-press purchase without a real carried anchor")
	if not unavailable:
		await finish()
		return
	await _touch_button(unavailable)
	check(y.barge_state==0 and y.cash==440,"Touching a blocked mooring is free")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await push_ground(Vector2(0,-1),35)
	check(y.position.y>=-41.66 and not game.world.moored_barge.visible,"Closed bank retains its original walk limit")
	await go(Vector2(-3.0,-37.8))
	await go(Vector2(-4.3,-36.8))
	await go(Vector2(-8.7,-36.6))
	await go(Vector2(-8.9,-34.7))
	await frames(90)
	check(y.bag[21]==1,"The original anchor still comes from its own pile")
	await go(Vector2(-8.7,-36.6))
	await go(Vector2(-4.3,-36.8))
	await go(Vector2(-3.0,-37.8))
	await go(MOOR)
	await touch_action()
	var confirm:=_find_button("Amarrar · 1 ancla") if game.overlay else null
	check(confirm!=null and game.world.mooring.visible,"A real physical bollard offers the correct action with an anchor")
	if not confirm:
		await finish()
		return
	var used_at:=confirm.get_global_rect().get_center()
	await _touch_button(confirm)
	touch(used_at,7,true)
	touch(used_at,7,false)
	await frames(2)
	check(y.barge_state==1 and y.bag[21]==0 and game.overlay_name=="" and game.world.moored_barge.visible,"Double touch opens deck once and does not claim the crate")
	# Take a real heavy load outside the deck. Approach diagonally on the wrong side of the border first.
	await go(Vector2(-2.95,-39.90))
	await go(Vector2(1.8,-40.0))
	await frames(85)
	check(y.kg()==21 and y.energy>0,"Real motors fill the bag without creating a capacity fixture")
	await push_ground(Vector2(-.18,-1),34)
	check(y.position.x>Yard.COAST.BARGE_MOOR.x+Yard.COAST.BARGE_HALF_WIDTH and y.position.y>=-41.66,"Mooring does not lift the old boundary outside the narrow corridor")
	await go(Vector2(-.50,-40.85))
	await go(MOOR)
	await go(LOCKER)
	check(y.barge_state==1 and y.kg()==21 and y.bag[8]==0 and y.bag[9]==0 and game.world.barge_spares.visible and game.status_label.text=="Haz hueco · 15 kg","A full bag leaves the real crate and shows why it was not collected")
	var before:Vector2=y.position
	await reload_yard()
	y=game.state
	check(y.barge_state==1 and y.kg()==21 and y.position.distance_to(before)<.05 and game.world.barge_spares.visible,"Actual disk resume restores a safe point on the deck and the unclaimed cache")
	await push_ground(Vector2(1,0),45)
	check(y.position.y<-42.0 and Yard.COAST.barge_lane(y.position.x),"A sideways gesture stays on the deck instead of jumping to sea")
	await go(MOOR)
	await go(Vector2(-3.0,-37.8))
	await go(Vector2(-4.3,-37.4))
	await go(Yard.COAST.CRANE)
	for i in range(1100):
		if y.mass_pending==0:
			break
		await process_frame
	check(y.kg()==0 and y.barge_state==1,"Actual sale frees the sack and does not claim anything remotely")
	await go(Vector2(-3.0,-37.8))
	await go(MOOR)
	await go(LOCKER)
	var cash:int=y.cash
	check(y.barge_state==2 and y.kg()==15 and y.bag[8]==1 and y.bag[9]==1 and not game.world.barge_spares.visible,"Return with room takes the intact package only once")
	await reload_yard()
	y=game.state
	check(y.barge_state==2 and y.kg()==15 and y.cash==cash and not game.world.barge_spares.visible,"Disk resume cannot respawn the one-time resource")
	legacy_guards(y)
	await go(MOOR)
	await go(Vector2(-3.0,-37.8))
	await go(Vector2(-4.3,-37.4))
	await go(Yard.COAST.CRANE)
	for i in range(1100):
		if y.mass_pending==0:
			break
		await process_frame
	check(y.cash==cash+202 and y.kg()==0,"Emptying the once-claimed spares still uses normal grille price and mass")
	await go(Vector2(-3.0,-37.8))
	await go(MOOR)
	await go(LOCKER)
	check(y.barge_state==2 and y.kg()==0,"A second physical visit cannot regenerate or sell a copy")
	print("BARGE guards: at=",y.position," cash=",y.cash," kg=",y.kg()," state=",y.barge_state)
	await finish()

func push_ground(direction:Vector2, frames_:int) -> void:
	var thumb:Vector2=game.stick_track.get_global_rect().get_center()
	touch(thumb,4,true)
	for i in range(frames_):
		var b:Basis=game.world.cam.global_transform.basis
		var right:=Vector2(b.x.x,b.x.z).normalized()
		var down:=Vector2(b.z.x,b.z.z).normalized()
		var drag:=InputEventScreenDrag.new()
		drag.index=4
		drag.position=thumb+Vector2(direction.dot(right),direction.dot(down))*48
		root.push_input(drag,true)
		await process_frame
	touch(thumb,4,false)
	await frames(1)

func reload_yard() -> void:
	await frames(83)
	var slot:String=game.save_path
	game.queue_free()
	await frames(3)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path=slot
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func legacy_guards(y) -> void:
	var snapshot:Dictionary=y.snapshot()
	var candidate:=Yard.new()
	snapshot.x=0.
	check(not candidate.restore(snapshot),"Persisted ropes don't permit saves off the deck corridor")
	snapshot.x=MOOR.x
	snapshot.crane=false
	check(not candidate.restore(snapshot),"No installed deck on invalid no-crane saves")
	snapshot.crane=true
	snapshot.z=-41.4
	snapshot.erase("barge_state")
	check(candidate.restore(snapshot) and candidate.barge_state==0,"An older version 2 dock save restores with the original unmoored shore")
