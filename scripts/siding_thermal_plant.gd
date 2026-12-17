extends RefCounted
## Calderas is a cutaway of SteamBank: the horizontal boiler on the left,
## the pressure separator/return on the right, and their crossover overhead.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const FRAME := "#263441"
const CAST := "#3b535d"
const TIN := "#9ba8a4"
const CERAMIC := "#c6b294"
const BRASS := "#b8824d"
const COPPER := "#ad653d"
const AMBER := "#e6a14d"
const FLOOR := "#38484f"
const CHANNEL := "#1d333e"
const GLOW_PAN := Vector3(-2.04,.55,.18)
const GLASS := Vector3(2.64,1.10,-.58)
const SAFETY_NOZZLE := Vector3(1.95,3.10,-1.34)

static func box(w,n:Node3D,p:Vector3,d:Vector3,paint:String) -> MeshInstance3D:
	return w._box(n,p,d,paint)

static func pipe(w,n:Node3D,a:Vector3,b:Vector3,rad:float,paint:String):
	Art._pipe(w,n,a,b,rad,paint)

static func deck(w,n:Node3D):
	var floor_box:=S.STEAM_FLOOR
	var floor_center:=floor_box.get_center()
	box(w,n,Vector3(floor_center.x,-.14,floor_center.y),Vector3(floor_box.size.x+.30,.27,floor_box.size.y+.28),FRAME)
	# Dry fireclay on the furnace side, raised steel grating on the wet side.
	for row in 9:
		var z:float=-3.12+row*.77
		for col in 4:
			var x:float=-3.04+col*.57
			box(w,n,Vector3(x,.015,z),Vector3(.548,.036,.739),["#544542","#644e44","#70594c"][(col+2*row)%3])
		box(w,n,Vector3(1.99,.016,z),Vector3(2.58,.037,.748),CAST if row%2==0 else FLOOR)
		for col in 5:
			box(w,n,Vector3(.91+col*.52,.034,z+.29),Vector3(.34,.020,.051),CHANNEL)
	for i in 12:
		box(w,n,Vector3(-.25,.017,-3.37+i*.61),Vector3(1.09,.038,.562),["#455057","#4e595c"][i%2])
	for i in 8:
		box(w,n,Vector3((i-3.5)*.81,.033,-3.14),Vector3(.53,.020,.081),TIN)
	for x in [-.84,.33]:
		box(w,n,Vector3(x,.047,-.51),Vector3(.072,.027,5.56),BRASS)
	# Low side cutaways make both walkable bays read at normal zoom.
	for side in [-1,1]:
		var x:float=side*3.47
		box(w,n,Vector3(x,.23,-.76),Vector3(.16,.47,5.77),FRAME)
		box(w,n,Vector3(x,.48,-.76),Vector3(.22,.087,5.79),TIN)
		for z in [-3.34,-1.64,.10,1.92]:
			box(w,n,Vector3(x,.28,z),Vector3(.28,.62,.22),CAST)
	box(w,n,Vector3(0,.39,-3.86),Vector3(6.91,.78,.21),CAST)
	for i in 10:
		var x:float=(i-4.5)*.65
		box(w,n,Vector3(x,.37,-3.72),Vector3(.61,.55,.08),["#63544d","#6c5a51","#756257"][i%3])
	box(w,n,Vector3(0,.80,-3.86),Vector3(6.93,.11,.29),FRAME)
	# The front wall leaves one service hatch aligned with the exterior apron.
	for side in [-1,1]:
		box(w,n,Vector3(side*2.25,.18,4.07),Vector3(2.25,.38,.16),FRAME)
		for x in [1.32,2.25,3.18]:
			box(w,n,Vector3(side*x,.38,4.07),Vector3(.12,.12,.19),BRASS)

static func contact_shadows(w,assembly:Node3D):
	# Same soft ground mark as the player's footsteps, no shadow maps or lights.
	var shadows:=Node3D.new()
	shadows.name="SteamContactShadows"
	assembly.add_child(shadows)
	for mark in [
		[Vector2(-2.04,-1.84),Vector2(1.95,.72)],
		[Vector2(-2.04,-.46),Vector2(2.05,.79)],
		[Vector2(1.95,-1.34),Vector2(2.33,2.03)],
		[Vector2(2.56,-2.36),Vector2(1.52,1.43)],
		[Vector2(-.04,-3.39),Vector2(4.63,.43)],
		[Vector2(2.72,-.63),Vector2(.94,.47)],
	]:
		w._contact(shadows,Vector3(mark[0].x,.037,mark[0].y),mark[1])

