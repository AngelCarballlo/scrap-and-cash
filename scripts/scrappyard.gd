extends RefCounted

# Models share the world's rounded castings and material cache. Local forward is +Z.
const GOLD := "#ffc052"
const IRON := "#293644"
const STEEL := "#49647d"
const TRIM := "#95a6ad"
const LEATHER := "#87482d"
const GLASS := "#091522"
const ICE := "#61f7ff"
const PORTRAIT_LAYER := 1 << 8
const AMBER := "#ffad29"

var head: Node3D
var arm: Node3D
var faces := {}
var expression := "neutral"
var pose_clock := 0.
var previous_expression := ""
var last_pose_time := 0.
var fans: Array[Node3D] = []

func pivot(parent: Node3D,id: String,at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.name = id
	parent.add_child(joint,true)
	joint.position = at
	return joint

func light(w,p,at,size,color=ICE):
	var part = w._box(p,at,size,color)
	part.material_override = w._mat(color,true)
	return part

func merchant(w,boat):
	var body := pivot(boat,"C01",Vector3(.35,.27,2.7))
	body.rotation.y = PI
	head = pivot(body,"Visor",Vector3(0,1.52,0))
	w._box(head,Vector3.ZERO,Vector3(.60,.44,.49),IRON)
	w._box(head,Vector3(0,0,.24),Vector3(.55,.32,.08),GLASS)
	for id in ["neutral","wary","wry","alert","satisfied"]:
		var face := pivot(head,id,Vector3(0,0,.286))
		faces[id] = face
		face.visible = id=="neutral"
		for side in [-1,1]:
			var height := .117 if id=="alert" else (.046 if id=="satisfied" else .082)
			var slope: float = .34*side if id=="wary" else (-.22*side if id=="satisfied" else 0.)
			var lift := .048 if id=="wry" and side==1 else 0.
			light(w,face,Vector3(.126*side,-.024+lift*.5,0),Vector3(.108,height,.014),AMBER).rotation.z = slope*.58
			light(w,face,Vector3(.126*side,.066+lift,0),Vector3(.153,.023,.013),"#ffd174").rotation.z = slope
	# Chipped brim, a brass cap badge and a patch on the salt-stained shell.
	w._box(head,Vector3(-.25,-.145,.284),Vector3(.094,.026,.014),TRIM).rotation.z = -.16
	w._box(head,Vector3(.205,.221,.40),Vector3(.129,.017,.041),LEATHER)
	w._box(head,Vector3(.0,.30,.335),Vector3(.115,.115,.03),GOLD).rotation.z = PI*.25
	w._cyl(head,Vector3(0,.205,0),.55,.064,GOLD)
	w._cyl(head,Vector3(0,.34,0),.316,.245,GOLD,12)
	w._cyl(head,Vector3(0,.29,0),.326,.105,STEEL,12)
	for k in 6:
		w._box(head,Vector3(.32*sin(k*PI/3),.29,.32*cos(k*PI/3)),Vector3.ONE*.045,TRIM)
	w._box(body,Vector3(0,.94,0),Vector3(.62,.77,.44),STEEL)
	w._cyl(body,Vector3(0,1.29,0),.385,.18,IRON,10)
	w._box(body,Vector3(0,.76,0),Vector3(.69,.105,.49),LEATHER)
	w._box(body,Vector3(0,1,.252),Vector3(.105,.85,.052),LEATHER).rotation.z = -.72
	w._box(body,Vector3(0,1,.29),Vector3(.148,.14,.03),GOLD).rotation.z = -.72
	for s in [-1,1]:
		var shoulder := pivot(body,"Shoulder",Vector3(s*.414,1.16,0))
		if s==1:
			arm = shoulder
		w._box(shoulder,Vector3(0,-.31,0),Vector3(.18,.62,.20),IRON)
		w._box(shoulder,Vector3(0,-.06,0),Vector3(.24,.23,.29),GOLD)
		w._box(shoulder,Vector3(0,-.4,0),Vector3(.21,.23,.24),STEEL)
		w._box(body,Vector3(s*.17,.32,0),Vector3(.22,.55,.24),IRON)
		w._box(body,Vector3(s*.17,.11,.06),Vector3(.28,.2,.4),GOLD)
		w._box(body,Vector3(s*.237,.51,-.08),Vector3(.33,.46,.43),STEEL).rotation.z = s*.19
	w._box(body,Vector3(-.34,.62,.17),Vector3(.27,.29,.19),LEATHER)
	# Keep the ordinary game layer too. The inset camera sees only this rig.
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		mesh.layers |= PORTRAIT_LAYER
	for s in [-1,1]:
		w._cyl(boat,Vector3(s*1.03,1,3.2),.045,1.6,IRON)
		light(w,boat,Vector3(s*1.03,1.49,3.32),Vector3(.18,.26,.18),AMBER)
		for z in [2.8,4.2,5.1]:
			w._cyl(boat,Vector3(s*1.36,.015,z),.245,.14,IRON).rotation.z = PI/2
	w._box(boat,Vector3(0,1.81,3.98),Vector3(2.24,.085,1.78),"#bb5538").rotation.x = .064
	w._cyl(boat,Vector3(-.68,1.23,5.18),.145,1.36,IRON)
	w._cyl(boat,Vector3(-.68,1.88,5.18),.18,.12,TRIM)

func react(y,t: float,listener := Vector3.INF) -> void:
	var dt := clampf(t-last_pose_time,0.,.1)
	last_pose_time = t
	if previous_expression!=expression:
		pose_clock = 0.
		previous_expression = expression
	pose_clock += dt
	var blink := absf(fposmod(t,3.83)-.18)
	for id in faces:
		faces[id].visible = id==expression
		if id==expression:
			faces[id].scale.y = 1. if y.reduced else lerpf(.09,1.,smoothstep(.015,.083,blink))
	var captain := head.get_parent() as Node3D
	var aim := PI
	if listener.is_finite():
		var local: Vector3 = captain.get_parent().to_local(listener)-captain.position
		aim = atan2(local.x,local.z)
	var blend := 1. if y.reduced else 1.-exp(-dt*11.)
	var glance := .22 if expression=="alert" else (-.28 if expression=="wry" else 0.)
	var nod := .19*sin(PI*clampf(pose_clock/.58,0.,1.)) if expression=="satisfied" and not y.reduced else 0.
	captain.rotation.y = lerp_angle(captain.rotation.y,aim,blend)
	head.rotation.y = lerpf(head.rotation.y,glance,blend)
	head.rotation.x = lerpf(head.rotation.x,.15+nod if expression!="alert" else -.06,blend)
	head.rotation.z = lerpf(head.rotation.z,.17 if expression=="wry" else (-.09 if expression=="wary" else 0.),blend)
	arm.rotation.x = lerpf(arm.rotation.x,-1.08 if expression=="satisfied" else (-.47 if expression=="wary" else -.13),blend)
	arm.rotation.z = lerpf(arm.rotation.z,.55 if expression=="satisfied" else .09,blend)

func tuerca(w,dog):
	for mesh in dog.find_children("*","MeshInstance3D",true,false):
		mesh.hide()
	var body = dog.find_child("DogBody",true,false)
	var skull = dog.find_child("DogHead",true,false)
	var tail = dog.find_child("DogTail",true,false)
	w._box(body,Vector3.ZERO,Vector3(.31,.24,.49),IRON)
	w._box(body,Vector3(0,.098,0),Vector3(.32,.107,.38),GOLD)
	w._box(skull,Vector3(0,.077,0),Vector3(.35,.25,.30),GOLD)
	w._box(skull,Vector3(0,.065,.141),Vector3(.34,.155,.06),GLASS)
	w._box(skull,Vector3(0,-.025,.18),Vector3(.22,.11,.205),STEEL)
	w._box(tail,Vector3(0,.074,-.105),Vector3(.062,.065,.255),GOLD).rotation.x=.64
	var lids := pivot(skull,"Lids",Vector3(0,.065,.178))
	for s in [-1,1]:
		light(w,lids,Vector3(.078*s,0,0),Vector3(.063,.064,.017))
		var hinge := pivot(skull,"EarL" if s<0 else "EarR",Vector3(.091*s,.176,0))
		var ear = w._cyl(hinge,Vector3(0,.1,0),.086,.2,GOLD,4)
		ear.mesh = ear.mesh.duplicate()
		ear.mesh.top_radius = .016
		# Dark inner face keeps each ear legible against the gold casing.
		var inset = w._cyl(hinge,Vector3(0,.105,.032),.055,.13,STEEL,4)
		inset.mesh = inset.mesh.duplicate()
		inset.mesh.top_radius = .004
		inset.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.rotation.z = -.18*s
		for prefix in ["Front","Back"]:
			var hip = body.find_child(prefix+("_L" if s<0 else "_R"),true,false)
			w._cyl(hip,Vector3(.041*s,0,0),.091,.118,GOLD,10).rotation.z = PI/2
			w._cyl(hip,Vector3(.106*s,0,0),.05,.022,STEEL,10).rotation.z = PI/2
			w._box(hip,Vector3(0,-.088,0),Vector3(.085,.17,.1),STEEL)
			var pad := pivot(hip,String(hip.name)+"Pad",Vector3(0,-.164,0))
			w._box(pad,Vector3(0,0,.032),Vector3(.122,.075,.16),IRON)

func digger(w,model,turret,grab):
	for s in [-1,1]:
		w._box(model,Vector3(s*.65,.22,0),Vector3(.4,.44,2.22),IRON)
		for k in range(-2,3):
			w._cyl(model,Vector3(s*.86,.22,k*.4),.174,.055,STEEL,10).rotation.z=PI/2
		w._box(grab,Vector3(s*.215,-.21,0),Vector3(.1,.45,.18),GOLD).rotation.z = s*.54
		w._box(grab,Vector3(s*.237,-.54,0),Vector3(.09,.36,.15),IRON).rotation.z = -s*.54
		w._box(turret,Vector3(s*.12,1.43,.77),Vector3(.063,.07,1.43),TRIM)
	w._box(turret,Vector3(0,1.22,-.13),Vector3(.83,.12,.87),GOLD)
	w._box(turret,Vector3(0,.93,-.365),Vector3(.52,.32,.045),"#78adc1")

const Workyard := preload("res://scripts/workyard_art.gd")

func districts(w):
	var base = w.stage
	for side in [-1,1]:
		if side<0:
			var inlet := Vector3(-55.5,0,-8.)
			w._solid(inlet,Vector3(1.95,0,6.1))
			preload("res://scripts/rake_screen.gd").new().build(w,inlet)
		else:
			var bank := Workyard.SILT_BANK
			var at := Vector3(bank.x,0,bank.y)
			w._solid(at,Vector3(Workyard.BANK_SIZE.x,0,Workyard.BANK_SIZE.y))
			Workyard.levee(w,at)
		for z in [-17.,1.]:
			var x: float = 46.+side*5.8
			if z<0.:
				fans.append(preload("res://scripts/axial_cooler.gd").new().build(w,Vector2(x,z)))
				continue
			w._solid(Vector3(x,0,z),Vector3(3.2,0,3.2))
			w._cyl(base,Vector3(x,2.13,z),1.85,4.6,"#ab9581",16)
			for h in [1.,3.8,4.51]:
				w._cyl(base,Vector3(x,h,z),1.94,.18,IRON)
			var fan := pivot(base,"Rotor",Vector3(x,4.63,z))
			fans.append(fan)
			for k in 3:
				w._box(fan,Vector3.ZERO,Vector3(3.46,.08,.23),TRIM).rotation.y=k*PI/3
		var wreck := pivot(base,"Wreck",Vector3(-28+side*10,.01,-41.8))
		wreck.rotation.z = .24*side
		wreck.rotation.y = side*1.26
		w._solid(wreck.position,Vector3(7.5,0,3.25))
		w._box(wreck,Vector3.ZERO,Vector3(3.1,2.4,8.),"#a74934")
		w._box(wreck,Vector3(0,1.2,0),Vector3(3.2,.25,8.),STEEL)
		w._box(wreck,Vector3(0,2.18,-2),Vector3(2.54,1.83,3.8),"#cab498")
		w._cyl(wreck,Vector3(0,3.76,-3),.52,1.9,IRON)
		for k in 6:
			w._cyl(wreck,Vector3(-1.57*side,.6,k*1.3-3),.23,.09,IRON).rotation.z=PI/2

func animate(y,t):
	for fan in fans:
		fan.rotation.y = 0. if y.reduced else t*1.7

func coin(w,p):
	w._cyl(p,Vector3.ZERO,.121,.046,"#e49913",12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1,1]:
		var stamp := Sprite3D.new()
		stamp.texture = preload("res://assets/ui/cash.svg")
		stamp.pixel_size = .0042
		stamp.rotation.x = -s*PI/2
		stamp.position.y = s*.025
		p.add_child(stamp)

func _preview_model(w,parent: SubViewport,i: int) -> Node3D:
	var item := Node3D.new()
	item.name = "A0%d"%(i+1)
	parent.add_child(item)
	w._box(item,Vector3(0,0,-.18),Vector3(.34,.32,.6),GOLD)
	w._box(item,Vector3(0,-.18,-.3),Vector3(.16,.29,.17),IRON)
	w._box(item,Vector3(0,0,.12),Vector3(.4,.36,.13),STEEL)
	for j in 3:
		light(w,item,Vector3(0,.17,-.37+j*.11),Vector3(.19,.035,.047)).name="Rank%d"%j
	if i==0:
		for k in 7:
			var u := k/6.
			var edge = light(w,item,Vector3(.24*u*u,0,.22+.14*k),Vector3(.26-.16*u,.07,.19))
			edge.rotation.y = .53*u
	elif i==1:
		for k in 5:
			w._cyl(item,Vector3(.122*cos(k*TAU/5),.122*sin(k*TAU/5),.52),.055,.78,IRON,8).rotation.x=PI/2
		for z in [.3,.77]:
			w._cyl(item,Vector3(0,0,z),.2,.087,TRIM).rotation.x=PI/2
	else:
		w._box(item,Vector3(0,0,.38),Vector3(.41,.37,.55),GOLD)
		w._cyl(item,Vector3(0,0,.69),.235,.19,IRON).rotation.x=PI/2
		var nose = w._cyl(item,Vector3(0,0,.94),.18,.36,"#ea4028")
		nose.mesh=nose.mesh.duplicate()
		nose.mesh.top_radius=.025
		nose.rotation.x=PI/2
	return item

# Render one small transparent image per row, only when opening the shop.
func preview(w,row: Control,index: int,level: int):
	var view := SubViewport.new()
	view.size = Vector2i(128,128)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	row.add_child(view)
	var sample := _preview_model(w,view,index)
	for k in 3:
		sample.get_node("Rank%d"%k).visible = k<level
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.65
	camera.position = Vector3(3,1.9,.92)
	camera.look_at(Vector3(0,0,.29))
	camera.rotate_object_local(Vector3.FORWARD,-.64)
	var key := DirectionalLight3D.new()
	view.add_child(key)
	key.rotation_degrees = Vector3(-42,58,0)
	key.light_energy = 1.7
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = view.get_texture()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(4,5)
	icon.size = Vector2(62,62)
	row.add_child(icon)

# The press and the shipwreck retain ambient effects, without battery hazards.
var emitters: Array[CPUParticles3D] = []

func atmosphere(w):
	var origins := [Vector3(-2.8,1.55,7),Vector3(-14.65,-.42,-42)]
	var colors := ["#e6c6a9","#8ff2ff"]
	for i in origins.size():
		var puff := CPUParticles3D.new()
		puff.emitting = false
		puff.amount = 10
		puff.lifetime = 1.65
		puff.local_coords = true
		puff.position = origins[i]
		puff.direction = Vector3.UP
		puff.spread = 32
		puff.gravity = Vector3(.38,0,0)
		puff.initial_velocity_min = .32
		puff.initial_velocity_max = 1.12
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		puff.emission_sphere_radius = .44
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		mesh.material = w._mat(colors[i])
		puff.mesh = mesh
		puff.scale_amount_min = .05
		puff.scale_amount_max = .14
		puff.scale_amount_curve = Curve.new()
		puff.scale_amount_curve.add_point(Vector2.ZERO)
		puff.scale_amount_curve.add_point(Vector2(.38,1))
		puff.scale_amount_curve.add_point(Vector2(1,0))
		w.stage.add_child(puff)
		emitters.append(puff)

func weather(y):
	for i in emitters.size():
		var p := emitters[i]
		var active: bool = not y.reduced and not y.indoors and y.phase=="day" and y.position.distance_squared_to(Vector2(p.position.x,p.position.z))<100.
		if i==0:
			active = active and y.process_left>0.
		p.emitting = active
		p.visible = active

# A second camera into the same world keeps the shop portrait on C01's live rig.
func portrait(sheet: Control):
	var view := SubViewport.new()
	view.size = Vector2i(640,316)
	view.world_3d = head.get_world_3d()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	sheet.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.cull_mask = PORTRAIT_LAYER
	var fill := DirectionalLight3D.new()
	fill.light_cull_mask=PORTRAIT_LAYER
	fill.light_energy=1.6
	fill.rotation_degrees=Vector3(-32.,24.,0.)
	view.add_child(fill)
	camera.size = 1.53
	var target := head.global_position-Vector3.UP*.21
	camera.global_position = target+Vector3(.32,.44,1.66)
	camera.look_at(target)
	var image := TextureRect.new()
	image.position = Vector2(35,626)
	image.size = Vector2(320,158)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture = view.get_texture()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(image)
