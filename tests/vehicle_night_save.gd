extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Save := preload("res://scripts/local_save.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	for mode in ["foot","V01","V02","V03","V04"]:
		exercise(mode)
	print("Overnight vehicle saves: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))

func exercise(mode: String) -> void:
	var y := Yard.new()
	y.civic.legacy()
	y.zone = 3
	y.ridge_open = true
	y.day = 5
	y.cash = 1600
	y.bag[1] = 2
	y.warehouse[3] = 1
	y.position = Vector2(29,-61)
	match mode:
		"V01":
			y.car_repaired = true
			y.car_position = y.position
			check(y.board_car(),"Mount bike")
		"V02":
			y.shovel.repaired = true
			y.shovel.at = y.position
			y.shovel.charge = 31.5
			y.shovel.used_cells = 2
			y.shovel.cargo[1] = 3
			check(y.use_loader(),"Mount loaded shovel")
		"V03":
			y.boat.repaired = true
			y.boat.at = Yard.Arch.PORTS[4][2]
			y.position = Yard.Arch.PORTS[4][1]
			y.boat.extracted = 1
			y.boat.cargo = 1
			check(y.boat.use(y),"Board boat")
		"V04":
			y.digger.repaired = true
			y.digger.at = y.position
			y.digger.extracted = 1
			y.digger.cargo = 1
			check(y.digger.use(y) and y.digger.begin(y,1),"Start second extraction")
			y.walk(Vector2.ZERO,.25)
	var path := "user://overnight-%s-%d.json" % [mode,Time.get_ticks_usec()]
	var at := y.position
	y.day_clock = Yard.DAY_LIMIT-.03
	check(Save.write(path,y),mode+": valid daytime backup")
	y.tick(.05)
	check(y.passive_watch and y.blackout_left>0.,mode+": blackout")
	y = round_trip(y,path,mode+" blackout")
	for i in 300:
		y.tick(.05)
	check(y.passive_watch and y.night_clock>10. and y.cash==1600,mode+": pending losses")
	y = round_trip(y,path,mode+" mid-raid")
	if mode!="foot":
		var manual := y.snapshot()
		manual.passive_watch = false
		check(not Yard.new().restore(manual),mode+": reject a mounted manual night")
		var moved := y.snapshot()
		moved.x += 1.
		check(not Yard.new().restore(moved),mode+": reject detached rider")
	if mode=="V04":
		var doubled := y.snapshot()
		doubled.driving = true
		doubled.car_repaired = true
		doubled.car_x = at.x
		doubled.car_z = at.y
		check(not Yard.new().restore(doubled),"Reject two simultaneous vehicles")
	y.walk(Vector2.RIGHT,.05)
	check(y.position==at and not y.exit_car(),mode+": cannot move or dismount while asleep")
	for i in 840:
		y.tick(.05)
		if y.phase=="day":
			break
	check(y.day==6 and not y.passive_watch and y.position==at and y.energy==y.max_energy(),mode+": wake in place")
	check(not y.last_shift.is_empty() and y.last_shift.stolen>0 and y.cash==1600-y.last_shift.stolen,mode+": one settlement")
	y = round_trip(y,path,mode+" dawn")
	check(y.bag[1]==2 and y.warehouse[3]==1,mode+": retain bag and storage")
	if mode=="V02":
		check(y.shovel.charge==100. and y.shovel.used_cells==0 and y.shovel.cargo[1]==3,"Recharge shovel without unloading")
	if mode=="V04":
		for i in 45:
			y.walk(Vector2.ZERO,.05)
		check(y.digger.cargo==2 and y.digger.extracted==3 and not y.digger.begin(y,1),"Finish extraction exactly once")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func round_trip(y: Yard, path: String, label: String) -> Yard:
	var disk := Yard.new()
	var web := Yard.new()
	check(Save.write(path,y) and Save.read(path,disk) and disk.phase==y.phase and is_equal_approx(disk.night_clock,y.night_clock),label+": read current save, not backup")
	var result := Save._read_browser_payload(Save._encode_browser_snapshot(y),web)
	check(result==Save.BrowserRead.OK,label+": compatible browser envelope")
	if result!=Save.BrowserRead.OK:
		return y
	for copy in [disk,web]:
		check(copy.day==y.day and copy.phase==y.phase and copy.passive_watch==y.passive_watch and is_equal_approx(copy.blackout_left,y.blackout_left) and is_equal_approx(copy.night_clock,y.night_clock),label+": same watch")
		check(copy.cash==y.cash and copy.last_shift==y.last_shift and copy.bag==y.bag and copy.warehouse==y.warehouse,label+": funds and inventory")
		check(copy.position==y.position and copy.driving==y.driving and copy.car_position==y.car_position and copy.car_repaired==y.car_repaired,label+": position and bike")
		for key in ["shovel","boat","digger"]:
			check(JSON.stringify(copy[key].pack())==JSON.stringify(y[key].pack()),label+": "+key+" position, cargo and pending work")
	return web
