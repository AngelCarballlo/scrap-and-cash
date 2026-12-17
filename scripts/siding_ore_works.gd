extends RefCounted
## Quarry-mill structure and bounded visual effects. The siding model owns the puzzle.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const Layout := preload("res://scripts/siding_ore_layout.gd")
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

## A cutaway of the exterior mill. Different rooflines, floor finishes and
## power trains describe each bay without adding an instructional overlay.
static func deck(r,n:Node3D) -> void:
	var w=r.w
	_box(w,n,Vector3(0,-.17,.23),Vector3(8.76,.31,8.37),CAST)
	var floor_start:=Layout.FLOOR.position.y
	var floor_end:=Layout.FLOOR.end.y
	var slab_center:float=(floor_start+floor_end)*.5
	for i in 3:
		var x:float=[-2.98,0.,2.98][i]
		var width:float=[2.80,3.12,2.80][i]
		_box(w,n,Vector3(x,.006,slab_center),Vector3(width,.037,floor_end-floor_start),["#526966","#697078","#805f52"][i])
		_box(w,n,Vector3(x,.006,(floor_start-3.95)*.5),Vector3(width,.037,floor_start+3.95),["#404e4c","#4c4b4a","#5b443b"][i])
	for i in Layout.REAR_GUARDS.size():
		_guard(w,r.assembly,Layout.REAR_GUARDS[i],"OreRearGuard%d"%i,.72)
	for i in Layout.FRONT_GUARDS.size():
		_guard(w,r.assembly,Layout.FRONT_GUARDS[i],"OreFrontGuard%d"%i,.53)
	for side in [-1,1]:
		var edge:float=side*4.29
		_box(w,n,Vector3(edge,.25,.35),Vector3(.17,.48,7.99),CAST)
		for z in [-3.23,1.50,3.78]:
			_box(w,n,Vector3(edge,.47,z),Vector3(.27,.93,.25),SLATE)
			_box(w,n,Vector3(edge,.95,z),Vector3(.20,.05,.22),BRASS)
		for i in 6:
			var z:float=.93+i*.55
			_box(w,n,Vector3(side*2.99,.031,z),Vector3(2.74,.013,.028),CAST)
		for x in [.68,1.04]:
			_box(w,n,Vector3(side*x,.034,2.43),Vector3(.055,.014,2.60),CAST)
		for x in [1.50,1.60]:
			_box(w,n,Vector3(side*x,.034,2.10),Vector3(.033,.016,1.30),BRASS)
	for i in 9:
		_box(w,n,Vector3(0,.036,1.36+i*.29),Vector3(1.41,.016,.063),DUST)
	for wall in Layout.DIVIDERS:
		var mid:Vector2=wall.get_center()
		_box(w,n,Vector3(mid.x,.125,mid.y),Vector3(wall.size.x,.24,wall.size.y),CAST)
		_box(w,n,Vector3(mid.x,.78,mid.y),Vector3(.103,.087,wall.size.y),BRASS)
		for end in [wall.position.y+.09,wall.end.y-.09]:
			_box(w,n,Vector3(mid.x,.43,end),Vector3(.13,.74,.15),CAST)
	_drive_house(w,n)
	_hot_bay(w,n)
	_cupola(w,n)
	# Reuse the game's soft contact shader on the fixed slab. These are local,
	# stationary contact patches, not added shadow maps or lights.
	for p in [Vector3(-2.94,.008,-1.56),Vector3(0,.008,-2.14),Vector3(3.12,.008,-1.98)]:
		w._contact(r.assembly,p,Vector2(2.72,3.12)).name="OreContact"

static func _guard(w,assembly:Node3D,foot:Rect2,node_name:String,height:float) -> void:
	var n:=Node3D.new()
	var midpoint:=foot.get_center()
	_box(w,n,Vector3(0,.083,0),Vector3(foot.size.x,.16,foot.size.y),CAST)
	_box(w,n,Vector3(0,height-.03,0),Vector3(foot.size.x,.08,.105),BRASS)
	_box(w,n,Vector3(0,height*.54,0),Vector3(foot.size.x,.051,.056),SLATE)
	var stations:=maxi(2,ceili(foot.size.x/.77)+1)
	for index in stations:
		var x:=lerpf(-foot.size.x*.5+.075,foot.size.x*.5-.075,float(index)/(stations-1))
		_box(w,n,Vector3(x,height*.49,0),Vector3(.10,height,.118),CAST)
		_box(w,n,Vector3(x,.164,0),Vector3(.144,.047,.154),SLATE)
	var bands:=maxi(1,floori(foot.size.x/.35))
	for index in bands:
		var x:float=(index+.5)*foot.size.x/bands-foot.size.x*.5
		_box(w,n,Vector3(x,height-.03,.055),Vector3(.10,.073,.018),CAST).rotation.z=.34
	Art.batch(w,assembly,n,node_name,Vector3(midpoint.x,0.,midpoint.y))

