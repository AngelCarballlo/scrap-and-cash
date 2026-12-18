extends Control

const Chart := preload("res://scripts/coast_chart.gd")
const NAMES := ["Rotor de cobre","Banco de carga","Volante naval"]
const ZONES := ["Abre el Vertedero","Abre la Central","Abre el Cementerio"]
var game
var stage: int
var confirm: Button
var finder: Button

func build(owner) -> void:
	game=owner
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var y=game.state
	var unit=y.dynamo
	stage=unit.level
	var tier:=mini(stage+1,3)
	var card:=get_parent() as Control
	card.get_node("ModalKicker").hide()
	game._label(self,"Recupera energía al descargar tu mochila",Rect2(31,174,328,25),16)
	game._label(self,"en La Mandíbula.",Rect2(31,199,328,24),16)
	var row:Panel=game._panel(self,Rect2(29,238,332,205),game.SHEET,game.LINE,9)
	var glyph:TextureRect=game._icon(row,game.GLYPHS.energy,Rect2(12,11,26,26))
	glyph.modulate=game.YELLOW
	game._label(row,NAMES[tier-1],Rect2(46,8,198,30),18)
	game._label(row,"N%d / 3"%tier,Rect2(246,8,72,30),15,game.YELLOW,true,HORIZONTAL_ALIGNMENT_RIGHT)
	game._label(row,"+1 cada %d kg · hasta +%d al día"%[unit.STEP_KG[tier],unit.LIMIT[tier]],Rect2(12,46,309,28),16,game.MUTED)
	if stage==3:
		game._icon(row,game.GLYPHS.energy,Rect2(112,91,36,36)).modulate=game.YELLOW
		game._label(row,"Nivel máximo",Rect2(13,146,306,30),18,game.INK,true,HORIZONTAL_ALIGNMENT_CENTER)
		game._label(row,"+%d hoy"%unit.returned,Rect2(155,91,130,38),18)
		return
	var needs:Dictionary=unit.recipe(stage)
	game._materials(row,needs,Rect2(12,87,308,105))
	var missing:=-1
	var exhausted:=false
	for part: int in needs:
		if int(needs[part])<=y.parts_available(part) or y.zone<y.PARTS[part][3] or y.tool<y.PARTS[part][3]:
			continue
		if Chart.supplies(y,part).is_empty():
			exhausted=true
			continue
		missing=part
		break
	var ready:bool=unit.can_install(y,stage)
	var action:=("Instalar" if stage==0 else "Mejorar")+" · N%d"%tier
	if not ready:
		action=ZONES[stage] if y.zone<=stage else "Faltan piezas"
	confirm=game._button(self,action,Rect2(29,456,332,58),_install,ready,18)
	confirm.name="MountDynamo"
	confirm.disabled=not ready
	if missing>=0 or exhausted:
		var hint: String="Hasta mañana" if missing<0 else "Localizar "+str(y.PARTS[missing][0])
		finder=game._button(self,hint,Rect2(29,524,332,48),_locate.bind(missing),false,15)
		finder.disabled=missing<0

func _install() -> void:
	if confirm.disabled or not game.state.dynamo.install(game.state,stage):
		return
	confirm.disabled=true
	confirm.text="N%d instalada"%(stage+1)
	game._skin_button(confirm,false)
	var used:Dictionary=game.state.dynamo.recipe(stage)
	for part:int in used:
		var tile:=find_child("Part%02d"%part,true,false) as Panel
		var amount:=int(used[part])
		var count:=tile.get_node("Count") as Label
		count.text="%d usada%s"%[amount,"s" if amount!=1 else ""]
		count.add_theme_color_override("font_color",game.MUTED)
		tile.accessibility_name="%s: %d pieza%s utilizada%s"%[game.state.PARTS[part][0],amount,"s" if amount!=1 else "","s" if amount!=1 else ""]
		tile.add_theme_stylebox_override("panel",game._look(game.SHEET,game.LINE,7))
	game._flush_event()
	# Leave the receipt under the finger. A second tap cannot buy another level.

func _locate(part: int) -> void:
	game.chart(part)
	var close:Button=game.overlay.get_node("Card/CloseModal")
	close.pressed.disconnect(game._close)
	close.pressed.connect(game._dynamo_menu)

func fit_sheet(center: float,safe_top: float,safe_bottom: float) -> void:
	var card:=get_parent() as Control
	var panel:Panel=card.get_node("ModalPanel")
	var bottom:float=584. if finder else (526. if confirm else 455.)
	var height:=bottom-101.
	var available:float=game.size.y-safe_top-safe_bottom
	var ratio:=minf(1.7,minf(game.size.x/390.,(available-20.)/height))
	card.scale=Vector2.ONE*ratio
	card.position=Vector2(center-195.*ratio,safe_top+(available-height*ratio)*.5-101.*ratio)
	panel.position.y=101.
	panel.size.y=height
