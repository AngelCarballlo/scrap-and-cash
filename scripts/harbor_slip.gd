extends "res://scripts/workshop.gd"

# A guard slip, not a berth. The road ends at the original shoreline;
# steel runners descend under the same opaque sea as every other dock.
const BANK_Z := 19.96
const OXIDE := "#92442e"
const PAINT := "#c56535"

func build(world, parent: Node3D, x: float) -> Node3D:
	w=world
	site=MeshInstance3D.new()
	site.name="SouthMarineRamp"
	site.position=Vector3(x,0.,BANK_Z)
	parent.add_child(site)
	frame=Node3D.new()
	# The threshold is flush: wheels and boots never stand on a board in air.
	box(0.,-.041,-.34,2.77,.111,.76,PLATE)
	box(0.,.019,-.046,2.72,.035,.157,DARK)
	for n in 9:
		box((n-4)*.305,.04,-.048,.153,.013,.149,BRASS)
	for s: int in [-1,1]:
		box(s*.75,.018,-.422,.58,.021,.5,IRON)
		for j in 4:
			box(s*.75,.035,-.603+j*.115,.54,.017,.041,ZINC)
	# Each runner breaks over its own bank. At this bend the port side is
	# 67 cm farther into the sea; a shared hinge would cut through dirt.
	var base:=frame
	for s: int in [-1,1]:
		var z:=.86 if s<0 else .19
		var a:=s*1.28
		box(a,-.307,z,.268,1.02,.291,IRON)
		box(a,.169,z,.298,.092,.331,PAINT)
		drum(a,.303,z,.106,.21,PLATE,8)
		drum(a,.413,z,.152,.064,BRASS,8)
		box(s*1.03,-.038,z*.5,.21,.168,z+.09,OXIDE)
		box(s*1.03,.057,z*.5,.09,.028,z+.1,ZINC)
		frame=Node3D.new()
		base.add_child(frame)
		frame.position.z=z
		frame.rotation.x=.469 if s<0 else .366
		box(s*1.03,-.126,1.24,.177,.27,2.52,OXIDE)
		box(s*1.03,.012,1.24,.231,.065,2.54,PAINT)
		box(s*1.03,.05,1.24,.074,.036,2.55,ZINC)
		for r in [.06,1.04,1.81]:
			box(s*1.03,.056,r,.25,.044,.094,IRON)
		# The centre is open to the tide. No model under the sea floor.
		for i in (3 if s<0 else 4):
			var t:=.235+i*.414
			drum(s*.64,-.117,t,.102,.574,PLATE if i<2 else TEAL,10).rotation.z=PI*.5
			drum(s*.361,-.117,t,.118,.074,BRASS if i==0 else IRON,8).rotation.z=PI*.5
		frame=base
	# Surface floats still mark the approach without looking like gold pickups.
	for marker in [Vector2(-1.5,3.76),Vector2(1.5,3.76),Vector2(-1.4,5.94),Vector2(1.47,5.94)]:
		drum(marker.x,-.565,marker.y,.126,.163,DARK,8)
		drum(marker.x,-.481,marker.y,.117,.047,TEAL,8)
		drum(marker.x,-.448,marker.y,.069,.02,PLATE,8)
	return bake()
