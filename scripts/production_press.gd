extends Node3D
## Mandíbula: one actual press cycle, driven by the yard's processing state.
const Harbor := preload("res://scripts/harbor.gd")
const INK := "#182b35"
const BLUE := "#345a6c"
const PAINT := "#527d88"
const STEEL := "#a3b6b6"
const ORANGE := "#e18b3e"
const AMBER := "#f1bd61"
const TEAL := "#8ddfd1"
const GREEN := "#a6dbad"
const RED := "#bc714b"
const FOLDER := "res://assets/foley/mandibula/"
const INTAKE := preload(FOLDER+"intake.wav")
const COMPRESS := [preload(FOLDER+"compress_a.wav"),preload(FOLDER+"compress_b.wav")]
const RELEASE := preload(FOLDER+"release.wav")
const SOUND_REACH := 8.5

var materials: Dictionary = {}
var shapes: Dictionary = {}
var jaw: Node3D
var cylinder: Array[Node3D] = []
var pin: Array[Node3D] = []
var input_scrap: Node3D
var runners: Array[Node3D] = []
var out_bale: Node3D
var sidecar: Node3D
var pillar_light: MeshInstance3D
var side_light: MeshInstance3D
var side_gate: Node3D
var meter: Array[MeshInstance3D] = []
var voice: AudioStreamPlayer3D
var was_busy := false
var was_remote := false
var last_left := 0.
var previous_progress := 0.
var output_left := 0.
var last_sound := 0.
var sound_variant := 0
var loaded_once := false
var did_impact := false
var tail := 0.
var built := false

func _material(hex: String, illuminated := false) -> StandardMaterial3D:
	var key := hex+("!" if illuminated else "")
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = .79
		m.metallic = .10 if hex in [STEEL,PAINT] else .02
		if illuminated:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = .24
		materials[key] = m
	return materials[key]

