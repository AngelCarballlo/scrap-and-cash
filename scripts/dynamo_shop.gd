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
	# Open-frame recovery set: four copper winding packets on a horizontal
	# shaft, connected to the dark cell bank. No solar roof hiding the drive.
	w._box(frame,Vector3(0,.35,-.84),Vector3(3.12,.45,.48),IRON)
	for x in [-1.04,.16]:
		w._box(frame,Vector3(x,.54,-.05),Vector3(.34,.86,1.72),PAINT)
		w._box(frame,Vector3(x,.22,-.05),Vector3(.59,.17,1.92),IRON)
	for z in [-.90,-.34,.22,.78]:
		w._cyl(frame,Vector3(-.44,1.16,z),.91,.236,PAINT,12).rotation.x=PI*.5
		w._cyl(frame,Vector3(-.44,1.16,z+.135),.82,.094,IRON,12).rotation.x=PI*.5
	for z in [-.67,-.11,.45]:
		w._cyl(frame,Vector3(-.44,1.16,z),.812,.31,"#ae562f",14).rotation.x=PI*.5
		for dz in [-.096,.045]:
			w._cyl(frame,Vector3(-.44,1.16,z+dz),.824,.066,"#f1a654",14).rotation.x=PI*.5
	w._cyl(frame,Vector3(-.44,1.16,.975),.68,.145,IRON,16).rotation.x=PI*.5
	w._cyl(frame,Vector3(-.44,1.16,1.05),.24,.069,Workshops.STEEL,10).rotation.x=PI*.5
	# The porcelain bushings feed a side-mounted bank; nothing crosses
	# the service door or extends beyond the original plinth.
	w._box(frame,Vector3(.98,.91,.01),Vector3(.89,1.45,1.56),PAINT)
	w._box(frame,Vector3(.98,1.69,.01),Vector3(1.,.165,1.68),IRON)
	for z in [-.42,.27]:
		w._cyl(frame,Vector3(.98,1.99,z),.10,.53,BRASS,8)
		for y in [1.82,1.99,2.16]:
			w._cyl(frame,Vector3(.98,y,z),.21,.085,"#dfd4ae",10)
	w._box(frame,Vector3(.98,2.23,-.074),Vector3(.11,.09,.83),BRASS)
	w._box(frame,Vector3(.98,.965,.817),Vector3(.65,1.05,.10),IRON)
	w._box(frame,Vector3(0,.34,1.17),Vector3(2.42,.36,.15),IRON)
	w._box(frame,Vector3(0,.15,1.24),Vector3(2.22,.045,.055),BRASS)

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
	sign.position = Vector3(0,.36,1.26)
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
	rotor.position=Vector3(-.44,1.16,1.09)
	rotor.hide()
	for i in 3:
		lamps.append(w._box(self,Vector3(.98,.65+i*.31,.888),Vector3(.43,.18,.084),Workshops.STEEL))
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
