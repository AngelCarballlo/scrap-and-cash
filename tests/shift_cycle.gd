extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = Yard.new()
	game.begin_intro()
	game.tick(1.0)
	check(game.get("day_clock")==0.,"Learning controls does not consume daytime")
	if game.get("day_clock")==null:
		quit(1)
		return
	game.intro_step = Yard.Intro.DONE
	game.tick(.25)
	check(is_equal_approx(game.day_clock,.25),"Playing advances the dedicated shift clock")
	var away := Vector2(-4.2,5.)
	game.position = away
	game.bag[0] = 3
	game.day_clock = game.DAY_LIMIT-.1
	game.tick(.15)
	check(game.phase=="night" and game.passive_watch and game.blackout_left>0. and game.night_clock==0.,"Missing bedtime starts a blackout before the passive night")
	check(game.position==away and game.energy==0 and game.bag[0]==3,"Blackout neither moves the robot nor confiscates cargo")
	var restored := Yard.new()
	check(restored.restore(game.snapshot()) and restored.passive_watch and restored.blackout_left>0.,"Reload keeps a passive night and the remaining blackout")
	restored.tick(2.0)
	check(restored.blackout_left==0. and restored.night_clock==0.,"Raid time starts after the blackout")
	for i in 200:
		if restored.phase=="day":
			break
		restored.tick(.25)
	check(restored.phase=="day" and not restored.passive_watch and restored.position==away and restored.day_clock==0.
		and restored.bag[0]==3 and restored.energy==restored.max_energy(),"Robot wakes in place, restored and ready for the next turn")
	var bed := Yard.new()
	bed.intro_step = Yard.Intro.DONE
	bed.position = Yard.REST
	bed.day_clock = bed.DAY_LIMIT-.02
	bed.tick(.03)
	check(bed.phase=="night" and not bed.passive_watch and bed.blackout_left==0.,"Being beside the cot at nightfall gives manual defense even without the sales quota")
	var legacy := game.snapshot()
	for key in ["day_clock","passive_watch","blackout_left"]:
		legacy.erase(key)
	var old := Yard.new()
	check(old.restore(legacy) and not old.passive_watch and old.blackout_left==0.,"Existing saves restore as before")
	var repair := Yard.new()
	repair.day = 3
	repair.watch.towers[0] = 1
	repair.watch.disabled_posts = 1
	repair.cash = 100
	check(not repair.mend_post(0),"The robot has to visit the shop to repair the damaged post")
	repair.position = Yard.SHOP
	check(repair.mend_post(0) and repair.cash==10 and repair.watch.towers[0]==1
		and not repair.watch.post_disabled(0),"Repair is a one-off payment and retains the installed defense")
	check(not repair.mend_post(0) and repair.cash==10,"An intact defense cannot be billed again")
	print("Shift clock and two night paths: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
