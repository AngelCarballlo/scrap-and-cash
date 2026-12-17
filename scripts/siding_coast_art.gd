extends RefCounted

const S := preload("res://scripts/siding.gd")
const Art := S.Art

const INK := "#21313d"
const LIMESTONE := "#c4cec7"
const STONE := "#819b9e"
const BRASS := "#a67a3f"
const COPPER := "#996040"
const FIR := "#7c5035"
const RUST := "#8c4c39"
const TAR := "#30343f"

var beam:MeshInstance3D
var motes:Node3D
var cradle:Node3D
var catch_:Node3D
var dust:Node3D
var dust_remaining := 0.
var previous_pull := -1.
var previous_locked := false
var recoil_remaining := 0.
var time := 0.

func _init(r,n:Node3D,id:int):
	if id==S.LIGHT:
		_faro(r,n)
	elif id==S.LOFT:
		_galpon(r,n)

func _box(r,n:Node3D,p:Vector3,d:Vector3,c:String) -> MeshInstance3D:
	return r.w._box(n,p,d,c)

func _cyl(r,n:Node3D,p:Vector3,radius:float,h:float,c:String,segments:int=16) -> MeshInstance3D:
	return r.w._cyl(n,p,radius,h,c,segments)

func _pipe(r,n:Node3D,a:Vector3,b:Vector3,radius:float,c:String) -> void:
	Art._pipe(r.w,n,a,b,radius,c)

func _beam(r,n:Node3D,a:Vector3,b:Vector3,width:float,depth:float,c:String) -> void:
	Art._beam(r.w,n,a,b,width,depth,c)

func _root(parent:Node3D,tag:String) -> Node3D:
	var piece:=Node3D.new()
	piece.name=tag
	parent.add_child(piece)
	return piece

func _exit(r, surface:String):
	# The stair and its tap target keep the original position and footprint.
	var landing:=Node3D.new()
	_box(r,landing,Vector3.ZERO,Vector3(1.86,.10,.74),INK)
	for i in 6:
		_box(r,landing,Vector3((i-2.5)*.28,.07,0),Vector3(.21,.045,.64),surface)
	for side in [-1,1]:
		_box(r,landing,Vector3(side*.19,.103,0),Vector3(.46,.036,.105),S.PORCELAIN).rotation.y=side*.57
	r.w.register_interaction_mesh("siding_exit",Art.batch(r.w,r.assembly,landing,"Exit",Vector3(0,.04,4.03)))

