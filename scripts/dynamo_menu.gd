extends "res://scripts/cargo_menu.gd"

# Reuse both inventory grids and their scroll / tap / drag ownership. No
# material leaves either grid until the player confirms the complete rotor.
const NAMES := ["Rotor de cobre","Banco de carga","Volante naval"]
const MINT := Color("#93e6cb")
const EXAMPLE_KG := 12
const HINTS := {
	23:["Vertedero","Junto a las bombas"],24:["Central","Junto a las bobinas"],
	12:["Desguace","Costa y patio"],13:["Desguace","Costa y patio"],
	19:["Central","Patio eléctrico"],22:["Cementerio","Astillero"],20:["Cementerio","Astillero"],
}
var stage: int
var art: int
var parts: Array
var filled := [-1,-1,-1,-1] # Index in slots, never an item ID.
var sockets: Array[Button] = []
var meter: Panel
var status: Panel
var flow: Panel
var rules: Panel
var help: Button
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
	var complete:=stage==3
	art=[23,24,20][mini(stage,2)]
	_build_meters(unit)
	_build_guide(unit)
	bench=game._panel(self,Rect2(199,293,162,188),Color("#26383b"),Color("#577171"),9)
	game._label(bench,"Montaje",Rect2(12,4,91,31),17,game.YELLOW)
	game._label(bench,"",Rect2(100,4,48,31),16,game.INK,true,HORIZONTAL_ALIGNMENT_RIGHT).name="Count"
	for i in parts.size():
		var socket: Button=game._button(bench,"",Rect2(10+74*(i%2),38+73*floori(i/2.),68,68),_tap_socket.bind(i))
		socket.name="Socket%d"%i
		socket.accessibility_name=game.state.PARTS[parts[i]][0]
		game._part_icon(socket,parts[i],Rect2(2,2,64,64))
		sockets.append(socket)
	clue=game._panel(self,Rect2(199,489,162,188),game.SHEET,game.LINE,9)
	game._icon(clue,null,Rect2(46,8,70,63)).name="Part"
	game._label(clue,"",Rect2(7,74,148,25),16,game.INK,true,HORIZONTAL_ALIGNMENT_CENTER).name="Area"
	game._label(clue,"",Rect2(7,99,148,23),14,game.MUTED,false,HORIZONTAL_ALIGNMENT_CENTER).name="Place"
	game._button(clue,"Ver mapa",Rect2(10,131,142,46),_locate).name="Map"
	help=game._button(self,"Cómo funciona",Rect2(29,825,140,54),_toggle_help,false,15)
	help.name="DynamoHelp"
	confirm=game._button(self,"Montar",Rect2(177,825,184,54),_install,true,18)
	confirm.name="MountDynamo"
	get_node("CargoHint").hide()
	for item in slots:
		if item.part not in parts or complete:
			item.control.modulate.a=.46
	_show_guide(complete)

func _build_meters(unit) -> void:
	var y=game.state
	status=game._panel(self,Rect2(29,196,332,80),game.SHEET,game.LINE,9)
	var installed: String="Rotor instalado · +1 cada %d kg"%unit.STEP_KG[stage] if stage else "Apagada · falta el rotor"
	game._label(status,installed,Rect2(12,3,308,26),17,MINT if stage else game.MUTED).name="Installed"
	var daily: int=unit.LIMIT[stage]
	_gauge(12,"energy","Batería",y.energy,y.max_energy(),game.ALARM if y.energy==0 else MINT)
	_gauge(174,"day","Hoy +",unit.returned,daily,game.YELLOW if daily else game.MUTED)
	meter=game._panel(self,Rect2(29,284,332,104),Color("#203630"),Color("#7fa58b"),9)
	game._icon(meter,null,Rect2(6,16,72,72)).name="Part"
	game._label(meter,"",Rect2(82,5,241,30),18,game.YELLOW).name="Upgrade"
	game._label(meter,"",Rect2(82,35,241,30),15).name="Rate"
	game._label(meter,"",Rect2(82,65,241,30),15,MINT).name="Example"

