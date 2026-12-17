extends RefCounted

# Local +Z points towards the central loading shutter in SailLoft.
const FLOOR := Rect2(-4.16,-2.46,8.32,6.46)
const CAMERA_WIDTH := 9.16
const CAMERA_FOCUS := Vector2(0.,-.21)
const BENCH_GUARD_Z := -2.35
const REEL_GUARD_Z := -1.42
# The wing doorways open onto the old haul aisle but not through the rear
# partitions. Use the same rectangles in drag movement and tap routing.
const OBSTACLES := [
	Rect2(-2.87,-2.56,5.74,3.30),
	Rect2(-.87,.76,1.74,.94),
	Rect2(-3.03,-2.56,.40,4.12), Rect2(2.63,-2.56,.40,4.12),
	Rect2(-4.20,BENCH_GUARD_Z-.22,1.60,.39), Rect2(2.59,REEL_GUARD_Z-.23,1.63,.40),
	Rect2(-4.26,-2.04,.61,1.53), # depth of the left bench plus boot clearance
	Rect2(-3.03,3.55,.40,.48), Rect2(2.63,3.55,.40,.48),
	Rect2(-4.18,3.62,1.30,.42), Rect2(2.88,3.62,1.30,.42),
]
const Art := preload("res://scripts/workyard_art.gd")
const INK := "#243340"
const FIR := "#7c5035"
const RUST := "#a0523b"
const ZINC := "#7d9293"
const GOLD := "#d4a65e"
const CANVAS := "#debf8a"
const TAR := "#30343f"

var pennants:Array[MeshInstance3D]=[]
var reel:Node3D
var breeze:=0.

func _box(w,n:Node3D,p:Vector3,d:Vector3,c:String) -> MeshInstance3D:
	return w._box(n,p,d,c)

func _cyl(w,n:Node3D,p:Vector3,r:float,h:float,c:String,segments:int=12) -> MeshInstance3D:
	return w._cyl(n,p,r,h,c,segments)

func build(r,n:Node3D):
	var w=r.w
	for side in [-1,1]:
		var x:float=side*3.59
		var steel:bool=side>0
		var floor_colors:=["#785848","#8f694c","#976f50"] if not steel else ["#5d6e73","#6b7978","#69747b"]
		# The lateral bays are actual walking surfaces across the full width.
		_box(w,n,Vector3(x,-.18,.06),Vector3(1.70,.30,7.23),TAR)
		for j in 17:
			var z:float=-3.48+j*.426
			for i in 2:
				var seam:float=side*(.29 if j%2==0 else .44)
				var edges:Vector2=Vector2(-.83,seam-.008) if i==0 else Vector2(seam+.008,.83)
				_box(w,n,Vector3(x+(edges.x+edges.y)*.5,.008,z),Vector3(edges.y-edges.x,.052,.408),floor_colors[(j*5+i)%3])
		_box(w,n,Vector3(side*3.53,.087,3.66),Vector3(1.49,.136,.17),INK)
		# Upright portals visibly break the near/rear walls where you can walk.
		for z in [1.50,3.74]:
			var p:=Vector3(side*2.83,0.,z)
			_box(w,n,p+Vector3.UP*.13,Vector3(.34,.26,.35),INK)
			_box(w,n,p+Vector3.UP*.84,Vector3(.23,1.51,.22),ZINC if steel else FIR)
			_box(w,n,p+Vector3.UP*1.52,Vector3(.29,.12,.29),GOLD)
		_box(w,n,Vector3(side*2.87,.47,-.43),Vector3(.17,.95,3.93),ZINC if steel else FIR)
		_box(w,n,Vector3(side*2.88,.97,-.43),Vector3(.22,.10,3.93),INK)
		for z in [-2.18,-1.47,-.48,.20,.89]:
			_box(w,n,Vector3(side*2.78,.53,z),Vector3(.054,.76,.072),GOLD if not steel else INK)
		_box(w,n,Vector3(side*2.86,.047,2.59),Vector3(.17,.041,1.65),GOLD)
		for z in [1.90,2.16,2.43,2.70,2.97,3.24]:
			_box(w,n,Vector3(side*2.86,.072,z),Vector3(.10,.024,.075),INK)
		_box(w,n,Vector3(side*4.29,.34,.16),Vector3(.14,.68,6.20),ZINC if steel else FIR)
		_box(w,n,Vector3(side*4.29,.72,.16),Vector3(.19,.084,6.26),INK)
		for z in [-2.64,-1.58,-.50,.62,1.72,2.82]:
			_box(w,n,Vector3(side*4.29,.53,z),Vector3(.23,1.05,.17),ZINC if steel else FIR)
			_box(w,n,Vector3(side*4.29,1.06,z),Vector3(.26,.061,.20),GOLD)
	_loading_bed(r,n)
	_guard(r,"RearSailGuard",-3.566,BENCH_GUARD_Z,FIR)
	_guard(r,"ReelGuard",3.566,REEL_GUARD_Z,ZINC)
	_sails(r)
	_winding(r)

