extends Node3D
## Physical feedback for Calderas. The existing circuit owns pressure and interlocks.
const S := preload("res://scripts/siding.gd")
const F := preload("res://scripts/siding_fittings.gd")
const HOT := "#ef6652"
const SAFE := "#67e7c2"
const NEEDLE_ANGLES := [1.16,.58,0.,-.78]
var room
var needle:Node3D
var relief:Node3D
var outlet:Node3D
var latch:MeshInstance3D
var pressure_before := -1
var relief_left := 0.
var age := 0.

func build(r, fixed:Node3D):
	room=r
	var center:=Vector3(0,2.38,-1.12)
	F.pipe(r,fixed,Vector3(0,1.35,-1.69),center,.13,F.BRASS)
	var dial:=Node3D.new()
	add_child(dial)
	dial.position=center
	dial.rotation.x=-.53
	F.cyl(r,dial,Vector3.ZERO,.71,.22,F.IRON,32).rotation.x=PI*.5
	F.cyl(r,dial,Vector3(0,0,.13),.65,.085,F.BRASS,32).rotation.x=PI*.5
	F.cyl(r,dial,Vector3(0,0,.18),.58,.075,S.PORCELAIN,32).rotation.x=PI*.5
	# Low ticks are slim, the target brackets an empty centre, and the
	# upper-limit mark has a fork. The target reads without colour.
	for i in NEEDLE_ANGLES.size():
		var tick:=Node3D.new()
		dial.add_child(tick)
		tick.rotation.z=NEEDLE_ANGLES[i]
		var paint:=SAFE if i==2 else (HOT if i==3 else S.STEEL)
		F.box(r,tick,Vector3(0,.48,.23),Vector3(.053,.15,.035),paint)
		if i>=2:
			for side in [-1,1]:
				F.box(r,tick,Vector3(side*.078,.49,.23),Vector3(.038,.11,.041),paint).rotation.z=side*(.35 if i==3 else 0.)
	needle=Node3D.new()
	needle.name="SteamNeedle"
	dial.add_child(needle)
	needle.position.z=.29
	F.box(r,needle,Vector3(0,.19,0),Vector3(.067,.41,.035),F.IRON)
	F.cyl(r,dial,Vector3(0,0,.325),.095,.055,F.BRASS,16).rotation.x=PI*.5

	# Copper input, raised vent and a separate delivery pipe. The controls
	# retain their tested positions along the front of the same machinery.
	F.pipe(r,fixed,Vector3(-2,.64,.26),Vector3(-2,.64,-1.84),.11,S.COPPER)
	F.pipe(r,fixed,Vector3(-2,.64,-1.84),Vector3(-1,.64,-1.84),.11,S.COPPER)
	F.pipe(r,fixed,Vector3(0,.64,.23),Vector3(0,.64,-.64),.12,F.BRASS)
	F.pipe(r,fixed,Vector3(0,.64,-.64),Vector3(0,1.30,-.64),.15,F.IRON)
	F.cyl(r,fixed,Vector3(0,1.34,-.64),.22,.13,HOT)
	F.cyl(r,fixed,Vector3(0,1.42,-.64),.135,.038,F.IRON)
	F.pipe(r,fixed,Vector3(2,.64,.26),Vector3(2,.64,-1.22),.12,F.BRASS)
	F.pipe(r,fixed,Vector3(2,.64,-1.22),Vector3(2.81,.64,-1.22),.12,F.BRASS)
	F.pipe(r,fixed,Vector3(2.81,.64,-1.22),Vector3(2.81,1.15,-1.22),.12,F.BRASS)
	F.cyl(r,fixed,Vector3(2.81,1.17,-1.22),.18,.10,S.ENAMEL)
	latch=F.box(r,self,Vector3(2.,1.24,.63),Vector3(.8,.11,.115),F.IRON)
	var cloud_mesh:=SphereMesh.new()
	cloud_mesh.radius=.14
	cloud_mesh.height=.28
	cloud_mesh.radial_segments=8
	cloud_mesh.rings=3
	relief=_vapor("SteamReliefVapor",Vector3(0,1.47,-.64),cloud_mesh)
	outlet=_vapor("SteamOutputVapor",Vector3(2.81,1.23,-1.22),cloud_mesh)

func control(pivot:Node3D, slot:int):
	var r=room
	match slot:
		0:
			r.w._torus(pivot,Vector3(0,.15,0),.27,.41,S.COPPER)
			for i in 3:
				F.box(r,pivot,Vector3(0,.15,0),Vector3(.65,.09,.075),F.BRASS).rotation.y=i*PI/3.
			F.cyl(r,pivot,Vector3(0,.065,0),.14,.26,F.IRON)
		1:
			F.cyl(r,pivot,Vector3(0,.045,0),.24,.17,F.IRON)
			F.box(r,pivot,Vector3(0,.21,0),Vector3(.13,.41,.14),F.BRASS)
			F.box(r,pivot,Vector3(0,.43,0),Vector3(.57,.16,.29),HOT)
		2:
			F.cyl(r,pivot,Vector3(0,.045,0),.26,.19,S.ENAMEL)
			F.box(r,pivot,Vector3(.13,.18,0),Vector3(.51,.13,.13),F.BRASS)
			F.box(r,pivot,Vector3(.38,.20,0),Vector3(.19,.18,.27),SAFE)

func _vapor(label:String,at:Vector3,shape:SphereMesh) -> Node3D:
	var stream:=Node3D.new()
	stream.name=label
	add_child(stream)
	stream.position=at
	for i in 3:
		var puff:=MeshInstance3D.new()
		puff.mesh=shape
		puff.material_override=room.w._mat(["#ecf8f3","#cfe9e8","#b3dce2"][i],true)
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stream.add_child(puff)
	stream.hide()
	return stream

func reading(pressure:int, opened:bool, reduced:bool, dt:float):
	if pressure_before>pressure and not opened:
		relief_left=.93
	pressure_before=pressure
	needle.rotation.z=NEEDLE_ANGLES[pressure]
	latch.visible=pressure!=2 and not opened
	relief.visible=not opened and relief_left>0.
	outlet.visible=opened
	relief_left=maxf(0.,relief_left-dt)
	age=fposmod(age+dt,1.2)
	for stream in [relief,outlet]:
		if not stream.visible:
			continue
		for i in stream.get_child_count():
			var puff:Node3D=stream.get_child(i)
			var progress:float=.18+i*.28 if reduced else fposmod(age/.6+i/3.,1.)
			puff.position=Vector3(sin(progress*3.2)*.17,progress*.79,progress*.07)
			puff.scale=Vector3.ONE*(.67+progress*.64)
