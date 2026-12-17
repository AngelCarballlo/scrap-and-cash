extends Node3D

const Workshops := preload("res://scripts/civic_workshops.gd")
const IRON := Workshops.INK
const BRASS := "#e59948"
const PAINT := "#387376"
const CELL := "#93e6cb"
const CHARGE_TIME := 1.05

var rotor: MeshInstance3D
var press_rotor: MeshInstance3D
var lamps: Array[MeshInstance3D] = []
var sparks: Array[Sprite3D] = []
var level := -1
var charge_left := 0.

static func mount(w,at: Vector3) -> Node3D:
	var frame := Node3D.new()
	w._box(frame,Vector3(0,.09,0),Vector3(3.4,.18,2.50),Workshops.STEEL)
	w._box(frame,Vector3(0,1.05,-1.05),Vector3(3.24,1.82,.22),"#263941")
	for s in [-1,1]:
		w._box(frame,Vector3(1.47*s,1.07,-.12),Vector3(.28,1.91,2.11),PAINT)
		w._box(frame,Vector3(1.49*s,1.07,.99),Vector3(.26,1.88,.18),IRON)
		for y in [.34,1.62]:
			w._box(frame,Vector3(1.49*s,y,.99),Vector3(.31,.18,.26),BRASS)
	# Empty socket and a dark bank of three level indicators before installation.
	w._box(frame,Vector3(-.44,.48,.32),Vector3(1.68,.61,1.25),Workshops.STEEL)
	for spec in [[.70,1.27,.09,IRON],[.74,.19,.74,Workshops.STEEL],[.61,.12,.87,IRON]]:
		w._cyl(frame,Vector3(-.44,1.05,spec[2]),spec[0],spec[1],spec[3],16).rotation.x=PI*.5
	# Link the flywheel and cell bank with a copper bus under the eave.
	w._box(frame,Vector3(.85,.94,.46),Vector3(.79,1.52,.83),PAINT)
	w._box(frame,Vector3(.85,1.03,.91),Vector3(.60,1.08,.085),IRON)
	w._box(frame,Vector3(.26,1.79,-.08),Vector3(1.55,.12,.15),BRASS)
	for x in [-.44,1.]:
		w._cyl(frame,Vector3(x,1.63,-.08),.068,.36,BRASS,8)
	# A tilted bank of photovoltaic cells stays legible from the playing camera.
	w._box(frame,Vector3(0,2.02,-.05),Vector3(3.39,.20,2.33),IRON)
	var panel := Node3D.new()
	frame.add_child(panel)
	panel.position = Vector3(0,2.36,-.14)
	panel.rotation.x = .23
	w._box(panel,Vector3.ZERO,Vector3(3.08,.11,1.90),"#abc6b8")
	for i in 5:
		for j in 3:
			w._box(panel,Vector3((i-2)*.598,.07,(j-1)*.605),Vector3(.565,.048,.566),"#34576f" if (i+j)%3 else "#46768e")
	for x in [-1.22,1.22]:
		w._box(frame,Vector3(x,2.28,-.85),Vector3(.12,.39,.17),PAINT)
	w._box(frame,Vector3(0,2.03,1.13),Vector3(2.42,.39,.17),IRON)
	w._box(frame,Vector3(0,1.853,1.20),Vector3(2.22,.047,.063),BRASS)

	var shop := new()
	shop.name = "DynamoShop"
	w.stage.add_child(shop)
	shop.position = at
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.mesh = w.batches.bake(frame)
	frame.free()
	shop.add_child(shell)
	var sign := Label3D.new()
	sign.name = "Fascia"
	sign.text = "DÍNAMO"
	sign.font = Workshops.FONT
	sign.font_size = 70
	sign.scale.x = 1.5
	sign.pixel_size = .0045
	sign.modulate = Color("#ffc977")
	sign.outline_size = 0
	sign.position = Vector3(0,2.055,1.24)
	shop.add_child(sign)
	shop._build_rotors(w)
	w.dynamo_shop=shop
	return shop

func _build_rotors(w) -> void:
	var wheel:=Node3D.new()
	for spec in [[.73,.10,.0,BRASS],[.61,.07,.07,IRON],[.22,.21,.16,BRASS],[.10,.08,.28,CELL]]:
		w._cyl(wheel,Vector3(0,0,spec[2]),spec[0],spec[1],spec[3],16).rotation.x=PI*.5
	for i in 12:
		var a:=TAU*i/12.
		var p:=Vector3(cos(a),sin(a),0)
		w._box(wheel,p*.42+Vector3(0,0,.16),Vector3(.32,.115,.10),"#cd6e38" if i%2 else BRASS).rotation.z=a
	w._box(wheel,Vector3(.42,0,.22),Vector3(.29,.09,.04),CELL)
	rotor=MeshInstance3D.new()
	rotor.name="Rotor"
	rotor.mesh=w.batches.bake(wheel)
	wheel.free()
	add_child(rotor)
	rotor.position=Vector3(-.44,1.05,.90)
	rotor.hide()
	for i in 3:
		lamps.append(w._box(self,Vector3(.85,.73+i*.30,.98),Vector3(.43,.18,.084),Workshops.STEEL))
	# The booth is outside the normal camera at the intake. Repeat the same
	# wheel on the left pillar of La Mandíbula, sharing its single baked mesh.
	press_rotor=MeshInstance3D.new()
	press_rotor.name="DynamoRotor"
	press_rotor.mesh=rotor.mesh
	w.machine.add_child(press_rotor)
	press_rotor.position=Vector3(-1.25,1.53,.22)
	press_rotor.scale=Vector3.ONE*.57
	press_rotor.hide()
	for i in 4:
		var spark:=Sprite3D.new()
		spark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		spark.texture=preload("res://assets/ui/energy.svg") if i==0 else preload("res://assets/ui/pickup_glint.svg")
		spark.pixel_size=.021 if i==0 else .006-.0009*i
		spark.modulate=Color(CELL) if i==0 else Color.WHITE
		spark.hide()
		w.fx.add_child(spark)
		sparks.append(spark)

func sync(w,y,dt: float) -> void:
	var installed: int=y.dynamo.level if y.civic.has("expansion") else 0
	if installed!=level:
		level=installed
		rotor.visible=level>0
		press_rotor.visible=level>0
		for i in lamps.size():
			lamps[i].material_override=w._mat(CELL,true) if i<level else w._mat(Workshops.STEEL)
	if charge_left<=0.:
		return
	charge_left=maxf(0.,charge_left-dt)
	if y.reduced or level==0 or y.phase!="day" or y.indoors:
		charge_left=0.
	var t:=1.-charge_left/CHARGE_TIME
	rotor.rotation.z=TAU*2.*(1.-(1.-t)*(1.-t))
	press_rotor.rotation.z=rotor.rotation.z
	var origin:=press_rotor.to_global(Vector3(0,0,.35))
	for i in sparks.size():
		var u:float=(t-.08-.065*i)/.72
		var spark:=sparks[i]
		spark.visible=u>0. and u<1.
		if spark.visible:
			spark.global_position=origin.lerp(w.helmet_charge.global_position,u)+Vector3.UP*sin(u*PI)*.92
			spark.scale=Vector3.ONE*minf(1.,sin(u*PI)*3.)