func _faro(r,n:Node3D):
	# Blue-grey flagstones and a limestone drum with inset sea windows.
	_cyl(r,n,Vector3(0,-.20,-1.03),3.53,.39,INK,24)
	_cyl(r,n,Vector3(0,.008,-1.04),3.46,.032,"#4c676d",24)
	_box(r,n,Vector3(0,-.17,2.38),Vector3(5.95,.32,4.02),INK)
	var stone_tiles:=["#526a70","#5a7375","#617b7d","#587077"]
	for row in 7:
		for col in 8:
			var j:int=posmod(row*7+col*3+row*col,stone_tiles.size())
			_box(r,n,Vector3((col-3.5)*.71,.012,.67+row*.53),Vector3(.706,.039,.522),stone_tiles[j])
	for side in [-1,1]:
		_box(r,n,Vector3(side*2.85,.052,2.33),Vector3(.14,.08,3.54),STONE)
		for j in 7:
			_box(r,n,Vector3(side*2.77,.043,.82+j*.47),Vector3(.045,.037,.24),LIMESTONE)
		# Keeper's folded galley shelves behind the side guide, not in the walk strip.
		var bx:float=side*3.13
		_box(r,n,Vector3(bx,.27,.25),Vector3(.52,.46,.91),STONE)
		_box(r,n,Vector3(bx,.52,.25),Vector3(.58,.095,.99),LIMESTONE)
		_box(r,n,Vector3(bx,.56,.47),Vector3(.32,.08,.23),BRASS)
		for i in 3:
			_cyl(r,n,Vector3(bx+(i-1)*.14,.65,.16),.055,.16,"#7daaa1",10)
	for i in 7:
		var az:float=PI+(i+.5)*PI/7.
		var radial:=Vector3(cos(az),0,sin(az))
		var sill:=Vector3(0,0,-1.03)+radial*3.53
		var frame:=_root(n,"GalleryBay")
		frame.position=sill
		frame.rotation.y=-az-PI*.5
		_box(r,frame,Vector3(0,.64,0),Vector3(1.47,1.30,.26),STONE)
		_box(r,frame,Vector3(0,.82,.16),Vector3(1.45,.077,.10),LIMESTONE)
		_box(r,frame,Vector3(0,2.54,0),Vector3(1.52,.38,.28),LIMESTONE)
		_box(r,frame,Vector3(0,1.66,-.13),Vector3(1.26,1.53,.10),"#396d80")
		_box(r,frame,Vector3(0,1.62,-.06),Vector3(1.23,.105,.05),"#83b1b8")
		_box(r,frame,Vector3(0,1.55,-.025),Vector3(1.20,.025,.02),"#bad8cf")
		for x in [-.66,.66]:
			_box(r,frame,Vector3(x,1.63,.02),Vector3(.18,1.70,.30),LIMESTONE)
		_box(r,frame,Vector3(0,1.79,-.015),Vector3(1.31,.044,.08),INK)
		_box(r,frame,Vector3(0,1.64,.01),Vector3(.069,1.48,.10),INK)
	_exit(r,LIMESTONE)

	var lens:=Node3D.new()
	var center:=Vector3(0,0,-2.20)
	_cyl(r,lens,center+Vector3.UP*.13,1.21,.26,"#425963",18)
	_cyl(r,lens,center+Vector3.UP*.42,.97,.37,INK,18)
	_cyl(r,lens,center+Vector3.UP*.65,.93,.12,COPPER,18)
	_cyl(r,lens,center+Vector3.UP*.81,.82,.23,INK,18)
	_cyl(r,lens,center+Vector3.UP*.97,.78,.10,BRASS,20)
	var prisms:=[.47,.53,.58,.61,.62,.62,.59,.56,.50]
	for i in prisms.size():
		var y:float=1.10+i*.139
		var radius:float=prisms[i]
		var glass:String="#78aaa0" if i%2==0 else "#93cabb"
		_cyl(r,lens,center+Vector3.UP*y,radius,.126,glass,24)
		_cyl(r,lens,center+Vector3.UP*(y+.057),radius+.006,.021,"#bbded0",24)
	_cyl(r,lens,center+Vector3.UP*2.29,.72,.10,BRASS,20)
	_cyl(r,lens,center+Vector3.UP*2.39,.60,.14,COPPER,18)
	_cyl(r,lens,center+Vector3.UP*2.49,.33,.13,INK,14)
	for support in [Vector3(-.84,0,.03),Vector3(.84,0,.03),Vector3(0,0,-.83)]:
		var foot:Vector3=center+support
		_pipe(r,lens,foot+Vector3.UP*.60,foot+Vector3.UP*2.30,.067,BRASS)
		_beam(r,lens,foot+Vector3.UP*2.18,center+Vector3.UP*2.31,.11,.08,BRASS)
		for h in [.66,.97,2.25]:
			_cyl(r,lens,foot+Vector3.UP*h,.10,.079,COPPER,10)
	for j in 8:
		var az:float=j*TAU/8.
		_cyl(r,lens,center+Vector3(cos(az)*1.04,.28,sin(az)*1.04),.065,.044,BRASS,8)
	_pipe(r,lens,Vector3(.95,.43,-2.2),Vector3(2.42,.43,-2.2),.083,COPPER)
	_pipe(r,lens,Vector3(2.42,.43,-2.2),Vector3(2.42,.43,-3.04),.083,COPPER)
	Art.batch(r.w,r.assembly,lens,"FresnelLantern",Vector3.ZERO)

	var from:=Vector3(.46,1.82,-2.30)
	var into:=Vector3(3.15,2.04,-3.66)
	var cone:=CylinderMesh.new()
	cone.bottom_radius=.082
	cone.top_radius=.25
	cone.height=from.distance_to(into)
	cone.radial_segments=12
	cone.cap_bottom=false
	cone.cap_top=false
	beam=MeshInstance3D.new()
	beam.name="FresnelBeam"
	beam.mesh=cone
	beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass_mat:=StandardMaterial3D.new()
	glass_mat.albedo_color=Color(.62,.95,.87,.105)
	glass_mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	glass_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override=glass_mat
	r.assembly.add_child(beam)
	beam.position=(from+into)*.5
	beam.basis=Basis(Quaternion(Vector3.UP,(into-from).normalized()))
	beam.hide()
	motes=_root(r.assembly,"LampMotes")
	for i in 5:
		var fleck:=_cyl(r,motes,from,.014,.025,"#bfebe0",6)
		fleck.material_override=r.w._mat("#bfebe0",true)
	motes.hide()