func _pivot(parent: Node3D, at: Vector3 = Vector3.ZERO) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func _add(parent: Node3D, at: Vector3, mesh: Mesh, hex: String, angles: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _material(hex)
	parent.add_child(m)
	m.position = at
	m.rotation = angles
	return m

func _box(parent: Node3D, at: Vector3, size_: Vector3, hex: String, angles := Vector3.ZERO) -> MeshInstance3D:
	if not shapes.has(size_):
		shapes[size_] = Harbor.casting(size_)
	return _add(parent,at,shapes[size_],hex,angles)

func _tube(parent: Node3D,at: Vector3,r: float,h: float,hex: String, angles := Vector3.ZERO,sides := 12) -> MeshInstance3D:
	var key := Vector3(r,h,sides)
	if not shapes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = r
		mesh.bottom_radius = r
		mesh.height = h
		mesh.radial_segments = sides
		mesh.rings = 0
		shapes[key] = mesh
	return _add(parent,at,shapes[key],hex,angles)

func _hazard(parent: Node3D,y: float,z: float,n: int,pitch: float,center := 0.) -> void:
	_box(parent,Vector3(center,y,z),Vector3(n*pitch+.10,.115,.05),INK)
	for i in n:
		_box(parent,Vector3(center+(i-(n-1)*.5)*pitch,y,z+.035),Vector3(.057,.111,.029),AMBER,Vector3(0,0,-.52))

func _roller(parent: Node3D, at: Vector3) -> void:
	var roll := _pivot(parent,at)
	_tube(roll,Vector3.ZERO,.121,1.94,BLUE,Vector3(0,0,PI*.5),10)
	for i in 5:
		var a := i*TAU/5.
		_box(roll,Vector3(0,cos(a)*.12,sin(a)*.12),Vector3(1.86,.020,.030),STEEL,Vector3(a,0,0))
	runners.append(roll)

func build() -> void:
	if built:
		return
	built = true
	# Forward (+Z) stays clear so the original scale and repair pad remain walkable.
	_box(self,Vector3(0,.12,-.36),Vector3(3.21,.23,1.94),INK)
	_box(self,Vector3(0,.25,-.36),Vector3(3.04,.105,1.88),PAINT)
	_box(self,Vector3(0,.89,-.88),Vector3(2.89,1.19,.47),INK)
	_box(self,Vector3(0,2.52,-.65),Vector3(3.13,.45,.91),BLUE)
	_box(self,Vector3(0,2.76,-.65),Vector3(2.85,.13,.78),PAINT)
	_hazard(self,2.47,-.169,13,.187)
	_build_header()
	for side: int in [-1,1]:
		var x := side*1.25
		_box(self,Vector3(x,1.14,-.61),Vector3(.58,1.85,1.28),BLUE)
		_box(self,Vector3(x,1.49,.051),Vector3(.45,1.12,.105),PAINT)
		_box(self,Vector3(x,.47,.063),Vector3(.56,.36,.15),ORANGE)
		_box(self,Vector3(side*1.565,1.44,-.62),Vector3(.065,.69,.79),ORANGE)
		for j in 4:
			_box(self,Vector3(side*1.60,1.20+j*.115,-.63),Vector3(.031,.040,.61),INK)
		for j in 3:
			_tube(self,Vector3(x,1.14+j*.348,.121),.048,.043,STEEL,Vector3(PI*.5,0,0),6)
		_tube(self,Vector3(side*1.535,1.88,-.77),.24,.16,STEEL,Vector3(0,0,PI*.5),12)
		_tube(self,Vector3(side*1.631,1.88,-.77),.135,.059,ORANGE,Vector3(0,0,PI*.5),8)
		var upper := Vector3(x,2.33,-.28)
		_box(self,upper,Vector3(.41,.34,.36),INK)
		var housing := _pivot(self,upper)
		_tube(housing,Vector3(0,-.315,0),.122,.65,ORANGE)
		for band: float in [-.10,-.55]:
			_tube(housing,Vector3(0,band,0),.147,.074,INK)
		cylinder.append(housing)
		var stem := _pivot(self,upper)
		_tube(stem,Vector3(0,-.49,0),.078,.98,STEEL)
		pin.append(stem)
	# Toothed deck and a hinged upper plate; the exposed metal reads from above.
	_box(self,Vector3(0,.57,-.27),Vector3(2.00,.49,1.45),INK)
	_box(self,Vector3(0,.80,-.19),Vector3(1.95,.16,1.28),ORANGE)
	for j in 7:
		_box(self,Vector3((j-3)*.255,.88,.15),Vector3(.123,.14,.53),STEEL)
	jaw = _pivot(self,Vector3(0,1.90,-.78))
	_box(jaw,Vector3(0,.012,.55),Vector3(2.27,.28,1.23),BLUE)
	_box(jaw,Vector3(0,.066,1.12),Vector3(2.34,.235,.20),ORANGE)
	for j in 7:
		_box(jaw,Vector3((j-3)*.283,-.178,1.01),Vector3(.154,.262,.245),STEEL,Vector3(.16,0,0))
	for side: int in [-1,1]:
		_box(jaw,Vector3(side*1.25,.04,.90),Vector3(.36,.20,.25),INK)
	_box(self,Vector3(0,.49,.59),Vector3(2.11,.26,.81),INK)
	for j in 3:
		_roller(self,Vector3(0,.641,.36+j*.22))
	for side: int in [-1,1]:
		_box(self,Vector3(side*1.04,.659,.64),Vector3(.105,.18,.81),PAINT)
	_box(self,Vector3(.51,2.64,-.10),Vector3(.77,.29,.12),INK)
	for i in 5:
		meter.append(_box(self,Vector3(.51+(i-2)*.116,2.65,-.020),Vector3(.077,.086,.041),BLUE))
	_tube(self,Vector3(-1.16,2.89,-.50),.154,.12,INK)
	pillar_light = _tube(self,Vector3(-1.16,2.991,-.50),.103,.124,GREEN)
	_build_loads()
	_build_sidecar()
	voice = AudioStreamPlayer3D.new()
	voice.name = "MandibulaFoley"
	voice.unit_size = 3.2
	voice.max_distance = SOUND_REACH
	voice.max_polyphony = 1
	voice.panning_strength = .45
	voice.position = Vector3(0,1.0,0)
	add_child(voice)
	sidecar.hide()
	input_scrap.hide()
	out_bale.hide()
	_pose(0.,false,false,false,0.)

func _build_header() -> void:
	# Rear casting, utility duct and a flush nameplate; nothing projects into the intake or moving jaw.
	var header := _pivot(self,Vector3(0,2.78,-.60))
	header.name = "MandibulaHeader"
	_box(header,Vector3(0,.13,0),Vector3(2.66,.35,.85),INK)
	_box(header,Vector3(0,.34,-.03),Vector3(2.49,.12,.76),PAINT)
	_box(header,Vector3(0,.12,.435),Vector3(1.60,.31,.095),ORANGE)
	_box(header,Vector3(0,.12,.488),Vector3(1.49,.23,.036),INK)
	for side: int in [-1,1]:
		_tube(header,Vector3(side*.735,.117,.514),.026,.028,STEEL,Vector3(PI*.5,0,0),6)
		_box(header,Vector3(side*1.064,.105,.43),Vector3(.36,.22,.086),BLUE)
		for i in 3:
			_box(header,Vector3(side*1.065,.044+i*.052,.48),Vector3(.29,.027,.039),STEEL)
	var label := Label3D.new()
	label.text = "LA MANDÍBULA"
	label.font = preload("res://assets/fonts/SpaceGrotesk_400Regular.ttf")
	label.font_size = 48
	label.pixel_size = .0045
	label.modulate = Color("#ffdb91")
	label.outline_size = 0
	label.position = Vector3(0,.12,.516)
	header.add_child(label)

func _build_loads() -> void:
	input_scrap = _pivot(self)
	_tube(input_scrap,Vector3(-.31,.10,.03),.17,.13,INK,Vector3(0,0,PI*.5))
	_tube(input_scrap,Vector3(-.39,.10,.03),.09,.035,STEEL,Vector3(0,0,PI*.5),8)
	_box(input_scrap,Vector3(.04,.087,-.09),Vector3(.34,.21,.23),RED,Vector3(0,.26,.14))
	for i in 3:
		_box(input_scrap,Vector3(.04+(i-1)*.061,.193,-.09),Vector3(.024,.037,.21),STEEL,Vector3(0,.26,0))
	_tube(input_scrap,Vector3(.32,.08,.08),.068,.43,PAINT,Vector3(PI*.5,.34,0),8)
	out_bale = _pivot(self)
	_box(out_bale,Vector3.ZERO,Vector3(.57,.30,.48),BLUE)
	for i in 2:
		_box(out_bale,Vector3((i-.5)*.37,0,0),Vector3(.051,.322,.498),ORANGE)
	for i in 6:
		_box(out_bale,Vector3((i%3-1)*.123,.143,(i/3.-.83)*.133),Vector3(.086,.045,.104),STEEL if i%2 else RED,Vector3(0,i*.19,0))
	# Short, fixed kick-out shelf remains behind the service mat.
	_box(self,Vector3(1.03,.389,.24),Vector3(.86,.123,.54),INK)
	_box(self,Vector3(1.03,.462,.25),Vector3(.78,.069,.51),PAINT)

func _build_sidecar() -> void:
	sidecar = _pivot(self,Vector3(1.54,.50,-.54))
	sidecar.name = "EntradaDos"
	_box(sidecar,Vector3(.02,.25,0),Vector3(.87,.64,1.17),INK)
	_box(sidecar,Vector3(.02,.31,.50),Vector3(.74,.53,.17),PAINT)
	_box(sidecar,Vector3(.09,.56,-.11),Vector3(.95,.12,.95),ORANGE)
	_box(sidecar,Vector3(.15,.644,-.10),Vector3(.74,.09,.75),INK)
	for side: int in [-1,1]:
		_box(sidecar,Vector3(.14+side*.39,.69,-.10),Vector3(.105,.12,.78),ORANGE)
	_box(sidecar,Vector3(.13,.70,-.47),Vector3(.72,.12,.106),ORANGE)
	side_gate = _pivot(sidecar,Vector3(.17,.61,-.09))
	_box(side_gate,Vector3.ZERO,Vector3(.68,.065,.66),PAINT)
	for i in 4:
		_box(side_gate,Vector3((i-1.5)*.142,.043,0),Vector3(.047,.031,.61),STEEL)
	_hazard(sidecar,.45,.606,5,.131,.045)
	_box(sidecar,Vector3(.45,.84,-.32),Vector3(.16,.29,.16),BLUE)
	side_light = _tube(sidecar,Vector3(.45,.99,-.32),.072,.106,TEAL)

func _pose(phase: float,busy: bool,remote: bool,reduced: bool,dt: float) -> void:
	var p := clampf(phase,0.,1.)
	if reduced:
		p = .50 if busy else 0.
	var hold := smoothstep(.18,.50,p)*(1.-smoothstep(.76,1.,p)) if busy else 0.
	jaw.rotation.x = lerpf(-.30,.51,hold)
	for i in cylinder.size():
		var from := cylinder[i].position
		var goal := jaw.position+jaw.basis*Vector3(from.x,-.01,.90)
		var axis := Quaternion(Vector3.DOWN,(goal-from).normalized())
		cylinder[i].quaternion = axis
		pin[i].quaternion = axis
		pin[i].scale.y = from.distance_to(goal)/.98
	var drawn := smoothstep(0.,.39,p)
	input_scrap.visible = busy and p<.58
	var side_path := remote and sidecar.visible
	input_scrap.position = Vector3(lerpf(1.65,0.,drawn) if side_path else 0.,lerpf(1.25,.86,drawn) if side_path else lerpf(.76,.91,drawn),lerpf(-.62,.08,drawn) if side_path else lerpf(.94,.08,drawn))
	input_scrap.scale = Vector3.ONE*(1.-.44*smoothstep(.36,.59,p))
	for i in runners.size():
		if busy and not reduced:
			runners[i].rotation.x -= dt*lerpf(2.,6.,1.-hold)
	var rolling := 1. if reduced else smoothstep(.0,.54,1.4-output_left)
	out_bale.visible = output_left>0.
	out_bale.position = Vector3(lerpf(.33,1.09,rolling),.60,lerpf(-.26,.26,rolling))
	out_bale.scale = Vector3.ONE if reduced else Vector3.ONE*clampf(output_left*3.4,.75,1.)
	if sidecar.visible:
		side_gate.rotation.x = -.52*(1.-smoothstep(.05,.46,p)) if busy and remote and not reduced else 0.
	side_light.material_override = _material(AMBER if busy and remote else TEAL,true)
	pillar_light.material_override = _material((TEAL if remote else AMBER) if busy else GREEN,true)
	for i in meter.size():
		meter[i].material_override = _material((TEAL if remote else AMBER) if busy and p*5.>=i else BLUE,busy and p*5.>=i)

func _sound(y, clip: AudioStream, gain: float, pitch: float = 1.) -> void:
	if y.muted or last_sound>0. or voice.playing:
		return
	# No world ambience while idle and no thumps from unattended remote batches.
	if not is_visible_in_tree() or y.position.distance_squared_to(Vector2(global_position.x,global_position.z)) > SOUND_REACH*SOUND_REACH:
		return
	voice.stream = clip
	voice.volume_db = gain
	voice.pitch_scale = pitch
	voice.play()
	last_sound = .31

func sync(y,dt: float) -> void:
	if not built:
		return
	visible = y.phase=="day" and not y.indoors
	sidecar.visible = y.freight.press_upgraded
	var busy: bool = y.mass_pending>0 and y.phase=="day"
	var remote: bool = y.freight.active_origin>=0 or (busy and y.batch_port!=y.Port.MAIN)
	var left: float = y.process_left
	var duration: float = y._batch_duration(y.mass_pending) if busy else 1.
	var phase := clampf(1.-left/maxf(.05,duration),0.,1.) if busy else 0.
	var new_cycle := busy and (not was_busy or left>last_left+.05 or remote!=was_remote)
	last_sound = maxf(0.,last_sound-dt)
	output_left = maxf(0.,output_left-dt)
	if not visible or y.muted:
		voice.stop()
	if was_busy and (not busy or new_cycle):
		output_left = 1.4
		if not new_cycle and did_impact and (tail>.36 or not voice.playing):
			_sound(y,RELEASE,-23.,.98)
	if new_cycle:
		did_impact = false
		tail = 0.
		previous_progress = 0.
		if loaded_once and duration>=1.55 and phase<.18:
			_sound(y,INTAKE,-23.,1.02 if remote else .97)
	if busy:
		tail += dt
		if not did_impact and phase>=.48 and previous_progress<.48:
			did_impact = true
			sound_variant = (sound_variant+1)%COMPRESS.size()
			if loaded_once:
				_sound(y,COMPRESS[sound_variant],-16.5,1.01 if sound_variant==0 else .96)
	loaded_once = true
	_pose(phase,busy,remote,y.reduced,dt)
	previous_progress = phase
	was_busy = busy
	was_remote = remote
	last_left = left
