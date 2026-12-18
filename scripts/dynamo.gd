extends RefCounted

# Stable part IDs and upgrade costs, shared with the workshop sheet.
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

func recipe(stage: int) -> Dictionary:
	var needs := {}
	if stage>=0 and stage<RECIPES.size():
		for part: int in RECIPES[stage]:
			needs[part]=needs.get(part,0)+1
	return needs

func can_install(y,stage: int) -> bool:
	if not at_counter(y) or stage!=level or stage<0 or stage>=RECIPES.size() or y.zone<=stage:
		return false
	var needs:=recipe(stage)
	for part: int in needs:
		if y.parts_available(part)<needs[part]:
			return false
	return true

func install(y,stage: int) -> bool:
	if not can_install(y,stage):
		return false
	# Match the other workshops: use stored pieces first, then the backpack.
	var needs:=recipe(stage)
	for part: int in needs:
		var stored:=mini(y.warehouse[part],needs[part])
		y.warehouse[part]-=stored
		y.bag[part]-=int(needs[part])-stored
	level+=1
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
