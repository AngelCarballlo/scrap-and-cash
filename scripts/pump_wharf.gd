extends RefCounted

# The pump room sits on the existing three-bay footing. Its -Z wall faces
# the sea: the whole row, including its outfall, is rotated at placement.
const ENAMEL := "#327e78"
const PIPE := "#5b867f"
const RUST := "#aa5035"
const VALVE := "#df5333"
const SLUDGE := "#859d40"
const SEGMENTS := 16
const LANDING := Vector3(0,-1.49,1.34) # Sea surface is -.58, not the box centre.
var r

func build(row):
	r = row
	r.world._solid(Vector3(-63,0,4.36),Vector3(1.02,0,3.34))
	_footing()
	_clarifier()
	_pressure_bank()
	_pump()
	_drain()
	_service_hatch()

func _service_hatch() -> void:
	# The hinge and leaf fit on the yellow upright to the east of the main
	# outfall. Keep the existing pressure dial and red drain unobstructed.
	var door := Node3D.new()
	r.world._box(door,Vector3.ZERO,Vector3(.89,1.52,.083),r.DARK)
	r.world._box(door,Vector3(0,0,.063),Vector3(.729,1.39,.054),ENAMEL)
	for i in 5:
		r.world._box(door,Vector3(0,.29+i*.073,.11),Vector3(.54,.048,.056),r.ZINC)
	for y in [-.44,.45]:
		r.world._cyl(door,Vector3(.405,y,.12),.049,.216,RUST,8)
	r.world._box(door,Vector3(-.212,-.027,.147),Vector3(.118,.36,.111),r.trim)
	for i in 3:
		r.world._box(door,Vector3(-.22+.22*i,-.56,.096),Vector3(.108,.20,.02),r.trim).rotation.z=-.49
	var leaf := MeshInstance3D.new()
	leaf.mesh = r.world.batches.bake(door)
	door.free()
	r.world.stage.add_child(leaf)
	leaf.name = "PumpHatch"
	leaf.position = Vector3(-61.95,.832,3.085)
	r.world.register_interaction_mesh("pump_door",leaf)
	r.world._box(leaf,Vector3(0,.82,.08),Vector3(.82,.11,.21),r.DARK)
	r.world.art.light(r.world,leaf,Vector3(0,.796,.165),Vector3(.61,.084,.085),"#ffda78")
	var light := OmniLight3D.new()
	leaf.add_child(light)
	light.position = Vector3(0,.56,.51)
	light.light_color = Color("#ffcf76")
	light.light_energy = .84
	light.omni_range = 1.53

func _span(a: Vector3,b: Vector3,radius: float,tint: String):
	var stem = r.world._cyl(r.row,(a+b)*.5,radius,a.distance_to(b),tint,8)
	stem.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _footing():
	# Flush grating runs along either side of the trunk to the last dry slab.
	# Each side stops short of its own waterline; neither adds a new curb.
	for s in [-1,1]:
		var length := 2.98 if s<0 else 2.63
		var z := -1.42-length*.5
		r.box(s*.66,.005,z,1.32,.064,length,"#696858")
		r.box(s*.96,.043,z,.46,.026,length-.16,r.DARK)
		for n in 10:
			r.box(s*.96,.06,-1.62-n*(length-.4)/9.,.48,.022,.12,"#738078")
		# Salt-streaked return pipes brace both ends of the window band.
		r.drum(s*4.13,.91,-1.26,.092,1.65,PIPE)
		for y in [.31,1.36]:
			r.drum(s*4.13,y,-1.26,.127,.11,RUST)
		r.box(s*2.85,.36,-1.21,2.4,.15,.13,r.STEEL)
		for j in 3:
			var h := .33-.075*j
			r.box(s*(3.74-.135*j),.65-h*.5,-1.19,.10,h,.052,"#53694a")

