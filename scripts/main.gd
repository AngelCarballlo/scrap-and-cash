extends Control

const Yard := preload("res://scripts/yard.gd")
const Project := preload("res://scripts/yard_projects.gd")
const World := preload("res://scripts/world.gd")
const Save := preload("res://scripts/local_save.gd")
const FACE := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const BOLD := preload("res://assets/fonts/SpaceGrotesk_700Bold.ttf")
const COLOR := Color("#172e29")
const SHEET := Color("#243b34")
const INK := Color("#f0ebd2")
const MUTED := Color("#b2bc9e")
const LINE := Color("#5d7358")
const YELLOW := Color("#ffcd62")
const DARK := Color("#2a3022")
const ALARM := Color("#ff9a76")
const STICK := Vector2(88,761)
const RIGHT := Rect2(191,717,182,98)

var state := Yard.new()
var world: SubViewportContainer
var save_path := "user://scrap-yard-v1.json"
var cash_label: Label
var bag_label: Label
var day_label: Label
var health_label: Label
var energy_label: Label
var task_label: Label
var brief_label: Label
var action_label: Label
var action_sub: Label
var action_panel: Panel
var hint_label: Label
var hint_backdrop: Panel
var stick_thumb: Panel
var progress_line: ColorRect
var movement := Vector2.ZERO
var joystick_from := Vector2.ZERO
var move_finger := -2
var action_finger := -2
var held := false
var mouse_hold := false
var seen := 0
var msg_timer := 0.0
var message := ""
var saving_timer := 0.0
var good_save := true
var overlay: Control
var overlay_name := ""
var shop_tab := "tool"
var audio := AudioStreamPlayer.new()
var mute_debounce := 0.0
var current_target := -1
var control_pause := false
var first_frame := true
var sounds: Dictionary = {}

func _ready() -> void:
	Save.read(save_path,state)
	var backdrop := ColorRect.new()
	backdrop.color = COLOR
	backdrop.size = Vector2(390,844)
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(backdrop)
	world = World.new()
	world.position = Vector2(0,101)
	world.size = Vector2(390,620)
	add_child(world)
	world.setup(state)
	add_child(audio)
	_build_hud()
	_hud(0)
	first_frame = false

