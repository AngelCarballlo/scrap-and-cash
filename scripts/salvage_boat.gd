extends RefCounted

# V03 is a short workboat. +Z points toward the bow; the three hold
# positions are aft, leaving a clear working side for the derrick.
const INK := "#213446"
const RUBBER := "#182436"
const PETROL := "#166675"
const STRIPE := "#fff0bc"
const OXIDE := "#b5492e"
const AMBER := "#ef8726"
const GOLD := "#ffbb32"
const GLASS := "#347e98"
const EYE := Vector3(0,.463,0)
const STOW := Vector3(-.29,.74,.77)
const OUTLINE := [Vector2(-.52,-.72), Vector2(.52,-.72), Vector2(.67,-.51),
	Vector2(.67,.38), Vector2(.53,.73), Vector2(.22,1.02), Vector2(0,1.12),
	Vector2(-.22,1.02), Vector2(-.53,.73), Vector2(-.67,.38), Vector2(-.67,-.51)]

var hatch: MeshInstance3D
var light: MeshInstance3D
var arm: MeshInstance3D
var rail: MeshInstance3D
var winch: MeshInstance3D
var cable: MeshInstance3D
var hold: Array[MeshInstance3D] = []
var rest: Transform3D
var lifted := -1

# Drift the foam east within the same channel as the physical current.
const CHANNEL := preload("res://scripts/recovery_machine.gd").CHANNEL
var foam := MultiMesh.new()

func channel(w) -> void:
	var patch := Node3D.new()
	for dot: Vector3 in [Vector3(0,0,.24),Vector3(-.25,-.11,.115),Vector3(-.41,.03,.049)]:
		var fleck: MeshInstance3D = w._cyl(patch,Vector3(dot.x,0,dot.y),1.,.007,"#83dfdb",6)
		fleck.scale = Vector3(dot.z,1.,.034)
	foam.mesh = w.batches.bake(patch)
	patch.free()
	foam.transform_format = MultiMesh.TRANSFORM_3D
	foam.instance_count = 11
	var drift := MultiMeshInstance3D.new()
	drift.name = "ChannelFoam"
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drift.multimesh = foam
	w.stage.add_child(drift)
	_drift(0.)

func fleck(k: int,clock: float) -> Transform3D:
	var x := fposmod(clock*.44+3.06*k,CHANNEL.size.x)
	var z := fposmod(1.16*k,2.38)+.32+.09*sin(2.*k+clock)
	var size := smoothstep(.0,.67,minf(x,CHANNEL.size.x-x))*(.81+.22*sin(1.92*k+clock))
	var basis := Basis(Vector3.UP,.14*cos(k)).scaled(Vector3(size,1.,size))
	return Transform3D(basis,Vector3(CHANNEL.position.x+x,-.50,CHANNEL.position.y+z))

func _drift(clock: float) -> void:
	for k in foam.instance_count:
		foam.set_instance_transform(k,fleck(k,clock))

func _bake(w,shape: Node3D,parent: Node3D,label: String) -> MeshInstance3D:
	var cast := MeshInstance3D.new()
	cast.name = label
	cast.mesh = w.batches.bake(shape)
	shape.free()
	parent.add_child(cast)
	return cast

# Paint the keel, strakes, rubbing rail and deck on the same flared outline.
func _hull(w,shape: Node3D) -> void:
	var mesh := ArrayMesh.new()
	var lower := PackedVector3Array()
	for band in [[-.14,.72,INK],[.22,.93,OXIDE],[.43,1.,PETROL],[.49,1.,STRIPE],[.57,1.025,INK],[.57,0.,"#a36b3d"]]:
		var upper := PackedVector3Array()
		for p: Vector2 in OUTLINE:
			var sheer := .11*smoothstep(.35,1.12,p.y)
			upper.append(Vector3(p.x*band[1],band[0]+sheer*band[1],p.y*band[1]))
		if not lower.is_empty():
			var sheet := SurfaceTool.new()
			sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
			sheet.set_smooth_group(-1)
			for i in upper.size():
				for point in [upper[i-1],lower[i-1],lower[i]]:
					sheet.add_vertex(point)
				if band[1]>0.:
					for point in [upper[i-1],lower[i],upper[i]]:
						sheet.add_vertex(point)
			sheet.generate_normals()
			sheet.set_material(w._mat(band[2]))
			sheet.commit(mesh)
		lower = upper
	var hull := MeshInstance3D.new()
	hull.mesh = mesh
	shape.add_child(hull)
	for side in [-1,1]:
		for z in [-.36,.28]:
			w._torus(shape,Vector3(side*.685,.38,z),.096,.195,RUBBER)
			shape.get_child(-1).rotation.z = PI*.5
			w._box(shape,Vector3(side*.715,.548,z),Vector3(.058,.17,.052),STRIPE).rotation.z = side*.25
		w._cyl(shape,Vector3(side*.44,.65,.59),.046,.18,INK,8)
		w._cyl(shape,Vector3(side*.44,.745,.59),.07,.04,STRIPE,8)
		w._box(shape,Vector3(side*.42,.63,.79),Vector3(.067,.10,.53),OXIDE).rotation.y=-side*.83
		w._box(shape,Vector3(side*.54,.36,-.67),Vector3(.17,.37,.11),RUBBER).rotation.y=-side*.5
	for x in [-.45,-.22,0.,.22,.45]:
		w._box(shape,Vector3(x,.576,-.19),Vector3(.018,.014,.96),"#613e34")
	w._box(shape,Vector3(0,.611,-.655),Vector3(1.11,.1,.07),OXIDE)
	w._cyl(shape,Vector3(0,.36,-.702),.136,.16,INK,10).rotation.x=PI*.5