static func machine(w,n:Node3D):
	# A lengthwise, riveted drum mirrors the exterior; clearance remains on its
	# east side, not through its saddles. The firebox projects into the left bay.
	const WEST := -2.04
	for z in [-1.84,-.46]:
		box(w,n,Vector3(WEST,.21,z),Vector3(1.67,.43,.42),FRAME)
		box(w,n,Vector3(WEST,.51,z),Vector3(1.31,.27,.39),CAST)
		for dx in [-.56,.56]:
			w._cyl(n,Vector3(WEST+dx,.45,z),.086,.082,TIN,8)
	w._cyl(n,Vector3(WEST,1.28,-1.18),.76,1.97,COPPER,28).rotation.x=PI*.5
	for z in [-2.15,-1.62,-.52,-.20]:
		w._cyl(n,Vector3(WEST,1.28,z),.79,.11,FRAME,28).rotation.x=PI*.5
		w._cyl(n,Vector3(WEST,1.28,z+.061),.775,.034,BRASS,24).rotation.x=PI*.5
	w._cyl(n,Vector3(WEST,1.28,-.15),.62,.12,CAST,24).rotation.x=PI*.5
	for i in 12:
		var q:=Vector2.from_angle(i*TAU/12.)*.66
		w._cyl(n,Vector3(WEST+q.x,1.28+q.y,-.086),.038,.052,BRASS,8).rotation.x=PI*.5
	w._cyl(n,Vector3(WEST,1.28,-.072),.26,.108,CHANNEL,20).rotation.x=PI*.5
	box(w,n,GLOW_PAN-Vector3(0,0,.085),Vector3(1.04,.55,.32),FRAME)
	box(w,n,GLOW_PAN,Vector3(.91,.42,.09),BRASS)
	box(w,n,GLOW_PAN+Vector3(0,0,.044),Vector3(.78,.32,.034),CHANNEL)
	for x in [-.33,-.11,.11,.33]:
		box(w,n,GLOW_PAN+Vector3(x,0.,.099),Vector3(.047,.31,.033),FRAME)
	# The crossover runs at the back wall. A pipe in the middle of the
	# chamber would hide the player's helmet in this orthographic view.
	var crossover:=[Vector3(WEST,2.01,-1.34),Vector3(WEST,2.57,-1.34),
		Vector3(-3.31,2.57,-1.34),Vector3(-3.31,2.57,-3.70),Vector3(3.31,2.57,-3.70),
		Vector3(3.31,2.57,-1.34),Vector3(1.95,2.57,-1.34)]
	for i in crossover.size()-1:
		pipe(w,n,crossover[i],crossover[i+1],.124,CERAMIC)
	for side in [-1.,1.]:
		box(w,n,Vector3(side*3.35,1.49,-3.69),Vector3(.16,2.63,.18),FRAME)
		box(w,n,Vector3(side*3.35,1.49,-1.34),Vector3(.16,2.63,.18),FRAME)
		for z in [-3.69,-1.34]:
			w._cyl(n,Vector3(side*3.31,2.57,z),.164,.11,BRASS,16).rotation.x=PI*.5
	for x in [-1.78,-.60,.65,1.68]:
		w._cyl(n,Vector3(x,2.57,-3.70),.189,.109,BRASS,16).rotation.z=PI*.5
	# The condenser task light throws contrast over the rear grate.
	box(w,n,Vector3(2.64,1.88,-3.70),Vector3(.67,.14,.24),FRAME)
	box(w,n,Vector3(2.64,1.83,-3.62),Vector3(.48,.07,.17),CERAMIC)
	# Porcelain relief throat over a vertical separator, as on the island.
	const EAST := 1.95
	box(w,n,Vector3(EAST,.13,-1.34),Vector3(1.65,.25,1.56),FRAME)
	w._cyl(n,Vector3(EAST,1.24,-1.34),.66,1.91,"#945039",26)
	for y in [.38,1.10,2.11]:
		w._cyl(n,Vector3(EAST,y,-1.34),.697,.133,FRAME,26)
	w._cyl(n,Vector3(EAST,2.22,-1.34),.51,.18,BRASS,24)
	w._cyl(n,Vector3(EAST,2.64,-1.34),.27,.72,CERAMIC,20)
	for y in [2.41,2.72,2.98]:
		w._cyl(n,Vector3(EAST,y,-1.34),.314,.081,TIN,20)
	w._cyl(n,SAFETY_NOZZLE,.356,.138,FRAME,20)
	w._cyl(n,SAFETY_NOZZLE+Vector3.UP*.075,.269,.028,CHANNEL,20)
	for i in 5:
		box(w,n,Vector3(EAST+(i-2)*.13,.77,-.682),Vector3(.085,.29,.068),BRASS)
	# Compact condenser fin bank and the glass return column on the east wall.
	box(w,n,Vector3(2.56,.34,-2.36),Vector3(1.09,.34,1.10),FRAME)
	box(w,n,Vector3(2.56,.89,-2.36),Vector3(.77,.92,.78),CAST)
	for i in 6:
		box(w,n,Vector3(2.56,.54+i*.153,-2.36),Vector3(1.06,.049,1.03),TIN if i%2==0 else "#617c80")
	pipe(w,n,Vector3(2.56,.48,-2.36),Vector3(GLASS.x,.48,GLASS.z),.094,BRASS)
	for h in [.75,1.45]:
		w._cyl(n,Vector3(GLASS.x,h,GLASS.z),.14,.085,BRASS,12)
	box(w,n,Vector3(GLASS.x,GLASS.y,GLASS.z-.055),Vector3(.24,.69,.15),CHANNEL)
	for i in 4:
		box(w,n,Vector3(GLASS.x+.11,.82+i*.176,GLASS.z+.046),Vector3(.07,.025,.026),TIN)
	# Reinforced drain branch follows the wall rather than a free-standing prop.
	pipe(w,n,Vector3(GLASS.x,.48,GLASS.z),Vector3(3.12,.48,GLASS.z),.075,COPPER)
	pipe(w,n,Vector3(3.12,.48,GLASS.z),Vector3(3.12,.15,GLASS.z),.08,COPPER)
