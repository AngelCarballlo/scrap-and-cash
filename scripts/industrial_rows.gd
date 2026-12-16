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

var machines: Array[RefCounted] = []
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
		if i==3:
			var mill := preload("res://scripts/ore_mill.gd").new()
			mill.build(w,CENTERS[i],NAMES[i])
			machines.append(mill)
			continue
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
		var block := MeshInstance3D.new()
		block.name = NAMES[i]
		block.mesh = w.batches.bake(row)
		row.free()
		w.stage.add_child(block)
		block.position = origin
		if i==2:
			# Reuse the workshop reveal, opening onto the rear apron behind the gable.
			var sail_loft := preload("res://scripts/workshop.gd").new()
			sail_loft.cutaway = ShaderMaterial.new()
			sail_loft.cutaway.shader = preload("res://assets/parts/sail_loft.gdshader")
			sail_loft.site = block
			sail_loft.meshes.append(block)
			machines.append(sail_loft)
		if FRONT[i]<0:
			block.rotation.y = PI
		w._contact(w.stage,origin,Vector2(11,5))

	# Island buildings share the mechanical clock; the atlas owns their banks and docks.
	for blueprint in [
		preload("res://scripts/steam_bank.gd"),preload("res://scripts/watch_light.gd"),
		preload("res://scripts/weather_hut.gd"),preload("res://scripts/salt_windmill.gd"),
		preload("res://scripts/reed_mill.gd"),
	]:
		var station = blueprint.new()
		station.build(w)
		machines.append(station)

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
	preload("res://scripts/pump_wharf.gd").new().build(self)

func switchgear():
	preload("res://scripts/tesla_station.gd").build(self)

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

func sync(camera: Camera3D,time: float,yard):
	for machine in machines:
		machine.sync(camera,time,yard)
