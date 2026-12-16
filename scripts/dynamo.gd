extends RefCounted

# The booth is built into the extended workshop row. Four sockets per
# upgrade, with a precise inventory source for every individual unit.
const FRONT := Vector2(8.30,3.35)
const RECIPES := [[23,12,12,13],[23,24,24,19],[23,24,22,20]]
const STEP_KG := [0,8,6,4]
const LIMIT := [0,10,18,26]
var level := 0
var returned := 0
var gain := 0 # Transient receipt for the last accepted batch only.

func at_counter(y) -> bool:
	return y.civic.has("expansion") and y.phase=="day" and not y.indoors and not y.driving and y.near(FRONT)

func install(y,stage: int,lanes: Array) -> bool:
	if not at_counter(y) or stage!=level or stage>=RECIPES.size() or y.zone<=stage:
		return false
	var recipe: Array = RECIPES[stage]
	if lanes.size()!=recipe.size():
		return false
	var cost := [{},{}]
	for i in recipe.size():
		var part: int = recipe[i]
		if not lanes[i] is int or lanes[i] not in [0,1]:
			return false
		var units: Dictionary = cost[lanes[i]]
		units[part] = units.get(part,0)+1
		if units[part]>(y.bag[part] if lanes[i]==0 else y.warehouse[part]):
			return false
	for part: int in cost[0]:
		y.bag[part] -= cost[0][part]
	for part: int in cost[1]:
		y.warehouse[part] -= cost[1][part]
	level += 1
	y._emit("upgrade")
	return true

func recover(y,mass: int) -> void:
	gain = 0
	# A final partial effort may pull 12 kg for one point of energy.
	# Always allow that sale, but an empty battery cannot start the dynamo.
	if level==0 or y.energy==0 or mass<=0:
		return
	@warning_ignore("integer_division")
	gain = mini(mass/STEP_KG[level],mini(LIMIT[level]-returned,y.max_energy()-y.energy))
	y.energy += gain
	returned += gain

func pack() -> Dictionary:
	return {"level":level,"returned":returned}

func unpack(y,row: Variant,zone: int,expanded: bool) -> bool:
	if row==null:
		return true
	if not row is Dictionary or not y._int(row.get("level"),0,zone if expanded else 0):
		return false
	level=int(row.level)
	if not y._int(row.get("returned"),0,LIMIT[level]):
		return false
	returned=int(row.returned)
	return true
