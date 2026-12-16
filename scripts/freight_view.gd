extends Node3D
## Visual layer only. Freight owns all state, timers, storage and money.
const Freight := preload("res://scripts/freight.gd")
const Road := preload("res://scripts/road.gd")
const Harbor := preload("res://scripts/harbor.gd")
const DARK := "#203540"
const STEEL := "#405968"
const ZINC := "#9fb7b6"
const ORANGE := "#d9793e"
const GOLD := "#f2ae54"
const TEAL := "#367b76"
const MINT := "#8be7c4"
const OFF := "#58636b"
const BLUE := "#6cbfdb"
const MODES := [true,false,false,true] # aerial cable / electric cart
const TONES := ["#e6a14e","#58b8bd","#76a3bb","#cf8657"]

var stations: Array[Node3D] = []
var working: Array[Node3D] = []
var broken: Array[Node3D] = []
var lamps: Array[MeshInstance3D] = []
var curves: Array[Curve3D] = []
var hardware: Array[Array] = []
var shipments: Array[Node3D] = []
var wheel_sets: Array[Array] = []
var sparks: Array[MeshInstance3D] = []
var helper_rotors: Array[Node3D] = []
var builder: Node3D
var arrival: MeshInstance3D
var clock := 0.
var press_at := Vector3.ZERO
var mats := {}
var boxes := {}
var cylinders := {}

func setup(world) -> void:
	press_at = Vector3(world.machine.position.x+1.6,0.,world.machine.position.z+.2)
	for i in Freight.STATIONS.size():
		var p:Vector2 = Freight.STATIONS[i]
		var at := Vector3(p.x,0.,p.y)
		var root := _node(self,at)
		root.name = "Tolva%02d"%(i+1)
		stations.append(root)
		_build_station(root,i,world)
		world._register_meshes("freight_%d"%i,root)
		var route := _route(at,i)
		curves.append(route)
		hardware.append(_install(route,i))
	_build_receiver(world.machine.position)
	builder = _node(self,Vector3.ZERO)
	_box(builder,Vector3(0,.15,0),Vector3(.88,.29,.71),ORANGE)
	_box(builder,Vector3(0,.34,-.16),Vector3(.58,.24,.34),DARK)
	_box(builder,Vector3(0,.37,.025),Vector3(.37,.068,.043),MINT)
	_cyl(builder,Vector3(-.25,.36,.25),.11,.36,ZINC).rotation.z = PI/2.
	_cyl(builder,Vector3(.25,.36,.25),.11,.36,ZINC).rotation.z = PI/2.
	for side in [-.48,.48]:
		_box(builder,Vector3(side*.72,.28,0),Vector3(.34,.10,.095),TEAL)
		var rotor := _node(builder,Vector3(side,.36,0))
		_cyl(rotor,Vector3.ZERO,.073,.10,ZINC)
		_box(rotor,Vector3(0,.06,0),Vector3(.37,.042,.071),DARK)
		_box(rotor,Vector3(0,.06,0),Vector3(.072,.042,.37),GOLD)
		helper_rotors.append(rotor)
	for i in 7:
		var dot := _box(builder,Vector3.ZERO,Vector3(.045,.15,.046),GOLD)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparks.append(dot)
	builder.hide()

# Called by the camera during the construction pan; matches the actual visible rig.
# First seat the hopper, then follow the installation crew to the press.
func _line_progress(progress: float) -> float:
	return smoothstep(.14,.97,progress)

func repair_focus(index:int,progress:float) -> Vector3:
	if index<0 or index>=curves.size():
		return press_at
	return _sample(curves[index],_line_progress(progress))+Vector3.UP*.43