func _clarifier():
	# Open settling well, bridge and centre rake on the eastern bay.
	const X := -2.91
	r.ladder(X,1.8,1.32)
	for band in [[1.99,1.16,.22,r.STEEL],[2.46,1.09,.86,ENAMEL],
			[2.26,1.115,.11,r.CREAM],[2.86,1.15,.12,r.STEEL],[2.94,1.10,.06,SLUDGE]]:
		r.world._cyl(r.row,Vector3(X,band[0],0),band[1],band[2],band[3],20)
	r.world._torus(r.row,Vector3(X,2.98,0),1.01,1.18,r.ZINC)
	for n in 10:
		var a := TAU*n/10.
		var b := TAU*(n+1)/10.
		var hand := Vector3(X+1.09*cos(a),3.36,1.09*sin(a))
		_span(hand-Vector3.UP*.39,hand,.028,r.STEEL)
		if n!=2: # Open directly above the ladder.
			_span(hand,Vector3(X+1.09*cos(b),3.36,1.09*sin(b)),.039,r.trim)
	r.box(X,3.09,0,2.44,.14,.35,r.STEEL)
	r.drum(X,3.13,0,.24,.31,r.trim)
	r.drum(X,3.32,0,.15,.08,r.DARK)
	r.box(X,3.005,0,1.87,.058,.095,r.CREAM).rotation.y=-.83
	# Waste inlet follows the wall. Two rusty runnels trace the failing rim seal.
	for k in 2:
		var x := X-.48+.12*k
		var stain = r.box(x,2.64+.052*k,-.976-.05*k,.083,.32-.1*k,.04,RUST)
		stain.rotation.y=.46-.12*k

func _pressure_bank():
	# Two filter vessels feed the same header; the sight glasses show different levels.
	const Z := -.44 # Keep the header south of the approach sightline.
	for i in 2:
		var x := 2.26+1.24*i
		var h := 2.26-.59*i
		var top := 1.77+h
		r.drum(x,1.89,Z,.59,.22,r.STEEL)
		r.drum(x,1.77+h*.5,Z,.54,h,PIPE if i else ENAMEL)
		for y in [2.12,top-.24]:
			r.drum(x,y,Z,.57,.12,r.CREAM)
		r.drum(x,top,Z,.56,.13,r.STEEL)
		r.drum(x,top+.11,Z,.43,.12,r.ZINC)
		r.drum(x,top+.21,Z,.23,.1,RUST)
		r.drum(x,(4.56+top)*.5,Z,.12,4.56-top,r.trim)
		r.box(x,1.88+h*.5,Z-.543,.165,h-.64,.07,r.DARK)
		r.box(x,1.61+h*.5,Z-.593,.082,h-1.23,.045,SLUDGE)
		r.drum(x,.54,1.31,.27,.39,r.STEEL).rotation.x=PI/2
		r.drum(x,.54,1.52,.31,.09,r.trim).rotation.x=PI/2
		r.drum(x,.54,1.58,.21,.05,r.DARK).rotation.x=PI/2
	_span(Vector3(.83,4.56,Z),Vector3(3.50,4.56,Z),.12,r.trim)
	for x in [.83,2.26,3.50]:
		r.drum(x,4.56,Z,.16,.28,r.STEEL)
	_span(Vector3(.83,4.56,Z),Vector3(.83,3.16,Z),.12,r.trim)
	r.drum(.83,3.48,Z,.16,.13,r.STEEL)

