extends Control

const Rules := preload("res://scripts/workbench.gd")
const Store := preload("res://scripts/storage.gd")
const Bench := preload("res://scripts/board_view.gd")
const BOLD := preload("res://assets/fonts/SpaceGrotesk_700Bold.ttf")
const FACE := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const BG := Color("#132c44")
const PANEL := Color("#17334d")
const SHADOW := Color("#0d2032")
const LINE := Color("#34546b")
const FG := Color("#fff3d3")
const SOFT := Color("#bbe3e1")
const HOT := Color("#ffb849")
const LEMON := Color("#fee573")
const INK := Color("#233343")
const DEMO := [5,0,0,6,0,1,2,0,4,3,0,7,8,0,0,6]
var save_path := "user://scrap-and-cash-v1.json"
var run := Rules.new()
var screen := ""
var content: Control
var board: SubViewportContainer
var tray: SubViewportContainer
var play_button: Button
var break_button: Button
var points: Label
var record: Label
var turns: Label
var next_name: Label
var charge_count: Label
var chain_name: Label
var chain_info: Label
var feedback: Label
var guide_name: Label
var guide_hint: Label
var guide_prop: SubViewportContainer
var selected := -1
var busy := false
var started := false
var reduced_motion := false
var sound := true
var can_save := true
var audio := AudioStreamPlayer.new()
var last := 0
var order_button: Button
var order_choices: Array[Button] = []
var daily_button: Button
var pressure: Label
var bonus_awarded := 0
var order_faded := false


func _ready() -> void:
	run.start(randi())
	add_child(audio)
	var saved := Store.read(save_path)
	if saved.get("run") is Dictionary:
		started = run.restore(saved["run"]) and saved.get("started", false) == true
		reduced_motion = saved.get("motion_off", false) == true
		sound = saved.get("sound", true) == true
	home()

func _save() -> void:
	can_save = Store.write(save_path, {
		"run": run.snapshot(), "started": started,
		"motion_off": reduced_motion, "sound": sound,
	})

func _surface(mode: String) -> void:
	screen = mode
	if is_instance_valid(content):
		remove_child(content)
		content.queue_free()
	content = Control.new()
	content.size = Vector2(390, 844)
	add_child(content)
	var fill := ColorRect.new()
	fill.color = BG
	fill.size = content.size
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	content.add_child(fill)

func _style(bg: Color, edge: Color, r: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(r)
	style.anti_aliasing = true
	return style

func _panel(rect: Rect2, bg: Color = PANEL, edge: Color = LINE, r := 11) -> void:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(bg, edge, r))
	content.add_child(p)

