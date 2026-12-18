extends RefCounted
# Rigid joints from worker.glb. AnimationPlayer still owns the clips and
# every hand/socket track. Retarget on foot only, after it samples the rig.
const TREAD := .137 # ankle to underside of the tread, in model space
const REACH := .224 # half a contact, in world metres
const RECOVER := .23

var actor: Node3D
var hips: Node3D
var chest: Node3D
var head: Node3D
var thighs: Array[Node3D] = []
var knees: Array[Node3D] = []
var boots: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var planted: Array[Vector3] = [Vector3.INF,Vector3.INF]
var previous := Vector3.ZERO
var active := false
var travel := 0.
var step := .76
var rest := RECOVER
var carry := 0.
var glance := 0.
var advancing := false
var jump_stride := false
var jump_bend := 0.
var jump_tremor := 0.
var rejoin := 0.
var resume_from: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]

func bind(worker: Node3D, player: AnimationPlayer) -> void:
	actor = worker
	hips = actor.find_child("Hips",true,false)
	chest = hips.get_node("Body")
	head = chest.get_node("Head")
	for side in ["L","R"]:
		thighs.append(hips.get_node("Hip_"+side))
		knees.append(thighs.back().get_node("Knee_"+side))
		boots.append(knees.back().get_node("Foot_"+side))
		shoulders.append(chest.get_node("Shoulder_"+side))
	player.mixer_applied.connect(_pose)

func sync(dt: float, grounded: bool, shifted: bool, loaded: bool) -> void:
	var delta := actor.position.distance_to(previous)
	previous = actor.position
	advancing = shifted
	active = grounded and (not shifted or delta<.55)
	if not active:
		rest = RECOVER
		glance = 0.
		rejoin = 0.
		carry = float(loaded)
		travel = 0.
		planted.fill(Vector3.INF)
		return
	if dt<=0.:
		return
	if shifted:
		# A second touch can interrupt the short braking step.
		if rest>0. and rest<RECOVER:
			rejoin = .075
			for i in 2:
				resume_from[i] = actor.to_local(boots[i].global_position)
		var stride := clampf(.19+.14*delta/dt,.458,1.)
		if rest>=.13:
			travel = 0.
			step = stride
		elif absf(stride-step)>.02:
			# Stick pressure and carried mass can change halfway through a stride.
			var adapted := move_toward(step,stride,dt*1.9)
			travel *= adapted/step
			step = adapted
		travel += delta
		rest = 0.
	else:
		rest += dt
	rejoin = maxf(0.,rejoin-dt)
	carry = move_toward(carry,float(loaded),dt*8.)
	# Listen, latch, then ease back. The glance alternates on long waits.
	var t := fmod(rest,5.4)
	var side := -1. if fmod(rest,10.8)<5.4 else 1.
	var turn := smoothstep(.77,.99,t)-smoothstep(1.53,1.94,t)
	glance = move_toward(glance,side*turn,dt*7.)

func _pose() -> void:
	if jump_bend>0. and not advancing and not jump_stride:
		var brace := jump_bend/.28
		hips.position = Vector3(jump_tremor,.68-jump_bend,-.038*brace)
		chest.rotation = Vector3(.26*brace,0.,jump_tremor*1.6)
		head.rotation = Vector3(-.14*brace,0.,0.)
		for i in 2:
			shoulders[i].rotation.x = -.35*brace
			_place(i,Vector3(thighs[i].position.x,TREAD,0.),0.)
		return
	if not active:
		# Reduced motion keeps the authored walk and only absorbs impact in the torso.
		if jump_bend>0. and (advancing or jump_stride):
			chest.rotation.x += .40*jump_bend
		return
	var drive := smoothstep(0.,.24,travel)*(1.-smoothstep(.07,RECOVER,rest))
	var cycle := PI*travel/step
	var swing := sin(cycle)*drive
	var piston := smoothstep(.12,.42,fmod(rest,2.7))-smoothstep(.50,1.17,fmod(rest,2.7))
	var brake := drive*sin(PI*minf(1.,rest/.19))
	hips.position = Vector3(.026*glance,lerpf(.68-.022*piston,.617+.02*pow(sin(cycle),2.),drive)-.018*brake,0.)
	chest.rotation = Vector3(-.03+.18*drive+.09*brake,.084*swing+.07*glance,-.045*glance-.029*swing)
	head.rotation = Vector3(.03-.155*drive-.078*absf(glance),.40*glance-.065*swing,.068*glance)
	# Absorb the landing without replacing the planted-to-swing foot targets.
	if jump_bend>0.:
		var brace := jump_bend/.28
		hips.position += Vector3(0.,-jump_bend,-.038*brace)
		chest.rotation.x += .26*brace
		head.rotation.x -= .14*brace
	for i in 2:
		var arm := shoulders[i]
		var counter := swing*(-1. if i==0 else 1.)
		arm.rotation.x = lerpf(-.085+.70*counter-.10*drive,arm.rotation.x,carry)
		_step(i)

