extends "res://scripts/workshop.gd"

# Two remnants of one marine slipway. The cut-down container is the fixed
# winch bed. Its fairlead, the track and the slot under the shed are collinear.
const BAY := Vector3(-7.3,0,-6.7)
const PAINT := "#c05435"
const TRIM := "#ec8740"
const LINE := "#dbb577"
const OXIDE := "#723c31"
const TILT := .38
const AXIS := -.86
var castings: Array[MeshInstance3D] = []
var loose: MeshInstance3D
var taut: MeshInstance3D
var pennant: MeshInstance3D
var shown := -1

func build(world):
	place(world,Vector2(-15,-4),"NorthSalvage",Vector2(1.38,2.82))
	var offset := BAY-site.position
	w._contact(w.stage,BAY,Vector2(4.65,4.35))
	_windlass()
	_slipway(offset+Vector3(-1.17,0,0))
	var base := frame
	frame = Node3D.new()
	base.add_child(frame)
	frame.position = offset
	_boathouse()
	_bench()
	_davit()
	frame = base
	bake()
	for i in 4:
		castings.append(_casting(i,offset))
	loose = _fall(offset,false)
	taut = _fall(offset,true)
	frame = Node3D.new()
	box(.38,0,0,.77,.45,.065,CREAM)
	box(.15,0,0,.17,.46,.075,TEAL)
	box(.53,0,0,.18,.46,.075,TEAL)
	pennant = bake("Pennant",offset+Vector3(1.03,3.54,-1.12))
	_display(w.collision_yard)

func _windlass():
	# Container corner shoes, channel rails and the original corrugated tail.
	box(-.54,.14,0,.20,.27,2.65,IRON)
	box(.54,.14,-.59,.20,.27,1.48,IRON)
	box(.54,.14,.95,.20,.27,.76,IRON)
	for s in [-1,1]:
		for z in [-1.25,1.25]:
			box(s*.54,.13,z,.30,.34,.31,PAINT)
			box(s*.55,.16,z*1.126,.14,.088,.035,DARK)
	box(0,.54,-1.05,1.29,.94,.68,PAINT)
	for n in 5:
		box((n-2)*.24,.58,-1.4,.067,.75,.054,OXIDE)
	box(0,1.02,-1.05,1.37,.11,.73,IRON)
	drum(0,.87,-.93,.44,.68,TEAL,16).rotation.x=PI*.5
	for i in 4:
		drum(0,.87,-1.24+.135*i,.467,.06,PLATE,16).rotation.x=PI*.5
	# Wound hawser, paired cast cheeks and a spoke wheel locking the drum.
	drum(0,.86,.16,.363,1.44,OAK,16).rotation.x=PI*.5
	for i in 9:
		var turn := hoop(Vector3(0,.86,-.38+i*.132),.395,.125,LINE)
		(turn.mesh as TorusMesh).ring_segments = 5
		turn.rotation.x = PI*.5
	for s in [-1,1]:
		var z: float = .15+s*.68
		drum(0,.86,z,.60,.143,TEAL,16).rotation.x=PI*.5
		drum(0,.86,z+s*.065,.56,.058,IRON,16).rotation.x=PI*.5
		for side in [-1,1]:
			box(side*.29,.54,z+s*.127,.18,1.,.15,TEAL).rotation.z=side*.53
	box(0,.17,1.12,1.27,.25,.29,PLATE)
	drum(0,.86,1.05,.20,.43,DARK).rotation.x=PI*.5
	drum(0,.86,1.25,.148,.14,BRASS,8).rotation.x=PI*.5
	for i in 3:
		box(0,.86,1.23,.96,.092,.064,TRIM).rotation.z=PI*i/3.+.15
	hoop(Vector3(0,.86,1.23),.50,.138,PAINT).rotation.x=PI*.5
	drum(0,.86,1.34,.075,.05,IRON,6).rotation.x=PI*.5
	# A roller either side turns the emerging rope into the recessed tow slot.
	for z in [.17,.59]:
		drum(.62,.31,z,.081,.38,BRASS,8)
		drum(.62,.51,z,.099,.063,IRON,8)
	box(.62,.57,.38,.19,.09,.66,TEAL)
	beam(Vector3(.25,.51,.38),Vector3(.64,.016,.38),.074,LINE)
	for s in [-1,1]:
		for i in 3:
			box(s*.654,.595+i*.106,-1.06,.044,.065,.445,OXIDE)
		drum(s*.56,.319,1.25,.061,.061,ZINC,6)

