extends SceneTree
const Yard=preload("res://scripts/yard.gd")
var failures:=0
func expect(ok:bool,why:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",why)
func _initialize()->void:
	var y:=Yard.new()
	if not ("last_shift" in y):
		expect(false,"The safe doesn't retain a report from the previous day")
		quit(1)
		return
	expect(y.last_shift.is_empty(),"A fresh run has no fake finished shift")
	y.day_mass=y.close_quota()
	y.cash=120
	y.position=Yard.REST
	expect(y.close_shift() and y.last_shift.is_empty(),"The report doesn't close before the raid is resolved")
	for i in range(90): y.tick(.25)
	expect(y.day==2 and y.last_shift.shift==1 and y.last_shift.kg>0 and y.last_shift.stolen>0 and y.last_shift.repelled==0,"Ignoring the raid writes real processed mass and actual losses")
	var raw: Dictionary=JSON.parse_string(JSON.stringify(y.snapshot()))
	var loaded:=Yard.new()
	expect(loaded.restore(raw) and loaded.last_shift==y.last_shift,"The previous shift survives JSON round-trip")
	raw["last_shift"]["shift"]=2
	expect(not loaded.restore(raw) and loaded.last_shift.shift==1,"Invalid future reports do not mutate a valid save")
	raw.erase("last_shift")
	raw.erase("repelled_waves")
	expect(loaded.restore(raw) and loaded.last_shift.is_empty(),"Older saves do not invent yesterday's figures")
	print("Shift receipt numbers and persistence: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