func sync(yard,dt:float) -> void:
	clock += dt
	var freight = yard.freight
	var site:int = freight.building
	var progress := 1.-clampf(float(freight.build_left)/Freight.BUILD_SECONDS,0.,1.)
	var line := _line_progress(progress)
	for i in stations.size():
		var unlocked:bool = int(yard.zone)>i or (i==3 and yard.ridge_open)
		var ready:bool = freight.repaired(i)
		stations[i].visible = unlocked or ready or i==site
		working[i].visible = ready or (i==site and progress>.055)
		var seating := smoothstep(.055,.16,progress) if i==site and not yard.reduced else 1.
		working[i].position.y = (1.-seating)*1.3
		working[i].rotation.z = (1.-seating)*.24
		broken[i].visible = not working[i].visible
		lamps[i].material_override = _mat(MINT if ready else (GOLD if i==site and (yard.reduced or sin(clock*12.)>0.) else OFF))
		var parts: Array = hardware[i]
		for n in parts.size():
			var installed := smoothstep(0.,1.,line*parts.size()-n) if i==site else (1. if ready else 0.)
			parts[n].visible = installed>0.
			if parts[n].visible:
				var lift := 0. if yard.reduced else 1.-installed
				parts[n].position.y = .48*lift if MODES[i] else .07+.32*lift
	builder.visible = site>=0 and site<curves.size()
	if builder.visible:
		_place(builder,curves[site],line)
		builder.position.y += .12+2.25*(1.-smoothstep(.14,.26,progress))
		for rotor in helper_rotors:
			rotor.rotation.y = 0. if yard.reduced else fmod(clock*34.,TAU)
		for i in sparks.size():
			var u := fposmod(clock*2.7+float(i)/sparks.size(),1.)
			var a := i*2.399 + int(clock*2.7)*.91
			sparks[i].position = Vector3(.65*u*cos(a),.32+.54*sin(PI*u),.65*u*sin(a))
			sparks[i].visible = not yard.reduced and u<.88
	var active: Array = freight.jobs
	while shipments.size()<active.size():
		# At most one visual instance per simultaneous lot. Nodes are reused across jobs.
		shipments.append(_node(self,Vector3.ZERO))
		wheel_sets.append([])
		shipments[-1].set_meta("style",-1)
	for i in shipments.size():
		var vehicle := shipments[i]
		vehicle.visible = i<active.size()
		if not vehicle.visible:
			continue
		var job:Dictionary = active[i]
		var from:int = job.station
		if from<0 or from>=curves.size():
			vehicle.hide()
			continue
		var style := 1 if MODES[from] else 0
		if int(vehicle.get_meta("style"))!=style:
			for child in vehicle.get_children():
				child.free()
			wheel_sets[i].clear()
			_build_carrier(vehicle,style==1,wheel_sets[i])
			vehicle.set_meta("style",style)
		var trip := 1.-clampf(float(job.remaining)/Freight.TRAVEL_SECONDS[from],0.,1.)
		_place(vehicle,curves[from],trip)
		for wheel:Node3D in wheel_sets[i]:
			wheel.rotation.x = trip*curves[from].get_baked_length()*3.7
	arrival.material_override = _mat(MINT if freight.active_origin>=0 else (GOLD if not active.is_empty() else OFF))

func _route(src:Vector3,index:int) -> Curve3D:
	var result := Curve3D.new()
	result.up_vector_enabled = false # Only positions are sampled; avoid cooking an unused roll frame.
	result.bake_interval = .36
	if MODES[index]:
		result.add_point(src+Vector3.UP*1.25)
		var mid := (src+press_at)*.5
		var origin := src.lerp(press_at,.15)
		var toward := src.lerp(press_at,.82)
		var height := 4.65 if index==0 else 8.5
		for p in [origin,mid,toward]:
			result.add_point(p+Vector3.UP*height)
		result.add_point(press_at+Vector3.UP*1.25)
	else:
		result.add_point(src+Vector3.UP*.03)
		if index==1:
			for k in range(7,-1,-1):
				_add_road(result,Road.EAST[k])
		else:
			_add_road(result,Road.PIER[3])
			_add_road(result,Road.PIER[2])
			_add_road(result,Road.PIER[1])
			for k in range(11,2,-1):
				_add_road(result,Road.SPINE[k])
		for k in range(2,0,-1):
			_add_road(result,Road.SPINE[k])
		# Enter from the central lane, then approach the open receiver along the apron.
		result.add_point(Vector3(.30,.035,6.38))
		result.add_point(Vector3(-1.72,.035,5.91))
		result.add_point(Vector3(press_at.x,.035,5.91))
		result.add_point(press_at+Vector3.UP*.03)
	return result

func _add_road(curve:Curve3D,p:Vector2) -> void:
	var side := .72
	for i in Road.LINKS.size():
		if Road.LINKS[i].has_point(p):
			side *= .42
			break
	curve.add_point(Vector3(p.x+side,.035,p.y))

func _sample(curve:Curve3D,t:float) -> Vector3:
	return curve.sample_baked(curve.get_baked_length()*clampf(t,0.,1.))

func _place(node:Node3D,curve:Curve3D,t:float) -> void:
	node.position = _sample(curve,t)
	var before := _sample(curve,t-.017)
	var after := _sample(curve,t+.017)
	var d:=after-before
	if d.x*d.x+d.z*d.z>.0001:
		node.rotation.y = atan2(d.x,d.z)

