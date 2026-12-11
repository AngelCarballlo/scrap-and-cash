extends Control

const Yard := preload("res://scripts/yard.gd")
const Shore := preload("res://scripts/coast.gd")
const Score := preload("res://scripts/coast_score.gd")
const Chart := preload("res://scripts/coast_chart.gd")
const Project := preload("res://scripts/yard_projects.gd")
const World := preload("res://scripts/world.gd")
const Save := preload("res://scripts/local_save.gd")
const FACE := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const BOLD := preload("res://assets/fonts/SpaceGrotesk_700Bold.ttf")
const COLOR := Color("#253330")
const SHEET := Color("#394943")
const INK := Color("#f0ebd2")
const MUTED := Color("#b2bc9e")
const LINE := Color("#5d7358")
const YELLOW := Color("#e8b37c")
const DARK := Color("#2f382f")
const ALARM := Color("#ff9a76")
const STICK := Vector2(88,761)
const RIGHT := Rect2(284,724,76,76)
const GLYPHS := {
	"cash":preload("res://assets/ui/cash.svg"), "bag":preload("res://assets/ui/bag.svg"),
	"energy":preload("res://assets/ui/energy.svg"), "press":preload("res://assets/ui/press.svg"),
	"feed":preload("res://assets/ui/feed.svg"), "repair":preload("res://assets/ui/repair.svg"), "shop":preload("res://assets/ui/shop.svg"),
	"jobs":preload("res://assets/ui/jobs.svg"), "visitor":preload("res://assets/ui/visitor.svg"),
	"deter":preload("res://assets/ui/deter.svg"), "day":preload("res://assets/ui/day.svg"),
	"night":preload("res://assets/ui/night.svg"), "options":preload("res://assets/ui/options.svg"),
	"arrow":preload("res://assets/ui/arrow.svg"), "crane":preload("res://assets/ui/crane.svg"),
	"chart":preload("res://assets/ui/chart.svg"), "drink":preload("res://assets/ui/drink.svg"),
	"safe":preload("res://assets/ui/safe.svg"), "hit":preload("res://assets/ui/hit.svg")
}

var state := Yard.new()
var world: SubViewportContainer
var save_path := "user://scrap-yard-v1.json"
var cash_label: Label
var cash_bar: ColorRect
var gate_card: Panel
var gate_name: Label
var gate_cost: Label
var gate_hint: Label
var gate_pay: Button
var fight_health: Label
var bag_label: Label
var day_label: Label
var route_label: Label
var health_label: Label
var energy_label: Label
var shift_icon: TextureRect
var action_icon: TextureRect
var action_panel: Panel
var status_panel: Panel
var status_label: Label
var raid_arrow: TextureRect
var stick_track: Panel
var stick_thumb: Panel
var control_spread := 0.0
var top: Control
var bottom: Control
var thumbs: Dictionary = {}
var movement := Vector2.ZERO
var joystick_from := Vector2.ZERO
var move_finger := -2
var action_finger := -2
var modal_press := ""
var seen := 0
var saving_timer := 0.0
var good_save := true
var overlay: Control
var overlay_name := ""
var shop_tab := "tool"
var audio := AudioStreamPlayer.new()
var intro_card: Panel
var intro_icon: TextureRect
var intro_title: Label
var intro_line: Label
var intro_meter: ColorRect
var intro_pointer: TextureRect
var deter_copy: Label
var receipt: Label
var gain_pill: Panel
var cash_visible := 0.0
var receipt_time := 0.0
var receipt_text := ""
var shift_notice := ""
var shift_notice_time := 0.0
var bag_gain: Label
var bag_gain_kg := 0
var bag_gain_time := 0.0
const INTRO_PART := preload("res://assets/parts/thumbs/00.png")
const BED_ART := preload("res://assets/ui/bed.svg")
const BOOT_ART := preload("res://assets/ui/boots.svg")
var score := Score.new()
var mute_debounce := 0.0
var control_pause := false
var first_frame := true
var sounds: Dictionary = {}

func _ready() -> void:
	if not Save.read(save_path,state):
		state.begin_intro()
	cash_visible = float(state.cash)
	world = World.new()
	world.size = size
	add_child(world)
	world.setup(state)
	add_child(audio)
	add_child(score)
	_build_hud()
	resized.connect(_fit)
	_fit()
	_hud()
	first_frame = false

func _fit() -> void:
	world.size = size
	var safe_top := 0.0
	var safe_bottom := 0.0
	var center := size.x*.5
	if OS.get_name() == "iOS" or OS.get_name() == "Android":
		var screen := get_window().size
		var safe := DisplayServer.get_display_safe_area()
		if safe.has_area() and screen.x > 0 and screen.y > 0:
			safe_top = maxf(0,safe.position.y*size.y/screen.y)
			safe_bottom = maxf(0,(screen.y-safe.end.y)*size.y/screen.y)
			var left := maxf(0,safe.position.x*size.x/screen.x)
			var right := maxf(0,(screen.x-safe.end.x)*size.x/screen.x)
			center += (left-right)*.5
	var wide := size.x>=680
	var hud_scale := 1.36 if wide else 1.0
	top.position = Vector2(center-195*hud_scale,maxf(26,safe_top+8))
	top.scale = Vector2.ONE*hud_scale
	bottom.position = Vector2(center-195,size.y-844-maxf(0.0,safe_bottom-16.0))
	control_spread = maxf(0.0,(size.x-520)*.5)
	var control_scale := 1.27 if wide else 1.0
	stick_track.position = Vector2(41-control_spread,716)
	stick_track.scale = Vector2.ONE*control_scale
	action_panel.position = RIGHT.position+Vector2(control_spread,0)
	action_panel.scale = Vector2.ONE*control_scale
	if is_instance_valid(overlay):
		overlay.size = size
		overlay.get_node("Shade").size = size
		var card := overlay.get_node("Card") as Control
		card.position = Vector2(center-195,(size.y-844)*.5)
		_fit_modal_header(card)

