extends "res://scripts/workshop.gd"

# Whitewash and timber above the evaporation terraces. The six old
# triangular sails each curve away from their tensioned leading spar.
const LIME := "#e6ce9e"
const SUN := "#c46042"
const SLATE := "#45576f"
const SAIL_PIN := Vector3(-.35,3.26,1.23)
var sails: MeshInstance3D

func build(world):
	place(world,Vector2(-39.4,-77.65),"SaltWindmill",Vector2(4.,3.))
	var x := SAIL_PIN.x
	box(0,.134,0,4.,.27,3.,OAK)
	for i in 13:
		box(-1.83+i*.305,.278,0,.277,.06,2.96,PINE if i%3 else "#ac7244")
	taper(x,.54,0,1.29,1.16,.52,"#b38661")
	taper(x,1.84,0,1.15,.88,2.13,LIME)
	taper(x,3.191,0,.894,.811,.64,OAK)
	for y in [2.91,3.48]:
		drum(x,y,0,.954,.12,SLATE)
	for i in 12:
		var a := i*TAU/12.
		box(x+.88*cos(a),3.20,.88*sin(a),.073,.46,.092,PINE).rotation.y=-a
	taper(x,3.89,0,1.1,.169,.777,SUN)
	drum(x,4.314,0,.16,.153,BRASS)
	for s in [-1,1]:
		box(x,1.02,s*1.11,.791,1.46,.17,IRON)
		for i in 5:
			box(x+(i-2)*.134,.991,s*1.19,.121,1.341,.091,TEAL)
		box(x,.96,1.241*s,.69,.07,.07,BRASS)
		for a in [-.79,.79]:
			box(x+a,2.22,s*.688,.232,.389,.262,DARK).rotation.y=signf(a)*s*.73
	drum(x,SAIL_PIN.y,.922,.173,.681,IRON).rotation.x=PI*.5
	# Three timber bins of pale crystals on the receiving side.
	for i in 3:
		var z := -.86+i*.73
		box(1.37,.515,z,.912,.398,.699,OAK)
		for k in [-1,1]:
			box(1.37,.743,z+k*.335,1.012,.195,.093,PINE)
			box(1.37+k*.43,.743,z,.105,.195,.71,PINE)
		taper(1.37,.939,z,.414,.106,.431,"#ffeadb",6).scale.z=.76
	bake()
	frame = Node3D.new()
	for i in 6:
		_sail(i)
	drum(0,0,.109,.239,.27,OAK).rotation.x=PI*.5
	drum(0,0,.276,.138,.093,BRASS,8).rotation.x=PI*.5
	sails=bake("Sails",SAIL_PIN)

func _sail(index:int):
	var angle := index*TAU/6.
	var radial := Vector3(cos(angle),sin(angle),0)
	var chord := Vector3(-radial.y,radial.x,0)
	beam(Vector3.ZERO,radial*1.985,.083,OAK)
	beam(radial*1.82,radial*1.616+chord*.65,.044,PINE)
	beam(radial*1.616+chord*.65,radial*.3,.026,CREAM)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_smooth_group(-1)
	for k in 5:
		var a := k*.2
		var b := a+.2
		var inner := radial*.311+Vector3.BACK*.057
		var outer := radial*1.847+Vector3.BACK*.057
		var p := outer+chord*(a*.65)-radial*(a*.226)+Vector3.BACK*(.139*sin(PI*a))
		var q := outer+chord*(b*.65)-radial*(b*.226)+Vector3.BACK*(.139*sin(PI*b))
		for point in [inner,q,p,inner,p,q]:
			cloth.add_vertex(point)
	cloth.generate_normals()
	var panel := MeshInstance3D.new()
	panel.mesh=cloth.commit()
	panel.material_override=w._mat("#ffebc6" if index%2==0 else "#f0d7aa")
	frame.add_child(panel)
	box(radial.x*1.94,radial.y*1.94,0,.111,.111,.111,SUN).rotation.z=angle

func pose(time:float,_active:bool):
	sails.rotation.z=.12+time*.49-.063*sin(1.31*time)
