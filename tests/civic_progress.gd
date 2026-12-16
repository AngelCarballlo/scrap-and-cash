extends SceneTree

const Civic := preload("res://scripts/civic_progress.gd")
class Fixture extends RefCounted:
	enum Intro { PICK, SELL, BOOTS, DONE }
	var intro_step := Intro.DONE
	var day := 1
	var zone := 0
	var workers := 0
	var phase := "day"
	var indoors := false
	var driving := false
	var position := Vector2.ZERO
	var bag: Array[int] = []
	var warehouse: Array[int] = []
	var events: Array = []

	func _init():
		bag.resize(23)
		bag.fill(0)
		warehouse.resize(23)
		warehouse.fill(0)

	func near(at: Vector2) -> bool:
		return position.distance_to(at)<1.65

	func _emit(key:String,value:int) -> void:
		events.append([key,value])

func _initialize() -> void:
	var y := Fixture.new()
	var civic := Civic.new()
	civic.start_new()
	y.position = Civic.site("warehouse")
	y.warehouse[11] = 9
	y.bag[1] = 1
	y.bag[2] = 1
	var old_bag := y.bag.duplicate()
	assert(not civic.build(y,"warehouse") and y.bag==old_bag and y.warehouse[11]==9)
	y.bag[11] = 1
	y.intro_step = y.Intro.BOOTS
	assert(not civic.can_build(y,"warehouse"))
	y.intro_step = y.Intro.DONE
	assert(civic.build(y,"warehouse") and civic.has("warehouse"))
	assert(y.bag[11]==0 and y.warehouse[11]==9 and not civic.build(y,"warehouse"))
	y.position = Civic.site("expansion")
	y.bag[2] = 1
	y.warehouse[2] = 1
	assert(not civic.can_build(y,"expansion"))
	y.day = 2
	y.position = Vector2.ZERO
	assert(not civic.can_build(y,"expansion"))
	y.position = Civic.site("expansion")
	assert(civic.build(y,"expansion") and y.bag[2]==0 and y.warehouse[2]==0 and y.warehouse[11]==7)
	y.position = Civic.site("coil")
	assert(not civic.can_build(y,"coil"))
	for part in y.warehouse.size():
		y.warehouse[part] = 20
	for id in ["foundry","robotics","ramp","tower","coil"]:
		y.position = Civic.site(id)
		assert(civic.build(y,id))
	y.position = Civic.site("mortar")
	assert(not civic.build(y,"mortar"))
	y.zone = 1
	assert(civic.build(y,"mortar"))
	y.position = Civic.site("collector_1")
	assert(civic.build(y,"collector_1") and y.workers==1)
	assert(not civic.build(y,"collector_2"))
	y.zone = 2
	assert(civic.build(y,"collector_2") and y.workers==2)
	y.position = Civic.site("flak")
	assert(civic.build(y,"flak") and y.events.size()==11)
	var saved := Civic.new()
	assert(saved.unpack(y,JSON.parse_string(JSON.stringify(civic.pack())),y.workers,y.day,y.zone))
	for id in Civic.IDS:
		assert(saved.has(id))
	assert(not saved.unpack(y,{"enabled":true,"built":512},2,2,2) and saved.has("collector_2"))
	assert(not saved.unpack(y,{"enabled":true,"built":65535},2,2,2))
	assert(not saved.unpack(y,civic.pack(),1,2,2))
	var old := Civic.new()
	assert(old.unpack(y,null,2,6,2) and old.enabled and old.has("warehouse") and not old.has("expansion") and y.workers==2)
	var no_project_fixture := Civic.new()
	assert(no_project_fixture.unpack(y,{"enabled":false,"built":0},0,1,0) and not no_project_fixture.enabled)
	print("Civic progress: transaction, unlock rules, saved state and old workers PASS")
	quit()