func _slipway(end: Vector3):
	var start := Vector3(.64,0,.38)
	var span := start.distance_to(end)
	var root := frame
	frame = Node3D.new()
	root.add_child(frame)
	frame.position = start
	frame.rotation.y = -atan2(end.z-start.z,end.x-start.x)
	# Rail head at .0105: below even the contact shadows of the loose parts
	# (.013). The two flanges extend into the bed to meet it on the skew.
	for i in 9:
		var x := span*(i+.54)/9.
		box(x,-.013,0,.20,.032,1.06,OXIDE if i%3==0 else OAK)
		for s in [-1,1]:
			box(x,-.003,s*.36,.25,.017,.24,IRON)
	for s in [-1,1]:
		box(span*.5-.12,0,s*.36,span+.24,.016,.13,PLATE)
		box(span*.5-.12,.008,s*.36,span+.24,.005,.074,"#bdc1af")
	box(span*.5,-.003,0,span,.017,.132,DARK)
	box(span*.5,.0055,0,span,.01,.056,LINE)
	frame = root

# A half-elliptical section forms the curved sheet and its rolled ribs.
func _hood(z: float,depth: float,radius: float,rise: float,tint: String):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var p := Vector3(0,2.05,z)
	var back := Vector3.FORWARD*depth
	var a := p-Vector3.RIGHT*radius
	for i in 12:
		var angle := PI*(i+1)/12.
		var b := p+Vector3(-cos(angle)*radius,sin(angle)*rise,0)
		for point in [p,a,b,p+back,b+back,a+back,a,a+back,b,b,a+back,b+back]:
			st.add_vertex(point)
		a = b
	st.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh = st.commit()
	panel.material_override = w._mat(tint)
	frame.add_child(panel)

