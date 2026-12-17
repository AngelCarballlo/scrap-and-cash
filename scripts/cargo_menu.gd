extends Control
const PartArt := preload("res://scripts/part_art.gd")

# One pointer owns the drag. In a long grid quick vertical swipes scroll;
# a short hold lets touch users drag in any direction.
var game
var dual := false
var lanes: Array[Control] = []
var lists: Array[GridContainer] = []
var scrollers: Array[ScrollContainer] = []
var weights: Array[Label] = []
var gauges: Array[Panel] = []
var slots: Array[Dictionary] = []
var note: Label
var notice: Panel
var ghost: Panel
var ghost_icon: TextureRect
var pointer := -2
var selected := {}
var start := Vector2.ZERO
var dragged := false
var pressed_at := 0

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
		var track: Panel = game._panel(lane,Rect2(10,59,width-20,7),Color("#162a28"),Color("#162a28"),3)
		var fill: Panel = game._panel(track,Rect2(0,0,0,7),Color("#dbb45d"),Color("#dbb45d"),3)
		gauges.append(fill)
		var grid := GridContainer.new()
		grid.columns = 3 if dual else 5
		grid.add_theme_constant_override("h_separation",5)
		grid.add_theme_constant_override("v_separation",5)
		var span := grid.columns * (44 if dual else 54) + (grid.columns-1)*5
		var scroll := ScrollContainer.new()
		scroll.position = Vector2((width-span)*.5,70)
		scroll.size = Vector2(span+8,365)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lane.add_child(scroll)
		scrollers.append(scroll)
		scroll.add_child(grid)
		lists.append(grid)
	var hint: Label = game._label(self,"Toca o arrastra al otro panel." if dual else "Arrastra una pieza fuera para soltarla.",Rect2(33,669,326,31),15,Color("#eed29a"),true,HORIZONTAL_ALIGNMENT_CENTER)
	hint.name = "CargoHint"
	notice = game._notice_panel(self)
	notice.position = Vector2(33,704)
	note = game._notice_label(notice)
	note.name = "CargoFeedback"
	notice.hide()
	ghost = game._panel(self,Rect2(0,0,62,62),Color("#9c7139"),Color("#ffe4a3"),8)
	ghost.z_index = 8
	ghost_icon = game._icon(ghost,null,Rect2(2,2,58,58))
	ghost.hide()
	_refresh()

func fit_feedback() -> void:
	if not is_instance_valid(notice):
		return
	notice.visible = not note.text.is_empty()
	var hint := get_node("CargoHint") as Label
	if not notice.visible:
		hint.show()
		return
	var scale_y := get_global_transform().get_scale().y
	var point: int = game._notice_point(15.,scale_y)
	var height: float = game._notice_text(note,Vector2(12,6),302.,point)+12.
	var safe_bottom: float = (game.notice_safe.end.y-get_global_transform().origin.y-12.)/scale_y
	notice.position.y = minf(704.,safe_bottom-height)
	notice.size = Vector2(326.,height)
	# Feedback replaces, rather than colliding with, the helper on short screens.
	hint.visible = notice.position.y>=hint.position.y+hint.size.y+3.

func _refresh() -> void:
	var y = game.state
	var cell := 44 if dual else 54
	slots.clear()
	for i in lanes.size():
		var items: Array = y.bag if i==0 else y.warehouse
		var kg: int = y.kg() if i==0 else y.stored()
		var capacity: int = y.capacity() if i==0 else y.storage_capacity()
		weights[i].text = "%d / %d kg" % [kg,capacity]
		gauges[i].visible = kg>0
		gauges[i].size.x = gauges[i].get_parent().size.x*clampf(float(kg)/capacity,0.,1.)
		var grid := lists[i]
		var position_before := scrollers[i].scroll_vertical
		for child in grid.get_children():
			grid.remove_child(child)
			child.queue_free()
		for part in items.size():
			var count: int = items[part]
			if count==0:
				continue
			var art := PartArt.icon(part)
			for unit in count:
				var slot: Panel = _cell(grid,cell,true)
				slot.accessibility_name = y.PARTS[part][0]
				game._icon(slot,art,Rect2(2,2,cell-4,cell-4))
				slots.append({"lane":i,"part":part,"control":slot,"art":art})
		var filled := grid.get_child_count()
		var count_to_show := maxi(grid.columns*(7 if dual else 6),ceili(float(filled)/grid.columns)*grid.columns)
		for empty in range(filled,count_to_show):
			_cell(grid,cell,false)
		scrollers[i].set_deferred("scroll_vertical",position_before)

func _cell(grid: GridContainer,edge: int,filled: bool) -> Panel:
	var fill := Color("#304c43") if filled else Color("#1a302c")
	var border := Color("#55766a") if filled else Color("#344c44")
	var slot: Panel = game._panel(grid,Rect2(0,0,edge,edge),fill,border,6)
	slot.custom_minimum_size = Vector2(edge,edge)
	return slot

func _slot_at(at: Vector2) -> Dictionary:
	for item in slots:
		if scrollers[item.lane].get_global_rect().has_point(at) and item.control.get_global_rect().has_point(at):
			return item
	return {}

func _ghost(at: Vector2) -> void:
	ghost_icon.texture = selected.art
	ghost.position = get_global_transform().affine_inverse()*at+Vector2(12.,-69.)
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
		selected = _slot_at(at)
		if selected.is_empty():
			return false
		start=at
		pointer=id
		pressed_at=Time.get_ticks_msec()
		dragged=false
		return false # Let the ScrollContainer receive touch and wheel gestures.
	if pointer!=id:
		return false
	var displacement := at-start
	if is_move:
		if not dragged and displacement.length()>=11.:
			var bar := scrollers[selected.lane].get_v_scroll_bar()
			var quick_vertical := absf(displacement.y)>absf(displacement.x) and Time.get_ticks_msec()-pressed_at<250
			if id!=-1 and quick_vertical and bar.max_value>bar.page+1.:
				cancel()
				return false
			dragged=true
		if dragged:
			_ghost(at)
		return dragged
	if event.is_canceled():
		cancel()
		return true
	return _release(at,displacement)

func _release(at: Vector2,displacement: Vector2) -> bool:
	var moved := dragged
	var lane: int = selected.lane
	var part: int = selected.part
	var success := false
	var tried := false
	if dual and (moved and lanes[1-lane].get_global_rect().has_point(at) or (not moved and displacement.length()<11. and selected.control.get_global_rect().has_point(at))):
		success = game.state.move_warehouse_piece(part,lane==0)
		note.text = ("Pieza guardada" if lane==0 else "Pieza en la mochila") if success else "No cabe otra pieza."
		tried=true
	elif moved and lane==0 and not dual:
		var outside := true
		for panel in lanes:
			outside = outside and not panel.get_global_rect().has_point(at)
		if outside:
			success = game.state.drop_piece(part)
			note.text = "Pieza en el suelo. Tócala para recogerla." if success else "Aquí no puedes dejar la pieza."
			tried=true
	fit_feedback()
	cancel()
	if success:
		game._flush_event()
		_refresh()
	elif tried:
		game.sfx.cue("refuse")
	return tried or moved

func cancel() -> void:
	pointer=-2
	selected={}
	dragged=false
	ghost.hide()
