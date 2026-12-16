extends "res://tools/test_input.gd"

const DT := 1./60.
var y: Yard

func reach_hammer() -> Dictionary:
	y.intro_step=Yard.Intro.DONE
	y.central_awake=true
	y.arms_port_day=2
	y.zone=1
	y.day=5
	y.position=Yard.REST
	y.cash=3100
	y.energy=0
	y.watch.upgrade_fence()
	y.watch.upgrade_fence()
	y.watch.towers.assign([1,0,0,0,0])
	y.watch.arsenal[0]=3
	check(y.close_shift(),"Open actual N5")
	var w:=y.watch
	var next_hit:=0.0
	var dt_view:=0.0
	while w.time<16.86 and y.phase=="night":
		y.tick(DT)
		dt_view+=DT
		if dt_view>=.05 and w.time>=15.85:
			game.world.update_yard(y,dt_view,-1,Vector2.ZERO)
			dt_view=0.
		if w.time<15.95 and w.time>next_hit:
			next_hit=w.time+.40
			for foe:Dictionary in w.enemies:
				if foe.state not in ["done","waiting"]:
					w.fire(0,foe.at-Vector2(1.7,0),foe.at+Vector2(1.7,0),true)
					break
	return w.enemies.filter(func(e):return e.has("boss"))[0]

func pixel(p: Vector3) -> Vector2:
	var w=game.world
	return w.cam.unproject_position(p)*w.size/Vector2(w.viewport.size)+w.global_position

func exercise():
	for bounds in [Vector2i(320,568),Vector2i(390,844),Vector2i(1280,720)]:
		root.size=bounds
		game=(load("res://main.tscn") as PackedScene).instantiate()
		game.play_cutscenes=false
		game.save_path="user://hammer-%d.json"%Time.get_ticks_usec()
		root.add_child(game)
		game.set_process(false)
		await frames(2)
		y=game.state
		var e:=reach_hammer()
		game.world.update_yard(y,DT,-1,Vector2.ZERO)
		game._hud()
		var model_i:=y.watch.enemies.find_custom(func(d):return d.has("boss"))
		var rig = game.world.night_view.agents[model_i][1]
		var at:=pixel(rig.body.global_position+Vector3.UP*.42)
		var face:=pixel(rig.head.global_position)
		var a:=at-Vector2(32.,0.)
		var b:=at+Vector2(32.,0.)
		check(not game._combat_ui(at) and not game._combat_ui(face),"HUD covers a visible hammer part at "+str(bounds))
		var hp:int=e.hp
		touch(a,7,true)
		touch(b,7,false)
		check(e.hp<hp,"Visible hammer accepts normal swipe at "+str(bounds))
		print("HAMMER ",bounds," body=",at," face=",face," panel=",game.night_top.get_global_rect()," hp ",hp,"→",e.hp)
		game.queue_free()
		await frames(2)
	quit(int(failed))
