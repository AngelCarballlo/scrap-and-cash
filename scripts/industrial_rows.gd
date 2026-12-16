extends RefCounted

# Local +Z faces the service road. North-facing rows turn as a unit.
const CENTERS := [Vector2(-63,1.3),Vector2(63.5,-3.1),Vector2(-31,-47),Vector2(30,-50.1)]
const NAMES := ["PumpWharf","SwitchHouse","SailLoft","OreMill"]
const FRONT := [-1,-1,1,-1]
const STEEL := "#344753"
const DARK := "#20323c"
const ZINC := "#91aaa9"
const CREAM := "#edd6a0"
const GLASS := "#72b7b9"
const PAINT := ["#49847b","#657f98","#b45339","#966040"]
const TRIM := ["#edb554","#f38b38","#eed6a2","#e9ac41"]
const HEIGHTS := [[1.8,2.4,1.65],[2.65,3.2,2.15],[2.8,2.1,1.7],[1.8,2.65,2.2]]

var world
var row: Node3D
var trim: String

static func on_apron(p: Vector2) -> bool:
	for i in CENTERS.size():
		var d: Vector2 = p-CENTERS[i]
		if absf(d.x)<4.95 and absf(d.y*FRONT[i]-1.1)<3.05:
			return true
	return false

func build(w):
	world = w
	for i in CENTERS.size():
		row = Node3D.new()
		trim = TRIM[i]
		var at: Vector2 = CENTERS[i]
		var origin := Vector3(at.x,0,at.y)
		# Three contiguous bays share a single footing. The loading apron stays walkable.
		w._solid(origin,Vector3(8.7,0,2.9))
		box(0,.1,0,8.7,.2,2.9,STEEL)
		for j in 9:
			box(j-4,.015,2.53,.988,.05,2.21,"#817866" if i!=2 else "#886145")
			if j%2==0:
				box(j-4,.046,3.46,.65,.012,.09,trim)
		for j in 3:
			bay(i,j,HEIGHTS[i][j])
		match i:
			0: pumps()
			1: switchgear()
			2: loft()
			3: mill()
		var block := MeshInstance3D.new()
		block.name = NAMES[i]
		block.mesh = w.batches.bake(row)
		row.free()
		w.stage.add_child(block)
		block.position = origin
		if FRONT[i]<0:
			block.rotation.y = PI
		w._contact(w.stage,origin,Vector2(11,5))

func box(x,y,z,width,height,depth,color):
	return world._box(row,Vector3(x,y,z),Vector3(width,height,depth),color)

func drum(x,y,z,r,h,color):
	return world._cyl(row,Vector3(x,y,z),r,h,color,12)

func bay(i:int,j:int,h:float):
	var x := (j-1)*2.9
	var z := 1.38 if j==1 else 1.18
	var wall: String = PAINT[i] if j!=2 else ZINC
	box(x,h*.5+.09,0,2.89,h-.18,2*z,wall)
	box(x,h,0,3.02,.16,2*z+.36,STEEL)
	for k in 6:
		box(x-1.25+k*.5,h+.09,0,.045,.045,2*z+.32,ZINC)
	for side in [-1,1]:
		box(x+side*1.35,h*.5,z,.12,h,.14,STEEL)
		for k in 4:
			box(x+side*1.44,h*.48,(k-1.5)*.57,.065,h*.9,.085,STEEL)
	box(x,h-.16,z+.09,2.89,.16,.17,trim)
	# Clerestory on the back also reads from the overhead walking camera.
	for face in [-1,1]:
		if face==1 and (j==1 or (i==2 and j==0) or (i==1 and j==2)):
			continue
		box(x,h-.61,z*face,2.36,.63,.1,DARK)
		for k in 4:
			box(x+(k-1.5)*.56,h-.61,(z+.06)*face,.49,.48,.05,CREAM if k==i else GLASS)
		box(x,h-.98,(z+.07)*face,2.48,.08,.2,STEEL)
	if j==1:
		box(x,1.05,z,2.12,1.94,.11,DARK)
		for k in 9:
			box(x,.29+k*.19,z+.07,1.92,.17,.055,"#576973")
		box(x,2.03,z+.33,2.55,.09,.78,trim).rotation.x=.12
		for side in [-1,1]:
			box(side*1.14,.47,z+.05,.14,.8,.17,trim)
			box(side*1.14,.55,z+.15,.15,.16,.04,DARK)

func ladder(x:float,h:float,z:float):
	for side in [-1,1]:
		drum(x+side*.24,h*.5+.28,z,.041,h+.35,trim)
	for k in int(h/.29)+1:
		box(x,.27+k*.29,z,.5,.047,.065,ZINC)