func _boathouse():
	box(0,1.,-1.32,3.12,2.13,.22,TEAL)
	box(0,1.06,.06,2.96,2.02,.074,DARK)
	box(0,.21,-.97,3.15,.44,.94,IRON)
	for s in [-1,1]:
		# The west wall stops over a flanged roller instead of burying the rail.
		box(s*1.46,1.35,-.34,.22,1.44,2.10,TEAL)
		box(s*1.47,.36,-.87,.22,.78,1.06,PLATE)
		box(s*1.48,1.,-1.32,.24,2.13,.21,IRON)
		box(s*1.48,1.,1.24,.23,2.12,.25,IRON)
		box(s*1.48,.21,1.24,.26,.48,.31,TRIM)
		box(s*1.48,1.188,1.38,.09,1.42,.056,TEAL)
		for y in [.28,1.99]:
			drum(s*1.48,y,1.43,.059,.054,ZINC,6).rotation.x=PI*.5
		box(s*1.48,2.01,0,.22,.19,2.89,IRON)
		box(s*1.48,1.56,.81,.13,.14,1.24,TRIM).rotation.x=-.76
		for n in 3:
			box(s*(.718-.082*n),2.242+n*.096,.71,.773-.275*n,.058,.068,IRON)
		for i in 4:
			box(s*1.58,1.35,-1.1+i*.485,.063,1.34,.087,"#285b66")
		for z in [-1.03,.82]:
			box(s*1.48,.29,z,.23,.66,.31,IRON)
		for z in [-.30,.64]:
			drum(s*1.5,.35,z,.12,.19,TRIM).rotation.x=PI*.5
		drum(s*1.5,.35,.17,.085,.88,ZINC).rotation.x=PI*.5
	# Portholes face the bluff; the roller shutter is gathered over the bench.
	for i in [-1,0,1]:
		drum(i*.91,1.35,-1.45,.34,.096,CREAM).rotation.x=PI*.5
		drum(i*.91,1.35,-1.51,.255,.058,IRON).rotation.x=PI*.5
		drum(i*.91,1.35,-1.55,.19,.037,"#75aeba").rotation.x=PI*.5
	_hood(.59,2.06,1.64,.77,PAINT)
	for z in [-1.42,-.45,.56]:
		_hood(z+.075,.145,1.68,.82,IRON)
	_hood(.667,.052,1.60,.739,CREAM)
	_hood(.688,.035,1.51,.645,TEAL)
	for n in range(-4,5):
		var a := n*PI/12.
		box(sin(a)*1.64,2.05+.77*cos(a),-.43,.057,.063,2.09,OXIDE)
	box(0,2.05,.59,3.37,.15,.24,IRON)
	drum(0,2.007,.72,.161,2.84,ZINC,16).rotation.z=PI*.5
	for i in 3:
		box(0,1.69+i*.107,.805,2.77,.091,.109,PLATE if i==0 else ZINC)
	box(0,1.615,.81,2.79,.069,.136,TRIM)
	for x in [-1.42,1.42]:
		drum(x,2.007,.72,.192,.15,TRIM).rotation.z=PI*.5
	# Cast brass badge on the housing, not a wayfinding sign.
	drum(0,2.485,.78,.376,.205,BRASS,20).rotation.x=PI*.5
	drum(0,2.485,.893,.312,.046,IRON,20).rotation.x=PI*.5
	hoop(Vector3(0,2.652,.932),.061,.042,CREAM).rotation.x=PI*.5
	box(0,2.444,.933,.065,.35,.042,CREAM)
	box(0,2.537,.933,.26,.051,.041,CREAM)
	for s in [-1,1]:
		box(s*.092,2.323,.933,.233,.061,.044,CREAM).rotation.z=s*.48
		box(s*.184,2.399,.933,.065,.12,.046,CREAM).rotation.z=-s*.12
	# Recessed inspection lamp under the roll.
	box(.42,1.53,.67,1.42,.13,.19,IRON)
	box(.42,1.53,.77,1.23,.073,.043,"#ffe7a7")

func _bench():
	box(0,.26,.99,2.65,.58,.84,TEAL)
	for i in [-1,0,1]:
		box(i*.842,.29,1.413,.787,.29,.035,IRON)
		box(i*.842,.346,1.448,.354,.058,.054,ZINC)
	box(0,.55,.49,2.62,.65,.27,PLATE)
	var root := frame
	frame = Node3D.new()
	root.add_child(frame)
	frame.position = Vector3(0,.70,.99)
	frame.rotation.x = TILT
	box(0,0,0,2.74,.148,.94,PINE)
	for i in 4:
		var x := (i-1.5)*.64
		var sides := 4 if i==2 else 12
		box(x,.103,0,.60,.067,.693,IRON)
		drum(x,.143,0,.27,.024,PLATE,sides)
		drum(x,.152,0,.225,.012,"#0b1720",sides)
		for j in [-1,1]:
			drum(x+j*.222,.144,j*.272,.029,.022,ZINC,6)
	frame = root

func _casting(i: int,offset: Vector3) -> MeshInstance3D:
	frame = Node3D.new()
	if i==2:
		box(0,.045,0,.335,.139,.335,BRASS).rotation.y=PI*.25
		box(0,.121,0,.215,.058,.215,TEAL).rotation.y=PI*.25
		drum(0,.161,0,.071,.053,CREAM,8)
	else:
		drum(0,.051,0,.20,.145,BRASS)
		if i==0:
			for n in 4:
				box(0,.04,0,.47,.12,.065,TRIM).rotation.y=n*PI*.25
		if i==1:
			drum(0,.118,0,.17,.082,PAINT)
		if i==3:
			hoop(Vector3(0,.15,0),.175,.095,CREAM)
		drum(0,.135,0,.105,.112,IRON,8)
	var part := bake("Casting%d" % i,offset+Vector3((i-1.5)*.64,.851,1.046))
	part.rotation.x = TILT
	return part