func _text(copy: String, rect: Rect2, n: int, color: Color = FG, bold := true, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = copy
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", BOLD if bold else FACE)
	l.add_theme_font_size_override("font_size", n)
	l.add_theme_color_override("font_color", color)
	content.add_child(l)
	return l

func _button(copy: String, rect: Rect2, callback: Callable, strong := false, n := 17) -> Button:
	var b := Button.new()
	b.text = copy
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", n)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK if strong else FG)
	b.add_theme_color_override("font_disabled_color", SOFT.darkened(.22))
	b.add_theme_stylebox_override("normal", _style(HOT if strong else PANEL, HOT if strong else LINE, 11))
	b.add_theme_stylebox_override("hover", _style(LEMON if strong else LINE, HOT if strong else SOFT, 11))
	b.add_theme_stylebox_override("pressed", _style(Color("#eaa23d") if strong else SHADOW, HOT if strong else SOFT, 11))
	b.add_theme_stylebox_override("disabled", _style(SHADOW, LINE, 11))
	var outline := _style(Color.TRANSPARENT, LEMON, 11)
	outline.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", outline)
	b.pressed.connect(callback)
	content.add_child(b)
	return b

func _new_bench(rect: Rect2, prop := false) -> SubViewportContainer:
	var b := Bench.new()
	b.preview_only = prop
	b.position = rect.position
	b.size = rect.size
	content.add_child(b)
	return b

func home() -> void:
	_surface("home")
	_text("Scrap", Rect2(19,72,360,104), 81)
	_text("& Cash", Rect2(19,150,360,102), 80, HOT)
	_text("Coloca piezas. Cobra la cadena.", Rect2(22,260,350,28),16,SOFT,false)
	var hero := _new_bench(Rect2(15,283,360,310))
	hero.mouse_filter = MOUSE_FILTER_IGNORE
	var display: Array[int] = []
	display.assign(DEMO)
	hero.set_cells(display, [5,6,9], -1, true)
	var continuing := started and not run.ended()
	play_button = _button("Continuar" if continuing else "Jugar",Rect2(20,605,350,56),open_game if continuing else new_game,true,21)
	var today_best: int = run.daily_best if run.daily_key == _today() else 0
	daily_button = _button("Reto diario · " + (_num(today_best) if today_best else "Misma cinta para todos"),Rect2(20,672,350,54),start_daily,false,16)
	_button("Guía de piezas",Rect2(20,739,350,47),guide,false,15)
	_text("Récord libre: %s" % _num(run.best),Rect2(20,793,350,24),14,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)

func _today() -> int:
	var date := Time.get_date_dict_from_system()
	return 10000*int(date["year"])+100*int(date["month"])+int(date["day"])

func start_daily() -> void:
	var date := _today()
	if started and not run.ended():
		if run.mode == "daily" and run.daily_key == date:
			open_game()
			return
		_surface("daily_switch")
		_text("Reto diario",Rect2(20,93,350,61),49)
		_text("Una cinta igual durante todo el día.",Rect2(20,185,350,31),17,SOFT,false)
		_text("Sustituye la partida en curso.",Rect2(20,222,350,29),16,SOFT,false)
		_text("El récord de partida libre se conserva.",Rect2(20,253,350,26),15,SOFT,false)
		play_button = _button("Empezar el reto",Rect2(20,330,350,57),_new_daily.bind(date),true)
		_button("Conservar partida",Rect2(20,401,350,52),home)
	else:
		_new_daily(date)

func _new_daily(date: int) -> void:
	run.begin_daily(date)
	_begin_run()

func _begin_run() -> void:
	started = true
	selected = -1
	last = 0
	bonus_awarded = 0
	order_faded = false
	_save()
	open_game()

func _retry() -> void:
	if run.mode == "daily":
		_new_daily(run.daily_key)
	else:
		new_game()

func new_game() -> void:
	run.start(randi())
	_begin_run()

func open_game() -> void:
	if not started:
		new_game()
		return
	if run.ended():
		result()
		return
	_surface("game")
	turns = _text("",Rect2(20,45,290,43),17,SOFT)
	_button("Ⅱ",Rect2(326,43,44,44),pause_game,false,21)
	_panel(Rect2(19,98,352,72))
	_panel(Rect2(195,109,1,50),LINE,LINE,0)
	_text("Puntos",Rect2(32,106,155,22),13,SOFT,false)
	_text("Récord diario" if run.mode == "daily" else "Récord",Rect2(216,106,140,22),13,SOFT,false)
	points = _text("",Rect2(32,126,161,39),32)
	record = _text("",Rect2(216,126,143,39),32)
	_panel(Rect2(19,182,352,64),SHADOW,SHADOW)
	tray = _new_bench(Rect2(27,189,49,47),true)
	_text("Siguiente",Rect2(87,188,140,20),13,SOFT,false)
	next_name = _text("",Rect2(87,209,155,25),18)
	charge_count = _text("",Rect2(252,189,101,22),17,LEMON,true,HORIZONTAL_ALIGNMENT_RIGHT)
	pressure = _text("",Rect2(239,215,114,19),12,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	order_button = _button("",Rect2(19,252,352,42),open_orders,false,14)
	board = _new_bench(Rect2(5,291,380,337))
	board.tile_pressed.connect(_tile)
	chain_name = _text("",Rect2(20,634,350,27),20,FG,true,HORIZONTAL_ALIGNMENT_CENTER)
	chain_info = _text("",Rect2(21,665,348,27),13,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	break_button = _button("Romper cadena",Rect2(19,704,352,58),_break,true,20)
	feedback = _text("",Rect2(20,775,350,28),13,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	_sync()

func open_orders() -> void:
	if busy or screen != "game":
		return
	_surface("orders")
	order_choices.clear()
	_text("Encargos del lote %d" % run.lot(),Rect2(20,58,350,49),31)
	if run.order_id:
		var active: Dictionary = Rules.ORDERS[run.order_id]
		_text(active["name"],Rect2(20,129,350,40),29,HOT)
		_text(active["condition"],Rect2(20,180,350,31),18)
		_text("Premio: +%d puntos y %d cargas." % [active["points"],active["refund"]],Rect2(20,227,350,28),16,SOFT,false)
		var left: int = run.order_remaining()
		_text("Última jugada: desmonta antes de colocar." if not left else "Te quedan %d colocaciones." % left,Rect2(20,267,350,28),15,SOFT,false)
	else:
		_text("Dejas una carga al aceptar.",Rect2(20,117,350,27),15,SOFT,false)
		_text("Si vence el plazo, no la recuperas.",Rect2(20,146,350,27),15,SOFT,false)
		_panel(Rect2(20,191,350,421),Color("#f4dfb2"),Color("#ffe6a9"),10)
		for index in range(1,4):
			var order: Dictionary = Rules.ORDERS[index]
			var y := 195+(index-1)*138
			if index > 1:
				_panel(Rect2(33,y+1,321,1),Color("#c5a980"),Color("#c5a980"),0)
			_text("0%d" % index,Rect2(34,y+18,26,23),13,Color("#8c6847"))
			_text(order["name"],Rect2(62,y+13,283,29),20,INK)
			_text("%s · %d colocaciones" % [order["condition"],order["turns"]],Rect2(62,y+45,283,22),14,Color("#523f33"),false)
			var b := _button("Aceptar  +%d pts  ·  +%d %s" % [order["points"],order["refund"],"carga" if order["refund"] == 1 else "cargas"],Rect2(33,y+76,322,43),_accept_contract.bind(index),true,15)
			b.disabled = run.pulses < 2 or not run.offer_available()
			order_choices.append(b)
		var unavailable := "Te hacen falta al menos 2 cargas." if run.pulses < 2 else ("Ya participaste en este lote." if not run.offer_available() else "Puedes pasar sin perder nada.")
		_text(unavailable,Rect2(20,640,350,25),14,SOFT,false)
	_button("Volver al banco",Rect2(20,750,350,55),open_game)

func _accept_contract(id: int) -> void:
	if screen != "orders" or not run.accept_order(id):
		return
	_sound(420.,.10,.19)
	order_faded = false
	bonus_awarded = 0
	last = 0
	_save()
	open_game()

func _sync(index := -1) -> void:
	var expected := run.quote(selected)
	var hot: Array[int] = expected["parts"]
	board.set_cells(run.cells,hot,index,reduced_motion)
	tray.prop_preview(run.next_part)
	turns.text = "Lote %d  ·  turno %d" % [run.lot(),run.turn+1]
	points.text = _num(run.score)
	record.text = _num(run.record())
	next_name.text = Rules.PARTS[run.next_part]
	charge_count.text = "%d %s" % [run.pulses, "carga" if run.pulses == 1 else "cargas"]
	pressure.text = "Recarga en %d" % run.recharge_in()
	order_button.text = (
		"%s   ·   %s" % [Rules.ORDERS[run.order_id]["name"],"%d por colocar" % run.order_remaining() if run.order_remaining() else "Última jugada"]
		if run.order_id else
		("Encargos disponibles    ›" if run.offer_available() else "Encargo de este lote cerrado    ›")
	)
	break_button.disabled = hot.is_empty() or run.pulses == 0 or busy
	if hot.is_empty():
		chain_name.text = "Coloca la siguiente pieza"
		chain_info.text = "Toca un hueco libre."
		if not run.cells.has(0):
			chain_name.text = "El banco está lleno"
			chain_info.text = "Desmonta una pieza para despejar un hueco."
		elif run.turn == 1 and run.next_part == 3:
			chain_info.text = "Pon la radio junto a la batería."
		elif run.turn == 2:
			chain_info.text = "O toca la batería para ver la cadena."
		break_button.text = "Romper cadena"
	else:
		var list := PackedStringArray()
		for place in hot:
			var name_: String = Rules.PARTS[run.cells[place]]
			if not list.has(name_):
				list.append(name_)
		chain_name.text = " + ".join(list) if list.size() < 4 else Rules.PARTS[run.cells[selected]] + " y %d más" % (hot.size()-1)
		chain_info.text = "%d pieza%s · gasta 1 carga" % [hot.size(),"" if hot.size() == 1 else "s"]
		if int(expected["order_bonus"]) > 0:
			chain_info.text = "%d piezas · incluye +%d de encargo" % [hot.size(),expected["order_bonus"]]
		elif run.pulses == 0:
			chain_info.text = "Sin cargas. Recarga colocando piezas."
		break_button.text = "Desmontar  +%s" % _num(expected["total"]) if hot.size() == 1 else "Romper cadena  +%s" % _num(expected["total"])
	if not can_save:
		feedback.text = "No se pudo guardar en este dispositivo"
	elif bonus_awarded > 0:
		feedback.text = "Encargo cobrado · +%s en total" % _num(last)
	elif order_faded:
		feedback.text = "Venció el encargo. No recuperas la carga."
	elif last > 0:
		feedback.text = "+%s puntos" % _num(last)
	else:
		feedback.text = "Toca una pieza para ver qué romperías"

func _tile(index: int) -> void:
	if screen != "game" or busy or not run.valid(index):
		return
	last = 0
	bonus_awarded = 0
	order_faded = false
	if run.cells[index] != 0:
		selected = index
		_sound(378.,.063,.19)
		_sync()
		return
	var before := run.order_id
	if run.place(index):
		order_faded = before > 0 and run.order_id == 0
		selected = -1
		_sound(190.,.093,.25)
		_save()
		if run.ended():
			result()
		else:
			_sync(index)

func _break() -> void:
	if busy or screen != "game" or run.pulses == 0 or selected < 0:
		return
	var expected := run.quote(selected)
	var detach := run.break_chain(selected)
	if detach.is_empty():
		return
	last = int(expected["total"])
	bonus_awarded = int(expected["order_bonus"])
	order_faded = false
	busy = true
	selected = -1
	_save()
	_impact_chain(detach.size(),bonus_awarded > 0)
	if OS.has_feature("mobile") and not reduced_motion:
		Input.vibrate_handheld(24 if bonus_awarded else 15)
	break_button.disabled = true
	if not reduced_motion:
		chain_info.text = "+%s   ·   %d piezas" % [_num(last),detach.size()]
		order_button.disabled = true
		await board.play_break(detach,reduced_motion,run.last_moves)
	busy = false
	if screen == "game":
		order_button.disabled = false
		_sync()

func pause_game() -> void:
	if busy:
		return
	_surface("pause")
	_text("En pausa",Rect2(20,103,350,68),53)
	_button("Volver a la partida",Rect2(20,220,350,55),open_game,true)
	_button("Guía de piezas",Rect2(20,290,350,55),guide)
	_button("Movimiento reducido: %s" % ("Sí" if reduced_motion else "No"),Rect2(20,373,350,55),_motion)
	_button("Sonido: %s" % ("Sí" if sound else "No"),Rect2(20,444,350,55),_toggle_sound)
	_button("Volver al taller",Rect2(20,732,350,55),home)

func _motion() -> void:
	reduced_motion = not reduced_motion
	_save()
	pause_game()

func _toggle_sound() -> void:
	sound = not sound
	_save()
	pause_game()

func guide() -> void:
	_surface("guide")
	_text("Guía de piezas",Rect2(20,49,350,53),32)
	_panel(Rect2(20,114,350,314))
	guide_prop = _new_bench(Rect2(66,121,258,199),true)
	guide_name = _text("",Rect2(33,319,330,43),29)
	guide_hint = _text("",Rect2(34,370,321,42),14,SOFT,false)
	guide_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_render_guide(1)
	for j in range(8):
		var x := 20 + (j % 2)*180
		var y := 449 + (j / 2)*53
		_button(Rules.PARTS[j+1],Rect2(x,y,170,44),_render_guide.bind(j+1),false,15)
	_text("Recuperas cargas al colocar o romper 5 piezas",Rect2(21,681,348,22),13,SOFT,false)
	_text("En lotes altos tardan más en recargarse.",Rect2(21,704,348,22),13,SOFT,false)
	_button("Volver",Rect2(20,760,350,52), open_game if started and not run.ended() else home)

func _render_guide(i: int) -> void:
	guide_prop.prop_preview(i)
	guide_name.text = Rules.PARTS[i]
	guide_hint.text = Rules.HINTS[i]

func result() -> void:
	_surface("result")
	_text("Fin del reto" if run.mode == "daily" else "Fin de la partida",Rect2(20,55,350,41),25)
	_text(_num(run.score),Rect2(20,102,350,83),70,FG,true,HORIZONTAL_ALIGNMENT_CENTER)
	_text("Mejor puntuación" if run.score == run.record() and run.score > 0 else "Récord: %s" % _num(run.record()),Rect2(20,178,350,30),18,HOT,true,HORIZONTAL_ALIGNMENT_CENTER)
	var finale := _new_bench(Rect2(56,212,278,229))
	finale.mouse_filter = MOUSE_FILTER_IGNORE
	finale.set_cells(run.cells, [], -1, true)
	_text("Sin huecos ni cargas  ·  lote %d" % run.lot(),Rect2(20,450,350,31),16,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	_panel(Rect2(20,497,350,140))
	for j in range(3):
		var label_: String = ["Piezas cobradas","Bonos de cadena","Encargos"][j]
		var total: int = [run.salvage,run.bonuses,run.order_points][j]
		_text(label_,Rect2(32,505+40*j,218,35),16,FG,false)
		_text(_num(total),Rect2(247,505+40*j,105,35),17,LEMON,true,HORIZONTAL_ALIGNMENT_RIGHT)
	play_button = _button("Repetir este reto" if run.mode == "daily" else "Otra partida",Rect2(20,675,350,58),_retry,true,20)
	_button("Volver al taller",Rect2(20,750,350,51),home)

func _sound(freq: float, length: float, gain: float) -> void:
	if not sound or DisplayServer.get_name() == "headless":
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var frames := int(length*wav.mix_rate)
	var samples := PackedByteArray()
	samples.resize(frames*2)
	for i in range(frames):
		var t := float(i) / wav.mix_rate
		var envelope := minf(1, t*830) * exp(-t*22)
		var pulse := .72*sin(TAU*freq*t*(1.0-t*.8))+.28*sin(TAU*freq*t*2.39)
		samples.encode_s16(i*2,int(32767*gain*envelope*pulse))
	wav.data = samples
	audio.stream = wav
	audio.play()

func _impact_chain(count: int, paid: bool) -> void:
	if not sound or DisplayServer.get_name() == "headless":
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var steps := mini(5,count)
	var clip := .14 + .035*steps
	var frames := int(clip*wav.mix_rate)
	var samples := PackedByteArray()
	samples.resize(frames*2)
	for i in range(frames):
		var t := float(i)/wav.mix_rate
		var mix_sample := 0.0
		for k in range(steps):
			var dt := t-.033*k
			if dt < 0:
				continue
			var freq := 184.0 + 26*k
			mix_sample += .32*minf(1,dt*900)*exp(-dt*38)*(sin(TAU*freq*dt)+.27*sin(TAU*freq*2.7*dt))
		if paid and t > .04:
			var dt := t-.04
			mix_sample += .12*minf(1,dt*160)*exp(-dt*15)*(sin(TAU*523.25*dt)+sin(TAU*659.25*dt))
		samples.encode_s16(i*2,int(32767*clampf(mix_sample,-.72,.72)))
	wav.data = samples
	audio.stream = wav
	audio.play()

func _num(n: int) -> String:
	var raw := str(n)
	var offset := raw.length() - 3
	while offset > 0:
		raw = raw.insert(offset, ".")
		offset -= 3
	return raw
