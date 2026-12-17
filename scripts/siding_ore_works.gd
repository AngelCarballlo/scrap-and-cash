extends RefCounted
## Quarry-mill structure and bounded visual effects. The siding model owns the puzzle.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const CAST := "#363d45"
const SLATE := "#53606a"
const DUST := "#ab967c"
const BRASS := "#be884a"
const RUST := "#935739"
const BURST := 1.36

static func _box(w,n:Node3D,p:Vector3,d:Vector3,c:String) -> MeshInstance3D:
	return w._box(n,p,d,c)

static func _axle(w,n:Node3D,p:Vector3,r:float,h:float,paint:String,segments:int=12) -> MeshInstance3D:
	var mesh:MeshInstance3D=w._cyl(n,p,r,h,paint,segments)
	mesh.rotation.x=PI*.5
	return mesh

static func dress(w,parts:Node3D,device:Node3D) -> void:
	# Two ribbed casting feet cradle the existing rollers. The far brace
	# carries the lamp; no new geometry projects into the walking strip.
	for side in [-1,1]:
		var x:float=side*1.17
		_box(w,parts,Vector3(x,.13,-2.36),Vector3(.80,.25,2.29),CAST)
		_box(w,parts,Vector3(x,.27,-2.36),Vector3(.72,.08,2.31),SLATE)
		var beam_end:=Vector3(x+side*.36,.23,-1.43)
		Art._beam(w,parts,beam_end,Vector3(x+side*.40,1.62,-2.70),.15,.22,SLATE)
		Art._beam(w,parts,Vector3(x+side*.31,.22,-3.15),Vector3(x+side*.40,1.62,-2.70),.12,.18,CAST)
		for z in [-3.37,-1.36]:
			for dx in [-.27,.27]:
				w._cyl(parts,Vector3(x+dx,.336,z),.054,.058,BRASS,8)
		for i in 3:
			var z:float=-2.97+i*.33
			_box(w,parts,Vector3(x+side*.34,.57,z),Vector3(.15,.55,.10),CAST)
			_box(w,parts,Vector3(side*2.9,.60+i*.30,-3.04),Vector3(.57,.043,.035),RUST if i==1 else SLATE).rotation.z=side*.19*i
		# Folded guides funnel the broken ore below the clutch pin.
		var guide:=_box(w,parts,Vector3(side*1.12,.54,-1.19),Vector3(.11,.29,1.29),CAST)
		guide.rotation.z=side*.20
		_box(w,parts,Vector3(side*1.05,.48,-.64),Vector3(.57,.10,.10),SLATE).rotation.y=side*.28
		for i in 3:
			_box(w,parts,Vector3(side*(1.12+i*.135),.285,-.82),Vector3(.07,.04,.26),BRASS).rotation.y=side*.45
	# Narrow folded lip in front of the existing landing tray.
	_box(w,parts,Vector3(0,.438,-.57),Vector3(1.76,.10,.13),CAST)
	_box(w,parts,Vector3(0,.501,-.55),Vector3(1.79,.035,.075),SLATE)
	for x in [-.82,.82]:
		w._cyl(parts,Vector3(x,.526,-.55),.042,.029,BRASS,8)
	_box(w,parts,Vector3(0,1.93,-2.95),Vector3(.84,.24,.31),CAST)
	_box(w,parts,Vector3(0,1.78,-2.84),Vector3(.58,.062,.18),BRASS)
	var lamp:=_box(w,device,Vector3(0,.236,-.60),Vector3(.38,.045,.093),S.PORCELAIN)
	lamp.material_override=w._mat("#efc68b",true)

	# Side motor, output spindle and an exposed, meshed pair of gears.
	_axle(w,parts,Vector3(2.12,.98,-2.00),.34,.82,SLATE,16)
	for i in 4:
		_axle(w,parts,Vector3(2.12,.98,-2.31+i*.155),.365,.044,CAST,16)
	_axle(w,parts,Vector3(2.12,.98,-1.50),.235,.19,BRASS)
	_axle(w,parts,Vector3(1.50,.98,-1.57),.22,.31,CAST)
	Art._pipe(w,parts,Vector3(2.22,1.2,-2.06),Vector3(2.63,1.20,-2.49),.062,RUST)
	_gear(w,device,"OreDriveGear",Vector3(2.12,-.58,.91),.22,10)
	_gear(w,device,"OreIdlerGear",Vector3(1.50,-.58,.92),.315,14)

	var grit:=Node3D.new()
	grit.name="OreDebris"
	device.add_child(grit)
	grit.position=Vector3(0,-.96,1.32)
	var dust_shape:=SphereMesh.new()
	dust_shape.radius=.057
	dust_shape.height=.114
	dust_shape.radial_segments=7
	dust_shape.rings=2
	for i in 7:
		var mote:=MeshInstance3D.new()
		mote.mesh=dust_shape
		mote.material_override=w._mat(DUST if i>2 else BRASS)
		mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grit.add_child(mote)
	grit.hide()

static func _gear(w,device:Node3D,node_name:String,at:Vector3,r:float,teeth:int) -> void:
	var parts:=Node3D.new()
	_axle(w,parts,Vector3.ZERO,r,.098,CAST,18)
	_axle(w,parts,Vector3(0,0,.063),r*.76,.046,BRASS,18)
	_axle(w,parts,Vector3(0,0,.10),r*.25,.11,SLATE)
	for i in teeth:
		var a:float=TAU*float(i)/teeth
		var tip:=Vector2(0.,r).rotated(a)
		_box(w,parts,Vector3(tip.x,tip.y,0),Vector3(.067,.098,.115),CAST).rotation.z=a
	for i in 4:
		var a:float=PI*.5*i+.4
		var cut:=Vector2(0.,r*.55).rotated(a)
		_axle(w,parts,Vector3(cut.x,cut.y,.091),r*.12,.028,CAST,8)
	Art.batch(w,device,parts,node_name,at)

static func sync(device:Node3D,roll_angle:float,working:bool,reduced:bool,dt:float) -> void:
	var drive:=device.get_node("OreDriveGear") as Node3D
	var idler:=device.get_node("OreIdlerGear") as Node3D
	drive.rotation.z=fposmod(roll_angle*1.11,TAU) if working and not reduced else 0.
	idler.rotation.z=-fposmod(roll_angle*.79,TAU) if working and not reduced else 0.
	var old:=int(device.get_meta("crusher_running",-1))
	var left:=float(device.get_meta("crusher_burst",0.))
	if old==0 and working:
		left=BURST
	device.set_meta("crusher_running",int(working))
	device.set_meta("crusher_burst",maxf(0.,left-dt))
	var grit:=device.get_node("OreDebris") as Node3D
	grit.visible=left>0. and working and not reduced
	if not grit.visible:
		return
	var elapsed:=BURST-left
	for i in grit.get_child_count():
		var mote:=grit.get_child(i) as Node3D
		var t:=clampf((elapsed-.039*i)/(.57 if i<3 else 1.05),0.,1.)
		mote.visible=t>0. and t<1.
		var scatter:float=1. if i%2==0 else -1.
		var lift:float=sin(t*PI)*.21 if i<3 else t*.46
		mote.position=Vector3(scatter*(.07+(i+1)*.075*t),lift,t*(.23 if i<3 else .11))
		mote.scale=Vector3.ONE*(.53 if i<3 else (.66+t*.5)*(1.-t*.85))
