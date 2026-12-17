extends RefCounted

const S := preload("res://scripts/siding.gd")
const TIMBER := "#876046"
const DEEP := "#493b32"
const BRINE := "#cbbd9e"
const ICE := "#fff0ce"
const TIN := "#7f8e90"
const IRON := "#35454a"
const PLANKS := ["#9b795a","#876345","#ad8865","#966e50","#a47d59"]
const COUNT := 10

var dust:MultiMeshInstance3D
var phase:=0.

static func _box(r,n:Node3D,p:Vector3,s:Vector3,color:String) -> MeshInstance3D:
	return r.w._box(n,p,s,color)

static func _chips(r,n:Node3D,center:Vector3,size:float,pattern:int) -> void:
	var shape:=PrismMesh.new()
	shape.size=Vector3.ONE
	for j in 7:
		var chip:=MeshInstance3D.new()
		chip.mesh=shape
		chip.material_override=r.w._mat(ICE if (j+pattern)%3==0 else BRINE)
		n.add_child(chip)
		var a:=TAU*j/7.+pattern
		chip.position=center+Vector3(cos(a)*size*.36,.033,sin(a)*size*.33)
		chip.scale=size*Vector3(.34+(j%2)*.12,.15+(j%3)*.10,.28)
		chip.rotation.y=a

static func deck(r,n:Node3D) -> void:
	# A raised boarded work platform, enclosed on three sides but cut away
	# toward the operator; no roof over the sightline to the brake.
	_box(r,n,Vector3(0,-.17,.09),Vector3(6.72,.30,8.35),DEEP)
	for i in 12:
		var x:float=(float(i)-5.5)*.546
		_box(r,n,Vector3(x,.018,.02),Vector3(.53,.049,8.1),PLANKS[i%PLANKS.size()])
		for k in 3:
			var z:float=-3.44+float(k)*2.71+(float(i%3)-1.)*.21
			_box(r,n,Vector3(x,.044,z),Vector3(.49,.012,.026),DEEP)
			if i in [0,1,10,11]:
				_box(r,n,Vector3(x+.18,.05,z+.36),Vector3(.047,.009,.61+float(i%4)*.26),BRINE)
	for k in 17:
		var x:float=(k-8)*.385
		var h:=2.45+float(k%3)*.065
		_box(r,n,Vector3(x,h*.5,-4.04),Vector3(.372,h,.18),PLANKS[k%PLANKS.size()])
		if k%3!=1:
			_box(r,n,Vector3(x+.05,.12,-3.94),Vector3(.33,.21+.06*float(k%4),.072),BRINE)
	_box(r,n,Vector3(0,2.52,-3.97),Vector3(6.72,.20,.27),DEEP)
	_box(r,n,Vector3(0,1.58,-3.91),Vector3(6.61,.12,.19),TIMBER)
	for side in [-1,1]:
		var x:float=side*3.23
		for z in [-3.88,-1.47,1.00]:
			_box(r,n,Vector3(x,1.11 if z<0. else .66,z),Vector3(.245,2.24 if z<0. else 1.34,.27),DEEP)
			_box(r,n,Vector3(x,.14,z),Vector3(.31,.28,.31),BRINE)
		for y in [.27,.58,.89,1.20]:
			_box(r,n,Vector3(x,y,-1.47),Vector3(.15,.26,4.87),PLANKS[(int(y*10)+side+1)%PLANKS.size()])
		_box(r,n,Vector3(x,.05,2.34),Vector3(.14,.11,3.54),DEEP)
	S.Art._beam(r.w,n,Vector3(-3.17,.72,-3.87),Vector3(-1.32,2.48,-3.87),.14,.19,DEEP)
	S.Art._beam(r.w,n,Vector3(3.17,.72,-3.87),Vector3(1.32,2.48,-3.87),.14,.19,DEEP)
	for j in 4:
		_chips(r,n,Vector3(-2.99 if j%2==0 else 3.03,.05,-2.36+float(j)*1.15),.40,j)

