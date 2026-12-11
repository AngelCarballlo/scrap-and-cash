extends RefCounted

const WIDTH := 4
const SIZE := WIDTH * WIDTH
const MAX_PULSES := 3
const VERSION := 2
const PARTS := ["", "Batería", "Ventilador", "Radio", "Fusible", "Relé", "Motor", "Bobina", "Carcasa"]
const HINTS := [
	"", "Activa los componentes contiguos, nunca diagonales.", "Rota su fila a la derecha: la última casilla vuelve al inicio.",
	"Vale el doble si forma parte de una cadena.", "Desaparece cuando colocas la siguiente pieza.",
	"Activa las piezas de arriba y abajo.", "Rota la columna hacia arriba: la primera casilla pasa al final.",
	"Activa la pieza a dos casillas a su derecha.", "No activa otras piezas. Colócala para completar un encargo."
]
const VALUE := [0, 40, 35, 40, 25, 30, 45, 50, 20]
const FIRST_FEED := [1,3,2]
const ORDERS := [
	{},
	{"name": "Radio exprés", "condition": "Radio + otra pieza", "turns": 3, "points": 95, "refund": 1},
	{"name": "Lote selecto", "condition": "3 tipos distintos", "turns": 5, "points": 160, "refund": 1},
	{"name": "Pedido industrial", "condition": "5 piezas en cadena", "turns": 7, "points": 280, "refund": 2},
]
var cells: Array[int] = []
var next_part := 0
var pulses := 2
var turn := 0
var score := 0
var best := 0
var salvage := 0
var bonuses := 0
var biggest_chain := 0
var order_id := 0
var order_deadline := 0
var order_lot := 0
var order_points := 0
var orders_done := 0
var charge_progress := 0
var daily_key := 0
var daily_best := 0
var mode := "standard"
var starter := true
var last_moves: Dictionary = {}
var rng := RandomNumberGenerator.new()

func start(seed_value: int) -> void:
	mode = "standard"
	_reset(seed_value)

func begin_daily(local_date: int) -> void:
	if daily_key != local_date:
		daily_key = local_date
		daily_best = 0
	mode = "daily"
	_reset((local_date * 7919) ^ 11957)

func _reset(seed_value: int) -> void:
	rng.seed = seed_value
	cells.resize(SIZE)
	cells.fill(0)
	pulses = 2
	turn = 0
	score = 0
	salvage = 0
	bonuses = 0
	biggest_chain = 0
	order_id = 0
	order_deadline = 0
	order_lot = 0
	order_points = 0
	orders_done = 0
	charge_progress = 0
	starter = true
	last_moves.clear()
	next_part = FIRST_FEED[0]

@warning_ignore("integer_division")
func lot() -> int:
	return mini(4, 1 + turn / 8)

func recharge_in() -> int:
	return 4 + lot() - charge_progress

func record() -> int:
	return daily_best if mode == "daily" else best

func offer_available() -> bool:
	return order_id == 0 and order_lot < lot() and not ended()

func order_remaining() -> int:
	return maxi(0, order_deadline - turn) if order_id > 0 else 0

func accept_order(id: int) -> bool:
	if id < 1 or id >= ORDERS.size() or pulses < 2 or not offer_available():
		return false
	order_id = id
	order_deadline = turn + int(ORDERS[id]["turns"])
	order_lot = lot()
	pulses -= 1
	return true

func place(index: int) -> bool:
	if not valid(index) or cells[index] != 0:
		return false
	for i in range(SIZE):
		if cells[i] == 4:
			cells[i] = 0
	cells[index] = next_part
	turn += 1
	next_part = FIRST_FEED[turn] if starter and turn < FIRST_FEED.size() else rng.randi_range(1,8)
	charge_progress += 1
	if recharge_in() <= 0:
		pulses = mini(MAX_PULSES, pulses + 1)
		charge_progress = 0
	if order_id and turn > order_deadline:
		_clear_order()
	return true