static func _drive_house(w,n:Node3D) -> void:
	_box(w,n,Vector3(-2.96,1.14,-3.69),Vector3(2.73,2.23,.20),"#345a58")
	_box(w,n,Vector3(-2.96,2.43,-3.58),Vector3(2.80,.16,.45),SLATE).rotation.x=.20
	_box(w,n,Vector3(-2.96,2.28,-3.60),Vector3(2.58,.22,.21),CAST)
	for i in 4:
		var x:float=-3.88+i*.61
		_box(w,n,Vector3(x,1.79,-3.54),Vector3(.53,.73,.11),CAST)
		var pane:=_box(w,n,Vector3(x,1.79,-3.47),Vector3(.42,.60,.056),"#a7c7cb")
		pane.material_override=w._mat("#8baeba",true)
		_box(w,n,Vector3(x,1.81,-3.43),Vector3(.44,.042,.044),SLATE)
		_box(w,n,Vector3(x,.41,-3.51),Vector3(.48,.23,.09),CAST)
	for x in [-3.72,-2.24]:
		_box(w,n,Vector3(x,.35,-1.62),Vector3(.36,.67,1.18),SLATE)
		_box(w,n,Vector3(x,.71,-1.62),Vector3(.45,.13,.86),CAST)
	Art._pipe(w,n,Vector3(-3.36,1.33,-1.62),Vector3(-1.23,1.33,-1.62),.101,CAST)
	Art._pipe(w,n,Vector3(-2.82,.55,-1.22),Vector3(-2.82,.33,.32),.072,BRASS)
	_box(w,n,Vector3(-3.65,.30,-.60),Vector3(.73,.59,.56),CAST)
	for i in 4:
		_box(w,n,Vector3(-3.88+i*.15,.62,-.62),Vector3(.067,.041,.53),BRASS)

static func _hot_bay(w,n:Node3D) -> void:
	_box(w,n,Vector3(0,1.45,-3.69),Vector3(3.14,2.86,.24),"#62463e")
	for x in [-1.34,1.34]:
		_box(w,n,Vector3(x,1.53,-3.50),Vector3(.15,3.06,.39),CAST)
		_box(w,n,Vector3(x,.18,-3.40),Vector3(.34,.32,.55),SLATE)
	_box(w,n,Vector3(0,2.91,-3.50),Vector3(2.89,.20,.43),SLATE)
	for i in 8:
		_box(w,n,Vector3(0,.35+i*.253,-3.49),Vector3(2.36,.18,.06),CAST if i%2 else SLATE)
	for x in [-1.13,1.13]:
		Art._beam(w,n,Vector3(x,.37,-3.40),Vector3(x,2.55,-2.91),.104,.13,CAST)
	for i in 5:
		var x:float=.36*(i-2)
		_box(w,n,Vector3(x,2.60,-3.29),Vector3(.23,.14,.12),BRASS)

static func _cupola(w,n:Node3D) -> void:
	_box(w,n,Vector3(2.99,1.03,-3.69),Vector3(2.74,2.03,.22),"#835446")
	for i in 5:
		_box(w,n,Vector3(2.99,.31+i*.36,-3.56),Vector3(2.72,.035,.038),"#bc7859")
	_box(w,n,Vector3(3.06,.20,-1.88),Vector3(1.84,.39,1.64),CAST)
	w._cyl(n,Vector3(3.07,1.10,-1.96),.79,1.42,"#a45239",20)
	w._cyl(n,Vector3(3.07,2.16,-1.96),.58,.76,"#8d4936",16)
	w._cyl(n,Vector3(3.07,2.75,-1.96),.36,.70,CAST,16)
	for y in [.49,1.52,1.86]:
		w._cyl(n,Vector3(3.07,y,-1.96),.83,.12,CAST,20)
	for i in 7:
		var a:float=TAU*float(i)/7.
		var v:=Vector2.from_angle(a)
		Art._beam(w,n,Vector3(3.07+v.x*.81,1.56,-1.96+v.y*.81),Vector3(3.07+v.x*.59,2.53,-1.96+v.y*.59),.075,.09,BRASS)
	_box(w,n,Vector3(3.07,1.02,-1.21),Vector3(.82,.89,.16),CAST)
	_box(w,n,Vector3(3.07,1.02,-1.10),Vector3(.66,.65,.10),"#784334")
	for i in 4:
		var ember:=_box(w,n,Vector3(3.07,.80+i*.128,-1.04),Vector3(.44,.07,.040),RUST)
		ember.material_override=w._mat("#ed925b" if i%2 else "#b45d3f",true)
	Art._pipe(w,n,Vector3(2.55,2.53,-2.54),Vector3(1.24,2.44,-2.54),.174,CAST)
	Art._pipe(w,n,Vector3(1.24,2.44,-2.54),Vector3(1.24,2.28,-3.24),.174,CAST)
	_box(w,n,Vector3(3.67,.43,-.41),Vector3(.47,.52,.52),SLATE)
	for i in 4:
		_box(w,n,Vector3(3.67,.26+i*.10,-.135),Vector3(.33,.041,.041),BRASS)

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
	_gear(w,device,"OreHouseFlywheel",Vector3(-2.96,-.24,.79),.67,16)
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
	var flywheel:=device.get_node("OreHouseFlywheel") as Node3D
	flywheel.rotation.z=fposmod(roll_angle*.48,TAU) if working and not reduced else 0.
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
