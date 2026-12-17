extends RefCounted
## Static, batched machinery for Calderas. The walking strip and socket layout
## remain owned by Siding; nothing here adds collision or moves the camera.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const FRAME := "#263441"
const CAST := "#3b535d"
const INSULATION := "#617c80"
const TIN := "#9ba8a4"
const CERAMIC := "#c6b294"
const BRASS := "#b8824d"
const COPPER := "#ad653d"
const AMBER := "#e6a14d"
const FLOOR := "#38484f"
const CHANNEL := "#1d333e"
const GLOW_PAN := Vector3(-1.04,.68,-.43)
const GLASS := Vector3(3.13,1.31,-.96)
const SAFETY_NOZZLE := Vector3(-2.51,2.57,-2.36)

static func box(w,n:Node3D,p:Vector3,d:Vector3,paint:String) -> MeshInstance3D:
	return w._box(n,p,d,paint)

static func pipe(w,n:Node3D,a:Vector3,b:Vector3,rad:float,paint:String):
	Art._pipe(w,n,a,b,rad,paint)

static func deck(w,n:Node3D):
	box(w,n,Vector3(0,-.20,-1.89),Vector3(8.27,.36,4.73),FRAME)
	# Ribbed firebrick behind the vessel, steel cheeks at the outside edges.
	box(w,n,Vector3(0,1.55,-4.03),Vector3(8.25,3.10,.23),CAST)
	for row in 5:
		for i in 9:
			var x:float=(i-4)*.87+(.18 if row%2==1 else 0.)
			box(w,n,Vector3(x,.32+row*.58,-3.89),Vector3(.84,.55,.09),["#63544d","#6c5a51","#756257"][(i+2*row)%3])
	for side in [-1,1]:
		var x:float=side*3.86
		box(w,n,Vector3(x,1.52,-3.70),Vector3(.21,3.09,.24),FRAME)
		box(w,n,Vector3(x,.37,-1.58),Vector3(.17,.70,4.40),FRAME)
		box(w,n,Vector3(x,.77,-1.58),Vector3(.24,.12,4.38),TIN)
		for z in [-3.18,-.60]:
			box(w,n,Vector3(x-side*.16,.41,z),Vector3(.22,.80,.19),CAST)
		box(w,n,Vector3(side*2.65,.054,2.50),Vector3(.26,.041,2.83),CHANNEL)
		for j in 9:
			box(w,n,Vector3(side*2.65,.080,1.23+j*.319),Vector3(.255,.023,.085),CAST)
		box(w,n,Vector3(side*2.47,.062,2.53),Vector3(.075,.035,2.72),BRASS)
		for j in 6:
			box(w,n,Vector3(side*2.35,.067,1.31+j*.48),Vector3(.16,.018,.062),AMBER).rotation.y=side*.51
		# Anchor plates are visual only; all walking remains on the original floor.
		for z in [1.01,3.90]:
			box(w,n,Vector3(side*2.55,.059,z),Vector3(.38,.044,.23),FRAME)
			for dx in [-.11,.11]:
				w._cyl(n,Vector3(side*2.55+dx,.091,z),.033,.036,TIN,8)
	for i in 6:
		box(w,n,Vector3(0,.049,1.18+i*.463),Vector3(4.62,.029,.440),FLOOR if i%2==0 else CAST)
		for side in [-1,1]:
			box(w,n,Vector3(side*2.21,.067,1.21+i*.463),Vector3(.18,.013,.043),FRAME)