func chain(index: int) -> Array[int]:
	var found: Array[int] = []
	if not valid(index) or cells[index] == 0:
		return found
	found.append(index)
	var cursor := 0
	while cursor < found.size():
		var i: int = found[cursor]
		var col := i % WIDTH
		var neighbors: Array[int] = []
		match cells[i]:
			1:
				neighbors = [i - WIDTH]
				if col > 0:
					neighbors.append(i - 1)
				if col < WIDTH - 1:
					neighbors.append(i + 1)
				neighbors.append(i + WIDTH)
			5:
				neighbors = [i - WIDTH, i + WIDTH]
			7:
				if col < WIDTH - 2:
					neighbors.append(i + 2)
		for j in neighbors:
			if valid(j) and cells[j] != 0 and not found.has(j):
				found.append(j)
		cursor += 1
	return found

func preview(index: int) -> int:
	return int(quote(index).get("total",0))

func quote(index: int) -> Dictionary:
	var found := chain(index)
	if found.is_empty():
		return {"parts": found, "count": 0, "total": 0, "order_bonus": 0, "refund": 0}
	var collected := _salvage(found)
	var extra := _bonus(found)
	var fulfills := _fulfills(found)
	var payout := int(ORDERS[order_id]["points"]) if fulfills else 0
	var refund := (1 if found.size() >= 5 else 0) + (int(ORDERS[order_id]["refund"]) if fulfills else 0)
	return {
		"parts": found, "count": found.size(), "salvage": collected, "combo": extra,
		"total": collected + extra + payout, "order_bonus": payout, "refund": refund,
	}

func break_chain(index: int) -> Array[int]:
	if pulses <= 0:
		return []
	var expected := quote(index)
	var found: Array[int] = expected["parts"]
	if found.is_empty():
		return []
	var shifts: Array[Vector2i] = []
	var origins: Array[int] = []
	for i in range(SIZE):
		origins.append(i if cells[i] else -1)
	for i in found:
		if cells[i] in [2,6]:
			shifts.append(Vector2i(i,cells[i]))
		cells[i] = 0
		origins[i] = -1
	for shift in shifts:
		_rotate(cells,shift.x,shift.y == 2)
		_rotate(origins,shift.x,shift.y == 2)
	last_moves.clear()
	for i in range(SIZE):
		if origins[i] >= 0 and origins[i] != i:
			last_moves[origins[i]] = i
	salvage += int(expected["salvage"])
	bonuses += int(expected["combo"])
	score += int(expected["total"])
	if int(expected["order_bonus"]) > 0:
		order_points += int(expected["order_bonus"])
		orders_done += 1
		_clear_order()
	if mode == "daily":
		daily_best = maxi(score,daily_best)
	else:
		best = maxi(score,best)
	biggest_chain = maxi(biggest_chain,found.size())
	pulses = mini(MAX_PULSES,pulses - 1 + int(expected["refund"]))
	return found

func valid(i: int) -> bool:
	return i >= 0 and i < cells.size()

func ended() -> bool:
	return cells.size() == SIZE and not cells.has(0) and pulses == 0

func snapshot() -> Dictionary:
	return {
		"version": VERSION, "cells": cells.duplicate(), "next_part": next_part,
		"pulses": pulses, "turn": turn, "score": score, "best": best,
		"salvage": salvage, "bonuses": bonuses, "biggest_chain": biggest_chain,
		"seed": str(rng.seed), "rng": str(rng.state),
		"order_id": order_id, "order_deadline": order_deadline, "order_lot": order_lot,
		"order_points": order_points, "orders_done": orders_done, "charge_progress": charge_progress,
		"daily_key": daily_key, "daily_best": daily_best, "mode": mode, "starter": starter,
	}

