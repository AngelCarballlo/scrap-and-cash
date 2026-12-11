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
	"feed":preload("res://assets/ui/feed.svg"), "shop":preload("res://assets/ui/shop.svg"),
	"jobs":preload("res://assets/ui/jobs.svg"), "visitor":preload("res://assets/ui/visitor.svg"),
	"deter":preload("res://assets/ui/deter.svg"), "day":preload("res://assets/ui/day.svg"),
	"night":preload("res://assets/ui/night.svg"), "options":preload("res://assets/ui/options.svg"),
	"arrow":preload("res://assets/ui/arrow.svg"), "crane":preload("res://assets/ui/crane.svg"),
	"chart":preload("res://assets/ui/chart.svg")
}

var state := Yard.new()
var world: SubViewportContainer
var save_path := "user://scrap-yard-v1.json"
var cash_label: Label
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
var stick_thumb: Panel
var top: Control
var bottom: Control
var thumbs: Dictionary = {}
var movement := Vector2.ZERO
var joystick_from := Vector2.ZERO
var move_finger := -2
var action_finger := -2
var seen := 0
var saving_timer := 0.0
var good_save := true
var overlay: Control
var overlay_name := ""
var shop_tab := "tool"
var audio := AudioStreamPlayer.new()
var score := Score.new()
var mute_debounce := 0.0
var control_pause := false
var first_frame := true
var sounds: Dictionary = {}

func _ready() -> void:
	Save.read(save_path,state)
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
	top.position = Vector2(center-195,maxf(26,safe_top+8))
	bottom.position = Vector2(center-195,size.y-844-maxf(0.0,safe_bottom-16.0))
	if is_instance_valid(overlay):
		overlay.size = size
		overlay.get_node("Shade").size = size
		overlay.get_node("Card").position = (size-Vector2(390,844))*.5

