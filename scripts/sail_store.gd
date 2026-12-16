extends "res://scripts/workshop.gd"

# Salvaged cloth drying in the lee of the light. All three cradles remain
# physical obstacles; keep the north pair low and notch them around its foot.
const FERN := "#31635e"
const CLAY := "#b45339"
const HEMP := "#c89963"

func build(world):
	place(world,Vector2(-24,-50),"CanvasRack",Vector2(1.38,2.6))
	for i in [1,2]:
		world._solid(site.position+Vector3(0,0,i*2.93),Vector3(1.38,0,2.6))
	for i in 3:
		var z := i*2.93
		for end:float in [-1.,1.]:
			var cut := (i==0 and end>0.) or (i==1 and end<0.)
			var x := -.29 if cut else 0.
			box(x,.131,z+end*1.09,1.35+x*2,.26,.074,OAK)
			for edge:float in [-1.,1.]:
				box(x+edge*(.58+x),.285,z+end*1.09,.075,.57,.16,IRON)
		box(-.53,.31,z,.08,.075,2.57,PINE)
		box(.37,.24,z-.48 if i==0 else z,.07,.075,1.59 if i==0 else 2.54,IRON)
		for end:float in [-1.,1.]:
			box(-.16 if i==0 else 0.,.229,z+.72*end,1.01 if i==0 else 1.31,.075,.31,PLATE)
	# A single heavy tarred roll in the narrow cradle and a pair of spare
	# sails on the next one. Bands follow the cloth, not the rack.
	_roll(-.235,.586,0.,.325,2.48,FERN)
	_roll(-.24,.50,2.96,.24,2.4,"#ce7645")
	_roll(.235,.481,3.13,.217,1.93,"#ddbd8a")
	_roll(-.23,.519,5.86,.257,2.39,"#cfa671")
	_roll(.224,.454,5.73,.196,2.15,FERN)
	_canopy(5.86)
	bake()

func _roll(x:float,y:float,z:float,r:float,length:float,tint:String):
	drum(x,y,z,r,length,tint,10).rotation.x=PI/2
	for end:float in [-1.,1.]:
		drum(x,y,z+end*length*.32,r+.011,.073,HEMP if tint==FERN else IRON,10).rotation.x=PI/2
	drum(x,y,z+length*.5,r*.46,.024,OAK,9).rotation.x=PI/2
	drum(x,y,z+length*.5+.015,r*.29,.01,DARK,8).rotation.x=PI/2

# Tensioned along the port rail, slack in the middle. A narrow canvas strip
# darkens the edges and the replacement panel stops at the next seam.
func _canopy(z:float):
	for edge:float in [-1.,1.]:
		var x := edge*.59
		var h := 1.48+edge*.26
		for end:float in [-1.,1.]:
			box(x,h*.5,z+end*1.09,.075,h,.075,OAK)
		box(x,h,z,.074,.09,2.53,IRON)
	var ribs := [-1.22,-1.13,-.82,-.66,-.14,.51,.56,.84,1.13,1.22]
	var sections := [-.66,-.565,-.30,.035,.37,.565,.66]
	var dyes := [FERN,"#914337","#c4a077","#a68466"]
	var fabrics: Array[SurfaceTool] = []
	for dye in dyes:
		var fabric := SurfaceTool.new()
		fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
		fabrics.append(fabric)
	for i in range(1,ribs.size()):
		for j in range(1,sections.size()):
			var hem := i==1 or i==ribs.size()-1 or j==1 or j==sections.size()-1
			var fabric := fabrics[2 if i%2==0 or i==5 else 3]
			if hem:
				fabric = fabrics[0]
			elif i==3 or (i==5 and j==5):
				fabric = fabrics[1]
			for k in [0,1,2,2,1,3]:
				var x: float = sections[j-1+(k%2)]
				var d: float = ribs[i-1+(k>>1)]
				var sag := (.235+.083*cos(5.*d))*(1.-pow(x/.66,2.))
				fabric.add_vertex(Vector3(x,1.596+x*.44-sag,z+d*(1.-.09*(1.-pow(x/.66,2.)))))
	for i in dyes.size():
		fabrics[i].generate_normals()
		var sheet := MeshInstance3D.new()
		sheet.mesh = fabrics[i].commit()
		sheet.material_override = w._mat(dyes[i])
		frame.add_child(sheet)
	beam(Vector3(.594,1.738,z+1.154),Vector3(.515,1.457,z+1.192),.036,HEMP)
	var loop := hoop(Vector3(.515,1.322,z+1.192),.154,.040,HEMP)
	loop.rotation.x=PI/2
	loop.scale.z=1.05
	loop.scale.x=.61

static func beacon(world,p:Vector3):
	var stage: Node3D = world.stage
	world._cyl(stage,p+Vector3.UP*.14,.821,.28,"#766354",10)
	world._cyl(stage,p+Vector3.UP*.34,.72,.14,IRON,10)
	for i in 6:
		var ray := Vector3(cos(i*PI/3.),0,sin(i*PI/3.))
		world._cyl(stage,p+ray*.571+Vector3.UP*.439,.065,.078,HEMP,6)
	var shaft: MeshInstance3D = world._cyl(stage,p+Vector3.UP*.94,.49,1.13,CLAY,10)
	shaft.mesh = shaft.mesh.duplicate()
	shaft.mesh.top_radius = .287
	world._cyl(stage,p+Vector3.UP*1.26,.359,.234,CREAM,10)
	world._cyl(stage,p+Vector3.UP*1.57,.481,.14,IRON,10)
	world._cyl(stage,p+Vector3.UP*1.93,.291,.61,"#ffb133",10)
	world._cyl(stage,p+Vector3.UP*1.96,.299,.19,"#fff0ab",10)
	for side in [-1.,1.]:
		for edge:float in [-1.,1.]:
			world._box(stage,p+Vector3(side*.264,1.93,edge*.264),Vector3(.048,.64,.048),IRON)
	world._cyl(stage,p+Vector3.UP*2.255,.444,.089,IRON,10)
	var top: MeshInstance3D = world._cyl(stage,p+Vector3.UP*2.379,.41,.174,FERN,10)
	top.mesh = top.mesh.duplicate()
	top.mesh.top_radius = .09
