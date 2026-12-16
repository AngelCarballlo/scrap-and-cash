extends "res://scripts/workshop.gd"

# The dismantling bay faces south. Keep the north lip low: the bike-plan
# chest is immediately behind it. Only the east service bay needs a roof.
const ENAMEL := "#2f6d8e"
const RIB := "#5895a9"
const COPPER := "#c76135"
const EDGE := "#f69b52"
const WEB := "#f4cf70"

func build(world):
	place(world,Vector2(38,-14),"ArmatureBay",Vector2(4,3))
	_bed()
	_hood()
	_hoist()
	bake()

func _bed():
	box(0,.095,0,3.98,.22,2.98,IRON)
	box(0,.21,-.06,3.92,.14,2.81,PLATE)
	# Oil catch pan, runners and roller saddles below the suspended shaft.
	box(-.56,.29,.72,2.5,.08,1.24,DARK)
	for x in [-1.49,.37]:
		box(x,.33,.05,.18,.13,2.74,ZINC)
		box(x,.43,.80,.21,.079,.52,IRON)
		for z in [.62,.98]:
			drum(x,.53,z,.105,.20,PLATE,8).rotation.z=PI*.5
	for x in [-1.23,.11]:
		box(x,.323,-.79,1.18,.078,.96,ZINC)
		box(x,.375,-.79,1.04,.052,.81,DARK)
		box(x,.401,-1.232,1.16,.155,.065,ENAMEL)
		for s in [-1,1]:
			box(x+.55*s,.394,-.80,.071,.135,.87,ENAMEL)
	# Two sorting bins: split copper windings, then the cut sleeves.
	for i in 2:
		hoop(Vector3(-1.39+i*.35,.475,-.79),.263,.117,COPPER if i==0 else EDGE).rotation.z=.32
	for i in 3:
		var z := -1.055+i*.26
		drum(.107,.519,z,.117,.80,PLATE).rotation.z=PI*.5
		drum(.469,.519,z,.135,.095,ZINC).rotation.z=PI*.5
		drum(.52,.519,z,.081,.02,DARK).rotation.z=PI*.5
	# Flush twin guide strips run into the back of the existing control mat.
	# Their heads are below the contact shadows of picked/loose scrap.
	for x in [-1.79,-1.37]:
		var head := Vector3(x,0,1.46)
		var tail := Vector3(x-.93,0,3.4)
		var line := box((head.x+tail.x)*.5,.001,2.43,.13,.014,head.distance_to(tail),IRON)
		line.rotation.y=atan2(tail.x-head.x,tail.z-head.z)
		box(line.position.x,.009,line.position.z,.062,.004,2.15,ZINC).rotation.y=line.rotation.y

func _hood():
	# Folded sheet and the severed end of a clerestory on the sheltered side.
	box(1.335,1.2,-1.21,1.30,2.33,.075,ENAMEL)
	box(1.95,1.12,-.11,.077,2.21,2.42,ENAMEL)
	for j in 6:
		box(1.974,1.13,-1.+j*.405,.063,2.16,.094,PLATE)
	for x in [.78,1.87]:
		for z in [-1.24,1.21]:
			box(x,1.19,z,.079,2.38,.164,IRON)
			box(x,.38,z,.21,.54,.22,PLATE)
			box(x,.65,z,.214,.077,.233,EDGE)
		box(x,2.372,0,.157,.076,2.64,IRON)
	# The east fold sits lower; the high seam carries the hoist girder.
	box(1.35,2.625,0,1.49,.078,2.87,ENAMEL).rotation.z=-.325
	for i in 5:
		box(1.35,2.69,-1.34+.67*i,1.51,.045,.06,RIB).rotation.z=-.325
	for z in [-1.386,1.385]:
		box(1.316,2.565,z,1.51,.071,.108,CREAM).rotation.z=-.325
		box(.73,2.62,z,.123,.51,.076,IRON)
		box(1.315,2.384,z,1.36,.076,.125,IRON)
	box(.667,2.86,0,.128,.078,2.92,PLATE)
	# Empty end bell, on its own pair of chocks rather than a second pickup.
	for s in [-1,1]:
		box(1.31+s*.29,.414,.78,.078,.31,1.11,IRON)
	drum(1.316,.987,.704,.55,1.,PLATE,16).rotation.x=PI*.5
	drum(1.316,.987,1.204,.559,.118,RIB,16).rotation.x=PI*.5
	drum(1.316,.987,1.27,.442,.048,COPPER,16).rotation.x=PI*.5
	drum(1.316,.987,1.30,.348,.042,DARK,16).rotation.x=PI*.5
	for i in 8:
		var a:=TAU*i/8.
		drum(1.316+.496*cos(a),.987+.496*sin(a),1.28,.04,.067,ZINC,6).rotation.x=PI*.5

func _hoist():
	# Exposed bridge: no panel, roof or opaque wall across the chest sightline.
	box(-1.878,1.205,.79,.179,2.41,.22,IRON)
	box(-1.878,.42,.79,.24,.71,.31,ENAMEL)
	box(-1.878,.71,.79,.25,.17,.32,EDGE)
	beam(Vector3(-1.88,1.72,.79),Vector3(-1.32,2.32,.79),.078,RIB)
	beam(Vector3(.76,1.64,1.215),Vector3(.76,2.35,.79),.078,PLATE)
	box(-.58,2.382,.79,2.90,.216,.075,BRASS)
	for y in [2.265,2.493]:
		box(-.58,y,.79,2.95,.071,.294,IRON)
	for x in [-1.92,.76]:
		box(x,2.387,.79,.079,.34,.321,ENAMEL)
	# A spindle between two straps. Hub, exposed turns and commutator are
	# oversized to keep them distinct from the small loose motors on the road.
	drum(-.56,1.20,.79,.096,2.22,ZINC).rotation.z=PI*.5
	drum(-.56,1.20,.79,.378,1.61,COPPER,16).rotation.z=PI*.5
	for i in 12:
		var a:=TAU*i/12.
		box(-.56,1.20+.385*cos(a),.79+.385*sin(a),1.21,.052,.118,EDGE if i%3 else COPPER).rotation.x=a
	for s in [-1,1]:
		var x:float=-.56+s*.49
		drum(-.56+s*.716,1.2,.79,.43,.115,ENAMEL,16).rotation.z=PI*.5
		drum(-.56+s*.84,1.2,.79,.23,.195,PLATE).rotation.z=PI*.5
		drum(-.56+s*.922,1.2,.79,.245,.059,BRASS).rotation.z=PI*.5
		drum(x,1.20,.79,.438,.167,DARK,16).rotation.z=PI*.5
		drum(x,1.20,.79,.45,.11,WEB,16).rotation.z=PI*.5
		for side in [-1,1]:
			var strap:=box(x,1.78,.79+side*.245,.111,.92,.052,WEB)
			strap.rotation.x=-side*.385
			box(x,2.281,.79+side*.194,.292,.30,.077,ENAMEL)
			drum(x,2.33,.79+side*.265,.077,.06,ZINC,8).rotation.x=PI*.5
		drum(x,2.174,.79,.097,.299,IRON,8).rotation.x=PI*.5
