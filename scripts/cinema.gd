extends Node3D

const Yard = preload("res://scripts/yard.gd")
const World = preload("res://scripts/world.gd")
const LENGTH = {"voyage":12,"merchant":12,"port":8,"loader":10,"moto":8.0}
var w: World
var y: Yard
var key: String
var t := 0.
var previous := -1.
var lens := Camera3D.new()
var light := OmniLight3D.new()
var sparks: Array[Node3D] = []
var voices: Array[AudioStreamPlayer] = []
var caption: Label

func start(world: World, yard: Yard, id: String, subtitle: Label) -> void:
	w = world
	y = yard
	key = id
	caption = subtitle
	w.stage.add_child(self)
	w.update_yard(y,0.,-1,Vector2.ZERO)
	add_child(lens)
	lens.near = .045
	lens.current = true
	add_child(light)
	light.omni_range = 4.
	light.light_energy = 0.
	for i in 20:
		var chip := w._box(self,Vector3.ZERO,Vector3(.014,.014,.078),"#ffad38")
		chip.material_override = w._mat("#ffbd4a" if i%2 else "#fff6bf",true)
		chip.hide()
		sparks.append(chip)
	advance(0.)

func finish() -> void:
	if key=="merchant":
		w.arms_merchant.position.y = 0.
		w.arms_merchant.rotation.z = 0.
	if key=="port":
		reset_port()
	if key=="moto" and not y.driving:
		y.board_car()
	w.cam.current = true
	w.update_yard(y,0.,-1,Vector2.ZERO)
	hide()
	for voice in voices:
		voice.stop()
	queue_free()

func shot(at: Vector3, offset: Vector3, fov := 43.) -> void:
	var aspect := w.size.x/maxf(1.,w.size.y)
	lens.fov = fov
	lens.position = at+offset*maxf(1.,.72/maxf(.32,aspect))
	lens.look_at(at,Vector3.UP)

func sound(when: float, clip: String, db := -6., pitch := 1.) -> void:
	if previous>=when or t<when or y.muted:
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	voices.append(player)
	player.stream = load("res://assets/foley/yard/"+clip)
	player.volume_db = db
	player.pitch_scale = pitch
	player.play()

func weld(at: Vector3, active: bool) -> void:
	light.position = at
	light.light_color = Color("#99edff")
	light.light_energy = 2.+sin(t*57.) if active and not y.reduced else 0.
	for i in sparks.size():
		var p := sparks[i]
		p.visible = active and not y.reduced
		if p.visible:
			var u := fposmod(t*2.7+.618*i,1.)
			var velocity := Vector3(cos(i*2.4),.6+.17*(i%5),sin(i*2.4))
			p.position = at+velocity*u*.72-Vector3.UP*u*u*.98
			p.look_at(p.position+velocity-Vector3.UP*u*2.72)
			p.scale = Vector3.ONE*(1.-u*.9)

func advance(dt: float) -> bool:
	t += dt
	match key:
		"loader": loader()
		"port": port()
		"merchant": merchant()
		"voyage": voyage()
		"moto": moto()
	var blend := smoothstep(float(LENGTH[key])-1.35,float(LENGTH[key]),t)
	if blend>0. and w.cam.projection==Camera3D.PROJECTION_PERSPECTIVE:
		lens.transform = lens.transform.interpolate_with(w.cam.transform,blend)
		lens.fov = lerpf(lens.fov,w.cam.fov,blend)
	previous = t
	return t>=LENGTH[key]

func moto() -> void:
	var bike := w.drive_van
	var hub := bike.to_global(Vector3(.23,.48,.06))
	var lamp := w.van_lights.global_position
	sound(.25,"wrench.wav")
	sound(1.7,"weld.wav")
	sound(2.85,"weld.wav",-8.,1.2)
	sound(4.1,"switch.wav")
	sound(4.7,"bike.ogg",-10.)
	sound(6.1,"board.wav")
	w.van_broken.visible = t<3.8
	w.van_body.material_override = w._mat("#8a7563" if t<3.8 else "#ed612b")
	w.van_lights.visible = t>=4.1
	weld(hub,t>1.7 and t<3.8)
	if t<6.1:
		var mount := smoothstep(5.45,6.1,t)
		var lean := smoothstep(.45,1.65,t)*(1.-smoothstep(3.6,4.6,t))
		w.worker.position = bike.to_global(Vector3(1.02*(1.-mount),.03+.26*mount+.42*sin(mount*PI),-.04))
		w.worker.rotation.y = bike.rotation.y-PI*.5*(1.-mount)
		w.worker.rotation.x = lean*(.42+.045*sin(t*12.))
	elif not y.driving:
		y.board_car()
		w.seat_time = .24
		w.snap_camera_next = true
		w.update_yard(y,0.,-1,Vector2.ZERO)
	if t>=4.1:
		light.position = lamp+bike.basis.z*.26
		light.light_color = Color("#ffde8a")
		light.light_energy = smoothstep(4.1,4.4,t)
		if not y.reduced:
			w.van_chassis.position.y = .012*sin(t*43.)
	if t<1.6:
		shot(hub,bike.basis*Vector3(1.5,.36,1.65-.68*t))
	elif t<3.9:
		shot(hub,bike.basis*Vector3(.3,.15+.09*t,1.22))
	elif t<5.35:
		shot(lamp,bike.basis*Vector3(.58,.14,1.15+.32*(t-4.)))
	else:
		shot(bike.position+Vector3.UP*.89,bike.basis*Vector3(3.2,1.2,6.-t))

