extends RefCounted

const IDS := ["warehouse","expansion","foundry","robotics","ramp","tower","mortar","coil","collector_1","collector_2","flak"]
const TITLES := ["Almacén","Ampliar perímetro","Fundición","Taller de robótica","Rampa","Torre","Mortero","Bobina","Minirobot 1","Minirobot 2","Torre antiaérea"]
const WAREHOUSE := Vector2(-9.73,5.23)
const SHOP := Vector2(-6.24,5.03) # Optional perimeter work is ordered in Guardia.
const FOUNDRY := Vector2(5.35,3.35)
const ROBOTICS := Vector2(11.25,3.35)
const RAMP := Vector2(9.2,18.75)
const WORKSHOP_HALF := Vector2(1.83,1.26)
const DOOR_OFFSET := Vector2(0,2.)
const SITES := [WAREHOUSE,SHOP,FOUNDRY,ROBOTICS,RAMP,FOUNDRY,FOUNDRY,FOUNDRY,ROBOTICS,ROBOTICS,FOUNDRY]
# Stable Yard.PARTS indexes. All starter projects use only starter scrap.
const RECIPES := [
	{1:1,2:1,11:1}, {2:2,11:2}, {2:1,11:2,12:1}, {1:2,11:2,13:1},
	{2:2,11:2}, {2:1,11:1,13:2}, {3:1,11:2,15:1}, {1:2,12:2,13:2},
	{1:2,11:2,15:1}, {2:2,16:1,18:1}, {2:2,12:1,16:1},
]
var enabled := false
var _built := 0

func start_new() -> void:
	enabled = true
	_built = 0

func legacy() -> void:
	enabled = true
	_built = 1

func has(id: String) -> bool:
	var index := IDS.find(id)
	return index>=0 and (_built & (1<<index))!=0

static func site(id: String) -> Vector2:
	var index := IDS.find(id)
	return SITES[index] if index>=0 else Vector2.INF

static func title(id: String) -> String:
	var index := IDS.find(id)
	return TITLES[index] if index>=0 else ""

func recipe(id: String) -> Dictionary:
	var index := IDS.find(id)
	return RECIPES[index].duplicate() if index>=0 else {}

func _unlocked(y,id: String) -> bool:
	if not enabled or y.intro_step!=y.Intro.DONE:
		return false
	match id:
		"warehouse","foundry","robotics","ramp": return true
		"expansion": return y.day>=2
		"tower": return has("foundry") and has("expansion")
		"mortar": return has("foundry") and has("expansion") and y.zone>=1
		"coil": return has("foundry") and has("expansion") and has("ramp")
		"flak": return has("foundry") and has("expansion") and y.zone>=2
		"collector_1": return has("robotics") and has("warehouse") and has("expansion") and y.zone>=1 and y.workers==0
		"collector_2": return has("robotics") and has("warehouse") and has("expansion") and y.zone>=2 and y.workers==1
	return false

func can_build(y,id: String) -> bool:
	if has(id) or not _unlocked(y,id) or y.phase!="day" or y.indoors or y.driving or not y.near(site(id)):
		return false
	var use_store := id!="warehouse" and has("warehouse")
	var cost := recipe(id)
	for part: int in cost:
		if y.bag[part]+(y.warehouse[part] if use_store else 0)<cost[part]:
			return false
	return true

func build(y,id: String) -> bool:
	if not can_build(y,id):
		return false
	var cost := recipe(id)
	for part: int in cost:
		var from_store: int = mini(cost[part],y.warehouse[part]) if id!="warehouse" and has("warehouse") else 0
		y.warehouse[part] -= from_store
		y.bag[part] -= int(cost[part])-from_store
	_built |= 1<<IDS.find(id)
	if id in ["collector_1","collector_2"]:
		y.workers += 1
	y._emit("civic_built",IDS.find(id))
	return true

func pack() -> Dictionary:
	return {"enabled":enabled,"built":_built}

func unpack(_y,row: Variant,restored_worker_count: int,restored_day: int,restored_zone: int) -> bool:
	if row==null:
		legacy()
		return true
	if not row is Dictionary:
		return false
	var active: Variant = row.get("enabled")
	var bits: Variant = row.get("built")
	if not active is bool or (not bits is int and not bits is float):
		return false
	if not is_finite(float(bits)) or bits!=floorf(float(bits)) or bits<0 or bits>=(1<<IDS.size()):
		return false
	var mask := int(bits)
	if not active and mask!=0:
		return false
	if (mask & 2) and restored_day<2:
		return false
	if (mask & (224|1024)) and (mask & 6)!=6: # expanded wall and foundry
		return false
	if (mask & 128) and not (mask & 16):
		return false
	if (mask & 64) and restored_zone<1:
		return false
	if (mask & 1024) and restored_zone<2:
		return false
	if (mask & 768) and (mask & 11)!=11: # robotics, expanded wall and a working depot
		return false
	if (mask & 256) and (restored_worker_count<1 or restored_zone<1):
		return false
	if (mask & 512) and (restored_worker_count<2 or restored_zone<2):
		return false
	enabled = active
	_built = mask
	return true
