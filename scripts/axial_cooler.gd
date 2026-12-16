extends "res://scripts/workshop.gd"

# Two handed dry coolers straddle the northern road. Keep the rotor well
# below the backs of vehicles on the foreshore, even at the closest stop.
const CU := "#dc7842"
const FAN := "#b1cdca"
const SHELL := "#376780"

func build(world,at: Vector2) -> Node3D:
	var west := at.x<46.
	var side := 1. if west else -1.
	var center := -.305*side
	place(world,at,"IntakeFan" if west else "ExhaustFan",Vector2(3.2,3.2))
	_frame(side)
	_header(side)
	_grille(center)
	bake()
	frame=Node3D.new()
	_blades()
	taper(0,.034,0,.257,.184,.105,PLATE)
	drum(0,.104,0,.133,.068,CU if west else TEAL,10)
	drum(0,.141,0,.063,.044,CREAM,6)
	return bake("Rotor",Vector3(center,.845,0))

func _frame(side:float):
	# A recessed fin pack between two cast skids. The line of the skids
	# marks the whole rectangular obstacle, not the smaller fan opening.
	for s in [-1,1]:
		var x:float=s*1.421
		box(x,.106,0,.266,.204,3.15,IRON)
		for z in [-1.33,1.33]:
			box(x,.35,z,.262,.55,.302,SHELL)
			drum(x,.719,z,.085,.071,ZINC,6)
		box(0,.375,s*1.387,2.73,.489,.073,DARK)
		for n in 14:
			box(-1.21+n*.186,.39,s*1.447,.064,.438,.096,PLATE if n%3 else ZINC)
	box(0,.35,0,2.96,.429,2.75,SHELL)
	box(0,.642,0,3.103,.129,3.041,PLATE)
	for z in [-1.423,1.423]:
		box(-.305*side,.734,z,2.409,.058,.115,ZINC)

func _header(side:float):
	var x:=1.213*side
	box(x,.715,0,.604,.041,2.405,IRON)
	# Three copper tubes turn down into the cold plate at both ends.
	for i in 3:
		var x1:=x+(i-1)*.197
		var z1:=.71+i*.086
		drum(x1,.921,0,.079,2*z1+.053,CU,10).rotation.x=PI*.5
		for s in [-1,1]:
			drum(x1,.874,s*(z1+.053),.081,.18,CU,8).rotation.x=-s*.806
			drum(x1,.786,s*(z1+.103),.079,.146,CU,8)
	for s in [-1,1]:
		box(x,.966,s*.487,.664,.071,.15,SHELL)
		box(x,.758,s*1.071,.564,.067,.129,CREAM if side>0 else "#81c9c9")

func _grille(x:float):
	# Flared throat, recessed rotor, and a sparse concentric safety cage.
	taper(x,.749,0,1.29,1.25,.092,SHELL,24)
	drum(x,.805,0,1.128,.033,"#11242f",24)
	var rim:=hoop(Vector3(x,.863,0),1.17,.175,ZINC)
	rim.mesh.rings=24
	for radius in [.57,.866,1.096]:
		var ring:=hoop(Vector3(x,1.016,0),radius,.038,IRON)
		ring.mesh.rings=24
		ring.mesh.ring_segments=4
	for s in [-1,1]:
		box(x+s*.405,1.033,0,.052,.051,2.112,IRON)
		for end in [-1,1]:
			beam(Vector3(x+s*.405,1.037,end*1.014),Vector3(x+s*.427,.91,end*1.147),.076,IRON)
			drum(x+s*.427,.95,end*1.147,.08,.059,BRASS,6)

func _blades():
	# A swept, twisted blade is wider along its outer edge. Flat triangular
	# faces catch the moving highlights without a texture or another pass.
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)
	for i in 7:
		var angle:=i*TAU/7.
		var a:=Vector3(.13,0,0).rotated(Vector3.UP,angle)
		var b:=Vector3(.14,.044,-.131).rotated(Vector3.UP,angle)
		for j in 4:
			var u:=(j+1)*.25
			var r:=.141+.892*u
			var twist:=angle+.352*u*u
			var c:=Vector3(r,.022*u,0).rotated(Vector3.UP,twist)
			var d:=Vector3(r-.069*u*u,.089,0).rotated(Vector3.UP,twist+.708-.22*u)
			for v in [a,b,c,c,b,d]:
				builder.add_vertex(v)
			a=c
			b=d
	builder.generate_normals()
	var blades:=MeshInstance3D.new()
	frame.add_child(blades)
	blades.mesh=builder.commit()
	blades.material_override=w._mat(FAN)