func _galpon(r,n:Node3D):
	# Iron quay edges, staggered pitch planks, and a distinct raised steel track.
	_box(r,n,Vector3(0,-.20,-.73),Vector3(8.42,.38,6.31),TAR)
	_box(r,n,Vector3(0,-.13,2.33),Vector3(6.10,.26,4.12),TAR)
	var planks:=["#825739","#8b6042","#704e39","#946a4c"]
	for row in 11:
		var z:float=.62+row*.323
		var seam:float=1.04 if row%3==0 else (-.94 if row%3==1 else .27)
		for ends in [Vector2(-2.87,seam-.012),Vector2(seam+.012,2.87)]:
			var x:float=(ends.x+ends.y)*.5
			_box(r,n,Vector3(x,.015,z),Vector3(ends.y-ends.x,.05,.308),planks[posmod(row+int(signf(x)),4)])
	for side in [-1,1]:
		var x:float=side*2.97
		_box(r,n,Vector3(x,.058,2.25),Vector3(.25,.113,3.93),INK)
		for z in [.72,1.31,1.91,2.50,3.10,3.71]:
			_cyl(r,n,Vector3(x,.127,z),.053,.044,BRASS,8)
		for z in [-3.45,-1.57,.28]:
			var post:float=side*3.75
			_box(r,n,Vector3(post,1.44,z),Vector3(.22,2.91,.27),FIR)
			_box(r,n,Vector3(post,.14,z),Vector3(.31,.28,.35),INK)
			_beam(r,n,Vector3(post,2.72,z),Vector3(post-side*.47,3.05,z),.14,.11,RUST)
		for b in 3:
			_box(r,n,Vector3(side*(3.28+b*.22),.27,-.67-b*.35),Vector3(.36,.52,.49),FIR)
			_box(r,n,Vector3(side*(3.28+b*.22),.37,-.40-b*.35),Vector3(.38,.083,.045),INK)
	# Behind the hoist: slatted loading shutters and reinforced truss, not a flat wall.
	for i in 13:
		var x:float=(i-6)*.54
		_box(r,n,Vector3(x,.81,-3.77),Vector3(.516,1.57,.12),planks[i%4])
		_box(r,n,Vector3(x,2.18,-3.77),Vector3(.515,.93,.12),"#345864" if i%2==0 else "#395e65")
		for y in [1.32,2.02]:
			_box(r,n,Vector3(x,y,-3.65),Vector3(.51,.058,.081),INK)
	for side in [-1,1]:
		_beam(r,n,Vector3(side*3.8,2.93,-3.78),Vector3(0,3.74,-3.78),.22,.19,FIR)
	_exit(r,"#85716b")

	var gantry:=Node3D.new()
	for side in [-1,1]:
		var post:float=side*2.81
		_box(r,gantry,Vector3(post,.13,-2.22),Vector3(.62,.26,.66),TAR)
		_box(r,gantry,Vector3(post,1.49,-2.22),Vector3(.32,2.91,.33),INK)
		_box(r,gantry,Vector3(post+.15,1.48,-2.03),Vector3(.065,2.55,.09),RUST)
		_beam(r,gantry,Vector3(post,2.30,-2.21),Vector3(post-side*.70,2.86,-2.21),.13,.14,RUST)
		for i in 3:
			_box(r,gantry,Vector3(post,.29+i*.11,-2.035),Vector3(.29,.042,.022),BRASS).rotation.z=.34*side
	for y in [2.83,3.21]:
		_box(r,gantry,Vector3(0,y,-2.22),Vector3(5.81,.13,.32),INK)
		_box(r,gantry,Vector3(0,y,-2.035),Vector3(5.72,.062,.060),BRASS)
	for i in 12:
		var x:float=(i-6)*.46
		_beam(r,gantry,Vector3(x,2.89,-2.026),Vector3(x+.43,3.18,-2.026),.062,.07,RUST)
	for z in [-2.46,-1.97]:
		_box(r,gantry,Vector3(0,2.79,z),Vector3(5.70,.076,.085),"#a7a5a0")
	_box(r,gantry,Vector3(2.35,2.65,-1.94),Vector3(.58,.30,.34),RUST)
	_box(r,gantry,Vector3(2.35,2.66,-1.756),Vector3(.27,.105,.045),BRASS)
	Art.batch(r.w,r.assembly,gantry,"GantryAndRails",Vector3.ZERO)

	var trolley:=Node3D.new()
	_box(r,trolley,Vector3(0,1.15,0),Vector3(.65,.23,.55),RUST)
	for side in [-1,1]:
		for z in [-.2,.2]:
			var wheel:=_cyl(r,trolley,Vector3(side*.22,1.25,z),.108,.09,INK,12)
			wheel.rotation.x=PI*.5
		for z in [-.38,.38]:
			_pipe(r,trolley,Vector3(side*.15,.98,0),Vector3(side*1.03,-.21,z),.032,S.PORCELAIN)
	Art.batch(r.w,r.device,trolley,"RailTrolley",Vector3.ZERO)
	cradle=_root(r.device,"SuspendedCradle")
	var load:=Node3D.new()
	_box(r,load,Vector3(0,-.55,0),Vector3(2.32,.19,1.07),INK)
	for side in [-1,1]:
		_box(r,load,Vector3(side*.56,-.30,-.07),Vector3(.95,.44,.73),RUST if side<0 else "#6c6053")
		for x in [-.27,.27]:
			_box(r,load,Vector3(side*.56+x,-.23,-.047),Vector3(.079,.48,.80),INK)
		_box(r,load,Vector3(side*1.04,-.41,.0),Vector3(.15,.43,1.09),BRASS)
	for z in [-.49,.49]:
		_box(r,load,Vector3(0,-.43,z),Vector3(2.25,.067,.095),BRASS)
	_cyl(r,load,Vector3(0,-.43,.57),.085,.15,COPPER,10).rotation.x=PI*.5
	Art.batch(r.w,cradle,load,"CratedFreight",Vector3.ZERO)

	catch_=_root(r.assembly,"SpringCatch")
	catch_.position=Vector3(1.89,2.65,-1.92)
	_box(r,catch_,Vector3(.19,0,0),Vector3(.56,.075,.09),"#c1bba8")
	_box(r,catch_,Vector3(-.11,0,0),Vector3(.17,.18,.22),TAR)
	for i in 4:
		_box(r,catch_,Vector3(i*.046,0,0),Vector3(.022,.145,.145),BRASS).rotation.x=.20*i
	dust=_root(r.assembly,"RailDust")
	for i in 4:
		_cyl(r,dust,Vector3.ZERO,.018,.028,"#d1ac77",6)
	dust.hide()

