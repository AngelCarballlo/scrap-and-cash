extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var pulse:=not OS.get_cmdline_user_args().has("hands")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://maintenance-pulse-%s.json" % str(pulse)
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Taller after closing production; player goes to an actual supply pile for the final material.
	y.intro_step=Yard.Intro.DONE
	y.zone=1
	y.day=4
	y.tool=2
	y.pack=2
	y.boots=1
	y.cash=420
	y.integrity=65
	y.day_mass=32
	y.mass_total=247
	await go(Vector2(.2,5.15))
	await go(Vector2(4.4,6.0))
	await frames(80)
	var tubes:int=y.bag[2]
	check(tubes>0 and y.warehouse[2]==0,"The defense material came from literal player pickup, not warehouse or a fixture item")
	await go(Vector2(.2,5.15))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	await open_action("machine")
	check(game.overlay.find_child("ServiceSellSurplus",true,false)==null or y.mass_pending==0,"Daytime still opens the usual maintenance without initiating a batch")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(25)
	check(y.phase=="night","Actual bed starts the standard workshop raid")
	await go(Vector2(1.0,8.7))
	await go(Vector2(-.9,8.35))
	await go(y.SERVICE)
	check(y.at_service(),"Player physically stands on the service mat during defense")
	var fired:float=-1
	var hand_open:float=-1
	var hands:=0
	var saw_west_offer:=false
	for i in range(610):
		if y.phase!="night":
			break
		var wave:int=y.wave_cursor
		if wave!=1:
			saw_west_offer=saw_west_offer or game._context()=="press_pulse"
			await process_frame
		elif pulse and fired<0 and game._context()=="press_pulse":
			check(game.action_panel.visible and game.deter_copy.visible and game.deter_copy.text=="Prensa\n1 tubo" and game.deter_copy.get_theme_font_size("font_size")>=12 and root.get_visible_rect().encloses(game.deter_copy.get_global_rect()) and game.intro_pointer.visible and not y.can_reach_raid(),"The visible press action declares cost and targets the real approaching intruder before hand range")
			var at:Vector2=y.position
			var hp:int=y.raid_hp
			for i_ in range(41):
				var ray:=at.lerp(y.raid_position(),float(i_)/40)
				for solid:Rect2 in y.solids:
					check(not solid.has_point(ray),"Actual visible pulse path from service does not pass through solid terrain")
			fired=y.night_clock
			await strike()
			check(y.bag[2]==tubes-1 and y.raid_hp==hp-1 and y.position==at and y.cash>0 and y.mass_pending==0,"One actual pulse consumes one carried tube and only interrupts by one hit")
			var reopened:=Yard.new()
			check(reopened.restore(y.snapshot()) and reopened.bag[2]==tubes-1 and reopened.raid_hp==hp-1 and (reopened.defense_spent&16)!=0,"Saving mid-wave preserves cost, hit and spent opportunity")
			await strike()
			check(y.bag[2]==tubes-1 and y.raid_hp==hp-1,"Rapid repeat touch cannot spam the same pulse")
		elif wave==1 and game._context()=="hit" and y.can_strike():
			if hand_open<0:
				hand_open=y.night_clock
			if y.night_clock-hand_open<.18:
				await process_frame
				continue
			var hp:int=y.raid_hp
			await strike()
			if y.raid_hp<hp:
				hands+=1
		else:
			await process_frame
	check(not saw_west_offer and y.day==5,"The same three waves finish; no shot through the machine or extra first/last wave action")
	check((fired>=0)==pulse and y.bag[2]==tubes-(1 if pulse else 0),"Only the deliberately chosen terrain action charges one real tube")
	check(hands==2 and y.last_shift.repelled==(1 if pulse else 0),"Pulse assists the same two manual hits; it does not repel on its own")
	pulse_guards()
	print("PRESS pulse=",pulse," fired=",fired," hand_open=",hand_open," hand_hits=",hands," kept=",y.bag[2]," receipt=",y.last_shift," cash=",y.cash)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)


func pulse_guards() -> void:
	var model:=Yard.new()
	model.zone=1
	model.day=4
	model.day_mass=32
	model.mass_total=32
	model.cash=420
	model.bag[2]=1
	model.position=Yard.REST
	check(model.close_shift(),"Isolated guard check starts original raid")
	model.position=Yard.SERVICE
	model.tick(4.32)
	check(model.can_press_pulse(),"Fixture isolates the midgame open-side action window")
	var before:=model.snapshot()
	for case in ["first days","entrance","off mat","warehouse only"]:
		var isolated:=Yard.new()
		check(isolated.restore(before),"Restore the otherwise valid pulse window")
		match case:
			"first days": isolated.day=3
			"entrance": isolated.zone=0
			"off mat": isolated.position=Yard.SCALE
			"warehouse only":
				isolated.bag[2]=0
				isolated.warehouse[2]=1
		check(not isolated.press_pulse() and isolated.raid_hp==model.raid_hp and isolated.warehouse[2]==(1 if case=="warehouse only" else 0),"No injection or remote tube for "+case)
