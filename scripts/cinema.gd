extends Node3D

const Yard = preload("res://scripts/yard.gd")
const World = preload("res://scripts/world.gd")
const LENGTH = {"build_ramp":6,"build_expansion":6,"build_robotics":6,"build_foundry":6,"build_warehouse":6,"biome_4":6,"biome_3":6,"biome_2":6,"biome_1":6,"biome_0":6,"drain":12,"grid":15,"boss_king":10,"boss_spider":10,"boss_hammer":10,"first_watch":12,"intro":96,"coin":15,"voyage":12,"merchant":12,"port":8,"loader":10,"moto":8.0}
var w: World
var y: Yard
var key: String
var t := 0.
var previous := -1.
var lens := Camera3D.new()
var light := OmniLight3D.new()
var sparks: Array[Node3D] = []
var soundtrack := preload("res://scripts/cinema_audio.gd").new()
var caption: Label
var fade := ColorRect.new()
var rim := OmniLight3D.new()
var environment: Environment

func pause_audio(paused: bool) -> void:
	soundtrack.pause(paused)

func grade() -> void:
	environment = w.env.duplicate() as Environment
	lens.environment = environment
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.055
	environment.adjustment_saturation = 1.065
	environment.adjustment_brightness = 1.015
	environment.fog_enabled = true
	environment.fog_light_color = Color("#7593aa") if y.phase=="day" else Color("#374261")
	environment.fog_density = .006 if key.begins_with("biome") else .0025
	environment.fog_sky_affect = .25
	add_child(rim)
	rim.omni_range = 5.
	rim.light_color = Color("#ffce89") if y.phase=="day" else Color("#96caff")
	rim.light_energy = .84
	fade.color = Color("#0a141c")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.get_parent().add_child(fade)
	caption.get_parent().move_child(fade,0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func start(world: World, yard: Yard, id: String, subtitle: Label) -> void:
	w = world
	y = yard
	key = id
	caption = subtitle
	w.stage.add_child(self)
	w.update_yard(y,0.,-1,Vector2.ZERO)
	for marker in w.stations.values():
		marker.hide()
	if key in ["moto","loader","intro","coin"]:
		for pile in w.site_visuals:
			if is_instance_valid(pile):
				pile.hide()
	add_child(lens)
	lens.near = .045
	lens.current = true
	grade()
	add_child(light)
	light.omni_range = 4.
	light.light_energy = 0.
	for i in 20:
		var chip := w._box(self,Vector3.ZERO,Vector3(.014,.014,.078),"#ffad38")
		chip.material_override = w._mat("#ffbd4a" if i%2 else "#fff6bf",true)
		chip.hide()
		sparks.append(chip)
	soundtrack.start(self)
	advance(0.)

func finish() -> void:
	if boss:
		boss.position = boss_start
	if construction_id!="":
		if construction_id in ["foundry","robotics"]:
			w.civic_view.additions[construction_id].reset_cycle()
		var ruin = w.civic_view.ruins[construction_id]
		ruin.show_state(w.civic_view.additions[construction_id],true,false,0.)
	if key=="drain":
		w.pump_apron.pending = false
		w.pump_apron.shot = 0.
		w.snap_camera_next = true
	if key=="grid":
		w.siding.remaining = 0.
		w.siding.reveal = -1
		w.snap_camera_next = true
	if key=="first_watch":
		w.night_view.story = -1.
		y.watch.told = true
	if key=="intro":
		w.gait.head.transform = head_rest
		w.sun.light_energy = sunlight
		w.env.background_color = sky
	if key=="merchant":
		w.art.head.rotation.y = 0.
		w.art.arm.rotation.z = 0.
		w.arms_merchant.position.y = 0.
		w.arms_merchant.rotation.z = 0.
	if key=="port":
		reset_port()
	if torch and not w.bike_seated:
		w.mover.play("idle")
		w.mover.seek(0.,true)
		w.anim = ""
	if key=="moto" and not y.driving:
		y.board_car()
	soundtrack.stop()
	w.cam.current = true
	w.snap_camera_next = true
	w.update_yard(y,0.,-1,Vector2.ZERO)
	hide()
	queue_free()

func travel(start_time: float, end_time: float) -> float:
	return smoothstep(start_time,end_time,t)

func shot(at: Vector3, offset: Vector3, fov := 43.) -> void:
	var aspect := w.size.x/maxf(1.,w.size.y)
	lens.fov = fov
	rim.position = at+Vector3.UP*2.15-offset.normalized()*1.35
	# Back up in portrait without driving low-angle shots through the ground.
	var framing := maxf(1.,.72/maxf(.32,aspect))
	lens.position = at+offset*framing
	if offset.y<0.:
		lens.position.y = maxf(.28,at.y+offset.y)
	lens.look_at(at,Vector3.UP)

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
	w.water.set_shader_parameter("tide",w.ticker+t)
	if key!="first_watch":
		w.island.herbs.wind(w.ticker+t)
	match key:
		"loader": loader()
		"port": port()
		"merchant": merchant()
		"voyage": voyage()
		"coin": coin()
		"intro": intro()
		"first_watch": first_watch()
		"boss_hammer": boss_hammer()
		"boss_spider": boss_spider()
		"boss_king": boss_king()
		"grid": grid()
		"drain": drain()
		"biome_0": biome_0()
		"biome_1": biome_1()
		"biome_2": biome_2()
		"biome_3": biome_3()
		"biome_4": biome_4()
		"build_warehouse": build_warehouse()
		"build_foundry": build_foundry()
		"build_robotics": build_robotics()
		"build_expansion": build_expansion()
		"build_ramp": build_ramp()
		"moto": moto()
	var blend := smoothstep(float(LENGTH[key])-1.35,float(LENGTH[key]),t)
	soundtrack.mix(self,t,LENGTH[key])
	previous = t
	var distant := key.begins_with("biome_") or lens.position.distance_to(w.cam.position)>15.
	var cut := distant or key in ["merchant","port","loader","voyage"] or w.cam.projection!=Camera3D.PROJECTION_PERSPECTIVE
	fade.color.a = maxf(1.-smoothstep(0.,.32,t),smoothstep(.15,.5,blend)*(1.-smoothstep(.5,.91,blend)) if cut else 0.)
	if cut and blend>=.5:
		w.cam.current = true
		caption.modulate.a = 0.
	# Long return paths would fly through the ground and intervening buildings.
	if blend>0. and not cut:
		lens.transform = lens.transform.interpolate_with(w.cam.transform,blend)
		lens.fov = lerpf(lens.fov,w.cam.fov,blend)
	return t>=LENGTH[key]

var torch: Node3D
var visor: Node3D
var torso: Node3D
var roof_cell: Node3D

func service(rig: Node3D, seam: Vector3, start_time: float, stop_time: float, distance: float) -> void:
	if not torch:
		visor = w.worker.find_child("Head",true,false)
		torso = w.worker.find_child("Body",true,false)
		w.mover.play("idle")
		w.mover.seek(0.,true)
		w.mover.pause()
		torch = w.art.pivot(self,"Torch",Vector3.ZERO)
		w._box(torch,Vector3(0,0,-.12),Vector3(.11,.12,.24),"#f3a03e")
		w._box(torch,Vector3(0,-.08,-.06),Vector3(.08,.14,.12),"#283843")
		w._cyl(torch,Vector3(0,0,-.31),.042,.17,"#9ebec5",10).rotation.x = PI/2
		w._cyl(torch,Vector3(0,0,-.41),.025,.07,"#4bd6fe",8).rotation.x = PI/2
	var reach := smoothstep(start_time-1.,start_time,t)*(1.-smoothstep(stop_time,stop_time+.75,t))
	var working := t>=start_time and t<stop_time
	var target := seam+rig.basis.z*.108*sin(5.*t)
	w.boot_shadow.hide()
	w.worker.position = rig.to_global(Vector3(distance,.03,rig.to_local(seam).z-.12))
	w.worker.rotation.y = rig.rotation.y-PI*.5
	torso.rotation.x = reach*(.45+.03*sin(t*9.))
	visor.rotation.x = .18*reach+.055*sin(t*3.)
	for i in 2:
		var arm := w.riding_arms[i]
		var elbow := w.riding_elbows[i]
		arm.rotation.x = -reach*(.82 if i==0 else .31)
		elbow.rotation.x = -reach*(.26 if i==0 else .49)
	var grip := w.riding_hands[0].global_position
	torch.position = grip
	torch.look_at(target,Vector3.UP)
	torch.scale.z = clampf(grip.distance_to(target)/.445,.75,1.66)
	torch.visible = t<stop_time+.6
	weld(torch.to_global(Vector3(0,0,-.445)),working)

func moto() -> void:
	var bike := w.drive_van
	var hub := bike.to_global(Vector3(.23,.48,.06))
	var lamp := w.van_lights.global_position
	w.boot_shadow.hide()
	w.van_broken.visible = t<3.8
	w.van_body.material_override = w._mat("#8a7563" if t<3.8 else "#ed612b")
	w.van_lights.visible = t>=4.1

	if t<6.1:
		var mount := smoothstep(5.45,6.1,t)
		service(bike,hub,1.7,3.8,1.02)
		w.worker.position = bike.to_global(Vector3(1.02*(1.-mount),.03+.26*mount+.42*sin(mount*PI),-.04))
		w.worker.rotation.y = bike.rotation.y-PI*.5*(1.-mount)
		visor.rotation.x = lerpf(visor.rotation.x,-.14,mount)
		torso.rotation.x += .2*mount
	elif not y.driving:
		y.board_car()
		w.seat_time = .24
		w.snap_camera_next = true
		w.update_yard(y,0.,-1,Vector2.ZERO)
		for pile in w.site_visuals:
			if is_instance_valid(pile):
				pile.hide()
	if t>=4.1:
		light.position = lamp+bike.basis.z*.26
		light.light_color = Color("#ffde8a")
		light.light_energy = smoothstep(4.1,4.4,t)
		if not y.reduced:
			w.van_chassis.position.y = .012*sin(t*43.)*travel(4.7,4.93)-.047*exp(-7.*absf(t-6.1))
	if t<1.6:
		shot(hub,bike.basis*Vector3(-2.5,1.16,2.75-.88*travel(0.,1.6)))
	elif t<3.9:
		shot(hub.lerp(torch.position,.42)+Vector3.UP*.18,bike.basis*Vector3(.43,1.18+.04*t,3.04-.14*(t-1.6)))
	elif t<5.35:
		shot(lamp,bike.basis*Vector3(-.69,.55,2.2+.52*travel(4.1,5.35)))
	else:
		var sweep := travel(5.35,7.65)
		shot(bike.position+Vector3.UP*(.89+.14*sin(sweep*PI)),bike.basis*Vector3(3.7,1.56-.7*sweep,.85-2.85*sweep))

func loader() -> void:
	var rig := w.loader_root
	var roof := rig.to_global(Vector3(0,1.96,-.38))
	var joint := rig.to_global(Vector3(.57,.61,.52))
	if t<3.1:
		service(rig,joint,1.3,2.8,1.34)
	else:
		if torch:
			torch.hide()
	if not roof_cell:
		roof_cell = w.art.pivot(self,"PowerCartridge",roof)
		roof_cell.basis = rig.basis
		w._box(roof_cell,Vector3.ZERO,Vector3(.72,.23,.33),"#253d4d")
		for side in [-1,1]:
			w._box(roof_cell,Vector3(side*.32,0,0),Vector3(.094,.27,.39),"#ff9b38")
		for i in 5:
			w._box(roof_cell,Vector3((i-2)*.106,.12,0),Vector3(.079,.024,.22),"#69efab").material_override = w._mat("#69efab",true)
	roof_cell.visible = t>=3. and t<4.4
	roof_cell.position = roof+Vector3.UP*(.83-1.0*smoothstep(3.1,4.4,t))
	if t>=3.1:
		var step := travel(3.45,5.25)
		w.worker.position = rig.to_global(Vector3(1.34+.08*step,.03+.035*absf(sin(step*TAU)),.4+.6*step))
		torso.rotation.x = .18*(1.-step)
		w.riding_arms[0].rotation.x = -.35*(1.-step)
	if t>=5.8:
		visor.rotation.x = -.3+.15*sin(t*3.)
		w.riding_arms[1].rotation.x = -1.96*smoothstep(6.,7.,t)*(1.-smoothstep(7.7,8.35,t))
	var power := smoothstep(4.2,5.6,t)
	w.loader_gauge.scale.x = .015+.985*power
	w.loader_gauge.material_override = w._mat("#69efab",true)
	if t>3.:
		light.position = roof+Vector3.UP*.35
		light.light_color = Color("#58ffbb")
		light.light_energy = power*(1.-smoothstep(5.6,6.6,t))
	if t<3.:
		shot(joint+Vector3.UP*.29,rig.basis*Vector3(1.7-.41*t,.84,3.1))
	elif t<5.8:
		shot(roof,rig.basis*Vector3(1.5-.85*travel(3.,5.8),1.18,1.43))
	else:
		var lift := smoothstep(6.45,7.56,t)*(1.-smoothstep(7.7,8.4,t))
		w.bucket.position.y = .16+lift*.69+.046*exp(-7.*absf(t-8.42))
		w.bucket.rotation.x = -.3*lift
		w._align_pistons()
		if w.size.x>=maxf(1.,w.size.y):
			var bucket := w.bucket.global_position
			var follow := travel(6.45,7.6)-travel(8.35,9.7)
			shot((rig.position+Vector3.UP).lerp(bucket,.34*follow),rig.basis*Vector3(3.7,1.+1.8*travel(6.,9.4),3.8))
			return
		# Frame the worker and bucket as a pair, not the vehicle pivot behind them.
		var follow := 0. if y.reduced else travel(6.45,7.6)-travel(8.35,9.7)
		var rise := .5 if y.reduced else travel(6.,9.4)
		var at := rig.to_global(Vector3(.29,.97+.10*follow,.80+.10*follow))
		var aspect := w.size.x/maxf(1.,w.size.y)
		var room := 1.+.12*(1.-smoothstep(.72,1.05,aspect))
		shot(at,rig.basis*Vector3(3.5,1.5+1.15*rise,4.4)*room)

func port() -> void:
	var dock := w.arms_dock
	var beam := dock.to_global(Vector3(0,.84,.84))
	w.arms_broken.visible = t<1.6
	for i in 7:
		var plank := dock.get_child(i) as Node3D
		var settle := smoothstep(1.35+.37*i,1.94+.37*i,t)
		var landing := 1.94+.37*i
		var rebound := travel(landing,landing+.07)-travel(landing+.07,landing+.19)
		plank.position.y = .01+(.6+.13*i)*(1.-settle)+.04*rebound
		plank.rotation.x = (1.-settle)*.68
	weld(beam+dock.basis.x*(t-5.1),t>4.5 and t<5.8)
	if t<1.35:
		shot(beam-Vector3.UP*.5,dock.basis*Vector3(1.9,1.23,1.48))
	elif t<4.4:
		var build := .5 if y.reduced else travel(1.35,4.4)
		var portrait := 1.-smoothstep(.62,1.08,w.size.x/maxf(1.,w.size.y))
		# Keep all seven planks and both end posts visible during the rebuild.
		var at := Vector3(0,.25,1.+1.5*build).lerp(Vector3(.03,.42,1.50+.32*build),portrait)
		var offset := Vector3(3.2,3.8,1.6-3.*build).lerp(Vector3(1.62,4.65,2.42-.56*build),portrait)
		shot(dock.to_global(at),dock.basis*offset,43.+11.*portrait)
	else:
		if t<5.94:
			shot(beam+dock.basis.x*(t-5.1),dock.basis*Vector3(.34,1.18,1.32))
		else:
			shot(beam,dock.basis*Vector3(3.,2.+.54*(t-6.),4.6))
			caption.text = "Muelle este · Listo para atracar"

func reset_port() -> void:
	for i in 7:
		var plank := w.arms_dock.get_child(i) as Node3D
		plank.position.y = .01
		plank.rotation.x = 0.

func merchant() -> void:
	var dock := w.arms_dock
	var vessel := w.arms_merchant
	var run := pow(1.-clampf(t/8.5,0.,1.),1.6)
	w.berth_merchant(9.*run)
	vessel.position.y = .054*sin(t*2.7)
	vessel.rotation.z = .034*sin(t*1.91)
	var bow := vessel.to_global(Vector3(0,.35,2.1))
	var skipper := w.art.head.global_position
	var glance := smoothstep(7.7,8.9,t)*(1.-smoothstep(10.,11.4,t))
	var check_pier := smoothstep(4.,5.3,t)*(1.-smoothstep(7.,8.35,t))
	w.art.head.rotation.y = .31*glance-.48*check_pier-.09*sin(t*.92)
	w.art.head.rotation.x = .08+.16*sin(glance*PI)
	w.art.arm.rotation.x = -.12-1.6*glance
	w.art.arm.rotation.z = .27*glance*sin(t*4.2)
	for face in w.art.faces:
		w.art.faces[face].visible = face==("unsure" if t>8.6 and t<10.15 else "neutral")
	for i in sparks.size():
		var drop := sparks[i]
		var u := fposmod(t*1.3+i*.618,1.)
		drop.visible = run>.012 and not y.reduced
		drop.material_override = w._mat("#ace7ed",true)
		drop.position = vessel.to_global(Vector3((-1. if i%2 else 1.)*(1.3+.74*u),-.49+.22*sin(u*PI),1.87+u*3.1))
		drop.rotation.y = dock.rotation.y
		drop.scale = Vector3(3.,1.,3.7)*sin(PI*u)*sqrt(run)
	light.position = skipper+dock.basis*Vector3(.55,.35,-1.2)
	light.light_color = Color("#ffc476")
	light.light_energy = smoothstep(5.,7.,t)*1.6
	rim.light_color = Color("#99e3ee")
	if t<4.:
		var close := smoothstep(0.,4.,t)
		shot(bow.lerp(skipper,.46),dock.basis*Vector3(-3.9,1.05+close,-8.6+2.6*close),46.)
	elif t<8.5:
		# Hold the last bollard in the composition while the bow eases in.
		var settle := smoothstep(4.,8.5,t)
		var pier := dock.to_global(Vector3(0,.35,2.48))
		shot(pier.lerp(bow,.72)+dock.basis*Vector3(0,.62,.92),dock.basis*Vector3(-9.4+1.6*settle,4.4-1.3*settle,-1.2),48.)
	else:
		var greet := smoothstep(8.5,10.8,t)
		shot(skipper-Vector3.UP*.21,dock.basis*Vector3(-.85+.52*greet,.32,-3.3+.64*greet),39.)
		caption.text = "El contrabandista aguarda en el puerto."

func voyage() -> void:
	var model: Node3D = w.recovery_models["V03"][0]
	model.rotation.z = .047*sin(t*2.6)
	model.rotation.x = .024*sin(t*2.38)-.046
	model.position.y = -.71+.055*sin(t*2.1)
	var bow := model.to_global(Vector3(0,.92,1.1))
	w.salvage_boat._drift(w.ticker+t)
	rim.light_color = Color("#ffdf99")
	environment.fog_light_color = Color("#94becd")
	var deck := model.position+Vector3.UP
	for i in sparks.size():
		var crest := sparks[i]
		var u := fposmod(t*.82+i*.618,1.)
		crest.visible = not y.reduced
		crest.material_override = w._mat("#c9f1f3",true)
		crest.position = model.to_global(Vector3((1.05+u*.88)*(1. if i%2 else -1.),.24+.12*sin(PI*u),1.2-3.8*u))
		crest.rotation.y = model.rotation.y
		crest.scale = Vector3(3.,1.,4.)*sin(u*PI)
	if t<3.4:
		shot(bow,model.basis*Vector3(2.5,.57,2.7-1.95*travel(0.,3.4)))
	elif t<7.6:
		var pass_by := travel(3.4,7.6)
		shot(deck,model.basis*Vector3(5.2,1.8+1.94*pass_by,3.8-7.*pass_by),46.)
	else:
		var horizon := travel(7.6,11.5)
		shot(deck+model.basis.z*3.1*horizon,model.basis*Vector3(1.,4.+6.*horizon,-7.),51.)
		caption.text = "Primer viaje · Aguas del desguace"

var iris: Node3D
var core: Node3D
var token: Node3D
var drones := []

func build_core() -> void:
	core = w.art.pivot(self,"Central",Vector3(360,0,0))
	w._box(core,Vector3(0,-.17,0),Vector3(26,.3,26),"#243744")
	w._box(core,Vector3(0,4,-3),Vector3(22,9,.5),"#192537")
	for side in [-1,1]:
		for i in 6:
			var rack := w.art.pivot(core,"Bank",Vector3(side*(3.+i*.65),2.,-1.+i*1.35))
			rack.rotation.y = side*-.9
			w._box(rack,Vector3.ZERO,Vector3(1.25,4.,1.),"#344653")
			for j in 8:
				w._box(rack,Vector3(0,-1.7+j*.47,.52),Vector3(1.08,.32,.13),"#122432")
				w._box(rack,Vector3(.32,-1.7+j*.47,.6),Vector3(.23,.05,.04),"#ff854e").material_override = w._mat("#ff864b",true)
	iris = w.art.pivot(core,"Iris",Vector3(0,2.7,-1.6))
	for i in 4:
		w._cyl(iris,Vector3(0,0,.14*i),2.3-.42*i,.28,["#3b4f60","#172539","#ac6742","#192737"][i],32).rotation.x = PI/2
	for i in 24:
		var arm := w.art.pivot(iris,"Blade",Vector3.ZERO)
		arm.rotation.z = i*TAU/24
		w._box(arm,Vector3(0,1.66,.35),Vector3(.25,.68,.26),"#587384")
	var pupil := w._cyl(iris,Vector3(0,0,.63),.74,.19,"#ff4726",32)
	pupil.rotation.x = PI/2
	pupil.material_override = w._mat("#ff4824",true)
	for i in 6:
		var bot := w.night_view._agent(false,"runner")
		bot[0].reparent(core,false)
		bot[0].show()
		bot[2].queue_free()
		bot[3].queue_free()
		drones.append(bot)

func awaken(power: float) -> void:
	iris.rotation.z = power*PI*.52
	iris.get_child(-1).scale.z = .012+.988*power
	light.position = iris.global_position+Vector3(0,0,1.85)
	light.light_color = Color("#ff3921")
	light.light_energy = power*(3.4+.4*sin(5.*t))
	light.omni_range = 9.
	for i in drones.size():
		var bot: Array = drones[i]
		var active := smoothstep(.22+.07*i,.59+.07*i,power)
		bot[0].position = Vector3((i%3-1)*1.58,0.,1.4+floor(i/3.)*1.97+active*.7)
		w.night_view._pose_agent(bot,t+i,"walk" if active>.15 and active<.99 else "idle",y.reduced)
		bot[1].body.rotation.x = .86*(1.-active)

func coin() -> void:
	if not core:
		build_core()
		token = w.art.pivot(self,"FirstCoin",Vector3.ZERO)
		w.art.coin(w,token)
	var press := Vector3(Yard.SCALE.x+.54,1.52,Yard.SCALE.y-.16)
	token.visible = t<4.7
	token.position = press+Vector3(0,.66*sin(PI*clampf((t-1.3)/2.,0.,1.)),.41*smoothstep(1.3,3.,t))
	token.rotation.x = PI*.5+TAU*2.*travel(1.3,3.28)
	token.rotation.z = .24*sin((t-3.28)*17.)*travel(3.28,3.38)*(1.-travel(3.38,4.45))
	if t<1.3:
		shot(press,Vector3(1.5,1.5,3.-1.1*travel(0.,1.3)))
	elif t<4.7:
		shot(token.position,Vector3(.27,.29,1.55-.15*(t-1.3)))
		light.position = token.position+Vector3(.5,.4,.6)
		light.light_color = Color("#ffcc69")
		light.light_energy = 1.
	else:
		awaken(smoothstep(7.5,11.,t))
		if t<10.5:
			var lock := travel(4.7,9.7)
			shot(iris.global_position,Vector3(-1.+lock,.8-.7*lock,7.8-5.5*lock),45.-6.*lock)
		else:
			for i in drones.size():
				var step := travel(10.47+i*.33,11.35+i*.33)
				drones[i][0].position.z += step*.74
				drones[i][1].body.rotation.x = -.14*sin(PI*step)
			shot(core.position+Vector3(0,1.48,2.),Vector3(1.2,.46,6.+2.*travel(10.5,14.)))
			caption.text = "La Central ha detectado la primera moneda."

const Art = preload("res://scripts/cinema_art.gd")
var skyline: Node3D
var rail: Node3D
var solar_heads: Array[Node3D] = []
var ship: Node3D
var jets: Array[Node3D] = []
var solar: Array[Node3D] = []
var head_rest: Transform3D
var sunlight := 1.
var sky := Color.WHITE

func build_launch() -> void:
	head_rest = w.gait.head.transform
	sunlight = w.sun.light_energy
	skyline = w.art.pivot(self,"Before",w.district_effects.coil.position-Vector3.UP*6.14)
	Art.city(w,skyline)
	w._box(skyline,Vector3(0,4.4,-5.),Vector3(44.,.28,1.),"#2c4354")
	for x in [-16,-8,0,8,16]:
		w._box(skyline,Vector3(x,2.1,-5.),Vector3(.58,4.3,.8),"#91a7a5")
	rail = w.art.pivot(skyline,"Commuter",Vector3(0,5.1,-5.))
	for car in 4:
		w._box(rail,Vector3(-3.*car,0,0),Vector3(2.87,1.1,1.1),"#cf5e3b")
		w._box(rail,Vector3(-3.*car,.09,.56),Vector3(2.58,.51,.06),"#83cfd1")
		w._box(rail,Vector3(-3.*car,.59,0),Vector3(2.87,.14,1.13),"#f6dfaa")

	sky = w.env.background_color
	ship = w.art.pivot(self,"LastTransport",Vector3.ZERO)
	var hull := "#c4d6d3"
	var edge := "#35485e"
	for i in 9:
		var r := 2.4-.16*absf(4.-i)-.27*maxf(0.,i-5.)
		var ring := w._cyl(ship,Vector3(0,0,i-4.),r,1.04,edge if i in [1,6] else hull,12)
		ring.rotation.x = PI/2
	for side in [-1,1]:
		var wing := w.art.pivot(ship,"Wing",Vector3(side*3.1,-.38,-1.2))
		wing.rotation.y = side*.42
		w._box(wing,Vector3.ZERO,Vector3(4.3,.32,2.7),hull)
		w._box(wing,Vector3(0,0,1.24),Vector3(4.35,.37,.31),"#eb7939")
		w._box(wing,Vector3(side*1.95,.36,0),Vector3(.34,1.12,2.5),edge)
		for j in 6:
			var pane := w._box(ship,Vector3(side*(2.35-.16*absf(j-3.)),.41,j-3.),Vector3(.18,.29,.49),edge)
			pane.material_override = w._mat("#8df8ff",true)
		for k in 2:
			var pod := w.art.pivot(ship,"Thruster",Vector3(side*(1.18+2.18*k),-.5,-3.))
			for j in 5:
				w._cyl(pod,Vector3(0,0,-.44*j),.71-.046*j,.46,edge if j%2==0 else "#cb8043",12).rotation.x = PI/2
			var flame := w._cyl(pod,Vector3(0,0,-2.36),.46,1.1,"#69efff",12)
			flame.rotation.x = PI/2
			flame.material_override = w._mat("#adffff",true)
			jets.append(flame)
	w._box(ship,Vector3(0,1.15,2.94),Vector3(2.26,.72,1.6),"#244157").rotation.x = .27
	Art.airframe(w,ship)
	for i in 3:
		var bot := w.worker.duplicate(0) as Node3D
		add_child(bot)
		bot.position = Vector3(-2.6+i*2.35,.03,6.8)
		bot.rotation.y = -.25
		var animation := bot.find_child("AnimationPlayer",true,false) as AnimationPlayer
		animation.pause()
		solar.append(bot)
		solar_heads.append(bot.find_child("Head",true,false))

func intro() -> void:
	if not ship:
		build_launch()
		build_core()
	var eclipse := smoothstep(25.,57.,t)*(1.-smoothstep(72.,87.,t))
	w.sun.light_energy = sunlight*(1.-.91*eclipse)
	environment.background_color = sky.lerp(Color("#192235"),eclipse)
	environment.ambient_light_energy = w.env.ambient_light_energy*(1.-.61*eclipse)
	environment.fog_light_color = Color("#99c8dc").lerp(Color("#48435a"),eclipse)
	environment.fog_density = .004+.009*eclipse
	environment.fog_sky_affect = .27+.56*eclipse
	skyline.visible = t<10.
	rail.position.x = -16.+4.*t
	rim.light_energy = .84*(1.-eclipse)

	var plant := w.district_effects.coil.global_position
	ship.visible = t>=38. and t<54.
	if (previous<38. and t>=38.) or (previous<54. and t>=54.):
		for plume in ship.find_children("*","CPUParticles3D",true,false):
			plume.emitting = ship.visible
			if ship.visible:
				plume.restart()
	for bot in solar:
		bot.visible = t>=54. and t<65.
	if t<10.:
		caption.text = "Antes del silencio, la isla fabricaba de todo." if t>2. else ""
		if t<6.4:
			var track := travel(-1.,6.4)
			var train := rail.global_position-Vector3.RIGHT*3.
			shot(plant.lerp(train,.45*sin(PI*track)),Vector3(-10.+13.*track,5.-3.*track,18.-6.*track),47.)
		else:
			shot(plant,Vector3(5.-.8*(t-6.4),.6,8.2-.84*(t-6.4)))
	elif t<20.:
		caption.text = "Hasta que la Central tomó el control de las fábricas."
		awaken(smoothstep(12.,17.,t))
		if t<16.:
			var push := travel(10.,16.)
			shot(iris.global_position,Vector3(1.7-1.6*push,1.1-.9*push,9.-5.*push))
		else:
			shot(iris.global_position,Vector3(-.34+.44*travel(16.,19.5),.03,2.88),39.)
	elif t<29.:
		caption.text = "Solo quedó una orden. Construir más máquinas."
		awaken(1.)
		for i in drones.size():
			var bot: Array = drones[i]
			bot[0].position.z = 1.4+floor(i/3.)*2.15+.94*(t-20.)
			w.night_view._pose_agent(bot,t+i,"walk",false)
		var lead: Vector3 = drones[4][0].global_position
		if t<25.:
			shot(lead+Vector3.UP*.95,Vector3(2.65-1.7*travel(20.,25.),-.42,4.6))
		else:
			shot(lead+Vector3(0,.66,-1.),Vector3(-3.,4.+3.*travel(25.,29.),4.2),51.)
	elif t<38.:
		caption.text = "El humo tapó el sol. Los vertidos llegaron al mar."
		var spill := w.district_effects.outlet.global_position
		light.position = spill+Vector3.UP*1.8
		light.light_color = Color("#ff7741")
		light.light_energy = 4.*exp(-absf(t-30.)*3.)
		var spread := travel(30.,38.)
		shot(spill,Vector3(2.6+5.*spread,1.3+6.*spread,5.+5.*spread),41.+7.*spread)
	elif t<54.:
		caption.text = "La última nave se llevó a los humanos."
		var u := clampf((t-38.)/16.,0.,1.)
		ship.position = Vector3(1.,5.+32.*u*u,-4.-45.*u*u)
		ship.rotation.y = PI
		ship.rotation.x = -.62*smoothstep(.03,.6,u)
		ship.rotation.z = -.14*sin(u*PI)
		for jet in jets:
			jet.scale.y = .8+u*2.35+.16*sin(t*33.)
			jet.position.z = -1.97-.55*jet.scale.y
		light.position = ship.to_global(Vector3(0,-1.,-5.))
		light.light_color = Color("#84ecff")
		light.light_energy = 3.*travel(38.,39.2)*(1.-travel(43.,48.))
		if t<41.8:
			shot(ship.position,Vector3(13.-12.*u,3.-16.*u,14.))
		elif t<45.:
			var liftoff := travel(41.8,45.)
			shot(jets[0].global_position.lerp(ship.position,liftoff),Vector3(6.,-1.,8.+8.*liftoff),48.)
		else:
			var eye := Vector3(-10.,5.,-4.)
			shot(ship.position,(eye-ship.position).normalized()*lerpf(18.,38.,smoothstep(45.,54.,t)))
			# Portrait framing increases the distance. Keep the tracking camera above the sea.
			if lens.position.y<4.:
				lens.position.y = 4.
				lens.look_at(ship.position,Vector3.UP)
	elif t<65.:
		caption.text = "Sin luz, los robots solares se apagaron uno a uno."
		for i in solar.size():
			var head := solar_heads[i]
			var off := smoothstep(55.+i*2.,56.6+i*2.,t)
			head.rotation.x = -.16+.91*off
			head.rotation.z = .14*off
			for source in w.eyes:
				var led := head.get_child(source.get_index()) as MeshInstance3D
				led.visible = off<.91
				led.scale.y = maxf(.03,1.-off)
				led.material_override = w._mat("#ffc174" if off>.16 else "#82ffef",true)
		if t<60.6:
			var scan := travel(54.,60.6)
			shot(solar_heads[0].global_position.lerp(solar_heads[2].global_position,scan),Vector3(-.65,.18,2.9))
		else:
			var still := travel(60.6,64.5)
			shot(solar[1].position+Vector3.UP,Vector3(-1.,1.+2.*still,6.+4.*still),48.)
	elif t<78.:
		caption.text = "Pasaron los años." if t<73. else "Hasta que una mañana…"
		if t<71.:
			shot(w.worker.position+Vector3.UP*.8,Vector3(10.-.6*(t-65.),16.-1.05*(t-65.),12.-.6*(t-65.)))
		else:
			var wake := smoothstep(71.,78.,t)
			light.light_color = Color("#ffcf83")
			light.position = w.worker.position+Vector3(-2.+2.5*wake,2.6,.6)
			light.light_energy = 2.*wake
			shot(w.worker.position+Vector3.UP*.94,Vector3(-3.+wake*2.,4.7-wake*2.,5.))
	else:
		caption.text = ""
		var stir := travel(85.,87.)-travel(89.5,92.)
		w.gait.head.rotation = head_rest.basis.get_euler()+Vector3(-.15*stir,.32*stir*sin((t-85.)*1.25),.09*stir)
		var face := (w.eyes[0].global_position+w.eyes[1].global_position)*.5
		var front := w.worker.basis.z.normalized()
		light.position = face+Vector3.UP*1.6+front*.85
		light.light_color = Color("#ffde94")
		light.light_energy = 2.4*smoothstep(78.,85.,t)*(1.-smoothstep(89.,94.,t))
		if t<85.:
			var approach := travel(77.,85.)
			shot(face,front*(5.1-3.64*approach)+Vector3.UP*(2.7-2.45*approach))
		elif t<91.:
			shot(face,front*(.98-.041*(t-85.))+Vector3.UP*.04)
		else:
			var rise := smoothstep(91.,96.,t)
			shot(face,front*(1.+3.*rise)+Vector3.UP*(.16+rise*3.))
			lens.transform = lens.transform.interpolate_with(w.cam.transform,rise)
	for eye in w.eyes:
		eye.visible = t>=85.
		eye.scale.y = .06+.94*smoothstep(85.,86.,t)*(1.-.96*exp(-pow((t-88.)/.12,2.)))
	w.district_effects.sync(lens,t,y.reduced,y)

func first_watch() -> void:
	var clock := minf(15.99,t*4./3.)
	w.night_view.story = clock
	w.update_yard(y,maxf(0.,t-maxf(0.,previous)),-1,Vector2.ZERO)
	var gate := Vector3(-14.45,.88,9.)
	rim.light_color = Color("#84abef")
	rim.light_energy = 1.15
	environment.fog_light_color = Color("#354360")
	if t<3.:
		caption.text = "Creí que era lluvia sobre el tejado."
		var listen := travel(.65,2.8)
		shot(w.worker.position+Vector3.UP*.74,Vector3(2.6-1.2*listen,1.8-.85*listen,2.6),40.)
	elif t<6.:
		caption.text = "¡Están rompiendo la valla!"
		var impact := travel(4.56,4.65)-travel(4.65,5.1)
		light.position = gate+Vector3.UP
		light.light_color = Color("#f6ac61")
		light.light_energy = 2.4*impact
		shot(gate+Vector3.LEFT*(1.-travel(3.,5.)),Vector3(-2.8,1.3+.095*impact,4.-1.25*travel(3.,4.65)+.7*travel(4.65,5.1)))
	elif t<9.:
		caption.text = "Van a por la caja. La Fundición permitirá reforzar la defensa."
		var safe := w.vault_body.position+Vector3.UP*.65
		light.position = safe+Vector3(0,1.4,1.2)
		light.light_color = Color("#ffc36a")
		light.light_energy = .6+1.35*travel(6.4,6.65)-.8*travel(6.65,7.6)
		shot(safe,Vector3(2.2,1.95,4.-1.65*travel(6.,8.75)))
	else:
		caption.text = "Desliza sobre los ladrones para usar la cuchilla."
		shot(gate+Vector3.RIGHT*(.6+(t-9.)*1.25),Vector3(3.,2.+4.8*travel(9.,11.7),4.))
	for i in sparks.size():
		var drop := sparks[i]
		drop.visible = t<3. and not y.reduced
		if drop.visible:
			var fall := fposmod(t*1.8+i*.618,1.)
			drop.position = w.worker.position+Vector3(-1.6+.19*i-.32*fall,3.8-4.*fall,.75*sin(i*8.))
			drop.rotation = Vector3(1.57,0,-.08)
			drop.material_override = w._mat("#83a5bc",true)

var boss_start: Vector3
var boss: Node3D
var actor: Array
var pose := {}

func challenge(title: String, tint: Color) -> void:
	if not boss:
		for i in y.watch.enemies.size():
			var enemy := y.watch.enemies[i]
			if enemy.kind==key:
				actor = w.night_view.agents[i]
				boss = actor[0]
				boss_start = boss.position
				pose = enemy.duplicate()
				actor[2].hide()
				actor[3].hide()
				break
	rim.light_color = tint
	rim.light_energy = 1.35
	environment.fog_light_color = Color("#29334c").lerp(tint,.16)
	light.position = boss.to_global(Vector3(-1.3,2.1,2.))
	light.light_color = tint
	light.omni_range = 6.
	light.light_energy = 2.+sin(t*3.)*.28
	if t>6.:
		caption.text = title

func boss_hammer() -> void:
	challenge("El Demoledor · Rompe la muralla a martillazos",Color("#ff853f"))
	pose.state = "breach"
	pose.slam_pending = t<5.85
	pose.delay = .82*(1.-travel(5.85,6.65))
	pose.ability_wait = 0.
	pose.windup = clampf((5.4-t)*.35,0.,.9)
	actor[1].pose(t,"strike",false,pose)
	var chest := boss.to_global(Vector3(0,1.26,0))
	if t<3.:
		shot(chest,boss.basis*Vector3(-3.85+1.3*travel(0.,3.),-.55+.69*travel(.5,3.),3.8))
	elif t<5.4:
		var lift := travel(3.,4.95)
		shot(chest+Vector3.UP*.55*lift,boss.basis*Vector3(-3.2,-.36,4.4-.87*lift),41.)
	else:
		var jolt := .13*exp(-5.*(t-5.4))*sin(43.*(t-5.4))
		light.light_energy += 3.*exp(-6.*(t-5.4))
		for i in sparks.size():
			var chip := sparks[i]
			var flight := clampf((t-5.4)/(.42+.03*i),0.,1.)
			chip.visible = flight<1. and not y.reduced
			chip.position = boss.to_global(Vector3(1.08+1.5*flight*cos(i*2.4),.12+(.4+.035*i)*sin(PI*flight),1.3+flight*sin(i*2.4)))
			chip.rotation.x = i+8.*flight
		shot(chest+Vector3.UP*jolt,boss.basis*Vector3(-3.3,1.3+2.7*travel(5.6,9.),3.7))

func boss_spider() -> void:
	challenge("La Araña · Interfiere con las defensas",Color("#9974ff"))
	pose.ability_wait = absf(5.-t)*.32
	pose.dash = 1. if t>6. and t<7. else 0.
	actor[1].pose(t,"walk",false,pose)
	boss.position = boss_start+boss.basis*Vector3(.34*sin(t*1.6),0,-1.55+1.55*travel(5.95,6.83))
	var body := boss.position+Vector3.UP*.94
	if t<3.6:
		shot(body,boss.basis*Vector3(3.9-.76*t,.2+.18*t,3.6))
	elif t<6.2:
		shot(body,boss.basis*Vector3(1.-1.8*travel(3.6,6.),4.7-1.8*travel(3.6,5.),1.6))
		light.light_energy += 2.1*exp(-absf(t-5.)*2.)
	else:
		shot(body,boss.basis*Vector3(-3.3,1.3,3.6+2.7*travel(6.2,8.5)),49.)

func boss_king() -> void:
	challenge("El Rey · Derriba su escudo",Color("#ffb338"))
	pose.boss_stage = int(t>=2.1)+int(t>=3.2)
	pose.ability_wait = absf(6.-t)*.24
	pose.dash = 1. if t>=6. and t<6.45 else 0.
	actor[1].pose(t,"walk",false,pose)
	boss.position = boss_start-boss.basis.z*(1.3-.64*travel(0.,3.2)-.66*travel(5.85,6.42))
	light.light_energy += 1.6*(exp(-6.*absf(t-2.1))+exp(-6.*absf(t-3.2)))+2.*exp(-4.*absf(t-6.))
	var crown := boss.position+Vector3.UP*1.98
	if t<4.:
		shot(crown,boss.basis*Vector3(1.7,-1.4+1.5*travel(.15,4.),4.7-1.1*travel(0.,3.2)))
	elif t<6.5:
		var shield: Vector3 = actor[1].shield.global_position
		shot(crown.lerp(shield,.76*travel(4.,5.8)),boss.basis*Vector3(-2.2,-.42,3.8),39.)
	else:
		shot(crown-Vector3.UP*.56,boss.basis*Vector3(1.8,-.25,4.6+2.3*travel(6.5,9.)))

func grid() -> void:
	var plant := w.district_effects.coil
	var peak := plant.position
	var charge := t>=4.3 and t<8. and not y.reduced
	# Keep the arc's cool fill in its own shot; later shots use grade()'s fill.
	rim.light_color = Color("#99dfff" if charge else ("#ffce89" if y.phase=="day" else "#96caff"))
	rim.light_energy = 1.+1.8*exp(-3.*(t-4.3)) if charge else .84
	if t<4.3:
		shot(peak+Vector3(-2.69,-3.+2.9*travel(.1,4.3),0),Vector3(-3.2,.7,5.))
	elif t<8.:
		var current := travel(4.3,7.7)
		shot(peak,Vector3(1.6-3.1*current,.65+.34*sin(PI*current),5.2),41.)
	elif t<11.:
		var restore := travel(8.,11.)
		shot(peak-Vector3.UP*(1.+restore),Vector3(-6.-restore,2.+3.*restore,8.+3.*restore))
		caption.text = "Distribución restablecida"
	else:
		var cache: Vector2 = w.Shore.CACHES[Yard.Siding.CACHES[0]][0]
		shot(Vector3(cache.x,.57,cache.y),Vector3(2.,6.,6.5-2.95*travel(11.,14.6)))
		caption.text = "El paso al cofre está despejado."
		w.siding.remaining = 0.
		w.siding.reveal = -1
	w.district_effects.sync(lens,t,y.reduced,y)
	if t<8. and not y.reduced:
		plant.visible = charge
		if plant.visible:
			w.district_effects.tesla.redraw(lens.position-peak)
			w.district_effects.flash.light_energy = 2.+.55*sin(t*9.)

func drain() -> void:
	var pump := w.pump_apron
	pump.pending = false
	pump.shot = pump.LENGTH*(1.-clampf((t-.85)/9.,0.,1.))
	pump.update(w,y,0.,Vector2.ZERO)
	if t<3.3:
		var turn := travel(.35,3.3)
		shot(pump.spokes.global_position,Vector3(1.6-turn,2.,2.8-turn),41.)
	elif t<6.2:
		var outflow := travel(3.3,6.2)
		shot(w.district_effects.outlet.position,Vector3(3.9,.85+1.25*outflow,3.7+outflow))
		rim.light_color = Color("#9acdc5")
	else:
		var arm := smoothstep(6.2,10.4,t)
		var focus := Vector3(-46.5,.15,-8.1).lerp(Vector3(-43.,.15,-6.),arm)
		shot(focus,Vector3(1.3-2.6*arm,4.+arm*5.,4.4),45.+4.*arm)
		if t>8.5:
			caption.text = "Paso drenado · Ya puedes cruzar a pie."
	w.district_effects.sync(lens,t,y.reduced,y)

var flock: Array[Node3D] = []

func coastline(focus: Vector3) -> void:
	if flock.is_empty():
		for i in 5:
			var bird := w.art.pivot(self,"Gull",focus)
			w._box(bird,Vector3.ZERO,Vector3(.108,.105,.32),"#f9e9c2")
			for side: int in [-1,1]:
				var wing := w.art.pivot(bird,"Wing",Vector3.ZERO)
				w._box(wing,Vector3(.186*side,0,0),Vector3(.39,.047,.155),"#fff5dc")
				w._box(wing,Vector3(.406*side,0,-.045),Vector3(.154,.041,.093),"#293949").rotation.y = side*.37
			flock.append(bird)
	for i in flock.size():
		var bird := flock[i]
		var time := t-.29*i
		bird.position = focus+Vector3(-11.+time*4.3,2.4+.22*i+.4*sin(time),2.1+(1. if i%2 else -1.)*.39*i)
		bird.rotation.y = PI*.5
		bird.rotation.z = .13*sin(time)
		var flap := .16+.43*sin(t*8.+i)*smoothstep(.2,.8,sin(time*1.9))
		bird.get_child(1).rotation.z = -flap
		bird.get_child(2).rotation.z = flap

func vista(id: int, focus: Vector3, start_at: Vector3, end_at: Vector3) -> void:
	var progress := travel(-.45,5.45)
	var offset := start_at.lerp(end_at,progress)
	match id:
		0: # Descend from the yard perimeter to the working floor.
			shot(focus+Vector3.LEFT*3.*(1.-progress),offset,54.-9.*progress)
		1: # Rise above the birds, keeping their direction of flight.
			shot(focus+Vector3.RIGHT*(progress-.5)*4.,offset+Vector3.UP*2.*progress,49.)
		2: # Reveal the height of the live coil before retreating.
			var coil := w.district_effects.coil.global_position
			shot(focus.lerp(coil,travel(0.,2.3)-travel(2.3,5.2)),offset,45.+6.*travel(2.3,5.))
		3: # Keep the whole wreck in portrait by looking further down the hull.
			var aspect := w.size.x/maxf(1.,w.size.y)
			var portrait := 1.-smoothstep(.62,1.08,aspect)
			var rise := .74 if y.reduced else travel(1.6,5.3)
			var wide := Vector3(offset.x,1.35+6.*rise,offset.z)
			if y.reduced:
				wide = start_at.lerp(end_at,.65)
				wide.y = 5.8
			var narrow := Vector3(-17.+(.65 if y.reduced else progress),4.2+5.*rise,13.)
			shot(focus+Vector3(-.35,.37,-.35)*portrait,wide.lerp(narrow,portrait),52.+2.*portrait)
		4: # Approach along the slope.
			shot(focus+Vector3.UP*2.*(1.-progress),offset+Vector3.UP*sin(PI*progress),51.-9.*progress)
	if previous<0.:
		caption.add_theme_font_size_override("font_size",25)
		caption.add_theme_color_override("font_color",Color("#fff3c9"))
		environment.fog_light_color = Color(["#f6ce93","#8db99c","#96c5ef","#7abac8","#ffc690"][id])
		environment.fog_density = [.0028,.005,.003,.004,.005][id]
	if id in [1,3] and not y.reduced:
		coastline(focus)
	if id==4:
		light.position = focus+Vector3(-1.,-.3,2.)
		light.light_color = Color("#ff782b")
		light.light_energy = 2.+sin(t*8.)*.38
		light.omni_range = 6.
	caption.text = Yard.Arch.PORTS[id][0]
	caption.modulate.a = smoothstep(.3,1.3,t)*(1.-smoothstep(4.,5.4,t))
	w.rows.sync(lens,w.ticker+t,y)
	w.district_effects.sync(lens,w.ticker+t,id==3 and y.reduced,y)

func biome_0() -> void:
	vista(0,Vector3(-2.,1.,6.),Vector3(-11.,10.,15.),Vector3(4.,6.,11.))

func biome_1() -> void:
	vista(1,Vector3(-63.,1.4,3.8),Vector3(-8.,4.,11.),Vector3(6.,7.,9.))

func biome_2() -> void:
	vista(2,Vector3(63.5,4.,-3.1),Vector3(9.,6.,14.),Vector3(-5.,3.,11.))

func biome_3() -> void:
	vista(3,w.district_effects.surf.position+Vector3.UP*1.1,Vector3(-10.,4.,12.),Vector3(5.,7.,14.))

func biome_4() -> void:
	vista(4,Vector3(30.,2.8,-50.1),Vector3(-10.,7.8,13.2),Vector3(4.,2.,9.2))

func build_warehouse() -> void:
	var boards := w.civic_view.repairs
	boards.show()
	for i in 3:
		var board := boards.get_child(i) as Node3D
		var u := smoothstep(.5+.73*i,1.24+.73*i,t)
		board.position.y = 1.+.225*i-u*u*.96
		board.position.z = 4.35+u*.44
		board.rotation.z = .07*(i-1)+u*(.65-.57*i)
		board.visible = u<1.
	var door := Vector3(-9.72,1.22,4.35)
	light.position = door+Vector3.BACK
	light.light_energy = smoothstep(2.6,3.8,t)
	light.light_color = Color("#ffcf7e")
	if t<3.1:
		shot(door-Vector3.UP*.43*travel(.5,2.75),Vector3(-1.+travel(0.,3.1),.4,2.65))
	else:
		var reveal := travel(3.1,5.6)
		shot(door,Vector3(1.25,1.+reveal,3.4+3.*reveal))
	if t>=3.:
		caption.text = "Almacén abierto"

var construction_id := ""
var girder: Node3D

func assemble(id: String, title: String, accent: Color) -> Vector3:
	var ruin = w.civic_view.ruins[id]
	var model: Node3D = w.civic_view.additions[id]
	var base: Vector3 = ruin.site.global_position
	if not girder:
		construction_id = id
		girder = w.art.pivot(self,"Crossbeam",base)
		w._box(girder,Vector3.ZERO,Vector3(2.3,.16,.18),"#677882")
		for side in [-1,1]:
			w._box(girder,Vector3(side*.91,3.,0),Vector3(.028,6.,.028),"#263844")
			w._box(girder,Vector3(side*.91,0.,0),Vector3(.21,.22,.21),"#ffba43")
	var drop := travel(.5,2.4)
	girder.rotation.z = .11*sin(3.*t)*(1.-drop)
	girder.position = base+Vector3(0,4.2-2.85*drop,1.)
	girder.visible = t<2.4
	ruin.site.visible = t<2.4
	ruin.debris.visible = t<1.6
	ruin.debris.scale = ruin.site.scale*maxf(.01,1.-travel(.75,1.6))
	model.visible = t>=2.4
	# Seat the structure behind the moving weld, then let its tool cycle.
	model.scale.y = .76+.24*travel(2.4,2.96)
	if id in ["foundry","robotics"]:
		model.set_process(false)
		var stroke := travel(3.58,4.18)-travel(4.48,5.12)
		model.tool.rotation.z = stroke*(-.90 if id=="foundry" else -.31)
		if id=="foundry":
			model.stream.visible = stroke>.94
	var seam := base+Vector3(-1.1+2.2*smoothstep(1.7,3.55,t),1.33,1.19)
	weld(seam,t>1.7 and t<3.55)
	if t>3.55:
		light.position = base+Vector3(0,1.8,2.)
		light.light_energy = 1.8*smoothstep(3.55,3.9,t)
		light.light_color = accent
		caption.text = title
	if t<1.7:
		var side := -1. if id in ["foundry","dynamo"] else 1.
		shot(base+Vector3.UP*(2.45-drop),Vector3(side*(2.2-travel(0.,1.7)),3. if id=="ramp" else 1.7,5.))
	elif t<3.55:
		shot(seam,Vector3(.62,.53,1.7+.92*travel(2.4,3.55)))
	return base

func build_foundry() -> void:
	var base := assemble("foundry","Fundición en marcha",Color("#ff7934"))
	if t>=3.55:
		light.light_energy += 1.3*(travel(3.85,4.18)-travel(4.48,5.12))
		shot(base+Vector3.UP*1.45,Vector3(3.1,1.2,5.+1.65*travel(3.55,5.6)))

func build_robotics() -> void:
	var base := assemble("robotics","Taller de robótica operativo",Color("#65edff"))
	if t>=3.55:
		var test := travel(3.55,5.5)
		shot(base+Vector3.UP*1.25,Vector3(-1.9+2.*test,1.,4.7-.64*sin(PI*test)))

func build_expansion() -> void:
	var base := assemble("dynamo","Perímetro ampliado · Caseta de la dínamo restaurada",Color("#ffe393"))
	if t>=3.55:
		var pull := smoothstep(3.55,5.6,t)
		shot(base.lerp(Vector3(0,1.,8.),pull),Vector3(-2.,2.+pull*18.,4.8+pull*14.),43.+9.*pull)

func build_ramp() -> void:
	var bank := assemble("ramp","Rampa de defensa costera lista",Color("#66e5ce"))
	if t>=3.55:
		var launch := travel(3.55,5.5)
		shot(bank,Vector3(3.4-2.4*launch,2.6-1.6*launch,4.9+launch),49.)
