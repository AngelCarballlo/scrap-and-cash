extends RefCounted

# Both boundaries use these same bays. Gate leaves use the same material
# profiles in their own smaller envelope; no gameplay code lives here.
const WIRE := preload("res://assets/parts/wire.gdshader")
const BAY_SPAN := 2.95

static func posts(w,root: Node3D,length: float,divisions: int) -> void:
	for i in divisions+1:
		var x := length*(float(i)/divisions-.5)
		w._cyl(root,Vector3(x,.84,0),.059,1.68,"#354753",8)
		w._cyl(root,Vector3(x,1.68,0),.077,.10,"#d69250",8)

static func wire(w,parent: Node3D,span: float,bottom := .06,rise := 1.42,intact := true) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(span,rise)
	var m := ShaderMaterial.new()
	m.shader = WIRE
	m.set_shader_parameter("span",span)
	var net := MeshInstance3D.new()
	net.mesh = mesh
	net.material_override = m
	net.position.y = bottom+rise*.5
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(net)
	w._box(parent,Vector3(0,bottom+.04,0),Vector3(span,.057,.058),"#54676b")
	# A slim galvanized top stays readable from the overhead night camera.
	# Same top elevation; the rail is narrower than the gate frame.
	if intact:
		w._box(parent,Vector3(0,bottom+rise+.021,0),Vector3(span,.075,.176),"#8c9fa0").material_override = w._mat("#8c9fa0",true)
	else:
		w._box(parent,Vector3(0,bottom+rise+.03,0),Vector3(span,.057,.058),"#54676b")

static func cladding(w,span: float,tier: int,bottom := .04,rise := 1.62,depth := .37) -> Mesh:
	var parts := Node3D.new()
	var steel := tier==1
	var center := bottom+rise*.5
	var count := maxi(1,ceili(span/1.26))
	var pitch := span/count
	# Galvanized closed sheet: smooth top rail, narrow repeated pressed ribs.
	if steel:
		w._box(parts,Vector3(0,center,0),Vector3(span,rise,.095),"#84969a")
		for rail in [.08,.95]:
			w._box(parts,Vector3(0,bottom+rail*rise,0),Vector3(span,.08*rise,minf(.18,depth)),"#bec8bb")
		for j in count:
			var x := (j+.5)*pitch-span*.5
			for i in [-1,0,1]:
				w._box(parts,Vector3(x+i*pitch*.26,center,0),Vector3(.080,rise*.84,minf(.15,depth)),"#a4b2ae")
	else:
		# Armoured bays: chunky individual shoulders and a recessed seam
		# between crests, backed by a continuous double-skin barrier.
		w._box(parts,Vector3(0,bottom+rise*.43,0),Vector3(span,rise*.86,depth*.66),"#354653")
		for j in count:
			var x := (j+.5)*pitch-span*.5
			w._box(parts,Vector3(x,center,0),Vector3(pitch-.075,rise,depth*.78),"#435766")
			w._box(parts,Vector3(x,bottom+rise*.93,0),Vector3(pitch*.79,rise*.14,depth),"#64808c")
			w._box(parts,Vector3(x,bottom+rise*.13,0),Vector3(pitch*.87,rise*.24,depth),"#4d6574")
			for side in [-1,1]:
				for dx in [-1,1]:
					var beam: MeshInstance3D = w._box(parts,Vector3(x+dx*pitch*.15,center,side*depth*.438),Vector3(pitch*.165,rise*.60,depth*.118),"#7691a0")
					beam.rotation.z = dx*.31
					w._box(parts,Vector3(x+dx*pitch*.28,bottom+rise*.82,side*depth*.455),Vector3(.068,.063,depth*.07),"#d0a569")
	var mesh := w.batches.bake(parts) as Mesh
	parts.free()
	return mesh
