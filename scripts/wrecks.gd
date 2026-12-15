extends RefCounted

# Stable indices in the save. Each district keeps a way around the obstruction.
const CENTERS := [Vector2(-3.45,-3.85),Vector2(-10.15,-1.62),Vector2(5,-11.75),Vector2(-6.35,-12.1),Vector2(-6.3,-26.6),Vector2(7.5,-32.55)]
const LEVEL := [1,2,2,3,1,3]
const NAMES := ["","Palé roto","Reja oxidada","Bloque de motor"]
const COLORS := ["","#ffbf56","#5adacc","#bf9bff"]
const HALF := Vector2(1.69,.55)

static func bounds(i: int) -> Rect2:
	return Rect2(CENTERS[i]-HALF,HALF*2)

static func build(world,i: int) -> Node3D:
	var root := Node3D.new()
	world.stage.add_child(root)
	var p: Vector2 = CENTERS[i]
	root.position = Vector3(p.x,.12,p.y)
	var level: int = LEVEL[i]
	var tint: String = COLORS[level]
	world._contact(root,Vector3.ZERO,Vector2(4.7,1.86))
	for side in [-1,1]:
		world._box(root,Vector3(side*1.52,.47,0),Vector3(.22,1.08,.88),"#343841")
		world._box(root,Vector3(side*1.52,1.04,0),Vector3(.24,.09,.91),tint)
		for j in 3:
			world._box(root,Vector3(side*1.52,.22+j*.28,.451),Vector3(.21,.105,.032),tint).rotation.z = .38
	match level:
		1:
			for z in [-.27,.28]:
				world._box(root,Vector3(0,.27,z),Vector3(3.0,.38,.15),"#663927")
			for j in 9:
				var x := (j-4)*.325
				var board = world._box(root,Vector3(x,.48,0),Vector3(.29,.12,1.07),"#bc6b39" if j%2 else "#df9654")
				board.rotation.x = sin(j*4.)*.23
				world._cyl(root,Vector3(x,.56,.27),.037,.04,"#252630",8)
			world._box(root,Vector3(-.25,.78,0),Vector3(2.42,.19,.3),"#8c4c28").rotation.z = .19
		2:
			for x in range(-5,6):
				world._cyl(root,Vector3(x*.25,.56,0),.066,1.15,"#92503a",8).rotation.z = sin(x*1.7)*.09
			for y in [.17,.95]:
				world._box(root,Vector3(0,y,.034),Vector3(2.98,.14,.26),"#516879")
			for side in [-1,1]:
				world._box(root,Vector3(side*.69,.58,.21),Vector3(1.62,.105,.09),"#be6539").rotation.z = side*.48
		3:
			world._box(root,Vector3(0,.46,0),Vector3(2.78,.91,1.02),"#434857")
			for j in range(-2,3):
				world._cyl(root,Vector3(j*.5,.94,0),.212,.21,"#a79681")
				world._cyl(root,Vector3(j*.5,1.05,0),.15,.023,"#182338")
				world._box(root,Vector3(j*.5,.47,.54),Vector3(.11,.73,.11),"#994531")
	world._box(root,Vector3(0,.61,.57),Vector3(.86,.43,.09),"#122135")
	for j in level:
		world._box(root,Vector3((j-(level-1)*.5)*.19,.61,.63),Vector3(.107,.24,.036),tint).material_override = world._mat(tint,true)
	return root
