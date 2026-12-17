extends Node3D
## Physical feedback for Calderas. The existing circuit owns pressure and interlocks.
const S := preload("res://scripts/siding.gd")
const F := preload("res://scripts/siding_fittings.gd")
const ThermalPlant := F.ThermalPlant
const HOT := "#ef6652"
const SAFE := "#67e7c2"
const NEEDLE_ANGLES := [1.16,.58,0.,-.78]
var room
var needle:Node3D
var relief:Node3D
var outlet:Node3D
var warning_haze:Node3D
var furnace:MeshInstance3D
var condensate:MeshInstance3D
var condensate_fill := 0.
var latch:MeshInstance3D
var pressure_before := -1
var relief_left := 0.
var age := 0.

func build(r, fixed:Node3D):
	room=r
	var center:=Vector3(1.85,1.97,-.66)
	F.pipe(r,fixed,Vector3(1.85,1.54,-1.14),center,.13,F.BRASS)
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

	# Each control is plumbed into the equipment it actually operates.
	var vent_at:=Vector3(.16,1.55,-.84)
	var outlet_at:=Vector3(2.88,.89,-.29)
	F.pipe(r,fixed,Vector3(-2.33,.69,.16),Vector3(-2.33,.69,-.22),.105,S.COPPER)
	F.pipe(r,fixed,Vector3(-2.33,.69,.16),Vector3(-2.04,.69,.16),.105,S.COPPER)
	F.pipe(r,fixed,Vector3(.15,.06,-.84),Vector3(.15,1.55,-.84),.089,F.IRON)
	# Buried relief feed crosses the traversable aisle under a flush grate.
	F.pipe(r,fixed,Vector3(.15,.055,-.84),Vector3(.15,.055,-3.70),.034,F.BRASS)
	F.pipe(r,fixed,Vector3(.15,.055,-3.70),Vector3(.15,2.57,-3.70),.105,F.IRON)
	F.cyl(r,fixed,vent_at,.147,.089,HOT)
	F.cyl(r,fixed,vent_at+Vector3.UP*.049,.084,.025,F.IRON)
	F.pipe(r,fixed,Vector3(2.16,.57,-.30),Vector3(2.16,.57,-.73),.10,F.BRASS)
	F.pipe(r,fixed,Vector3(2.16,.57,-.30),Vector3(2.88,.57,-.30),.10,F.BRASS)
	F.pipe(r,fixed,Vector3(2.88,.57,-.30),outlet_at,.10,F.BRASS)
	F.cyl(r,fixed,outlet_at,.15,.082,S.ENAMEL)
	latch=F.box(r,self,mount_point(2)+Vector3(0.,.29,.23),Vector3(.48,.08,.096),F.IRON)

	var cloud_mesh:=SphereMesh.new()
	cloud_mesh.radius=.14
	cloud_mesh.height=.28
	cloud_mesh.radial_segments=8
	cloud_mesh.rings=3
	relief=_vapor("SteamReliefVapor",vent_at+Vector3.UP*.057,cloud_mesh)
	outlet=_vapor("SteamOutputVapor",outlet_at+Vector3.UP*.043,cloud_mesh)
	warning_haze=_vapor("SteamWarningHaze",ThermalPlant.SAFETY_NOZZLE+Vector3.UP*.11,cloud_mesh)
	furnace=F.box(r,self,ThermalPlant.GLOW_PAN+Vector3(0,0,.067),Vector3(.71,.235,.026),ThermalPlant.CHANNEL)
	furnace.name="SteamFurnaceGlow"
	furnace.material_override=r.w._mat(ThermalPlant.CHANNEL,true).duplicate()
	condensate=F.box(r,self,ThermalPlant.GLASS+Vector3(-.011,0,.055),Vector3(.115,.64,.029),S.ICE)
	condensate.name="SteamCondensateLevel"
	condensate.material_override=r.w._mat("#69bece",true)
	var glass:=F.box(r,self,ThermalPlant.GLASS+Vector3(-.011,0,.073),Vector3(.138,.65,.028),"#95d3d9")
	var clear:=glass.material_override.duplicate() as StandardMaterial3D
	clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color=Color("#9edfdf48")
	glass.material_override=clear

func mount_point(slot:int) -> Vector3:
	return [Vector3(-2.04,.72,.24),Vector3(.14,.86,-.68),Vector3(2.16,.63,-.26)][slot]

func mount(fixed:Node3D,at:Vector3,slot:int):
	var r=room
	var housing:String=[S.COPPER,HOT,S.ENAMEL][slot]
	F.cyl(r,fixed,at+Vector3.DOWN*.144,.315,.26,F.IRON,16)
	F.cyl(r,fixed,at+Vector3.DOWN*.023,.285,.092,housing,16)
	for side in [-1,1]:
		F.cyl(r,fixed,at+Vector3(side*.22,.027,.08),.035,.051,F.BRASS,8)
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
		var mist:=room.w._mat(["#e7eee6","#d1e5de","#bacdd2"][i],true).duplicate() as StandardMaterial3D
		mist.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override=mist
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
	warning_haze.visible=pressure==3 and not opened
	var furnace_mat:=furnace.material_override as StandardMaterial3D
	furnace_mat.albedo_color=Color(["#372c2d","#9b5134","#d67c45","#f2aa6d"][pressure])
	var fill_target:=.82 if opened else .14
	condensate_fill=fill_target if reduced else move_toward(condensate_fill,fill_target,dt*.90)
	condensate.scale.y=condensate_fill
	condensate.position.y=ThermalPlant.GLASS.y-(1.-condensate_fill)*.32
	relief_left=maxf(0.,relief_left-dt)
	age=fposmod(age+dt,1.2)
	for stream:Node3D in [relief,outlet,warning_haze]:
		if not stream.visible:
			continue
		for i in stream.get_child_count():
			var puff:=stream.get_child(i) as MeshInstance3D
			var warning:=stream==warning_haze
			var progress:float=.18+i*.28 if reduced else fposmod(age/(.9 if warning else .65)+i/3.,1.)
			# A soft rise, curl, then fade. Reduced motion keeps all the same
			# pipe and safety cues as static wisps, with no animated opacity.
			puff.position=Vector3(sin(progress*3.9)*.22,progress*(.52 if warning else .87),progress*.10)
			puff.scale=Vector3(1.5,.76,1.)*(.44+progress*.92)
			var mist:=puff.material_override as StandardMaterial3D
			var tone:=mist.albedo_color
			tone.a=(.54 if warning else .84)*sin(PI*progress)
			mist.albedo_color=tone
