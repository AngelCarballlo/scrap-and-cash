extends SceneTree
const Yard = preload("res://scripts/yard.gd")
const Save = preload("res://scripts/local_save.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func reload_yard(y: Yard) -> Yard:
	var fresh := Yard.new()
	check(fresh.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Round trip")
	return fresh

func _initialize() -> void:
	var y := Yard.new()
	y.mass_total = 500
	y.day = 2
	y.position = Yard.ARMS_PORT
	y.cash = Yard.ARMS_PORT_PRICE
	check(y.repair_arms_port(),"Repair port before construction")
	y.day = 4
	y.tool = 3
	for i in 3:
		var entrance: Vector2 = Yard.Road.GATES[i]
		var axis: Vector2 = Yard.Road.OUT[i]
		y.position = entrance-axis*.45
		y.cash = y.price("zone")+10
		check(y.begin_work() and y.cash==10,"Single debit")
		for stage in 3:
			y = reload_yard(y)
			y.walk(axis,.2)
			check(y.zone==i and (y.position-entrance).dot(axis)<=0. and not y.begin_work(),"Locked during construction")
			y.advance_work(3. if stage==2 else 1.)
		check(y.zone==i+1 and y.cash==10 and not y.advance_work(3.),"Skip exactly once")
		y.walk(axis,.2)
		check((y.position-entrance).dot(axis)>0.,"Open after completion")
	y.cash = 10000
	y.day = 3
	y.position = Yard.ARMS_PORT
	for phase in ["approaching","mooring","trading"]:
		y = reload_yard(y)
		check(y.merchant_state()==phase,"Restore "+phase)
		if phase!="trading":
			check(not y.buy_weapon(1),"Cannot trade underway")
			y.tick(2. if phase=="approaching" else 1.)
	var before := y.cash
	check(y.buy_weapon(1,0) and y.visor=="happy","Valid trade")
	check(not y.buy_weapon(1,0) and y.cash==before-1500 and y.visor=="angry","Stale purchase")
	y = reload_yard(y)
	check(y.visor=="neutral" and y.featured_arm()==0,"Transient expression")
	y.position = Yard.SCALE
	check(not y.buy_weapon(1),"Out of reach")
	y.position = Yard.ARMS_PORT
	y.phase = "night"
	check(y.merchant_state()=="leaving" and not y.buy_weapon(1),"Departure")
	y.phase = "day"
	y.day += 2
	y.visit_time = 0.
	y.tick(3.)
	check(y.featured_arm()==1,"Offer rotates")
	y.position = Yard.CAR_HOME+Vector2.RIGHT*1.65
	y.bag[1] = 1
	y.bag[2] = 2
	check(y.repair_car() and y.board_car(),"Mount")
	var legacy := y.snapshot()
	legacy.erase("vehicle_id")
	var migrated := Yard.new()
	check(migrated.restore(legacy) and not migrated.driving and migrated.near_car() and migrated.cash==y.cash and migrated.car_repaired,"Legacy driver dismount")
	check(migrated.board_car(),"Remount")
	migrated.position = Vector2(1.,9.5)
	migrated.car_position = migrated.position
	migrated.car_heading = PI
	var before_turn := migrated.position
	migrated.walk(Vector2.DOWN,1./60.)
	check(is_equal_approx(migrated.bike_speed,Yard.CAR_SPEED) and migrated.position.y>before_turn.y and is_zero_approx(migrated.car_heading),"Opposite input turns and moves immediately, including after loading")
	var path := "user://transitions-%d.json" % OS.get_process_id()
	check(Save.write(path,migrated) and Save.write(path,migrated),"Atomic writes")
	var broken := FileAccess.open(path,FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	check(Save.read(path,y) and y.driving and y.cash==migrated.cash,"Recover backup")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	quit(int(failures>0))