func _install(curve:Curve3D,index:int) -> Array:
	var roots: Array = []
	var length := curve.get_baked_length()
	var steps := ceili(length/(5.5 if MODES[index] else 6.0))
	for i in steps:
		var a := _sample(curve,float(i)/steps)
		var b := _sample(curve,float(i+1)/steps)
		var mid := (a+b)*.5
		var root := _node(self,Vector3.ZERO)
		if MODES[index]:
			var sky := Vector3.UP*1.76
			_beam(root,a+sky,b+sky,.038,.038,DARK)
			if i in [0,steps-1] or (i%2==0 and Road.region(Vector2(a.x,a.z))>=0):
				var top := a+sky
				_box(root,Vector3(a.x,.16,a.z-.58),Vector3(.47,.32,.5),DARK)
				_beam(root,Vector3(a.x,.2,a.z-.58),top-Vector3(0,0,.58),.135,.145,TEAL)
				_box(root,top-Vector3(0,0,.30),Vector3(.23,.18,.81),GOLD)
		else:
			# Cart guide is a painted road cue, not a second road or raised rails.
			var d := Vector2(b.x-a.x,b.z-a.z).normalized()
			root.position = Vector3(mid.x,.07,mid.z)
			root.rotation.y=atan2(d.x,d.y)
			_box(root,Vector3.ZERO,Vector3(.20,.022,.58),GOLD)
			_box(root,Vector3(0,.013,.21),Vector3(.11,.015,.11),ZINC).rotation.y=PI*.25
		root.hide()
		roots.append(root)
	return roots

func _build_station(root:Node3D,index:int,world) -> void:
	var tint:String = TONES[index]
	if index==0:
		# Service pad rides on the consolidated mud; the cross-drain is level
		# with the approach rather than a second raised unloading tile.
		var footing := Node3D.new()
		_box(footing,Vector3(0,.016,-.05),Vector3(2.81,.046,2.36),"#777a6b")
		_box(footing,Vector3(0,.015,1.09),Vector3(2.16,.031,.25),"#303e37")
		for j in 17:
			_box(footing,Vector3((j-8)*.119,.038,1.09),Vector3(.048,.019,.25),"#657168")
		for side in [-1,1]:
			_box(footing,Vector3(side*1.35,.105,-.18),Vector3(.17,.22,1.7),"#536158")
			_box(footing,Vector3(side*1.35,.24,.715),Vector3(.24,.50,.30),"#7e7252")
		preload("res://scripts/workyard_art.gd").batch(world,root,footing,"MudFooting",Vector3.ZERO)
	else:
		_box(root,Vector3(0,.047,0),Vector3(2.85,.115,2.52),"#777f7b")
	for x in [-.96,.96]:
		for z in [-.74,.74]:
			_box(root,Vector3(x,.13,z),Vector3(.40,.20,.43),DARK)
			_box(root,Vector3(x,.79,z),Vector3(.18,1.52,.18),STEEL)
		_beam(root,Vector3(x,.40,-.74),Vector3(x,1.49,.74),.105,.10,ZINC)
	var intact := _node(root,Vector3.ZERO)
	var damaged := _node(root,Vector3.ZERO)
	working.append(intact)
	broken.append(damaged)
	for i in 2:
		var side := [-1.,1.][i] as float
		_box(intact,Vector3(side*.71,1.56,0),Vector3(.12,.95,1.62),TEAL).rotation.z = -side*.46
		_box(intact,Vector3(0,1.56,side*.56),Vector3(1.84,.93,.12),tint).rotation.x = side*.37
		_box(intact,Vector3(side*.93,2.01,0),Vector3(.18,.15,1.60),GOLD)
		_box(intact,Vector3(0,2.01,side*.75),Vector3(1.86,.15,.16),GOLD)
		_box(damaged,Vector3(.68*side,1.16,.33*side),Vector3(.23,1.01,1.24),"#9e5639").rotation = Vector3(side*.28,.14,-side*.87)
	_box(intact,Vector3(0,1.05,0),Vector3(1.05,.26,.81),DARK)
	_box(damaged,Vector3(.25,.27,.54),Vector3(1.65,.18,.65),ORANGE).rotation.y = .32
	_box(root,Vector3(0,.37,.93),Vector3(1.15,.42,.13),DARK)
	for i in range(-2,3):
		_box(root,Vector3(i*.184,.39,1.009),Vector3(.083,.24,.03),GOLD).rotation.z=-.42
	_box(root,Vector3(-.85,.94,1.04),Vector3(.35,.68,.32),STEEL)
	lamps.append(_box(root,Vector3(-.85,1.17,1.23),Vector3(.29,.094,.035),OFF))
	_box(root,Vector3(.0,1.31,1.018),Vector3(.66,.32,.095),DARK)
	var label := Label3D.new()
	label.text="T-%02d"%(index+1)
	label.font_size=24
	label.pixel_size=.007
	label.outline_size=0
	label.modulate=Color(GOLD)
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(label)
	label.position=Vector3(0,1.314,1.072)

