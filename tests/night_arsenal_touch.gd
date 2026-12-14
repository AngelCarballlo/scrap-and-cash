extends SceneTree
var game
var failures := 0
func _initialize() -> void:
	exercise.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)
func frames(n: int) -> void:
	for i in n:
		await process_frame
func touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index=0
	event.position=at
	event.pressed=down
	game._combat_input(event)
func exercise() -> void:
	root.size=Vector2i(390,844)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://night-arsenal-touch-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await frames(5)
	game.state.phase="night"
	game.state.watch.told=true
	game.state.watch.begin(game.state)
	game.state.watch.advance(game.state,2.)
	game.state.night_clock=2.
	await frames(3)
	var enemy: Dictionary=game.state.watch.enemies[0]
	enemy.state="inside"
	enemy.at=Vector2(0,8)
	enemy.hp=8
	enemy.max=8
	var p: Vector2=game._combat_screen(enemy.at)
	check(not game.night_top.get_global_rect().has_point(p) and not game.night_bottom.get_global_rect().has_point(p),"Target is in playable area")
	var before: int=enemy.hp
	touch(p,true)
	touch(p,false)
	check(enemy.hp==before,"Stationary tap is not a swipe")
	touch(p-Vector2(27,0),true)
	touch(p+Vector2(27,0),false)
	check(enemy.hp<before,"Screen gesture hits actual enemy")
	var energy: float=game.state.watch.combat_energy
	touch(game.arm_buttons[1].get_global_rect().get_center(),true)
	touch(game.arm_buttons[1].get_global_rect().get_center(),false)
	check(game.state.watch.combat_energy==energy and game.combat_finger==-2,"Arsenal touches never attack")
	game.state.watch.arm_wait[0]=0.
	touch(p-Vector2(30,0),true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = p+Vector2(30,0)
	game._combat_input(drag)
	var hit_once: int = enemy.hp
	game.state.watch.arm_wait[0]=0.
	touch(p-Vector2(30,0),false)
	check(hit_once<before-2 and enemy.hp==hit_once,"Backtracking cannot hit twice in a gesture")
	game.state.watch.arsenal[1]=1
	game._pick_arm(1)
	var before_gun: int=enemy.hp
	touch(p,true)
	touch(p,false)
	check(enemy.hp<before_gun and game.state.watch.heat>0.,"Gun input spends heat and deals damage")
	game.state.watch.arsenal[2]=1
	game._pick_arm(2)
	touch(p,true)
	touch(p,false)
	check(game.state.watch.missiles.size()==1,"Missile uses real screen projection")
	root.size=Vector2i(320,568)
	await frames(4)
	check(root.get_visible_rect().encloses(game.night_bottom.get_global_rect()),"Short screen arsenal fits")
	check(root.get_visible_rect().encloses(game.night_top.get_global_rect()),"Short screen progress fits")
	game.queue_free()
	await frames(2)
	print("Night arsenal touch: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
