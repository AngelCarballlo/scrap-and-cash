extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const Raids := preload("res://scripts/yard_raids.gd")
const World := preload("res://scripts/world.gd")
var failures := 0

func check(ok: bool, issue: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",issue)

func training_night() -> Yard:
	var y := Yard.new()
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.arms_port_day = 2
	y.zone = 2
	y.day = 10
	y.position = Yard.REST
	y.cash = 1500
	y.energy = 0
	y.civic.start_new()
	y.civic._built = 1279
	y._register_civic_solids()
	check(y.close_shift(),"Open a normal night at the expanded wall")
	return y

func mark(w: World, kind: String) -> Node3D:
	return w.night_view.find_child("CivicJam"+kind.capitalize(),true,false) as Node3D

func visible(w: World, kind: String) -> bool:
	var m := mark(w,kind)
	return is_instance_valid(m) and m.is_visible_in_tree()

func render_frame(w: World,y: Yard) -> void:
	w.civic_view.sync(y,1./60.)
	w.night_view.update(y,1./60.)

func _initialize() -> void:
	probe.call_deferred()

func probe() -> void:
	var y := training_night()
	var old: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	old.watch.erase("civic_jam_rules")
	var w := World.new()
	root.add_child(w)
	w.setup(y)
	y.tick(18.30)
	render_frame(w,y)
	check(visible(w,"tower"),"Tower marker remains visible a full second after the Araña pulse")
	for kind in ["coil","mortar","flak"]:
		check(not visible(w,kind),"No marker on unjammed "+kind)
	var m := mark(w,"tower")
	if m:
		var beacon := w.civic_view.arms.tower.get_node("Beacon") as Node3D
		check(m.global_position.is_equal_approx(beacon.global_position+Vector3.UP*.30),"Mark is attached to the actual mount crown")
		var pose := m.global_transform
		y.reduced = true
		render_frame(w,y)
		check(m.is_visible_in_tree() and pose.is_equal_approx(m.global_transform),"Reduced mode does not move or scale the marker")
	var mid: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	var loaded := Yard.new()
	check(loaded.restore(mid),"Restore a mid-pulse save")
	loaded.tick(Raids.STEP)
	render_frame(w,loaded)
	check(visible(w,"tower"),"The same marker is reconstructed after loading mid-pulse")
	loaded.tick(2.)
	render_frame(w,loaded)
	check(not visible(w,"tower"),"Marker vanishes when the actual blackout expires")
	var watch := loaded.watch
	watch._civic_ready["tower"] = watch.time+2.25
	render_frame(w,loaded)
	check(not visible(w,"tower"),"Normal cooldown is not a jam")

	var spider: Dictionary = watch.enemies.filter(func(e): return e.has("boss"))[0]
	spider.ability_wait = 0.
	spider.at = watch.civic_origin("coil")+Vector2.LEFT*.8
	watch._boss_ability(spider)
	render_frame(w,loaded)
	check(visible(w,"coil") and not visible(w,"tower"),"Only the coil marker is shown on a south pulse")
	for kind in ["mortar","flak"]:
		check(not visible(w,kind),"Never marks "+kind)
	loaded.tick(42.)
	render_frame(w,loaded)
	check(not visible(w,"coil"),"No jam marker persists after dawn")

	var pre_update := Yard.new()
	check(pre_update.restore(old),"Restore an old dusk snapshot without the rule")
	pre_update.tick(18.30)
	render_frame(w,pre_update)
	check(not visible(w,"tower") and not visible(w,"coil"),"Old raid replay with no jam has no false indicator")
	print("Spider jam view: ","PASS" if failures==0 else "FAIL")
	w.queue_free()
	await process_frame
	quit(int(failures>0))
