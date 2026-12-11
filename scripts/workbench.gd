extends RefCounted

const WIDTH := 4
const SIZE := WIDTH * WIDTH
const MAX_PULSES := 3
const VERSION := 1
const PARTS := ["", "Batería", "Ventilador", "Radio", "Fusible", "Relé", "Motor", "Bobina", "Carcasa"]
const HINTS := [
	"", "Activa las piezas de al lado.", "Gira su fila un hueco a la derecha.",
	"Vale el doble si forma parte de una cadena.", "Desaparece cuando colocas la siguiente pieza.",
	"Activa las piezas de arriba y abajo.", "Gira su columna un hueco hacia arriba.",
	"Activa la pieza a dos casillas a la derecha.", "Ocupa un hueco y aporta puntos al desmontarla."
]
const VALUE := [0, 40, 35, 40, 25, 30, 45, 50, 20]
var cells: Array[int] = []
var next_part := 0
var pulses := 2
var turn := 0
var score := 0
var best := 0
var salvage := 0
var bonuses := 0
var biggest_chain := 0
var rng := RandomNumberGenerator.new()

func start(seed_value: int) -> void:
	rng.seed = seed_value
	cells.resize(SIZE)
	cells.fill(0)
	pulses = 2
	turn = 0
	score = 0
	salvage = 0
	bonuses = 0
	biggest_chain = 0
	next_part = rng.randi_range(1, 8)

func place(index: int) -> bool:
	if not valid(index) or cells[index] != 0:
		return false
	for i in range(SIZE):
		if cells[i] == 4:
			cells[i] = 0
	cells[index] = next_part
	next_part = rng.randi_range(1, 8)
	turn += 1
	if turn % 5 == 0:
		pulses = mini(MAX_PULSES, pulses + 1)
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
	var found := chain(index)
	if found.is_empty():
		return 0
	return _salvage(found) + _bonus(found)

func break_chain(index: int) -> Array[int]:
	if pulses <= 0:
		return []
	var found := chain(index)
	if found.is_empty():
		return []
	var collected := _salvage(found)
	var extra := _bonus(found)
	var shifts: Array[Vector2i] = []
	for i in found:
		if cells[i] in [2, 6]:
			shifts.append(Vector2i(i, cells[i]))
		cells[i] = 0
	for shift in shifts:
		_rotate(shift.x, shift.y == 2)
	salvage += collected
	bonuses += extra
	score += collected + extra
	best = maxi(score, best)
	biggest_chain = maxi(biggest_chain, found.size())
	pulses = mini(MAX_PULSES, pulses - 1 + (1 if found.size() >= 5 else 0))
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
	}

func restore(data: Dictionary) -> bool:
	if data.get("version") != VERSION or not data.get("cells") is Array:
		return false
	var raw: Array = data["cells"]
	if raw.size() != SIZE:
		return false
	for value in raw:
		if not _integer_in(value, 0, 8):
			return false
	for key in ["pulses", "next_part", "turn", "score", "best", "salvage", "bonuses", "biggest_chain"]:
		if not _integer_in(data.get(key), 0, 1000000000):
			return false
	if data["pulses"] > MAX_PULSES or data["next_part"] < 1 or data["next_part"] > 8:
		return false
	if data["best"] < data["score"] or data["biggest_chain"] > SIZE or data["score"] != data["salvage"] + data["bonuses"]:
		return false
	var seed_text: Variant = data.get("seed")
	var state_text: Variant = data.get("rng")
	if not seed_text is String or not state_text is String or not seed_text.is_valid_int() or not state_text.is_valid_int():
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
	rng.seed = int(seed_text)
	rng.state = int(state_text)
	return true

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

func _rotate(index: int, row: bool) -> void:
	var start_index := (index / WIDTH) * WIDTH if row else index % WIDTH
	var step := 1 if row else WIDTH
	var old: Array[int] = []
	for i in range(WIDTH):
		old.append(cells[start_index + i * step])
	for i in range(WIDTH):
		var destination := (i + (1 if row else WIDTH - 1)) % WIDTH
		cells[start_index + destination * step] = old[i]