func _build_hud() -> void:
	top = Control.new()
	bottom = Control.new()
	for layer: Control in [top,bottom]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(layer)
	cash_label = _meter(Rect2(12,0,85,40),"safe",85)
	cash_bar = ColorRect.new()
	cash_bar.color = Color("#ceb98c")
	cash_bar.position = Vector2(9,36)
	cash_bar.size = Vector2(0,2)
	cash_bar.mouse_filter = MOUSE_FILTER_IGNORE
	cash_label.get_parent().add_child(cash_bar)
	bag_label = _meter(Rect2(102,0,80,40),"bag",80)
	energy_label = _meter(Rect2(187,0,62,40),"energy",62)
	health_label = _meter(Rect2(254,0,62,40),"press",62)
	var settings := _button(top,"",Rect2(327,0,50,40),guide)
	_icon(settings,GLYPHS["options"],Rect2(14,9,22,22))
	_panel(top,Rect2(12,46,54,30),Color("#21382ed6"),Color("#e7e4bf33"),11)
	shift_icon = _icon(top,GLYPHS["day"],Rect2(19,53,16,16))
	day_label = _label(top,"",Rect2(40,47,24,28),12,YELLOW)
	var chart_button := _button(top,"",Rect2(73,46,74,30),chart)
	_icon(chart_button,GLYPHS["chart"],Rect2(8,6,18,18))
	route_label = _label(top,"",Rect2(103,46,36,30),12,YELLOW)
	status_panel = _panel(top,Rect2(155,46,222,30),Color("#21382eea"),Color("#e7e4bf55"),11)
	status_label = _label(status_panel,"",Rect2(31,0,184,30),14,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	raid_arrow = _icon(status_panel,GLYPHS["arrow"],Rect2(12,6,18,18))
	raid_arrow.pivot_offset = Vector2(9,9)
	stick_track = _panel(bottom,Rect2(41,716,94,94),Color("#283c326e"),Color("#fff4d882"),47)
	stick_track.pivot_offset = Vector2(47,47)
	stick_thumb = _panel(bottom,Rect2(STICK-Vector2(20,20),Vector2(40,40)),Color("#e1e6be91"),Color("#fff4d8cb"),20)
	action_panel = _panel(bottom,RIGHT,YELLOW,Color("#fff4d8ca"),24)
	action_panel.pivot_offset = RIGHT.size*.5
	action_icon = _icon(action_panel,null,Rect2(19,19,38,38))
	deter_copy = _label(action_panel,"Golpear",Rect2(3,53,70,19),11,DARK,true,HORIZONTAL_ALIGNMENT_CENTER)

	intro_card = _panel(top,Rect2(12,82,366,61),Color("#20332de9"),Color("#e6bc898e"),12)
	intro_icon = _icon(intro_card,INTRO_PART,Rect2(14,11,38,38))
	intro_title = _label(intro_card,"",Rect2(62,8,296,24),17,YELLOW)
	intro_line = _label(intro_card,"",Rect2(62,34,296,18),12,INK,false)
	intro_meter = ColorRect.new()
	intro_meter.position = Vector2(12,58)
	intro_meter.size = Vector2(0,2)
	intro_meter.mouse_filter = MOUSE_FILTER_IGNORE
	intro_meter.color = YELLOW
	intro_card.add_child(intro_meter)
	intro_pointer = _icon(self,GLYPHS["arrow"],Rect2(0,0,26,26))
	intro_pointer.modulate = YELLOW
	intro_pointer.pivot_offset = Vector2(13,13)
	move_child(intro_pointer,1)
	gain_pill = _panel(top,Rect2(12,151,202,36),Color("#1c382cf0"),Color("#a9dfad"),10)
	receipt = _label(gain_pill,"",Rect2(12,0,184,36),17,Color("#d0f0b5"))
	bag_gain = _label(top,"",Rect2(153,46,74,30),15,Color("#ffe6b4"),true,HORIZONTAL_ALIGNMENT_CENTER)
	fight_health = _label(top,"",Rect2(17,81,116,29),18,ALARM)

	gate_card = _panel(self,Rect2(18,560,354,143),Color("#203630f6"),Color("#e9bd7a"),14)
	gate_card.visible = false
	gate_name = _label(gate_card,"",Rect2(16,8,207,33),22)
	gate_cost = _label(gate_card,"",Rect2(223,10,113,29),18,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	gate_hint = _label(gate_card,"",Rect2(17,44,318,27),14,MUTED,false)
	gate_pay = _button(gate_card,"Abrir zona",Rect2(16,84,322,46),_unlock_gate,true,17)

func _meter(rect: Rect2, kind: String, width: float) -> Label:
	var pill := _panel(top,rect,Color("#21382ee8"),Color("#f0ebd24c"),12)
	_icon(pill,GLYPHS[kind],Rect2(8,10,19,19))
	return _label(pill,"",Rect2(30,0,width-32,40),13,YELLOW if kind=="cash" else INK)

func _icon(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var img := TextureRect.new()
	img.texture = texture
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.position = rect.position
	img.size = rect.size
	img.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(img)
	return img

func _process(dt: float) -> void:
	if first_frame or not is_instance_valid(world):
		return
	var current_dir := movement
	if current_dir.length_squared() < .001:
		current_dir = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	current_dir = world.ground_direction(current_dir)
	if overlay_name == "" and not control_pause:
		var step := minf(dt,.05)
		state.tick(step)
		_flush_event()
		state.walk_and_collect(current_dir,step)
		_flush_event()
		state.unload_if_ready()
		_flush_event()
		if state.rest_if_ready(step):
			movement = Vector2.ZERO
			move_finger = -2
			_flush_event()
		saving_timer += step
		if saving_timer >= 1.2:
			saving_timer = 0
			_save()
	else:
		current_dir = Vector2.ZERO
	mute_debounce = maxf(0,mute_debounce-dt)
	if overlay_name=="":
		world.update_yard(state,dt,state.nearest_site(),current_dir)
	cash_visible = move_toward(cash_visible,float(state.cash),maxf(60.0,absf(state.cash-cash_visible)*5.5)*dt)
	if state.reduced:
		cash_visible = float(state.cash)
	receipt_time = maxf(0,receipt_time-dt)
	shift_notice_time = maxf(0,shift_notice_time-dt)
	bag_gain_time = maxf(0,bag_gain_time-dt)
	_hud()
	_update_intro_target()
	if DisplayServer.get_name()!="headless":
		score.advance(_music_cue(),minf(dt,.1),not state.music_muted)

func _music_cue() -> int:
	return 4 if state.phase=="night" else state.area_at(state.position)

func _flush_event() -> void:
	if state.serial != seen:
		seen = state.serial
		_event()

func _hud() -> void:
	cash_label.text = _num(roundi(cash_visible))
	cash_bar.size.x = clampf(cash_visible/float(state.vault_capacity()),0,1)*67.0
	cash_bar.color = ALARM if state.cash>=state.vault_capacity() else YELLOW
	bag_label.text = "%d/%d" % [state.kg(),state.capacity()]
	bag_label.add_theme_color_override("font_color",YELLOW if state.kg()==state.capacity() else INK)
	energy_label.text = "%d%%" % state.energy
	energy_label.add_theme_color_override("font_color",ALARM if state.energy < 25 else INK)
	health_label.text = "%d%%" % state.integrity
	health_label.add_theme_color_override("font_color",ALARM if state.integrity<65 else INK)
	shift_icon.texture = GLYPHS["night"] if state.phase=="night" else GLYPHS["day"]
	day_label.text = str(state.day)
	route_label.text = "✓" if state.crane else "%d/4" % state.crew_parts()
	var warning := state.is_warning()
	var night := state.phase == "night"
	fight_health.visible = night
	fight_health.text = "♥".repeat(state.player_hp)+"♡".repeat(3-state.player_hp)
	status_panel.visible = night or state.mass_pending > 0 or shift_notice_time > 0 or state.cash_claim>0
	raid_arrow.visible = warning
	raid_arrow.rotation = PI*.5*state.raid_side()
	var night_style := status_panel.get_theme_stylebox("panel") as StyleBoxFlat
	var exposure := state.vault_exposure() if warning else 0
	night_style.bg_color = Color("#71392f") if exposure>0 else Color("#21382eea")
	if warning:
		var countdown := maxf(0,state.threat_at()-state.night_clock)
		status_label.text = "$%s en juego  ·  %.1f s" % [_num(exposure),countdown] if exposure>0 else "Caja protegida  ·  %.1f s" % countdown
	elif shift_notice_time>0:
		status_label.text = shift_notice
	elif night:
		status_label.text = "Vigila la caja fuerte"
	elif state.mass_pending>0:
		status_label.text = "%d kg  →  $%s" % [state.mass_pending,_num(state.money_pending)]
	else:
		status_label.text = "Caja llena · $%s pendiente" % _num(state.cash_claim)
	_hud_guide(night)
	_hud_gate()
	gain_pill.visible = receipt_time>0 and overlay_name==""
	gain_pill.position.y = 151 if intro_card.visible else 83
	gain_pill.modulate.a = 1.0 if state.reduced else minf(1,receipt_time/.28)
	receipt.text = receipt_text
	bag_gain.position.x = 153 if not status_panel.visible else 334
	bag_gain.size.x = 63 if not status_panel.visible else 52
	bag_gain.visible = bag_gain_time>0 and overlay_name==""
	bag_gain.text = "+%d kg" % bag_gain_kg
	bag_gain.modulate.a = 1.0 if state.reduced else minf(1,bag_gain_time/.22)
	cash_label.add_theme_color_override("font_color",Color("#cfeca5") if receipt_time>0 else YELLOW)
	var context := _context()
	action_panel.visible = GLYPHS.has(context)
	action_icon.texture = GLYPHS.get(context)
	action_icon.modulate = DARK
	action_icon.position.y = 11 if context in ["hit","repair"] else 19
	deter_copy.text = "Reparar" if context=="repair" else ("Golpear" if state.can_strike() else "Recarga")
	deter_copy.visible = context in ["hit","repair"]
	var style := action_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = (ALARM if state.can_strike() else Color("#bc8d76")) if context=="hit" else YELLOW
	stick_thumb.position = STICK-Vector2(20+control_spread,20)+movement*27

func _hud_gate() -> void:
	gate_card.visible = overlay_name=="" and state.phase=="day" and state.energy>0 and state.at_gate()
	if not gate_card.visible:
		return
	var edge: Vector2 = world.cam.unproject_position(Vector3(state.position.x,.5,state.gate_z()))
	var left := clampf(edge.x-177,18,maxf(18,size.x-372))
	var top_y := clampf(edge.y-156,top.position.y+158*top.scale.y,maxf(top.position.y+158*top.scale.y,size.y-254))
	gate_card.position = Vector2(left,top_y)
	gate_name.text = Yard.AREAS[state.zone+1]
	gate_cost.text = "$"+_num(state.price("zone"))
	var requirement := state.requirement("zone")
	gate_hint.text = "Listo para abrir" if requirement.is_empty() else requirement
	gate_pay.disabled = not requirement.is_empty()

func _unlock_gate() -> void:
	if state.buy("zone"):
		_flush_event()
		_hud_gate()

func _hud_guide(night: bool) -> void:
	var tired := state.energy<=0 and not night
	intro_card.visible = not night and (tired or state.intro_step<Yard.Intro.DONE) and overlay_name==""
	intro_meter.visible = not tired and state.intro_step==Yard.Intro.BOOTS
	intro_meter.size.x = minf(341,float(state.cash)/Yard.INTRO_GOAL*341.0)
	if tired:
		intro_icon.texture = BED_ART
		intro_title.text = "Sin energía"
		intro_line.text = "Cama o expendedora · $45 por +35 de energía" if state.vending and state.cash>=Yard.DRINK_COST else "Sigue la flecha hasta la cama del cobertizo."
		if state.at_bed() and state.mass_pending>0:
			intro_line.text = "La prensa sigue procesando tu última carga."
		return
	match state.intro_step:
		Yard.Intro.PICK:
			intro_icon.texture = INTRO_PART
			intro_title.text = "1/3  Recoge chatarra"
			intro_line.text = "Pasa por encima de una pila."
		Yard.Intro.SELL:
			intro_icon.texture = GLYPHS["press"]
			if state.mass_pending > 0:
				intro_title.text = "2/3  Procesando tu carga"
				intro_line.text = "Puedes seguir recogiendo mientras tanto." if state.kg()<state.capacity() else "La prensa sigue procesando tu tanda."
			else:
				intro_title.text = "2/3  Vende tu primera carga"
				intro_line.text = "Pisa la placa de la prensa."
		Yard.Intro.BOOTS:
			intro_icon.texture = BOOT_ART
			intro_title.text = "3/3  Compra las botas" if state.cash>=Yard.INTRO_GOAL else "3/3  Consigue $500"
			intro_line.text = "Puesto de mejoras  ·  +29% de velocidad" if state.cash>=Yard.INTRO_GOAL else "$%s / $500  ·  prima de arranque" % _num(state.cash)

func _update_intro_target() -> void:
	intro_pointer.visible = false
	var warning := state.is_warning() and overlay_name==""
	if not intro_card.visible and not warning:
		return
	var target := Vector2.ZERO
	intro_pointer.modulate = ALARM if warning else YELLOW
	if warning:
		target = _raid_anchor()
	elif state.energy<=0:
		var usable := state.vending and state.cash>=Yard.DRINK_COST
		target = Yard.VEND if usable and state.position.distance_squared_to(Yard.VEND)<state.position.distance_squared_to(Yard.REST) else Yard.REST
	elif state.intro_step == Yard.Intro.BOOTS and state.cash>=Yard.INTRO_GOAL:
		target = Yard.SHOP
	elif state.mass_pending==0 and (state.intro_step == Yard.Intro.SELL or (state.intro_step == Yard.Intro.BOOTS and state.kg()>=state.capacity()-1)):
		target = Yard.SCALE
	else:
		var site := -1
		var distance := INF
		for i in range(state.sites.size()):
			if not state.can_work(i,false):
				continue
			var distance_: float = state.position.distance_squared_to(state.sites[i]["at"])
			if distance_ < distance:
				distance = distance_
				site = i
		if site<0 and state.mass_pending>0:
			return # The batch is already in; no collecting or unloading action is possible here.
		target = Yard.SCALE if site<0 else state.sites[site]["at"]
	var screen_at: Vector2 = world.cam.unproject_position(Vector3(target.x,.3,target.y))
	var bounded := Vector2(clampf(screen_at.x,22.0,size.x-24.0),clampf(screen_at.y,top.position.y+157.0*top.scale.y,size.y-135.0))
	intro_pointer.position = bounded-Vector2(13,25)
	intro_pointer.rotation = (screen_at-bounded).angle()+PI*.5 if bounded.distance_squared_to(screen_at)>9 else PI
	intro_pointer.visible = true

func _context() -> String:
	if state.phase == "night":
		return "hit" if state.is_warning() and state.player_hp>0 and state.position.distance_squared_to(state.raid_position())<=1.53*1.53 else ""
	if state.near_vending():
		return "drink"
	if state.energy<=0:
		return ""
	if state.position.distance_squared_to(Yard.VAULT)<.82*.82:
		return "safe"
	if state.near(Shore.CRANE) and state.zone==3:
		return "" if state.crane else "crane"
	if state.at_service():
		return "repair"
	if state.near(Yard.SHOP):
		return "shop"
	if state.near(Yard.STASH):
		return "jobs"
	return ""

func _raid_anchor() -> Vector2:
	return state.raid_position()

func _input(e: InputEvent) -> void:
	if overlay_name != "":
		return
	if e is InputEventScreenTouch:
		var at: Vector2 = e.position
		if e.pressed:
			_begin_touch(at,e.index)
		else:
			_end_touch(e.index,at,e.canceled)
	elif e is InputEventScreenDrag and e.index == move_finger:
		_steer(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		# Web and mobile can emit an emulated mouse event before the physical touch.
		if e.device == InputEvent.DEVICE_ID_EMULATION and action_panel.visible and action_panel.get_global_rect().has_point(e.position):
			get_viewport().set_input_as_handled()
			return
		if move_finger >= 0 or action_finger >= 0:
			return
		if e.pressed:
			_begin_touch(e.position,-1)
		else:
			_end_touch(-1,e.position)
	elif e is InputEventMouseMotion and move_finger == -1:
		_steer(e.position)
	elif e is InputEventKey and e.physical_keycode==KEY_SPACE and e.pressed and not e.echo:
		_start_action()

func _begin_touch(at: Vector2,finger: int) -> void:
	var local := at-bottom.position
	if Rect2(10-control_spread,700,160,130).has_point(local) and move_finger==-2:
		move_finger = finger
		joystick_from = at
		get_viewport().set_input_as_handled()
	elif action_panel.get_global_rect().has_point(at) and action_panel.visible and action_finger==-2:
		action_finger = finger
		var context := _context()
		if context=="hit":
			_start_action()
		else:
			modal_press = context
		get_viewport().set_input_as_handled()

func _end_touch(finger: int,at: Vector2,canceled := false) -> void:
	if finger == move_finger:
		move_finger = -2
		movement = Vector2.ZERO
		get_viewport().set_input_as_handled()
	if finger == action_finger:
		action_finger = -2
		var open_modal := modal_press!="" and not canceled and action_panel.get_global_rect().has_point(at) and _context()==modal_press
		modal_press = ""
		get_viewport().set_input_as_handled()
		if open_modal:
			_start_action()

func _steer(at: Vector2) -> void:
	var direction := (at-joystick_from)/39.0
	movement = Vector2.ZERO if direction.length()<.10 else direction.limit_length(1.0)

func _start_action() -> void:
	match _context():
		"crane":
			if not state.start_crane():
				chart()
		"repair": machine_menu()
		"drink": vending_menu()
		"safe": vault_menu()
		"shop": shop()
		"jobs": jobs()
		"hit": state.strike()
		_: return

func _event() -> void:
	world.event(state)
	_save()
	match state.state_event:
		"picked":
			bag_gain_kg = (bag_gain_kg if bag_gain_time>.08 else 0)+state.event_value
			bag_gain_time = .82
			_play("heavy_pick" if state.event_value>=4 else "pick")
		"sold","order","salvage","visitor","cash_arrived":
			receipt_text = "+$"+_num(state.event_value)+("  ·  Venta" if state.state_event=="sold" else "") if state.event_value>0 else "Caja llena · cobro pendiente"
			receipt_time = 1.9
			if state.event_value>0:
				_play("weigh_sale")
		"repaired":
			receipt_text = "+%d%% integridad" % state.event_value
			receipt_time = 1.5
			_play("upgrade")
		"drink":
			receipt_text = "+%d energía" % state.event_value
			receipt_time = 1.5
			_play("upgrade")
		"closed":
			shift_notice = "Noche %d" % state.day
			shift_notice_time = 1.1
		"raid_hit":
			if state.raid_hp==0:
				shift_notice = "Ladrón ahuyentado"
				shift_notice_time = 2.1
			_play("heavy_pick")
		"player_hit":
			if state.player_hp<=0:
				shift_notice = "Sin fuerzas · te apartaron"
				shift_notice_time = 2.2
			_play("heavy_pick")
		"theft":
			shift_notice = ("Robaron $"+_num(state.event_value)) if state.event_value>0 else ("Caja a salvo" if state.event_part==1 else "Caja vacía o protegida")
			shift_notice_time = 2.6
			if state.event_value>0:
				_play("warning")
		"dawn":
			shift_notice = "Día %d · −$%s" % [state.day,_num(state.event_value)] if state.event_value>0 else "Día %d · Caja a salvo" % state.day
			shift_notice_time = 3.2
		"crane": _play("upgrade")
		"upgrade": _play("upgrade")
		"gate":
			receipt_text = Yard.AREAS[state.zone]+" abierto"
			receipt_time = 1.8
			_play("gate")
		"warning": _play("dog_alert" if state.dog else "warning")

func _play(key: String) -> void:
	if state.muted or DisplayServer.get_name()=="headless" or (mute_debounce>0 and key not in ["weigh_sale","warning","dog_alert"]):
		return
	if not sounds.has(key):
		sounds[key] = load("res://assets/foley/"+key+".wav")
	audio.stream = sounds[key]
	audio.volume_db = -5.0 if key in ["weigh_sale","warning","dog_alert"] else -9.0
	audio.play()
	mute_debounce = .08

func _save() -> void:
	good_save = Save.write(save_path,state)

func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and not first_frame:
		_save()

func _sheet(name_: String,title: String,kicker: String) -> Control:
	_close()
	overlay_name = name_
	world.set_menu_open(true)
	overlay = Control.new()
	add_child(overlay)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color("#121f1bcc")
	overlay.add_child(shade)
	var card := Control.new()
	card.name = "Card"
	overlay.add_child(card)
	_panel(card,Rect2(14,101,362,706),COLOR,LINE,13).name = "ModalPanel"
	_label(card,title,Rect2(30,119,270,43),29).name = "ModalTitle"
	_label(card,kicker,Rect2(31,164,270,32),14,MUTED,false).name = "ModalKicker"
	var close := _button(card,"×",Rect2(309,113,51,51),_close,false,29)
	close.name = "CloseModal"
	close.tooltip_text = "Cerrar"
	close.accessibility_name = "Cerrar"
	close.add_theme_stylebox_override("normal",_look(Color("#ae3734"),Color("#e69783"),10))
	close.add_theme_stylebox_override("hover",_look(Color("#b33d36"),Color("#ffd3b3"),10))
	close.add_theme_stylebox_override("pressed",_look(Color("#7f2529"),Color("#e69783"),10))
	close.add_theme_stylebox_override("focus",_look(Color("#ae3734"),Color("#fff0b5"),10))
	_fit()
	return card

func _fit_modal_header(card: Control) -> void:
	var close := card.get_node("CloseModal") as Button
	var physical := Vector2(get_window().size)
	var scale_ := minf(physical.x/maxf(1,size.x),physical.y/maxf(1,size.y))
	var hit := clampf(ceilf(44.0/maxf(.25,scale_)),50,118)
	# Keep the enlarged landscape hitbox entirely above internal tabs and actions.
	var header_y := minf(113.0,198.0-hit)
	close.position = Vector2(360-hit,header_y)
	close.size = Vector2.ONE*hit
	var panel := card.get_node("ModalPanel") as Panel
	panel.position.y = minf(101.0,header_y-6.0)
	panel.size.y = 807.0-panel.position.y
	close.add_theme_font_size_override("font_size",roundi(hit*.59))
	var available := close.position.x-41.0
	for key: String in ["ModalTitle","ModalKicker"]:
		var title := card.get_node(key) as Label
		title.size.x = available
		var point := 29 if key=="ModalTitle" else 14
		var font := title.get_theme_font("font")
		while point>12 and font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>available:
			point -= 1
		title.add_theme_font_size_override("font_size",point)

func _close() -> void:
	overlay_name = ""
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		world.set_menu_open(false)
		overlay = null
	move_finger = -2
	action_finger = -2
	modal_press = ""
	movement = Vector2.ZERO
	state.reset_work()

func shop() -> void:
	var sheet := _sheet("shop","Puesto de mejoras","Caja disponible: $"+_num(state.cash))
	if state.intro_step < Yard.Intro.DONE:
		_panel(sheet,Rect2(28,220,334,243),SHEET,LINE,14)
		_icon(sheet,BOOT_ART,Rect2(45,241,94,94))
		_label(sheet,"Botas de taller",Rect2(150,241,187,35),22)
		_label(sheet,"+29% de velocidad",Rect2(150,284,190,27),16,YELLOW)
		_label(sheet,"$%s / $500" % _num(state.cash),Rect2(150,324,188,23),15,INK)
		var ready := state.requirement("boots").is_empty()
		var buy_boots := _button(sheet,"Comprar · $500" if ready else state.requirement("boots"),Rect2(44,385,302,55),_buy.bind("boots"),ready,17)
		buy_boots.disabled = not ready
		return
	var tabs := ["tool","plant","security","combat","yard"]
	var tab_labels := ["Equipo","Planta","Valla","Pelea","Patio"]
	if state.zone==3:
		tabs.append("projects")
		tab_labels.append("Obras")
	var tab_w := 325.0/tabs.size()
	for i in range(tabs.size()):
		_button(sheet,tab_labels[i],Rect2(29+i*tab_w,198,tab_w-4,38),_shop_page.bind(tabs[i]),shop_tab==tabs[i],14)
	match shop_tab:
		"security":
			_shop_row(sheet,0,"lights","Foco de entrada","Advierte antes y alumbra la prensa.")
			_shop_row(sheet,1,"fence","Valla","Reduce lo que se lleva un ladrón.")
			_shop_row(sheet,2,"alarm","Alarma","Avisa antes y reduce el robo.")
			_shop_row(sheet,3,"fortified","Refuerzos de patio","Reduce lo que se llevan de la caja.")
		"combat":
			_shop_row(sheet,0,"baton","Porra del patio","Cada golpe quita 2 puntos de vida.")
			_shop_row(sheet,1,"trap","Trampa de cierre","Golpea al ladrón al acercarse a la caja.")
			_shop_row(sheet,2,"foam","Bomba de espuma","Frena con espuma a quien pase la trampa.")
			_shop_row(sheet,3,"turret","Torreta del patio","Defiende el último tramo hasta la caja.")
		"plant":
			_shop_row(sheet,0,"belt","Cinta de la prensa","Procesa más rápido y mejora el valor.")
		"yard":
			_shop_row(sheet,0,"dog","Perro del patio","Te acompaña y avisa antes de cada intruso.")
			_shop_row(sheet,1,"worker","Ayudante","Lleva chatarra ligera al almacén de día.")
			_shop_row(sheet,2,"vending","Expendedora","Compra energía sin cerrar turno.")
		"projects":
			for i in range(Project.IDS.size()):
				_project_row(sheet,i,Project.IDS[i])
		_:
			_shop_row(sheet,0,"tool",Yard.TOOLS[mini(3,state.tool+1)],"%d piezas por pasada  ·  +%d kg de carga" % [mini(4,state.tool+2),Yard.TOOL_LOAD[mini(3,state.tool+1)]])
			_shop_row(sheet,1,"pack","Saco de %d kg" % Yard.PACKS[mini(3,state.pack+1)],"Transporta más por viaje.")
			_shop_row(sheet,2,"boots","Botas de taller","Aumentan tu velocidad.")
			_shop_row(sheet,3,"efficiency","Correas eficientes","Usa menos energía con las mismas piezas.")

func _shop_page(tab: String) -> void:
	shop_tab = tab
	shop()

func _shop_row(sheet: Control,i: int,id: String,copy: String,desc: String) -> void:
	var y := 251+i*107
	_panel(sheet,Rect2(28,y,334,100),SHEET,LINE,9)
	_label(sheet,copy,Rect2(39,y+6,309,27),18)
	_label(sheet,desc,Rect2(40,y+31,309,23),13,MUTED,false)
	var why: String = state.requirement(id)
	var b := _button(sheet,"Comprar  $%s" % _num(state.price(id)) if why.is_empty() else why,Rect2(39,y+57,311,35),_buy.bind(id),why.is_empty(),14)
	b.disabled = not why.is_empty()

func _project_row(sheet: Control,i: int,id: String) -> void:
	var y := 249+i*140
	_panel(sheet,Rect2(28,y,334,132),SHEET,LINE,9)
	_label(sheet,Project.title(id),Rect2(40,y+7,307,23),16)
	var effect := _label(sheet,Project.description(id),Rect2(40,y+30,305,31),11,MUTED,false)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_materials(sheet,Project.needs(id),Vector2(40,y+61),31)
	var possible := Project.can_install(id,state)
	var b := _button(sheet,"Instalar $"+_num(Project.price(id)) if not state.projects[id] else "Instalado",Rect2(40,y+93,309,33),_install.bind(id),possible,13)
	b.disabled = not possible

func _install(id: String) -> void:
	if state.install_project(id):
		_save()
	shop()

func _buy(id: String) -> void:
	var starter := id=="boots" and state.intro_step<Yard.Intro.DONE
	if state.buy(id):
		_save()
		if starter:
			_close()
			receipt_text = "Botas equipadas"
			receipt_time = 2.2
			return
	shop()

func machine_menu() -> void:
	var sheet := _sheet("machine","Mantenimiento","Integridad %d%%  ·  %.1f kg/s" % [state.integrity,state.throughput()])
	_label(sheet,"%d kg acumulados desde el último desgaste." % state.wear_kg,Rect2(31,225,323,29),15,MUTED,false)
	_repair_card(sheet,"quick","Arreglo rápido",Vector2(29,286))
	_repair_card(sheet,"service","Revisión completa",Vector2(29,466))
	_label(sheet,"Puedes usar las piezas que guardaste en el almacén.",Rect2(31,651,326,31),13,MUTED,false)

func _repair_card(sheet: Control,mode: String,title: String,at: Vector2) -> void:
	var rect := Rect2(at,Vector2(332,163))
	var card := _panel(sheet,rect,SHEET,LINE,12)
	_label(card,title,Rect2(13,10,218,36),18)
	_label(card,"+%d%%" % state.repair_gain(mode),Rect2(236,12,82,32),19,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	var part: int = state.repair_piece()
	var required: Dictionary = {1:1,2:1} if mode=="service" else {maxi(0,part):1}
	_materials(card,required,Vector2(13,49),38)
	var allowed := state.can_repair(mode)
	var button := _button(card,"Reparar" if allowed else ("Sin desgaste" if state.integrity>=100 else "Faltan piezas"),Rect2(13,103,306,44),_repair.bind(mode),allowed,15)
	button.disabled = not allowed

func _repair(mode: String) -> void:
	if state.repair(mode):
		_flush_event()
	machine_menu()

func vending_menu() -> void:
	var sheet := _sheet("vending","Expendedora","Energía %d%%  ·  Caja $%s" % [state.energy,_num(state.cash)])
	_icon(sheet,GLYPHS["drink"],Rect2(44,238,56,56))
	var gain := mini(Yard.DRINK_ENERGY,100-state.energy)
	_label(sheet,"+%d de energía" % gain,Rect2(120,242,235,29),21,YELLOW)
	var copy := "Comprar · $%d" % Yard.DRINK_COST
	if state.energy>=100:
		copy = "Energía al máximo"
	elif state.cash<Yard.DRINK_COST:
		copy = "Faltan $%d" % (Yard.DRINK_COST-state.cash)
	var b := _button(sheet,copy,Rect2(31,348,328,56),_drink,state.can_drink(),17)
	b.disabled = not state.can_drink()
	_label(sheet,"También puedes descansar gratis en la cama.",Rect2(32,434,322,24),13,MUTED)

func _drink() -> void:
	if state.drink():
		_close()
		_flush_event()


func vault_menu() -> void:
	var sheet := _sheet("vault","Caja fuerte","Dinero guardado")
	_icon(sheet,GLYPHS["safe"],Rect2(40,224,55,55))
	_label(sheet,"$%s / $%s" % [_num(state.cash),_num(state.vault_capacity())],Rect2(111,224,239,42),24,YELLOW)
	if state.cash_claim>0:
		_label(sheet,"Por ingresar: $"+_num(state.cash_claim),Rect2(33,320,323,30),17)
		_label(sheet,"El dinero pendiente entra al hacer hueco.",Rect2(33,355,323,28),14,MUTED)
	_label(sheet,"Amplía el patio para guardar más.",Rect2(33,437,323,27),15,MUTED)


func jobs() -> void:
	var sheet := _sheet("jobs","Almacén","Guardado: %d/%d kg" % [state.stored(),state.storage_capacity()])
	var tiles := 0
	for part in range(state.warehouse.size()):
		if state.warehouse[part]<=0:
			continue
		var cell := Vector2(32+(tiles%3)*108,222+floori(tiles/3.0)*62)
		var tile := _panel(sheet,Rect2(cell,Vector2(97,54)),SHEET,LINE,9)
		if not thumbs.has(part):
			thumbs[part] = load("res://assets/parts/thumbs/%02d.png" % part)
		_icon(tile,thumbs[part],Rect2(4,3,47,47))
		_label(tile,"×%d" % state.warehouse[part],Rect2(53,0,43,54),14)
		tiles += 1
		if tiles>=12:
			break
	if tiles==0:
		_label(sheet,"Almacén vacío",Rect2(33,229,310,38),18,MUTED)
	var deposit := _button(sheet,"Guardar lo que llevas",Rect2(30,552,330,47),_stash,false,15)
	deposit.disabled = state.kg()==0
	var withdraw_ := _button(sheet,"Recoger del almacén",Rect2(30,619,330,47),_withdraw,false,15)
	withdraw_.disabled = state.stored()==0 or state.kg()>=state.capacity()

func _stash() -> void:
	state.stash_all()
	_save()
	jobs()
func _withdraw() -> void:
	state.withdraw()
	_save()
	jobs()

func chart() -> void:
	var sheet := _sheet("chart","Dársena","")
	_icon(sheet,GLYPHS["crane"],Rect2(32,169,22,22))
	_label(sheet,("✓  +25%" if state.crane else "%d/4" % state.crew_parts()),Rect2(62,161,125,37),18,YELLOW)
	var map := Chart.new()
	map.position = Vector2(30,209)
	map.size = Vector2(330,485)
	map.mouse_filter = MOUSE_FILTER_IGNORE
	map.yard = state
	sheet.add_child(map)

func _materials(parent: Control, needs: Dictionary, at: Vector2, height: int, alternatives := false) -> void:
	var wide := height >= 60
	var width := 116 if wide else 87
	for part: int in needs:
		var required: int = needs[part]
		var owned: int = mini(required,state.bag[part]+(0 if alternatives else state.warehouse[part]))
		var tile := _panel(parent,Rect2(at,Vector2(width,height)),Color("#33473a"),YELLOW if owned>=required else LINE,8)
		if not thumbs.has(part):
			thumbs[part] = load("res://assets/parts/thumbs/%02d.png" % part)
		_icon(tile,thumbs[part],Rect2(4,1,height-2,height-2))
		_label(tile,"%d/%d" % [owned,required],Rect2(height-2,0,width-height,height),16 if wide else 12,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
		at.x += width+8

func guide() -> void:
	var sheet := _sheet("guide","Ajustes","")
	_button(sheet,"Efectos: "+("No" if state.muted else "Sí"),Rect2(30,240,330,51),_mute)
	_button(sheet,"Música: "+("No" if state.music_muted else "Sí"),Rect2(30,312,330,51),_toggle_music)
	_button(sheet,"Movimiento reducido: "+("Sí" if state.reduced else "No"),Rect2(30,384,330,51),_motion)
	_button(sheet,"Ver guía",Rect2(30,456,330,51),starter_help)
	if not good_save:
		_label(sheet,"No se pudo escribir el guardado.",Rect2(31,528,325,31),14,ALARM)

func starter_help() -> void:
	var sheet := _sheet("how","Tu turno","")
	_label(sheet,"01   Pasa sobre la chatarra",Rect2(31,225,323,31),18)
	_label(sheet,"02   Pisa la placa y espera al cobro",Rect2(31,281,323,31),18)
	_label(sheet,"03   Las primeras botas cuestan $500",Rect2(31,337,323,31),16)
	_label(sheet,"Sin energía, descansa en la cama del cobertizo.",Rect2(31,418,323,31),14,MUTED)

func _toggle_music() -> void:
	state.music_muted = not state.music_muted
	_save()
	guide()

func _mute() -> void:
	state.muted = not state.muted
	_save()
	guide()
func _motion() -> void:
	state.reduced = not state.reduced
	_save()
	guide()

func _label(parent: Control,copy: String,rect: Rect2,n: int,tint: Color=INK,bold := true,alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = copy
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = alignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",BOLD if bold else FACE)
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",tint)
	parent.add_child(l)
	return l

func _look(bg: Color,stroke: Color,r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = stroke
	s.set_corner_radius_all(r)
	s.set_border_width_all(1)
	return s

func _panel(parent: Control,rect: Rect2,bg: Color,stroke: Color,r: int) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",_look(bg,stroke,r))
	parent.add_child(p)
	return p

func _button(parent: Control,copy: String,rect: Rect2,fn: Callable,strong := false,n := 16) -> Button:
	var b := Button.new()
	b.text = copy
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font",BOLD)
	b.add_theme_font_size_override("font_size",n)
	for name_ in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(name_,DARK if strong else INK)
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.add_theme_stylebox_override("normal",_look(YELLOW if strong else SHEET,LINE,8))
	b.add_theme_stylebox_override("hover",_look(Color("#ffed9a") if strong else Color("#3d5745"),YELLOW if strong else LINE,8))
	b.add_theme_stylebox_override("pressed",_look(Color("#eeb853") if strong else COLOR,LINE,8))
	b.add_theme_stylebox_override("disabled",_look(COLOR,LINE,8))
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _num(n: int) -> String:
	var raw := str(n)
	var offset := raw.length()-3
	while offset>0:
		raw = raw.insert(offset,".")
		offset -= 3
	return raw
