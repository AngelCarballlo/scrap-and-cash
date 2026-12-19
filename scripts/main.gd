extends Control

const Yard := preload("res://scripts/yard.gd")
const PartArt := preload("res://scripts/part_art.gd")
const DockCue := preload("res://scripts/dock_cue.gd")
const Shore := preload("res://scripts/coast.gd")
const Score := preload("res://scripts/coast_score.gd")
const Raids := preload("res://scripts/yard_raids.gd")
const AuroraFx := preload("res://scripts/aurora_fx.gd")
const Chart := preload("res://scripts/coast_chart.gd")
const Project := preload("res://scripts/yard_projects.gd")
const World := preload("res://scripts/world.gd")
const ShiftDial := preload("res://scripts/shift_dial.gd")
const Save := preload("res://scripts/local_save.gd")
const FACE := preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
const BOLD := preload("res://assets/fonts/SpaceGrotesk_700Bold.ttf")
const COLOR := Color("#192525")
const SHEET := Color("#2a3938")
const INK := Color("#fff5dd")
const MUTED := Color("#b5cbd6")
const LINE := Color("#52635d")
const YELLOW := Color("#ffc253")
const DARK := Color("#172335")
const ALARM := Color("#ff9a76")
const CargoMenu := preload("res://scripts/cargo_menu.gd")
const FREIGHT_HINT := "Ya puedes enviar chatarra desde aquí."
const GLYPHS := {
	"sound":preload("res://assets/ui/pause-sound.svg"),"music":preload("res://assets/ui/pause-music.svg"),
	"maul":preload("res://assets/ui/maul.svg"),
		"lock":preload("res://assets/ui/lock.svg"),
	"helmet":preload("res://assets/ui/helmet.svg"),
	"light":preload("res://assets/ui/light.svg"),
	"paw":preload("res://assets/ui/paw.svg"),
	"shield":preload("res://assets/ui/shield.svg"),
	"boots":preload("res://assets/ui/boots.svg"),

	"magnet":preload("res://assets/ui/magnet.svg"),
	"prybar":preload("res://assets/ui/prybar.svg"),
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
var vault_note: Label
var gate_card: Panel
var gate_skip: Button
var gate_name: Label
var gate_cost: Label
var gate_hint: Label

var recipe_part := -1
var recipe_need := 0
var status_panel: Panel
var notice_pixels := 1.
var notice_safe := Rect2()
var notice_rail_end := 58.
var status_label: Label
var reward_title: Label
var reward_badge: Label
var reward_icon: TextureRect
var reward_slice := AtlasTexture.new()
var reward_id := -1
var jump_hold := 0.
var jump_armed := false
var control_spread := 0.0
var top: Control
var shift_dial := ShiftDial.new()
var bottom: Control
var cargo_button: Button
var cargo_menu: Control
var movement := Vector2.ZERO
var joystick_from := Vector2.ZERO
var route := preload("res://scripts/route.gd").new()
var dragged := false
var move_finger := -2
var pressed_object := ""
var seen := 0
var saving_timer := 0.0
var good_save := true
var overlay: Control
var overlay_name := ""
var shop_tab := "tool"
var sfx := preload("res://scripts/soundstage.gd").new()
var pickup_foley := preload("res://scripts/pickup_foley.gd").new()
var intro_card: Panel
var intro_icon: TextureRect
var intro_title: Label
var intro_line: Label
var intro_meter: ColorRect
var intro_pointer: TextureRect
var west: DockCue
var west_mark: Panel
var west_icon: TextureRect
var receipt: Label
var gain_pill: Panel
var cash_visible := 0.0
var receipt_time := 0.0
var receipt_text := ""
var freight_receipt_at := -1
var freight_receipt_text := ""
const MERCHANT_NOTICE := "Algo aguarda en el puerto"
const MERCHANT_LINES := [
	"¿Has arreglado tú el puerto? No contaba con poder amarrar aquí.",
	"¿No vas a intentar matarme y venderme por piezas? Qué raro. Desde que volvió el sol, eres el primero que no lo intenta.",
	"Llevo días bordeando la costa. Al oeste vi una motillo vieja, en el Vertedero. Igual consigues que arranque.",
	"Anda, acércate. A ver si te sirve algo de lo que traigo.",
]
const MERCHANT_BROKEN_GREETING := "Ojo con esa tabla. Casi me voy al agua al amarrar."
var merchant_line := 0
var merchant_input_armed := false
var shift_notice := ""
var shift_notice_time := 0.0
var freight_hint_pending := false
const INTRO_PART := preload(PartArt.PATH % 0)
const BED_ART := preload("res://assets/ui/bed.svg")
const BOOT_ART := preload("res://assets/ui/boots.svg")
var score := Score.new()
var biome_audio := preload("res://scripts/biome_audio.gd").new()
const PAUSE_BACKGROUND := 1
const PAUSE_UNFOCUSED := 2
var pause_reasons := 0
var pump_target := ""
var siding_target := -1
var pump_pause_back: Panel
var first_frame := true
var central_was_awake := false
var play_cutscenes := DisplayServer.get_name()!="headless"
const Cinema = preload("res://scripts/cinema.gd")
var cinema: Cinema
var opening_layer: Control
var shop_cash_refresh: Array[Callable] = []
var shop_cash_refresh_pending := false
var purchase_pointers := {}
var fitted_text: Array[Control] = []

# Only the money marker is supplied by this bitmap font. Numbers and
# translated text keep the original Space Grotesk metrics.
var regular_money: FontFile
var bold_money: FontFile

func _money_font(base: Font) -> FontFile:
	var font := FontFile.new()
	var glyph := "●".unicode_at(0)
	var px := Vector2i(64,0)
	font.fixed_size = 64
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	font.set_cache_ascent(0,64,50)
	font.set_cache_descent(0,64,14)
	font.set_texture_image(0,px,0,preload("res://assets/ui/cash.svg").get_image())
	font.set_glyph_texture_idx(0,px,glyph,0)
	font.set_glyph_uv_rect(0,px,glyph,Rect2(0,0,64,64))
	font.set_glyph_size(0,px,glyph,Vector2(62,62))
	font.set_glyph_offset(0,px,glyph,Vector2(0,-53))
	font.set_glyph_advance(0,64,glyph,Vector2(64,0))
	font.fallbacks = [base]
	return font

func _ready() -> void:
	regular_money = _money_font(FACE)
	bold_money = _money_font(BOLD)
	var new_game := not Save.read(save_path,state)
	if new_game:
		state.begin_intro()
	elif state.intro_step==Yard.Intro.DONE:
		# Continuing an existing save is not a discovery.
		var region := Yard.Road.region(state.position)
		if region>=0 and Geometry2D.is_point_in_polygon(state.position,Yard.Road.contour(region)):
			state.films_seen["biome_%d"%region] = true
	central_was_awake = state.central_awake
	cash_visible = float(state.cash)
	world = World.new()
	world.size = size
	add_child(world)
	world.setup(state)
	world.scrap_landed.connect(_on_scrap_landed)
	world.scoop_landed.connect(_on_scrap_landed.bind(true))
	state.jump_landed.connect(_on_jump_landed)
	add_child(pickup_foley)
	add_child(score)
	add_child(biome_audio)
	add_child(sfx)
	state.watch.reconstructed.connect(func(): last_bark = state.watch.barks)
	_build_hud()
	resized.connect(_fit)
	_fit()
	_hud()
	first_frame = false
	if new_game and play_cutscenes:
		_show_opening()

func _screen(id: String) -> void:
	if not play_cutscenes or is_instance_valid(opening_layer):
		return
	_clear_touch()
	combat_finger = -2
	get_viewport().gui_release_focus()
	_save()
	score.advance(0,0.,false)
	sfx.hush()
	opening_layer = TextureRect.new()
	opening_layer.z_index = 100
	opening_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	opening_layer.texture = world.viewport.get_texture()
	add_child(opening_layer)
	opening_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var subtitle := Label.new()
	subtitle.add_theme_font_override("font",BOLD)
	subtitle.name = "Caption"
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_constant_override("outline_size",6)
	subtitle.add_theme_color_override("font_outline_color",Color("#101b25"))
	opening_layer.add_child(subtitle)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var button := Button.new()
	button.name = "Skip"
	button.text = "Saltar"
	opening_layer.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_fit_opening()
	button.pressed.connect(_finish_opening)
	cinema = preload("res://scripts/cinema.gd").new()
	cinema.start(world,state,id,subtitle)
	if pause_reasons!=0:
		cinema.pause_audio(true)

func _fit_opening() -> void:
	var button := opening_layer.get_node("Skip") as Button
	var subtitle := opening_layer.get_node("Caption") as Label
	var hit := maxf(48.,ceilf(44./notice_pixels))
	var right := size.x-notice_safe.end.x
	button.offset_right = -right-20.
	button.offset_left = button.offset_right-hit*2.
	button.offset_bottom = notice_safe.end.y-size.y-22.
	button.offset_top = button.offset_bottom-hit
	button.add_theme_font_size_override("font_size",roundi(hit*.36))
	subtitle.add_theme_font_size_override("font_size",roundi(hit*.4))
	subtitle.offset_left = notice_safe.position.x+24.
	subtitle.offset_right = -right-24.
	subtitle.offset_bottom = button.offset_top-6.
	subtitle.offset_top = subtitle.offset_bottom-hit*2.

func _show_opening() -> void:
	_screen("intro")

func _finish_opening() -> void:
	if not is_instance_valid(opening_layer):
		return
	var finished := cinema.key if cinema else ""
	if cinema:
		cinema.finish()
		cinema = null
	opening_layer.queue_free()
	opening_layer = null
	_clear_touch()
	_save()
	if finished=="build_warehouse":
		_open_cargo(true)

func _fit() -> void:
	if state.in_siding:
		_clear_touch()
	world.size = size
	if is_instance_valid(combat_canvas):
		combat_canvas.size = size
	var safe_top := 0.0
	var safe_bottom := 0.0
	var safe_right := 0.0
	var center := size.x*.5
	if OS.get_name() == "iOS" or OS.get_name() == "Android":
		var screen := get_window().size
		var safe := DisplayServer.get_display_safe_area()
		if safe.has_area() and screen.x > 0 and screen.y > 0:
			safe_top = maxf(0,safe.position.y*size.y/screen.y)
			safe_bottom = maxf(0,(screen.y-safe.end.y)*size.y/screen.y)
			var left := maxf(0,safe.position.x*size.x/screen.x)
			safe_right = maxf(0,(screen.x-safe.end.x)*size.x/screen.x)
			center += (left-safe_right)*.5
	notice_safe = Rect2(maxf(0.,2.*center-size.x+safe_right),safe_top,0.,0.)
	notice_safe.end = Vector2(size.x-safe_right,size.y-safe_bottom)
	var physical := Vector2(get_window().size)
	notice_pixels = maxf(.25,minf(physical.x/maxf(1.,size.x),physical.y/maxf(1.,size.y)))
	if is_instance_valid(opening_layer):
		_fit_opening()
	var wide := size.x>=680
	var hud_scale := 1.36 if wide else 1.0
	top.position = Vector2(center-195*hud_scale,maxf(26,safe_top+8))
	top.scale = Vector2.ONE*hud_scale
	shift_dial.position = Vector2(size.x-safe_right-54.,top.position.y+2.)
	top.get_node("YardSettings").position.x = minf(333.,(shift_dial.position.x-top.position.x-51.)/hud_scale)
	bottom.position = Vector2(center-195,size.y-844-maxf(0.0,safe_bottom-16.0))
	control_spread = maxf(0.0,(size.x-520)*.5)
	cargo_button.position.x = size.x-safe_right-66.-bottom.position.x
	if is_instance_valid(overlay):
		overlay.size = size
		overlay.get_node("Shade").size = size
		var card := overlay.get_node("Card") as Control
		if overlay_name in ["guide","how"]:
			var panel_height := 704.0 if overlay_name=="how" else 686.0
			var pause_scale := minf(1.0,minf(size.x/390.0,(size.y-safe_top-safe_bottom)/panel_height))
			card.scale = Vector2.ONE*pause_scale
			card.position = Vector2(center-195*pause_scale,safe_top+(size.y-safe_top-safe_bottom-panel_height*pause_scale)*.5)
		elif card.has_node("MerchantLine"):
			_fit_merchant_dialogue(card,center,safe_top,safe_bottom,safe_right)
		elif overlay_name=="arms_port" and world.merchant_scene:
			var compact := .78 if not wide else minf(1.,(size.y-safe_top-safe_bottom)/723.)
			card.scale = Vector2.ONE*compact
			if wide:
				card.position = Vector2(size.x-safe_right-390.*compact-14.,(size.y-844.*compact)*.5)
			else:
				card.position = Vector2(center-195.*compact,size.y-safe_bottom-24.-634.*compact)
			_fit_modal_header(card)
			_fit_merchant_purchase_notice(card)
		elif overlay_name=="dynamo" and card.has_node("DynamoMenu"):
			card.get_node("DynamoMenu").fit_sheet(center,safe_top,safe_bottom)
		elif overlay_name=="cargo":
			var cargo_scale := minf(1.,minf(size.x/390.,(size.y-safe_top-safe_bottom)/723.))
			card.scale = Vector2.ONE*cargo_scale
			card.position = Vector2(center-195.*cargo_scale,safe_top+(size.y-safe_top-safe_bottom-706.*cargo_scale)*.5-101.*cargo_scale)
			_fit_modal_header(card)
			if is_instance_valid(cargo_menu):
				cargo_menu.fit_feedback()
		else:
			card.position = Vector2(center-195,(size.y-844)*.5)
			_fit_modal_header(card)

func _build_hud() -> void:
	top = Control.new()
	bottom = Control.new()
	for layer: Control in [top,bottom]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(layer)

	# Only cash remains in the normal screen-space HUD.
	cash_label = _label(top,"",Rect2(16,1,192,42),25,Color("#fff0cf"))
	cash_label.name = "CashCounter"
	cash_label.add_theme_font_override("font",bold_money)
	cash_label.add_theme_color_override("font_outline_color",Color("#14201b"))
	cash_label.add_theme_constant_override("outline_size",3)
	cash_label.add_theme_color_override("font_shadow_color",Color("#111b18ad"))
	cash_label.add_theme_constant_override("shadow_offset_y",2)
	vault_note = _label(top,"",Rect2(154,2,116,40),15,Color("#8effd9"))
	vault_note.add_theme_color_override("font_outline_color",Color("#122726"))
	vault_note.add_theme_constant_override("outline_size",3)
	vault_note.hide()
	var settings := _button(top,"",Rect2(333,3,45,44),guide)
	settings.name = "YardSettings"
	pump_pause_back = _panel(settings,Rect2(5,5,35,34),Color("#14201bc8"),Color("#ffffff18"),13)
	pump_pause_back.mouse_filter = MOUSE_FILTER_IGNORE
	pump_pause_back.hide()
	_icon(settings,preload("res://assets/ui/pause-mark.svg"),Rect2(12,11,21,22))
	settings.tooltip_text = "Pausa"
	settings.accessibility_name = "Pausa"
	settings.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	settings.add_theme_stylebox_override("hover",_look(Color("#14201b85"),Color("#ffffff24"),5))
	settings.add_theme_stylebox_override("pressed",_look(Color("#14201bb0"),Color("#ffffff24"),5))
	shift_dial.name = "ShiftDial"
	add_child(shift_dial)
	status_panel = _notice_panel(top)
	status_panel.name = "FieldStatus"
	status_label = _notice_label(status_panel)
	reward_slice.atlas = preload("res://assets/ui/cache-portraits.png")
	reward_slice.filter_clip = true
	reward_icon = _icon(status_panel,reward_slice,Rect2(10,8,50,50))
	reward_icon.name = "InstalledPart"
	reward_icon.hide()
	reward_title = _notice_label(status_panel,Color("#ffcf83"),true)
	reward_title.name = "InstalledName"
	reward_title.hide()
	reward_badge = _notice_label(status_panel,Color("#a8ddb9"),true)
	reward_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_badge.hide()

	cargo_button = _button(bottom,"",Rect2(324,778,51,51),_show_backpack)
	cargo_button.name = "BackpackButton"
	cargo_button.tooltip_text = "Mochila"
	cargo_button.accessibility_name = "Mochila"
	_icon(cargo_button,GLYPHS["bag"],Rect2(10,9,31,32)).modulate = Color("#ffcf83")

	intro_card = _notice_panel(top,Color("#a58d61"))
	intro_card.name = "FieldObjective"
	intro_icon = _icon(intro_card,INTRO_PART,Rect2(12,11,32,32))
	intro_title = _notice_label(intro_card,Color("#ffcf83"),true)
	intro_line = _notice_label(intro_card)
	intro_meter = ColorRect.new()
	intro_meter.position = Vector2(12,54)
	intro_meter.size = Vector2(0,2)
	intro_meter.mouse_filter = MOUSE_FILTER_IGNORE
	intro_meter.color = YELLOW
	intro_card.add_child(intro_meter)
	intro_pointer = _icon(self,GLYPHS["arrow"],Rect2(0,0,26,26))
	intro_pointer.modulate = YELLOW
	intro_pointer.pivot_offset = Vector2(13,13)
	move_child(intro_pointer,1)
	west_mark = _panel(self,Rect2(0,0,44,44),Color("#172824ee"),Color("#ffc253cc"),22)
	west_mark.name = "WestDockHint"
	west_icon = _icon(west_mark,null,Rect2(6,6,32,32))
	west_mark.hide()
	move_child(west_mark,2)
	gain_pill = _notice_panel(top)
	gain_pill.name = "FieldReceipt"
	receipt = _notice_label(gain_pill)
	_night_hud()

	gate_card = _notice_panel(self,Color("#a58d61"))
	gate_card.name = "FieldGate"
	gate_card.visible = false
	gate_skip = _button(bottom,"Saltar",Rect2(151,778,88,48),_start_action.bind("gate"))
	gate_skip.name = "GateSkip"
	gate_skip.hide()
	gate_name = _notice_label(gate_card,Color("#ffcf83"),true)
	gate_cost = _notice_label(gate_card,Color("#ffcf83"),true)
	gate_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gate_hint = _notice_label(gate_card)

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
	if is_instance_valid(opening_layer):
		if west:
			west = null
			intro_pointer.hide()
			west_mark.hide()
		if cinema and pause_reasons==0 and cinema.advance(dt):
			_finish_opening()
		return
	if overlay_name=="arms_port" and pause_reasons==0:
		state.update_visor(dt)
	var current_dir := movement
	if current_dir.length_squared() < .001:
		current_dir = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	current_dir = world.ground_direction(current_dir)
	if overlay_name == "" and pause_reasons==0:
		var step := minf(dt,.05)
		if not current_dir.is_zero_approx():
			pump_target = ""
			siding_target = -1
			route.cancel()
		elif not route.path.is_empty():
			current_dir = route.steer(state,step)
		if _can_charge_jump():
			jump_hold = minf(state.jump_charge_cap(),jump_hold+step*state.jump_charge_rate())
			jump_armed = jump_hold>=.24
		if jump_armed or state.jump_left>0.:
			current_dir = Vector2.ZERO
		if not current_dir.is_zero_approx():
			state.heading = current_dir.normalized()
		var previous_position := state.room_position if state.indoors else state.position
		var sleeping := state.phase=="night"
		if _story_open():
			_story_frame(dt)
		else:
			state.tick(step*(2 if sleeping and fast_night else 1))
			if sleeping and state.phase=="night" and combat_finger!=-2 and selected_arm==1:
				_fire_at(combat_at,combat_at)
		_flush_event()
		if is_instance_valid(opening_layer):
			return
		var was_inside := state.indoors
		if sleeping or state.phase=="night":
			current_dir = Vector2.ZERO
		elif was_inside:
			state.walk_inside(current_dir,step)
			if state.in_siding and siding_target>=0 and route.path.is_empty():
				_set_siding(siding_target)
			if not pump_target.is_empty() and route.path.is_empty():
				var pending := pump_target
				pump_target = ""
				if pending==state.pump_control():
					if pending=="pump_exit":
						state.leave_pump()
					else:
						_use_pump(pending)
			if state.indoors and state.rest_if_ready(step):
				_flush_event()
		else:
			state.walk_and_collect(current_dir,step)
			_flush_event()
			if opening_layer:
				return
			state.unload_if_ready()
			_flush_event()
			if opening_layer:
				return
			if state.phase=="day" and state.at_bed():
				state.enter_cabin()
		var current_position := state.room_position if state.indoors else state.position
		state.update_action(not current_position.is_equal_approx(previous_position),step)
		if was_inside!=state.indoors:
			_room_changed()
			current_dir = Vector2.ZERO
		saving_timer += step
		if saving_timer >= 1.2:
			saving_timer = 0
			_save()
	else:
		current_dir = Vector2.ZERO
		if overlay_name=="shop" and pause_reasons==0:
			# Never enable a purchase under the finger that pressed it while disabled.
			if shop_cash_refresh_pending and purchase_pointers.is_empty():
				shop_cash_refresh_pending = false
				for refresh: Callable in shop_cash_refresh:
					refresh.call()
	if overlay_name=="" or (overlay_name=="arms_port" and world.merchant_scene and pause_reasons==0):
		var scare_before: float = world.merchant_scare_time
		var frozen:bool = pause_reasons!=0 and (state.in_pump or state.in_siding or world.pump_apron.shot>0.)
		var charge := jump_hold if overlay_name=="" and pause_reasons==0 and _can_charge_jump() else 0.
		world.update_yard(state,0. if frozen else dt,-1 if state.indoors else state.nearest_site(),current_dir,charge)
		if scare_before>=0. and overlay_name=="arms_port":
			if scare_before<.97 and world.merchant_scare_time>=.97:
				_play("heavy_pick")
			if world.merchant_scare_time<0.:
				overlay.get_node("Card").show()
				state.react("unsure")
		if overlay_name=="arms_port" and overlay.has_node("Card/MerchantLine"):
			var talk_card := overlay.get_node("Card") as Control
			var was_visible := talk_card.modulate.a>=.99
			talk_card.modulate.a = 1. if state.reduced else smoothstep(.40,.92,world.merchant_blend)
			_update_merchant_input(talk_card,was_visible and talk_card.modulate.a>=.99)
		world.destination.visible = not route.path.is_empty()
		if world.destination.visible:
			var end := route.path[-1]
			world.destination.position = Vector3(end.x,.144,end.y)+(state.room_origin() if state.indoors else Vector3.ZERO)
	if play_cutscenes and not opening_layer and overlay_name=="" and pause_reasons==0:
		_check_films()
		if opening_layer:
			return
	cash_visible = move_toward(cash_visible,float(state.cash),maxf(60.0,absf(state.cash-cash_visible)*5.5)*dt)
	if state.reduced:
		cash_visible = float(state.cash)
	receipt_time = maxf(0,receipt_time-dt)
	shift_notice_time = maxf(0,shift_notice_time-dt)
	_hud()
	if is_instance_valid(combat_canvas):
		combat_canvas.queue_redraw()
	_fit_all_text()
	_update_intro_target(dt)
	if sfx.enabled:
		sfx.advance(minf(dt,.1))
	if sfx.enabled and biome_audio.unlocked:
		biome_audio.advance(state,world.ticker,minf(dt,.1),pause_reasons==0 and overlay_name in ["","arms_port"])
		score.advance(_music_cue(),minf(dt,.1),pause_reasons==0 and not state.music_muted)

func _music_cue() -> int:
	if state.phase=="night":
		return Score.NIGHT
	if state.boat.occupied:
		return Score.OFFSHORE
	# area_at() intentionally clamps the mountain to the fourth economy tier.
	var region := Yard.Road.region(state.position)
	if region<0:
		return Score.OFFSHORE if state.on_island() else Score.GRAVEYARD # Barge deck
	return Score.RIDGE if region==4 else region

func _flush_event() -> void:
	if state.serial != seen:
		seen = state.serial
		_event()

const TALE := [
	"Al cerrar el taller, el robot soñó con lluvia en el tejado.",
	"Pero no llovía. Los ladrones habían arrancado la malla y abierto un boquete.",
	"«Van a por la caja. Repararé la Fundición y montaré defensas en la valla ampliada».",
	"Esta noche, defiende la caja. Desliza sobre los ladrones para usar la cuchilla."
]
var tale_time := 0.
var narrator: Panel
var line: Label
var chapter: Label
var skip: Button

func _story_open() -> bool:
	return state.central_awake and state.phase=="night" and state.day==1 and not state.watch.told

func _end_story() -> void:
	if not _story_open():
		return
	state.watch.told = true
	world.night_view.story = -1.
	narrator.hide()
	skip.hide()
	_save()

func _story_frame(dt: float) -> void:
	if play_cutscenes and not state.reduced:
		_screen("first_watch")
		return
	tale_time += dt
	if tale_time>=16.:
		_end_story()
		return
	var scene := mini(3,int(tale_time/4.))
	if tale_time-dt<6.2 and tale_time>=6.2:
		_play("break",0.,.69)
	world.night_view.story = tale_time
	line.text = TALE[scene]
	chapter.text = "Primera guardia · %d/4" % (scene+1)
	line.modulate.a = 1. if state.reduced else clampf(minf(fmod(tale_time,4.),4.-fmod(tale_time,4.))*6.,.15,1.)

func _tap_aurora(at: Vector2) -> void:
	var w := state.watch
	if not w.aurora_online or state.passive_watch or _combat_ui(at):
		return
	var nearest := maxf(24.,world.size.y/world.cam.size*1.35)
	var chosen := -1
	for i in mini(w.enemies.size(),world.night_view.agents.size()):
		if w.enemies[i].state in ["waiting","done"]:
			continue
		var distance: float = at.distance_to(world.night_view.target(i)+world.global_position)
		# The exposed core remains tappable when two bodies cross on the same lane.
		if i==w.firefly_index and w.charging_firefly() and distance<maxf(24.,world.size.y/world.cam.size*1.45):
			chosen = i
			break
		if distance<nearest:
			nearest = distance
			chosen = i
	if w.aurora(chosen):
		if state.vibration and not state.reduced and OS.get_name() in ["Android","iOS"]:
			Input.vibrate_handheld(20)
		_save()

var selected_arm := 0
var combat_finger := -2
var combat_at := Vector2.ZERO
var combat_anchor := Vector2.ZERO
var combat_tappable := false
var aurora_gauge: Control
var aurora_status: Label
var arm_buttons: Array[Button] = []
var energy_fill: ColorRect
var energy_text: Label
var heat_label: Label
var combat_canvas: Control
var night_top: Panel
var night_bottom: Panel
var night_title: Label
var night_stats: Label
var night_icon: TextureRect
var night_dog: Label
var wave_bars: Array[Panel] = []
var wave_fills: Array[ColorRect] = []
var boss_panel: Panel
var boss_meter: ColorRect
var boss_name: Label
var boss_life: Label
var arm_icons := [preload("res://assets/ui/arm-blade.svg"),preload("res://assets/ui/arm-gun.svg"),preload("res://assets/ui/arm-missile.svg")]
var fast_night := false
var speed_button: Button
var last_bark := 0

func _combat_world(at: Vector2) -> Vector2:
	var pixel := (at-world.global_position)*Vector2(world.viewport.size)/world.size
	var origin: Vector3 = world.cam.project_ray_origin(pixel)
	var direction: Vector3 = world.cam.project_ray_normal(pixel)
	var p: Variant = Plane(Vector3.UP,.9).intersects_ray(origin,direction)
	if p is Vector3:
		if state.watch.is_expanded:
			return Raids.expanded_point(Vector2(p.x,p.z))
		return Vector2(clampf(p.x,-20.,20.),clampf(p.z,0.,18.))
	return Vector2.INF

func _combat_ui(point: Vector2) -> bool:
	for panel in [night_top,night_bottom,boss_panel,cash_label,top.get_node("YardSettings")]:
		if panel.visible and panel.get_global_rect().has_point(point):
			return true
	return not get_viewport_rect().has_point(point)

func _fire_at(a: Vector2,b: Vector2) -> bool:
	if state.passive_watch:
		return false
	if _combat_ui(a) or _combat_ui(b):
		return false
	var start := _combat_world(a)
	var end := _combat_world(b)
	if state.watch.fire(selected_arm,start,end,true):
		_weapon_feedback(selected_arm)
		_save()
		return true
	return false

func _weapon_feedback(kind: int) -> void:
	if state.vibration and not state.reduced and OS.get_name() in ["Android","iOS"]:
		Input.vibrate_handheld([16,8,45][kind])

func _pick_arm(kind: int) -> void:
	if state.passive_watch:
		return
	if state.watch.arsenal[kind]>0:
		if selected_arm!=kind:
			_play("switch")
		selected_arm = kind
		combat_finger = -2
		_show_watch()

func _combat_input(e: InputEvent) -> void:
	if state.passive_watch or pause_reasons!=0 or overlay_name!="":
		combat_finger = -2
		return
	var pointer := -2
	if e is InputEventScreenTouch:
		pointer = e.index
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		pointer = -1
	if pointer!=-2:
		if e.is_pressed():
			if _combat_ui(e.position):
				return
			if combat_finger!=-2:
				return
			combat_finger = pointer
			combat_tappable = selected_arm==0 and state.watch.aurora_online
			if selected_arm==0:
				state.watch.start_swipe()
			combat_at = e.position
			combat_anchor = combat_at
			if selected_arm!=0:
				_fire_at(combat_at,combat_at)
		elif combat_finger==pointer:
			if selected_arm==0 and not e.canceled and combat_anchor.distance_to(e.position)>12.:
				_fire_at(combat_anchor,e.position)
			elif combat_tappable and not e.canceled:
				_tap_aurora(e.position)
			combat_finger = -2
		else:
			return
		get_viewport().set_input_as_handled()
	elif (e is InputEventScreenDrag and e.index==combat_finger) or (e is InputEventMouseMotion and combat_finger==-1):
		combat_at = e.position
		if _combat_ui(combat_at):
			combat_finger = -2
			return
		if combat_anchor.distance_to(combat_at)>12.:
			combat_tappable = false
		if selected_arm==0 and combat_anchor.distance_to(combat_at)>22.:
			if _fire_at(combat_anchor,combat_at):
				combat_anchor = combat_at
		get_viewport().set_input_as_handled()

func _combat_screen(at: Vector2,height := 0.) -> Vector2:
	return world.cam.unproject_position(Vector3(at.x,.9+height,at.y))*world.size/Vector2(world.viewport.size)+world.global_position

func _draw_combat() -> void:
	if state.phase!="night" or _story_open():
		return
	if state.watch.charging_firefly():
		var firefly: Dictionary = state.watch.enemies[state.watch.firefly_index]
		var radius := maxf(23.,world.size.y/world.cam.size*1.59)
		AuroraFx.warning(combat_canvas,_combat_screen(firefly.at),radius,1.-firefly.charge/Raids.FIREFLY_WINDUP,state.reduced)
	for effect in state.watch.combat_fx:
		var b := _combat_screen(effect.b,effect.get("height",0.))
		var alpha := clampf((float(effect.end)-state.watch.time)/.15,0.,1.)
		match effect.kind:
			"aurora":
				var life := clampf((float(effect.end)-state.watch.time)/.42,0.,1.)
				AuroraFx.link(combat_canvas,_combat_screen(effect.a,effect.from_height),b,life,effect.first,effect.reverse,state.reduced)
			"rush":
				var life := clampf((float(effect.end)-state.watch.time)/.52,0.,1.)
				combat_canvas.draw_arc(b,31. if state.reduced else 26.+(1.-life)*63.,0.,TAU,32,Color(1.,.36,.29,life),3.,true)
			"blade":
				var a := _combat_screen(effect.a)
				if not state.reduced:
					var arc := (b-a).orthogonal().normalized()*minf(21.,a.distance_to(b)*.2)
					for i in 9:
						var u := i/8.
						var tip := a.lerp(b,u)
						combat_canvas.draw_line(tip,tip+arc*sin(u*PI)*alpha,Color(.25,.91,.89,alpha*.67),3.,true)
				combat_canvas.draw_line(a,b,Color(.25,.94,.87,alpha*.45),12.,true)
				combat_canvas.draw_line(a,b,Color(.84,1.,.95,alpha),3.,true)
			"gun":
				combat_canvas.draw_circle(b,3.+4.*alpha,Color(1.,.56,.14,alpha*.58))
				combat_canvas.draw_circle(b,2.4,Color(1.,.97,.78,alpha))
				combat_canvas.draw_line(b-Vector2(0,68.+30.*alpha),b,Color(1.,.81,.32,alpha),2.,true)
			"warning":
				var remaining := clampf((float(effect.end)-state.watch.time)/.55,0.,1.)
				var rocket := b-Vector2(0,remaining*150.)
				combat_canvas.draw_arc(b,22.,0.,TAU,32,Color(1.,.60,.28,.8),2.,true)
				combat_canvas.draw_line(rocket-Vector2(0,22),rocket,Color(1.,.65,.23,.7),5.,true)
				combat_canvas.draw_circle(rocket,5.,Color("#f5d69c"))
			"blast":
				combat_canvas.draw_circle(b,22.+(1.-alpha)*16.,Color(1.,.46,.13,alpha*.48))
				combat_canvas.draw_arc(b,32.+(1.-alpha)*20.,0.,TAU,32,Color(1.,.84,.39,alpha),4.,true)
				for i in 8:
					var dir := Vector2.from_angle(i*TAU/8.)
					combat_canvas.draw_line(b+dir*(14.+(1.-alpha)*18.),b+dir*(23.+(1.-alpha)*28.),Color(1.,.75,.28,alpha),3.,true)
			"boss_warning":
				combat_canvas.draw_arc(b,28.,0.,TAU,32,Color(1.,.36,.22,.85),3.,true)
			"slam","jam","rally":
				var tint := Color(.57,.84,1.,alpha) if effect.kind=="jam" else Color(1.,.55,.29,alpha)
				combat_canvas.draw_arc(b,30.+(1.-alpha)*25.,0.,TAU,32,tint,3.,true)

func _night_hud() -> void:
	narrator = _notice_panel(self,Color("#a58d61"))
	narrator.name = "FieldNarration"
	chapter = _notice_label(narrator,Color("#ffcf83"),true)
	line = _notice_label(narrator)
	skip = _button(self,"Saltar  ›",Rect2(0,0,97,46),_end_story)
	combat_canvas = Control.new()
	combat_canvas.size = size
	combat_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(combat_canvas)
	combat_canvas.draw.connect(_draw_combat)
	night_top = _panel(self,Rect2(0,0,358,76),Color("#263c49"),Color("#182a35"),12)
	var moon := _icon(night_top,GLYPHS.night,Rect2(17,38,24,24))
	moon.name = "NightStart"
	moon.modulate = Color("#d0e6ff")
	night_title = _cartoon_label(night_top,"",Rect2(51,7,256,33),20,INK,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var rail_ := _panel(night_top,Rect2(53+83*i,45,75,10),Color("#14232d"),Color("#15232d"),3)
		wave_bars.append(rail_)
		var fill := ColorRect.new()
		fill.mouse_filter = MOUSE_FILTER_IGNORE
		fill.size = Vector2(0,10)
		rail_.add_child(fill)
		wave_fills.append(fill)
	var dawn := _icon(night_top,preload("res://assets/ui/dawn.svg"),Rect2(317,38,24,24))
	dawn.name = "NightFinish"
	dawn.modulate = YELLOW
	boss_panel = _panel(self,Rect2(0,0,270,43),Color("#493644"),Color("#c48b69"),9)
	boss_name = _label(boss_panel,"",Rect2(10,3,200,21),13,INK)
	boss_life = _label(boss_panel,"",Rect2(210,3,50,21),11,INK,true,HORIZONTAL_ALIGNMENT_RIGHT)
	var boss_rail := _panel(boss_panel,Rect2(10,27,250,8),Color("#241f2b"),Color("#241f2b"),3)
	boss_meter = ColorRect.new()
	boss_meter.color = Color("#e27559")
	boss_meter.mouse_filter = MOUSE_FILTER_IGNORE
	boss_meter.size = Vector2(250,8)
	boss_rail.add_child(boss_meter)
	boss_panel.hide()
	night_bottom = _panel(self,Rect2(0,0,358,110),Color("#263c49"),Color("#182a35"),12)
	night_icon = _icon(night_bottom,GLYPHS.energy,Rect2(12,9,24,24))
	night_icon.modulate = Color("#98e2a1")
	var rail := _panel(night_bottom,Rect2(40,12,235,14),Color("#13232d"),Color("#14232d"),5)
	energy_fill = ColorRect.new()
	energy_fill.color = Color("#8bd58b")
	energy_fill.size = Vector2(235,14)
	energy_fill.mouse_filter = MOUSE_FILTER_IGNORE
	rail.add_child(energy_fill)
	energy_text = _label(night_bottom,"",Rect2(40,9,235,20),10,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	aurora_gauge = Control.new()
	aurora_gauge.name = "Aurora"
	aurora_gauge.position = Vector2(168,4)
	aurora_gauge.size = Vector2(111,32)
	aurora_gauge.mouse_filter = MOUSE_FILTER_IGNORE
	night_bottom.add_child(aurora_gauge)
	_icon(aurora_gauge,preload("res://assets/ui/aurora.svg"),Rect2(0,0,31,31))
	_label(aurora_gauge,"Aurora",Rect2(36,0,74,16),12,Color("#8affdf"))
	aurora_status = _label(aurora_gauge,"",Rect2(36,15,74,16),10)
	speed_button = _pause_button(night_bottom,"1×",Rect2(284,7,62,30),_night_speed)
	for i in 3:
		var b := _pause_button(night_bottom,"",Rect2(13+111*i,42,103,54),_pick_arm.bind(i))
		arm_buttons.append(b)
		_icon(b,arm_icons[i],Rect2(4,8,31,31))
		_label(b,["Cuchilla","Metralleta","Misil"][i],Rect2(34,7,65,21),12)
		_label(b,"",Rect2(34,27,65,17),10,MUTED).name = "ArmStatus"
	night_dog = _label(night_top,"",Rect2(47,58,264,16),10,MUTED,true,HORIZONTAL_ALIGNMENT_CENTER)
	night_stats = _label(night_bottom,"",Rect2(13,96,330,12),9,MUTED,true,HORIZONTAL_ALIGNMENT_CENTER)

func _night_speed() -> void:
	fast_night = not fast_night
	speed_button.text = "2×" if fast_night else "1×"

func _show_watch() -> void:
	var w := state.watch
	var hud_scale := minf(1.,(size.x-20.)/358.)
	night_top.scale = Vector2.ONE*hud_scale
	night_bottom.scale = Vector2.ONE*hud_scale
	boss_panel.scale = Vector2.ONE*hud_scale
	night_top.position = Vector2((size.x-358.*hud_scale)*.5,maxf(14,top.position.y+52*top.scale.y))
	night_bottom.position = Vector2(night_top.position.x,bottom.position.y+844.-110.*hud_scale-16.)
	night_title.text = "NOCHE %d" % state.day
	aurora_gauge.visible = w.aurora_online
	var span := 118. if w.aurora_online else 235.
	energy_fill.get_parent().size.x = span
	if energy_text.size.x!=span:
		energy_text.size.x = span
		energy_text.set_meta("fit_box",energy_text.size)
	energy_fill.size.x = span*clampf(w.combat_energy/maxf(1.,w.energy_max),0.,1.)
	energy_fill.color = Color("#8bd58b") if w.combat_energy>w.energy_max*.3 else Color("#ed9b52")
	energy_text.text = "%d / %d" % [int(w.combat_energy),int(w.energy_max)]
	for i in 3:
		var button := arm_buttons[i]
		button.disabled = w.arsenal[i]==0
		button.modulate = Color("#ffffff") if i==selected_arm else Color("#a5bac4")
		var style := button.get_theme_stylebox("normal") as StyleBoxFlat
		style.border_color = YELLOW if i==selected_arm else Color("#162735")
		style.bg_color = Color("#765231") if i==selected_arm else Color("#38566b")
		button.get_node("ArmStatus").text = "Bloqueada" if button.disabled else ("Calor %d%%" % int(w.heat) if i==1 else ("%.1f s" % w.arm_wait[i] if w.arm_wait[i]>.1 else "Lista"))
	for i in 3:
		var total := 0
		var resolved := 0
		for enemy in w.enemies:
			if enemy.wave==i+1:
				total += 1
				if enemy.state=="done":
					resolved += 1
		wave_fills[i].size.x = 75.*float(resolved)/maxi(1,total)
		wave_fills[i].color = Color("#8ec99b") if resolved==total else YELLOW
		wave_bars[i].modulate = Color.WHITE if i==w.wave-1 else Color("#b4c2c7")
	# In portrait the eastern crossing is directly under the old second
	# card. Fold the live meter into the title slot, not the playable lane.
	boss_panel.hide()
	if not _story_open():
		for enemy in w.enemies:
			if enemy.has("boss") and enemy.state not in ["waiting","done"]:
				boss_panel.show()
				boss_name.text = Raids.BOSS_NAMES[enemy.boss]
				boss_life.text = "%d/%d" % [enemy.hp,enemy.max]
				boss_meter.size.x = 250.*clampf(float(enemy.hp)/enemy.max,0.,1.)
				break
	var compact := boss_panel.visible and size.y>size.x
	night_title.visible = not compact
	boss_panel.self_modulate.a = 0. if compact else 1.
	boss_panel.position = night_top.position+Vector2(44,0 if compact else 81)*hud_scale
	if compact:
		boss_name.text = "Noche %d · %s"%[state.day,boss_name.text]
	# Leave room for the visible hammer on approach, not just its aim point.
	# Move the wave row and its icons together; the header must not grow
	# back across the playing field when a Firefly starts charging.
	for i in 3:
		wave_bars[i].position.y = 41. if compact else 45.
		wave_bars[i].size.y = 8. if compact else 10.
		wave_fills[i].size.y = wave_bars[i].size.y
	for glyph: String in ["NightStart","NightFinish"]:
		var icon := night_top.get_node(glyph) as TextureRect
		icon.position.y = 35. if compact else 38.
		icon.size = Vector2.ONE*(18. if compact else 24.)
	night_dog.visible = not compact and (not state.passive_watch or state.day%5==0)
	night_top.size.y = 54. if compact else 76.
	night_dog.text = Raids.BOSS_NAMES[(int(state.day/5)-1)%3]+" · última oleada" if state.day%5==0 else ("Desliza para cortar" if selected_arm==0 else ("Mantén para disparar" if selected_arm==1 else "Toca el suelo para lanzar"))
	if w.aurora_online and not state.passive_watch:
		var surge := w.charging_firefly()
		var ready := w.aurora_wait<=.0001 and w.combat_energy>=Raids.AURORA_COST
		aurora_gauge.modulate = Color.WHITE if selected_arm==0 and (ready or surge) else Color("#abb9c5")
		if selected_arm!=0:
			aurora_status.text = "Con cuchilla"
		elif surge:
			aurora_status.text = "¡Invierte!"
		elif w.aurora_wait>.0001:
			aurora_status.text = "%.1f s"%w.aurora_wait
		else:
			aurora_status.text = "Toque · %d"%Raids.AURORA_COST if ready else "Sin carga"
		if surge:
			night_dog.text = "Luciérnaga · toca el núcleo para invertir" if selected_arm==0 else "Luciérnaga · elige Cuchilla y toca el núcleo"
		elif selected_arm==0 and (state.day%5!=0 or w.wave==1):
			night_dog.text = "Toca para enlazar · desliza para cortar"
	night_stats.text = night_dog.text if compact and w.charging_firefly() and not state.passive_watch else (
		"%d frenados   ·   %d brechas   ·   −%s" % [w.stopped,w.gaps(),Yard.money(w.lost)])
	if w.barks!=last_bark:
		last_bark = w.barks
		_play("dog_alert")

func _hud() -> void:
	var night := state.phase=="night"
	var bridge_shot: bool = not night and world.bridge_following and overlay_name==""
	var cinematic: bool = state.blackout_left>0. or bridge_shot or (not night and world.freight_shot>=0 and overlay_name=="")
	top.visible = not cinematic
	vault_note.visible = night and state.watch.blocked_cash>0
	if vault_note.visible:
		vault_note.text = "%d a salvo" % state.watch.blocked_cash
	top.get_node("YardSettings").visible = not _story_open()
	pump_pause_back.visible = state.in_pump or state.in_siding
	bottom.visible = not night and (not cinematic or bridge_shot)
	cargo_button.visible = not cinematic and not night and not state.indoors and not state.driving and overlay_name==""
	shift_dial.visible = not cinematic and not _story_open() and overlay_name==""
	shift_dial.set_cycle(night,state.night_clock/Raids.LIMIT if night else state.day_progress(),state.reduced,get_process_delta_time())
	narrator.visible = not cinematic and _story_open()
	skip.visible = narrator.visible
	if narrator.visible:
		_layout_narrator()
	skip.position = Vector2(size.x-115,maxf(18.,top.position.y))
	night_top.visible = night and not cinematic and not _story_open()
	night_bottom.visible = night_top.visible and not state.passive_watch
	if not night_top.visible:
		boss_panel.hide()
	if cinematic:
		_hud_gate()
		status_panel.hide()
		intro_card.hide()
		gain_pill.hide()
		world.set_interaction_highlights([])
		return
	if night:
		_hud_gate()
		cash_label.text = Yard.money(maxi(0,state.cash-state.watch.lost))
		cash_label.add_theme_color_override("font_color",ALARM if state.watch.lost>0 else Color("#fff0cf"))
		intro_card.hide()
		status_panel.hide()
		gain_pill.hide()
		world.set_interaction_highlights([])
		_show_watch()
		return
	if freight_hint_pending and overlay_name=="" and not state.indoors:
		freight_hint_pending = false
		shift_notice = FREIGHT_HINT
		shift_notice_time = 5.
	cash_label.text = Yard.money(roundi(cash_visible))
	var quote: Dictionary = state.nearby_sale_quote() if overlay_name=="" else {}
	var barge_full := state.near_barge_spares() and state.capacity()-state.kg()<Shore.BARGE_SPARES_KG
	var near_toll: int = state.near_freight()
	var crane_hold: bool = overlay_name=="" and state.crane_repair_hold
	var machine_occupied := state.shovel.occupied or state.active_machine()!=null
	var riding_bike := state.driving and not machine_occupied
	var at_station := (
		near_toll>=0 or crane_hold or barge_full or (state.near(Yard.SCALE) and (not quote.is_empty() or state.mass_pending>0))
		or (state.near(Yard.VAULT) and state.cash_claim>0) or state.nearby_panel()>=0
		or state.near_car() or state.near_loader()
		or state.boat.can_board(state) or state.digger.can_board(state)
	)
	status_panel.visible = overlay_name=="" and (jump_armed or shift_notice_time>0 or machine_occupied or (not riding_bike and at_station))
	status_panel.modulate.a = minf(1.,shift_notice_time/.45) if shift_notice_time>0 and shift_notice in [FREIGHT_HINT,MERCHANT_NOTICE] and not state.reduced else 1.
	if jump_armed:
		var cap := state.jump_charge_cap()
		if jump_hold>=cap-.001:
			status_label.text = "Salto N%d · Arrastra y suelta" % state.jump_boots
		elif jump_hold>Yard.JUMP_CHARGE_BASE:
			status_label.text = "Sobrecarga N%d · %d%%" % [state.jump_boots,roundi(100.*inverse_lerp(Yard.JUMP_CHARGE_BASE,cap,jump_hold))]
		else:
			status_label.text = "Cargando salto N%d · %d%%" % [state.jump_boots,roundi(jump_hold/Yard.JUMP_CHARGE_BASE*100.)]
	elif shift_notice_time>0:
		status_label.text = Shore.CACHE_REWARDS[reward_id] if reward_id>=0 and shift_notice.is_empty() else shift_notice
	elif state.boat.occupied:
		status_label.text = _boat_status()
	elif near_toll>=0:
		if state.freight.building==near_toll:
			status_panel.hide()
		elif not state.freight.repaired(near_toll):
			status_label.text = ("Reparar el carro" if near_toll in [1,2] else "Reparar el teleférico")+" · "+Yard.money(Yard.Freight.COSTS[near_toll])
		else:
			var load_kg: int = state.freight_load()
			if state.freight.station_busy(near_toll):
				status_label.text = "Lote en camino a la prensa"
				# The short receipt already names this same shipment and includes the weight.
				if near_toll==freight_receipt_at and receipt_time>0. and receipt_text==freight_receipt_text:
					status_panel.hide()
			else:
				status_label.text = "Enviar %d kg a la prensa" % load_kg if load_kg>0 else "Tolva lista. Trae chatarra."
		if near_toll==1 and status_panel.visible:
			status_label.text = "T-02 · "+status_label.text
	elif state.mass_pending>0:
		status_label.text = "En la Mandíbula: %d kg · %s · %d s" % [state.mass_pending,Yard.money(state.money_pending),maxi(1,ceili(state.process_left))]
	elif crane_hold:
		status_label.text = "Sal y vuelve para vender."
	elif state.active_machine()!=null:
		var machine := state.active_machine()
		var hint := "Toca el depósito"
		if machine.at_base():
			hint = "Toca para descargar" if machine.cargo>0 else "Toca para bajar"
		status_label.text = "Excavadora · %d/%d · %s" % [machine.cargo,machine.capacity(),hint]
	elif state.boat.can_board(state) or state.digger.can_board(state):
		var machine := state.boat if state.boat.can_board(state) else state.digger
		status_label.text = "Toca para subir" if machine.repaired else "Reparar barco" if machine.marine else "Reparar excavadora"
	elif state.shovel.occupied:
		var hint := "Toca la prensa" if state.shovel.can_dump(state) else "Toca para bajar"
		if state.shovel.charge<=0. and not state.shovel.can_dump(state):
			hint = "Busca una batería"
		status_label.text = "%d%% · %d/%d kg · %s" % [ceili(state.shovel.charge),state._mass(state.shovel.cargo),state.shovel.capacity(),hint]
	elif state.near_loader():
		status_label.text = "Subir a la pala" if state.shovel.repaired else "Reparar pala"
	elif state.near_car():
		status_label.text = "Toca para subir" if state.car_repaired else "Reparar moto"
	elif state.nearby_panel()>=0:
		status_label.text = "Reparar valla · %s" % Yard.money(state.fence_repair_cost(state.nearby_panel()))
	elif barge_full:
		status_label.text = "Haz hueco · 15 kg"
	elif not quote.is_empty() and state.cash_claim==0:
		status_label.text = "Saco: %s · %d kg" % [Yard.money(quote.total),int(quote.kg)]
	else:
		status_label.text = "Caja llena · %s pendiente" % Yard.money(state.cash_claim)
	_hud_guide(night)
	gain_pill.visible = receipt_time>0 and overlay_name=="" and not receipt_text.is_empty()
	gain_pill.modulate.a = 1.0 if state.reduced else minf(1,receipt_time/.28)
	receipt.text = receipt_text
	_layout_field_notices()
	_hud_gate()
	cash_label.add_theme_color_override("font_color",Color("#cfeca5") if receipt_time>0 else YELLOW)
	world.set_interaction_highlights(_available_objects())

func _notice_panel(parent: Control, stroke := Color("#769184")) -> Panel:
	# Same ink, warm type and soft border as the port conversation, without
	# a speaker header or controls pretending these are dialogue.
	return _panel(parent,Rect2(),Color("#182931f5"),stroke,12)

func _notice_label(parent: Control, tint := Color("#f6ead1"), bold := false) -> Label:
	var label := _label(parent,"",Rect2(),18,tint,bold)
	fitted_text.erase(label) # These cards fit their copy, not the reverse.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	label.add_theme_constant_override("line_spacing",2)
	return label

func _notice_point(physical: float, local_scale := 1.) -> int:
	return maxi(17,ceili(physical/maxf(.25,notice_pixels*local_scale)))

func _notice_font(label: Label) -> Font:
	var font := label.get_theme_font("font")
	if "●" in label.text and (font==FACE or font==BOLD):
		font = bold_money if font==BOLD else regular_money
		label.add_theme_font_override("font",font)
	return font

func _notice_single_width(label: Label, point: int) -> float:
	return ceilf(_notice_font(label).get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x)

func _notice_text(label: Label, at: Vector2, width: float, point: int) -> float:
	label.position = at
	var key := [label.text,width,point]
	if label.get_meta("notice_fit",[])==key:
		return label.size.y
	var font := _notice_font(label)
	label.add_theme_font_size_override("font_size",point)
	label.size.x = width
	var rows := maxi(1,label.get_line_count())
	var height := ceilf(font.get_height(point)*rows)+label.get_theme_constant("line_spacing")*(rows-1)+6.
	label.size.y = height
	label.set_meta("notice_fit",key)
	return height

func _layout_field_notices() -> void:
	var y := 58.
	var span := minf(430.,notice_safe.size.x/top.scale.x-28.)
	var left := (390.-span)*.5
	var point := _notice_point(15.,top.scale.y)
	if status_panel.visible:
		var installed := reward_id>=0 and shift_notice.is_empty() and shift_notice_time>0. and not jump_armed
		reward_icon.visible = installed
		reward_title.visible = installed
		reward_badge.visible = installed and not reward_badge.text.is_empty()
		status_panel.position = Vector2(left,y)
		if installed:
			# On a short landscape phone the normal HUD column is narrow, even
			# though there is spare room to either side. Widen only this receipt.
			var available := notice_safe.size.x/top.scale.x-28.
			var short_wide := size.x>size.y and get_window().size.y<410
			var column := 98. if short_wide else 66.
			# On narrow portrait screens the scaled badge can read as the
			# first word of the effect. Keep its icon and label in place.
			var copy_x := column+(9. if reward_badge.visible and size.x<=size.y and get_window().size.x<=360 else 0.)
			var width := minf(available,maxf(_notice_single_width(reward_title,point+2),_notice_single_width(status_label,point))+copy_x+15.)
			if width>span: status_panel.position.x = (390.-width)*.5
			var title_h := _notice_text(reward_title,Vector2(copy_x,6),width-copy_x-12.,point+2)
			var body_h := _notice_text(status_label,Vector2(copy_x,6+title_h),width-copy_x-12.,point)
			var icon_side := 82. if short_wide else (40. if reward_badge.visible else 52.)
			var badge_h := 0.
			if reward_badge.visible:
				var point_small := _notice_point(11.,top.scale.y)
				reward_badge.add_theme_font_size_override("font_size",point_small)
				badge_h = reward_badge.get_theme_font("font").get_height(point_small)+3.
			var column_h := icon_side+badge_h
			status_panel.size = Vector2(width,maxf(12.+title_h+body_h,column_h+8.))
			var top_y := (status_panel.size.y-column_h)*.5
			reward_icon.size = Vector2.ONE*icon_side
			reward_icon.position = Vector2((column+6.-icon_side)*.5,top_y)
			if reward_badge.visible:
				reward_badge.position = Vector2(6.,top_y+icon_side)
				reward_badge.size = Vector2(column-6.,badge_h)
		else:
			var width := minf(span,maxf(116.,_notice_single_width(status_label,point)+32.))
			status_panel.size = Vector2(width,_notice_text(status_label,Vector2(14,5),width-28.,point)+10.)
		y = status_panel.position.y+status_panel.size.y+7.
	if intro_card.visible:
		intro_card.position = Vector2(left,y)
		var title_h := _notice_text(intro_title,Vector2(53,8),span-65.,point+2)
		var body_h := _notice_text(intro_line,Vector2(53,8+title_h),span-65.,point)
		var height := maxf(57.,8.+title_h+body_h+9.)
		if intro_meter.visible:
			height += 4.
			intro_meter.position = Vector2(12,height-6.)
			intro_meter.size.x = clampf(float(state.cash)/Yard.INTRO_GOAL,0.,1.)*(span-24.)
		intro_card.size = Vector2(span,height)
		y = intro_card.position.y+intro_card.size.y+7.
	if gain_pill.visible:
		var width := minf(span,maxf(99.,_notice_single_width(receipt,point)+32.))
		gain_pill.position = Vector2(left,y)
		gain_pill.size = Vector2(width,_notice_text(receipt,Vector2(14,5),width-28.,point)+10.)
		y = gain_pill.position.y+gain_pill.size.y+7.
	notice_rail_end = y

func _layout_narrator() -> void:
	var width := minf(510. if size.x>size.y else 430.,notice_safe.size.x-30.)
	var chapter_h := _notice_text(chapter,Vector2(15,9),width-30.,_notice_point(13.))
	var body_y := 9.+chapter_h
	narrator.size = Vector2(width,body_y+_notice_text(line,Vector2(15,body_y),width-30.,_notice_point(15.))+11.)
	narrator.position = Vector2(notice_safe.get_center().x-width*.5,notice_safe.end.y-narrator.size.y-28.)

func _boat_status() -> String:
	var boat := state.boat
	var prefix := "Barco · %d/%d · " % [boat.cargo,boat.capacity()]
	if boat.target>=0:
		return prefix+"Izando…"
	if boat.at_base() and boat.cargo>0:
		return prefix+("Prensa ocupada" if state.mass_pending>0 else "Toca para descargar")
	var dock := boat.dock_index(state)
	if dock>=0:
		return prefix+"Atracar · "+Yard.Arch.PORTS[dock][0]
	if boat.cargo>=boat.capacity():
		return "Bodega llena · Descarga en el Cementerio"
	for i in boat.sources().size():
		if not boat.extracted & (1<<i) and boat.at.distance_to(boat.sources()[i])<=2.35:
			return prefix+"Toca el aro para izar"
	return prefix+("Descarga en el Cementerio" if boat.cargo>0 else "Busca los aros amarillos")

func _hud_gate() -> void:
	var available: bool = not state.indoors and world.freight_shot<0 and overlay_name=="" and state.phase=="day" and state.energy>0 and not state.driving and state.at_gate()
	gate_card.visible = available and state.construction<=0.
	gate_skip.visible = available and state.construction>0.
	if not gate_card.visible:
		return
	var edge: Vector2 = _combat_screen(Yard.Road.GATES[state.zone])
	gate_name.text = Yard.WORKS[state.zone]
	gate_cost.text = Yard.money(state.price("zone")).replace(" "," ")
	var requirement := state.requirement("zone")
	gate_hint.text = ("Reparar compuerta y subestación" if state.zone==1 else "Toca para construir") if requirement.is_empty() else requirement.replace("Palanca N","Palanca N")
	var point := _notice_point(15.)
	var cost_width := maxf(76.,_notice_single_width(gate_cost,point)+4.)
	var name_width := _notice_single_width(gate_name,point+1)+4.
	var width := minf(maxf(410.,name_width+cost_width+34.),notice_safe.size.x-30.)
	var stacked := name_width>width-cost_width-34. or cost_width>width-24.
	var name_height := _notice_text(gate_name,Vector2(12,8),width-24. if stacked else width-cost_width-34.,point+1)
	var cost_y := 9.+name_height if stacked else 8.
	cost_width = minf(cost_width,width-24.)
	var cost_height := _notice_text(gate_cost,Vector2(width-cost_width-12.,cost_y),cost_width,point)
	var hint_y := 1.+maxf(8.+name_height,cost_y+cost_height)
	gate_card.size = Vector2(width,hint_y+_notice_text(gate_hint,Vector2(12,hint_y),width-24.,point)+9.)
	var left := clampf(edge.x-width*.5,notice_safe.position.x+14.,notice_safe.end.x-width-14.)
	var high := notice_safe.end.y-gate_card.size.y-16.
	var low := minf(high,top.position.y+(notice_rail_end+12.)*top.scale.y)
	var yy := clampf(edge.y-gate_card.size.y-18.,low,high)
	# If the clamp would cover the projected object, put the notice below it.
	if yy+gate_card.size.y>edge.y-8. and edge.y+18.<=high:
		yy = maxf(low,edge.y+18.)
	gate_card.position = Vector2(left,yy)

func _unlock_gate() -> void:
	if not state.advance_work(Yard.BUILD_SECONDS):
		if not state.begin_work():
			_play("refuse")
			return
		route.cancel()
		if not state.reduced:
			world.begin_bridge_camera(state.zone)
	_flush_event()
	_hud_gate()

func _port_objective() -> bool:
	return state.day>=2 and state.arms_port_day==0 and (state.day==2 or state.zone==0)

func _hud_guide(night: bool) -> void:
	if state.indoors:
		status_panel.hide()
		if state.in_pump or state.in_siding:
			intro_card.hide()
			return
		intro_card.visible = overlay_name==""
		intro_meter.hide()
		intro_icon.texture = BED_ART
		intro_title.text = "Cabaña del desguace"
		intro_line.text = "Cama a la izquierda. Salida abajo."
		if state.at_bed():
			intro_line.text = "Descansando…" if state.can_close() else ("Esperando a la prensa…" if state.mass_pending>0 else "Toca la cama para descansar.")
		return
	var tired := state.energy<=0 and not night
	intro_card.visible = not night and (tired or state.intro_step<Yard.Intro.DONE or _port_objective()) and overlay_name==""
	intro_meter.visible = not tired and state.intro_step==Yard.Intro.BOOTS
	if tired:
		intro_icon.texture = BED_ART
		intro_title.text = "Sin energía"
		intro_line.text = "Descansa o compra +35 de energía por ● 45." if state.vending and state.cash>=Yard.DRINK_COST else "Sigue la flecha a la cama del cobertizo."
		if state.kg()>0:
			intro_icon.texture = GLYPHS.press
			intro_line.text = "Aún puedes vender la chatarra que llevas."
		elif state.mass_pending>0:
			intro_line.text = "La Mandíbula sigue con tu última carga."
		return
	if state.intro_step==Yard.Intro.DONE and _port_objective():
		intro_icon.texture = GLYPHS.repair
		intro_title.text = "Día 2 · Repara el puerto" if state.day==2 else "Repara el puerto"
		intro_line.text = "En la costa este. Coste: " + Yard.money(Yard.ARMS_PORT_PRICE).replace(" "," ")
		return
	match state.intro_step:
		Yard.Intro.PICK:
			intro_icon.texture = INTRO_PART
			intro_title.text = "Recoge chatarra · 1/3"
			intro_line.text = "Pasa junto a las piezas para recogerlas."
		Yard.Intro.SELL:
			intro_icon.texture = GLYPHS["press"]
			if state.mass_pending > 0:
				intro_title.text = "Triturando · 2/3"
				intro_line.text = "Sigue recogiendo." if state.kg()<state.capacity() else "Espera a que termine."
			elif state.kg()==0:
				intro_icon.texture = INTRO_PART
				intro_title.text = "Recoge otra carga · 2/3"
				intro_line.text = "Vuelve a la prensa cuando tengas chatarra."
			else:
				intro_title.text = "Vende tu primera carga · 2/3"
				intro_line.text = "Acércate a la Mandíbula o tócala."
		Yard.Intro.BOOTS:
			intro_icon.texture = BOOT_ART
			intro_title.text = "Compra las botas · 3/3" if state.cash>=Yard.INTRO_GOAL else "Ahorra para las botas · 3/3"
			if state.cash>=Yard.INTRO_GOAL:
				intro_line.text = "Toca el puesto de mejoras."
			elif state.boots_funded_by_sale():
				intro_line.text = "Con este cobro podrás pagar las botas." if state.mass_pending>0 else "Vende la carga y te dará para las botas."
			else:
				var next := "Recoge otra carga"
				if state.kg()>=state.capacity()-1:
					next = "Vende tu carga" if state.mass_pending==0 else "Espera a que termine la prensa"
				var progress := ("%s / %d" % [Yard.money(state.cash),Yard.INTRO_GOAL]).replace(" "," ")
				intro_line.text = next+"\n"+progress

func _update_intro_target(dt := 0.) -> void:
	intro_pointer.hide()
	west_mark.hide()
	if _update_west_hint(dt):
		return
	if state.indoors:
		return
	if not intro_card.visible or state.phase=="night":
		return
	var target := Vector2.ZERO
	intro_pointer.modulate = YELLOW
	if state.energy<=0 and state.kg()>0:
		target = Yard.SCALE
		if state.crane and state.position.distance_squared_to(Shore.CRANE)<state.position.distance_squared_to(target):
			target = Shore.CRANE
	elif state.energy<=0:
		var usable := state.vending and state.cash>=Yard.DRINK_COST
		target = Yard.VEND if usable and state.position.distance_squared_to(Yard.VEND)<state.position.distance_squared_to(Yard.REST) else Yard.REST
	elif state.intro_step==Yard.Intro.DONE and _port_objective() and state.cash>=Yard.ARMS_PORT_PRICE:
		target = Yard.ARMS_PORT
	elif state.intro_step == Yard.Intro.BOOTS and state.cash>=Yard.INTRO_GOAL:
		target = Yard.SHOP
	elif state.mass_pending>0 and state.boots_funded_by_sale():
		return
	elif state.mass_pending==0 and state.kg()>0 and (state.intro_step == Yard.Intro.SELL or (state.intro_step==Yard.Intro.DONE and _port_objective() and state.kg()>=state.capacity()-1) or (state.intro_step == Yard.Intro.BOOTS and (state.kg()>=state.capacity()-1 or state.boots_funded_by_sale()))):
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
	_point_intro_at(target)

func _update_west_hint(dt: float) -> bool:
	if not west:
		return false
	if state.phase!="day" or state.arms_port_day!=state.day or state.zone!=0 or state.energy<=0 or state.indoors or state.driving or state.construction>0.:
		west = null
		return false
	# A voluntary route or an active action takes precedence over the suggestion.
	if state.jump_left>0. or not route.path.is_empty() or world.bridge_following or world.freight_shot>=0:
		west = null
		return false
	if overlay_name!="" or pause_reasons!=0 or not top.visible or world.merchant_scene:
		return false
	var first := west.at==Vector2.INF
	if not west.advance(state,dt):
		west = null
		return false
	if first:
		west_icon.texture = GLYPHS[west.glyph] if west.source<0 else PartArt.icon(int(state.sites[west.source].part))
	_point_intro_at(west.at,true)
	var alpha := smoothstep(0.,.65,west.left)
	intro_pointer.modulate = Color(YELLOW,alpha)
	var center := intro_pointer.position+intro_pointer.pivot_offset+Vector2.DOWN.rotated(intro_pointer.rotation)*38.
	west_mark.position = (center-west_mark.size*.5).clamp(Vector2(5,5),size-west_mark.size-Vector2(5,5))
	west_mark.modulate.a = alpha
	west_mark.show()
	return true

func _point_intro_at(target: Vector2,dock := false) -> void:
	var screen_at: Vector2 = world.cam.unproject_position(Vector3(target.x,.3,target.y))
	if dock:
		# Project from the render surface into HUD coordinates, including Fluidez.
		screen_at *= world.size/Vector2(world.viewport.size)
	intro_pointer.scale = Vector2.ONE*(1.45 if dock else 1.)
	var rail_floor := top.position.y+maxf(157.,notice_rail_end+26.)*top.scale.y
	var bottom_limit := size.y-135.
	var bounded := Vector2(clampf(screen_at.x,22.0,size.x-24.0),clampf(screen_at.y,minf(rail_floor,bottom_limit),bottom_limit))
	intro_pointer.position = bounded-Vector2(13,25)
	intro_pointer.rotation = (screen_at-bounded).angle()+PI*.5 if bounded.distance_squared_to(screen_at)>9 else PI
	intro_pointer.visible = true

func _available_objects() -> Array[String]:
	var result: Array[String] = []
	if state.phase!="day" or overlay_name!="" or pause_reasons!=0:
		return result
	if state.indoors:
		if state.in_siding:
			result.append("siding_exit")
			return result
		if state.in_pump:
			var key := state.pump_control()
			if key!="":
				result.append(key)
			return result
		if state.at_bed() and state.can_close(true):
			result.append("cot")
		return result
	for machine in [state.boat,state.digger]:
		if machine.occupied:
			if machine.marine and machine.target>=0:
				return result
			result.append(machine.id())
			if machine.marine and machine.dock_index(state)>=0:
				result.append("dock_%d" % machine.dock_index(state))
			if machine.marine and machine.cargo>=machine.capacity():
				return result
			for i in machine.sources().size():
				if not machine.extracted & (1<<i) and machine.at.distance_to(machine.sources()[i])<=2.35:
					result.append(machine.id()+str(i))
			return result
		if machine.can_board(state):
			result.append(machine.id())
			if machine.marine:
				result.append("dock_%d" % machine.dock_index(state))
	var near_toll: int = state.near_freight()
	if near_toll>=0:
		result.append("freight_%d" % near_toll)
	if state.shovel.occupied:
		if state.shovel.dump_left<=0.:
			if state.shovel.can_dump(state):
				result.append("press")
			result.append("loader")
		return result
	if state.near_loader():
		result.append("loader")
	for i in state.nearby_drop_indices():
		result.append("drop_%d" % i)
	if state.driving:
		result.append("car")
		return result
	for id in Yard.Siding.DOORS.size():
		if Yard.Siding.at_door(state,id):
			result.append("workshop_%d"%id)
	if state.can_enter_pump() and state.near(Yard.Pump.DOOR):
		result.append("pump_door")
	if state.near_car():
		result.append("car")
	if state.near_arms_port() and state.merchant_state() not in ["approaching","mooring"]:
		result.append("arms_port")
	if state.nearby_panel()>=0:
		result.append("mend")
	if state.near_vending():
		result.append("drink")
	var quote: Dictionary = state.nearby_sale_quote()
	if not quote.is_empty():
		if quote.port==Yard.Port.MAIN and state.near(Yard.SCALE):
			result.append("press")
	if state.near_stockroom():
		result.append("stockroom")
	if state.dynamo.at_counter(state):
		result.append("dynamo")
	if state.civic.enabled:
		for id: String in ["foundry","robotics","ramp"]:
			if _near_civic(id):
				result.append("civic_"+id)
	if state.energy<=0:
		return result
	if state.position.distance_squared_to(Yard.VAULT)<.82*.82:
		result.append("safe")
	if state.at_barge_moor():
		result.append("moor")
	if state.near(Shore.CRANE) and state.zone==3:
		result.append("crane")
	if state.near(Yard.SHOP):
		result.append("shop")
	if state.at_dispatch():
		result.append("dispatch")
	if state.nearby_cache()>=0:
		result.append("cache")
	if state.nearby_wreck()>=0:
		result.append("wreck")
	if state.at_gate():
		result.append("gate")
	return result

func _context() -> String:
	var nearby := _available_objects()
	return "" if nearby.is_empty() else nearby[0]

func _object_at(at: Vector2) -> String:
	if gate_card.visible and gate_card.get_global_rect().has_point(at):
		return "gate"
	var pixel := (at-world.global_position)*Vector2(world.viewport.size)/world.size
	if state.phase=="day" and not state.indoors and not state.driving and state.workers>0:
		var collector: int = world.collector_at_screen(pixel)
		if collector>=0 and collector<state.workers:
			return "collector_%d" % collector
	var keys := _available_objects()
	if state.in_siding and world.siding_room and not keys.is_empty():
		var slot:int = world.siding_room.socket(pixel)
		if slot>=0:
			return "siding_"+str(slot)
	if world.freight_shot<0 and not world.bridge_following:
		for id in Yard.Siding.DOORS.size():
			if Yard.Siding.accessible(state,id) and not keys.has("workshop_%d"%id):
				keys.append("workshop_%d"%id)
	# A remote tap on a control means approach it. Only nearby objects
	# receive a highlight; never consume a walk past the outside door.
	if state.in_pump:
		keys.assign(["pump_exit"])
		if state.pump_stage<2:
			keys.append("pump_rake" if state.pump_stage==0 else "pump_wheel")
	elif state.can_enter_pump() and not state.near(Yard.Pump.DOOR) and world.freight_shot<0 and not world.bridge_following:
		keys.append("pump_door")
	return world.interaction_at(pixel,keys)

func _can_charge_jump() -> bool:
	return move_finger!=-2 and not dragged and pressed_object=="" and state.can_jump() and world.freight_shot<0 and not world.bridge_following

func _jump(direction: Vector2, strength: float, overcharge := 0.) -> void:
	if overlay_name=="" and pause_reasons==0 and state.start_jump(direction,strength,overcharge):
		route.cancel()
		_play("spring",0.,.93+.2*strength)

func _input(e: InputEvent) -> void:
	# A premiere can interrupt a walk or a press. Track physical releases
	# even while the film owns input, or dialogue can wait for them forever.
	var pointer := -2
	if e is InputEventScreenTouch:
		pointer = e.index
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		pointer = -1
	if pointer!=-2:
		if e.is_pressed() and not e.is_canceled():
			purchase_pointers[pointer] = true
		else:
			purchase_pointers.erase(pointer)
	if is_instance_valid(opening_layer):
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			_finish_opening()
			get_viewport().set_input_as_handled()
		return
	if state.phase=="night" and not _story_open() and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if overlay_name=="":
			guide()
		else:
			_close()
		get_viewport().set_input_as_handled()
		return
	if state.phase=="night":
		if _story_open():
			if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
				_end_story()
				get_viewport().set_input_as_handled()
			return
		_combat_input(e)
		return
	if pause_reasons!=0:
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if overlay_name=="how":
			guide()
		elif overlay_name!="":
			_close()
		else:
			guide()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_B:
		if overlay_name=="cargo":
			_close()
		elif overlay_name=="":
			_show_backpack()
		get_viewport().set_input_as_handled()
		return
	if overlay_name != "":
		if overlay_name=="arms_port" and overlay.has_node("Card/MerchantLine") and e is InputEventKey and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			get_viewport().set_input_as_handled()
			if e.pressed and not e.echo and merchant_input_armed:
				if overlay.get_node("Card/CloseModal").has_focus():
					_close()
				else:
					_advance_merchant_line()
			return
		if overlay_name=="cargo" and is_instance_valid(cargo_menu) and cargo_menu.route_event(e):
			get_viewport().set_input_as_handled()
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
		if e.device == InputEvent.DEVICE_ID_EMULATION:
			var pause_button := top.get_node("YardSettings") as Button
			if move_finger==-2:
				for button in [pause_button,cargo_button,gate_skip]:
					if button.is_visible_in_tree() and button.get_global_rect().has_point(e.position):
						return # Owned by native GUI, not the walking gesture.
			get_viewport().set_input_as_handled()
			return
		if move_finger >= 0:
			return
		if e.pressed:
			_begin_touch(e.position,-1)
		else:
			_end_touch(-1,e.position)
	elif e is InputEventMouseMotion and move_finger == -1:
		_steer(e.position)
	elif e is InputEventKey and e.keycode==KEY_SHIFT and e.pressed and not e.echo:
		_jump(state.heading,.85)
	elif e is InputEventKey and e.physical_keycode==KEY_SPACE and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		_start_action()

func _begin_touch(at: Vector2,finger: int) -> void:
	if move_finger!=-2:
		return
	for control in [top,bottom]:
		for child in control.get_children():
			if child is Button and child.is_visible_in_tree() and child.get_global_rect().has_point(at):
				return
	pump_target = ""
	siding_target = -1
	route.cancel()
	move_finger = finger
	joystick_from = at
	jump_hold = 0.
	jump_armed = false
	dragged = false
	pressed_object = "pump_view" if world.pump_apron.shot>0. else _object_at(at)
	if pressed_object=="" and world.bridge_following:
		pressed_object = "bridge_view" # Own the release even if the shot ends first.
	get_viewport().set_input_as_handled()


func _walk_to(at: Vector2) -> void:
	if state.boat.occupied and state.boat.target>=0:
		return
	# A tap in a remote shot returns control without routing the robot across the island.
	if world.freight_shot>=0 or world.bridge_following:
		world.dismiss_work_camera()
		return
	var pixel := (at-world.global_position)*Vector2(world.viewport.size)/world.size
	var origin: Vector3 = world.cam.project_ray_origin(pixel)
	var direction: Vector3 = world.cam.project_ray_normal(pixel)
	if state.in_siding and state.station==Yard.Siding.LIGHT:
		var floor_hit:=Yard.Siding.Faro.ray_floor(origin-state.room_origin(),direction)
		if floor_hit.is_finite():
			route.plan(state,floor_hit)
		return
	if state.in_siding and state.station==Yard.Siding.WEATHER:
		var floor_hit:=Yard.Siding.WeatherLayout.ray_floor(origin-state.room_origin(),direction)
		if floor_hit.is_finite():
			route.plan(state,floor_hit)
		return
	var hit: Variant = Plane(Vector3.UP,0).intersects_ray(origin,direction)
	if hit is Vector3:
		var point: Vector3 = hit
		if state.indoors:
			point -= state.room_origin()
		route.plan(state,Vector2(point.x,point.z))

func _end_touch(finger: int,at: Vector2,canceled := false) -> void:
	if finger!=move_finger:
		return
	var armed := jump_armed
	var aim := at-joystick_from
	var charge := jump_hold
	jump_armed = false
	jump_hold = 0.
	var tapped := not armed and not canceled and not dragged and joystick_from.distance_to(at)<9.
	var target := pressed_object
	if state.in_pump and world.pump_room:
		world.pump_room.turn_preview = 0.
	pressed_object = ""
	move_finger = -2
	movement = Vector2.ZERO
	get_viewport().set_input_as_handled()
	if state.in_siding and target.begins_with("siding_") and target!="siding_exit":
		# A short drag on the selected component is equivalent to operating
		# its lever/handwheel once; tapping remains available on every device.
		if not canceled and ((tapped and _object_at(at)==target) or (dragged and aim.length()>=24.)):
			_use_siding(int(target.get_slice("_",1)))
		return
	if armed and not canceled and aim.length()>=11.:
		_jump(world.ground_direction(aim.normalized()),clampf(charge/Yard.JUMP_CHARGE_BASE+.18*aim.length()/110.,0.,1.),maxf(0.,charge-Yard.JUMP_CHARGE_BASE))
	if not canceled and dragged and state.in_pump and target!="" and target==state.pump_control():
		if target=="pump_rake" and aim.y< -23. and absf(aim.x)< -aim.y:
			_use_pump(target)
		elif target=="pump_wheel" and aim.length()>=16.:
			_use_pump(target,clampi(roundi(aim.length()/24.),1,3))
		return
	if tapped:
		if target=="pump_view":
			world.pump_apron.shot = 0.
		elif target=="bridge_view":
			if world.bridge_following:
				world.dismiss_work_camera()
		elif target!="" and _object_at(at)==target:
			_start_action(target)
		elif target=="":
			_walk_to(at)

func _steer(at: Vector2) -> void:
	if jump_armed:
		return
	if not dragged and at.distance_to(joystick_from)<8.:
		return
	dragged = true
	if state.in_siding and pressed_object.begins_with("siding_"):
		return
	if state.in_pump and pressed_object in ["pump_rake","pump_wheel"] and pressed_object==state.pump_control():
		if pressed_object=="pump_wheel":
			world.pump_room.turn_preview = minf(3.,at.distance_to(joystick_from)/24.)
		return
	var direction := (at-joystick_from)/39.0
	movement = Vector2.ZERO if direction.length()<.10 else direction.limit_length(1.0)

func _room_changed() -> void:
	if state.phase=="day":
		_play("hatch")
	_clear_touch()
	if not state.reduced:
		world.modulate.a = .15
		create_tween().tween_property(world,"modulate:a",1.0,.24)
	_save()

func _set_siding(slot:int) -> void:
	siding_target = -1
	if state.operate_station(slot):
		if state.station==Yard.Siding.GRID and state.station_open(state.station):
			state.films_seen["grid_pending"] = true
		world.worker.rotation.y = PI
		world._gesture("pickup",state)
		_play("wrench",-2.,.93 if slot==0 else 1.15)
		_save()

func _use_siding(slot:int) -> void:
	if state.room_position.distance_to(Yard.Siding.controls(state.station)[slot])>1.1:
		siding_target = slot
		route.plan(state,Yard.Siding.controls(state.station)[slot])
	else:
		_set_siding(slot)

func _use_pump(target:String,turns := 1) -> void:
	if pause_reasons!=0 or overlay_name!="" or state.phase!="day":
		return
	if target=="pump_door" and state.can_enter_pump():
		if state.near(Yard.Pump.DOOR):
			if state.enter_pump():
				_room_changed()
		else:
			var stop := Yard.Pump.landing(state)
			if stop.is_finite():
				if stop.distance_to(Yard.Pump.DOOR)<=Yard.REACH:
					route.plan(state,stop)
				else:
					# A parked vehicle may leave a passable slit narrower than
					# one route cell. Finish against the wall using normal collision.
					route.plan(state,Yard.Pump.DOOR)
					if not route.path.is_empty() and route.path[-1].distance_to(Yard.Pump.DOOR)<2.5:
						route.path.append(Yard.Pump.DOOR+Vector2.DOWN*.08)
		return
	if not state.in_pump:
		return
	if target!=state.pump_control():
		if target=="pump_exit":
			pump_target = target
			route.plan(state,Yard.Pump.EXIT)
		elif (target=="pump_rake" and state.pump_stage==0) or (target=="pump_wheel" and state.pump_stage==1):
			pump_target = target
			route.plan(state,Yard.Pump.EAST if target=="pump_rake" else Yard.Pump.WEST)
		return
	_clear_touch()
	if state.operate_pump(target,turns):
		if not state.in_pump:
			_room_changed()
			return
		world.worker.rotation.y = PI
		world._gesture("pickup",state)
		if target=="pump_wheel":
			_play("wrench",-2.,.83+.11*state.pump_notch)
		_flush_event()

func _start_action(target := "") -> void:
	if target.is_empty():
		target = _context()
	if target.begins_with("workshop_"):
		var id := int(target.get_slice("_",1))
		if state.enter_siding(id):
			_room_changed()
		elif Yard.Siding.accessible(state,id):
			route.plan(state,Yard.Siding.DOORS[id]+Vector2.DOWN*.48)
		return
	if target=="siding_exit" and state.in_siding:
		route.plan(state,Yard.Siding.room_exit(state.station))
		return
	if target.begins_with("pump_"):
		_use_pump(target)
		return
	if target in ["collector_0","collector_1"]:
		if state.phase=="day" and not state.indoors and not state.driving:
			route.cancel()
			_crew_menu(target=="collector_1")
		return
	if target not in _available_objects():
		return
	if target.begins_with("drop_"):
		route.cancel()
		if state.pickup_drop(int(target.get_slice("_",1))):
			_flush_event()
		else:
			_play("refuse")
			receipt_text = "No cabe en la mochila."
			receipt_time = 1.4
		return
	if target=="dynamo":
		_dynamo_menu()
		return
	if target.begins_with("civic_"):
		_civic_menu(target.trim_prefix("civic_"))
		return
	if target.begins_with("freight_"):
		_use_freight(int(target.get_slice("_",1)))
		return
	if target.begins_with("dock_"):
		_start_action("V03")
		return
	if target.begins_with("V03") or target.begins_with("V04"):
		route.cancel()
		var machine := state.boat if target.begins_with("V03") else state.digger
		if target.length()==3:
			if not machine.repaired:
				vehicle_repair_menu(machine.id())
				return
			machine.use(state)
		else:
			machine.begin(state,int(target.right(1)))
		_flush_event()
		return
	match target:
		"cot":
			route.cancel()
			if state.close_shift(true):
				_flush_event()
		"press":
			if state.shovel.occupied:
				state.shovel.start_dump(state)
			else:
				state.feed_touched(Yard.Port.MAIN)
			_flush_event()
		"cache":
			route.cancel()
			if state.recover()>=0:
				_flush_event()
		"gate": _unlock_gate()
		"wreck":
			route.cancel()
			if state.dismantle_wreck():
				_flush_event()
			else:
				_play("refuse")
				receipt_text = "Tienda · Equipo"
				receipt_time = 1.6
		"crane":
			if state.crane:
				crane_return()
			else:
				crane_repair_menu()
		"moor": moor_menu()
		"drink": vending_menu()
		"safe": vault_menu()
		"loader":
			route.cancel()
			if state.shovel.occupied:
				state.exit_car()
			elif state.shovel.repaired:
				state.use_loader()
			else:
				vehicle_repair_menu("loader")
			_flush_event()
		"car":
			route.cancel()
			if state.driving:
				if state.exit_car():
					_flush_event()
				else:
					_play("refuse")
					receipt_text = "Busca sitio para bajar."
					receipt_time = 1.5
			elif state.car_repaired:
				if state.board_car():
					_flush_event()
			else:
				vehicle_repair_menu("car")
		"arms_port": arms_port_menu()
		"stockroom":
			if state.civic.enabled and not state.civic.has("warehouse"):
				_civic_menu("warehouse")
			else:
				_open_cargo(true)
		"shop": shop()
		"dispatch": jobs()
		"mend": _mend(state.nearby_panel())

func arms_port_menu() -> void:
	var present := state.merchant_present()
	var talking := present and not state.merchant_intro_seen
	if present and state.visor=="neutral":
		state.react("unsure")
	var sheet := _sheet("arms_port","Contrabandista","Embarcadero del Desguace",talking)
	world.merchant_scene = present
	if present:
		world.set_menu_open(false)
		overlay.get_node("Shade").color = Color("07121e0e") if talking else Color("07121e24")
		var panel := sheet.get_node("ModalPanel") as Panel
		panel.add_theme_stylebox_override("panel",_look(Color("182931f5"),Color("769184"),14) if talking else _look(Color("162a36ed"),LINE,13))
	if talking:
		if merchant_line==0:
			_play("radio",-3.,.86)
		var line := _help_text(sheet,_merchant_line_copy(),Rect2(0,0,350,120),19,Color("f6ead1"))
		line.name = "MerchantLine"
		line.add_theme_constant_override("line_spacing",2)
		var tap := _button(sheet,"",Rect2(0,0,350,120),_advance_merchant_line)
		tap.name = "MerchantRead"
		tap.accessibility_name = "Avanzar conversación"
		# This hit area sits above the words, even before input is armed.
		for style in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
			tap.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		var next := _button(sheet,_merchant_next_copy(),Rect2(0,0,142,48),_advance_merchant_line,true)
		next.name = "MerchantNext"
		sheet.modulate.a = 1. if state.reduced else smoothstep(.40,.92,world.merchant_blend)
		world.cue_merchant(merchant_line)
		_fit()
		_update_merchant_input(sheet,false)
		return
	if present:
		_fit()
	if state.merchant_state() in ["approaching","mooring"]:
		_label(sheet,"Lancha en maniobra de amarre",Rect2(31,250,328,55),19)
	elif not present:
		var remaining := maxi(0,3-state.day) if state.day<3 else (1 if state.day%2==0 else 2)
		_label(sheet,"Próxima visita en %d noches" % remaining,Rect2(31,231,328,55),20)
		if state.arms_port_day==0:
			var can_start := state.day>=2 and state.intro_step==Yard.Intro.DONE
			var hint := "Vuelve el día 2." if state.day<2 else ("Primero, las botas." if not can_start else "Repara el muelle para abrir paso al oeste.")
			_help_text(sheet,hint,Rect2(31,286,328,72),17)
			var ready := can_start and state.cash>=Yard.ARMS_PORT_PRICE
			var repair := _button(sheet,"Reparar · %s" % Yard.money(Yard.ARMS_PORT_PRICE),Rect2(31,370,328,54),_repair_arms_port,ready)
			repair.name = "RepairPort"
			repair.disabled = not ready
	else:
		for i in 3:
			var yy := 218+130*i
			var row := _panel(sheet,Rect2(29,yy,332,120),Color("#304e60"),Color("#172737"),12)
			world.art.preview(world,row,i,state.watch.arsenal[i])
			_label(row,Raids.ARM_NAMES[i],Rect2(67,9,250,33),21)
			var level: int = state.watch.arsenal[i]
			_label(row,"Nivel %d / 3" % level,Rect2(67,45,250,23),14,MUTED)
			if i==state.featured_arm():
				_label(row,"Destacada",Rect2(199,45,110,23),14,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
			var price := state.watch.arm_price(i)
			var b := _button(row,"Máximo" if price<0 else ("Comprar" if level==0 else "Mejorar")+" · %s" % Yard.money(price),Rect2(14,77,304,35),_buy_arm.bind(i,level),price>=0 and state.cash>=price,15)
			b.disabled = price<0
			b.button_down.connect(state.react.bind("unsure"))

func _merchant_line_copy() -> String:
	return MERCHANT_BROKEN_GREETING if merchant_line==0 and state.arms_port_day==0 else MERCHANT_LINES[merchant_line]

func _merchant_next_copy() -> String:
	return "Seguir  ›" if merchant_line<MERCHANT_LINES.size()-1 else "Ver la tienda  ›"

func _fit_merchant_dialogue(card: Control, center: float, safe_top: float, safe_bottom: float, safe_right: float) -> void:
	# Use the actual window/canvas ratio: a logical 53px button was only 27px
	# on a narrow phone. The dialogue owns just a strip, not the shop sheet.
	var physical := Vector2(get_window().size)
	var pixels := minf(physical.x/maxf(1.,size.x),physical.y/maxf(1.,size.y))
	var wide := size.x>size.y
	var inset := 14.
	var usable_width := 2.*minf(center,size.x-safe_right-center)
	var body_size := maxi(17,ceili(15./maxf(.25,pixels)))
	var title_size := maxi(13,ceili(11.5/maxf(.25,pixels)))
	var hit := ceilf(44./maxf(.25,pixels))
	var margin := 14.
	var line := card.get_node("MerchantLine") as Label
	var font := line.get_theme_font("font")
	var title := card.get_node("ModalTitle") as Label
	var title_width := title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x
	var next_width := maxf(hit*2.35,ceilf(font.get_string_size("Ver la tienda  ›",HORIZONTAL_ALIGNMENT_LEFT,-1,body_size).x)+26.)
	var title_x := margin+hit+9.
	var full_footer := ceilf(title_x+title_width+12.+next_width+margin)
	var card_width := minf(maxf(416.,full_footer) if wide else 388.,usable_width-2.*inset)
	var text_width := card_width-2.*margin
	var measured := font.get_multiline_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,text_width-4.,body_size)
	var rows := maxi(1,roundi(measured.y/font.get_height(body_size)))
	var body_height := ceilf(measured.y)+2.*(rows-1)+3.
	var buttons_y := 9.+body_height+4.
	var height := buttons_y+hit+8.
	# The copy can grow upwards, while both controls always stay put.
	var edge := clampf(size.y*.70,safe_top+inset+height,size.y-safe_bottom-inset) if wide else size.y-safe_bottom-inset
	card.scale = Vector2.ONE
	card.position = Vector2(size.x-safe_right-card_width-18. if wide else center-card_width*.5,edge-height)
	var panel := card.get_node("ModalPanel") as Panel
	panel.position = Vector2.ZERO
	panel.size = Vector2(card_width,height)
	var read_rect := Rect2(margin,9.,text_width,body_height)
	_merchant_control_rect(line,read_rect,body_size)
	_merchant_control_rect(card.get_node("MerchantRead"),read_rect,body_size)
	_merchant_control_rect(card.get_node("CloseModal"),Rect2(margin,buttons_y,hit,hit),roundi(hit*.56))
	var next_x := card_width-margin-next_width
	_merchant_control_rect(card.get_node("MerchantNext"),Rect2(next_x,buttons_y,next_width,hit),body_size)
	title.add_theme_color_override("font_color",Color("dfca8c"))
	var title_rect := Rect2(title_x,buttons_y,next_x-title_x-8.,hit)
	# The speaker is already in frame. Omit the optional tag on narrow
	# layouts rather than shrinking it between the two full-size buttons.
	title.visible = title_width<=title_rect.size.x-4.
	if title.visible:
		_merchant_control_rect(title,title_rect,title_size)

func _merchant_control_rect(control: Control, rect: Rect2, point: int) -> void:
	control.position = rect.position
	if control is Button:
		control.custom_minimum_size = rect.size
	control.size = rect.size
	control.set_meta("fit_box",rect.size)
	control.set_meta("fit_font",point)
	_fit_text(control)

func _update_merchant_input(card: Control, faded_in: bool) -> void:
	# Readable dialogue is a modal, not a hit target before it is drawn.
	# A press made before the fade finishes must lift before being eligible.
	if not card.visible or (not state.reduced and not faded_in):
		merchant_input_armed = false
	elif not merchant_input_armed and purchase_pointers.is_empty():
		merchant_input_armed = true
	for key in ["MerchantRead","MerchantNext","CloseModal"]:
		var button := card.get_node(key) as Button
		if button.disabled==merchant_input_armed:
			button.disabled = not merchant_input_armed

func _advance_merchant_line() -> void:
	if not merchant_input_armed or not state.merchant_present() or state.merchant_intro_seen or world.merchant_scare_time>=0.:
		return
	merchant_line += 1
	_play("radio",-3.,.84+.07*merchant_line)
	if merchant_line>=MERCHANT_LINES.size():
		merchant_line = 0
		state.merchant_intro_seen = true
		_save()
		state.react("happy")
		arms_port_menu()
		world.cue_merchant(MERCHANT_LINES.size())
		return
	state.react("angry" if merchant_line==1 else "unsure")
	var card := overlay.get_node("Card") as Control
	card.get_node("MerchantLine").text = _merchant_line_copy()
	card.get_node("MerchantNext").text = _merchant_next_copy()
	_fit()
	world.cue_merchant(merchant_line)
	if merchant_line==1 and not state.reduced:
		world.merchant_scare_time = 0.
		card.hide()
		_update_merchant_input(card,false)

func _repair_arms_port() -> void:
	if state.repair_arms_port():
		if state.zone==0:
			west = DockCue.new()
		_flush_event()
		if play_cutscenes:
			_close()
			_screen("port")
		else:
			arms_port_menu()

func _use_freight(index: int) -> void:
	route.cancel()
	if state.freight.repaired(index):
		if not state.dispatch_freight(index):
			return
	elif state.begin_freight_repair(index):
		world.start_freight_shot(index,state)
	elif state.freight.building<0 and state.cash<Yard.Freight.COSTS[index]:
		_play("refuse")
		shift_notice = "Faltan "+Yard.money(Yard.Freight.COSTS[index]-state.cash)
		shift_notice_time = 2.
		return
	_flush_event()

func _buy_arm(kind: int,level: int) -> void:
	if state.buy_weapon(kind,level):
		_flush_event()
		arms_port_menu()
	elif state.merchant_present():
		var price := state.watch.arm_price(kind)
		if price>state.cash:
			var card := overlay.get_node("Card") as Control
			var note := card.get_node_or_null("MerchantFundsNotice") as Panel
			if not note:
				note = _notice_panel(card,Color("#a58d61"))
				note.name = "MerchantFundsNotice"
				_notice_label(note).name = "MerchantFundsCopy"
			card.get_node("ModalKicker").hide()
			note.get_node("MerchantFundsCopy").text = "Faltan "+Yard.money(price-state.cash)
			_fit_merchant_purchase_notice(card)

func _fit_merchant_purchase_notice(card: Control) -> void:
	var note := card.get_node_or_null("MerchantFundsNotice") as Panel
	if not note:
		return
	var copy := note.get_node("MerchantFundsCopy") as Label
	var point := _notice_point(15.,card.scale.y)
	var width := minf(328.,maxf(128.,_notice_single_width(copy,point)+29.))
	var height := _notice_text(copy,Vector2(12.,3.),width-24.,point)+6.
	note.position = Vector2(31.,213.-height)
	note.size = Vector2(width,height)

func _event() -> void:
	if state.state_event=="pump_balance":
		state.films_seen["drain_pending"] = true
	world.event(state)
	sfx.event(state.state_event)
	_save()
	match state.state_event:
		"civic_built":
			_play("girder")
		"loader_charged":
			shift_notice = "Pala · +%d%% de batería" % state.event_value
			shift_notice_time = 1.5
			_play("charge")
		"freight_started":
			_play("freight_repair")
		"freight_repaired":
			_play("upgrade")
			if state.event_part==1:
				freight_hint_pending = true
		"freight_sent":
			receipt_text = "En camino a la prensa: %d kg" % state.event_value
			if state.dynamo.level>0:
				receipt_text += " · sin recarga"
			freight_receipt_at = state.event_part
			freight_receipt_text = receipt_text
			receipt_time = 2.6
			_play("freight_cart" if state.event_part in [1,2] else "freight_cable")
		"dumping" when state.dynamo.level>0:
			receipt_text = "Dínamo: solo con mochila."
			receipt_time = 1.8
		"fed","freight_waiting" when state.dynamo.gain>0:
			var inlet := "Dínamo" if state.state_event=="fed" else "Segunda entrada"
			receipt_text = inlet+" · +%d energía" % state.dynamo.gain
			receipt_time = 1.55
		"fed","freight_waiting" when state.civic.has("expansion") and not state.dynamo.reason.is_empty():
			receipt_text = ("2ª · " if state.state_event=="freight_waiting" else "")+state.dynamo.reason
			receipt_time = 1.9
		"freight_waiting":
			receipt_text = "La segunda entrada tiene un lote."
			receipt_time = 2.2

		"cleared":
			receipt_text = "Bahía de recarga" if state.event_part==0 else "Paso abierto"
			receipt_time = 1.35
			_play("girder" if state.reduced else "smash")
		"picked":
			if recipe_part>=0 and state.event_part==recipe_part and state.bag[recipe_part]+state.warehouse[recipe_part]>=recipe_need:
				recipe_part = -1
				recipe_need = 0
		"cache_opened":
			# Retire the previous transaction receipt; the upgrade is not a sale.
			receipt_time = 0.
			reward_id = state.event_part
			reward_title.text = Shore.CACHE_NAMES[reward_id]
			reward_badge.text = "GRÚA" if reward_id<4 else ("PLANO" if reward_id in [8,9,10,11] else "")
			var extra := ". Pieza de grúa" if reward_id<4 else (". Plano de mejora desbloqueado" if not reward_badge.text.is_empty() else "")
			reward_title.accessibility_name = "Mejora permanente instalada: "+reward_title.text+". "+Shore.CACHE_REWARDS[reward_id]+extra
			reward_slice.region = Rect2((reward_id%5)*80,(reward_id/5)*80,80,80)
			shift_notice = ""
			shift_notice_time = 4.8
			_play("cache",-1.)
		"sold","order","salvage","visitor","cash_arrived":
			receipt_text = "+"+Yard.money(state.event_value)+("  ·  Venta" if state.state_event=="sold" else "") if state.event_value>0 else "Caja llena. Cobro pendiente."
			receipt_time = 1.9
			if state.event_value>0:
				_play("press_cash" if state.state_event=="sold" and state.event_part==Yard.Port.MAIN else "weigh_sale")
			else:
				_play("refuse")
			if state.state_event=="sold" and state.central_awake and not central_was_awake:
				central_was_awake = true
				if play_cutscenes:
					_screen("coin")
		"repaired":
			receipt_text = "+%d%% integridad" % state.event_value
			receipt_time = 1.5
			_play("upgrade")
		"drink":
			receipt_text = "+%d energía" % state.event_value
			receipt_time = 1.5
			_play("fizz")
		"worker_sale":
			receipt_text = "Recolector · +%s" % Yard.money(state.event_value)
			receipt_time = 1.5
		"worker_freight":
			shift_notice = "%s · Vendido" % Yard.PARTS[state.event_value][0]
			shift_notice_time = 3.2
			if recipe_part==state.event_value and state.bag[recipe_part]+state.warehouse[recipe_part]>=recipe_need:
				recipe_part = -1
				recipe_need = 0
		"barge_recovered":
			receipt_text = "1 placa · 1 compresor"
			receipt_time = 2.2
			_play("pick")
		"car_repaired":
			receipt_text = "Moto reparada"
			receipt_time = 1.7
			if play_cutscenes and not is_instance_valid(opening_layer):
				_screen("moto")
			if not is_instance_valid(opening_layer):
				_play("upgrade")
		"mended":
			receipt_text = "Valla reparada"
			receipt_time = 1.7
			_play("wrench")
		"closed":
			route.cancel()
			_clear_touch()
			selected_arm = 0
			combat_finger = -2
			last_bark = 0
			if _story_open():
				_story_frame(0.)
			fast_night = false
			speed_button.text = "1×"
			if state.dog and not state.passive_watch:
				_play("dog_alert")
		"dawn":
			shift_notice = "%d frenados · −%s" % [state.last_shift.repelled,Yard.money(state.event_value)]
			shift_notice_time = 4.5
			if state.merchant_day():
				shift_notice = MERCHANT_NOTICE
				shift_notice_time = 5.
				_play("port_bell")
			receipt_time = 0.
			if state.last_shift.get("protected",0)>0:
				receipt_text = "%s a salvo" % Yard.money(state.last_shift.protected)
				receipt_time = 3.4
		"service_jig":
			receipt_text = "Guía instalada"
			receipt_time = 1.8
			_play("upgrade")
		"crane": _play("upgrade")
		"upgrade": _play("upgrade")
		"gate":
			receipt_text = "Paso de montaña abierto" if state.ridge_open else Yard.AREAS[state.zone]+" abierto"
			receipt_time = 1.8
			_play("gate")

func _on_jump_landed(at: Vector2,force: float) -> void:
	world.landing_dust(state,at,force)
	_play("land",lerpf(-3.,1.,force),1.1-.22*force)

func _on_scrap_landed(weight: int,scooped := false) -> void:
	if sfx.can_play() and state.phase=="day":
		pickup_foley.collect(weight,scooped)

func _play(key: String, trim := 0., pitch := 1.) -> void:
	sfx.cue(key,trim,pitch)

func _save() -> void:
	if is_instance_valid(opening_layer):
		return
	good_save = Save.write(save_path,state)

func _notification(what: int) -> void:
	var previous := pause_reasons
	match what:
		NOTIFICATION_APPLICATION_PAUSED: pause_reasons |= PAUSE_BACKGROUND
		NOTIFICATION_APPLICATION_RESUMED: pause_reasons &= ~PAUSE_BACKGROUND
		NOTIFICATION_WM_WINDOW_FOCUS_OUT: pause_reasons |= PAUSE_UNFOCUSED
		NOTIFICATION_WM_WINDOW_FOCUS_IN: pause_reasons &= ~PAUSE_UNFOCUSED
		_: return
	# A mobile suspend can stop frames immediately. Freeze the mixer here.
	if cinema and (previous==0)!=(pause_reasons==0):
		cinema.pause_audio(pause_reasons!=0)
	if previous==0 and pause_reasons!=0:
		purchase_pointers.clear()
		combat_finger = -2
		if is_instance_valid(cargo_menu):
			cargo_menu.cancel()
		_clear_touch()
		if not first_frame:
			sfx.hush()
			score.advance(0,0.,false)
			_save()

func _clear_touch() -> void:
	siding_target = -1
	if is_instance_valid(world):
		world.stop_jump_charge()
		if world.pump_room:
			world.pump_room.turn_preview = 0.
	pump_target = ""
	jump_armed = false
	jump_hold = 0.
	route.cancel()
	move_finger = -2
	pressed_object = ""
	movement = Vector2.ZERO

func _show_backpack() -> void:
	_open_cargo(false)

func _near_civic(id: String) -> bool:
	if not state.civic.enabled or state.phase!="day" or state.indoors or state.driving:
		return false
	if id=="warehouse":
		return state.near_stockroom()
	if id in ["ramp","expansion"] and state.civic.has(id):
		return false
	return state.civic._unlocked(state,id) and state.near(Yard.Civic.site(id))

func _civic_menu(id: String) -> void:
	if not _near_civic(id):
		return
	var areas := {
		"warehouse":"Reúne las piezas para reabrir el almacén.",
		"expansion":"Amplía la valla y recupera lo invertido en los puestos antiguos.",
		"foundry":"Monta defensas para la guardia nocturna.",
		"robotics":"Construye recolectores y asigna sus órdenes.",
		"ramp":"Abre el varadero sur. De noche pueden entrar por el agua.",
	}
	if not areas.has(id):
		return
	var sheet := _sheet("civic_"+id,Yard.Civic.title(id),"Perímetro del desguace")
	_help_text(sheet,areas[id],Rect2(31,204,328,52),16)
	if not state.civic.has(id):
		_civic_recipe(sheet,id,270,"Ampliar" if id=="expansion" else "Reparar",id)
		return
	if id=="foundry":
		for i in 4:
			var item: String = ["tower","mortar","coil","flak"][i]
			_civic_recipe(sheet,item,261+132*i,"Construir",id)
	elif id=="robotics":
		for i in 2:
			var item := "collector_%d" % (i+1)
			if state.workers>i:
				var orders := _button(sheet,"Robot %d · Órdenes y mejoras" % (i+1),Rect2(31,280+i*244,326,50),_crew_menu.bind(i==1),true,15)
				orders.name = "CivicCrew%d" % (i+1)
			else:
				_civic_recipe(sheet,item,261+244*i,"Construir",id)
	else:
		_label(sheet,"Lista para usar",Rect2(31,280,326,43),21,YELLOW)

func _civic_recipe(sheet: Control,id: String,y: float,action: String,station: String) -> void:
	var compact := station=="foundry" and id!="foundry"
	var row := _panel(sheet,Rect2(29,y,334,124 if compact else 226),SHEET,LINE,9)
	_label(row,Yard.Civic.title(id),Rect2(11,2,140 if compact else 309,27),17)
	if compact:
		var role := {"tower":"Oeste · un intruso","mortar":"Oeste · frena grupos","coil":"Rampa · anfibios","flak":"Este · voladores"}
		_label(row,role[id],Rect2(151,2,172,27),13,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var materials := Rect2(11,29,312,52) if compact else Rect2(11,34,312,124)
	_materials(row,state.civic.recipe(id),materials)
	var ready: bool = state.civic.can_build(state,id)
	var done: bool = state.civic.has(id)
	var locked := {"mortar":"Explora el Vertedero","coil":"Construye la rampa","flak":"Explora la Central eléctrica","collector_1":"Abre otra zona","collector_2":"Abre una tercera zona"}
	if compact and not state.civic.has("expansion"):
		locked[id] = "Amplía la valla en Guardia"
	elif id in ["collector_1","collector_2"]:
		if not state.civic.has("warehouse"):
			locked[id] = "Repara el Almacén para que el robot pueda descargar"
		elif not state.civic.has("expansion"):
			locked[id] = "Amplía la valla en Guardia"
	var copy: String = "Terminado" if done else (locked.get(id,action) if not state.civic._unlocked(state,id) else action)
	var action_rect := Rect2(11,85,312,35) if compact else Rect2(11,168,312,47)
	var button := _button(row,copy,action_rect,_build_civic.bind(id,station),ready,14)
	button.name = "CivicBuild_"+id
	button.disabled = not ready

func _build_civic(id: String,station: String) -> void:
	if not _near_civic(station) or not state.civic.build(state,id):
		return
	_flush_event()
	if play_cutscenes and not state.reduced and Cinema.LENGTH.has("build_"+id):
		_close()
		_screen("build_"+id)
		return
	if id=="warehouse":
		_open_cargo(true)
	elif id in ["expansion","ramp"]:
		_close()
	else:
		_civic_menu(station)

func _dynamo_menu() -> void:
	if not state.dynamo.at_counter(state):
		return
	var card := _sheet("dynamo","Dínamo","")
	var menu := preload("res://scripts/dynamo_menu.gd").new()
	menu.name = "DynamoMenu"
	card.add_child(menu)
	menu.build(self)
	_fit()

func _open_cargo(stockroom: bool) -> void:
	if state.phase!="day" or state.indoors or state.driving or (stockroom and (not state.near_stockroom() or (state.civic.enabled and not state.civic.has("warehouse")))):
		return
	var card := _sheet("cargo","Almacén" if stockroom else "Mochila","Junto al taller" if stockroom else "Chatarra que llevas")
	cargo_menu = CargoMenu.new()
	card.add_child(cargo_menu)
	cargo_menu.build(self,stockroom)
	cargo_menu.fit_feedback()

func _sheet(name_: String,title: String,kicker: String,dialogue := false) -> Control:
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
	if dialogue:
		_label(card,title,Rect2(14,9,180,25),16).name = "ModalTitle"
	else:
		var symbol: String = {"shop":"shop","dynamo":"energy","cargo":"bag","jobs":"jobs","guide":"options","chart":"chart","vault":"safe","machine":"press","vending":"drink","moor":"crane","crane_return":"crane","how":"chart"}.get(name_,"repair")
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
	if not dialogue:
		_fit()
	else:
		_skin_button(close,false)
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
	var panel_bottom := 807.
	if overlay_name=="arms_port" and world.merchant_scene:
		panel_bottom = 627.
	panel.size.y = panel_bottom-panel.position.y
	close.set_meta("fit_box",Vector2.ONE*hit)
	close.set_meta("fit_font",roundi(hit*.59))
	close.add_theme_font_size_override("font_size",roundi(hit*.59))
	var available := close.position.x-41.0
	for key: String in ["ModalTitle","ModalKicker"]:
		var title := card.get_node(key) as Label
		available = close.position.x-title.position.x-9
		title.size.x = available
		title.set_meta("fit_box",title.size)
		var point := 26 if key=="ModalTitle" else 14
		var font := title.get_theme_font("font")
		while point>12 and font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>available:
			point -= 1
		title.add_theme_font_size_override("font_size",point)

func _close() -> void:
	merchant_input_armed = false
	if is_instance_valid(world):
		world.merchant_scene = false
		world.cue_merchant(-1)
		world.end_merchant_scare()
	overlay_name = ""
	shop_cash_refresh_pending = false
	shop_cash_refresh.clear()
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		world.set_menu_open(false)
		overlay = null
	cargo_menu = null
	_clear_touch()
	state.reset_work()

func _shop_balance_copy() -> String:
	if state.cash_claim>0:
		return "Caja %s · Por ingresar %s" % [Yard.money(state.cash),Yard.money(state.cash_claim)]
	return "Caja disponible: "+Yard.money(state.cash)

func shop(starter_boots_paid := false) -> void:
	var balance := "Botas equipadas · Caja "+Yard.money(state.cash) if starter_boots_paid else _shop_balance_copy()
	var sheet := _sheet("shop","Puesto de mejoras",balance)
	if state.intro_step < Yard.Intro.DONE:
		_panel(sheet,Rect2(28,220,334,243),SHEET,LINE,14)
		_icon(sheet,BOOT_ART,Rect2(45,241,94,94))
		_label(sheet,"Botas de taller",Rect2(150,241,187,35),22)
		_label(sheet,"+29% de velocidad",Rect2(150,284,190,27),16,YELLOW)
		_label(sheet,"%s / ● 500" % Yard.money(state.cash),Rect2(150,324,188,23),15,INK)
		var ready := state.requirement("boots").is_empty()
		var buy_boots := _button(sheet,"Comprar · ● 500" if ready else state.requirement("boots"),Rect2(44,385,302,55),_buy.bind("boots"),ready,17)
		buy_boots.disabled = not ready
		return
	var tabs := ["tool","plant","security","yard"]
	var tab_labels := ["Equipo","Planta","Guardia","Patio"]
	if state.zone==3:
		tabs.append("projects")
		tab_labels.append("Obras")
	if state.zone>=2:
		tabs.append("plans")
		tab_labels.append("Planos")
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
			_shop_row(sheet,0,"belt","Motor de La Mandíbula","Procesa más rápido y mejora el valor.")
			_shop_row(sheet,3,"battery","Batería N%d · %d u." % [mini(4,state.battery_tier+2),Yard.BATTERY_CAPACITY[mini(3,state.battery_tier+1)]],"Más capacidad de energía por turno.")
			var needs_parts := _upgrade_materials(sheet,"press_intake",Vector2(35,685))
			var intake_rect := Rect2(202,684,153,44) if needs_parts else Rect2(29,684,197,47)
			var intake := _button(sheet,"",intake_rect,_buy.bind("press_intake"),false,13)
			intake.name = "PressSecondIntake"
			_watch_shop_cash(func():
				var why: String = state.requirement("press_intake")
				if state.freight.press_upgraded:
					intake.text = "2.ª entrada · Instalada"
				elif why.is_empty():
					intake.text = "Montar 2.ª entrada"
				else:
					intake.text = "2.ª entrada" if why=="Faltan piezas" else ("Abre el Vertedero" if why=="Abre primero el Vertedero" else why)
				intake.disabled = not why.is_empty()
				intake.tooltip_text = why if intake.disabled else "Admite un segundo lote mientras trabaja la prensa"
				_skin_button(intake,not intake.disabled)
			)
			_button(sheet,"Encargos",Rect2(202,735,153,44) if needs_parts else Rect2(235,684,126,47),jobs,false,14)
		"yard":
			_panel(sheet,Rect2(28,251,334,100),SHEET,LINE,9)
			_icon(sheet,GLYPHS.paw,Rect2(41,267,32,32)).modulate = YELLOW
			_label(sheet,"Tuerca",Rect2(83,262,220,35),20)
			_label(sheet,"Vigila el patio mientras duermes." if state.dog else "Disponible en Guardia desde el día 2.",Rect2(41,305,300,28),14,MUTED)
			if state.civic.enabled:
				_help_text(sheet,"Construye y mejora los recolectores en Robótica.",Rect2(32,390,323,57),15)
			else:
				_shop_row(sheet,1,"worker","Robot recolector","Asígnale un bioma y qué quieres que recoja.")
			_shop_row(sheet,2,"vending","Expendedora","Compra energía sin cerrar turno.")
			if not state.civic.enabled:
				if state.workers>0:
					_crew_order_row(sheet)
				if state.workers==2:
					_crew_order_row(sheet,true)
		"plans":
			for i in 4:
				var entry: Array = [[10,"grip","Moto · agarre en barro"],[8,"bucket","Pala · cucharón de 60 kg"],[9,"hold","Barco · bodega de 3 piezas"],[11,"grab","Excavadora · carga de 3 piezas"]][i]
				var id: String = entry[1]
				var y := 250+128*i
				var why := state.requirement(id)
				_label(sheet,entry[2],Rect2(35,y,315,31),17)
				var caption := "Busca el plano" if not state.has_cache(entry[0]) else why
				var has_parts := _upgrade_materials(sheet,id,Vector2(35,y+31))
				if why.is_empty():
					caption = ("Montar" if has_parts else "Instalar · "+Yard.money(state.price(id)))
				if has_parts and state.has_cache(entry[0]) and not state.car_repaired:
					caption = "Repara la moto"
				var action_rect := Rect2(202,y+49,153,54) if has_parts else Rect2(29,y+36,332,49)
				var action := _button(sheet,caption,action_rect,_buy.bind(id),why.is_empty(),14)
				if has_parts:
					action.name = "UpgradeAction_"+id
				action.disabled = not why.is_empty()
		"projects":
			for i in range(Project.IDS.size()):
				_project_row(sheet,i,Project.IDS[i])
		_:
			var m := mini(3,state.tool+1)
			var h := mini(3,state.maul+1)
			var b := mini(3,state.boots+1)
			var d := mini(3,state.jump_boots+1)
			_shop_row(sheet,0,"tool",Yard.TOOLS[m],"Desmonta piezas y mejora el trabajo.")
			_shop_row(sheet,1,"maul","Maza N%d" % h,["","Rompe palés y despeja vías.","Rompe palés y rejas oxidadas.","Rompe palés, rejas y bloques de motor."][h])
			_shop_row(sheet,2,"boots","Botas N%d" % b,"Velocidad sin carga  ·  %.2f m/s" % (5.47+.68*(b-1)))
			_shop_row(sheet,3,"jump_boots","Botas de salto N%d" % d,"Mantén pulsado, apunta y suelta para saltar.")
			var magnet_rank := mini(3,state.magnet_level+1)
			_shop_row(sheet,4,"magnet",Yard.MAGNETS[magnet_rank],"Recoge chatarra desde más lejos.")

var chosen_panel := 1

func _select_panel(i: int) -> void:
	chosen_panel = i
	shop()

func _mend(i: int) -> void:
	if state.mend(i):
		_flush_event()
		if overlay_name=="shop":
			shop()
	else:
		_play("refuse")
		receipt_text = "Faltan %s" % Yard.money(maxi(0,state.fence_repair_cost(i)-state.cash))
		receipt_time = 1.8

func _watch_shop(sheet: Control) -> void:
	var w := state.watch
	_panel(sheet,Rect2(30,251,330,88),SHEET,LINE,9)
	_icon(sheet,arm_icons[0],Rect2(41,265,24,24))
	_label(sheet,"Guardia nocturna",Rect2(72,260,266,26),16)
	_help_text(sheet,"Duerme en la cama y desliza el dedo sobre los intrusos para defender la caja.",Rect2(43,290,304,43),14,MUTED)
	_panel(sheet,Rect2(30,350,330,94),SHEET,LINE,9)
	_icon(sheet,GLYPHS.shield,Rect2(41,362,22,22)).modulate = YELLOW
	_label(sheet,"Defensas automáticas",Rect2(72,359,266,26),16)
	if _near_civic("expansion"):
		var expand := _button(sheet,"Ampliar perímetro",Rect2(43,392,304,38),_civic_menu.bind("expansion"),true,14)
		expand.name = "CivicExpandPerimeter"
	else:
		var hint := "Repara la Fundición para fabricar defensas con chatarra."
		if state.civic.has("foundry"):
			hint = "Fabrica defensas con chatarra en la Fundición."
		if state.civic.enabled and not state.civic.has("expansion"):
			hint = "Desde el día 2 puedes ampliar la valla para montar defensas."
		_help_text(sheet,hint,Rect2(43,388,304,52),14,MUTED)
	_panel(sheet,Rect2(30,455,330,81),SHEET,LINE,9)
	_icon(sheet,GLYPHS.paw,Rect2(41,469,22,22)).modulate = Color("#74e2ce")
	_label(sheet,"Tuerca",Rect2(72,467,160,26),16)
	_label(sheet,"Persigue a los intrusos",Rect2(43,499,200,23),13,MUTED)
	var hire := _button(sheet,"En casa" if state.dog else "● 280",Rect2(249,472,101,46),_buy.bind("dog"),true,14)
	_watch_shop_cash(func():
		hire.disabled = state.energy<=0 or not state.requirement("dog").is_empty()
		_skin_button(hire,not hire.disabled))
	_label(sheet,"Valla · "+Raids.FENCE_NAMES[w.fence_tier],Rect2(30,552,211,28),18)
	_label(sheet,"%d brechas" % w.gaps(),Rect2(241,552,116,28),14,ALARM if w.gaps() else YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in Raids.PORTS.size():
		var hp := w.panels[i]
		var color := ALARM if hp==0 else (YELLOW if hp<w.fence_hp() else Color("#55d8bb"))
		var btn := _button(sheet,str(i+1),Rect2(30+i*47,590,44,45),_select_panel.bind(i),chosen_panel==i,15)
		_panel(btn,Rect2(8,38,28,4),color,color,2)
	_label(sheet,"%s  ·  %d/%d" % [Raids.NAMES[chosen_panel],w.panels[chosen_panel],w.fence_hp()],Rect2(31,641,330,26),15)
	var price := state.fence_repair_cost(chosen_panel)
	var fix := _button(sheet,"Intacto" if price==0 else "Reparar · %s" % Yard.money(price),Rect2(30,674,330,43),_mend.bind(chosen_panel),true,15)
	_watch_shop_cash(func():
		fix.disabled = price==0 or not state.can_mend(chosen_panel)
		_skin_button(fix,not fix.disabled))
	var next := mini(2,w.fence_tier+1)
	var upgrade := _button(sheet,"Valla %s · %d PV · %s" % [Raids.FENCE_NAMES[next],Raids.FENCE_HP[next],Yard.money(state.price("fence"))] if w.fence_tier<2 else "Valla blindada · nivel máximo",Rect2(30,727,330,49),_buy.bind("fence"),true,14)
	_watch_shop_cash(func():
		upgrade.disabled = not state.requirement("fence").is_empty()
		_skin_button(upgrade,not upgrade.disabled))

const CREW_AREAS := Yard.AREAS
const CREW_UPGRADES := {
	"shovel":["Pala","repair"],
	"speed":["Velocidad","boots"],
	"battery":["Batería","energy"],
	"load":["Carga","bag"],
}

func _crew_order_row(sheet: Control, second := false) -> void:
	var y := 684 if second else 572
	var row := _panel(sheet,Rect2(28,y,334,100),SHEET,LINE,9)
	var part := state.worker_filter(second)
	var area := state.worker_zone(second)
	var title := "Robot %d · %s" % [2 if second else 1,"Sin orden" if area<0 else CREW_AREAS[area]]
	_label(row,title,Rect2(12,6,303,31),18)
	if part<0:
		_label(row,"Todo",Rect2(12,48,150,38),14,MUTED)
	else:
		_part_icon(row,part,Rect2(12,39,54,54))
	var open := _button(row,"Órdenes y mejoras",Rect2(159,47,163,43),_crew_menu.bind(second),true,14)
	open.name = "CrewOrder%d" % (2 if second else 1)

func _crew_part_name(part: int) -> String:
	return "Todo" if part<0 else Yard.PARTS[part][0]

func _part_icon(parent: Control,part: int,rect: Rect2) -> void:
	_icon(parent,GLYPHS["bag"] if part<0 else PartArt.icon(part),rect).accessibility_name = _crew_part_name(part)

func _crew_menu(second := false) -> void:
	if state.workers<(2 if second else 1):
		return
	var sheet := _sheet("crew","Robot recolector %d" % (2 if second else 1),state.worker_order_status(second))
	var zone := state.worker_zone(second)
	var part := state.worker_filter(second)
	_label(sheet,"Bioma asignado",Rect2(32,199,320,24),15,MUTED)
	for area in CREW_AREAS.size():
		var b := _button(sheet,CREW_AREAS[area],Rect2(32+(area%3)*110,228+floori(area/3.)*44,104,40),_crew_move.bind(area,second),area==zone,14)
		b.name = "CrewBiome%d" % area
		b.disabled = area!=zone and not state.can_order_worker(area,-1,second)
		b.tooltip_text = "Bioma sin desbloquear" if area>state.zone else CREW_AREAS[area]
	var material := _button(sheet,"",Rect2(32,329,324,49),_crew_parts_menu.bind(second))
	material.name = "CrewMaterial"
	material.disabled = zone<0
	material.accessibility_name = "Recogida: "+_crew_part_name(part)
	_part_icon(material,part,Rect2(7,3,43,43))
	_label(material,"Elige un bioma primero" if zone<0 else ("Recogida · Todo" if part<0 else "Cambiar pieza"),Rect2(56,1,222,47),17)
	_icon(material,GLYPHS["arrow"],Rect2(282,16,19,19))
	if zone>=0:
		_label(sheet,"Destino: "+("almacén" if part>=0 else ("Mandíbula" if zone==0 else "tolva del bioma")),Rect2(34,377,318,15),11,MUTED)

	var at_workbench: bool = state.civic.has("robotics") and _near_civic("robotics") if state.civic.enabled else state.near(Yard.SHOP)
	var y := 393.
	for id: String in CREW_UPGRADES:
		var recipe := state.worker_upgrade_recipe(id,second)
		var level := state.worker_upgrade_level(id,second)
		var info: Array = CREW_UPGRADES[id]
		var row := _panel(sheet,Rect2(31,y,327,76),SHEET,LINE,8)
		_icon(row,GLYPHS[info[1]],Rect2(8,5,21,21)).modulate = YELLOW
		_label(row,"%s · Nv. %d" % [info[0],level],Rect2(34,1,121,29),14)
		var can := state.can_upgrade_worker(id,second)
		var b := _button(row,"Máximo" if recipe.is_empty() else (("Ve a Robótica" if state.civic.enabled else "En tienda") if not at_workbench else "Mejorar"),Rect2(8,31,143,39),_crew_upgrade.bind(id,second),can,14)
		b.name = "CrewUpgrade_"+id
		b.disabled = not can
		_materials(row,recipe,Rect2(158,4,161,68))
		y += 85.
	if at_workbench and state.civic.enabled:
		_button(sheet,"Volver a Robótica",Rect2(32,743,324,42),_civic_menu.bind("robotics"),false,15)
	elif at_workbench:
		_button(sheet,"Volver a la tienda",Rect2(32,743,324,42),_shop_page.bind("yard"),false,15)

func _crew_move(area: int,second: bool) -> void:
	var filter := state.worker_filter(second)
	var next := filter if state.can_order_worker(area,filter,second) else -1
	_crew_assign(area,next,second)

func _crew_parts_menu(second: bool) -> void:
	var zone := state.worker_zone(second)
	var active := state.worker_filter(second)
	if zone<0:
		return
	var sheet := _sheet("crew_parts","Qué recoger",CREW_AREAS[zone]+" · Robot %d" % (2 if second else 1))
	var any := _button(sheet,"Todo",Rect2(32,204,324,46),_crew_assign.bind(zone,-1,second),active<0,17)
	any.name = "CrewPartAll"
	any.disabled = active>=0 and not state.can_order_worker(zone,-1,second)
	var cell := 0
	for part in Yard.PARTS.size():
		var available := part==active or state.can_order_worker(zone,part,second)
		if not available:
			continue
		var choice := _button(sheet,"",Rect2(32+(cell%5)*66,266+floori(cell/5.)*78,59,68),_crew_assign.bind(zone,part,second),part==active)
		cell += 1
		choice.name = "CrewPart%d" % part
		choice.disabled = not available
		choice.accessibility_name = _crew_part_name(part)
		_part_icon(choice,part,Rect2(3,7,53,53))
	_button(sheet,"Volver",Rect2(32,743,324,42),_crew_menu.bind(second),false,15)

func _crew_assign(zone: int,part: int,second: bool) -> void:
	if state.order_worker(zone,part,second):
		_flush_event()
		_save()
	_crew_menu(second)

func _crew_upgrade(id: String,second: bool) -> void:
	if state.upgrade_worker(id,second):
		_flush_event()
		_save()
	_crew_menu(second)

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

func _upgrade_materials(parent: Control, id: String, at: Vector2) -> bool:
	var recipe := state.parts_recipe(id)
	if recipe.is_empty():
		return false
	var row := Control.new()
	row.name = "UpgradeMaterials_"+id
	row.position = at
	row.size = Vector2(recipe.size()*82-6,92)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	_materials(row,recipe,Rect2(Vector2.ZERO,row.size),false,"",true)
	return true

func _shop_row(sheet: Control,i: int,id: String,copy: String,desc: String) -> void:
	var y := 251+i*107
	_panel(sheet,Rect2(28,y,334,100),SHEET,LINE,9)
	var ranks := {"battery":state.battery_tier,"tool":state.tool,"magnet":state.magnet_level,"maul":state.maul,"jump_boots":state.jump_boots,"boots":state.boots}
	var level := mini(3,int(ranks.get(id,0))+1)
	var symbol: String = {"tool":"prybar","magnet":"magnet","maul":"maul","jump_boots":"boots","pack":"bag","boots":"boots","efficiency":"energy","battery":"energy","worker":"helmet","dog":"paw","belt":"press","vending":"drink"}.get(id,"deter")
	var tint := Color(Yard.Wrecks.COLORS[level]) if id in ranks else Color("#81e2d4")
	var has_parts := _upgrade_materials(sheet,id,Vector2(35,y+4))
	var indent := 83 if has_parts else 0
	var mark := _icon(sheet,GLYPHS[symbol],Rect2(39+indent,y+7,22,22))
	mark.modulate = Color.WHITE if id=="boots" else tint
	if id in ranks:
		if id=="tool" and state.tool==0:
			mark.name = "PrybarShopHint"
		for slot in 3:
			var filled: bool = slot<ranks[id]
			var edge := tint if slot<=ranks[id] else LINE
			_panel(sheet,Rect2(299+slot*17,y+14,13,7),edge if filled else COLOR,edge,2)
	_label(sheet,copy,Rect2(69+indent,y+5,230-indent,27),16)
	if not has_parts:
		_label(sheet,desc,Rect2(40,y+31,309,23),13,MUTED,false)
	var worker_price: Label
	if id=="worker":
		worker_price = _label(sheet,"",Rect2(247,y+6,91,27),15,YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
		worker_price.name = "WorkerPrice"
	var action_rect := Rect2(120,y+43,230,44) if has_parts else Rect2(39,y+57,311,35)
	var b := _button(sheet,"",action_rect,_buy.bind(id),false,14)
	if has_parts:
		b.name = "UpgradeAction_"+id
	_watch_shop_cash(func():
		var why: String = state.requirement(id)
		var price: int = state.price(id)
		if why.is_empty():
			b.text = "Montar" if has_parts else "Comprar  %s" % Yard.money(price)
		else:
			b.text = why
		b.disabled = not why.is_empty()
		_skin_button(b,not b.disabled)
		if worker_price:
			worker_price.visible = b.disabled and price>0
			worker_price.text = Yard.money(price) if worker_price.visible else ""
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
	_materials(sheet,Project.needs(id),Rect2(40,y+61,309,37),false,id)
	var b := _button(sheet,"Instalar "+Yard.money(Project.price(id)) if not state.projects[id] else "Instalado",Rect2(40,y+102,309,33),_install.bind(id),false,13)
	_watch_shop_cash(func():
		b.disabled = not Project.can_install(id,state)
		_skin_button(b,not b.disabled))

func _install(id: String) -> void:
	if state.install_project(id):
		state.settle_cash_claim(false)
		_flush_event()
	shop()

func _buy(id: String) -> void:
	var starter := id=="boots" and state.intro_step<Yard.Intro.DONE
	var pays_coins := state.parts_recipe(id).is_empty()
	if state.buy(id):
		# Only a coin purchase makes room for previously earned money.
		if pays_coins:
			state.settle_cash_claim(false)
		_flush_event()
		if starter:
			receipt_text = "Encargos en la tienda"
			receipt_time = 3.2
			if state.tool==0 and state.requirement("tool").is_empty():
				shop_tab = "tool"
				shop(true)
			else:
				_close()
			return
	shop()

const VEHICLE_REPAIR_COPY := {
	"car": ["Moto","Recorre el desguace más rápido y recoge chatarra en tu mochila al pasar."],
	"loader": ["Pala","Recoge chatarra al pasar. Las baterías verdes recargan la pala hasta un 40 % por unidad."],
	"V03": ["Barco","Recupera piezas sumergidas y vuelve al embarcadero para descargar."],
	"V04": ["Excavadora","Recupera las piezas encajadas en la cantera."],
}

func vehicle_repair_menu(id: String) -> void:
	var copy: Array = VEHICLE_REPAIR_COPY[id]
	var recipe: Dictionary = Yard.VEHICLE_REPAIR_PARTS[id]
	var sheet := _sheet("vehicle_repair",copy[0],"Reparación con piezas")
	_help_text(sheet,copy[1],Rect2(31,225,330,74),17)
	_materials(sheet,recipe,Rect2(31,312,328,154))
	var ready := state.can_repair_vehicle(id)
	var caption := ("Primero, las botas" if state.intro_step<Yard.Intro.DONE else "Faltan piezas") if not ready else "Reparar"
	var button := _button(sheet,caption,Rect2(31,490,328,56),_repair_vehicle.bind(id),ready,18)
	button.name = "RepairVehicle"
	button.disabled = not ready

func _repair_vehicle(id: String) -> void:
	if state.repair_vehicle(id):
		_close()
		_flush_event()
		_save()
		if id=="loader":
			_screen("loader")

func vending_menu() -> void:
	var sheet := _sheet("vending","Expendedora","Energía %d%%  ·  Caja %s" % [state.energy_percent(),Yard.money(state.cash)])
	_icon(sheet,GLYPHS["drink"],Rect2(44,238,56,56))
	var gain := mini(Yard.DRINK_ENERGY,state.max_energy()-state.energy)
	_label(sheet,"+%d de energía" % gain,Rect2(120,242,235,29),21,YELLOW)
	var copy := "Comprar · %s" % Yard.money(Yard.DRINK_COST)
	if state.energy>=state.max_energy():
		copy = "Energía al máximo"
	elif state.cash<Yard.DRINK_COST:
		copy = "Faltan %s" % Yard.money(Yard.DRINK_COST-state.cash)
	var b := _button(sheet,copy,Rect2(31,348,328,56),_drink,state.can_drink(),17)
	b.disabled = not state.can_drink()
	_label(sheet,"También puedes descansar gratis en la cama.",Rect2(32,434,322,24),13,MUTED)

func _drink() -> void:
	if state.drink():
		_close()
		_flush_event()


func vault_menu() -> void:
	var sheet := _sheet("vault","Caja fuerte","Refuerzo activo · 50 % protegido" if state.projects.reinforce else "Dinero guardado")
	_icon(sheet,GLYPHS["safe"],Rect2(40,224,55,55))
	_label(sheet,"%s / %s" % [Yard.money(state.cash),Yard.money(state.vault_capacity())],Rect2(111,224,239,42),24,YELLOW)
	if state.cash_claim>0:
		_label(sheet,"Por ingresar: "+Yard.money(state.cash_claim),Rect2(33,320,323,30),17)
		_label(sheet,"El dinero pendiente entra al hacer hueco.",Rect2(33,355,323,28),14,MUTED)
	if state.zone<3:
		_label(sheet,"Abre otra zona para guardar más.",Rect2(33,277,323,27),15,MUTED)
	if not state.last_shift.is_empty():
		var report: Dictionary = state.last_shift
		var ledger := _panel(sheet,Rect2(30,412,330,160),SHEET,LINE,12)
		_label(ledger,"Turno %d" % int(report.shift),Rect2(14,9,306,30),18)
		_label(ledger,"%d kg procesados" % int(report.kg),Rect2(14,51,305,27),15)
		var loss := int(report.stolen)
		_label(ledger,"%s robados" % Yard.money(loss) if loss>0 else "Caja intacta",Rect2(14,83,305,27),15,ALARM if loss>0 else YELLOW)
		_label(ledger,"Intrusos frenados: %d" % int(report.repelled),Rect2(14,115,305,27),14,MUTED)
		if report.get("protected",0)>0:
			_label(sheet,"Refuerzo · %s a salvo" % Yard.money(report.protected),Rect2(33,588,321,32),17,Color("#8effd9")).name = "Protection"
		_label(sheet,"Brechas al amanecer   ·   %d" % int(report.get("gaps",0)),Rect2(33,632,321,28),16,MUTED)

func jobs() -> void:
	var dispatch := state.at_dispatch()
	var sheet := _sheet("jobs","Expedición" if dispatch else "Encargos del taller","Saco: %d/%d kg" % [state.kg(),state.capacity()])
	if dispatch:
		var mass := state.dispatch_load_kg()
		var send := _button(sheet,"Vender carga · %d kg" % mass,Rect2(30,250,330,54),_stash,mass>0,16)
		send.disabled = mass==0
		return
	if state.workshop_order_open():
		_label(sheet,"Pedido del taller",Rect2(30,240,330,35),22)
		_materials(sheet,Yard.WORKSHOP_ORDER,Rect2(30,293,330,138),true)
		var ready := state.can_deliver_workshop_order()
		_button(sheet,"Entregar · %s" % Yard.money(Yard.WORKSHOP_REWARD),Rect2(30,455,330,48),_deliver_workshop_order,ready).disabled = not ready
	else:
		_label(sheet,"Encargos completados.",Rect2(30,250,330,35),18)

func _deliver_workshop_order() -> void:
	if state.deliver_workshop_order():
		_close()
		_flush_event()

func _stash() -> void:
	state.stash_all()
	_flush_event()
	jobs()
func moor_menu() -> void:
	var sheet := _sheet("moor","Amarre",Yard.money(Yard.BARGE_REPAIR_COST))
	_icon(sheet,GLYPHS["crane"],Rect2(34,220,53,53))
	_label(sheet,"Barcaza de recambios",Rect2(105,220,245,29),19)
	_label(sheet,"Carga · %d kg" % Shore.BARGE_SPARES_KG,Rect2(105,253,245,28),14,MUTED)
	_part_icon(sheet,8,Rect2(65,292,110,110))
	_part_icon(sheet,9,Rect2(215,292,110,110))
	var available := state.can_moor_barge()
	var button := _button(sheet,"Amarrar · %s" % Yard.money(Yard.BARGE_REPAIR_COST) if available else "Faltan %s" % Yard.money(maxi(0,Yard.BARGE_REPAIR_COST-state.cash)),
		Rect2(30,427,330,48),_moor_barge,available,15)
	button.disabled = not available

func _moor_barge() -> void:
	if state.moor_barge():
		_close()
		_flush_event()

func crane_repair_menu() -> void:
	var sheet := _sheet("crane","Grúa","Componentes · %d/4" % state.crew_parts())
	_icon(sheet,GLYPHS["crane"],Rect2(40,232,60,60))
	_help_text(sheet,"Repara la grúa para vender aquí y volver al Muelle con el saco vacío.",Rect2(110,235,245,80),16)
	var ready := state.crew_parts()==4 and state.tool==3 and state.zone==3
	_button(sheet,"Montar componentes",Rect2(30,340,330,54),_repair_crane,ready).disabled = not ready

func _repair_crane() -> void:
	if state.start_crane():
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
		_play("freight_cart")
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
	var title := "Localizar pieza" if focused else "Mapa de la isla"
	var sheet := _sheet("chart",title,"")
	if from_recipe:
		var close := sheet.get_node("CloseModal") as Button
		close.pressed.disconnect(_close)
		close.pressed.connect(shop)
	if focused:
		_part_icon(sheet,part,Rect2(172,157,48,48))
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

# Keep the portrait clear: the quantity goes below it, or to the right on a short row.
func _materials(parent: Control,needs: Dictionary,rect: Rect2,workshop := false,project := "",live := false) -> void:
	if needs.is_empty():
		return
	var width := floorf((rect.size.x+6.)/needs.size())-6.
	var height := rect.size.y
	var compact := height<68.
	var edge := minf(width-6.,height-(6. if compact else 23.))
	var icon_rect := Rect2(3,3,edge,edge) if compact else Rect2((width-edge)*.5,2,edge,edge)
	var count_rect := Rect2(edge+3,0,width-edge-6,height) if compact else Rect2(0,height-21,width,19)
	var bounds := Rect2(rect.position,Vector2(width,height))
	for part: int in needs:
		var required: int = needs[part]
		var tile: Control
		if project.is_empty():
			tile = _panel(parent,bounds,SHEET,LINE,7)
			tile.name = "Part%02d"%part
		else:
			tile = _button(parent,"",bounds,chart.bind(part,project))
			tile.name = "ProjectMap_%s_%02d" % [project,part]
			tile.tooltip_text = "Ver en el plano"
		_icon(tile,PartArt.icon(part),icon_rect).name = "Piece"
		var count := _label(tile,"",count_rect,16 if height>=85 else 14,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
		count.name = "Count"
		var refresh := func():
			var available := state.workshop_order_stock(part) if workshop else state.parts_available(part)
			var ready := available>=required
			count.text = "%d/%d"%[available if live else mini(available,required),required]
			count.add_theme_color_override("font_color",YELLOW if ready else INK)
			tile.accessibility_name = "%s: %d disponibles de %d necesarios" % [Yard.PARTS[part][0],available,required]
			if not project.is_empty():
				tile.accessibility_name += ". Ver en el plano."
			tile.add_theme_stylebox_override("panel" if project.is_empty() else "normal",_look(Color("#33473a") if ready else SHEET,YELLOW if ready else LINE,7))
		if live:
			_watch_shop_cash(refresh)
		else:
			refresh.call()
		bounds.position.x += width+6.

func _cartoon_label(parent: Control,copy: String,rect: Rect2,n: int,tint: Color=INK,align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := _label(parent,copy,rect,n,tint,true,align)
	label.add_theme_color_override("font_outline_color",Color("#172737"))
	label.add_theme_constant_override("outline_size",5)
	return label

func _pause_button(parent: Control,copy: String,rect: Rect2,fn: Callable,primary := false) -> Button:
	var b := _button(parent,copy,rect,fn,primary,22 if primary else 16)
	for mode in ["normal","hover","pressed","focus"]:
		var bg := Color("#ffc15b") if primary else Color("#38566b")
		if mode=="hover":
			bg = Color("#ffda87") if primary else Color("#50758b")
		elif mode=="pressed":
			bg = Color("#eaa046") if primary else Color("#2d4356")
		var style := _look(bg,Color("#162735"),12)
		style.set_border_width_all(3)
		style.border_width_bottom = 6 if mode!="pressed" else 3
		style.shadow_color = Color("#0c172d99")
		style.shadow_offset = Vector2(0,3)
		style.shadow_size = 1
		b.add_theme_stylebox_override(mode,style)
	b.add_theme_color_override("font_outline_color",Color("#192b3b"))
	b.add_theme_constant_override("outline_size",0 if primary else 3)
	return b

func _pause_setting(parent: Control,rect: Rect2,copy: String,value: String,fn: Callable,active: bool,icon_name: String) -> void:
	var b := _pause_button(parent,"",rect,fn)
	b.accessibility_name = copy+": "+value
	_icon(b,GLYPHS.get(icon_name,GLYPHS["options"]),Rect2(11,14,25,25)).modulate = Color("#ffd477") if active else Color("#b1c6c5")
	_label(b,copy,Rect2(43,5,rect.size.x-49,23),13,INK)
	_label(b,value,Rect2(43,27,rect.size.x-49,21),12,Color("#a8ecc2") if active else Color("#e4c4a4"))

func _pause_meter(parent: Control,at: Vector2,icon_name: String,copy: String,ratio: float,tint: Color) -> void:
	_icon(parent,GLYPHS[icon_name],Rect2(at.x,at.y+1,19,19)).modulate = tint
	_label(parent,copy,Rect2(at.x+24,at.y,142,24),14,INK)
	var track := _panel(parent,Rect2(at.x,at.y+26,158,13),Color("#142b39"),Color("#0c2330"),5)
	var style := track.get_theme_stylebox("panel") as StyleBoxFlat
	style.shadow_size = 0
	if ratio>0:
		var fill := _panel(track,Rect2(2,2,154*clampf(ratio,0,1),9),tint,tint,3)
		(fill.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0

func guide() -> void:
	combat_finger = -2
	_close()
	overlay_name = "guide"
	world.set_menu_open(true)
	overlay = Control.new()
	add_child(overlay)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color("#142432b9")
	overlay.add_child(shade)
	var card := Control.new()
	card.name = "Card"
	overlay.add_child(card)
	# Chunky painted lettering and mechanical shapes echo the robot, not a settings app.
	_cartoon_label(card,"PAUSA",Rect2(20,7,350,73),55,Color("#ffbc57"),HORIZONTAL_ALIGNMENT_CENTER)
	var day_badge := _panel(card,Rect2(126,76,138,29),Color("#e9a549"),Color("#172737"),9)
	var day_style := day_badge.get_theme_stylebox("panel") as StyleBoxFlat
	day_style.set_border_width_all(2)
	day_style.border_width_bottom = 4
	_label(day_badge,"DÍA %d" % state.day,Rect2(0,0,138,26),17,Color("#203445"),true,HORIZONTAL_ALIGNMENT_CENTER)
	var resume := _pause_button(card,"CONTINUAR",Rect2(32,112,326,58),_close,true)
	resume.name = "CloseModal"
	_icon(resume,preload("res://assets/ui/pause-play.svg"),Rect2(282,16,24,24))
	# A single illustrated diagnostic readout: battery and scrap.
	var bay := _icon(card,preload("res://assets/ui/pause-bay.svg"),Rect2(20,189,350,181))
	bay.stretch_mode = TextureRect.STRETCH_SCALE
	_icon(card,preload("res://assets/ui/pause-robot.svg"),Rect2(35,210,120,143))
	_cartoon_label(card,"TU ROBOT",Rect2(161,210,187,26),18,Color("#ffe6b3"))
	var charge := clampf(float(state.energy)/state.max_energy(),0,1)
	var battery_color := Color("#ff7655").lerp(Color("#ffd45d"),charge*2) if charge<.5 else Color("#ffd45d").lerp(Color("#7fe58e"),(charge-.5)*2)
	_pause_meter(card,Vector2(165,244),"energy","%d / %d" % [state.energy,state.max_energy()],charge,battery_color)
	_pause_meter(card,Vector2(165,301),"bag","%d / %d kg" % [state.kg(),state.capacity()],float(state.kg())/maxi(1,state.capacity()),Color("#f5b667"))
	_cartoon_label(card,"AJUSTES",Rect2(31,382,320,26),19,Color("#fff0cf"))
	_pause_setting(card,Rect2(29,416,162,55),"Sonido","Activo" if not state.muted else "Silencio",_mute,not state.muted,"sound")
	_pause_setting(card,Rect2(199,416,162,55),"Música","Activa" if not state.music_muted else "Silencio",_toggle_music,not state.music_muted,"music")
	_pause_setting(card,Rect2(29,480,162,55),"Movimiento","Reducido" if state.reduced else "Normal",_motion,state.reduced,"boots")
	_pause_setting(card,Rect2(199,480,162,55),"Gráficos","Fluidez" if state.fast_render else "Alta",_graphics,true,"chart")
	_pause_setting(card,Rect2(29,548,162,49),"Sangre","Visible" if state.show_blood else "Oculta",_toggle_blood,state.show_blood,"hit")
	_pause_setting(card,Rect2(199,548,162,49),"Vibración","Sí" if state.vibration else "No",_toggle_vibration,state.vibration,"hit")
	var map := _pause_button(card,"MAPA",Rect2(29,610,162,45),chart)
	_icon(map,GLYPHS["chart"],Rect2(13,17,22,22)).modulate = Color("#ffd477")
	var help := _pause_button(card,"GUÍA",Rect2(199,610,162,45),starter_help)
	_icon(help,GLYPHS["repair"],Rect2(13,17,22,22)).modulate = Color("#ffd477")
	if not good_save:
		_label(card,"No se pudo escribir el guardado.",Rect2(30,658,330,22),13,ALARM)
	_fit()

# Compact, mobile-first handbook. Each chapter fits on a phone without scrolling.
const HELP_SECTIONS := [
	["chart","Controles","Muévete e interactúa",[
		["chart","Moverte","Toca el suelo para ir allí o arrastra el dedo en cualquier dirección para dirigir al robot."],
		["hit","Interactuar","Acércate a una máquina, tienda, puerta o valla. Cuando se ilumine, tócala para usarla."],
		["boots","Salto","Con las botas de salto, mantén pulsado el suelo, arrastra para apuntar y suelta. En teclado: Mayús."],
		["options","Moto y pausa","Repara la moto con piezas. Tócala para subir o bajar y conduce arrastrando el dedo. En pausa tienes el mapa."]]],
	["cash","Chatarra y dinero","El ciclo de trabajo",[
		["bag","Recoge","Pasa junto a las piezas. La mochila se llena y el casco pierde energía. Algunas piezas requieren una palanca."],
		["press","Vende","Acércate a la placa de la trituradora con chatarra. Espera a que termine de procesarla y recibirás dinero."],
		["energy","Sin batería","No puedes recoger más, pero sí vender lo que llevas. Las luces del casco indican la carga restante."],
		["safe","Tu caja","La caja tiene un límite. Si se llena, el excedente queda pendiente y se abona al liberar espacio."]]],
	["shop","Mejoras","Invierte en tu robot",[
		["boots","Equipo","Compra primero las botas (● 500). Mejora palanca, maza, botas normales y de salto para recoger y explorar mejor."],
		["magnet","Imán pasivo","Aumenta la distancia de recogida automáticamente. No necesitas activarlo."],
		["energy","Planta","Amplía la mochila y la batería (100, 140, 200 o 280 unidades). Las correas reducen el consumo."],
		["press","Trituradora","Mejora el motor para procesar antes. La trituradora no se desgasta ni necesita reparaciones."]]],
	["day","Turno y descanso","Del día a la noche",[
		["day","Reloj de sol y luna","El disco de arriba a la derecha avanza hacia la luna. Tiembla en los últimos tics del atardecer, salvo si usas movimiento reducido."],
		["drink","Recarga extra","Desde el día 3, con el Taller abierto, puedes comprar una expendedora para recuperar energía sin dormir."],
		["night","Vuelve a la cama","Duerme en la cama para defender la caja. Si te pilla la noche fuera, solo actúan tus defensas automáticas."],
		["energy","Al amanecer","Si te apagaste, despiertas donde caíste, con tu carga. Recuperas toda la batería y puedes consultar lo ocurrido en la caja."]]],
	["shield","Defensa nocturna","Protege el dinero",[
		["hit","Ataca con el dedo","Desliza el dedo sobre los intrusos para cortar con la cuchilla. La batería nocturna se regenera. El puerto vende nuevas armas cada dos noches."],
		["deter","Aurora de la Central","Desde el día 3, con la Central abierta, toca con la cuchilla para enlazar hasta tres. Toca la Luciérnaga al abrir las alas para frenarlos."],
		["repair","Vallas","Repara pagando dinero en la tienda o tocando un tramo dañado. Mejora a acero y blindada: aguantan más, pero reparar cuesta más."],
		["shield","Fundición","Puedes reparar la Fundición por separado. Amplía la valla desde Guardia a partir del día 2 para montar sus defensas."]]],
	["helmet","Expansión y ayudas","Haz crecer el desguace",[
		["lock","Nuevas zonas","Toca la puerta iluminada. Necesitas dinero, palanca y chatarra procesada. La propia puerta muestra los requisitos."],
		["helmet","Recolectores","Contrata robots en Patio cuando abras el Taller. Recogen y venden por su cuenta. El segundo ayuda al primero."],
		["jobs","Encargos y obras","Consulta los encargos en Planta. En Dársena compra obras y repara la grúa con dinero."],
		["chart","Costa y atajos","Busca cofres y tócalos al iluminarse. Cada cofre da una mejora permanente. Cuatro de esas mejoras llevan además los repuestos de la grúa. La maza abre atajos."]]]
]

func _help_text(parent: Control,copy: String,rect: Rect2,n: int,tint: Color=INK,bold := false) -> Label:
	var label := _label(parent,copy,rect,n,tint,bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_fit_text(label)
	return label

func starter_help(page := -1) -> void:
	_close()
	overlay_name = "how"
	world.set_menu_open(true)
	overlay = Control.new()
	add_child(overlay)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color("#142432d4")
	overlay.add_child(shade)
	var card := Control.new()
	card.name = "Card"
	overlay.add_child(card)
	_cartoon_label(card,"GUÍA",Rect2(20,3,350,68),47,Color("#ffbc57"),HORIZONTAL_ALIGNMENT_CENTER)
	if page<0 or page>=HELP_SECTIONS.size():
		_cartoon_label(card,"El manual del desguace",Rect2(22,70,346,32),19,INK,HORIZONTAL_ALIGNMENT_CENTER)
		for i in HELP_SECTIONS.size():
			var section: Array = HELP_SECTIONS[i]
			var x := 24+(i%2)*174
			var y := 122+floori(i/2.0)*156
			var tile := _pause_button(card,"",Rect2(x,y,168,143),starter_help.bind(i))
			tile.name = "HelpTopic%d" % i
			tile.accessibility_name = section[1]
			var emblem := _panel(tile,Rect2(57,13,54,54),Color("#203c4d"),Color("#76939b"),13)
			_icon(emblem,GLYPHS[section[0]],Rect2(10,10,34,34)).modulate = Color("#ffd477")
			_label(tile,section[1],Rect2(4,73,160,29),15,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
			var subtitle := _help_text(tile,section[2],Rect2(9,103,150,33),12,MUTED)
			subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var back := _pause_button(card,"VOLVER A PAUSA",Rect2(24,610,342,58),guide,true)
		back.name = "CloseModal"
	else:
		var section: Array = HELP_SECTIONS[page]
		_cartoon_label(card,section[1],Rect2(22,70,346,35),24,INK,HORIZONTAL_ALIGNMENT_CENTER)
		_label(card,"%d / %d" % [page+1,HELP_SECTIONS.size()],Rect2(24,104,342,25),14,Color("#ffca75"),true,HORIZONTAL_ALIGNMENT_CENTER)
		for i in section[3].size():
			var entry: Array = section[3][i]
			var row := _panel(card,Rect2(24,139+110*i,342,104),Color("#304e60"),Color("#172737"),12)
			var style := row.get_theme_stylebox("panel") as StyleBoxFlat
			style.set_border_width_all(2)
			style.border_width_bottom = 4
			_icon(row,GLYPHS[entry[0]],Rect2(13,14,30,30)).modulate = Color("#ffd477")
			_label(row,entry[1],Rect2(53,8,277,25),17,Color("#ffe6b3"))
			var copy := _help_text(row,entry[2],Rect2(53,35,275,63),14,INK)
			_fit_text(copy)
			copy.name = "HelpCopy%d" % i
		var previous := _pause_button(card,"‹",Rect2(24,596,65,58),starter_help.bind(page-1))
		previous.disabled = page==0
		previous.accessibility_name = "Tema anterior"
		var index_button := _pause_button(card,"ÍNDICE",Rect2(99,596,192,58),starter_help.bind(-1),true)
		index_button.name = "CloseModal"
		var next := _pause_button(card,"›",Rect2(301,596,65,58),starter_help.bind(page+1))
		next.disabled = page==HELP_SECTIONS.size()-1
		next.accessibility_name = "Tema siguiente"
	_fit()

func _graphics() -> void:
	state.fast_render = not state.fast_render
	world.set_fluency(state.fast_render)
	_save()
	guide()

func _toggle_vibration() -> void:
	state.vibration = not state.vibration
	_save()
	guide()

func _toggle_blood() -> void:
	state.show_blood = not state.show_blood
	_save()
	guide()

func _toggle_music() -> void:
	state.music_muted = not state.music_muted
	_save()
	guide()

func _mute() -> void:
	state.muted = not state.muted
	if state.muted:
		sfx.hush()
	else:
		_play("switch")
	_save()
	guide()
func _motion() -> void:
	state.reduced = not state.reduced
	_save()
	guide()

func _label(parent: Control,copy: String,rect: Rect2,n: int,tint: Color=INK,bold := true,alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = copy
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = alignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",(bold_money if bold else regular_money) if "●" in copy else (BOLD if bold else FACE))
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",tint)
	parent.add_child(l)
	_track_text(l,rect.size,n)
	return l

func _track_text(control: Control,box: Vector2,n: int) -> void:
	control.set_meta("fit_box",box)
	control.set_meta("fit_font",n)
	fitted_text.append(control)
	_fit_text(control)

const SHOP_COIN_INSET := 12.0

func _shop_coin(button: Button) -> bool:
	if overlay_name not in ["shop","arms_port","jobs","moor"] or not is_instance_valid(overlay) or not overlay.is_ancestor_of(button):
		return false
	if "●" in button.text:
		# A font glyph inherits the ink color (dark on a gold purchase button).
		# Keep the original coin artwork in the button's independent icon slot.
		button.text = button.text.replace("● ","").replace("●","")
		button.set_meta("shop_coin_text",button.text)
		button.icon = GLYPHS["cash"]
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",18)
		for state_ in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
			button.add_theme_color_override("icon_"+state_+"_color",Color.WHITE)
		button.add_theme_font_override("font",BOLD)
	elif button.has_meta("shop_coin_text") and button.text!=button.get_meta("shop_coin_text"):
		button.remove_meta("shop_coin_text")
		button.icon = null
	var coin := button.has_meta("shop_coin_text")
	for state_ in ["normal","hover","pressed","disabled"]:
		var style := button.get_theme_stylebox(state_) as StyleBoxFlat
		if style == null or not button.has_theme_stylebox_override(state_):
			continue
		if coin and style.content_margin_left != SHOP_COIN_INSET:
			style.content_margin_left = SHOP_COIN_INSET
			style.content_margin_right = SHOP_COIN_INSET
		elif not coin and style.content_margin_left == SHOP_COIN_INSET:
			style.content_margin_left = -1.
			style.content_margin_right = -1.
	return coin

func _shop_money_label(label: Label, font_size: int) -> void:
	if overlay_name not in ["shop","arms_port"] or not is_instance_valid(overlay) or not overlay.is_ancestor_of(label):
		return
	var line := label.get_node_or_null("UntintedMoney") as RichTextLabel
	if "●" not in label.text:
		if line:
			line.hide()
			label.self_modulate.a = 1.0
		return
	if line == null:
		line = RichTextLabel.new()
		line.name = "UntintedMoney"
		line.mouse_filter = MOUSE_FILTER_IGNORE
		line.scroll_active = false
		line.clip_contents = true
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.self_modulate.a = 0.0
	line.show()
	var font := label.get_theme_font("font")
	line.add_theme_font_override("normal_font",BOLD if font==bold_money else FACE)
	line.add_theme_font_size_override("normal_font_size",font_size)
	line.add_theme_color_override("default_color",label.get_theme_color("font_color"))
	line.clear()
	line.push_paragraph(label.horizontal_alignment)
	var pieces := label.text.split("●")
	for i in pieces.size():
		if i>0:
			line.add_image(GLYPHS["cash"],font_size,font_size,Color.WHITE,INLINE_ALIGNMENT_CENTER)
		line.add_text(pieces[i])
	line.pop()

func _fit_text(control: Control) -> void:
	if not is_instance_valid(control):
		return
	var box: Vector2 = control.get_meta("fit_box",control.size)
	var font_size: int = control.get_meta("fit_font",16)
	var outline := control.get_theme_constant("outline_size")
	var coin := _shop_coin(control) if control is Button else false
	var copy: String = control.text
	if "●" in copy:
		var current := control.get_theme_font("font")
		if current==FACE or current==BOLD:
			control.add_theme_font_override("font",bold_money if current==BOLD else regular_money)
	var wrap: bool = control is Label and control.autowrap_mode!=TextServer.AUTOWRAP_OFF
	var key := [copy,box,font_size,outline,wrap,coin]
	if control.get_meta("fit_key",[])==key:
		return
	control.set_meta("fit_key",key)
	var font := control.get_theme_font("font")
	var width := maxf(1.,box.x-(14. if control is Button else 4.)-outline*2.-(22.+2.*(SHOP_COIN_INSET-1.) if coin else 0.))
	var height := maxf(1.,box.y-(8. if control is Button else 2.)-outline)
	var n := font_size
	while n>9:
		var measured := font.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,width,n) if wrap else font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,n)
		if measured.x<=width+.5 and measured.y<=height+.5:
			break
		n -= 1
	control.add_theme_font_size_override("font_size",n)
	control.size = box
	if control is Label:
		_shop_money_label(control,n)

func _fit_all_text() -> void:
	for i in range(fitted_text.size()-1,-1,-1):
		var control := fitted_text[i]
		if not is_instance_valid(control) or not control.is_inside_tree():
			fitted_text.remove_at(i)
		elif control.is_visible_in_tree():
			_fit_text(control)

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
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font",bold_money if "●" in copy else BOLD)
	b.add_theme_font_size_override("font_size",n)
	_skin_button(b,strong)
	b.pressed.connect(fn)
	parent.add_child(b)
	_track_text(b,rect.size,n)
	return b

func _skin_button(b: Button,strong: bool) -> void:
	for name_ in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(name_,DARK if strong else INK)
	b.add_theme_color_override("font_disabled_color",MUTED)
	b.add_theme_stylebox_override("normal",_look(YELLOW if strong else SHEET,LINE,8))
	b.add_theme_stylebox_override("hover",_look(Color("#ffed9a") if strong else Color("#315673"),YELLOW if strong else LINE,8))
	b.add_theme_stylebox_override("pressed",_look(Color("#eeb853") if strong else COLOR,LINE,8))
	b.add_theme_stylebox_override("disabled",_look(COLOR,LINE,8))

func _premiere(id: String, tag := "") -> void:
	state.films_seen[tag if tag!="" else id] = true
	_screen(id)

func _check_films() -> void:
	if state.phase=="night" and not state.reduced and not state.passive_watch:
		for enemy in state.watch.enemies:
			if enemy.has("boss") and enemy.state=="approach" and Cinema.LENGTH.has(enemy.kind) and not state.films_seen.has(enemy.kind):
				_premiere(enemy.kind)
				return
	if state.indoors or state.phase!="day" or state.reduced:
		return
	if state.merchant_present() and state.arms_port_day>0 and not state.merchant_intro_seen and not state.films_seen.has("merchant"):
		_premiere("merchant")
		return
	if state.boat.occupied and state.boat.velocity.length()>.4 and not state.films_seen.has("voyage"):
		_premiere("voyage")
		return
	if state.films_seen.erase("grid_pending"):
		_premiere("grid")
		return
	if state.films_seen.erase("drain_pending"):
		_premiere("drain")
		return
	if state.intro_step!=Yard.Intro.DONE or state.boat.occupied or state.jump_left>0. or world.bridge_following or world.freight_shot>=0:
		return
	var region := Yard.Road.region(state.position)
	var id := "biome_%d"%region
	# Home is already introduced by the opening film; only new districts premiere.
	if region>0 and Cinema.LENGTH.has(id) and not state.films_seen.has(id) and Geometry2D.is_point_in_polygon(state.position,Yard.Road.contour(region)):
		_premiere(id)
