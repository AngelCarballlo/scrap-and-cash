extends Control

const Yard := preload("res://scripts/yard.gd")
const Shore := preload("res://scripts/coast.gd")
const Score := preload("res://scripts/coast_score.gd")
const Raids := preload("res://scripts/yard_raids.gd")
const Chart := preload("res://scripts/coast_chart.gd")
const Project := preload("res://scripts/yard_projects.gd")
const World := preload("res://scripts/world.gd")
const Save := preload("res://scripts/local_save.gd")
const FACE := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const BOLD := preload("res://assets/fonts/SpaceGrotesk_700Bold.ttf")
const COLOR := Color("#101d2a")
const SHEET := Color("#203547")
const INK := Color("#fff5dd")
const MUTED := Color("#b5cbd6")
const LINE := Color("#385263")
const YELLOW := Color("#ffc253")
const DARK := Color("#172335")
const ALARM := Color("#ff9a76")
const STICK := Vector2(88,761)
const RIGHT := Rect2(284,724,76,76)
const GLYPHS := {
	"maul":preload("res://assets/ui/maul.svg"),
	"boost":preload("res://assets/ui/boost.svg"),
	"lock":preload("res://assets/ui/lock.svg"),
	"helmet":preload("res://assets/ui/helmet.svg"),
	"light":preload("res://assets/ui/light.svg"),
	"paw":preload("res://assets/ui/paw.svg"),
	"shield":preload("res://assets/ui/shield.svg"),
	"boots":preload("res://assets/ui/boots.svg"),

	"magnet":preload("res://assets/ui/magnet.svg"),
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

var bag_label: Label
var day_label: Label
var route_label: Label
var recipe_part := -1
var recipe_need := 0
var health_label: Label
var energy_label: Label
var shift_icon: TextureRect
var action_icon: TextureRect
var action_panel: Panel
var status_panel: Panel
var status_label: Label
var boost_button: Button
var stick_track: Panel
var stick_thumb: Panel
var control_spread := 0.0
var top: Control
var bottom: Control
var thumbs: Dictionary = {}
var movement := Vector2.ZERO
var joystick_from := Vector2.ZERO
var route := preload("res://scripts/route.gd").new()
var dragged := false
var move_finger := -2
var action_finger := -2
var modal_press := ""
var seen := 0
var saving_timer := 0.0
var good_save := true
var overlay: Control
var overlay_name := ""
var shop_tab := "tool"
var warehouse_deposit := true
var warehouse_page := 0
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
const PAUSE_BACKGROUND := 1
const PAUSE_UNFOCUSED := 2
var pause_reasons := 0
var first_frame := true
var shop_cash_refresh: Array[Callable] = []
var shop_cash_refresh_pending := false
var purchase_pointers := {}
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
	boost_button.position.x = 202+control_spread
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
	cash_bar.color = Color("#60e3bd")
	cash_bar.position = Vector2(9,36)
	cash_bar.size = Vector2(0,2)
	cash_bar.mouse_filter = MOUSE_FILTER_IGNORE
	cash_label.get_parent().add_child(cash_bar)
	bag_label = _meter(Rect2(102,0,80,40),"bag",80)
	energy_label = _meter(Rect2(187,0,62,40),"energy",62)
	health_label = _meter(Rect2(254,0,62,40),"press",62)
	var settings := _button(top,"",Rect2(327,0,50,40),guide)
	settings.name = "YardSettings"
	_icon(settings,GLYPHS["options"],Rect2(14,9,22,22))
	_panel(top,Rect2(12,46,54,30),Color("#102337d6"),Color("#e7e4bf33"),11)
	shift_icon = _icon(top,GLYPHS["day"],Rect2(19,53,16,16))
	day_label = _label(top,"",Rect2(40,47,24,28),12,YELLOW)
	var chart_button := _button(top,"",Rect2(73,46,74,30),chart)
	chart_button.name = "CoastChartButton"
	_icon(chart_button,GLYPHS["chart"],Rect2(8,6,18,18))
	route_label = _label(top,"",Rect2(103,46,36,30),12,YELLOW)
	status_panel = _panel(top,Rect2(155,46,222,30),Color("#102337ea"),Color("#e7e4bf55"),11)
	status_label = _label(status_panel,"",Rect2(31,0,184,30),14,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	stick_track = _panel(bottom,Rect2(41,716,94,94),Color("#10233799"),Color("#fff4d882"),47)
	stick_track.pivot_offset = Vector2(47,47)
	stick_thumb = _panel(bottom,Rect2(STICK-Vector2(20,20),Vector2(40,40)),Color("#ffc253dd"),Color("#fff4d8cb"),20)
	boost_button = _button(bottom,"",Rect2(202,731,62,62),_boost,true,13)
	boost_button.name = "Propulsor"
	boost_button.tooltip_text = "Propulsor · Mayús"
	_icon(boost_button,GLYPHS["boost"],Rect2(14,14,34,34)).modulate = DARK
	action_panel = _panel(bottom,RIGHT,YELLOW,Color("#fff4d8ca"),24)
	action_panel.pivot_offset = RIGHT.size*.5
	action_icon = _icon(action_panel,null,Rect2(19,19,38,38))
	deter_copy = _label(action_panel,"Golpear",Rect2(3,53,70,19),11,DARK,true,HORIZONTAL_ALIGNMENT_CENTER)

	intro_card = _panel(top,Rect2(12,82,366,61),Color("#102337f7"),Color("#e6bc898e"),12)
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
	_night_hud()

	gate_card = _panel(self,Rect2(18,560,354,143),Color("#102337f6"),Color("#e9bd7a"),14)
	gate_card.visible = false
	gate_name = _label(gate_card,"",Rect2(16,8,207,33),22)
	gate_cost = _label(gate_card,"",Rect2(223,10,113,29),18,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	gate_hint = _label(gate_card,"",Rect2(17,44,318,27),14,MUTED,false)
	gate_pay = _button(gate_card,"Abrir zona",Rect2(16,84,322,46),_unlock_gate,true,17)

func _meter(rect: Rect2, kind: String, width: float) -> Label:
	var pill := _panel(top,rect,Color("#101d2af8"),LINE,9)
	var icon := _icon(pill,GLYPHS[kind],Rect2(5,10,19,19))
	icon.modulate = Color({"safe":"#69f7bf","bag":"#ffcb71","energy":"#ffdf55","press":"#8cdeff"}[kind])
	return _label(pill,"",Rect2(26,0,width-27,40),12 if width<70 else 14,INK)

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
	if overlay_name == "" and pause_reasons==0:
		var step := minf(dt,.05)
		if not current_dir.is_zero_approx():
			route.cancel()
		elif not route.path.is_empty():
			current_dir = route.steer(state,step)
		if state.boost_left>0:
			current_dir = state.burst_dir*minf(1.,state.boost_left/maxf(step,.001))
		elif not current_dir.is_zero_approx():
			state.heading = current_dir.normalized()
		var sleeping := state.phase=="night"
		if _story_open():
			_story_frame(dt)
		else:
			state.tick(step*(2 if sleeping and fast_night else 1))
		_flush_event()
		var was_inside := state.indoors
		if sleeping:
			current_dir = Vector2.ZERO
		elif was_inside:
			state.walk_inside(current_dir,step)
			if state.indoors and state.rest_if_ready(step):
				_flush_event()
		else:
			state.walk_and_collect(current_dir,step)
			_flush_event()
			state.unload_if_ready()
			_flush_event()
			if state.phase=="day" and state.at_bed():
				state.enter_cabin()
		if was_inside!=state.indoors:
			_clear_touch()
			if not state.reduced:
				world.modulate.a = .15
				create_tween().tween_property(world,"modulate:a",1.0,.24)
			current_dir = Vector2.ZERO
			_save()
		saving_timer += step
		if saving_timer >= 1.2:
			saving_timer = 0
			_save()
	else:
		current_dir = Vector2.ZERO
		if overlay_name=="shop" and pause_reasons==0:
			if state.tick_relay_at_shop(minf(dt,.05)):
				_flush_event()
				overlay.get_node("Card/ModalKicker").text = _shop_balance_copy()
				shop_cash_refresh_pending = true
			# Never enable a purchase under the finger that pressed it while disabled.
			if shop_cash_refresh_pending and purchase_pointers.is_empty():
				shop_cash_refresh_pending = false
				for refresh: Callable in shop_cash_refresh:
					refresh.call()
	mute_debounce = maxf(0,mute_debounce-dt)
	if overlay_name=="":
		world.update_yard(state,dt,-1 if state.indoors else state.nearest_site(),current_dir)
		world.destination.visible = not route.path.is_empty()
		if world.destination.visible:
			var end := route.path[-1]
			world.destination.position = Vector3(end.x,.144,end.y)+(Yard.Cabin.ORIGIN if state.indoors else Vector3.ZERO)
	cash_visible = move_toward(cash_visible,float(state.cash),maxf(60.0,absf(state.cash-cash_visible)*5.5)*dt)
	if state.reduced:
		cash_visible = float(state.cash)
	receipt_time = maxf(0,receipt_time-dt)
	shift_notice_time = maxf(0,shift_notice_time-dt)
	bag_gain_time = maxf(0,bag_gain_time-dt)
	_hud()
	_update_intro_target()
	if DisplayServer.get_name()!="headless":
		score.advance(_music_cue(),minf(dt,.1),pause_reasons==0 and not state.music_muted)

func _music_cue() -> int:
	return 4 if state.phase=="night" else state.area_at(state.position)

func _flush_event() -> void:
	if state.serial != seen:
		seen = state.serial
		_event()

const TALE := [
	"Al cerrar el taller, el pequeño robot soñó que la lluvia golpeaba el tejado.",
	"Pero no llovía. Alguien tiraba del alambre. Y venía con amigos.",
	"«Mañana arreglo la bobina y compro un perro», se había prometido el robot.",
	"Pero aún faltaba para el alba. Solo quedabas tú. Toca a cada ladrón varias veces."
]
var tale_time := 0.
var narrator: Panel
var line: Label
var chapter: Label
var skip: Button

func _story_open() -> bool:
	return state.phase=="night" and state.day==1 and not state.watch.told

func _end_story() -> void:
	if not _story_open():
		return
	state.watch.told = true
	world.night_view.story = -1.
	narrator.hide()
	skip.hide()
	_save()

func _story_frame(dt: float) -> void:
	tale_time += dt
	if tale_time>=16.:
		_end_story()
		return
	var scene := mini(3,int(tale_time/4.))
	world.night_view.story = tale_time
	line.text = TALE[scene]
	chapter.text = "LA PRIMERA GUARDIA    /    0%d" % (scene+1)
	line.modulate.a = 1. if state.reduced else clampf(minf(fmod(tale_time,4.),4.-fmod(tale_time,4.))*6.,.15,1.)

func _tap_intruder(at: Vector2) -> void:
	var nearest := 36.*maxf(1.,size.x/900.)
	var chosen := -1
	for i in mini(state.watch.enemies.size(),world.night_view.agents.size()):
		if state.watch.enemies[i].state in ["waiting","done"]:
			continue
		var distance: float = at.distance_to(world.night_view.target(i))
		if distance<nearest:
			nearest = distance
			chosen = i
	if state.watch.tap(chosen):
		_play("pick")
		var pos: Vector2 = state.watch.enemies[chosen].at
		if not state.reduced:
			world._chips(Vector3(pos.x,1.,pos.y),4,true)
		var mark := _label(self,"−1",Rect2(at-Vector2(18,44),Vector2(36,25)),20,YELLOW,true,HORIZONTAL_ALIGNMENT_CENTER)
		mark.add_theme_color_override("font_outline_color",COLOR)
		mark.add_theme_constant_override("outline_size",6)
		var fx := mark.create_tween()
		if not state.reduced:
			fx.tween_property(mark,"position:y",mark.position.y-23,.22)
		fx.tween_property(mark,"modulate:a",0.,.16)
		fx.tween_callback(mark.queue_free)

var night_top: Panel
var night_bottom: Panel
var night_title: Label
var night_stats: Label
var night_cash: Label
var night_icon: TextureRect
var night_dog: Label
var wave_bars: Array[Panel] = []
var fast_night := false
var speed_button: Button
var last_bark := 0

func _night_hud() -> void:
	narrator = _panel(self,Rect2(0,0,358,146),Color("#0b182af5"),Color("#826541"),15)
	chapter = _label(narrator,"",Rect2(19,12,315,24),13,YELLOW)
	line = _label(narrator,"",Rect2(19,37,319,96),18,INK,false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skip = _button(self,"Saltar  ›",Rect2(0,0,97,46),_end_story)
	night_top = _panel(self,Rect2(0,0,358,80),Color("#101b32f5"),Color("#48617f"),16)
	_icon(night_top,GLYPHS.night,Rect2(16,14,25,25)).modulate = YELLOW
	night_title = _label(night_top,"",Rect2(51,10,200,31),21)
	night_cash = _label(night_top,"",Rect2(228,10,112,30),18,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		wave_bars.append(_panel(night_top,Rect2(17+110*i,55,104,7),LINE,LINE,3))
	night_bottom = _panel(self,Rect2(0,0,358,84),Color("#101b32f5"),LINE,15)
	night_icon = _icon(night_bottom,GLYPHS.shield,Rect2(15,15,23,23))
	night_icon.modulate = Color("#74e2ce")
	night_dog = _label(night_bottom,"",Rect2(47,10,232,32),16)
	night_stats = _label(night_bottom,"",Rect2(16,43,265,28),13,MUTED)
	speed_button = _button(night_bottom,"1×",Rect2(282,15,60,54),_night_speed,true,18)

func _night_speed() -> void:
	fast_night = not fast_night
	speed_button.text = "2×" if fast_night else "1×"

func _show_watch() -> void:
	var w := state.watch
	night_top.position = Vector2((size.x-358)*.5,maxf(14,top.position.y))
	night_bottom.position = Vector2(night_top.position.x,bottom.position.y+730)
	night_title.text = "Noche %d   ·   %d/3" % [state.day,maxi(1,w.wave)]
	night_cash.text = "$"+_num(state.cash-w.lost)
	night_cash.add_theme_color_override("font_color",ALARM if w.lost>0 else YELLOW)
	for i in 3:
		var style := wave_bars[i].get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = Color("#63e1c0") if i<w.wave-1 else (YELLOW if i==w.wave-1 else LINE)
		style.border_color = style.bg_color
	night_icon.texture = GLYPHS.paw if state.dog else GLYPHS.shield
	night_dog.text = "Tuerca está de ronda" if state.dog else "Toca a los intrusos · −1 PV"
	for e in w.enemies:
		if state.dog and e.state=="inside":
			night_dog.text = "Tuerca va a por ellos"
			break
		if e.state=="breach":
			night_dog.text = "¡Están forzando la malla!"
	if state.day==1:
		night_dog.text = "Toca a los intrusos · −1 PV"
	night_stats.text = "%d frenados   ·   %d brechas   ·   −$%d" % [w.stopped,w.gaps(),w.lost]
	if w.barks!=last_bark:
		last_bark = w.barks
		_play("dog_alert")

func _hud() -> void:
	var night := state.phase=="night"
	top.visible = not night
	bottom.visible = not night
	narrator.visible = _story_open()
	skip.visible = narrator.visible
	narrator.position = Vector2((size.x-358)*.5,bottom.position.y+660)
	skip.position = Vector2(size.x-115,maxf(18.,top.position.y))
	night_top.visible = night and not _story_open()
	night_bottom.visible = night_top.visible
	if night:
		gate_card.hide()
		_show_watch()
		return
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
	var quote: Dictionary = state.nearby_sale_quote() if overlay_name=="" else {}
	var barge_full := state.near_barge_spares() and state.capacity()-state.kg()<Shore.BARGE_SPARES_KG
	var crane_hold: bool = overlay_name=="" and state.crane_repair_hold
	status_panel.visible = crane_hold or state.mass_pending>0 or shift_notice_time>0 or state.cash_claim>0 or barge_full or not quote.is_empty()
	if shift_notice_time>0:
		status_label.text = shift_notice
	elif state.mass_pending>0:
		status_label.text = "%d kg  →  $%s  ·  %d s" % [state.mass_pending,_num(state.money_pending),maxi(1,ceili(state.process_left))]
	elif crane_hold:
		status_label.text = "Venta: sal y vuelve"
	elif barge_full:
		status_label.text = "Haz hueco · 15 kg"
	elif not quote.is_empty() and state.cash_claim==0:
		status_label.text = "Saco: $%s · %d kg" % [_num(quote.total),int(quote.kg)]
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
	boost_button.visible = state.boost>0 and state.phase=="day" and not state.indoors and state.energy>0
	boost_button.disabled = state.boost_wait>0
	boost_button.get_child(0).visible = not boost_button.disabled
	boost_button.text = "%.1f s" % state.boost_wait if boost_button.disabled else ""
	var context := _context()
	var custom := context in ["dismantle","moor","mend","repair"]
	action_panel.visible = GLYPHS.has(context) or custom
	action_icon.texture = GLYPHS.crane if context=="moor" else (GLYPHS.repair if custom else GLYPHS.get(context))
	action_icon.modulate = DARK
	action_icon.position = Vector2(19,11 if custom else 19)
	action_icon.size = Vector2.ONE*38
	deter_copy.visible = custom
	deter_copy.text = {"moor":"Amarrar","repair":"Reparar","dismantle":"Despiece","mend":"Reparar"}.get(context,"")
	action_panel.tooltip_text = ""
	var style := action_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = YELLOW
	if context=="mend":
		status_panel.show()
		status_label.text = "Tramo %d · 1 cable + 1 tubo" % (state.nearby_panel()+1)
		style.bg_color = YELLOW if state.can_mend() else MUTED
	if context=="wreck":
		var index := state.nearby_wreck()
		var level: int = Yard.Wrecks.LEVEL[index]
		var ready := state.maul>=level
		action_panel.visible = true
		action_icon.texture = GLYPHS["maul" if ready else "lock"]
		action_icon.position = Vector2(21,10)
		action_icon.size = Vector2(34,34)
		deter_copy.visible = true
		deter_copy.text = "Despejar" if ready else "Nivel %d" % level
		style.bg_color = Color(Yard.Wrecks.COLORS[level]) if ready else ALARM
		status_panel.show()
		status_label.text = Yard.Wrecks.NAMES[level] if ready else "Necesitas maza N%d" % level
		action_panel.tooltip_text = "Despejar · Espacio" if ready else "Compra la herramienta en Equipo"
	if context=="magnet":
		action_icon.position = Vector2(20,10)
		action_icon.size = Vector2(36,36)
		deter_copy.visible = true
		deter_copy.text = "Imán" if state.magnet_cooldown<=0 else ("Atrayendo" if state.magnet_time>0 else "%.1f s" % state.magnet_cooldown)
		style.bg_color = Color("#67f1db") if state.magnet_time>0 else (Color("#859fb5") if state.magnet_cooldown>0 else YELLOW)
		action_panel.tooltip_text = "Atraer piezas cercanas · Espacio"
	var center := joystick_from-bottom.position if move_finger!=-2 else STICK-Vector2(control_spread,0)
	stick_track.position = center-Vector2(47,47)
	stick_thumb.position = center-Vector2(20,20)+movement*27

func _hud_gate() -> void:
	gate_card.visible = overlay_name=="" and state.phase=="day" and state.energy>0 and state.at_gate()
	if not gate_card.visible:
		return
	var edge: Vector2 = world.cam.unproject_position(Vector3(0,.5,state.gate_z()))
	var left := clampf(edge.x-177,18,maxf(18,size.x-372))
	var top_y := clampf(edge.y-156,top.position.y+158*top.scale.y,maxf(top.position.y+158*top.scale.y,size.y-254))
	gate_card.position = Vector2(left,top_y)
	gate_name.text = Yard.AREAS[state.zone+1]
	gate_cost.text = "$"+_num(state.price("zone"))
	var requirement := state.requirement("zone")
	gate_hint.text = "Listo para abrir" if requirement.is_empty() else requirement
	# Re-enabling a disabled button under a held finger can treat release as a tap.
	gate_pay.disabled = not requirement.is_empty() or (gate_pay.disabled and not purchase_pointers.is_empty())

func _unlock_gate() -> void:
	if state.buy("zone"):
		_flush_event()
		_hud_gate()

func _hud_guide(night: bool) -> void:
	if state.indoors:
		status_panel.hide()
		intro_card.visible = overlay_name==""
		intro_meter.hide()
		intro_icon.texture = BED_ART
		intro_title.text = "Cabaña del desguace"
		intro_line.text = "Cama a la izquierda  ·  Salida por abajo"
		if state.at_bed():
			intro_line.text = "Descansando…" if state.can_close() else ("Esperando a la prensa…" if state.mass_pending>0 else "Aún quedan %d kg para cerrar el turno." % maxi(0,state.close_quota()-state.day_mass))
		return
	var tired := state.energy<=0 and not night
	intro_card.visible = not night and (tired or state.intro_step<Yard.Intro.DONE) and overlay_name==""
	intro_meter.visible = not tired and state.intro_step==Yard.Intro.BOOTS
	intro_meter.size.x = minf(341,float(state.cash)/Yard.INTRO_GOAL*341.0)
	if tired:
		intro_icon.texture = BED_ART
		intro_title.text = "Sin energía"
		intro_line.text = "Cama o expendedora · $45 por +35 de energía" if state.vending and state.cash>=Yard.DRINK_COST else "Sigue la flecha hasta la cama del cobertizo."
		if state.kg()>0:
			intro_icon.texture = GLYPHS.press
			intro_line.text = "Aún puedes vender lo que llevas en el saco."
		elif state.mass_pending>0:
			intro_line.text = "La prensa sigue procesando tu última carga."
		return
	match state.intro_step:
		Yard.Intro.PICK:
			intro_icon.texture = INTRO_PART
			intro_title.text = "1/3  Recoge chatarra"
			intro_line.text = "Acércate o pulsa el imán para atraer piezas."
		Yard.Intro.SELL:
			intro_icon.texture = GLYPHS["press"]
			if state.mass_pending > 0:
				intro_title.text = "2/3  Procesando tu carga"
				intro_line.text = "Puedes seguir recogiendo mientras tanto." if state.kg()<state.capacity() else "La prensa sigue procesando tu tanda."
			elif state.kg()==0:
				intro_icon.texture = INTRO_PART
				intro_title.text = "2/3  Recoge otra carga"
				intro_line.text = "Recoge piezas antes de volver a la prensa."
			else:
				intro_title.text = "2/3  Vende tu primera carga"
				intro_line.text = "Pisa la placa de la prensa."
		Yard.Intro.BOOTS:
			intro_icon.texture = BOOT_ART
			intro_title.text = "3/3  Compra las botas" if state.cash>=Yard.INTRO_GOAL else "3/3  Consigue $500"
			if state.cash>=Yard.INTRO_GOAL:
				intro_line.text = "Puesto de mejoras  ·  +29% de velocidad"
			elif state.boots_funded_by_sale():
				intro_line.text = "Este cobro paga las botas." if state.mass_pending>0 else "Vende tu carga · Ya alcanza para las botas."
			else:
				var next := "Recoge otra carga"
				if state.kg()>=state.capacity()-1:
					next = "Vende tu carga" if state.mass_pending==0 else "Espera a que termine la prensa"
				intro_line.text = "%s  ·  $%s / $500" % [next,_num(state.cash)]

func _update_intro_target() -> void:
	intro_pointer.visible = false
	if state.indoors:
		return
	if not intro_card.visible or state.phase=="night":
		return
	var target := Vector2.ZERO
	intro_pointer.modulate = YELLOW
	if state.energy<=0 and state.kg()>0:
		target = Yard.SCALE
		if state.relay_open() and state.position.distance_squared_to(Shore.RELAY)<state.position.distance_squared_to(target):
			target = Shore.RELAY
		if state.crane and state.position.distance_squared_to(Shore.CRANE)<state.position.distance_squared_to(target):
			target = Shore.CRANE
	elif state.energy<=0:
		var usable := state.vending and state.cash>=Yard.DRINK_COST
		target = Yard.VEND if usable and state.position.distance_squared_to(Yard.VEND)<state.position.distance_squared_to(Yard.REST) else Yard.REST
	elif state.intro_step == Yard.Intro.BOOTS and state.cash>=Yard.INTRO_GOAL:
		target = Yard.SHOP
	elif state.mass_pending>0 and state.boots_funded_by_sale():
		return
	elif state.mass_pending==0 and state.kg()>0 and (state.intro_step == Yard.Intro.SELL or (state.intro_step == Yard.Intro.BOOTS and (state.kg()>=state.capacity()-1 or state.boots_funded_by_sale()))):
		target = Yard.SCALE
	else:
		var site := -1
		var distance := INF
		for i in range(state.sites.size()):
			if not state.can_work(i,false):
				continue
			var distance_: float = state.position.distance_squared_to(state.piece_at(i))
			if distance_ < distance:
				distance = distance_
				site = i
		if site<0 and (state.mass_pending>0 or state.kg()==0):
			return # No useful collecting or unloading target this frame.
		target = Yard.SCALE if site<0 else state.piece_at(site)
	var screen_at: Vector2 = world.cam.unproject_position(Vector3(target.x,.3,target.y))
	var bounded := Vector2(clampf(screen_at.x,22.0,size.x-24.0),clampf(screen_at.y,top.position.y+157.0*top.scale.y,size.y-135.0))
	intro_pointer.position = bounded-Vector2(13,25)
	intro_pointer.rotation = (screen_at-bounded).angle()+PI*.5 if bounded.distance_squared_to(screen_at)>9 else PI
	intro_pointer.visible = true

func _context() -> String:
	if state.indoors:
		return ""
	if state.phase=="night":
		return ""
	if state.nearby_panel()>=0:
		return "mend"
	if state.near_vending():
		return "drink"
	if state.energy<=0:
		return ""
	if state.position.distance_squared_to(Yard.VAULT)<.82*.82:
		return "safe"
	if state.at_barge_moor():
		return "moor"
	if state.near(Shore.CRANE) and state.zone==3:
		return "crane"
	if state.at_service():
		return "repair"
	if state.at_dismantle():
		return "dismantle"
	if state.near(Yard.SHOP):
		return "shop"
	if state.near(Yard.STASH) or state.at_dispatch():
		return "jobs"
	if state.nearby_wreck()>=0:
		return "wreck"
	return "magnet" if state.kg()<state.capacity() else ""

func _boost() -> void:
	if overlay_name=="" and pause_reasons==0 and state.propel():
		route.cancel()
		_play("upgrade")

func _input(e: InputEvent) -> void:
	if state.phase=="night":
		if _story_open():
			if e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
				_end_story()
				get_viewport().set_input_as_handled()
			return
		if pause_reasons==0 and e.is_pressed() and (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION)):
			if not speed_button.get_global_rect().has_point(e.position):
				_tap_intruder(e.position)
				get_viewport().set_input_as_handled()
		return
	if pause_reasons!=0:
		get_viewport().set_input_as_handled()
		return
	var pointer := -2
	if e is InputEventScreenTouch:
		pointer = e.index
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		pointer = -1
	if pointer!=-2:
		if e.is_pressed() and not e.is_canceled():
			purchase_pointers[pointer] = true
		else:
			purchase_pointers.erase(pointer)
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
	elif e is InputEventKey and e.keycode==KEY_SHIFT and e.pressed and not e.echo:
		_boost()
	elif e is InputEventKey and e.physical_keycode==KEY_SPACE and e.pressed and not e.echo:
		_start_action()

func _begin_touch(at: Vector2,finger: int) -> void:
	if boost_button.visible and boost_button.get_global_rect().has_point(at):
		_boost()
		get_viewport().set_input_as_handled()
		return
	if action_panel.visible and action_panel.get_global_rect().has_point(at) and action_finger==-2:
		action_finger = finger
		var context := _context()
		modal_press = context
		get_viewport().set_input_as_handled()
	elif move_finger==-2:
		for control in [top,bottom,gate_card]:
			for child in control.get_children():
				if child is Button and child.is_visible_in_tree() and child.get_global_rect().has_point(at):
					return
		route.cancel()
		move_finger = finger
		joystick_from = at
		dragged = false
		get_viewport().set_input_as_handled()

func _walk_to(at: Vector2) -> void:
	var pixel := (at-world.global_position)*Vector2(world.viewport.size)/world.size
	var origin: Vector3 = world.cam.project_ray_origin(pixel)
	var direction: Vector3 = world.cam.project_ray_normal(pixel)
	var hit: Variant = Plane(Vector3.UP,0).intersects_ray(origin,direction)
	if hit is Vector3:
		var point: Vector3 = hit
		if state.indoors:
			point -= Yard.Cabin.ORIGIN
		route.plan(state,Vector2(point.x,point.z))

func _end_touch(finger: int,at: Vector2,canceled := false) -> void:
	if finger == move_finger:
		if not canceled and not dragged and joystick_from.distance_to(at)<9.:
			_walk_to(at)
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
	if not dragged and at.distance_to(joystick_from)<8.:
		return
	dragged = true
	var direction := (at-joystick_from)/39.0
	movement = Vector2.ZERO if direction.length()<.10 else direction.limit_length(1.0)

func _start_action() -> void:
	match _context():
		"wreck":
			route.cancel()
			if state.dismantle_wreck():
				_flush_event()
			else:
				receipt_text = "Tienda · Equipo"
				receipt_time = 1.6
		"magnet": state.pulse_magnet()
		"crane":
			if state.crane:
				crane_return()
			elif not state.start_crane():
				chart()
		"repair": machine_menu()
		"dismantle": dismantle_menu()
		"moor": moor_menu()
		"drink": vending_menu()
		"safe": vault_menu()
		"shop": shop()
		"jobs":
			warehouse_deposit = state.kg()>0 or state.at_dispatch()
			warehouse_page = 0
			jobs()
		"mend": _mend(state.nearby_panel())

func _event() -> void:
	world.event(state)
	_save()
	match state.state_event:
		"cleared":
			receipt_text = "Paso abierto"
			receipt_time = 1.35
			_play("heavy_pick")
		"picked":
			if recipe_part>=0 and state.event_part==recipe_part and state.bag[recipe_part]+state.warehouse[recipe_part]>=recipe_need:
				recipe_part = -1
				recipe_need = 0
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
		"worker_freight":
			shift_notice = "%s · Almacén" % Yard.PARTS[state.event_value][0]
			shift_notice_time = 3.2
			if recipe_part==state.event_value and state.bag[recipe_part]+state.warehouse[recipe_part]>=recipe_need:
				recipe_part = -1
				recipe_need = 0
		"barge_recovered":
			receipt_text = "1 placa · 1 compresor"
			receipt_time = 2.2
			_play("pick")
		"mended":
			receipt_text = "Malla reparada"
			receipt_time = 1.7
			_play("upgrade")
		"closed":
			last_bark = 0
			if _story_open():
				_story_frame(0.)
			fast_night = false
			speed_button.text = "1×"
			if state.dog:
				_play("dog_alert")
		"dawn":
			shift_notice = "%d frenados · −$%d" % [state.last_shift.repelled,state.event_value]
			shift_notice_time = 4.5
			receipt_time = 0.
		"service_jig":
			receipt_text = "Guía instalada"
			receipt_time = 1.8
			_play("upgrade")
		"crane": _play("upgrade")
		"upgrade": _play("upgrade")
		"gate":
			receipt_text = Yard.AREAS[state.zone]+" abierto"
			receipt_time = 1.8
			_play("gate")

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
	var previous := pause_reasons
	match what:
		NOTIFICATION_APPLICATION_PAUSED: pause_reasons |= PAUSE_BACKGROUND
		NOTIFICATION_APPLICATION_RESUMED: pause_reasons &= ~PAUSE_BACKGROUND
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: pause_reasons |= PAUSE_UNFOCUSED
		NOTIFICATION_WM_WINDOW_FOCUS_IN: pause_reasons &= ~PAUSE_UNFOCUSED
		_: return
	if previous==0 and pause_reasons!=0:
		purchase_pointers.clear()
		_clear_touch()
		if not first_frame:
			audio.stop()
			_save()

func _clear_touch() -> void:
	route.cancel()
	move_finger = -2
	action_finger = -2
	modal_press = ""
	movement = Vector2.ZERO

func _sheet(name_: String,title: String,kicker: String) -> Control:
	_close()
	overlay_name = name_
	world.set_menu_open(true)
	overlay = Control.new()
	add_child(overlay)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color("#08111ecf")
	overlay.add_child(shade)
	var card := Control.new()
	card.name = "Card"
	overlay.add_child(card)
	_panel(card,Rect2(14,101,362,706),COLOR,LINE,13).name = "ModalPanel"
	var symbol: String = {"shop":"shop","jobs":"jobs","guide":"options","chart":"chart","vault":"safe","machine":"press","vending":"drink","moor":"crane","crane_return":"crane","how":"chart"}.get(name_,"repair")
	_panel(card,Rect2(29,120,40,40),Color("#354134"),Color("#7e7042"),10)
	_icon(card,GLYPHS[symbol],Rect2(37,128,24,24)).modulate = YELLOW
	_label(card,title,Rect2(79,119,220,43),26).name = "ModalTitle"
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
		available = close.position.x-title.position.x-9
		title.size.x = available
		var point := 26 if key=="ModalTitle" else 14
		var font := title.get_theme_font("font")
		while point>12 and font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>available:
			point -= 1
		title.add_theme_font_size_override("font_size",point)

func _close() -> void:
	overlay_name = ""
	shop_cash_refresh_pending = false
	shop_cash_refresh.clear()
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		world.set_menu_open(false)
		overlay = null
	_clear_touch()
	state.reset_work()

func _shop_balance_copy() -> String:
	if state.batch_port==Yard.Port.RELAY and state.mass_pending>0:
		return "Caja $%s · Cobro pendiente $%s" % [_num(state.cash),_num(state.money_pending)]
	if state.cash_claim>0:
		return "Caja $%s · Por ingresar $%s" % [_num(state.cash),_num(state.cash_claim)]
	return "Caja disponible: $"+_num(state.cash)

func shop(starter_boots_paid := false) -> void:
	var balance := "Botas equipadas · Caja $"+_num(state.cash) if starter_boots_paid else _shop_balance_copy()
	var sheet := _sheet("shop","Puesto de mejoras",balance)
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
	var tabs := ["tool","plant","security","yard"]
	var tab_labels := ["Equipo","Planta","Guardia","Patio"]
	if state.zone==3:
		tabs.append("projects")
		tab_labels.append("Obras")
	var tab_w := 325.0/tabs.size()
	for i in range(tabs.size()):
		var active: bool = shop_tab==tabs[i]
		var tab := _button(sheet,tab_labels[i],Rect2(29+i*tab_w,198,tab_w-4,38),_shop_page.bind(tabs[i]),active,13 if tabs.size()==6 else 14)
		if active:
			_panel(tab,Rect2(9,33,tab_w-22,2),DARK,DARK,1)
	match shop_tab:
		"security": _watch_shop(sheet)
		"plant":
			_shop_row(sheet,1,"pack","Saco de %d kg" % Yard.PACKS[mini(3,state.pack+1)],"Transporta más por viaje.")
			_shop_row(sheet,2,"efficiency","Correas eficientes","Usa menos energía con las mismas piezas.")
			_shop_row(sheet,0,"belt","Cinta de la prensa","Procesa más rápido y mejora el valor.")
		"yard":
			_panel(sheet,Rect2(28,251,334,100),SHEET,LINE,9)
			_icon(sheet,GLYPHS.paw,Rect2(41,267,32,32)).modulate = YELLOW
			_label(sheet,"Tuerca",Rect2(83,262,220,35),20)
			_label(sheet,"Vigila el patio mientras duermes." if state.dog else "Disponible en Guardia desde el día 2.",Rect2(41,305,300,28),14,MUTED)
			_shop_row(sheet,1,"worker","Ayudante","Lleva chatarra ligera al almacén de día.")
			_shop_row(sheet,2,"vending","Expendedora","Compra energía sin cerrar turno.")
			if state.workers>0:
				_crew_order_row(sheet)
			if state.workers==2:
				_crew_order_row(sheet,true)
		"projects":
			for i in range(Project.IDS.size()):
				_project_row(sheet,i,Project.IDS[i])
		_:
			var m := mini(3,state.tool+1)
			var h := mini(3,state.maul+1)
			var b := mini(3,state.boots+1)
			var d := mini(3,state.boost+1)
			_shop_row(sheet,0,"tool",Yard.TOOLS[m],"Radio %.1f m  ·  %d s de recarga  ·  +%d kg" % [Yard.TOOL_REACH[m]+2.15,6-m,Yard.TOOL_LOAD[m]])
			_shop_row(sheet,1,"maul","Maza N%d" % h,["","Rompe palés y despeja vías.","Rompe palés y rejas oxidadas.","Rompe palés, rejas y bloques de motor."][h])
			_shop_row(sheet,2,"boots","Botas N%d" % b,"Velocidad sin carga  ·  %.2f m/s" % (5.47+.68*(b-1)))
			_shop_row(sheet,3,"boost","Propulsor N%d" % d,"Impulso de %.1f m  ·  %d s de recarga" % [(.2+.05*d)*(10+2*d),6-d])
			_tool_progress(sheet)

var chosen_post := 0
var chosen_panel := 1

func _select_post(i: int) -> void:
	chosen_post = i
	shop()

func _select_panel(i: int) -> void:
	chosen_panel = i
	shop()

func _install_watch(kind: int) -> void:
	if state.install(chosen_post,kind):
		_flush_event()
		shop()

func _mend(i: int) -> void:
	if state.mend(i):
		_flush_event()
		if overlay_name=="shop":
			shop()
	else:
		receipt_text = "Falta 1 cable o 1 tubo"
		receipt_time = 1.8

func _rewire() -> void:
	if state.rewire():
		_flush_event()
		_save()
		shop()

func _watch_shop(sheet: Control) -> void:
	var w := state.watch
	_label(sheet,"Puestos de guardia",Rect2(30,249,324,30),19)
	_label(sheet,"Primera noche a mano · Abre al amanecer" if state.day==1 else "Elige un puesto para preparar la noche.",Rect2(31,278,330,24),13,MUTED,false)
	for i in range(5):
		var x := 30+67*i
		var btn := _button(sheet,Raids.SITES[i],Rect2(x,312,63,44),_select_post.bind(i),chosen_post==i,13)
		var color := Color(Raids.TINT[w.towers[i]])
		_panel(btn,Rect2(8,37,47,3),color,color,1)
	var installed := w.towers[chosen_post]
	if chosen_post==0:
		_panel(sheet,Rect2(30,366,330,81),SHEET,LINE,9)
		_icon(sheet,GLYPHS.energy,Rect2(41,380,22,22)).modulate = YELLOW
		_label(sheet,"Bobina activa" if installed else "Bobina averiada",Rect2(72,378,172,26),16)
		_label(sheet,"Protege la caja" if installed else "Cable %d/2  ·  Tubo %d/1" % [state.bag[1]+state.warehouse[1],state.bag[2]+state.warehouse[2]],Rect2(43,410,193,23),13,MUTED)
		var repair := _button(sheet,"Lista" if installed else "Reparar",Rect2(249,383,101,46),_rewire,true,14)
		repair.disabled = not state.can_rewire()
		_panel(sheet,Rect2(30,455,330,81),SHEET,LINE,9)
		_icon(sheet,GLYPHS.paw,Rect2(41,469,22,22)).modulate = Color("#74e2ce")
		_label(sheet,"Tuerca",Rect2(72,467,160,26),16)
		_label(sheet,"Persigue a los intrusos",Rect2(43,499,200,23),13,MUTED)
		var hire := _button(sheet,"En casa" if state.dog else "$280",Rect2(249,472,101,46),_buy.bind("dog"),true,14)
		_watch_shop_cash(func():
			hire.disabled = state.energy<=0 or not state.requirement("dog").is_empty()
			_skin_button(hire,not hire.disabled))
	for kind in range(1,4) if chosen_post else []:
		var y: int = 366+(kind-1)*60
		var tint := Color(Raids.TINT[kind])
		_panel(sheet,Rect2(30,y,330,55),SHEET,LINE,9)
		_icon(sheet,GLYPHS[["","energy","light","deter"][kind]],Rect2(40,y+14,24,24)).modulate = tint
		_label(sheet,Raids.TYPES[kind],Rect2(74,y+3,182,24),15,tint)
		_label(sheet,["","Descarga individual","Ralentiza a los intrusos","Pulso de área"][kind],Rect2(74,y+25,184,22),12,INK,false)
		var price: int = Raids.COST[kind]
		var copy: String = "Instalada" if installed==kind else ("Ocupado" if installed else "$%d" % price)
		var order := _button(sheet,copy,Rect2(263,y+6,89,43),_install_watch.bind(kind),false,13)
		_watch_shop_cash(func():
			order.disabled = state.day<2 or installed!=0 or state.cash<price
			_skin_button(order,not order.disabled))
	_label(sheet,"Malla del perímetro",Rect2(30,552,211,28),18)
	_label(sheet,"%d brechas" % w.gaps(),Rect2(241,552,116,28),14,ALARM if w.gaps() else YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Raids.PORTS.size():
		var hp := w.panels[i]
		var color := ALARM if hp==0 else (YELLOW if hp<3 else Color("#55d8bb"))
		var btn := _button(sheet,str(i+1),Rect2(30+i*47,590,44,45),_select_panel.bind(i),chosen_panel==i,15)
		_panel(btn,Rect2(8,38,28,4),color,color,2)
	_label(sheet,"%s   ·   %d/3" % [Raids.NAMES[chosen_panel],w.panels[chosen_panel]],Rect2(31,645,330,27),16)
	var materials := "Cable %d/1    ·    Tubo %d/1" % [state.bag[1]+state.warehouse[1],state.bag[2]+state.warehouse[2]]
	_label(sheet,materials,Rect2(31,675,330,23),14,MUTED)
	var full := w.panels[chosen_panel]==3
	var fix := _button(sheet,"Tramo intacto" if full else "Reparar tramo %d" % (chosen_panel+1),Rect2(30,712,329,46),_mend.bind(chosen_panel),true)
	fix.disabled = full or not state.can_mend()
	_label(sheet,"Usa material del almacén o del saco.",Rect2(31,762,330,26),13,MUTED,false)

func _crew_order_row(sheet: Control, second := false) -> void:
	var card := _panel(sheet,Rect2(28,684 if second else 572,334,100),SHEET,LINE,9)
	var focus: int = state.second_focus if second else state.worker_focus
	var can_request_order: bool = state.workshop_order_open()
	var show_order := can_request_order or focus==Yard.WORKER_ORDER
	var order := "Ayudante · recogida"
	if second:
		order = "Ayudante 2 · Apoyo (8,5 s)"
	elif state.workers==2:
		order = "Ayudante 1 · recogida"
	if focus==Yard.WORKER_KIT:
		var pieces := int(state.warehouse[1]>0)+int(state.warehouse[2]>0)
		order = "Kit de revisión · %d/2" % pieces if pieces<2 else "Kit de revisión · listo"
	elif focus==Yard.WORKER_ORDER:
		if state.workshop_order_done:
			order = "Pedido entregado"
		else:
			var missing: Dictionary = state.workshop_order_missing()
			order = "Pedido · %d/3 · $%d" % [3-int(missing.get(1,0))-int(missing.get(2,0)),Yard.WORKSHOP_REWARD]
	if state.worker_has_freight(second):
		order = ("Ayudante %d · " % (2 if second else 1) if state.workers==2 else "Ayudante · ")+Yard.PARTS[state.worker_freight][0]
	var options: Array = Yard.SECOND_FOCUS if second else Yard.WORKER_FOCUS
	var labels := ["Apoyo","Kit","Pedido"] if second else ["Variada","Cables","Tubos","Kit","Pedido"]
	_label(card,order,Rect2(11,7,310,31),18)
	var count: int = options.size() if show_order else options.size()-1
	var spacing := 316.0/count
	for i in range(count):
		var part: int = options[i]
		var copy: String = labels[i]
		var active: bool = focus==part
		var b := _button(card,copy,Rect2(11+i*spacing,47,spacing-4,43),_assign_crew.bind(part,second),active,13 if count>4 else 14)
		if second:
			b.name = "SecondWorkerOrder" if part==Yard.WORKER_ORDER else ("SecondWorkerKit" if part==Yard.WORKER_KIT else "SecondWorkerSupport")
		b.disabled = not state.can_assign_worker(part,second)
		if part==Yard.WORKER_ORDER and can_request_order:
			b.tooltip_text = "Reúne 2 cables y 1 tubo · $%d al entregar" % Yard.WORKSHOP_REWARD
		elif second and part==Yard.WORKER_SUPPORT:
			b.tooltip_text = "Acelera al ayudante 1 sin cambiar su tarea"
		b.accessibility_name = "%s%s%s%s" % ["Ayudante 2 · " if second else "",copy," · asignado" if active else "",
			" · "+b.tooltip_text if not b.tooltip_text.is_empty() else ""]

func _assign_crew(part: int, second := false) -> void:
	if state.set_worker_focus(part,second):
		_save()
		shop()

func _shop_page(tab: String) -> void:
	shop_tab = tab
	shop()

func _tool_progress(sheet: Control) -> void:
	_label(sheet,"Atajos abiertos",Rect2(31,684,200,23),14)
	var total := 0
	for i in Yard.Wrecks.CENTERS.size():
		total += int(not state.blocked(i))
	_label(sheet,"%d / %d" % [total,Yard.Wrecks.CENTERS.size()],Rect2(267,684,90,23),14,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	for level in range(1,4):
		var x := 29+(level-1)*112
		var tint := Color(Yard.Wrecks.COLORS[level])
		var panel := _panel(sheet,Rect2(x,712,108,49),SHEET,tint if state.maul>=level else LINE,8)
		_label(panel,"N%d  %s" % [level,"✓" if state.maul>=level else ""],Rect2(8,3,95,20),13,tint)
		_label(panel,["","Palés","Rejas","Motores"][level],Rect2(8,23,95,20),13)
	_label(sheet,"Cada nivel abre también los pasos anteriores.",Rect2(30,766,330,25),13,MUTED,false)

func _shop_row(sheet: Control,i: int,id: String,copy: String,desc: String) -> void:
	var y := 251+i*107
	_panel(sheet,Rect2(28,y,334,100),SHEET,LINE,9)
	var ranks := {"tool":state.tool,"maul":state.maul,"boost":state.boost,"boots":state.boots}
	var level := mini(3,int(ranks.get(id,0))+1)
	var symbol: String = {"tool":"magnet","maul":"maul","boost":"boost","pack":"bag","boots":"boots","efficiency":"energy","worker":"helmet","dog":"paw","belt":"press","vending":"drink"}.get(id,"deter")
	var tint := Color(Yard.Wrecks.COLORS[level]) if id in ranks else Color("#81e2d4")
	var mark := _icon(sheet,GLYPHS[symbol],Rect2(39,y+7,22,22))
	mark.modulate = Color.WHITE if id=="boots" else tint
	if id in ranks:
		if id=="tool" and state.tool==0:
			mark.name = "PrybarShopHint"
		for slot in 3:
			var filled: bool = slot<ranks[id]
			var edge := tint if slot<=ranks[id] else LINE
			_panel(sheet,Rect2(299+slot*17,y+14,13,7),edge if filled else COLOR,edge,2)
	_label(sheet,copy,Rect2(69,y+5,235,27),16)
	_label(sheet,desc,Rect2(40,y+31,309,23),13,MUTED,false)
	var worker_price: Label
	if id=="worker":
		worker_price = _label(sheet,"",Rect2(247,y+6,91,27),15,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
		worker_price.name = "WorkerPrice"
	var b := _button(sheet,"",Rect2(39,y+57,311,35),_buy.bind(id),false,14)
	_watch_shop_cash(func():
		var why: String = state.requirement(id)
		var price: int = state.price(id)
		b.text = "Comprar  $%s" % _num(price) if why.is_empty() else why
		b.disabled = not why.is_empty()
		_skin_button(b,not b.disabled)
		if worker_price:
			worker_price.visible = b.disabled and price>0
			worker_price.text = "$"+_num(price) if worker_price.visible else ""
	)

func _watch_shop_cash(refresh: Callable) -> void:
	shop_cash_refresh.append(refresh)
	refresh.call()

func _project_row(sheet: Control,i: int,id: String) -> void:
	var y := 249+i*148
	_panel(sheet,Rect2(28,y,334,140),SHEET,LINE,9)
	_label(sheet,Project.title(id),Rect2(40,y+7,307,23),16)
	var effect := _label(sheet,"",Rect2(40,y+30,305,31),11,MUTED,false)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.text = Project.description(id)
	_materials(sheet,Project.needs(id),Vector2(40,y+61),37,false,false,id)
	var b := _button(sheet,"Instalar $"+_num(Project.price(id)) if not state.projects[id] else "Instalado",Rect2(40,y+102,309,33),_install.bind(id),false,13)
	_watch_shop_cash(func():
		b.disabled = not Project.can_install(id,state)
		_skin_button(b,not b.disabled))

func _install(id: String) -> void:
	if state.install_project(id):
		state.settle_cash_claim(false)
		_save()
	shop()

func _buy(id: String) -> void:
	var starter := id=="boots" and state.intro_step<Yard.Intro.DONE
	if state.buy(id):
		# The purchase frees room for money already earned, not for unprocessed loads.
		state.settle_cash_claim(false)
		_save()
		if starter:
			receipt_text = "Pedido en almacén"
			receipt_time = 3.2
			if state.tool==0 and state.requirement("tool").is_empty():
				shop_tab = "tool"
				shop(true)
			else:
				_close()
			return
	shop()

func machine_menu() -> void:
	var sheet := _sheet("machine","Mantenimiento","Integridad %d%%  ·  %.1f kg/s" % [state.integrity,state.throughput()])
	_label(sheet,"%d kg acumulados desde el último desgaste." % state.wear_kg,Rect2(31,225,323,29),15,MUTED,false)
	_repair_card(sheet,"quick","Arreglo con guía" if state.service_jig else "Arreglo rápido",Vector2(29,286))
	_repair_card(sheet,"service","Revisión completa",Vector2(29,466))
	var surplus: Dictionary = state.service_surplus_quote()
	if surplus.is_empty():
		_label(sheet,"Puedes usar las piezas que guardaste en el almacén.",Rect2(31,651,326,31),13,MUTED,false)
	else:
		_label(sheet,"En tu saco: 1 cable y 1 tubo para revisar.",Rect2(31,651,326,31),13,MUTED,false)
		_button(sheet,"A la prensa · %d kg → $%s" % [surplus.kg,_num(surplus.total)],Rect2(30,689,330,49),_feed_service_surplus,true,15).name = "ServiceSellSurplus"

func _feed_service_surplus() -> void:
	if state.feed_service_surplus()>0:
		_close()
		_flush_event()

func _repair_card(sheet: Control,mode: String,title: String,at: Vector2) -> void:
	var rect := Rect2(at,Vector2(332,163))
	var card := _panel(sheet,rect,SHEET,LINE,12)
	_label(card,title,Rect2(13,10,218,36),18)
	var gain := state.repair_gain(mode)
	_label(card,"+%d%%" % gain,Rect2(236,12,82,32),19,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	var part: int = state.repair_piece()
	var required: Dictionary = {1:1,2:1} if mode=="service" else {maxi(0,part):1}
	_materials(card,required,Vector2(13,49),38)
	var allowed := state.can_repair(mode)
	if allowed:
		var rate := "→ %.1f kg/s" % state.throughput(state.integrity+gain)
		var saved: float = state.process_left-state.repair_batch_time(gain)
		var shows_time := saved>=.05
		_label(card,rate,Rect2(199,43 if shows_time else 49,119,29 if shows_time else 38),14,INK,true,HORIZONTAL_ALIGNMENT_RIGHT).name = "RepairRate"+mode.capitalize()
		if shows_time:
			var timing := _label(card,"−%.1f s esta tanda" % saved,Rect2(199,71,119,25),12,INK,true,HORIZONTAL_ALIGNMENT_RIGHT)
			timing.name = "RepairTime"+mode.capitalize()
			timing.clip_text = true
			timing.size = Vector2(119,25)
	var button := _button(card,"Reparar" if allowed else ("Sin desgaste" if state.integrity>=100 else "Faltan piezas"),Rect2(13,103,306,44),_repair.bind(mode),allowed,15)
	button.disabled = not allowed

func _repair(mode: String) -> void:
	if state.repair(mode):
		_flush_event()
	machine_menu()

func dismantle_menu() -> void:
	var motor: Array = Yard.PARTS[6]
	var title := "Motor · $%d valor base · %d de energía" % [motor[2],Yard.DISMANTLE_ENERGY]
	var sheet := _sheet("dismantle","Banco de despiece",title)
	_icon(sheet,preload("res://assets/parts/thumbs/06.png"),Rect2(45,236,64,64))
	_icon(sheet,preload("res://assets/parts/thumbs/01.png"),Rect2(219,244,45,45))
	_icon(sheet,preload("res://assets/parts/thumbs/02.png"),Rect2(277,244,45,45))
	_label(sheet,"→",Rect2(158,240,40,52),23,YELLOW)
	_label(sheet,"Motor · %d kg" % motor[1],Rect2(39,305,147,34),16,INK)
	var retained := int(Yard.PARTS[1][1])+int(Yard.PARTS[2][1])
	_label(sheet,"Cable + tubo · %d kg" % retained,Rect2(196,305,173,34),15,INK)
	_label(sheet,"Las piezas quedan en tu saco.",Rect2(31,362,322,27),15,MUTED,false)
	_label(sheet,"No puedes recuperar el motor.",Rect2(31,396,322,27),15,MUTED,false)
	var allowed: bool = state.can_dismantle_motor()
	var copy := "Desmontar motor" if allowed else ("Lleva un motor" if state.bag[6]==0 else "Necesitas %d de energía" % Yard.DISMANTLE_ENERGY)
	var button := _button(sheet,copy,Rect2(30,462,330,53),_dismantle_motor,allowed,17)
	button.disabled = not allowed

func _dismantle_motor() -> void:
	if state.dismantle_motor():
		_close()
		_flush_event()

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
	if state.last_shift.is_empty():
		_label(sheet,"Amplía el patio para guardar más.",Rect2(33,437,323,27),15,MUTED)
	else:
		var report: Dictionary = state.last_shift
		var ledger := _panel(sheet,Rect2(30,412,330,160),SHEET,LINE,12)
		_label(ledger,"Turno %d" % int(report.shift),Rect2(14,9,306,30),18)
		_label(ledger,"%d kg procesados" % int(report.kg),Rect2(14,51,305,27),15)
		var loss := int(report.stolen)
		_label(ledger,"$%s robados" % _num(loss) if loss>0 else "Caja intacta",Rect2(14,83,305,27),15,ALARM if loss>0 else YELLOW)
		_label(ledger,"Intrusos frenados: %d" % int(report.repelled),Rect2(14,115,305,27),14,MUTED)
		_label(sheet,"Brechas al amanecer   ·   %d" % int(report.get("gaps",0)),Rect2(33,592,321,28),16,MUTED)

func jobs() -> void:
	var dispatch: bool = state.at_dispatch()
	var sheet := _sheet("jobs","Expedición" if dispatch else "Almacén","Saco: %d/%d kg   ·   Guardado: %d/%d kg" % [state.kg(),state.capacity(),state.stored(),state.storage_capacity()])
	if not dispatch:
		_button(sheet,"Guardar una",Rect2(30,199,160,43),_warehouse_mode.bind(true),warehouse_deposit,14)
		_button(sheet,"Retirar una",Rect2(200,199,160,43),_warehouse_mode.bind(false),not warehouse_deposit,14)
	else:
		_label(sheet,"Enviar una pieza",Rect2(30,199,305,43),16,MUTED)
	var parts: Array[int] = []
	for part in range(state.bag.size()):
		# The union keeps tiles from shuffling under a second tap.
		if state.bag[part]>0 or (not dispatch and state.warehouse[part]>0):
			parts.append(part)
	var last_page := maxi(0,ceili(float(parts.size())/6)-1)
	warehouse_page = clampi(warehouse_page,0,last_page)
	var first := 6*warehouse_page
	for slot in range(mini(6,parts.size()-first)):
		var part := parts[first+slot]
		var at := Vector2(30+(slot%2)*170,252+floori(slot/2.0)*62)
		var ready: bool = state.can_move_warehouse_piece(part,warehouse_deposit)
		var tile := _button(sheet,"",Rect2(at,Vector2(160,55)),_warehouse_move.bind(part),false)
		tile.name = "WarehousePart%02d" % part
		tile.disabled = not ready
		if not thumbs.has(part):
			thumbs[part] = load("res://assets/parts/thumbs/%02d.png" % part)
		_icon(tile,thumbs[part],Rect2(3,4,50,47))
		var copy: String = Yard.PARTS[part][0]
		var title := _label(tile,copy,Rect2(54,5,101,24),13,INK if ready else MUTED)
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var amount: int = state.bag[part] if warehouse_deposit else state.warehouse[part]
		_label(tile,"×%d  ·  %d kg/ud" % [amount,Yard.PARTS[part][1]],Rect2(54,31,104,17),11,YELLOW if ready else MUTED)
		tile.accessibility_name = ("%s una unidad de %s. %d disponibles." % ["Guardar" if warehouse_deposit else "Retirar",copy,amount])
	if parts.is_empty():
		_label(sheet,"Saco vacío" if dispatch else "Saco y almacén vacíos",Rect2(33,258,310,38),17,MUTED)
	if last_page>0:
		_button(sheet,"Anterior",Rect2(30,442,124,32),_warehouse_turn.bind(-1),false,13).disabled = warehouse_page==0
		_label(sheet,"%d/%d" % [warehouse_page+1,last_page+1],Rect2(159,442,72,32),13,MUTED,true,HORIZONTAL_ALIGNMENT_CENTER)
		_button(sheet,"Siguiente",Rect2(236,442,124,32),_warehouse_turn.bind(1),false,13).disabled = warehouse_page==last_page
	if dispatch:
		var mass: int = state.dispatch_load_kg()
		var send := _button(sheet,"Enviar al almacén · %d kg" % mass,Rect2(30,552,330,47),_stash,mass>0,15)
		send.disabled = mass==0
		return
	var actions_y := 552
	if state.workshop_order_open():
		var card := _panel(sheet,Rect2(29,477,332,135),SHEET,LINE,12)
		_label(card,"Pedido del taller",Rect2(12,5,305,28),18)
		_materials(card,Yard.WORKSHOP_ORDER,Vector2(12,35),36,false,true)
		if state.workshop_kit_reserved():
			_label(card,"Kit aparte",Rect2(197,35,119,36),12,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
		var ready: bool = state.can_deliver_workshop_order()
		var deliver := _button(card,"Entregar · $%d" % Yard.WORKSHOP_REWARD,Rect2(12,80,308,46),_deliver_workshop_order,ready,16)
		deliver.disabled = not ready
		actions_y = 637
	elif state.workshop_order_done and not state.service_jig:
		var card := _panel(sheet,Rect2(29,477,332,135),SHEET,LINE,12)
		_label(card,"Guía de ajuste",Rect2(12,5,180,28),16)
		_label(card,"+8 por arreglo",Rect2(195,5,122,28),13,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
		_materials(card,Yard.JIG_PARTS,Vector2(12,35),36)
		var gain: int = state.jig_repair_edge()
		_label(card,"Prensa al %d%%" % state.integrity,Rect2(194,32,124,20),12,MUTED,true,HORIZONTAL_ALIGNMENT_RIGHT)
		_label(card,"Sin ventaja aún" if gain==0 else "Ahora: +%d puntos" % gain,Rect2(186,53,132,22),12,INK,true,HORIZONTAL_ALIGNMENT_RIGHT)
		var ready: bool = state.can_fit_service_jig()
		var install := _button(card,"Instalar · $%d" % Yard.JIG_PRICE,Rect2(12,80,308,46),_fit_service_jig,ready,16)
		install.disabled = not ready
		actions_y = 637
	var keep_kit: bool = state.can_keep_review_kit()
	var deposit := _button(sheet,"Guardar lo que llevas",Rect2(30,actions_y,330,47),_stash,false,15)
	deposit.disabled = state.kg()==0
	var withdraw_ := _button(sheet,"Recoger del almacén",Rect2(30,actions_y+(108 if keep_kit else 67),330,47),_withdraw,false,15)
	withdraw_.disabled = state.stored()==0 or state.kg()>=state.capacity()
	if keep_kit:
		var mass: int = state.surplus_load_kg()
		var surplus := _button(sheet,"Retirar sin tocar el kit · %d kg" % mass,Rect2(30,actions_y+54,330,47),_withdraw_surplus,false,15)
		surplus.name = "WithdrawSurplus"
		surplus.tooltip_text = "Deja 1 cable y 1 tubo para reparar"
		surplus.accessibility_name = surplus.text+" · "+surplus.tooltip_text
		surplus.disabled = mass==0


func _warehouse_mode(deposit: bool) -> void:
	warehouse_deposit = deposit
	jobs()

func _warehouse_turn(direction: int) -> void:
	warehouse_page += direction
	jobs()

func _warehouse_move(part: int) -> void:
	if state.move_warehouse_piece(part,warehouse_deposit):
		_save()
		jobs()

func _deliver_workshop_order() -> void:
	if state.deliver_workshop_order():
		_close()
		_flush_event()

func _fit_service_jig() -> void:
	if state.fit_service_jig():
		_close()
		_flush_event()

func _stash() -> void:
	state.stash_all()
	_save()
	jobs()
func _withdraw() -> void:
	state.withdraw()
	_save()
	jobs()

func _withdraw_surplus() -> void:
	if state.withdraw_surplus()>0:
		_save()
	jobs()

func moor_menu() -> void:
	var sheet := _sheet("moor","Amarre","1 ancla del saco")
	_icon(sheet,GLYPHS["crane"],Rect2(34,220,53,53))
	_label(sheet,"Barcaza de recambios",Rect2(105,220,245,29),19)
	_label(sheet,"1 placa + 1 compresor · 15 kg",Rect2(105,253,245,28),14,MUTED)
	var available := state.can_moor_barge()
	var button := _button(sheet,"Amarrar · 1 ancla" if available else "Necesitas un ancla en el saco",
		Rect2(30,320,330,48),_moor_barge,available,15)
	button.disabled = not available

func _moor_barge() -> void:
	if state.moor_barge():
		_close()
		_flush_event()

func crane_return() -> void:
	var sheet := _sheet("crane_return","Vagón de vuelta","Dársena → Muelle")
	_icon(sheet,GLYPHS["crane"],Rect2(35,230,62,62))
	_label(sheet,"Solo con el saco vacío",Rect2(113,233,238,50),16,MUTED)
	var available := state.can_take_crane_return()
	var ride := _button(sheet,"Volver al Muelle" if available else "Saco vacío para subir",
		Rect2(30,320,330,48),_take_crane_return,available)
	ride.disabled = not available

func _take_crane_return() -> void:
	if state.take_crane_return():
		world.snap_camera_next = true
		_close()
		_save()

func chart(part := -1, recipe := "") -> void:
	var from_recipe := not recipe.is_empty()
	if from_recipe:
		recipe_need = int(Project.needs(recipe)[part])
		recipe_part = part if state.bag[part]+state.warehouse[part]<recipe_need else -1
	elif part<0:
		part = recipe_part
	var focused := part>=0
	var title: String = Yard.PARTS[part][0] if focused else "Dársena"
	var sheet := _sheet("chart",title,"")
	if from_recipe:
		var close := sheet.get_node("CloseModal") as Button
		close.pressed.disconnect(_close)
		close.pressed.connect(shop)
	if focused:
		if not from_recipe:
			var general := _button(sheet,"",Rect2(32,157,49,42),_general_chart)
			general.name = "GeneralChart"
			general.tooltip_text = "Volver al plano general"
			general.accessibility_name = general.tooltip_text
			_icon(general,GLYPHS["chart"],Rect2(13,10,23,22))
	else:
		_icon(sheet,GLYPHS["crane"],Rect2(32,169,22,22))
		_label(sheet,("✓  +25%" if state.crane else "%d/4" % state.crew_parts()),Rect2(62,161,125,37),18,YELLOW)
		if state.projects["dispatch"]:
			_icon(sheet,GLYPHS["jobs"],Rect2(191,169,22,22))
			_label(sheet,"Expedición",Rect2(221,162,100,35),14,INK)
	var map := Chart.new()
	map.name = "CoastChart"
	map.position = Vector2(30,209)
	map.size = Vector2(330,485)
	map.mouse_filter = MOUSE_FILTER_IGNORE
	map.yard = state
	map.focus_part = part
	sheet.add_child(map)
	if from_recipe and state.can_dispatch_worker():
		if state.worker_freight>=0:
			var blocker: String = state.freight_problem(state.worker_freight)
			var source: String = state.freight_source_name(state.worker_freight)
			var trip := "%s · %s" % [Yard.PARTS[state.worker_freight][0],source]
			var who := "%d · " % (2 if state.worker_freight_second else 1) if state.workers==2 else ""
			var status := "En espera · falta espacio" if state.freight_waits_for_space(state.worker_freight_second) else (source+" · "+blocker if not blocker.is_empty() else trip)
			_label(sheet,who+status,Rect2(31,695,328,28),15).name = "FreightSource"
			_button(sheet,"Cancelar viaje",Rect2(30,730,330,43),_freight_order.bind(part,recipe,true))
		elif recipe_part==part and not state.projects[recipe] and Yard.FREIGHT_SITE.has(part):
			var blocker: String = state.freight_problem(part)
			var two: bool = state.workers==2
			var quote: String = state.freight_source_name(part)
			_label(sheet,blocker if not blocker.is_empty() else quote+(" · 1 pieza" if two else ""),Rect2(31,695,328,28),16,MUTED if not blocker.is_empty() else INK).name = "FreightSource"
			for i in range(2 if two else 1):
				var role: String = _freight_role(i==1)
				var label := ("Primero · " if i==0 else "Segundo · ")+role if two else "Enviar ayudante · 1 pieza"
				var send := _button(sheet,label,Rect2(30+i*170,730,160 if two else 330,66 if two else 43),_freight_order.bind(part,recipe,false,i==1),true,14 if two else 16)
				send.name = "FreightSecond" if i==1 else "FreightFirst"
				send.accessibility_name = "Enviar al ayudante %d · deja %s" % [i+1,role] if two else label
				send.disabled = not blocker.is_empty()

func _freight_role(second: bool) -> String:
	var focus: int = state.second_focus if second else state.worker_focus
	match focus:
		1: return "Cables"
		2: return "Tubos"
		Yard.WORKER_KIT: return "Kit"
		Yard.WORKER_ORDER: return "Pedido"
		_: return "Apoyo" if second else "Variada"

func _freight_order(part: int,recipe: String,cancel: bool,second := false) -> void:
	var changed: bool = state.cancel_worker_freight() if cancel else state.request_worker_freight(part,second)
	if changed:
		_save()
		chart(part,recipe)

func _general_chart() -> void:
	recipe_part = -1
	recipe_need = 0
	chart()

func _materials(parent: Control, needs: Dictionary, at: Vector2, height: int, alternatives := false, workshop := false, project := "") -> void:
	var wide := height >= 60
	var width := 116 if wide else 87
	for part: int in needs:
		var required: int = needs[part]
		var available: int = state.workshop_order_stock(part) if workshop else state.bag[part]+(0 if alternatives else state.warehouse[part])
		var owned := mini(required,available)
		var rect := Rect2(at,Vector2(width,height))
		var tile: Control
		if project.is_empty():
			tile = _panel(parent,rect,Color("#33473a"),YELLOW if owned>=required else LINE,8)
		else:
			var search := _button(parent,"",rect,chart.bind(part,project))
			search.name = "ProjectMap_%s_%02d" % [project,part]
			search.accessibility_name = "%s: %d de %d. Ver en el plano." % [Yard.PARTS[part][0],owned,required]
			search.tooltip_text = "Ver %s en el plano" % Yard.PARTS[part][0]
			search.add_theme_stylebox_override("normal",_look(Color("#33473a"),YELLOW if owned>=required else LINE,8))
			_icon(search,GLYPHS["chart"],Rect2(width-17,(height-11)*.5,11,11))
			tile = search
		if not thumbs.has(part):
			thumbs[part] = load("res://assets/parts/thumbs/%02d.png" % part)
		_icon(tile,thumbs[part],Rect2(4,1,height-2,height-2))
		_label(tile,"%d/%d" % [owned,required],Rect2(height-2,0,width-height-(13 if not project.is_empty() else 0),height),16 if wide else 12,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
		at.x += width+8

func guide() -> void:
	var sheet := _sheet("guide","Ajustes","")
	_button(sheet,"Efectos: "+("No" if state.muted else "Sí"),Rect2(30,240,330,51),_mute)
	_button(sheet,"Música: "+("No" if state.music_muted else "Sí"),Rect2(30,312,330,51),_toggle_music)
	_button(sheet,"Movimiento reducido: "+("Sí" if state.reduced else "No"),Rect2(30,384,330,51),_motion)
	_button(sheet,"Gráficos: "+("Fluidez" if state.fast_render else "Alta"),Rect2(30,456,330,51),_graphics)
	_button(sheet,"Ver guía",Rect2(30,528,330,51),starter_help)
	if not good_save:
		_label(sheet,"No se pudo escribir el guardado.",Rect2(31,600,325,31),14,ALARM)

func starter_help() -> void:
	var sheet := _sheet("how","Tu turno","")
	_label(sheet,"01   Pasa sobre la chatarra",Rect2(31,225,323,31),18)
	_label(sheet,"02   Pisa la placa y espera al cobro",Rect2(31,281,323,31),18)
	_label(sheet,"03   Las primeras botas cuestan $500",Rect2(31,337,323,31),16)
	_label(sheet,"Sin energía, descansa en la cama del cobertizo.",Rect2(31,390,323,31),13,MUTED)
	_label(sheet,"Guardia: repara la malla antes de dormir.",Rect2(31,416,330,24),13,YELLOW)
	var controls := [
		["chart","Desplazamiento","Toca el suelo o arrastra desde donde quieras."],
		["magnet","Imán · Espacio","Atrae piezas cercanas que quepan en el saco."],
		["maul","Maza · Espacio junto a un bloqueo","Abre atajos permanentes en las zonas nuevas."],
		["boost","Propulsor · Mayús","Avanza de golpe. Combínalo con el imán."]
	]
	for i in controls.size():
		var y := 444+81*i
		_icon(sheet,GLYPHS[controls[i][0]],Rect2(33,y,21,21)).modulate = YELLOW
		_label(sheet,controls[i][1],Rect2(62,y,285,22),15)
		_label(sheet,controls[i][2],Rect2(33,y+25,321,25),13,MUTED,false)

func _graphics() -> void:
	state.fast_render = not state.fast_render
	world.set_fluency(state.fast_render)
	_save()
	guide()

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
	if bg.a>.7 and r<20:
		s.shadow_color = Color("#07132960")
		s.shadow_offset = Vector2(0,3)
		s.shadow_size = 3
	s.bg_color = bg
	s.border_color = stroke
	s.set_corner_radius_all(r)
	s.set_border_width_all(1)
	if bg==YELLOW or bg==SHEET:
		s.border_width_bottom = 3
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
	_skin_button(b,strong)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _skin_button(b: Button,strong: bool) -> void:
	for name_ in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(name_,DARK if strong else INK)
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.add_theme_stylebox_override("normal",_look(YELLOW if strong else SHEET,LINE,8))
	b.add_theme_stylebox_override("hover",_look(Color("#ffed9a") if strong else Color("#315673"),YELLOW if strong else LINE,8))
	b.add_theme_stylebox_override("pressed",_look(Color("#eeb853") if strong else COLOR,LINE,8))
	b.add_theme_stylebox_override("disabled",_look(COLOR,LINE,8))

func _num(n: int) -> String:
	var raw := str(n)
	var offset := raw.length()-3
	while offset>0:
		raw = raw.insert(offset,".")
		offset -= 3
	return raw