func _build_receiver(press:Vector3) -> void:
	var rack := _node(self,press_at+Vector3(-.41,0.,0.))
	var stem := press-rack.position
	# The receiving rollers run directly into the side of the press instead of
	# leaving a container hovering by an unrelated prop.
	_box(rack,Vector3(stem.x*.65,.34,0),Vector3(absf(stem.x)*1.3,.12,.87),TEAL)
	_box(rack,Vector3(0,.12,0),Vector3(1.32,.24,1.26),DARK)
	for x in [-.39,0.,.39]:
		_cyl(rack,Vector3(x,.22,0),.12,1.36,ZINC,9).rotation.x=PI/2.
	_box(rack,Vector3(.65,.39,-.25),Vector3(.18,.80,.20),TEAL)
	arrival = _box(rack,Vector3(.65,.81,-.25),Vector3(.24,.17,.22),OFF)

func _build_carrier(root:Node3D,aerial:bool,wheels:Array) -> void:
	var base := .07 if aerial else .44
	var bin := _node(root,Vector3(0.,base,0.))
	_box(bin,Vector3(0,.10,0),Vector3(.93,.18,1.22),DARK)
	for side in [-1,1]:
		_box(bin,Vector3(side*.45,.32,0),Vector3(.13,.41,1.25),ORANGE)
		_box(bin,Vector3(side*.45,.54,0),Vector3(.15,.10,1.26),GOLD)
		_box(bin,Vector3(0,.32,side*.56),Vector3(.95,.43,.12),ORANGE)
		for k in [-.27,.27]:
			_box(bin,Vector3(side*.526,.34,k),Vector3(.028,.35,.098),ZINC)
	_box(bin,Vector3(0,.48,-.18),Vector3(.62,.31,.48),TEAL).rotation.y=.29
	_cyl(bin,Vector3(.14,.55,.26),.17,.37,ZINC).rotation.z=1.30
	_cyl(bin,Vector3(-.19,.56,.11),.18,.27,DARK,9).rotation.x = 1.24
	if aerial:
		for z in [-.50,.50]:
			_beam(root,Vector3(0,.54,z),Vector3(0,1.61,z*.62),.095,.10,ZINC)
			_cyl(root,Vector3(0,1.67,z*.62),.128,.19,TEAL,10).rotation.z=PI/2.
		_box(root,Vector3(0,1.64,0),Vector3(.25,.15,.87),DARK)
	else:
		_box(root,Vector3(0,.30,.15),Vector3(1.11,.25,1.70),TEAL)
		_box(root,Vector3(0,.52,.78),Vector3(.94,.34,.50),TEAL)
		for x in [-.35,.35]:
			_box(root,Vector3(x,.53,1.04),Vector3(.14,.10,.045),BLUE)
		for x in [-.52,.52]:
			for z in [-.56,.74]:
				var hub := _node(root,Vector3(x,.214,z))
				_cyl(hub,Vector3.ZERO,.21,.18,DARK,12).rotation.z=PI/2.
				_cyl(hub,Vector3(signf(x)*.105,0,0),.112,.045,ZINC,8).rotation.z=PI/2.
				_box(hub,Vector3(signf(x)*.14,0,.075),Vector3(.037,.045,.080),GOLD)
				wheels.append(hub)

func _node(parent:Node3D,at:Vector3) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

func _mat(hex:String) -> StandardMaterial3D:
	if not mats.has(hex):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=.72
		if hex in [MINT,BLUE]:
			m.emission_enabled=true
			m.emission=Color(hex)
			m.emission_energy_multiplier=.45
		mats[hex]=m
	return mats[hex]

func _mesh(parent:Node3D,at:Vector3,mesh:Mesh,hex:String) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=_mat(hex)
	parent.add_child(n)
	n.position=at
	return n

func _box(parent:Node3D,at:Vector3,size:Vector3,hex:String) -> MeshInstance3D:
	if not boxes.has(size):
		boxes[size]=Harbor.casting(size)
	return _mesh(parent,at,boxes[size],hex)

func _cyl(parent:Node3D,at:Vector3,r:float,h:float,hex:String,sides:=12) -> MeshInstance3D:
	var key:=Vector3(r,h,sides)
	if not cylinders.has(key):
		var c:=CylinderMesh.new()
		c.top_radius=r
		c.bottom_radius=r
		c.height=h
		c.radial_segments=sides
		c.rings=0
		cylinders[key]=c
	return _mesh(parent,at,cylinders[key],hex)

func _beam(parent:Node3D,a:Vector3,b:Vector3,width:float,depth:float,hex:String) -> void:
	var d:=b-a
	var n:=_box(parent,(a+b)*.5,Vector3(width,d.length(),depth),hex)
	n.quaternion=Quaternion(Vector3.UP,d.normalized())