func restore(data: Dictionary) -> bool:
	var version: Variant = data.get("version")
	if (version != 1 and version != VERSION) or not data.get("cells") is Array:
		return false
	var raw: Array = data["cells"]
	if raw.size() != SIZE:
		return false
	for value in raw:
		if not _integer_in(value,0,8):
			return false
	for key in ["pulses","next_part","turn","score","best","salvage","bonuses","biggest_chain"]:
		if not _integer_in(data.get(key),0,1000000000):
			return false
	if data["pulses"] > MAX_PULSES or data["next_part"] < 1 or data["next_part"] > 8:
		return false
	var seed_text: Variant = data.get("seed")
	var state_text: Variant = data.get("rng")
	if not seed_text is String or not state_text is String or not seed_text.is_valid_int() or not state_text.is_valid_int():
		return false
	var added := {}
	if version == 1:
		added = {"order_id":0,"order_deadline":0,"order_lot":0,"order_points":0,"orders_done":0,"charge_progress":int(data["turn"])%5,"daily_key":0,"daily_best":0,"mode":"standard","starter":false}
	else:
		for key in ["order_id","order_deadline","order_lot","order_points","orders_done","charge_progress","daily_key","daily_best"]:
			if not _integer_in(data.get(key),0,1000000000):
				return false
			added[key] = int(data[key])
		if data.get("mode") not in ["standard","daily"] or not data.get("starter") is bool:
			return false
		added["mode"] = data["mode"]
		added["starter"] = data["starter"]
	if int(data["biggest_chain"]) > SIZE or added["order_id"] > 3 or added["order_lot"] > 4:
		return false
	@warning_ignore("integer_division")
	var saved_lot := mini(4, 1 + int(data["turn"])/8)
	if added["charge_progress"] >= 4 + saved_lot or added["order_lot"] > saved_lot or added["orders_done"] > 4:
		return false
	if added["order_id"] > 0 and (added["order_lot"] == 0 or added["order_deadline"] < data["turn"] or added["order_deadline"] > data["turn"]+7):
		return false
	if (added["mode"] == "daily" and (added["daily_key"] < 10000101 or added["daily_best"] < data["score"])) or (added["mode"] == "standard" and data["best"] < data["score"]):
		return false
	if int(data["score"]) != int(data["salvage"]) + int(data["bonuses"]) + int(added["order_points"]):
		return false
	cells.assign(raw)
	next_part = int(data["next_part"])
	pulses = int(data["pulses"])
	turn = int(data["turn"])
	score = int(data["score"])
	best = int(data["best"])
	salvage = int(data["salvage"])
	bonuses = int(data["bonuses"])
	biggest_chain = int(data["biggest_chain"])
	order_id = added["order_id"]
	order_deadline = added["order_deadline"]
	order_lot = added["order_lot"]
	order_points = added["order_points"]
	orders_done = added["orders_done"]
	charge_progress = added["charge_progress"]
	daily_key = added["daily_key"]
	daily_best = added["daily_best"]
	mode = added["mode"]
	starter = added["starter"]
	last_moves.clear()
	rng.seed = int(seed_text)
	rng.state = int(state_text)
	return true

func _clear_order() -> void:
	order_id = 0
	order_deadline = 0

func _fulfills(found: Array[int]) -> bool:
	if order_id == 0 or turn > order_deadline:
		return false
	var types := {}
	for i in found:
		types[cells[i]] = true
	match order_id:
		1: return found.size() >= 2 and types.has(3)
		2: return types.size() >= 3
		3: return found.size() >= 5
		_: return false

func _integer_in(x: Variant, low: int, high: int) -> bool:
	if not (x is int or x is float):
		return false
	return is_finite(float(x)) and x >= low and x <= high and float(int(x)) == float(x)

func _salvage(found: Array[int]) -> int:
	var total := 0
	for i in found:
		total += VALUE[cells[i]]
	return total

func _bonus(found: Array[int]) -> int:
	var total := 0
	if found.size() > 1:
		for i in found:
			if cells[i] == 3:
				total += VALUE[3]
		total += 15 * (found.size() - 1) - 5
	return total

@warning_ignore("integer_division")
func _rotate(values: Array[int], index: int, row: bool) -> void:
	var start_index := (index / WIDTH) * WIDTH if row else index % WIDTH
	var step := 1 if row else WIDTH
	var old: Array[int] = []
	for i in range(WIDTH):
		old.append(values[start_index + i*step])
	for i in range(WIDTH):
		var destination := (i + (1 if row else WIDTH-1)) % WIDTH
		values[start_index+destination*step] = old[i]