func _pump():
	# Exposed finned motor, centrifugal casing and suction from the settling well.
	r.box(0,2.63,0,2.34,.26,1.35,r.DARK)
	r.drum(.71,3.16,0,.44,1.04,PIPE).rotation.z=PI/2
	for k in 5:
		r.drum(.5+.13*k,3.16,0,.48,.06,r.STEEL).rotation.z=PI/2
	r.drum(-.12,3.16,0,.66,.72,r.trim).rotation.z=PI/2
	r.drum(-.45,3.16,0,.69,.1,RUST).rotation.z=PI/2
	r.drum(-.55,3.16,0,.48,.15,r.STEEL).rotation.z=PI/2
	_span(Vector3(-.6,3.16,0),Vector3(-1.95,3.16,0),.22,PIPE)
	for x in [-.81,-1.56]:
		r.drum(x,3.16,0,.28,.13,RUST).rotation.z=PI/2
	r.drum(-1.96,3.05,0,.225,.53,PIPE)
	_span(Vector3(-.12,3.16,0),Vector3(-.12,3.16,-.97),.226,PIPE)
	r.drum(-.12,2.95,-.97,.242,.78,PIPE)
	r.drum(-.12,3.31,-.97,.256,.14,r.STEEL)
	r.drum(-.12,2.68,-.97,.275,.14,RUST)
	# Armoured backing plate, meter facing the maintenance side, bolted feet.
	r.box(0,1.32,-1.5,2.65,2.25,.25,r.STEEL)
	for s in [-1,1]:
		r.box(s*1.14,1.29,-1.64,.18,2.21,.12,r.trim)
		for y in [.34,2.22]:
			r.drum(s*1.14,y,-1.72,.067,.06,r.DARK).rotation.x=PI/2
		for k in 3:
			r.box(s*.82,.54+.29*k,-1.65,.32,.11,.08,r.ZINC).rotation.z=s*.48
	r.box(0,2.33,-1.28,.61,.41,.82,r.DARK)
	var dial := Node3D.new()
	r.row.add_child(dial)
	dial.position = Vector3(0,2.37,-1.53)
	dial.rotation.x = -.87
	for rim in [[0.,.61,.3,r.DARK],[.15,.56,.1,r.trim],[.213,.45,.05,r.CREAM]]:
		r.world._cyl(dial,Vector3.UP*rim[0],rim[1],rim[2],rim[3],20)
	for i in 7:
		var a := i*PI/6.
		var notch = r.world._box(dial,Vector3(.36*cos(a),.25,.36*sin(a)),Vector3(.108,.025,.048),VALVE if i<2 else r.DARK)
		notch.rotation.y=-a
	r.world._cyl(dial,Vector3.UP*.30,.074,.07,r.STEEL,8)

func _drain():
	# Two saddles hold the heavy trunk above the mud. The last one is set
	# into the seawall, not suspended over its sloping face.
	for z in [-2.43,-4.41]:
		r.box(0,.01,z,1.,.32,.82,"#777666")
		r.box(0,.33,z,.8,.41,.46,r.STEEL)
		for s in [-1,1]:
			r.box(.38*s,.48,z,.14,.72,.23,r.trim).rotation.z=-s*.18
	r.drum(0,.91,-3.23,.435,3.52,PIPE).rotation.x=PI/2
	for z in [-1.77,-2.43,-3.81,-4.93]:
		r.drum(0,.91,z,.505,.17,RUST).rotation.x=PI/2
		r.drum(0,.91,z+.10,.49,.055,r.STEEL).rotation.x=PI/2
		for j in 8:
			var a := j*PI/4
			r.drum(.455*cos(a),.91+.455*sin(a),z-.1,.042,.08,r.trim).rotation.x=PI/2
	# A corroded shut-off wheel stands proud enough to read from overhead.
	r.drum(0,1.36,-3.13,.23,.29,r.DARK)
	r.drum(0,1.55,-3.13,.14,.28,r.trim)
	r.world._torus(r.row,Vector3(0,1.72,-3.13),.365,.52,VALVE)
	r.drum(0,1.77,-3.13,.117,.13,r.STEEL)
	r.drum(0,1.86,-3.13,.063,.065,r.trim)
	# Chipped paint spreads back from the broken flange, not across the whole pipe.
	for i in 4:
		var a := 1.79+i*.2
		var length: float = [.24,.46,.35,.15][i]
		var patch = r.box(cos(a)*.432,.91+sin(a)*.432,-4.82+length*.5,.108,.028,length,"#915238")
		patch.rotation.z = a-PI/2
	r.drum(0,.91,-5.02,.424,.035,r.DARK).rotation.x=PI/2
	_rupture()

# Each strip joins two closed rings. Reversing the rings exposes the inside.
static func _join(surface: SurfaceTool, start: int):
	for i in SEGMENTS:
		var a := start+i
		var b := start+(i+1)%SEGMENTS
		for index in [a,b,b+SEGMENTS,a,b+SEGMENTS,a+SEGMENTS]:
			surface.add_index(index)