func _build_hud() -> void:
	top = Control.new()
	bottom = Control.new()
	for layer: Control in [top,bottom]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(layer)
	cash_label = _meter(Rect2(12,0,85,40),"cash",85)
	bag_label = _meter(Rect2(102,0,80,40),"bag",80)
	energy_label = _meter(Rect2(187,0,62,40),"energy",62)
	health_label = _meter(Rect2(254,0,62,40),"press",62)
	var machine_hit := _button(top,"",Rect2(254,0,62,40),_touch_health)
	for box: String in ["normal","pressed","hover","focus"]:
		machine_hit.add_theme_stylebox_override(box,StyleBoxEmpty.new())
	var settings := _button(top,"",Rect2(327,0,50,40),guide)
	_icon(settings,GLYPHS["options"],Rect2(14,9,22,22))
	_panel(top,Rect2(12,46,54,30),Color("#21382ed6"),Color("#e7e4bf33"),11)
	shift_icon = _icon(top,GLYPHS["day"],Rect2(19,53,16,16))
	day_label = _label(top,"",Rect2(40,47,24,28),12,YELLOW)
	var chart_button := _button(top,"",Rect2(73,46,74,30),chart)
	_icon(chart_button,GLYPHS["chart"],Rect2(8,6,18,18))
	route_label = _label(top,"",Rect2(103,46,36,30),12,YELLOW)
	status_panel = _panel(top,Rect2(155,46,175,30),Color("#21382eea"),Color("#e7e4bf55"),11)
	status_label = _label(status_panel,"",Rect2(17,0,147,30),14,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	raid_arrow = _icon(status_panel,GLYPHS["arrow"],Rect2(12,6,18,18))
	raid_arrow.pivot_offset = Vector2(9,9)
	_panel(bottom,Rect2(41,716,94,94),Color("#283c326e"),Color("#fff4d882"),47)
	stick_thumb = _panel(bottom,Rect2(STICK-Vector2(20,20),Vector2(40,40)),Color("#e1e6be91"),Color("#fff4d8cb"),20)
	action_panel = _panel(bottom,RIGHT,YELLOW,Color("#fff4d8ca"),24)
	action_icon = _icon(action_panel,null,Rect2(19,19,38,38))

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
		if current_dir.length_squared() >= .001:
			state.walk_and_collect(current_dir,step)
			_flush_event()
		state.unload_if_ready()
		_flush_event()
		saving_timer += step
		if saving_timer >= 1.2:
			saving_timer = 0
			_save()
	else:
		current_dir = Vector2.ZERO
	mute_debounce = maxf(0,mute_debounce-dt)
	world.update_yard(state,dt,state.nearest_site(),current_dir)
	_hud()
	score.advance(_music_cue(),minf(dt,.1),not state.muted and not state.music_muted)

func _music_cue() -> int:
	return 4 if state.phase=="night" else state.area_at(state.position)

func _flush_event() -> void:
	if state.serial != seen:
		seen = state.serial
		_event()

func _hud() -> void:
	cash_label.text = _num(state.cash)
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
	status_panel.visible = warning or state.mass_pending > 0
	raid_arrow.visible = warning
	raid_arrow.rotation = PI*.5*state.raid_side()
	status_label.text = ("%.1f s" % maxf(0,state.threat_at()-state.night_clock)) if warning else ("%d kg  →  $%s" % [state.mass_pending,_num(state.money_pending)])
	var context := _context()
	action_panel.visible = GLYPHS.has(context)
	action_icon.texture = GLYPHS.get(context)
	action_icon.modulate = DARK
	var style := action_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = ALARM if context=="deter" else YELLOW
	stick_thumb.position = STICK-Vector2(20,20)+movement*27

func _context() -> String:
	if state.phase == "night":
		return "deter" if state.is_warning() and state.near(_raid_anchor()) else ""
	if state.near(Shore.CRANE) and state.zone==3:
		return "" if state.crane else "crane"
	if state.near(Yard.SCALE):
		return "press"
	if state.near(Yard.SHOP):
		return "shop"
	if state.near(Yard.STASH):
		return "jobs"
	if state.has_method("visitor_available") and state.call("visitor_available") and state.near(_visitor_at()):
		return "visitor"
	return ""

func _raid_anchor() -> Vector2:
	return state.call("raid_anchor") if state.has_method("raid_anchor") else Yard.INTRUDER

func _visitor_at() -> Vector2:
	return Yard.VISITOR

func _input(e: InputEvent) -> void:
	if overlay_name != "":
		return
	if e is InputEventScreenTouch:
		var at: Vector2 = e.position
		if e.pressed:
			_begin_touch(at,e.index)
		else:
			_end_touch(e.index)
	elif e is InputEventScreenDrag and e.index == move_finger:
		_steer(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and move_finger < 0 and action_finger < 0:
		if e.pressed:
			_begin_touch(e.position,-1)
		else:
			_end_touch(-1)
	elif e is InputEventMouseMotion and move_finger == -1:
		_steer(e.position)
	elif e is InputEventKey and e.physical_keycode==KEY_SPACE and e.pressed and not e.echo:
		_start_action()

func _begin_touch(at: Vector2,finger: int) -> void:
	var local := at-bottom.position
	if Rect2(10,700,160,130).has_point(local) and move_finger==-2:
		move_finger = finger
		joystick_from = at
		get_viewport().set_input_as_handled()
	elif RIGHT.has_point(local) and action_panel.visible and action_finger==-2:
		action_finger = finger
		_start_action()
		get_viewport().set_input_as_handled()

func _end_touch(finger: int) -> void:
	if finger == move_finger:
		move_finger = -2
		movement = Vector2.ZERO
		get_viewport().set_input_as_handled()
	if finger == action_finger:
		action_finger = -2
		get_viewport().set_input_as_handled()

func _steer(at: Vector2) -> void:
	var direction := (at-joystick_from)/39.0
	movement = Vector2.ZERO if direction.length()<.10 else direction.limit_length(1.0)

func _start_action() -> void:
	match _context():
		"crane":
			if not state.start_crane():
				chart()
		"press": machine_menu()
		"shop": shop()
		"jobs": jobs()
		"visitor": visitor()
		"deter": state.deter()
		_: return

func _event() -> void:
	world.event(state)
	_save()
	match state.state_event:
		"picked": _play("heavy_pick" if state.event_value>=4 else "pick")
		"sold","order","salvage": _play("weigh_sale")
		"crane": _play("upgrade")
		"upgrade": _play("upgrade")
		"gate": _play("gate")
		"warning": _play("dog_alert" if state.dog else "warning")

func _play(key: String) -> void:
	if state.muted or DisplayServer.get_name()=="headless" or mute_debounce>0:
		return
	if not sounds.has(key):
		sounds[key] = load("res://assets/foley/"+key+".wav")
	audio.stream = sounds[key]
	audio.volume_db = -10.0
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
	overlay = Control.new()
	add_child(overlay)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color("#121f1bcc")
	overlay.add_child(shade)
	var card := Control.new()
	card.name = "Card"
	overlay.add_child(card)
	_fit()
	_panel(card,Rect2(14,101,362,706),COLOR,LINE,13)
	_label(card,title,Rect2(30,119,330,43),29)
	_label(card,kicker,Rect2(31,164,330,32),14,MUTED,false)
	_button(card,"Cerrar",Rect2(29,745,332,45),_close,false,16)
	return card

func _close() -> void:
	overlay_name = ""
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
	move_finger = -2
	action_finger = -2
	movement = Vector2.ZERO
	state.reset_work()

func shop() -> void:
	var sheet := _sheet("shop","Puesto de mejoras","Caja disponible: $"+_num(state.cash))
	var tabs := ["tool","plant","security","areas","yard"]
	var tab_labels := ["Equipo","Planta","Defensa","Zonas","Patio"]
	if state.zone==3:
		tabs.append("projects")
		tab_labels.append("Obras")
	var tab_w := 325.0/tabs.size()
	for i in range(tabs.size()):
		_button(sheet,tab_labels[i],Rect2(29+i*tab_w,198,tab_w-4,38),_shop_page.bind(tabs[i]),shop_tab==tabs[i],14)
	match shop_tab:
		"security":
			_shop_row(sheet,0,"lights","Foco de entrada","Advierte antes y alumbra la prensa.")
			_shop_row(sheet,1,"fence","Valla","El ladrón daña menos la máquina.")
			_shop_row(sheet,2,"alarm","Alarma","Más tiempo para llegar al aviso.")
			_shop_row(sheet,3,"fortified","Refuerzos de patio","Protección extra cuando sube el riesgo.")
		"plant":
			_shop_row(sheet,0,"belt","Cinta de la prensa","Procesa más rápido y mejora el valor.")
		"areas":
			_shop_row(sheet,0,"zone",Yard.AREAS[mini(3,state.zone+1)],"Nuevas pilas, piezas y pedidos.")
			_label(sheet,"Entrada → Taller → Muelle → Prensa",Rect2(31,395,324,33),15,MUTED,false)
		"yard":
			_shop_row(sheet,0,"dog","Perro del patio","Te acompaña y avisa antes de cada intruso.")
			_shop_row(sheet,1,"worker","Ayudante","Lleva chatarra ligera al almacén de día.")
		"projects":
			for i in range(Project.IDS.size()):
				_project_row(sheet,i,Project.IDS[i])
		_:
			_shop_row(sheet,0,"tool",Yard.TOOLS[mini(3,state.tool+1)],"%d piezas por pasada  ·  +%d kg de carga" % [mini(4,state.tool+2),Yard.TOOL_LOAD[mini(3,state.tool+1)]])
			_shop_row(sheet,1,"pack","Saco de %d kg" % Yard.PACKS[mini(3,state.pack+1)],"Transporta más por viaje.")
			_shop_row(sheet,2,"boots","Botas de taller","Acorta los recorridos.")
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
	if state.buy(id):
		_save()
	shop()

func _touch_health() -> void:
	if state.near(Yard.SCALE) and state.phase == "day":
		machine_menu()

func machine_menu() -> void:
	var sheet := _sheet("machine","La prensa","Integridad %d %%  ·  %.1f kg/s" % [state.integrity,state.throughput()])
	_label(sheet,"Procesados hoy: %d / %d kg" % [state.day_mass,state.close_quota()],Rect2(31,232,323,31),20)
	_materials(sheet,{0:1,1:1,2:1},Vector2(31,302),38,true)
	var b := _button(sheet,"Reparar con una pieza",Rect2(30,375,330,58),_repair,state.can_repair(),18)
	b.disabled = not state.can_repair()
	var c := _button(sheet,"Cerrar el turno",Rect2(30,453,330,58),_close_day,state.can_close(),18)
	c.disabled = not state.can_close()

func _repair() -> void:
	if state.repair():
		_save()
	_close()

func _close_day() -> void:
	if state.close_shift():
		_save()
	_close()

func jobs() -> void:
	var order: Array = state.order()
	var sheet := _sheet("jobs","Pedidos y almacén","Guardado: %d/%d kg" % [state.stored(),state.storage_capacity()])
	_materials(sheet,order[1],Vector2(31,226),65)
	var ok := state.order_available()
	var submit := _button(sheet,"Entregar · $"+_num(state.order_payout()),Rect2(30,381,330,55),_deliver,ok,18)
	submit.disabled = not ok
	var deposit := _button(sheet,"Guardar lo que llevas",Rect2(30,482,330,47),_stash,false,15)
	deposit.disabled = state.kg()==0
	var withdraw_ := _button(sheet,"Recoger del almacén",Rect2(30,552,330,47),_withdraw,false,15)
	withdraw_.disabled = state.stored()==0 or state.kg()>=state.capacity()

func _deliver() -> void:
	if state.deliver():
		_save()
	_close()
func _stash() -> void:
	state.stash_all()
	_save()
	jobs()
func _withdraw() -> void:
	state.withdraw()
	_save()
	jobs()

func visitor() -> void:
	var sheet := _sheet("visitor","Vera","")
	_materials(sheet,Yard.VISITOR_NEEDS,Vector2(31,241),65)
	var can: bool = state.has_method("visitor_ready") and state.call("visitor_ready")
	var b := _button(sheet,"Entregar · $185",Rect2(30,447,330,53),_finish_visitor,can,18)
	b.disabled = not can

func _finish_visitor() -> void:
	if state.has_method("complete_visitor") and state.call("complete_visitor"):
		_save()
	_close()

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
	_button(sheet,"Sonido: "+("No" if state.muted else "Sí"),Rect2(30,240,330,51),_mute)
	_button(sheet,"Música: "+("No" if state.music_muted else "Sí"),Rect2(30,312,330,51),_toggle_music)
	_button(sheet,"Movimiento reducido: "+("Sí" if state.reduced else "No"),Rect2(30,384,330,51),_motion)
	if not good_save:
		_label(sheet,"No se pudo escribir el guardado.",Rect2(31,462,325,31),14,ALARM)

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
