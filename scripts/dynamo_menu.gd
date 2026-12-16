extends "res://scripts/cargo_menu.gd"

# Reuse both inventory grids and their scroll / tap / drag ownership. No
# material leaves either grid until the player confirms the complete rotor.
const NAMES := ["Rotor de cobre","Banco de carga","Volante naval"]
const HINTS := {
	23:["Vertedero","Junto a las bombas"],24:["Central","Junto a las bobinas"],
	12:["Desguace","Costa y patio"],13:["Desguace","Costa y patio"],
	19:["Central","Patio eléctrico"],22:["Cementerio","Astillero"],20:["Cementerio","Astillero"],
}
var stage: int
var parts: Array
var filled := [-1,-1,-1,-1] # Index in slots, never an item ID.
var sockets: Array[Button] = []
var meter: Panel
var bench: Panel
var clue: Panel
var confirm: Button
var tracked := -1

func build(owner,paired: bool) -> void:
	super.build(owner,paired)
	name="DynamoMenu"
	var unit = game.state.dynamo
	stage=unit.level
	parts=unit.RECIPES[mini(stage,2)]
	var target:=mini(3,stage+1)
	var complete:=stage==3
	meter=game._panel(self,Rect2(29,201,332,82),Color("#203630"),Color("#7fa58b"),9)
	var art: int=[23,24,20][target-1]
	game._crew_part_icon(meter,art,Rect2(8,6,70,70))
	game._label(meter,"N%d · %s"%[target,NAMES[target-1]],Rect2(87,7,237,30),19,game.YELLOW)
	game._label(meter,"+1 energía cada %d kg · %d al día"%[unit.STEP_KG[target],unit.LIMIT[target]],Rect2(87,38,235,30),15)
	bench=game._panel(self,Rect2(199,293,162,188),Color("#26383b"),Color("#577171"),9)
	game._label(bench,"Montaje",Rect2(12,4,91,31),17,game.YELLOW)
	game._label(bench,"",Rect2(100,4,48,31),16,game.INK,true,HORIZONTAL_ALIGNMENT_RIGHT).name="Count"
	for i in parts.size():
		var socket: Button=game._button(bench,"",Rect2(14+69*(i%2),39+69*floori(i/2.),64,64),_tap_socket.bind(i))
		socket.name="Socket%d"%i
		socket.accessibility_name=game.state.PARTS[parts[i]][0]
		game._crew_part_icon(socket,parts[i],Rect2(3,3,58,58))
		sockets.append(socket)
	clue=game._panel(self,Rect2(199,489,162,188),game.SHEET,game.LINE,9)
	game._icon(clue,null,Rect2(46,8,70,63)).name="Part"
	game._label(clue,"",Rect2(7,74,148,25),16,game.INK,true,HORIZONTAL_ALIGNMENT_CENTER).name="Area"
	game._label(clue,"",Rect2(7,99,148,23),14,game.MUTED,false,HORIZONTAL_ALIGNMENT_CENTER).name="Place"
	game._button(clue,"Ver mapa",Rect2(10,131,142,46),_locate).name="Map"
	confirm=game._button(self,"Montar",Rect2(29,730,332,54),_install,true,18)
	confirm.name="MountDynamo"
	get_node("CargoHint").hide()
	for item in slots:
		if item.part not in parts or complete:
			item.control.modulate.a=.46
	_update()

func fit_sheet(center: float,safe_top: float,safe_bottom: float) -> void:
	var card:=get_parent() as Control
	var wide: bool=game.size.x>=920
	var span:=Vector2(734,420) if wide else Vector2(390,706)
	var available:float=game.size.y-safe_top-safe_bottom
	var ratio:float=minf(game.size.x/span.x,available/(span.y+14.))
	if not wide:
		ratio=minf(ratio,1.)
	card.position=Vector2(center-.5*span.x*ratio,safe_top+(available-span.y*ratio)*.5-101*ratio)
	card.scale=Vector2.ONE*ratio
	var panel:=card.get_node("ModalPanel") as Panel
	panel.position.y=101
	panel.size=Vector2(span.x-28,span.y)
	var close:=card.get_node("CloseModal") as Button
	close.position=Vector2(span.x-81,115)
	close.size=Vector2.ONE*51
	close.set_meta("fit_box",close.size)
	close.set_meta("fit_font",29)
	var kicker:=card.get_node("ModalKicker") as Label
	kicker.size.x=268
	kicker.set_meta("fit_box",kicker.size)
	meter.position=Vector2(315,115) if wide else Vector2(29,201)
	bench.position=Vector2(374,205) if wide else Vector2(199,293)
	clue.position=Vector2(544,205) if wide else Vector2(199,489)
	note.position=Vector2(377,398) if wide else Vector2(32,681)
	confirm.position=Vector2(374,450) if wide else Vector2(29,730)
	for i in 2:
		lanes[i].position=Vector2(29+170*i,205) if wide else Vector2(29,293+196*i)
		lanes[i].size.y=299 if wide else 188
		scrollers[i].size.y=lanes[i].size.y-80

