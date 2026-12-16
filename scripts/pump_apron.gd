extends RefCounted
## The two pavement limits are supplied by the same rectangles as traction.
## No collision, new road, extra hopper or modification of the sea plane.
const Pump := preload("res://scripts/pump_station.gd")
const HOLD := .67
const LENGTH := 2.66
var dial: Node3D
var spokes: Node3D
var pad := ShaderMaterial.new()
var grate: MeshInstance3D
var marks: Array[MeshInstance3D] = []
var last_stage := -1
var pending := false
var shot := 0.
var former := false

func _rect(r:Rect2) -> Vector4:
	var p := r.get_center()
	return Vector4(p.x,p.y,r.size.x*.5,r.size.y*.5)

func build(w) -> void:
	# Leave the wharf as one baked block. Only the handwheel's moving
	# spokes and the original pointer need their own pivots.
	var wharf: Node3D = w.stage.get_node("PumpWharf")
	spokes = w.art.pivot(wharf,"Spokes",Vector3(0,1.72,-3.13))
	for i in 3:
		w._box(spokes,Vector3.ZERO,Vector3(.81,.083,.08),"#df5333").rotation.y=i*PI/3
	w._cyl(spokes,Vector3(.401,.052,0),.059,.089,"#edb554",8)
	dial = w.art.pivot(wharf,"Needle",Vector3(0,2.37,-1.53))
	dial.rotation.x = -.87
	w._box(dial,Vector3(.166,.28,0),Vector3(.43,.055,.058),"#df5333")
	var area := Pump.CROSS.merge(Pump.SPUR).grow(.26)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = area.size
	var plate := MeshInstance3D.new()
	plate.name = "WharfDrainage"
	plate.mesh = floor_mesh
	pad.shader = preload("res://assets/parts/pump_lane.gdshader")
	pad.set_shader_parameter("crossarm",_rect(Pump.CROSS))
	# Extend *inside* the cross arm so the wet bank cannot cut across the elbow.
	pad.set_shader_parameter("spur",_rect(Pump.SPUR.grow_side(SIDE_TOP,Pump.CROSS.size.y*.5)))
	plate.material_override = pad
	plate.position = Vector3(area.get_center().x,.014,area.get_center().y)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.stage.add_child(plate)
	var grates := Node3D.new()
	for i in 2:
		var frame := Node3D.new()
		grates.add_child(frame)
		frame.position = Vector3(-47.39,0.,-7.87) if i==0 else Vector3(-42.6,0.,-3.63)
		frame.rotation.y = PI*.5*i
		w._box(frame,Vector3(0.,.019,0.),Vector3(.51,.008,1.58),"#273b3b")
		for n in 12:
			w._box(frame,Vector3(0.,.026,-.695+.125*n),Vector3(.47,.013,.043),"#647878")
		for side in [-1,1]:
			w._box(frame,Vector3(.232*side,.028,0.),Vector3(.065,.022,1.61),"#80563a")
			w._box(frame,Vector3(0.,.028,.77*side),Vector3(.51,.029,.088),"#cb9447")
	grate = MeshInstance3D.new()
	grate.name = "IntakeGrates"
	grate.mesh = w.batches.bake(grates)
	grates.free()
	w.stage.add_child(grate)
	# Two tell-tale bands on the hopper apron, safely outside the through lane.
	for side in [-1,1]:
		var foot := Vector3(-42.5+1.24*side,.16,-8.34)
		w._box(w.stage,foot,Vector3(.125,.31,.125),"#304647")
		for h in [.238,.304]:
			w._box(w.stage,Vector3(foot.x,h,foot.z),Vector3(.136,.028,.137),"#d99a45")
		marks.append(w._box(w.stage,Vector3(foot.x,.136,foot.z+.062),Vector3(.133,.118,.049),"#93b951"))

func update(w,y,dt:float,movement:Vector2) -> void:
	var still:bool = y.reduced or y.fast_render
	var stable:bool = y.pump_stage==2
	if last_stage!=y.pump_stage:
		pending = last_stage==1 and stable
		last_stage = y.pump_stage
		var highlights := ["#8cc6ac","#a2ece1","#8cd6c1"] if stable else ["#bbc956","#e3ea98","#c0cb62"]
		for i in w.district_effects.spray.size():
			w.district_effects.spray[i].mesh.material.albedo_color = Color(highlights[i])
	if still or y.phase!="day" or w.freight_shot>=0 or w.bridge_following:
		pending = false
		shot = 0.
	if pending and not y.in_pump:
		pending = false
		shot = LENGTH
	if not movement.is_zero_approx():
		shot = 0.
	if shot>0.:
		shot = maxf(0.,shot-dt)
	if former!=cutaway():
		w.snap_camera_next = true
		former = cutaway()
	var pressure := smoothstep(.0,HOLD,LENGTH-shot) if stable else 0.
	var dry := smoothstep(HOLD+.08,LENGTH-.85,LENGTH-shot) if stable else 0.
	spokes.rotation.y = 2.79*pressure
	dial.basis = Basis(Vector3.RIGHT,-.87)*Basis(Vector3.UP,-.54-1.11*pressure)
	for mark in marks:
		mark.position.y = .197-.123*pressure
	w.water.set_shader_parameter("clarifier",pressure)
	w.district_effects.stream_material.set_shader_parameter("clarifier",pressure)
	pad.set_shader_parameter("drained",dry)
	pad.set_shader_parameter("time",0. if still else w.ticker)
	grate.visible = dry>.5

func cutaway() -> bool:
	return shot>0. and shot<LENGTH-HOLD