func _build_hud() -> void:
	_panel(self,Rect2(0,0,390,104),COLOR,COLOR,0)
	_panel(self,Rect2(0,703,390,141),COLOR,COLOR,0)
	_panel(self,Rect2(17,701,356,1),LINE,LINE,0)
	_label(self,"CAJA",Rect2(16,43,103,17),11,MUTED)
	cash_label = _label(self,"$0",Rect2(16,59,109,34),26,YELLOW)
	_label(self,"SACO",Rect2(123,44,67,16),11,MUTED)
	bag_label = _label(self,"0/8 kg",Rect2(123,65,70,25),17)
	_label(self,"ENERGÍA",Rect2(203,44,62,16),11,MUTED)
	energy_label = _label(self,"100 %",Rect2(203,65,66,25),17)
	_button(self,"",Rect2(276,41,59,54),_touch_health)
	_label(self,"PRENSA",Rect2(285,44,54,16),10,MUTED)
	health_label = _label(self,"100 %",Rect2(283,65,52,25),17)
	_button(self,"?",Rect2(342,43,43,49),guide,false,18)
	_panel(self,Rect2(11,104,368,67),Color("#23362b"),Color("#48604e"),10)
	day_label = _label(self,"",Rect2(23,110,336,21),14,YELLOW)
	task_label = _label(self,"",Rect2(23,134,336,27),15)
	_panel(self,Rect2(11,659,368,38),Color("#23362b"),Color("#50624b"),8)
	brief_label = _label(self,"",Rect2(19,663,352,29),13,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	hint_backdrop = _panel(self,Rect2(45,616,300,37),Color("#21382ff0"),LINE,9)
	hint_label = _label(self,"",Rect2(46,616,298,37),15,YELLOW,true,HORIZONTAL_ALIGNMENT_CENTER)
	_panel(self,Rect2(41,716,94,94),SHEET,LINE,47)
	_panel(self,Rect2(49,724,78,78),COLOR,Color("#6b795f"),39)
	stick_thumb = _panel(self,Rect2(STICK-Vector2(20,20),Vector2(40,40)),Color("#90a17a"),Color("#c1cba5"),20)
	_label(self,"Mover",Rect2(36,814,106,20),12,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	action_panel = _panel(self,RIGHT,YELLOW,Color("#f8ae52"),13)
	action_label = _label(self,"Buscar chatarra",Rect2(198,732,169,32),18,DARK,true,HORIZONTAL_ALIGNMENT_CENTER)
	action_sub = _label(self,"Acércate para recoger",Rect2(196,768,173,29),12,DARK,false,HORIZONTAL_ALIGNMENT_CENTER)
	progress_line = ColorRect.new()
	progress_line.position = Vector2(205,800)
	progress_line.size = Vector2(0,4)
	progress_line.color = Color("#ffffc8")
	progress_line.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(progress_line)

func _process(dt: float) -> void:
	if first_frame or not is_instance_valid(world):
		return
	var current_dir := movement
	if current_dir.length_squared() < .001:
		current_dir = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	current_dir = world.ground_direction(current_dir)
	if overlay_name == "" and not control_pause:
		var step := minf(dt,.05)
		if current_dir.length_squared() >= .001:
			state.walk(current_dir,step)
		state.tick(step)
		current_target = state.nearest_site()
		if held and action_finger != -2 and _context()=="scrap":
			state.work(current_target,step)
		if held and mouse_hold and action_finger == -2 and _context()=="scrap":
			state.work(current_target,step)
		if held and _context()!="scrap":
			state.reset_work()
		if state.serial != seen:
			seen = state.serial
			_event()
		saving_timer += step
		if saving_timer >= 1.2:
			saving_timer = 0
			_save()
	else:
		current_dir = Vector2.ZERO
		msg_timer = maxf(0,msg_timer-dt)
		world.update_yard(state,dt,current_target,current_dir)
		_hud(dt)
		return
	msg_timer = maxf(0,msg_timer-dt)
	mute_debounce = maxf(0,mute_debounce-dt)
	world.update_yard(state,dt,current_target,current_dir)
	_hud(dt)

func _hud(_dt: float) -> void:
	cash_label.text = "$"+_num(state.cash)
	bag_label.text = "%d/%d kg" % [state.kg(),state.capacity()]
	var current_energy: int = int(state.get("energy")) if state.get("energy") != null else 100
	energy_label.text = "%d %%" % current_energy
	energy_label.add_theme_color_override("font_color",ALARM if current_energy < 25 else INK)
	health_label.text = "%d %% " % state.integrity
	health_label.add_theme_color_override("font_color",ALARM if state.integrity<65 else INK)
	day_label.text = ("NOCHE " if state.phase=="night" else "TURNO ")+str(state.day)+"  /  "+Yard.AREAS[state.area_at(state.position)].to_upper()
	day_label.add_theme_color_override("font_color",ALARM if state.phase=="night" else YELLOW)
	if state.phase=="night":
		task_label.text = (("Tu perro avisa: " if state.get("dog") == true else "")+_raid_label()+" por el "+_raid_side()) if state.is_warning() else ("Intruso ahuyentado" if state.deterred else "Vigilando el patio")
	elif state.mass_pending:
		task_label.text = "%d kg en la cinta  ·  $%s al terminar" % [state.mass_pending,_num(state.money_pending)]
	elif state.tool==0:
		task_label.text = "Compra una palanca con $86"
	elif state.zone==0:
		task_label.text = "Abre el Taller  ·  $215 / 20 kg"
	elif state.zone==1:
		task_label.text = "Muelle  ·  %d/2 pedidos de Taller" % mini(2,state.orders[1])
	elif state.zone==2:
		task_label.text = "Prensa  ·  %d/3 pedidos del Muelle" % mini(3,state.orders[2])
	else:
		task_label.text = "Proyectos de la Prensa  ·  %d/3" % state.projects.values().count(true)
	hint_backdrop.visible = msg_timer>0.0
	hint_label.text = message if msg_timer>0.0 else ""
	brief_label.text = _brief()
	action_label.text = _action()
	action_sub.text = _action_help()
	var context := _context()
	var hot := context in ["feed","shop","jobs","machine","deter","visitor"] or (context=="scrap" and state.can_work(current_target))
	var target_color := YELLOW if hot else Color("#52634f")
	if state.is_warning() and context == "deter":
		target_color = ALARM
	var style := action_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = target_color
	action_label.add_theme_color_override("font_color",DARK if hot else INK)
	action_sub.add_theme_color_override("font_color",DARK if hot else INK)
	if context=="scrap" and current_target>=0 and state.can_work(current_target):
		progress_line.size.x = clampf(state.work_elapsed/state.work_duration(current_target),0,1)*154
	else:
		progress_line.size.x = 0
	stick_thumb.position = STICK-Vector2(20,20)+movement*27

func _brief() -> String:
	if state.phase == "night":
		var remain := maxf(0,state.threat_at()-state.night_clock)
		if state.is_warning():
			return "Ve al %s y ahuyéntalo · %.1f s" % [_raid_side(),remain]
		if state.deterred:
			return "Se ha marchado. Amanece en un instante."
		if state.attacked:
			return "Impacto en prensa: −%d puntos" % state.damaged if state.damaged else "Tus defensas han resistido."
		return "Turno cerrado. Vigila los accesos del patio."
	if state.mass_pending:
		return "La prensa trabaja · %.1f s" % state.process_left
	if state.can_close():
		return "Puedes cerrar el turno desde la prensa."
	if state.kg() >= state.capacity():
		return "Saco lleno. Vuelve a la prensa."
	if state.integrity < 65:
		return "Prensa lenta. Acércate y toca su salud."
	if state.get("energy") != null and int(state.get("energy")) < 20:
		return "Con poca energía trabajas más despacio."
	if state.kg() > 0:
		return "Lleva la chatarra a la prensa o junta un pedido."
	return "Acércate a una pila y mantén pulsado."

func _context() -> String:
	if state.phase == "night":
		return "deter" if state.is_warning() and state.near(_raid_anchor()) else "night"
	if state.near(Yard.SCALE):
		return "feed" if state.kg() > 0 and state.mass_pending == 0 else "machine"
	if state.near(Yard.SHOP):
		return "shop"
	if state.near(Yard.STASH):
		return "jobs"
	if state.has_method("visitor_available") and state.call("visitor_available") and state.near(_visitor_at()):
		return "visitor"
	if current_target >= 0:
		return "scrap"
	return ""

func _raid_anchor() -> Vector2:
	return state.call("raid_anchor") if state.has_method("raid_anchor") else Yard.INTRUDER

func _raid_side() -> String:
	return "oeste" if _raid_anchor().x < 0 else "este"

func _raid_label() -> String:
	return str(state.call("raid_label")) if state.has_method("raid_label") else "Intruso"

func _visitor_at() -> Vector2:
	return state.get_script().get_script_constant_map().get("VISITOR",Vector2(3.1,-.4))

func _action() -> String:
	match _context():
		"feed": return "Alimentar"
		"machine": return "Prensa"
		"shop": return "Mejoras"
		"jobs": return "Pedidos"
		"visitor": return "Hablar con Vera"
		"deter": return "Ahuyentar"
		"night": return "Vigilar"
		"scrap":
			if not state.can_work(current_target):
				return "Pieza difícil" if int(Yard.PARTS[state.sites[current_target]["part"]][3])>state.tool else "Saco lleno"
			return "Recoger" if state.tool==0 else "Desmontar"
		_: return "Buscar chatarra"

func _action_help() -> String:
	match _context():
		"feed": return "%d kg a la cinta" % state.kg()
		"machine": return "%d %% · cerrar o reparar" % state.integrity
		"shop": return "Equipo, zonas y defensa"
		"jobs": return "Almacén y contratos"
		"visitor": return "Tiene un encargo puntual"
		"deter": return "Cerca del intruso"
		"night": return "Vigila los accesos"
		"scrap":
			var item: Array = Yard.PARTS[state.sites[current_target]["part"]]
			if int(item[3]) > state.tool:
				return "Pide " + Yard.TOOLS[item[3]]
			var effort := state.energy_cost(current_target)
			return "%s · %d kg%s" % [item[0],item[1]," · −%d E" % effort if effort > 0 else ""]
		_: return "Acércate a una pila"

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
	elif e is InputEventKey and e.physical_keycode==KEY_SPACE and not e.echo:
		if e.pressed:
			mouse_hold = true
			_start_action()
		else:
			held = false
			mouse_hold = false
			state.reset_work()

func _begin_touch(at: Vector2,finger: int) -> void:
	if at.y>=700 and at.x<178 and move_finger==-2:
		move_finger = finger
		joystick_from = at
		get_viewport().set_input_as_handled()
	elif RIGHT.has_point(at) and action_finger==-2:
		action_finger = finger
		if finger==-1:
			mouse_hold = true
		_start_action()
		get_viewport().set_input_as_handled()

func _end_touch(finger: int) -> void:
	if finger == move_finger:
		move_finger = -2
		movement = Vector2.ZERO
		get_viewport().set_input_as_handled()
	if finger == action_finger:
		action_finger = -2
		held = false
		mouse_hold = false
		state.reset_work()
		get_viewport().set_input_as_handled()

func _steer(at: Vector2) -> void:
	var direction := (at-joystick_from)/39.0
	movement = Vector2.ZERO if direction.length()<.10 else direction.limit_length(1.0)

func _start_action() -> void:
	match _context():
		"scrap":
			if state.can_work(current_target):
				held = true
				state.work(current_target,.045)
		"feed": state.feed()
		"machine": machine_menu()
		"shop": shop()
		"jobs": jobs()
		"visitor": visitor()
		"deter": state.deter()
		_: return

func _event() -> void:
	world.event(state)
	_save()
	match state.state_event:
		"picked":
			_notify("+%d kg · %s" % [state.event_value,Yard.PARTS[state.event_part][0]],1.25)
			_play("heavy_pick" if state.event_value>=4 else "pick")
		"fed": _notify("%d kg en la cinta" % state.event_value,1.3)
		"sold":
			_notify("+$%s cobrados" % _num(state.event_value),1.85)
			_play("weigh_sale")
		"upgrade":
			_notify("Mejora instalada",1.5)
			_play("upgrade")
		"gate":
			_notify(Yard.AREAS[state.event_value]+" abierto",2.0)
			_play("gate")
		"warning":
			_notify("Se acerca alguien",1.7)
			_play("dog_alert" if state.get("dog") == true else "warning")
		"attack": _notify("Prensa dañada" if state.event_value>0 else "Prensa protegida",1.9)
		"dawn": _notify("Abre el turno %d" % state.day,1.5)
		"deterred": _notify("Intruso ahuyentado",1.7)
		"repaired": _notify("+%d salud de la prensa" % state.event_value,1.8)
		"order":
			_notify("Pedido cobrado · +$%s" % _num(state.event_value),1.8)
			_play("weigh_sale")

func _play(key: String) -> void:
	if state.muted or DisplayServer.get_name()=="headless" or mute_debounce>0:
		return
	if not sounds.has(key):
		sounds[key] = load("res://assets/foley/"+key+".wav")
	audio.stream = sounds[key]
	audio.volume_db = -10.0
	audio.play()
	mute_debounce = .08

func _notify(copy: String,seconds: float) -> void:
	message = copy
	msg_timer = seconds

func _save() -> void:
	good_save = Save.write(save_path,state)

func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and not first_frame:
		_save()

func _sheet(name_: String,title: String,kicker: String) -> Control:
	_close()
	overlay_name = name_
	overlay = Control.new()
	overlay.size = Vector2(390,844)
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color("#121f1bcc")
	shade.size = overlay.size
	overlay.add_child(shade)
	_panel(overlay,Rect2(14,101,362,706),COLOR,LINE,13)
	_label(overlay,title,Rect2(30,119,330,43),29)
	_label(overlay,kicker,Rect2(31,164,330,32),14,MUTED,false)
	_button(overlay,"Volver al patio",Rect2(29,745,332,45),_close,false,16)
	return overlay

func _close() -> void:
	overlay_name = ""
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
	move_finger = -2
	action_finger = -2
	movement = Vector2.ZERO
	held = false
	mouse_hold = false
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
			_label(sheet,"Combina mejoras de la prensa y del operario.",Rect2(30,395,324,33),14,MUTED,false)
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
			_shop_row(sheet,0,"tool",Yard.TOOLS[mini(3,state.tool+1)],"Abre piezas que no salen a mano.")
			_shop_row(sheet,1,"pack","Saco de %d kg" % Yard.PACKS[mini(3,state.pack+1)],"Transporta más por viaje.")
			_shop_row(sheet,2,"boots","Botas de taller","Acorta los recorridos.")
			_shop_row(sheet,3,"efficiency","Correas eficientes","Usa menos energía con las mismas piezas.")
	_label(sheet,"La chatarra siempre se cobra en la prensa.",Rect2(31,699,323,25),13,MUTED,false)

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
	var needs := PackedStringArray()
	for kind: int in Project.needs(id):
		needs.append("%d %s" % [Project.needs(id)[kind],Yard.PARTS[kind][0].to_lower()])
	_label(sheet," + ".join(needs),Rect2(40,y+68,305,23),12,MUTED,false)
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
	else:
		_notify("Acércate a la prensa.",1.3)

func machine_menu() -> void:
	var sheet := _sheet("machine","La prensa","Integridad %d %%  ·  %.1f kg/s" % [state.integrity,state.throughput()])
	_label(sheet,"Procesados hoy: %d / %d kg" % [state.day_mass,state.close_quota()],Rect2(31,232,323,31),20)
	_label(sheet,"La prensa funciona aunque sufra daños.",Rect2(31,279,323,27),15,MUTED,false)
	_label(sheet,"Trae lata, cable o tubo para repararla.",Rect2(31,310,323,27),15,MUTED,false)
	var b := _button(sheet,"Reparar con una pieza",Rect2(30,375,330,58),_repair,state.can_repair(),18)
	b.disabled = not state.can_repair()
	var c := _button(sheet,"Cerrar el turno",Rect2(30,453,330,58),_close_day,state.can_close(),18)
	c.disabled = not state.can_close()
	_label(sheet,"De noche, alguien puede intentar sabotearla.",Rect2(31,545,327,27),14,MUTED,false)
	_label(sheet,"Los daños nunca tocan la caja ni las herramientas.",Rect2(31,574,327,36),12,MUTED,false)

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
	_label(sheet,str(order[0]),Rect2(31,224,324,40),23)
	var y := 275
	var entries: Dictionary = order[1]
	for part: int in entries:
		var owned: int = state.bag[part]+state.warehouse[part]
		_label(sheet,"%s   %d/%d" % [Yard.PARTS[part][0], mini(owned,int(entries[part])),entries[part]],Rect2(32,y,321,30),17,MUTED if owned<entries[part] else YELLOW)
		y += 39
	var ok := state.order_available()
	var submit := _button(sheet,"Entregar · $"+_num(state.order_payout()),Rect2(30,381,330,55),_deliver,ok,18)
	submit.disabled = not ok
	var deposit := _button(sheet,"Guardar lo que llevas",Rect2(30,482,330,47),_stash,false,15)
	deposit.disabled = state.kg()==0
	var withdraw_ := _button(sheet,"Recoger del almacén",Rect2(30,552,330,47),_withdraw,false,15)
	withdraw_.disabled = state.stored()==0 or state.kg()>=state.capacity()
	_label(sheet,"Puedes combinar varios viajes para un pedido.",Rect2(31,630,323,34),14,MUTED,false)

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
	var sheet := _sheet("visitor","Vera","Reparaciones del barrio")
	_label(sheet,"¿Tienes dos cables y una batería?",Rect2(31,225,323,41),18)
	_label(sheet,"Me faltan para una furgoneta.",Rect2(31,274,323,31),15,MUTED,false)
	_label(sheet,"Cable   %d/2" % mini(2,state.bag[1]+state.warehouse[1]),Rect2(31,341,323,28),16)
	_label(sheet,"Batería   %d/1" % mini(1,state.bag[4]+state.warehouse[4]),Rect2(31,382,323,28),16)
	var can: bool = state.has_method("visitor_ready") and state.call("visitor_ready")
	var b := _button(sheet,"Entregar · $185",Rect2(30,447,330,53),_finish_visitor,can,18)
	b.disabled = not can

func _finish_visitor() -> void:
	if state.has_method("complete_visitor") and state.call("complete_visitor"):
		_save()
	_close()

func guide() -> void:
	var sheet := _sheet("guide","Guía del patio","Juega sin conexión. Todo se guarda aquí.")
	_label(sheet,"01   Mueve al operario con el pulgar izquierdo.",Rect2(31,235,326,31),14)
	_label(sheet,"02   Mantén el botón derecho junto a la chatarra.",Rect2(31,277,328,31),14)
	_label(sheet,"03   Lleva el saco a la prensa y aliméntala.",Rect2(31,319,326,31),14)
	_label(sheet,"04   Compra mejores herramientas y nuevas zonas.",Rect2(31,361,328,31),14)
	_label(sheet,"05   Al cerrar, vigila los accesos que te indiquen.",Rect2(31,403,326,31),14)
	_button(sheet,"Sonido: "+("No" if state.muted else "Sí"),Rect2(30,500,330,51),_mute)
	_button(sheet,"Movimiento reducido: "+("Sí" if state.reduced else "No"),Rect2(30,573,330,51),_motion)
	if not good_save:
		_label(sheet,"No se pudo escribir el guardado.",Rect2(31,650,325,31),14,ALARM)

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
