extends RefCounted

# Dressing for the maintenance shortcuts. Gameplay still owns every footprint.
const OILED := "#263835"
const IRON := "#394951"
const ZINC := "#798c86"
const OCHRE := "#a99b6d"
const SAGE := "#536d62"
const OLD_RED := "#92482f"
const COPPER := "#a4764c"
const MUDSTONE := "#656c59"

const SILT_BANK := Vector2(-35.6,-8.)
const BANK_SIZE := Vector2(1.95,6.1)

static func bank_floor(at: Vector2) -> bool:
	var offset := (at-SILT_BANK).abs()
	return offset.x<1.24 and offset.y<3.31

static func batch(w,world_parent: Node3D,parts: Node3D,label: String,at: Vector3) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = w.batches.bake(parts)
	parts.free()
	world_parent.add_child(mesh)
	mesh.position = at
	return mesh

static func _beam(w,parent: Node3D,a: Vector3,b: Vector3,breadth: float,depth: float,paint: String) -> void:
	var direction := b-a
	var beam: MeshInstance3D = w._box(parent,(a+b)*.5,Vector3(breadth,depth,direction.length()),paint)
	beam.basis = Basis.looking_at(direction,Vector3.UP if absf(direction.normalized().y)<.98 else Vector3.RIGHT)

static func _pipe(w,parent: Node3D,a: Vector3,b: Vector3,radius: float,paint: String) -> void:
	var axis := b-a
	var pipe: MeshInstance3D = w._cyl(parent,(a+b)*.5,radius,axis.length(),paint,11)
	pipe.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))

static func charging_bay(w,p: Vector2,cell: Vector2,edges: Array) -> void:
	var n := Node3D.new()
	var at := Vector3(p.x,0,p.y)
	var west: Rect2 = edges[0]
	var rear: Rect2 = edges[1]
	var x := west.get_center().x-p.x
	var z := west.get_center().y-p.y
	var back := rear.get_center().y-p.y
	# The flank is the insulated power feed on heavy cast cradles. Its
	# raised socket folds the run into the existing basin-side transformer.
	var front := west.end.y-p.y-.19
	var pipe_back := back+.59
	var pipe_front := front-.36
	w._box(n,Vector3(x,.091,z),Vector3(west.size.x,.20,west.size.y),OILED)
	for point in [pipe_front,pipe_front-1.11,pipe_front-2.27,pipe_back]:
		var cast := .21 if point>pipe_back+.25 else .27
		w._box(n,Vector3(x,.22,point),Vector3(.58,.46,.38),MUDSTONE)
		w._box(n,Vector3(x,.384,point),Vector3(.54,.18,.33),IRON)
		_pipe(w,n,Vector3(x,.52,point-.10),Vector3(x,.52,point+.09),cast+.054,"#746e59")
		for side in [-1,1]:
			w._cyl(n,Vector3(x+side*.21,.466,point),.036,.068,ZINC,8)
	_pipe(w,n,Vector3(x,.52,pipe_back-.16),Vector3(x,.52,pipe_front+.09),.206,"#586756")
	_pipe(w,n,Vector3(x,.49,pipe_front+.07),Vector3(x,.21,front),.21,IRON)
	w._box(n,Vector3(x,.355,front),Vector3(.67,.72,.44),IRON)
	w._cyl(n,Vector3(x,.72,front),.165,.081,"#918066",10)
	w._box(n,Vector3(x+.348,.47,front),Vector3(.037,.129,.19),COPPER)
	# A short fuse box, where the heavy pipe breaks out into the cabinet.
	w._box(n,Vector3(x,.49,pipe_back-.035),Vector3(.59,1.04,.71),IRON)
	w._box(n,Vector3(x,.987,pipe_back-.035),Vector3(.63,.12,.76),ZINC)
	for j in 3:
		w._box(n,Vector3(x+.304,.634+j*.078,pipe_back-.085),Vector3(.042,.041,.37),SAGE)
	w._cyl(n,Vector3(x-.02,1.08,pipe_back+.22),.106,.215,COPPER,10)
	# Behind it, the low dry transformer is the terminus, not another way in.
	var center := rear.get_center().x-p.x
	w._box(n,Vector3(center,.27,back),Vector3(rear.size.x,.59,.72),OILED)
	w._box(n,Vector3(center+.04,.81,back-.08),Vector3(2.48,1.03,.54),IRON)
	w._box(n,Vector3(center+.04,1.36,back-.08),Vector3(2.57,.14,.62),"#65766b")
	w._box(n,Vector3(center+.46,1.46,back-.08),Vector3(1.07,.15,.55),ZINC)
	for xpin in [center-.89,center+.94]:
		w._cyl(n,Vector3(xpin,1.50,back-.06),.124,.35,IRON,10)
		w._cyl(n,Vector3(xpin,1.665,back-.06),.137,.085,COPPER,12)
	for j in 5:
		var fin := center+(j-2)*.40
		w._box(n,Vector3(fin,.83,back+.261),Vector3(.12,.79,.17),ZINC if j%2==0 else SAGE)
	for side in [-1,1]:
		var shoulder: float = center+side*1.73
		w._box(n,Vector3(shoulder,.67,back),Vector3(.33,1.27,.69),MUDSTONE)
		w._cyl(n,Vector3(shoulder,1.29,back),.127,.24,COPPER,10)
	# The heavy folded cable terminates at the charging shoe. Short
	# grounded rollers support the genuine consumable as it sits on the pad.
	var lip := cell.y-p.y
	var bend := Vector3(x+.32,.42,back+.39)
	var track := Vector3(-.77,.31,back+.39)
	var socket := Vector3(-.77,.178,lip-.05)
	_pipe(w,n,Vector3(x,.64,pipe_back-.16),bend,.115,COPPER)
	_pipe(w,n,bend,track,.113,"#736147")
	_pipe(w,n,track,socket,.108,"#626254")
	w._cyl(n,Vector3(-.76,.203,lip+.022),.137,.11,COPPER,12).rotate_object_local(Vector3.RIGHT,PI*.5)
	w._box(n,Vector3(0,.033,lip),Vector3(1.70,.067,.89),"#556259")
	for j in 3:
		var roll := lip+.15*(j-1)
		w._box(n,Vector3(0,.061,roll),Vector3(1.39,.053,.08),IRON)
	for side in [-1,1]:
		var shoe := Vector3(side*.71,.132,lip-.05)
		w._box(n,shoe,Vector3(.22,.269,.84),SAGE)
		w._box(n,shoe+Vector3(0,.149,0),Vector3(.24,.065,.75),ZINC)
		for zbolt in [-.29,.29]:
			w._cyl(n,shoe+Vector3(0,.197,zbolt),.041,.033,IRON,7)
	batch(w,w.stage,n,"ChargingBay",at)