func _davit():
	# A short roof hoist passes over the arch. Its fall takes in slack when
	# the four actual pieces are found; the hoist cannot operate the crane.
	for z in [-1.1,.51]:
		box(AXIS,2.9,z,.32,.72,.19,IRON)
		box(AXIS,3.18,z,.54,.145,.32,TRIM)
	beam(Vector3(AXIS,3.15,.48),Vector3(AXIS,3.43,1.075),.14,TRIM)
	for side in [-1,1]:
		box(AXIS+side*.196,3.37,.802,.093,.132,.934,IRON).rotation.x=-.24
		drum(AXIS+side*.172,3.405,1.147,.216,.087,BRASS).rotation.z=PI*.5
		drum(AXIS+side*.211,3.405,1.147,.094,.116,IRON,8).rotation.z=PI*.5
		drum(AXIS+side*.256,3.35,-1.1,.29,.08,TEAL).rotation.z=PI*.5
		drum(AXIS+side*.312,3.35,-1.1,.119,.084,BRASS,8).rotation.z=PI*.5
		beam(Vector3(AXIS+side*.21,3.19,.53),Vector3(AXIS+side*.21,2.655,-.024),.073,TEAL)
	drum(AXIS,3.35,-1.10,.215,.48,LINE).rotation.z=PI*.5
	drum(AXIS,3.41,1.15,.167,.34,DARK).rotation.z=PI*.5
	drum(1.03,3.11,-1.12,.041,1.31,IRON,8)
	drum(1.03,3.81,-1.12,.082,.107,BRASS,8)
	drum(1.03,2.77,-1.12,.131,.36,IRON,8)
	drum(1.03,2.947,-1.12,.15,.092,TRIM,8)
	beam(Vector3(1.03,3.667,-1.12),Vector3(1.32,2.525,-.43),.033,CREAM)

func _fall(offset: Vector3,raised: bool) -> MeshInstance3D:
	frame = Node3D.new()
	var a := Vector3(AXIS,3.565,-1.1)
	var links := 1 if raised else 7
	for i in links:
		var t := float(i+1)/links
		var b := Vector3(AXIS,3.56-(0. if raised else .36)*sin(t*PI),-1.1+2.25*t)
		beam(a,b,.055,DARK)
		a = b
	var y := 2.73 if raised else 1.94
	box(AXIS,(3.41+y)*.5,1.317,.059,3.41-y,.059,DARK)
	box(AXIS,y,1.317,.36,.33,.23,BRASS)
	for i in [-1,1]:
		box(AXIS+.083*i,y,1.443,.062,.28,.036,IRON).rotation.z=-.36
	drum(AXIS,y-.225,1.317,.083,.167,IRON,8)
	# Taper the cropped lifting hook to a blunt point.
	var tip := Vector3(AXIS,y-.27,1.317)
	for i in 8:
		var angle := lerpf(2.18,6.51,i/7.)
		var next := Vector3(AXIS+.062+.157*cos(angle),y-.445+.157*sin(angle),1.317)
		var d := tip.direction_to(next)*.016
		beam(tip-d,next+d,.100-.058*pow(i/7.,2),TRIM)
		tip = next
	return bake("Taut" if raised else "Slack",offset)

func _display(yard):
	var mask: int = (yard.salvage & 15) | (16 if yard.crane else 0)
	if shown==mask:
		return
	shown = mask
	for i in 4:
		castings[i].visible = yard.has_cache(i) and not yard.crane
	taut.visible = yard.crew_parts()==4
	loose.visible = not taut.visible
	pennant.visible = yard.crane

func sync(camera: Camera3D,time: float,yard):
	super.sync(camera,time,yard)
	_display(yard)