func _gauge(x: int,icon: String,caption: String,amount: int,maximum: int,tint: Color) -> void:
	game._icon(status,game.GLYPHS[icon],Rect2(x,33,21,21)).modulate=tint
	var value:=str(amount)+("/%d"%maximum if maximum else "")
	game._label(status,caption+(" " if icon=="energy" else "")+value,Rect2(x+25,31,122,25),15).name=icon
	var track: Panel=game._panel(status,Rect2(x,59,146,8),game.COLOR,game.COLOR,3)
	var fill: Panel=game._panel(track,Rect2(0,0,146.*amount/maxi(1,maximum),8),tint,tint,3)
	fill.name="Charge"
	fill.visible=amount>0

func _offer(unit) -> void:
	var target:=maxi(1,stage) if flow.visible else stage+1
	var prefix: String="Mejora " if target>stage and stage>0 else ""
	meter.get_node("Part").texture=PartArt.icon([23,24,20][target-1])
	meter.get_node("Upgrade").text="%sN%d · %s"%[prefix,target,NAMES[target-1]]
	meter.get_node("Rate").text="+1 energía cada %d kg · %d al día"%[unit.STEP_KG[target],unit.LIMIT[target]]
	var output: int=unit.yield_for(EXAMPLE_KG,target)
	var example: String="hasta +%d"%output
	if stage>0 and target>stage:
		example="de +%d a +%d"%[unit.yield_for(EXAMPLE_KG,stage),output]
	meter.get_node("Example").text="%d kg · %s de energía"%[EXAMPLE_KG,example]