static func machine(w,n:Node3D):
	# A horizontal, insulated pressure vessel with true rounded heads, seams
	# and saddle mounts. Cap and band axes follow the same frame.
	const CY := 1.65
	const CZ := -2.27
	box(w,n,Vector3(0,.17,-1.93),Vector3(4.48,.24,2.51),FRAME)
	box(w,n,Vector3(0,.33,-1.93),Vector3(4.33,.16,2.38),CAST)
	for side in [-1,1]:
		var x:float=side*.92
		box(w,n,Vector3(x,.58,-2.16),Vector3(.48,.49,1.82),FRAME)
		for z in [-2.81,-1.46]:
			box(w,n,Vector3(x,.52,z),Vector3(.60,.17,.37),CAST)
			w._cyl(n,Vector3(x,.63,z),.10,.10,TIN,8)
	w._cyl(n,Vector3(0,CY,CZ),1.01,2.42,INSULATION,26).rotation.z=PI*.5
	var dome:=SphereMesh.new()
	dome.radius=1.
	dome.height=2.
	dome.radial_segments=24
	dome.rings=8
	for side in [-1,1]:
		var cap:=MeshInstance3D.new()
		cap.mesh=dome
		cap.material_override=w._mat(CAST)
		n.add_child(cap)
		cap.position=Vector3(side*1.14,CY,CZ)
		cap.scale=Vector3(.68,1.01,1.01)
		var x:float=side*.91
		w._cyl(n,Vector3(x,CY,CZ),1.047,.18,FRAME,26).rotation.z=PI*.5
		w._cyl(n,Vector3(x+side*.12,CY,CZ),1.027,.058,BRASS,26).rotation.z=PI*.5
		for i in 7:
			var a:float=-1.05+i*.349
			box(w,n,Vector3(x,CY+sin(a)*1.047,CZ+cos(a)*1.047),Vector3(.072,.090,.079),TIN).rotation.x=-a
	for z in [-2.63,-1.91]:
		box(w,n,Vector3(0,2.67,z),Vector3(1.40,.11,.13),FRAME)
	for x in [-.67,.67]:
		box(w,n,Vector3(x,2.70,-2.27),Vector3(.11,.14,.83),BRASS)

	# Recessed furnace, copper header and flanged insulated delivery run.
	box(w,n,Vector3(-1.04,.67,-.62),Vector3(1.06,.53,.31),FRAME)
	box(w,n,Vector3(-1.04,.67,-.457),Vector3(.91,.42,.09),BRASS)
	box(w,n,Vector3(-1.04,.67,-.40),Vector3(.75,.31,.05),CHANNEL)
	box(w,n,Vector3(-1.57,.58,-.40),Vector3(.13,.21,.17),CAST)
	for i in 4:
		var x:float=-1.34+i*.20
		box(w,n,Vector3(x,.673,-.326),Vector3(.054,.31,.035),FRAME)
	pipe(w,n,Vector3(-2.51,2.82,-2.73),Vector3(2.62,2.82,-2.73),.15,COPPER)
	for x in [-2.22,-1.08,1.16,2.46]:
		w._cyl(n,Vector3(x,2.82,-2.73),.22,.13,FRAME,14).rotation.z=PI*.5
		w._cyl(n,Vector3(x+.08,2.82,-2.73),.19,.06,BRASS,14).rotation.z=PI*.5
	pipe(w,n,Vector3(-2.51,2.82,-2.73),Vector3(-2.51,1.36,-2.73),.15,COPPER)
	pipe(w,n,Vector3(-2.51,2.58,-2.73),SAFETY_NOZZLE,.072,BRASS)
	w._cyl(n,SAFETY_NOZZLE,.136,.11,FRAME,12)
	w._cyl(n,SAFETY_NOZZLE+Vector3.UP*.071,.115,.037,S.COPPER,12)
	w._cyl(n,SAFETY_NOZZLE+Vector3.UP*.094,.071,.019,CHANNEL,12)
	pipe(w,n,Vector3(2.62,2.82,-2.73),Vector3(2.62,1.99,-2.73),.14,COPPER)
	box(w,n,Vector3(-2.55,.48,-2.41),Vector3(.94,.28,1.23),FRAME)
	w._cyl(n,Vector3(-2.54,.99,-2.40),.44,1.08,CAST,16)
	w._cyl(n,Vector3(-2.54,1.48,-2.40),.49,.15,BRASS,16)
	for i in 5:
		box(w,n,Vector3(-2.54,.70+i*.119,-1.95),Vector3(.58,.065,.066),CERAMIC)

	# Condenser fins and a glass return column on the reachable visual side.
	box(w,n,Vector3(2.62,.39,-2.24),Vector3(1.08,.32,1.56),FRAME)
	box(w,n,Vector3(2.62,1.13,-2.31),Vector3(.69,1.30,1.21),CAST)
	for i in 8:
		box(w,n,Vector3(2.62,.57+i*.158,-2.31),Vector3(1.13,.061,1.47),TIN if i%2==0 else INSULATION)
	pipe(w,n,Vector3(2.62,.65,-2.31),Vector3(3.13,.65,-2.31),.10,BRASS)
	pipe(w,n,Vector3(3.13,.65,-2.31),Vector3(3.13,.65,-.99),.10,BRASS)
	pipe(w,n,Vector3(3.13,.65,-.99),Vector3(3.13,.94,-.99),.10,BRASS)
	for h in [.96,1.67]:
		w._cyl(n,Vector3(GLASS.x,h,GLASS.z),.14,.085,BRASS,12)
	box(w,n,Vector3(GLASS.x,GLASS.y,GLASS.z-.055),Vector3(.24,.69,.15),CHANNEL)
	for i in 4:
		box(w,n,Vector3(GLASS.x+.11,1.02+i*.176,GLASS.z+.046),Vector3(.07,.025,.026),TIN)

static func trap(w,n:Node3D,at:Vector3):
	# Visible condensate trap at the unchanged side-of-aisle obstacle.
	box(w,n,at+Vector3(0,.085,0),Vector3(.58,.15,.57),FRAME)
	w._cyl(n,at+Vector3.UP*.325,.235,.43,CAST,16)
	w._cyl(n,at+Vector3.UP*.54,.266,.09,BRASS,16)
	w._cyl(n,at+Vector3.UP*.60,.199,.065,TIN,16)
	for i in 5:
		var a:float=TAU*i/5.
		w._cyl(n,at+Vector3(cos(a)*.219,.606,sin(a)*.219),.025,.046,FRAME,8)
	pipe(w,n,at+Vector3(-.15,.22,0),at+Vector3(-.31,.22,0),.062,BRASS)
	pipe(w,n,at+Vector3(-.31,.22,0),at+Vector3(-.31,.086,0),.062,BRASS)
