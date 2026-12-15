extends Control

# One pointer owns a drag. A vertical swipe on a row still scrolls; the grip
# deliberately captures from its own column. Touch emulation must not submit twice.
var game
var dual := false
var lanes: Array[Control] = []
var lists: Array[VBoxContainer] = []
var scrollers: Array[ScrollContainer] = []
var weights: Array[Label] = []
var gauges: Array[ProgressBar] = []
var rows: Array[Dictionary] = []
var note: Label
var ghost: Panel
var ghost_text: Label
var pointer := -2
var selected := {}
var start := Vector2.ZERO
var dragged := false
var thumb_grip := false

func build(owner,paired: bool) -> void:
	game = owner
	dual = paired
	name = "CargoMenu"
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in (2 if paired else 1):
		var width := 162 if paired else 332
		var lane: Panel = game._panel(self,Rect2(29+i*170,215,width,446),Color("#203631"),Color("#48635a"),10)
		lane.name = "BackpackLane" if i==0 else "StockroomLane"
		lanes.append(lane)
		game._label(lane,"Mochila" if i==0 else "Almacén",Rect2(10,9,width-20,25),18,Color("#ffe6b4"))
		weights.append(game._label(lane,"",Rect2(10,35,width-20,22),13,Color("#cad5cb")))
		var meter := ProgressBar.new()
		meter.position = Vector2(10,58)
		meter.size = Vector2(width-20,4)
		meter.show_percentage = false
		meter.add_theme_stylebox_override("background",game._look(Color("#162a28"),Color("#162a28"),2))
		meter.add_theme_stylebox_override("fill",game._look(Color("#dbb45d"),Color("#dbb45d"),2))
		lane.add_child(meter)
		gauges.append(meter)
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(5,70)
		scroll.size = Vector2(width-10,365)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lane.add_child(scroll)
		scrollers.append(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation",4)
		scroll.add_child(list)
		lists.append(list)
	var hint: Label = game._label(self,"Toca o arrastra al otro panel." if dual else "Arrastra una pieza fuera del panel para soltarla.",Rect2(33,669,326,31),15,Color("#eed29a"),true,HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "CargoHint"
	note = game._label(self,"",Rect2(33,704,326,43),14,Color("#dce4d9"),false,HORIZONTAL_ALIGNMENT_CENTER)
	note.name = "CargoFeedback"
	ghost = game._panel(self,Rect2(0,0,133,33),Color("#9c7139"),Color("#ffe4a3"),8)
	ghost.z_index = 8
	ghost_text = game._label(ghost,"",Rect2(6,0,121,33),14,Color("#fff5d8"),true,HORIZONTAL_ALIGNMENT_CENTER)
	ghost.hide()
	_refresh()

func _refresh() -> void:
	var y = game.state
	var widths := [162,162] if dual else [332]
	rows.clear()
	for i in lanes.size():
		var items: Array = y.bag if i==0 else y.warehouse
		var kg: int = y.kg() if i==0 else y.stored()
		var capacity: int = y.capacity() if i==0 else y.storage_capacity()
		weights[i].text = "%d / %d kg" % [kg,capacity]
		gauges[i].max_value = capacity
		gauges[i].value = kg
		var list := lists[i]
		var position_before := scrollers[i].scroll_vertical
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()
		for part in items.size():
			var count: int = items[part]
			if count==0:
				continue
			var width: int = widths[i]-18
			var row: Panel = game._panel(list,Rect2(0,0,width,59),Color("#304c43"),Color("#486a59"),7)
			row.name = "Part%d" % part
			row.custom_minimum_size = Vector2(0,59)
			var art: Texture2D = load("res://assets/parts/thumbs/%02d.png" % part)
			game._icon(row,art,Rect2(5,10,35,35))
			var label_width: int = width-75
			game._label(row,game.state.PARTS[part][0],Rect2(42,4,width-47,23),14,Color("#fff2db"))
			game._label(row,"×%d  ·  %d kg" % [count,count*int(y.PARTS[part][1])],Rect2(42,29,label_width,22),11,Color("#d4e4db"),false)
			var grip := Control.new()
			grip.name = "Grip"
			grip.position = Vector2(width-34,18)
			grip.size = Vector2(34,41)
			grip.mouse_filter = MOUSE_FILTER_IGNORE
			row.add_child(grip)
			for line in 3:
				var bar := ColorRect.new()
				bar.color = Color("#d9bf85")
				bar.position = Vector2(11,14+line*5)
				bar.size = Vector2(12,2)
				bar.mouse_filter = MOUSE_FILTER_IGNORE
				grip.add_child(bar)
			rows.append({"lane":i,"part":part,"row":row,"grip":grip})
		if list.get_child_count()==0:
			var empty: Label = game._label(list,"Vacío",Rect2(0,0,120,44),14,Color("#92aaa0"),false,HORIZONTAL_ALIGNMENT_CENTER)
			empty.custom_minimum_size.y = 44
		scrollers[i].set_deferred("scroll_vertical",position_before)

func _row_at(at: Vector2) -> Dictionary:
	for item in rows:
		if scrollers[item.lane].get_global_rect().has_point(at) and item.row.get_global_rect().has_point(at):
			return item
	return {}

func _ghost(at: Vector2) -> void:
	ghost_text.text = game.state.PARTS[selected.part][0]
	ghost.position = get_global_transform().affine_inverse()*at+Vector2(12.,-44.)
	ghost.show()

func route_event(event: InputEvent) -> bool:
	var id := -2
	var is_move := false
	var at := Vector2.ZERO
	if event is InputEventScreenTouch:
		id=event.index
		at=event.position
	elif event is InputEventScreenDrag:
		id=event.index
		at=event.position
		is_move=true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		id=-1
		at=event.position
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		id=-1
		at=event.position
		is_move=true
	if id==-2:
		return false
	if not is_move and event.is_pressed():
		if pointer!=-2:
			return false
		selected = _row_at(at)
		if selected.is_empty():
			return false
		start=at
		pointer=id
		thumb_grip=selected.grip.get_global_rect().has_point(at)
		dragged=false
		return thumb_grip # elsewhere on touch allow the ScrollContainer to begin
	if pointer!=id:
		return false
	var displacement := at-start
	if is_move:
		if not dragged and displacement.length()>=11.:
			if id!=-1 and not thumb_grip and absf(displacement.y)>absf(displacement.x):
				cancel() # Normal touch scrolling on the body of a row.
				return false
			dragged=true
		if dragged:
			_ghost(at)
		return dragged or thumb_grip
	if event.is_canceled():
		cancel()
		return true
	var moved := dragged or (thumb_grip and displacement.length()>=11.)
	var lane: int = selected.lane
	var part: int = selected.part
	var success := false
	var tried := false
	if dual and (moved and lanes[1-lane].get_global_rect().has_point(at) or (not moved and displacement.length()<11. and selected.row.get_global_rect().has_point(at))):
		success = game.state.move_warehouse_piece(part,lane==0)
		note.text = ("Pieza guardada" if lane==0 else "Pieza en la mochila") if success else "No cabe otra pieza."
		tried=true
	elif moved and lane==0 and not dual:
		var outside := true
		for panel in lanes:
			outside = outside and not panel.get_global_rect().has_point(at)
		if outside:
			success = game.state.drop_piece(part)
			note.text = "En el suelo · tócala para recogerla" if success else "Aquí no se puede dejar la pieza."
			tried=true
	cancel()
	if success:
		game._flush_event()
		_refresh()
	return tried or moved

func cancel() -> void:
	pointer=-2
	selected={}
	dragged=false
	thumb_grip=false
	ghost.hide()