func _wheelhouse(w,shape: Node3D) -> void:
	var cabin := Vector3(.265,.58,.135)
	w._box(shape,cabin+Vector3.UP*.28,Vector3(.54,.56,.58),STRIPE)
	w._box(shape,cabin+Vector3.UP*.415,Vector3(.565,.292,.60),INK)
	for side in [-1,1]:
		for x in [-.122,.122]:
			w._box(shape,cabin+Vector3(x,.417,side*.305),Vector3(.209,.208,.028),GLASS)
			w._box(shape,cabin+Vector3(x,.47,side*.321),Vector3(.198,.044,.008),"#93dce1")
		w._box(shape,cabin+Vector3(side*.277,.417,0),Vector3(.038,.212,.48),GLASS)
		w._box(shape,cabin+Vector3(side*.29,.417,0),Vector3(.043,.229,.042),STRIPE)
	w._box(shape,cabin+Vector3.UP*.593,Vector3(.677,.118,.722),OXIDE)
	w._box(shape,cabin+Vector3.UP*.648,Vector3(.59,.051,.618),AMBER)
	w._box(shape,cabin+Vector3(0,.625,-.343),Vector3(.63,.039,.037),STRIPE)
	for k in 3:
		w._box(shape,cabin+Vector3(.112,.676,-.1+k*.072),Vector3(.195,.019,.042),INK)
	w._cyl(shape,cabin+Vector3(-.13,.728,.12),.096,.131,INK,10)
	# Finned exhaust with a hollow dark cap, below the boom's sweep.
	w._cyl(shape,Vector3(.532,.95,-.23),.071,.67,INK,9)
	for h in [1.12,1.20]:
		w._cyl(shape,Vector3(.532,h,-.23),.082,.031,STRIPE,9)
	w._torus(shape,Vector3(.532,1.29,-.23),.043,.087,OXIDE)
	w._box(shape,Vector3(.24,.59,-.426),Vector3(.446,.046,.388),INK)
	for side in [-1,1]:
		w._cyl(shape,Vector3(.24+side*.11,.623,-.443),.061,.062,OXIDE,8)

func build(w,model: Node3D,pivot: Node3D,grab: Node3D,part: Mesh) -> void:
	var shape := Node3D.new()
	_hull(w,shape)
	_wheelhouse(w,shape)
	w._cyl(shape,Vector3(-.285,.64,.08),.24,.15,INK,12)
	w._cyl(shape,Vector3(-.285,.86,.08),.173,.38,GOLD,10)
	w._cyl(shape,Vector3(-.285,1.02,.08),.206,.07,INK,10)
	_bake(w,shape,model,"Hull")
	shape = Node3D.new()
	w._box(shape,Vector3(0,0,-.195),Vector3(.45,.084,.395),PETROL)
	for i in 4:
		w._box(shape,Vector3(0,.049,-.08-.07*i),Vector3(.31,.022,.038),INK)
	hatch = _bake(w,shape,model,"EngineHatch")
	hatch.position = Vector3(.24,.645,-.222)
	light = w._cyl(model,Vector3(.135,1.415,.255),.081,.115,"#78ffc9",10)
	light.name = "RunningLight"
	light.material_override = w._mat("#78ffc9",true)
	model.add_child(pivot)
	pivot.name = "Derrick"
	pivot.position = Vector3(-.285,1.26,.08)
	shape = Node3D.new()
	w._box(shape,Vector3(0,-.071,-.06),Vector3(.32,.288,.409),AMBER)
	w._cyl(shape,Vector3.ZERO,.126,.408,INK,10).rotation.z=PI*.5
	for side in [-1,1]:
		w._cyl(shape,Vector3(side*.208,0,0),.067,.037,STRIPE,8).rotation.z=PI*.5
	_bake(w,shape,pivot,"Swivel")
	shape = Node3D.new()
	w._box(shape,Vector3.ZERO,Vector3(.174,.157,1.),GOLD)
	w._box(shape,Vector3(0,.083,0),Vector3(.085,.021,.9),AMBER)
	for z in [.21,.37]:
		w._box(shape,Vector3(0,0,z),Vector3(.187,.17,.073),INK)
	arm = _bake(w,shape,model,"Jib")
	rail = w._box(model,Vector3.ZERO,Vector3(.108,.105,1.),"#93aeb5")
	winch = w._cyl(model,Vector3.ZERO,.133,.237,"#e44c27",10)
	cable = w._cyl(model,Vector3.ZERO,.024,1.,INK,6)
	cable.name = "Cable"
	model.add_child(grab)
	grab.name = "Grab"
	shape = Node3D.new()
	w._cyl(shape,Vector3.UP*.068,.2,.125,INK,12)
	w._cyl(shape,Vector3.UP*.063,.206,.051,GOLD,12)
	w._cyl(shape,Vector3.UP*.166,.126,.094,"#dc4528",10)
	_bake(w,shape,grab,"Magnet")
	for k in 3:
		var load := MeshInstance3D.new()
		load.name = "Cargo%d"%k
		load.mesh = part
		load.scale = Vector3.ONE*.32
		load.position = Vector3((k-1)*.359,.75,-.443)
		model.add_child(load)
		hold.append(load)