static func levee(w,at: Vector3) -> void:
	var n := Node3D.new()
	# The exposed bottom is dark, but the adjacent mud stays flush. Curbs
	# catch light above it, so the trench reads as a cut rather than a slab.
	var edge := .88
	w._box(n,Vector3(.035,.027,-.02),Vector3(1.63,.068,5.91),"#394438")
	w._box(n,Vector3(.03,.065,.04),Vector3(1.18,.026,5.81),"#4c5844")
	w._box(n,Vector3(edge,.22,0),Vector3(.22,.44,5.99),"#687165")
	for z in [-2.64,-.31,2.51]:
		w._box(n,Vector3(edge-.075,.181,z),Vector3(.35,.34,.23),IRON)
	for j in 4:
		var z := (j-1.6)*1.44
		var baffle: MeshInstance3D = w._box(n,Vector3(edge-.224,.068,z),Vector3(.29,.062,1.32),"#646952" if j%2 else "#515e48")
		baffle.rotation.y=.095*sin(j*3.)
	_beam(w,n,Vector3(-.81,.17,-2.94),Vector3(-.81,.17,2.84),.20,.34,"#716e58")
	# Silt sluice: a hinged gate between two steel shoes and a manual
	# shaft connected to its wheel. Runoff collects behind the blade.
	for x in [-.62,.62]:
		w._box(n,Vector3(x,.36,-1.12),Vector3(.20,.72,.69),IRON)
		for z in [-1.34,-.88]:
			w._cyl(n,Vector3(x,.747,z),.045,.035,ZINC,8)
	w._box(n,Vector3(0,.29,-1.24),Vector3(1.21,.47,.108),"#866246").rotation.x=-.26
	w._cyl(n,Vector3(.03,.558,-1.22),.092,1.33,COPPER,10).rotation.z=PI*.5
	w._torus(n,Vector3(-.69,.562,-1.22),.17,.23,OLD_RED)
	w._box(n,Vector3(-.69,.566,-1.22),Vector3(.43,.076,.064),OLD_RED)
	for x in [-.32,-.12,.08,.28,.48]:
		w._box(n,Vector3(x,.138,1.33),Vector3(.055,.078,2.48),"#768173").rotation.y=.047
	for z in [.10,2.56]:
		w._box(n,Vector3(.0,.13,z),Vector3(1.47,.139,.12),IRON)
	batch(w,w.stage,n,"SiltWall",at)