func _step(i: int) -> void:
	var lateral := thighs[i].position.x
	var target := Vector3(lateral,TREAD,0.)
	var pitch := 0.
	if rest<RECOVER:
		var d := fposmod(travel+i*step+REACH,2.*step)-REACH
		var stance := d<=REACH
		var delay := .095 if stance else 0.
		var settle := clampf((rest-delay)/.135,0.,1.)
		var span := 2.*(step-REACH)
		var along := -d
		if not stance:
			# Match the ground speed at both ends of the swing.
			# On the first swing the trailing boot starts under the hips.
			var first := i==1 and travel<step-REACH
			if first:
				span *= .5
			var u := (travel if first else d-REACH)/span
			along = lerpf(0. if first else -REACH,REACH,smoothstep(0.,1.,u))-span*u*(1.-u)*(1.-2.*u)
			target.y += .143*sin(PI*u)
			pitch = .31*sin(TAU*u)*sin(PI*u)
		target.z = along/actor.scale.x
		var release := d-REACH
		if not stance and release<.145 and planted[i].is_finite():
			# Carry a turning plant through toe-off instead of snapping sideways.
			var heel := actor.to_local(planted[i])
			heel.y = target.y
			target = heel.lerp(target,smoothstep(0.,.145,release))
		elif stance and planted[i].is_finite():
			var hold := actor.to_local(planted[i])
			if (hold-hips.position-thighs[i].position).length()<.524 and absf(hold.x-lateral)<.197:
				target = hold
			else:
				# A sharp reversal can put the old contact beyond this leg.
				target = hold.lerp(target,.60)
				target.y = TREAD+.071
				stance = false
		if settle>0.:
			var ease := smoothstep(0.,1.,settle)
			target = target.lerp(Vector3(lateral,TREAD,0.),ease)
			target.y += minf(.072,absf(along)*.43)*sin(PI*settle)
			pitch *= 1.-ease
		if stance and settle==0.:
			planted[i] = actor.to_global(target)
		elif release<0. or release>=.145 or settle>0.:
			planted[i] = Vector3.INF
	else:
		planted[i] = actor.to_global(target)
	if rejoin>0.:
		var blend := smoothstep(0.,.075,rejoin)
		var gap := target.distance_to(resume_from[i])
		target = target.lerp(resume_from[i],blend)
		target.y += minf(gap,.18)*blend*(1.-blend)
	_place(i,target,pitch)

# Lose power on braced legs instead of pivoting the actor through the ground.
func shutdown(progress: float) -> void:
	var notice := smoothstep(.02,.17,progress)-smoothstep(.20,.36,progress)
	var settle := smoothstep(.29,.83,progress)
	hips.position = Vector3(0.,.68-.26*settle,-.058*settle)
	chest.rotation = Vector3(-.045*notice+.49*settle,0.,.035*settle)
	head.rotation = Vector3(-.105*notice+.25*settle,.22*notice,0.)
	for i in 2:
		shoulders[i].rotation = Vector3(-.10*notice+.37*settle,0.,(-1. if i==0 else 1.)*.12*settle)
		_place(i,Vector3(thighs[i].position.x,TREAD,0.),0.)

# Two rigid links: do not stretch the chassis or move the gameplay root.
func _place(i: int, target: Vector3, pitch: float) -> void:
	var leg := target-hips.position-thighs[i].position
	var a := knees[i].position.length()
	var b := boots[i].position.length()
	var length := clampf(leg.length(),absf(a-b)+.001,a+b-.001)
	var bend := PI-acos(clampf((a*a+b*b-length*length)/(2.*a*b),-1.,1.))
	var lift := acos(clampf((a*a+length*length-b*b)/(2.*a*length),-1.,1.))
	var forward := -atan2(leg.z,Vector2(leg.x,leg.y).length())
	thighs[i].basis = Basis(Vector3.BACK,atan2(leg.x,-leg.y))*Basis(Vector3.RIGHT,forward-lift)
	knees[i].rotation.x = bend
	boots[i].basis = (thighs[i].basis*knees[i].basis).transposed()*Basis(Vector3.RIGHT,pitch)