func _span(piece: Node3D,start: Vector3,end: Vector3) -> void:
	piece.position = (start+end)*.5
	piece.quaternion = Quaternion(Vector3.BACK,start.direction_to(end))
	piece.scale.z = maxf(.01,start.distance_to(end))

func sync(boat,parts: Array,time: float) -> void:
	_drift(maxf(0.,time))
	var model: Node3D = parts[0]
	var pivot: Node3D = parts[1]
	var grab: Node3D = parts[2]
	var nodes: Array = parts[3]
	var speed := clampf(boat.velocity.length()/5.,0.,1.)
	if time>=0.:
		model.position.y += .041*sin(2.1*time)-.016*boat.cargo
		model.rotation.x = .023*sin(2.38*time)-.075*speed
		model.rotation.z = (.022+.036*speed)*sin(2.6*time+.7)
	else:
		model.rotation.x = 0.
		model.rotation.z = 0.
	hatch.rotation.x = 0. if boat.repaired else 1.32
	light.visible = boat.repaired
	for k in hold.size():
		hold[k].visible = k<boat.cargo
	if boat.target!=lifted:
		if lifted>=0:
			nodes[lifted].transform = rest
		lifted = boat.target
		if lifted>=0:
			rest = nodes[lifted].transform
	# All poses derive from the saved two-second clock. The real source follows
	# the magnet until the simulation swaps it for one matching piece in the hold.
	var contact := STOW
	if lifted>=0:
		var t: float = 1.-boat.remaining*.5
		var point := model.to_local(rest*EYE)
		var offset := Vector2(point.x,point.z)
		if offset.length()<1.25:
			offset = (offset.normalized() if offset.length()>.05 else Vector2.LEFT)*1.25
			point = Vector3(offset.x,point.y,offset.y)
		var hover := Vector3(point.x,1.82,point.z)
		var berth := hold[boat.cargo].position+EYE*.32
		var above := Vector3(berth.x,1.82,berth.z)
		contact = STOW.lerp(hover,smoothstep(0.,.22,t))
		contact = contact.lerp(point,smoothstep(.22,.42,t))
		contact = contact.lerp(hover,smoothstep(.5,.69,t))
		contact = contact.lerp(above,smoothstep(.66,.83,t))
		contact = contact.lerp(berth,smoothstep(.83,.94,t))
		var source: MeshInstance3D = nodes[lifted]
		var grip := smoothstep(.5,.79,t)
		var pose := rest.interpolate_with(model.global_transform*hold[boat.cargo].transform,grip)
		var anchor := (rest*EYE).lerp(model.to_global(contact),smoothstep(.20,.42,t))
		pose.origin = anchor-pose.basis*EYE
		source.global_transform = pose
		var release := smoothstep(.94,1.,t)
		contact = contact.lerp(STOW,release)+Vector3.UP*.67*sin(PI*release)
	grab.position = contact
	var tip := Vector3(contact.x,maxf(1.55,contact.y+.44),contact.z)
	pivot.rotation.y = atan2(tip.x-pivot.position.x,tip.z-pivot.position.z)
	var joint := pivot.position.lerp(tip,.57)
	_span(arm,pivot.position,joint)
	_span(rail,joint,tip)
	winch.position = tip
	winch.rotation = Vector3(0,pivot.rotation.y,PI*.5)
	cable.position = tip.lerp(contact,.5)
	cable.scale.y = tip.y-contact.y