func _rupture():
	# A real open bore, not a row of teeth in front of a flat cap.
	const CUT := [5.51,5.63,5.42,5.32,5.13,5.26,5.18,5.56,5.39,5.65,5.53,5.36,5.63,5.54,5.6,5.41]
	var outside := PackedVector3Array()
	var lining := PackedVector3Array()
	var rim := PackedVector3Array()
	var edge := PackedVector3Array()
	for i in SEGMENTS:
		var a := TAU*i/SEGMENTS
		var radial := Vector3(cos(a),sin(a),0)
		var tear := .08 if i in [1,7,9] else .0
		outside.append(Vector3(0,.91,-4.96)+radial*.441)
		lining.append(Vector3(0,.91,-4.96)+radial*.375)
		rim.append(Vector3(0,.91,-CUT[i])+radial*(.441+tear))
		edge.append(Vector3(0,.91,-CUT[i])+radial*(.375+tear))
	for strip in [[outside,rim,RUST],[rim,edge,"#de9859"],[edge,lining,"#543933"]]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		for p in strip[0]+strip[1]:
			surface.add_vertex(p)
		_join(surface,0)
		surface.generate_normals()
		var shell := MeshInstance3D.new()
		shell.mesh = surface.commit()
		shell.material_override = r.world._mat(strip[2])
		r.row.add_child(shell)

# One continuous swept jet and a lobed crown share a material and draw call.
# UV.x tracks flight time on the jet and radius on the crown; UV.y selects it.
static func _water_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 25
	for ring in RINGS:
		var t := (ring-7)/16.
		var drop := maxf(t,0.)
		var centre := Vector3(0,LANDING.y*drop*drop,LANDING.z*t)
		var up := Vector3(0,LANDING.z,-2.*LANDING.y*drop).normalized()
		for i in SEGMENTS:
			var a := -TAU*i/SEGMENTS
			var radial := Vector3.RIGHT*cos(a)+up*sin(a)
			surface.set_uv(Vector2(t,0))
			surface.set_normal(radial)
			surface.add_vertex(centre+radial*(.335-.125*drop))
		if ring>0:
			_join(surface,(ring-1)*SEGMENTS)
	const RADII := [.05,.27,.39,.56,.88]
	const HEIGHTS := [.01,.19,.1,.049,-.075]
	for ring in RADII.size():
		var radius: float = RADII[ring]
		for i in SEGMENTS:
			var a := -TAU*i/SEGMENTS
			var outward := Vector3(cos(a),0,sin(a))
			var peak := maxf(0.,sin(5.*a+.4))*(.82+.18*cos(a*3.))
			var height: float = HEIGHTS[ring]+(.32*peak if ring==2 else 0.)
			surface.set_uv(Vector2(radius,1))
			surface.set_normal((Vector3.UP+outward*.6).normalized())
			surface.add_vertex(LANDING+outward*radius*(1.+.19*sin(a*5.)+.13*cos(a*3.))+Vector3.UP*height)
		if ring>0:
			_join(surface,(RINGS+ring-1)*SEGMENTS)
	return surface.commit()

static func discharge(fx):
	var flow := MeshInstance3D.new()
	flow.name = "SludgeAndFoam"
	flow.mesh = _water_mesh()
	fx.stream_material.shader = preload("res://assets/parts/effluent.gdshader")
	flow.material_override = fx.stream_material
	fx.outlet.add_child(flow)
	var drops = fx.particles(fx.outlet,Vector3.ZERO,"#bbc956",Vector3(.09,.17,.09),2.85,22)
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	drops.emission_sphere_radius = .24
	drops.direction = Vector3.BACK
	drops.spread = 17
	drops.initial_velocity_min = 2.
	drops.lifetime = .61
	var impact = fx.particles(fx.outlet,LANDING,"#e3ea98",Vector3(.12,.21,.12),4.45,32)
	impact.particle_flag_align_y = true
	impact.direction = Vector3(0,1,.27)
	impact.initial_velocity_min = 3.15
	impact.spread = 47.
	impact.lifetime = .82
	var froth = fx.particles(fx.outlet,LANDING+Vector3.UP*.045,"#c0cb62",Vector3(.19,.12,.19),1.85,20)
	froth.spread = 86
	froth.gravity = Vector3.DOWN*4.
	# Emit around the edge of the impact, not inside the opaque jet.
	for p in [impact,froth]:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_height = .045
		p.emission_ring_inner_radius = .25
		p.emission_ring_radius = .46
	for p in [drops,impact,froth]:
		var bead := SphereMesh.new()
		bead.radius = p.mesh.size.x*.62
		bead.height = p.mesh.size.y
		bead.radial_segments = 5
		bead.rings = 2
		bead.material = p.mesh.material
		p.mesh = bead
		p.local_coords = true
		p.preprocess = p.lifetime
		fx.spray.append(p)