func loader() -> void:
	var rig := w.loader_root
	var roof := rig.to_global(Vector3(0,1.96,-.38))
	var joint := rig.to_global(Vector3(.57,.61,.52))
	sound(.35,"wrench.wav")
	sound(1.3,"weld.wav")
	sound(3.1,"hatch.wav")
	sound(4.2,"charge.wav")
	sound(5.8,"loader.ogg",-9.)
	sound(6.7,"winch.wav")
	sound(8.35,"land.wav")
	weld(joint,t>1.3 and t<2.8)
	var power := smoothstep(4.2,5.6,t)
	w.loader_gauge.scale.x = .015+.985*power
	w.loader_gauge.material_override = w._mat("#69efab",true)
	if t>3.:
		light.position = roof+Vector3.UP*.35
		light.light_color = Color("#58ffbb")
		light.light_energy = power*(1.-smoothstep(5.6,6.6,t))
	if t<3.:
		shot(joint,rig.basis*Vector3(3.6-.81*t,.58,1.36))
	elif t<5.8:
		shot(roof,rig.basis*Vector3(1.5-.3*(t-3.),1.18,1.43))
	else:
		var lift := smoothstep(6.45,7.56,t)*(1.-smoothstep(7.7,8.4,t))
		w.bucket.position.y = .16+lift*.69
		w.bucket.rotation.x = -.3*lift
		w._align_pistons()
		shot(rig.position+Vector3.UP,rig.basis*Vector3(3.7,1.+.47*(t-6.),3.8))

func port() -> void:
	var dock := w.arms_dock
	var beam := dock.to_global(Vector3(0,.84,.84))
	w.arms_broken.visible = t<1.6
	for i in 7:
		var plank := dock.get_child(i) as Node3D
		var settle := smoothstep(1.35+.37*i,1.94+.37*i,t)
		plank.position.y = .01+(.6+.13*i)*(1.-settle)
		plank.rotation.x = (1.-settle)*.68
		sound(1.92+.37*i,"girder.wav",-10.,.87+.05*i)
	sound(.35,"break.wav")
	sound(4.5,"weld.wav")
	sound(6.1,"beacon.wav")
	weld(beam+dock.basis.x*(t-5.1),t>4.5 and t<5.8)
	if t<1.35:
		shot(beam-Vector3.UP*.5,dock.basis*Vector3(1.9,1.23,1.48))
	elif t<4.4:
		shot(dock.to_global(Vector3(0,.25,1.7)),dock.basis*Vector3(3.2,3.8,3.-t))
	else:
		shot(beam,dock.basis*Vector3(3.,1.+.54*(t-4.),3.8))

func reset_port() -> void:
	for i in 7:
		var plank := w.arms_dock.get_child(i) as Node3D
		plank.position.y = .01
		plank.rotation.x = 0.

func merchant() -> void:
	var dock := w.arms_dock
	var vessel := w.arms_merchant
	var run := 1.-smoothstep(0.,8.5,t)
	vessel.position.z = 9.*run
	vessel.position.y = .054*sin(t*2.7)
	vessel.rotation.z = .034*sin(t*1.91)
	var bow := vessel.to_global(Vector3(0,.35,2.1))
	var skipper := vessel.to_global(Vector3(0,.9,3.8))
	sound(.1,"boat.ogg",-13.,.84)
	sound(.8,"beacon.wav",-6.,.74)
	sound(4.4,"splash.wav")
	sound(8.35,"hatch.wav")
	sound(9.2,"radio.wav")
	light.position = skipper+dock.basis*Vector3(.4,.6,-1.)
	light.light_color = Color("#ffc476")
	light.light_energy = smoothstep(5.,7.,t)*1.6
	if t<4.:
		shot(bow.lerp(skipper,.55),dock.basis*Vector3(-3.1,1.3,-7.+.6*t))
	elif t<8.5:
		shot(bow,dock.basis*Vector3(3.9,.61+.33*(t-4.),-1.6))
	else:
		shot(skipper,dock.basis*Vector3(-1.3,.77,-3.6+.26*(t-8.5)))
		caption.text = "El contrabandista aguarda en el puerto."

func voyage() -> void:
	var model: Node3D = w.recovery_models["V03"][0]
	var bow := model.to_global(Vector3(0,.92,1.1))
	model.rotation.z = .047*sin(t*2.6)
	model.rotation.x = .024*sin(t*2.38)-.046
	model.position.y = -.71+.055*sin(t*2.1)
	w.salvage_boat._drift(w.ticker+t)
	sound(.1,"boat.ogg",-8.)
	sound(1.7,"splash.wav")
	sound(4.5,"winch.wav")
	sound(7.6,"beacon.wav",-8.,.84)
	var deck := model.position+Vector3.UP
	if t<3.4:
		shot(bow,model.basis*Vector3(2.5,.57,2.7-.58*t))
	elif t<7.6:
		shot(deck,model.basis*Vector3(5.2,1.8+.41*(t-3.),3.8-1.6*(t-3.)))
	else:
		shot(deck+model.basis.z*(t-7.6),model.basis*Vector3(1.,4.+1.8*(t-7.6),-7.))
		caption.text = "Primer viaje · Aguas del desguace"
