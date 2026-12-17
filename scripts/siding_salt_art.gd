extends RefCounted

const S := preload("res://scripts/siding.gd")
const Layout := preload("res://scripts/siding_salt_layout.gd")
const TIMBER := "#876046"
const DEEP := "#493b32"
const BRINE := "#cbbd9e"
const ICE := "#fff0ce"
const TIN := "#7f8e90"
const IRON := "#35454a"
const PLANKS := ["#9b795a","#876345","#ad8865","#966e50","#a47d59"]
const COUNT := 10
const CHALK := ["#e6ce9e","#dac298","#eddaae","#d4b68c"]
const SLATE := "#45576f"
const TEAL := "#347279"
const SUN := "#c46042"
const CONTACT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float edge = 1.0 - smoothstep(0.1, 1.0, length(UV * 2.0 - 1.0));
	ALBEDO = vec3(0.13, 0.095, 0.07);
	ALPHA = 0.46 * edge * edge;
}
"""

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

static func deck(r,_n:Node3D) -> void:
	var mill:=Node3D.new()
	var wing:=Node3D.new()
	_mill_body(r,mill)
	_receiving_deck(r,wing)
	S.Art.batch(r.w,r.assembly,mill,"MillCutaway",Vector3.ZERO)
	S.Art.batch(r.w,r.assembly,wing,"ReceivingDeck",Vector3.ZERO)

static func _mill_body(r,n:Node3D) -> void:
	# Round cutaway follows the exterior's plaster taper, blue bands and
	# deep shutters instead of using a second rectangular workshop shell.
	var center:=Vector3(-.57,0,-1.03)
	r.w._cyl(n,center+Vector3.DOWN*.155,3.00,.31,"#ae8b67",28)
	r.w._cyl(n,center+Vector3.UP*.008,2.95,.023,"#b8a98b",28)
	for i in 12:
		var a:=PI+(i+.5)*PI/12.
		var radial:=Vector3(cos(a),0,sin(a))
		var at:=center+radial*2.99
		_box(r,n,at+Vector3.UP*.18,Vector3(.80,.36,.33),"#b38b70").rotation.y=PI*.5-a
		for row in 5:
			if i in [3,8] and row in [2,3]:
				continue
			var h:=.56+row*.43
			var mortar:=h-.218
			var face:=at-radial*(h-.55)*.084
			_box(r,n,face+Vector3.UP*h,Vector3(.80-row*.022,.417,.235),CHALK[(i*3+row)%4]).rotation.y=PI*.5-a
			if row in [0,4]:
				_box(r,n,face-radial*.07+Vector3.UP*mortar,Vector3(.82-row*.02,.057,.27),SLATE if row==4 else "#b78d6b").rotation.y=PI*.5-a
		if i in [3,8]:
			var casing:=Node3D.new()
			n.add_child(casing)
			casing.position=at-radial*.216
			casing.rotation.y=PI*.5-a
			_box(r,casing,Vector3(0,1.66,0),Vector3(.68,.81,.21),SLATE)
			_box(r,casing,Vector3(0,1.67,.113),Vector3(.47,.59,.049),"#b9d1c7")
			for x in [-.27,.27]:
				_box(r,casing,Vector3(x,1.67,.16),Vector3(.102,.67,.085),TEAL)
			_box(r,casing,Vector3(0,1.35,.20),Vector3(.73,.09,.29),CHALK[2])
			_box(r,casing,Vector3(0,1.89,.15),Vector3(.73,.07,.19),TIMBER)
		if i in [1,5,6,10]:
			_box(r,n,at-radial*.16+Vector3.UP*2.69,Vector3(.61,.13,.31),SUN).rotation.y=PI*.5-a
	# Board apron is flush with the plaster chamber and its existing exit.
	_box(r,n,Vector3(-.11,-.14,2.06),Vector3(6.39,.25,4.14),DEEP)
	for i in 12:
		var x:float=-3.03+i*.532
		_box(r,n,Vector3(x,.017,2.06),Vector3(.516,.043,4.12),PLANKS[i%5])
		for z in [1.22+i%3*.27,3.38-i%4*.25]:
			_box(r,n,Vector3(x,.040,z),Vector3(.46,.011,.024),DEEP)
	for edge in [-3.11,2.90]:
		_box(r,n,Vector3(edge,.482,-.19),Vector3(.16,.88,.90),CHALK[1])
		_box(r,n,Vector3(edge,.94,-.19),Vector3(.31,.14,.95),SLATE)
	# Timber king-post bracing over the high, old shaft keeps the front open.
	for side in [-1,1]:
		var a:=Vector3(-.57+side*2.49,.22,-2.36)
		var b:=Vector3(-.57+side*1.98,2.42,-2.46)
		S.Art._beam(r.w,n,a,b,.19,.23,DEEP)
		S.Art._beam(r.w,n,b,Vector3(-.57,3.09,-2.70),.18,.19,TIMBER)
	_box(r,n,Vector3(-.57,2.52,-2.58),Vector3(4.21,.17,.22),DEEP)
	for x in [-2.67,-2.27,1.44]:
		_chips(r,n,Vector3(x,.045,-3.02),.34,int(x*10))
	for strip in 7:
		var x:float=1.36+.19*strip
		_box(r,n,Vector3(x,.05,.80),Vector3(.071,.011,.39),BRINE).rotation.y=-.14

static func _receiving_deck(r,n:Node3D) -> void:
	# Open salt bins are on the same flank as the exterior model. Both
	# rails leave the side throat and walk back to the original hatch clear.
	_box(r,n,Vector3(4.33,-.141,1.97),Vector3(3.21,.28,4.26),DEEP)
	for i in 12:
		var z:float=-.03+i*.365
		_box(r,n,Vector3(4.33,.012,z),Vector3(3.20,.043,.346),PLANKS[(i+2)%5])
		_box(r,n,Vector3(3.23+i%4*.66,.039,z),Vector3(.022,.012,.305),DEEP)
	_box(r,n,Vector3(2.79,.047,2.72),Vector3(.26,.08,2.01),"#b38661")
	for x in [3.04,4.34,5.66]:
		_box(r,n,Vector3(x,.46,3.91),Vector3(.139,.87,.15),DEEP)
		_box(r,n,Vector3(x,.91,3.91),Vector3(.202,.074,.22),TIMBER)
	for z in [.10,1.30,2.62,3.92]:
		_box(r,n,Vector3(5.77,.47,z),Vector3(.149,.89,.151),DEEP)
	for h in [.35,.76]:
		_box(r,n,Vector3(4.38,h,Layout.SOUTH_RAIL),Vector3(2.75,.10,.10),TIMBER)
		_box(r,n,Vector3(5.77,h,1.96),Vector3(.102,.10,4.02),TIMBER)
		# Break the north railing only at the clutch cabinet, which closes its own gap.
		_box(r,n,Vector3(3.24,h,Layout.NORTH_RAIL),Vector3(.84,.10,.11),TIMBER)
		_box(r,n,Vector3(5.46,h,Layout.NORTH_RAIL),Vector3(.62,.10,.11),TIMBER)
	for z in [Layout.NORTH_RAIL,3.86]:
		_box(r,n,Vector3(2.78,1.14,z),Vector3(.26,2.26,.24),DEEP)
		_box(r,n,Vector3(2.78,.16,z),Vector3(.34,.30,.32),CHALK[1])
	_box(r,n,Vector3(2.78,2.27,2.64),Vector3(.29,.18,2.71),TIMBER)
	# Readable timber chutes follow the exposed drive down to the three bays.
	S.Art._beam(r.w,n,Vector3(2.63,.62,-1.99),Vector3(3.16,1.14,.20),.22,.19,IRON)
	S.Art._beam(r.w,n,Vector3(3.16,1.14,.20),Vector3(5.45,.95,.20),.35,.14,TIN)
	for j in 3:
		var z:float=.36+1.18*j
		_box(r,n,Vector3(5.48,.29,z),Vector3(.54,.55,.88),TIMBER)
		_box(r,n,Vector3(5.48,.567,z),Vector3(.43,.025,.78),BRINE)
		for side in [-1,1]:
			_box(r,n,Vector3(5.48+side*.272,.63,z),Vector3(.049,.139,.91),DEEP)
			_box(r,n,Vector3(5.48,.63,z+side*.43),Vector3(.56,.14,.06),DEEP)
		for i in 3:
			_box(r,n,Vector3(5.184,.21+i*.13,z),Vector3(.024,.031,.74),"#a77d5d")
		_chips(r,n,Vector3(5.48,.58,z),.67,j*4)
		_chips(r,n,Vector3(5.46,.63,z+.064),.51,j*4+1)
	# Weighing plate, askew rake, canvas sacks and copper spill-stop, all
	# outside the reachable walk lane. Only the actual clutch is highlighted.
	_box(r,n,Vector3(3.22,.36,.47),Vector3(.74,.67,.54),TIMBER)
	_box(r,n,Vector3(3.22,.715,.47),Vector3(.79,.087,.58),TEAL)
	r.w._cyl(n,Vector3(3.20,.800,.47),.236,.091,IRON,12)
	r.w._cyl(n,Vector3(3.20,.863,.47),.182,.044,TIN,12)
	S.Art._beam(r.w,n,Vector3(3.68,.22,.33),Vector3(4.19,.88,.38),.044,.049,DEEP)
	_box(r,n,Vector3(3.63,.22,.33),Vector3(.07,.063,.34),IRON)
	for i in 4:
		_box(r,n,Vector3(3.58,.22,.21+i*.080),Vector3(.096,.042,.030),TIN)
	for z in [.37,.65]:
		r.w._cyl(n,Vector3(4.60,.31,z),.206,.54,"#b1956b",10)
		r.w._cyl(n,Vector3(4.60,.57,z),.122,.19,"#d7c3a1",10)
		r.w._cyl(n,Vector3(4.60,.606,z),.129,.032,DEEP,10)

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

static func _contact_shade(parent:Node3D) -> void:
	# Baked soft contact silhouettes under the shaft, hopper, cabinet and
	# salt bins. One static batch, with no new lights or shadow maps.
	var positions := [
		Vector4(0.,-2.26,2.73,1.37), Vector4(-2.04,-2.98,1.68,1.46),
		Vector4(2.06,-2.02,1.91,.96), Vector4(4.39,1.58,1.81,1.25),
		Vector4(5.48,.36,.78,1.06), Vector4(5.48,1.54,.78,1.06), Vector4(5.48,2.72,.78,1.06)
	]
	var shade:=MultiMeshInstance3D.new()
	shade.name="SaltContactShade"
	var marks:=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D
	var patch:=PlaneMesh.new()
	patch.size=Vector2.ONE
	marks.mesh=patch
	marks.instance_count=positions.size()
	for i in positions.size():
		var p:Vector4=positions[i]
		marks.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(p.z,1.,p.w)),Vector3(p.x,.056,p.y)))
	var shader:=Shader.new()
	shader.code=CONTACT
	var material:=ShaderMaterial.new()
	material.shader=shader
	shade.material_override=material
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.multimesh=marks
	parent.add_child(shade)

func mount(r) -> void:
	_contact_shade(r.assembly)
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
	dust.custom_aabb=AABB(Vector3(-2.20,.27,-2.70),Vector3(8.06,1.12,5.53))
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
		if j>=6:
			pos=Vector3(5.25+p*.26,1.03-p*p*.41,.22+float((j-6)%3)*1.18+sin(TAU*p)*.09)
		var weight:=.31+sin(p*PI)*.74
		dust.multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.UP,p*4.+j).scaled(Vector3.ONE*weight),pos))