func beacon(open:bool,reduced:bool,dt:float):
	beam.visible=open
	motes.visible=open and not reduced
	if not motes.visible:
		return
	time+=dt
	for i in motes.get_child_count():
		var fraction:=fposmod(time*.23+i*.197,1.)
		var p:=Vector3(.51,1.81,-2.34).lerp(Vector3(3.06,2.01,-3.62),fraction)
		p.y+=sin(time*2.1+i*3.)*.087
		p.z+=cos(time*1.2+i*4.)*.07
		motes.get_child(i).position=p

func haul(pull:float,open:bool,reduced:bool,dt:float):
	if previous_pull>=0. and pull>previous_pull+.00005 and not open and not reduced:
		dust_remaining=.20
	if previous_pull>=0. and open and not previous_locked and not reduced:
		recoil_remaining=.40
	previous_pull=pull
	previous_locked=open
	dust_remaining=0. if reduced or open else maxf(0.,dust_remaining-dt)
	recoil_remaining=0. if reduced else maxf(0.,recoil_remaining-dt)
	var bounce:=sin(recoil_remaining*36.)*recoil_remaining*.15
	catch_.position.x=1.89+smoothstep(.85,1.,pull)*.14+bounce
	cradle.rotation.z=bounce*.27
	dust.visible=dust_remaining>0.
	if not dust.visible:
		return
	time+=dt
	for i in dust.get_child_count():
		var at:=Vector3(lerpf(-1.35,1.35,pull)+.19*i-.32,2.91,-1.96)
		at.y+=.12*fposmod(time*2.1+i*.29,1.)
		at.z+=.13*sin(time*4.+i*2.6)
		dust.get_child(i).position=at
