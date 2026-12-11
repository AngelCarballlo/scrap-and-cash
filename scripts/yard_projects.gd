extends RefCounted

const IDS := ["sorter", "reinforce", "dispatch"]
const SORTER_SALE_BONUS := 10
const SORTER_THROUGHPUT := 0.6
const REINFORCE_DAMAGE_BLOCK := 12
const REINFORCE_REPAIR_BONUS := 5
const DISPATCH_ORDER_BONUS := 25

# Material IDs are stable and match the yard catalog. Order: label, effect, cash, parts.
const PROJECTS := {
	"sorter": ["Separador magnético", "La prensa va 0,6 kg/s más rápido y sus ventas dan un 10 % más.", 2450, {8:4,9:2,2:2}],
	"reinforce": ["Blindaje de la prensa", "Cada ataque daña 12 puntos menos. Cada reparación recupera 5 puntos más.", 2250, {10:3,4:2,5:2}],
	"dispatch": ["Muelle de expedición", "Los pedidos de la Prensa pagan un 25 % más.", 2650, {7:3,9:2,10:1}],
}

static func title(id: String) -> String:
	return str(PROJECTS[id][0]) if PROJECTS.has(id) else ""

static func description(id: String) -> String:
	return str(PROJECTS[id][1]) if PROJECTS.has(id) else ""

static func price(id: String) -> int:
	return int(PROJECTS[id][2]) if PROJECTS.has(id) else -1

static func needs(id: String) -> Dictionary:
	return PROJECTS[id][3].duplicate() if PROJECTS.has(id) else {}

static func can_install(id: String, state: RefCounted) -> bool:
	if not PROJECTS.has(id) or state.zone != 3 or state.projects.get(id, false) or state.cash < price(id):
		return false
	var required: Dictionary = PROJECTS[id][3]
	for part: int in required:
		if state.bag[part] + state.warehouse[part] < required[part]:
			return false
	return true

static func install(id: String, state: RefCounted) -> bool:
	if not can_install(id, state):
		return false
	state.cash -= price(id)
	var required: Dictionary = PROJECTS[id][3]
	for part: int in required:
		var from_storage := mini(int(state.warehouse[part]), int(required[part]))
		state.warehouse[part] -= from_storage
		state.bag[part] -= int(required[part]) - from_storage
	state.projects[id] = true
	return true