func _build_guide(unit) -> void:
	var tier:=maxi(1,stage)
	var step: int=unit.STEP_KG[tier]
	flow=game._panel(self,Rect2(29,398,332,188),game.SHEET,game.LINE,9)
	flow.name="ChargeGuide"
	game._label(flow,"Una descarga en N%d"%tier,Rect2(12,6,308,28),18,game.YELLOW)
	var labels:=["%d kg"%EXAMPLE_KG,"La Mandíbula","+%d energía"%unit.yield_for(EXAMPLE_KG,tier)]
	for i in 3:
		var center:=54+112*i
		game._icon(flow,game.GLYPHS[["bag","press","energy"][i]],Rect2(center-19,41,38,38)).modulate=MINT
		game._label(flow,labels[i],Rect2(center-54,84,108,24),15,game.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
		if i<2:
			var arrow: TextureRect=game._icon(flow,game.GLYPHS.arrow,Rect2(center+43,47,26,26))
			arrow.pivot_offset=arrow.size*.5
			arrow.rotation=PI*.5
	game._label(flow,"Solo tu mochila, también en la 2ª entrada.",Rect2(12,118,308,25),15)
	game._label(flow,"Sin vehículos, envíos ni otras prensas.",Rect2(12,144,308,25),15,game.MUTED,false)
	rules=game._panel(self,Rect2(29,594,332,188),game.SHEET,game.LINE,9)
	game._label(rules,"Reserva al menos 1 de batería",Rect2(12,6,308,28),18,game.YELLOW)
	game._label(rules,"Si está vacía o llena, no recuperas energía.",Rect2(12,37,308,26),15)
	game._label(rules,"Cada lote cuenta por separado.",Rect2(12,70,308,26),15)
	game._label(rules,"%d kg dan +0 · %d kg dan +1 · %d kg dan +2"%[step-1,step,2*step],Rect2(12,99,308,26),15,MINT)
	game._label(rules,"El límite de +%d se renueva al amanecer."%unit.LIMIT[tier],Rect2(12,143,308,26),15)

func _toggle_help() -> void:
	_show_guide(not flow.visible)

func _show_guide(show_help: bool) -> void:
	cancel()
	for lane in lanes:
		lane.visible=not show_help
	bench.visible=not show_help
	clue.visible=not show_help
	flow.visible=show_help
	rules.visible=show_help
	help.visible=stage<3
	help.text="Ver montaje" if show_help else "Cómo funciona"
	_offer(game.state.dynamo)
	_update()

func route_event(event: InputEvent) -> bool:
	return not flow.visible and super.route_event(event)

func fit_sheet(center: float,safe_top: float,safe_bottom: float) -> void:
	var card:=get_parent() as Control
	var wide: bool=game.size.x>=920
	var span:=Vector2(734,488) if wide else Vector2(390,790)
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
	kicker.position=Vector2(315,124) if wide else Vector2(31,164)
	kicker.size.x=268
	kicker.set_meta("fit_box",kicker.size)
	status.position=Vector2(29,184) if wide else Vector2(29,196)
	meter.position=Vector2(374,172) if wide else Vector2(29,284)
	bench.position=Vector2(374,286) if wide else Vector2(199,398)
	clue.position=Vector2(544,286) if wide else Vector2(199,594)
	flow.position=Vector2(29,286) if wide else Vector2(29,398)
	rules.position=Vector2(374,286) if wide else Vector2(29,594)
	note.position=Vector2(377,474) if wide else Vector2(32,782)
	help.position=Vector2(374,519) if wide else Vector2(29,825)
	confirm.position=help.position+Vector2(148 if stage<3 else 0,0)
	confirm.size.x=184 if stage<3 else 332
	confirm.set_meta("fit_box",confirm.size)
	for i in 2:
		lanes[i].position=Vector2(29+170*i,286) if wide else Vector2(29,398+196*i)
		lanes[i].size.y=287 if wide else 188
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
	if flow.visible:
		note.text="Nivel máximo" if stage==3 else "Puedes volver al montaje sin perder las piezas."
		confirm.disabled=false
		confirm.text="Volver al patio"
		game._skin_button(confirm,true)
		return
	var ready:=-1 not in filled
	var locked:bool=y.zone<=stage
	for i in slots.size():
		if slots[i].part in parts:
			slots[i].control.modulate.a=.26 if i in filled else 1.
	for i in sockets.size():
		var placed:bool=filled[i]>=0
		var cell:=sockets[i]
		cell.get_child(0).modulate=Color.WHITE if placed else Color("#d0dbdc8c")
		cell.add_theme_stylebox_override("normal",game._look(Color("#285345") if placed else Color("#122729"),Color("#81dfb5") if placed else Color("#627978"),8))
	bench.get_node("Count").text="%d/4"%(4-filled.count(-1))
	if ready:
		tracked=-1
		clue.get_node("Part").texture=PartArt.icon(art)
		clue.get_node("Area").text="Todo listo"
		clue.get_node("Place").text="Solo piezas"
	else:
		tracked=parts[focus if focus>=0 else filled.find(-1)]
		clue.get_node("Part").texture=PartArt.icon(tracked)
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
		note.text="Necesitas batería y espacio para recargar."
	confirm.disabled=locked or not ready
	confirm.text=["Abre el Vertedero","Abre la Central","Abre el Cementerio"][stage] if locked else "Montar N%d"%(stage+1)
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
	if flow.visible:
		game._close()
		return
	if not confirm.disabled and -1 not in filled:
		var lanes_used:=filled.map(func(i): return slots[i].lane)
		var unit=game.state.dynamo
		if unit.install(game.state,stage,lanes_used):
			game._flush_event()
			game._dynamo_menu()
			# The 0 -> 1 transition happens only once, including across saves.
			if stage==0:
				game.cargo_menu._show_guide(true)
			game.cargo_menu.note.text="Dínamo N%d instalada · Hoy +%d/%d"%[unit.level,unit.returned,unit.LIMIT[unit.level]]