func pumps():
	# Outlet runs from the rear wall to the southern seawall.
	world._solid(Vector3(-63,0,4.36),Vector3(1.02,0,3.34))
	drum(0,.91,-3.38,.42,4.23,"#617367").rotation.x=PI/2
	for z in [-1.6,-2.95,-4.41,-5.4]:
		drum(0,.91,z,.49,.15,"#a65036").rotation.x=PI/2
		for j in 8:
			var a := j*PI/4
			drum(.445*cos(a),.91+.445*sin(a),z-.09,.038,.08,trim).rotation.x=PI/2
	for z in [-2.95,-4.41]:
		box(0,.25,z,.99,.52,.52,STEEL)
	drum(0,.91,-5.51,.35,.055,DARK).rotation.x=PI/2
	for k in 9:
		var a := k*.47-.32
		box(.39*cos(a),.91+.39*sin(a),-5.56,.09,.19,.16+.06*(k%3),"#82412c").rotation.z=a
	ladder(-3.78,1.8,1.32)
	for x in [2.28,3.51]:
		drum(x,.54,1.36,.27,.39,STEEL).rotation.x=PI/2
		drum(x,.54,1.56,.31,.09,trim).rotation.x=PI/2
		drum(x,.54,1.62,.21,.05,DARK).rotation.x=PI/2
	# Paired settling tanks and a common return pipe over the pump room.
	for x in [-3.48,-2.31]:
		drum(x,2.51,0,.53,1.36,"#568f84")
		for y in [1.97,2.63,3.18]:
			drum(x,y,0,.559,.095,CREAM)
		drum(x,3.31,0,.18,.23,STEEL)
		drum(x,3.55,0,.09,.34,trim)
	drum(-1.5,3.7,0,.1,4.15,trim).rotation.z=PI/2
	drum(.48,3.1,0,.1,1.2,trim)
	for x in [2.28,3.51]:
		drum(x,1.73,0,.49,.22,DARK)
		for k in 3:
			box(x,1.86,0,.85,.065,.13,ZINC).rotation.y=k*PI/3

func switchgear():
	ladder(1.69,2.15,1.32)
	for k in 7:
		box(3.21,.55+k*.18,1.25,1.46,.11,.21,STEEL).rotation.x=.32
	for x in [-3.65,-2.9,-2.15]:
		box(x,.74,1.29,.66,1.04,.27,STEEL)
		box(x,.76,1.44,.55,.88,.06,ZINC)
		box(x,1,1.49,.28,.14,.05,DARK)
		box(x,.55,1.49,.08,.23,.06,trim)
	for side in [-1,1]:
		var x:float = 2.9*side
		var base := 2.65 if side<0 else 2.15
		drum(x,(base+3.46)*.5,0,1.02,3.46-base,STEEL)
		for y in [3.39,3.68,6.32]:
			drum(x,y,0,1.08,.16,trim)
		drum(x,5,0,.61,2.7,DARK)
		for j in 15:
			drum(x,3.83+j*.16,0,.69,.106,"#c67549" if j%4 else "#7de6fd")
		for k in 6:
			var a := k*PI/3
			drum(x+.9*cos(a),5, .9*sin(a),.065,2.67,ZINC)
		drum(x,6.64,0,.45,.67,STEEL)
		for j in 5:
			var r := .98+.24*sin(j*PI/4)
			drum(x,6.84+.13*j,0,r,.14,ZINC if j!=2 else "#a5efff")
		drum(x,7.53,0,.17,.34,trim)
	for z in [-.74,.74]:
		box(.1,3.59,z,2.28,.64,.64,ZINC)
		for k in 10:
			box(-.89+k*.22,3.61,z,.09,.74,.79,STEEL)

func loft():
	for x in [-3.59,-2.9,-2.21]:
		drum(x,2.06,1.22,.31,.15,trim).rotation.x=PI/2
		drum(x,2.06,1.31,.225,.06,DARK).rotation.x=PI/2
	for side in [-1,1]:
		box(-2.9,.86,1.24,2.41,.11,.09,CREAM).rotation.z=side*.49
		for x in [-4.06,-1.74,4.06]:
			drum(x,.56,side*1.35,.105,1.12,"#694337")
			drum(x,.98,side*1.35,.12,.15,CREAM)
	# Gabled sail loft, a signal mast and a winch with a wound cable.
	for side in [-1,1]:
		box(-2.9+side*.78,3.19,0,1.82,.13,2.86,"#486579").rotation.z=-side*.43
	box(-2.9,3.56,0,.16,.14,2.9,CREAM)
	for k in 7:
		var h := .69-absf(k-3)*.19
		box(-2.9+(k-3)*.4,2.84+h*.5,0,.4,h,2.3,PAINT[2])
	drum(.25,3.48,0,.075,2.7,CREAM)
	box(.25,4.22,0,1.86,.08,.1,STEEL)
	for k in 3:
		box(-.38+k*.61,3.93,0,.36,.48,.055,["#dd5537",CREAM,"#357990"][k])
	drum(2.9,2.38,0,.44,1.6,"#bd8753").rotation.z=PI/2
	for side in [-1,1]:
		drum(2.9+side*.81,2.38,0,.6,.11,STEEL).rotation.z=PI/2
		box(2.9+side*.96,2.12,0,.17,.77,.34,trim)

func mill():
	ladder(1.68,2.2,1.32)
	for k in 6:
		box(-3.89+k*.39,.51,1.24,.2,.39,.09,trim).rotation.z=-.42
	for side in [-1,1]:
		box(0,3.52,side*.67,1.98,.11,.12,STEEL).rotation.z=side*.58
	# Headframe with splayed legs, sheave and sloping enclosed ore chute.
	for side in [-1,1]:
		for z in [-.63,.63]:
			box(side*.74,3.92,z,.18,2.59,.18,trim).rotation.z=side*.29
		box(0,4.32,side*.63,1.33,.16,.16,STEEL)
	box(0,5.16,0,1.5,.17,1.85,trim)
	drum(0,4.56,0,.49,1.52,STEEL).rotation.x=PI/2
	for z in [-.8,.8]:
		drum(0,4.56,z,.28,.09,trim).rotation.x=PI/2
	box(-2,3.22,0,4.35,.39,.86,STEEL).rotation.z=.56
	for k in 8:
		box(-3.54+k*.43,2.52+k*.27,0,.12,.1,.97,trim).rotation.z=.56
	for x in [2.31,3.49]:
		drum(x,2.97,0,.54,1.46,"#ad6943")
		for y in [2.47,3.49,3.72]:
			drum(x,y,0,.56,.11,STEEL)