func _guard(r,tag:String,x:float,z:float,paint:String):
	var w=r.w
	var n:=Node3D.new()
	for side in [-1,1]:
		_box(w,n,Vector3(side*.62,.06,0),Vector3(.225,.12,.17),INK)
		_box(w,n,Vector3(side*.62,.34,0),Vector3(.095,.58,.10),paint)
	_box(w,n,Vector3(0,.14,0),Vector3(1.40,.19,.075),INK)
	_box(w,n,Vector3(0,.58,0),Vector3(1.40,.087,.10),GOLD)
	for i in 12:
		var stripe:=_box(w,n,Vector3((i-5.5)*.11,.58,.061),Vector3(.055,.058,.02),INK)
		stripe.rotation.z=.38
	Art.batch(w,r.assembly,n,tag,Vector3(x,0,z))
	w._contact(r.assembly,Vector3(x,.017,z),Vector2(1.5,.28))

func _loading_bed(r,n:Node3D):
	var w=r.w
	# Visible across the central shutter: sunk freight bed and runners
	# directly under the suspended cradle, not an open room behind it.
	_box(w,n,Vector3(0.,-.032,-1.47),Vector3(5.43,.055,4.24),"#303e44")
	for z in [-3.22,-2.62,-2.02,-1.42,-.82,-.22,.38]:
		for side in [-1,1]:
			var x:float=side*1.35
			_box(w,n,Vector3(x,.007,z),Vector3(2.64,.023,.55),"#465358" if z<-.80 else "#4c5859")
		_box(w,n,Vector3(0.,.027,z-.27),Vector3(5.39,.025,.048),INK)
	for rail in [-.87,.87]:
		_box(w,n,Vector3(rail,.031,-1.49),Vector3(.19,.035,3.98),"#3b4548")
		_box(w,n,Vector3(rail,.052,-1.49),Vector3(.041,.032,3.98),"#788784")
		for z in [-3.19,-2.44,-1.70,-.96,-.22,.53]:
			_cyl(w,n,Vector3(rail,.064,z),.054,.027,INK,8)
	_box(w,n,Vector3(0.,.09,.659),Vector3(5.02,.16,.14),INK)
	_box(w,n,Vector3(0.,.174,.659),Vector3(5.02,.024,.10),"#897960")
	for x in [-2.42,-2.18,-1.94,1.94,2.18,2.42]:
		_box(w,n,Vector3(x,.167,.736),Vector3(.07,.015,.063),ZINC).rotation.y=.38

func _sails(r):
	var w=r.w
	var n:=Node3D.new()
	# Tall rust gable and leather/webbing racks echo the exterior's three rope drums.
	for i in 7:
		var x:float=-3.48+(i-3)*.233
		var height:float=3.24-.24*absf(i-3)
		_box(w,n,Vector3(x,height*.5,-3.63),Vector3(.22,height,.14),RUST if i%2==0 else FIR)
	for side in [-1,1]:
		Art._beam(w,n,Vector3(-3.48+side*.86,2.43,-3.72),Vector3(-3.48,3.44,-3.72),.16,.14,INK)
	# The narrow bench now runs along the wall. The player can walk the
	# full length of the worktop before the rope-store guard.
	_box(w,n,Vector3(-4.00,.73,-1.29),Vector3(.45,.145,1.33),FIR)
	for z in [-1.77,-.80]:
		_box(w,n,Vector3(-4.00,.36,z),Vector3(.34,.68,.11),INK)
		_box(w,n,Vector3(-4.00,.14,z),Vector3(.39,.085,.16),GOLD)
	_box(w,n,Vector3(-4.00,.817,-1.41),Vector3(.35,.048,.77),CANVAS).rotation.y=-.12
	_box(w,n,Vector3(-3.99,.849,-1.42),Vector3(.027,.022,.38),RUST).rotation.y=-.24
	_cyl(w,n,Vector3(-4.00,.92,-.81),.076,.22,GOLD,10)
	w._contact(r.assembly,Vector3(-4.0,.017,-1.29),Vector2(.58,1.45))
	for i in 3:
		var x:float=-3.94+i*.42
		_cyl(w,n,Vector3(x,.81,-2.73),.16,.83,CANVAS if i%2==0 else "#68837c",12).rotation.x=.20*(i-1)
		for h in [.60,1.02]:
			_cyl(w,n,Vector3(x,h,-2.73),.173,.048,GOLD,12)
		w._torus(n,Vector3(x,1.68,-3.46),.09,.159,CANVAS)
		n.get_child(-1).rotation.x=PI*.5
		Art._pipe(w,n,Vector3(x,1.57,-3.46),Vector3(x,.97,-3.38),.025,CANVAS)
	Art._pipe(w,n,Vector3(-4.10,1.65,-2.22),Vector3(-2.97,1.55,-2.22),.021,CANVAS)
	for i in 3:
		var p:=Vector3(-3.95+i*.40,1.43,-2.22)
		var flag:=_box(w,r.assembly,p,Vector3(.27,.34,.035),[RUST,CANVAS,"#466c75"][i])
		flag.rotation.z=(i-1)*.11
		pennants.append(flag)
	Art.batch(w,r.assembly,n,"SailmakingBay",Vector3.ZERO)

