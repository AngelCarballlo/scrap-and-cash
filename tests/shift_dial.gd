extends SceneTree

var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func exercise() -> void:
	var fixture = load("res://scripts/shift_dial.gd")
	if fixture==null:
		check(false,"Shift dial exists")
		quit(1)
		return
	var dial = fixture.new()
	root.add_child(dial)
	check(dial.size==Vector2(44,44) and dial.mouse_filter==Control.MOUSE_FILTER_IGNORE,"A small HUD clock never intercepts touches")
	dial.set_cycle(false,0.,false,0.)
	check(dial._tick==0 and dial._jolt_left==0.,"Sun starts steady")
	dial.set_cycle(false,.02,false,.016)
	check(dial._tick==0,"Clock face does not slide between discrete ticks")
	dial.set_cycle(false,.6,false,.016)
	check(dial._tick==14 and dial._jolt_left==0.,"Ordinary ticks never shake")
	dial.set_cycle(false,20./24.,false,.016)
	check(dial._tick==20 and dial._jolt_left==0.,"Shake is reserved for the final four ticks")
	for expected in [21,22,23,24]:
		dial.set_cycle(false,float(expected)/24.,false,.016)
		check(dial._tick==expected and dial._jolt_left>0.,"Each final tick gives one short shake")
		dial.set_cycle(false,float(expected)/24.,false,.2)
		check(dial._jolt_left==0.,"The shake expires without restarting within the same tick")
	dial.set_cycle(true,0.,false,.016)
	check(dial._tick==24 and dial._jolt_left==0.,"Night starts on the moon without shaking")
	dial.set_cycle(true,.86,false,.016)
	check(dial._tick==24 and dial._jolt_left==0.,"No second countdown during night")
	dial.set_cycle(false,20./24.,true,.016)
	dial.set_cycle(false,22./24.,true,.016)
	check(dial._tick==22 and dial._jolt_left==0.,"Reduced motion keeps the same time but removes the shake")
	dial.set_cycle(false,23./24.,false,.016)
	check(dial._jolt_left>0.,"Normal movement can still show the last tick")
	dial.set_cycle(true,0.,false,.016)
	check(dial._jolt_left==0.,"Arriving at night cancels any in-flight shake")
	dial.queue_free()
	await process_frame
	print("Shift dial: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
