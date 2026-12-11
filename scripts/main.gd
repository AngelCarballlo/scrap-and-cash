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
	_text("Scrap", Rect2(19,80,360,104), 81)
	_text("& Cash", Rect2(19,158,360,102), 80, HOT)
	_text("Coloca piezas. Cobra la cadena.", Rect2(22,270,350,28), 16, SOFT, false)
	var hero := _new_bench(Rect2(15,308,360,314))
	hero.mouse_filter = MOUSE_FILTER_IGNORE
	var display: Array[int] = []
	display.assign(DEMO)
	hero.set_cells(display, [5,6,9], -1, true)
	var continue_run := started and not run.ended()
	play_button = _button("Continuar" if continue_run else "Jugar", Rect2(20,649,350,56), open_game if continue_run else new_game, true, 21)
	_button("Guía de piezas", Rect2(20,722,350,53), guide)
	_text("Récord: %s" % _num(run.best), Rect2(20,792,350,24), 14, SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)

func new_game() -> void:
	run.start(randi())
	started = true
	selected = -1
	last = 0
	_save()
	open_game()

func open_game() -> void:
	if not started:
		new_game()
		return
	if run.ended():
		result()
		return
	_surface("game")
	turns = _text("",Rect2(20,49,270,42),17,SOFT)
	_button("Ⅱ",Rect2(326,47,44,44), pause_game, false, 21)
	_panel(Rect2(19,102,352,78))
	_panel(Rect2(199,114,1,53),LINE,LINE,0)
	_text("Puntos",Rect2(32,109,155,25),14,SOFT,false)
	_text("Récord",Rect2(216,109,140,25),14,SOFT,false)
	points = _text("",Rect2(32,132,161,39),32)
	record = _text("",Rect2(216,132,143,39),32)
	_panel(Rect2(19,195,352,72),SHADOW,SHADOW)
	tray = _new_bench(Rect2(30,203,51,55),true)
	_text("Siguiente",Rect2(90,203,155,24),13,SOFT,false)
	next_name = _text("",Rect2(90,230,150,26),19)
	_text("Cargas",Rect2(258,204,88,23),13,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	charge_count = _text("",Rect2(257,231,89,24),20,LEMON,true,HORIZONTAL_ALIGNMENT_RIGHT)
	board = _new_bench(Rect2(5,279,380,359))
	board.tile_pressed.connect(_tile)
	chain_name = _text("",Rect2(20,643,350,26),19,FG,true,HORIZONTAL_ALIGNMENT_CENTER)
	chain_info = _text("",Rect2(21,670,348,28),13,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	break_button = _button("Romper cadena",Rect2(19,709,352,58),_break,true,20)
	feedback = _text("", Rect2(20,777,350,26), 12, SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_sync()

func _sync(index := -1) -> void:
	var hot := run.chain(selected)
	board.set_cells(run.cells, hot, index, reduced_motion)
	tray.prop_preview(run.next_part)
	turns.text = "Turno %d" % (run.turn+1)
	points.text = _num(run.score)
	record.text = _num(run.best)
	next_name.text = Rules.PARTS[run.next_part]
	charge_count.text = "%d / %d" % [run.pulses, Rules.MAX_PULSES]
	break_button.disabled = hot.is_empty() or run.pulses == 0 or busy
	if hot.is_empty():
		chain_name.text = "Coloca la siguiente pieza"
		chain_info.text = "Toca un hueco libre."
		if not run.cells.has(0):
			chain_name.text = "El banco está lleno"
			chain_info.text = "Selecciona una pieza para despejar un hueco."
		break_button.text = "Romper cadena"
	else:
		var list := PackedStringArray()
		for place in hot:
			var name_: String = Rules.PARTS[run.cells[place]]
			if not list.has(name_):
				list.append(name_)
		chain_name.text = " + ".join(list) if list.size() < 4 else Rules.PARTS[run.cells[selected]] + " y %d más" % (hot.size()-1)
		chain_info.text = "%d pieza%s · 1 carga%s" % [hot.size(), "" if hot.size() == 1 else "s", " (te quedan 0)" if run.pulses == 0 else ""]
		break_button.text = "Desmontar  +%s" % _num(run.preview(selected)) if hot.size() == 1 else "Romper cadena  +%s" % _num(run.preview(selected))
	feedback.text = "No se pudo guardar en este dispositivo" if not can_save else ("+%s puntos" % _num(last) if last > 0 else "Toca una pieza para ver qué romperías")

func _tile(index: int) -> void:
	if screen != "game" or busy or not run.valid(index):
		return
	last = 0
	if run.cells[index] != 0:
		selected = index
		_sound(378., .063, .19)
		_sync()
		return
	if run.place(index):
		selected = -1
		_sound(190., .093, .25)
		_save()
		if run.ended():
			result()
		else:
			_sync(index)

func _break() -> void:
	if busy or screen != "game" or run.pulses == 0 or selected < 0:
		return
	var before := run.score
	var detach := run.break_chain(selected)
	if detach.is_empty():
		return
	last = run.score - before
	busy = true
	selected = -1
	_save()
	_sound(326., .21, .22)
	if OS.has_feature("mobile") and not reduced_motion:
		Input.vibrate_handheld(18)
	break_button.disabled = true
	if not reduced_motion:
		chain_info.text = "+%s en cadena" % _num(last)
		await board.play_break(detach, reduced_motion)
	busy = false
	if screen == "game":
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
	_text("Recuperas una carga cada 5 piezas colocadas",Rect2(21,681,348,22),13,SOFT,false)
	_text("y al romper una cadena de 5 o más.",Rect2(21,704,348,22),13,SOFT,false)
	_button("Volver",Rect2(20,760,350,52), open_game if started and not run.ended() else home)

func _render_guide(i: int) -> void:
	guide_prop.prop_preview(i)
	guide_name.text = Rules.PARTS[i]
	guide_hint.text = Rules.HINTS[i]

func result() -> void:
	_surface("result")
	_text("Fin de la partida",Rect2(20,59,350,41),25)
	_text(_num(run.score),Rect2(20,107,350,83),70,FG,true,HORIZONTAL_ALIGNMENT_CENTER)
	_text("Mejor puntuación" if run.score == run.best and run.score > 0 else "Récord: %s" % _num(run.best), Rect2(20,184,350,30),18,HOT,true,HORIZONTAL_ALIGNMENT_CENTER)
	var finale := _new_bench(Rect2(56,218,278,235))
	finale.mouse_filter = MOUSE_FILTER_IGNORE
	finale.set_cells(run.cells, [], -1, true)
	_text("Sin huecos ni cargas",Rect2(20,460,350,35),16,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	_panel(Rect2(20,523,350,112))
	for j in range(2):
		var label_: String = ["Piezas cobradas", "Bonos de cadena"][j]
		var total: int = [run.salvage,run.bonuses][j]
		_text(label_,Rect2(32,532+45*j,218,38),16,FG,false)
		_text(_num(total),Rect2(247,532+45*j,105,38),17,LEMON,true,HORIZONTAL_ALIGNMENT_RIGHT)
	play_button = _button("Otra partida", Rect2(20,677,350,58),new_game,true,20)
	_button("Volver al taller", Rect2(20,754,350,49),home)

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

func _num(n: int) -> String:
	var raw := str(n)
	var offset := raw.length() - 3
	while offset > 0:
		raw = raw.insert(offset, ".")
		offset -= 3
	return raw
