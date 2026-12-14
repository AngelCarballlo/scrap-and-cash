extends RefCounted

const IDS := ["sorter", "reinforce", "dispatch"]
const SORTER_SALE_BONUS := 10
const SORTER_THROUGHPUT := 0.6
const REINFORCE_DAMAGE_BLOCK := 12
const REINFORCE_REPAIR_BONUS := 5

# Material IDs are stable and match the yard catalog. Order: label, effect, cash, parts.
const PROJECTS := {
	"sorter": ["Separador magnético", "La prensa va 0,6 kg/s más rápido y sus ventas dan un 10 % más.", 2450, {8:4,9:2,2:2}],
	"reinforce": ["Blindaje de la prensa", "Reduce el robo de caja en cada ataque. Cada reparación recupera 5 puntos más.", 2250, {10:3,4:2,5:2}],
	"dispatch": ["Muelle de expedición", "Vende chatarra directamente desde Dársena.", 2650, {7:3,9:2,10:1}],
}

static func title(id: String) -> String:
	return str(PROJECTS[id][0]) if PROJECTS.has(id) else ""

static func description(id: String) -> String:
	return str(PROJECTS[id][1]) if PROJECTS.has(id) else ""

static func price(id: String) -> int:
	if not PROJECTS.has(id):
		return -1
	# Parts are included in the cash quote now that the warehouse is gone.
	return int(PROJECTS[id][2])+{"sorter":466,"reinforce":547,"dispatch":585}[id]

static func needs(_id: String) -> Dictionary:
	return {}

static func can_install(id: String, state: RefCounted) -> bool:
	if not PROJECTS.has(id) or state.zone != 3 or state.projects.get(id, false) or state.cash < price(id):
		return false
	var required: Dictionary = needs(id)
	for part: int in required:
		if state.bag[part] + state.warehouse[part] < required[part]:
			return false
	return true

static func install(id: String, state: RefCounted) -> bool:
	if not can_install(id, state):
		return false
	state.cash -= price(id)
	var required: Dictionary = needs(id)
	for part: int in required:
		var from_storage := mini(int(state.warehouse[part]), int(required[part]))
		state.warehouse[part] -= from_storage
		state.bag[part] -= int(required[part]) - from_storage
	state.projects[id] = true
	return true