func _tap_socket(i: int) -> void:
	if stage==3:
		return
	if filled[i]>=0:
		filled[i]=-1
	_update(i)

func _release(at: Vector2,displacement: Vector2) -> bool:
	var index:=slots.find(selected)
	var tap:bool=not dragged and displacement.length()<11. and selected.control.get_global_rect().has_point(at)
	var moved:=dragged
	cancel()
	if stage==3 or index<0 or (not moved and not tap):
		return moved
	if index in filled:
		if tap:
			_tap_socket(filled.find(index))
		return true
	for i in parts.size():
		if parts[i]==slots[index].part and filled[i]==-1 and (tap or sockets[i].get_global_rect().has_point(at)):
			filled[i]=index
			if "sfx" in game:
				game.sfx.cue("socket",-1.)
			_update()
			return true
	if "sfx" in game:
		game.sfx.cue("refuse")
	note.text="Busca la silueta que encaja."
	return true

func _update(focus: int=-1) -> void:
	var y=game.state
	var complete:=stage==3
	var ready:=complete or -1 not in filled
	var locked:bool=not complete and y.zone<=stage
	for i in slots.size():
		if slots[i].part in parts and not complete:
			slots[i].control.modulate.a=.26 if i in filled else 1.
	for i in sockets.size():
		var placed:bool=complete or filled[i]>=0
		var cell:=sockets[i]
		cell.get_child(0).modulate=Color.WHITE if placed else Color("#a5c1c6b0")
		cell.add_theme_stylebox_override("normal",game._look(Color("#285345") if placed else Color("#122729"),Color("#81dfb5") if placed else Color("#627978"),8))
	bench.get_node("Count").text="%d/4"%(4 if complete else 4-filled.count(-1))
	if ready:
		tracked=-1
		clue.get_node("Part").texture=game.thumbs[23]
		clue.get_node("Area").text="Instalada" if complete else "Todo listo"
		clue.get_node("Place").text="Hoy: %d / %d"%[y.dynamo.returned,y.dynamo.LIMIT[3]] if complete else "Solo piezas"
	else:
		tracked=parts[focus if focus>=0 else filled.find(-1)]
		clue.get_node("Part").texture=game.thumbs[tracked]
		clue.get_node("Area").text=HINTS[tracked][0]
		clue.get_node("Place").text=HINTS[tracked][1]
		var map:=clue.get_node("Map") as Button
		var tier: int=y.PARTS[tracked][3]
		var available:=_has_stock(y)
		map.disabled=y.zone<tier or y.tool<tier or not available
		map.text="Ver mapa"
		if y.zone<tier:
			map.text="Zona cerrada"
		elif y.tool<tier:
			map.text="Palanca N%d"%tier
		elif not available:
			map.text="Hasta mañana"
	clue.get_node("Map").visible=not ready
	note.text="Toca o arrastra cada pieza a su silueta."
	if ready:
		note.text="La prensa no recarga una batería vacía."
	confirm.disabled=locked or not ready
	confirm.text="Volver al patio" if complete else (["Abre el Vertedero","Abre la Central","Abre el Cementerio"][stage] if locked else "Montar")
	game._skin_button(confirm,not confirm.disabled)

func _has_stock(y) -> bool:
	for i in y.sites.size():
		if y.sites[i].part==tracked and y.sites[i].zone<=y.zone and y.stock[i]>0:
			return true
	return false

func _locate() -> void:
	if tracked>=0:
		game.chart(tracked)
		# The chart pauses the yard. Keep the four provisional unit indices,
		# not this menu or its now discarded inventory controls.
		var close:=game.overlay.get_node("Card/CloseModal") as Button
		close.pressed.disconnect(game._close)
		close.pressed.connect(game._dynamo_menu.bind(filled.duplicate()))

func _install() -> void:
	if stage==3:
		game._close()
		return
	if not confirm.disabled and -1 not in filled:
		var lanes_used:=filled.map(func(i): return slots[i].lane)
		var unit=game.state.dynamo
		if unit.install(game.state,stage,lanes_used):
			game._flush_event()
			game._dynamo_menu()
			game.cargo_menu.note.text="Dínamo N%d instalada · Hoy +%d/%d"%[unit.level,unit.returned,unit.LIMIT[unit.level]]