static func machinery(r,n:Node3D) -> void:
	# Open salt hopper on a timber trestle, with mineral bunches in the tray.
	var hopper:=MeshInstance3D.new()
	var funnel:=CylinderMesh.new()
	funnel.top_radius=.68
	funnel.bottom_radius=.23
	funnel.height=.68
	funnel.radial_segments=4
	funnel.rings=0
	hopper.mesh=funnel
	hopper.material_override=r.w._mat("#8b826c")
	n.add_child(hopper)
	hopper.position=Vector3(-2.04,1.60,-2.98)
	hopper.rotation.y=PI*.25
	_box(r,n,Vector3(-2.04,1.95,-2.98),Vector3(1.12,.09,1.10),TIN)
	_box(r,n,Vector3(-2.04,2.002,-2.98),Vector3(.91,.033,.89),BRINE)
	_chips(r,n,Vector3(-2.03,2.02,-2.97),.88,2)
	for dx in [-.54,.54]:
		for dz in [-.43,.43]:
			_box(r,n,Vector3(-2.04+dx,.65,-2.98+dz),Vector3(.12,1.31,.13),DEEP)
	S.Art._beam(r.w,n,Vector3(-2.05,1.29,-2.98),Vector3(-1.66,.57,-1.39),.34,.13,TIN)
	_box(r,n,Vector3(-1.69,.13,-1.38),Vector3(1.04,.26,.89),IRON)
	_box(r,n,Vector3(-1.69,.28,-1.38),Vector3(.89,.07,.73),BRINE)
	_chips(r,n,Vector3(-1.66,.33,-1.37),.68,5)
	# Dry stacks and a side bin keep the floor markings and exits untouched.
	var sack_mesh:=SphereMesh.new()
	sack_mesh.radius=.50
	sack_mesh.height=.84
	sack_mesh.radial_segments=9
	sack_mesh.rings=4
	for j in 4:
		var sack:=MeshInstance3D.new()
		sack.mesh=sack_mesh
		sack.material_override=r.w._mat("#d7c3a1" if j%2==0 else "#bc9a71")
		n.add_child(sack)
		sack.position=Vector3(2.66+float(j%2)*.31,.23+float(j/2)*.30,-.91+float(j%2)*.40)
		sack.scale=Vector3(.61,.70,.85)
		sack.rotation.y=.56*float(j)
		_box(r,n,sack.position+Vector3(.03,.24,.14),Vector3(.18,.05,.106),DEEP)
	_box(r,n,Vector3(2.23,.33,-3.29),Vector3(1.23,.65,.81),TIMBER)
	_box(r,n,Vector3(2.23,.67,-3.29),Vector3(1.11,.07,.69),BRINE)
	_chips(r,n,Vector3(2.21,.70,-3.29),1.04,1)

func mount(r) -> void:
	dust=MultiMeshInstance3D.new()
	dust.name="SaltDust"
	var chips:=MultiMesh.new()
	chips.transform_format=MultiMesh.TRANSFORM_3D
	var crystal:=PrismMesh.new()
	crystal.size=Vector3(.08,.07,.065)
	chips.mesh=crystal
	chips.instance_count=COUNT
	dust.multimesh=chips
	dust.material_override=r.w._mat(ICE,true)
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.custom_aabb=AABB(Vector3(-2.20,.27,-2.70),Vector3(1.0,1.12,1.50))
	r.assembly.add_child(dust)
	dust.hide()

func advance(active:bool,reduced:bool,dt:float) -> void:
	dust.visible=active and not reduced
	if not dust.visible:
		return
	phase=fposmod(phase+dt*.82,1.)
	for j in COUNT:
		var p:=fposmod(phase+float(j)/float(COUNT),1.)
		var side:=float(j%4)-1.5
		var pos:=Vector3(-1.83+side*(.04+p*.10),1.24-p*p*.89,-2.37+p*1.09)
		var weight:=.31+sin(p*PI)*.74
		dust.multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.UP,p*4.+j).scaled(Vector3.ONE*weight),pos))
