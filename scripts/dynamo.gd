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
var reason := ""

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

func yield_for(mass: int,stage: int) -> int:
	# Each handoff is a separate lot, including the second inlet.
	@warning_ignore("integer_division")
	return mass/STEP_KG[stage] if stage>0 else 0

func _empty_reason(y,mass: int) -> String:
	if level==0:
		return "Dínamo sin rotor"
	if y.energy==0:
		return "Batería vacía"
	if y.energy==y.max_energy():
		return "Batería llena"
	if returned>=LIMIT[level]:
		return "Límite diario alcanzado"
	return "%d kg · mínimo %d kg"%[mass,STEP_KG[level]]

func recover(y,mass: int,at_press := true) -> void:
	gain = 0
	reason = ""
	# Automatic loads and the later start of a queued lot are silent.
	if mass<=0:
		return
	if not at_press:
		if level>0:
			reason = "Solo en La Mandíbula"
		return
	# A final partial effort may pull 12 kg for one point of energy.
	# Always allow that sale, but an empty battery cannot start the dynamo.
	if level>0 and y.energy>0:
		gain = mini(yield_for(mass,level),mini(LIMIT[level]-returned,y.max_energy()-y.energy))
	if gain==0:
		reason = _empty_reason(y,mass)
	y.energy += gain
	returned += gain

func reset_day() -> void:
	returned = 0
	gain = 0
	reason = ""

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
