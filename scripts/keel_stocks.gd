extends "res://scripts/workshop.gd"

# Nine chocks follow the old stepped collision outline. A stem broken short
# at the north end keeps the boots visible when moving behind the wreck.
const BREADTH := [.065,.78,1.10,1.27,1.41,1.34,1.21,1.05,.88]
const HEIGHT := [.81,1.37,1.50,1.43,1.36,1.32,1.41,1.54,1.58]
const TAR := "#453e39"
const RED := "#944332"
const COPPER := "#bf7640"
const ENAMEL := "#276061"
const IVORY := "#d9c496"
const LARCH := "#b38359"
var sheets := {}

func build(world):
	w = world
	site = MeshInstance3D.new()
	site.name = "KeelStocks"
	site.position = Vector3(7.5,0,-34.5)
	w.stage.add_child(site)
	frame = Node3D.new()
	for i in 9:
		var z := .96*i
		var span := 3.1-absf(i-4)*.26
		w._solid(Vector3(7.5,0,-34.5+z),Vector3(span,0,.96))
		var width := .42 if i%3==1 else .28
		box(0,.037,z,span-.05,.074,width,TAR)
		box(0,.111,z,span-.08,.074,width-.02,"#694931")
		box(0,.284,z,.44,.292,.074,IRON)
		if i in [1,3,6,8]:
			for side in [-1,1]:
				var foot := Vector3(side*(span*.5-.17),.155,z)
				var shoe := Vector3(side*BREADTH[i]*.62,.785,z)
				var p := foot.lerp(shoe,.5)
				var prop := box(p.x,p.y,p.z,.145,foot.distance_to(shoe),.075,OAK)
				prop.quaternion = Quaternion(Vector3.UP,foot.direction_to(shoe))
				box(foot.x,.214,z,.27,.074,.375,PLATE)
	box(0,.506,3.84,.207,.182,7.99,RED)
	box(0,.654,3.84,.154,.118,7.84,OAK)
	for side in [-1,1]:
		_flank(side)
	_stern()
	# Slung seat, broken crosspiece and the remains of a leaning mast.
	box(0,1.245,1.91,2.015,.075,.45,LARCH)
	box(0,1.254,5.76,2.24,.074,.40,OAK)
	box(-.556,.88,3.84,1.17,.075,.29,LARCH).rotation.z=-.297
	box(-.068,.84,4.66,.50,.32,.31,TAR)
	var spar := Vector3(-.48,1.87,4.24)
	var foot := Vector3(-.07,.84,4.65)
	var mast := drum(0,0,0,.127,foot.distance_to(spar),LARCH,8)
	mast.position = foot.lerp(spar,.5)
	mast.quaternion = Quaternion(Vector3.UP,foot.direction_to(spar))
	for t in [.27,.87]:
		var band := drum(0,0,0,.145,.09,IRON,8)
		band.position = foot.lerp(spar,t)
		band.quaternion = mast.quaternion
	var knot := foot.lerp(spar,.87)
	var cleat := Vector3(BREADTH[3],HEIGHT[3],2.88)
	var last := knot
	for i in range(1,6):
		var p := knot.lerp(cleat,.2*i)-Vector3.UP*.42*sin(PI*.2*i)
		beam(last,p,.044,"#bc915b")
		last = p
	for color in sheets:
		var st: SurfaceTool = sheets[color]
		st.generate_normals()
		var plate := MeshInstance3D.new()
		plate.mesh = st.commit()
		plate.material_override = w._mat(color)
		frame.add_child(plate)
	bake()

# Give each strake an inside as well as an outside. Missing plates expose
# the ribs on one flank; the dark lower planks still meet at the keel.
func _sheet(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: String):
	if not sheets.has(color):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		sheets[color] = st
	for p in [a,b,c,a,c,d,a,c,b,a,d,c]:
		sheets[color].add_vertex(p)

func _flank(side: int):
	var prev: Array[Vector3] = []
	for i in 9:
		var z := .96*i
		var x: float = side*BREADTH[i]
		var h: float = HEIGHT[i]
		var rail := Vector3(x,h,z)
		var bilge := Vector3(x*.64,.784,z)
		var points: Array[Vector3] = [Vector3(0,.61,z),bilge,bilge.lerp(rail,.4),bilge.lerp(rail,.82),rail]
		if i>0:
			var exposed := side==-1 and i in [4,5,6]
			var tints := ["#644232" if i%3==0 else OAK,RED,ENAMEL,IVORY]
			for k in (1 if exposed else 4):
				_sheet(prev[k],prev[k+1],points[k+1],points[k],tints[k])
			if not exposed:
				beam(prev[4],rail,.074,"#8e5138" if i==6 else IVORY)
		var knee := bilge-Vector3(side*.042,-.044,0)
		var end := rail.lerp(bilge,.57) if side==-1 and i==4 else rail
		beam(points[0]+Vector3.UP*.04,knee,.074,TAR)
		beam(knee,end,.074,LARCH)
		prev = points

func _stern():
	# The broad transom and worn three-blade screw close the apparent ramp.
	_sheet(Vector3(-.563,.784,7.68),Vector3(.563,.784,7.68),Vector3(.88,1.58,7.68),Vector3(-.88,1.58,7.68),ENAMEL)
	box(0,1.53,7.69,1.75,.116,.13,IVORY)
	box(0,.814,7.685,1.155,.12,.109,RED)
	box(.34,.869,7.825,.107,1.08,.16,IRON)
	box(.398,.58,7.756,.24,.50,.07,RED)
	for side in [-1,1]:
		drum(side*.56,1.28,7.69,.136,.08,IRON,8).rotation.x=PI/2
		drum(side*.56,1.28,7.741,.074,.048,ZINC,8).rotation.x=PI/2
	drum(0,.606,7.89,.107,.446,PLATE,8).rotation.x=PI/2
	for i in 3:
		var angle := i*TAU/3.+.4
		var blade := drum(-sin(angle)*.22,.606+cos(angle)*.22,7.997,.10,.304,COPPER,8)
		blade.rotation.z = angle-.23
		blade.scale.z=.39
	drum(0,.606,8.069,.126,.122,BRASS,8).rotation.x=PI/2