func _winding(r):
	var w=r.w
	var n:=Node3D.new()
	# Shallow sheet-metal shed: low horizontal windows, a shaft on two cheek
	# bearings and a segmented feed line that disappears into the crane bay.
	for i in 8:
		var x:float=2.64+i*.226
		_box(w,n,Vector3(x,.54,-3.62),Vector3(.213,1.01,.14),ZINC)
		_box(w,n,Vector3(x,1.18,-3.63),Vector3(.199,.27,.11),"#47747b" if i%3==0 else "#648b92")
		_box(w,n,Vector3(x,1.47,-3.62),Vector3(.218,.23,.15),INK)
	for h in [1.02,1.35,1.58]:
		_box(w,n,Vector3(3.43,h,-3.54),Vector3(1.88,.061,.10),ZINC)
	for x in [2.91,4.04]:
		_box(w,n,Vector3(x,.34,-1.85),Vector3(.16,.62,.56),ZINC)
		_box(w,n,Vector3(x,.17,-1.85),Vector3(.28,.11,.73),INK)
		_cyl(w,n,Vector3(x,.65,-1.85),.21,.16,INK).rotation.z=PI*.5
		_cyl(w,n,Vector3(x,.65,-1.85),.126,.20,GOLD).rotation.z=PI*.5
	_box(w,n,Vector3(3.48,.095,-1.85),Vector3(1.51,.19,.81),INK)
	w._contact(r.assembly,Vector3(3.48,.017,-1.91),Vector2(1.68,.92))
	var lamp:=_box(w,n,Vector3(4.10,1.98,-1.61),Vector3(.19,.084,.44),"#ffe2a3")
	lamp.material_override=w._mat("#ffe2a3",true)
	_box(w,n,Vector3(4.18,2.09,-1.61),Vector3(.24,.10,.53),INK)
	var core:=Node3D.new()
	_cyl(w,core,Vector3.ZERO,.283,.86,FIR,16).rotation.z=PI*.5
	for x in [-.46,.46]:
		_cyl(w,core,Vector3(x,0,0),.391,.12,INK,16).rotation.z=PI*.5
		_cyl(w,core,Vector3(x*1.06,0,0),.31,.10,GOLD,16).rotation.z=PI*.5
	for j in 11:
		_cyl(w,core,Vector3((j-5)*.064,0,0),.289+(j%3)*.01,.043,CANVAS,16).rotation.z=PI*.5
	for j in 6:
		var a:float=j*TAU/6.
		_box(w,core,Vector3(.55,cos(a)*.23,sin(a)*.23),Vector3(.055,.058,.06),ZINC)
	_box(w,core,Vector3(.546,0,0),Vector3(.06,.069,.55),RUST).rotation.x=.38
	reel=Art.batch(w,r.assembly,core,"DriveReel",Vector3(3.49,.65,-1.85))
	var anchors := [Vector3(3.49,.96,-1.84),Vector3(3.27,1.32,-2.38),Vector3(2.65,1.54,-2.62),Vector3(2.17,1.65,-2.55)]
	for i in anchors.size()-1:
		Art._pipe(w,n,anchors[i],anchors[i+1],.028,CANVAS)
		_cyl(w,n,anchors[i+1],.075,.075,GOLD,10)
	_box(w,n,Vector3(3.41,.48,-2.86),Vector3(1.31,.78,.47),INK)
	_box(w,n,Vector3(3.41,.88,-2.86),Vector3(1.34,.08,.51),ZINC)
	for x in [3.05,3.42,3.79]:
		_box(w,n,Vector3(x,.57,-2.61),Vector3(.24,.054,.044),GOLD)
	Art.batch(w,r.assembly,n,"WindingBay",Vector3.ZERO)

func animate(pull:float,reduced:bool,dt:float):
	if not reduced:
		breeze+=dt
	for i in pennants.size():
		pennants[i].rotation.x=0. if reduced else .18*sin(breeze*1.9+i*.73)
	reel.rotation.x=0. if reduced else -pull*TAU*1.6
