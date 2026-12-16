extends RefCounted

const Arch := preload("res://scripts/archipelago.gd")
const RUST := "#aa5035"
const IRON := "#293e49"
const SALT := "#e6ce9d"
const MOSS := "#477668"
const BRASS := "#db933e"
var w
var hull := Node3D.new()

func plate(p:Vector3, size:Vector3, tint:String):
	return w._box(hull,p,size,tint)

func pipe(p:Vector3, radius:float, height:float, tint:String):
	return w._cyl(hull,p,radius,height,tint,12)

func spar(a:Vector3,b:Vector3,r:float,tint:String):
	var post = pipe((a+b)*.5,r,a.distance_to(b),tint)
	post.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func build(world):
	w = world
	# Rib stations from stern to bow. Narrow the waterline toward the stem.
	var widths := [1.01,1.42,1.56,1.6,1.6,1.6,1.6,1.58,1.52,1.37,1.12,.73,.11]
	for i in 12:
		var x := i-5.5
		var beam: float = (widths[i]+widths[i+1])*.5
		var taper: float = widths[i+1]-widths[i]
		var deck := .48 + maxf(0,x-3)*.18
		plate(Vector3(x,deck-.11,0),Vector3(.998,.18,beam*1.94),"#775540")
		for side in [-1,1]:
			var edge := Vector3(x,deck,side*beam)
			var length := sqrt(1.+taper*taper)-.012
			var turn := -atan(taper*side)
			# Meet at each seam instead of overlapping coplanar rust/paint faces.
			for band in [[-1.495,1.11,MOSS],[-.6125,.655,RUST if i%3 else "#87412f"],[-.1715,.227,IRON],[.0015,.119,SALT]]:
				plate(edge+Vector3.UP*band[0],Vector3(length,band[1],.15),band[2]).rotation.y=turn
			if i in [3,4,8] and side==1:
				continue
			var a := Vector3(x-.5,deck,side*widths[i])
			var b := Vector3(x+.5,deck,side*widths[i+1])
			spar(a,a+Vector3.UP*.43,.034,IRON)
			spar(a+Vector3.UP*.41,b+Vector3.UP*.41,.032,SALT)
			if i<10:
				pipe(edge+Vector3(0,-.5,side*.09),.13,.09,BRASS).rotation.x=PI/2
				pipe(edge+Vector3(0,-.5,side*.15),.087,.04,IRON).rotation.x=PI/2
			if i%2==0:
				plate(edge+Vector3(.32,-.57,side*.087),Vector3(.09,.87,.04),"#793c31").rotation.y=turn
	plate(Vector3(-6,-.52,0),Vector3(.13,2.1,2.02),RUST)
	plate(Vector3(6,-.04,0),Vector3(.15,2.12,.25),IRON)
	# Bridge, wraparound glazing, emergency floats and striped funnel.
	plate(Vector3(-1.6,1.09,0),Vector3(3.2,1.26,2.27),"#b9aa89")
	plate(Vector3(-1.6,1.73,0),Vector3(3.45,.16,2.65),IRON)
	plate(Vector3(-.84,2.19,0),Vector3(1.83,.89,2.21),SALT)
	plate(Vector3(-.84,2.7,0),Vector3(2.16,.16,2.57),MOSS)
	for k in 4:
		plate(Vector3(.09,2.25,k*.51-.765),Vector3(.06,.53,.42),IRON)
	for s in [-1,1]:
		for j in 3:
			plate(Vector3(-1.42+j*.56,2.24,s*1.11),Vector3(.46,.51,.06),IRON)
			plate(Vector3(-2.78+j*.57,1.28,s*1.14),Vector3(.43,.34,.06),MOSS)
		for j in 12:
			var a := TAU*j/12.
			plate(Vector3(-.61+.31*cos(a),1.1+.31*sin(a),s*1.2),Vector3(.13,.185,.12),SALT if j%3==0 else "#f36c31").rotation.z=a
	for ring in [[2.34,.47,1.26,RUST],[2.67,.48,.23,SALT],[3,.51,.31,IRON],[3.16,.39,.03,"#141f26"]]:
		pipe(Vector3(-2.5,ring[0],0),ring[1],ring[2],ring[3])
	# Flooded hold, broken derrick and rigging.
	plate(Vector3(2.34,.5,0),Vector3(2.92,.1,1.98),"#152934")
	for s in [-1,1]:
		plate(Vector3(2.34,.63,s*.99),Vector3(3,.31,.14),RUST)
		for j in 4:
			plate(Vector3(1.15+j*.69,.75,s*.82),Vector3(.11,.18,.58),IRON).rotation.x=s*.38
	var top := Vector3(3.55,4.59,-.34)
	spar(Vector3(4.29,.62,0),top,.094,BRASS)
	spar(Vector3(3.71,3.8,-1.34),Vector3(3.71,3.8,1.05),.063,IRON)
	for s in [-1,1]:
		spar(top,Vector3(1.2,.72,s*1.15),.021,IRON)
		spar(top,Vector3(5.58,.95,s*.49),.021,IRON)
	spar(Vector3(4.23,1,.0),Vector3(2.36,2.28,1.66),.091,BRASS)
	spar(top,Vector3(2.36,2.28,1.66),.025,IRON)
	spar(Vector3(2.36,2.28,1.66),Vector3(2.36,-.5,1.66),.024,IRON)
	for j in 6:
		plate(Vector3(4.98,1.02-j*.18,1.14+j*.09),Vector3(.16,.23,.09),IRON).rotation.y=(j%2)*PI/2
	# A pair of partly submerged cargo crates and a snapped radio aerial.
	for j in 2:
		var at := Vector3(-4.14-j*.87,.93,-.33+j*.5)
		plate(at,Vector3(.81,.85,1.31),MOSS if j else RUST)
		for k in 5:
			plate(at+Vector3(0,.44,k*.25-.5),Vector3(.8,.055,.062),IRON)
		for side in [-1,1]:
			plate(at+Vector3(side*.31,0,0),Vector3(.055,.91,1.35),BRASS)
	spar(Vector3(-.92,2.77,0),Vector3(-1.18,3.98,0),.049,IRON)
	spar(Vector3(-1.18,3.98,0),Vector3(-1.96,3.65,0),.036,RUST)
	spar(Vector3(-1.07,3.52,-.65),Vector3(-1.07,3.52,.65),.038,SALT)
	var wreck := MeshInstance3D.new()
	wreck.name = "SunkenFreighter"
	wreck.mesh = w.batches.bake(hull)
	hull.free()
	var p := Arch.WRECK.get_center()
	wreck.position = Vector3(p.x,-1.03,p.y)
	wreck.rotation = Vector3(.31,0,.138)
	w.stage.add_child(wreck)
