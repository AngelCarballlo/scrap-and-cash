extends RefCounted

# The night camera looks almost straight down. Faces tilt up; each silhouette
# and each telegraph must also read on the XZ plane, even from the back.
const JUMP_HEIGHT := 1.03
const INK := "#202236"
const IRON := "#465265"
const EDGE := "#93a9af"
const BONE := "#fff0bc"
const BRASS := "#ffbb50"
const COPPER := "#db7544"
const YELLOW := "#ffaf2b"
const JADE := "#64c592"
const OXIDE := "#257778"
const WINE := "#8a2942"
const VERMILION := "#ed4e4e"

var w
var kind: String
var carriage: Node3D
var body: Node3D
var head: Node3D
var shield: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var shutters: Array[Node3D] = []
var mantle: Array[Node3D] = []
var signals: Array[Node3D] = []
var eyes: Node3D

func build(view,model: Node3D,id: String) -> Array:
	w = view.w
	kind = id
	carriage = view._joint(model,Vector3.ZERO)
	body = view._joint(carriage,Vector3.UP*.85)
	if kind=="boss_spider":
		_spider()
	else:
		_boots(carriage)
		if kind=="boss_hammer":
			_hammer()
		else:
			_king()
	var halo: Node3D = view._joint(view.night_only,Vector3.ZERO)
	w._torus(halo,Vector3.ZERO,.90,.96,BRASS)
	halo.get_child(0).material_override = w._mat(BRASS,true)
	var bar: Sprite3D = w._combat_bar("#ff7464",false)
	model.hide()
	halo.hide()
	bar.hide()
	return [model,self,halo,bar]

# Build away from the scene tree. Only a single painted mesh per moving
# part survives, with its local origin at the pin; paired limbs share skins.
func _mount(parent: Node3D,parts: Node3D,at := Vector3.ZERO) -> MeshInstance3D:
	var pivot := MeshInstance3D.new()
	pivot.mesh = w.batches.bake(parts)
	parts.free()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func _light(parent: Node3D,at: Vector3,r: float,tint: String) -> Node3D:
	var lens: MeshInstance3D = w._cyl(parent,at,r,.042,tint,10)
	lens.material_override = w._mat(tint,true)
	return lens

func _wedge(p: Node3D,at: Vector3,size: Vector3,tint: String) -> MeshInstance3D:
	var shape := PrismMesh.new()
	shape.size = size
	var tooth := MeshInstance3D.new()
	tooth.mesh = shape
	tooth.material_override = w._mat(tint)
	p.add_child(tooth)
	tooth.position = at
	return tooth

func _boots(model: Node3D) -> void:
	var p := Node3D.new()
	w._cyl(p,Vector3(0,-.25,0),.24,.63,IRON,8)
	w._box(p,Vector3(0,-.59,.04),Vector3(.66,.34,.92),INK)
	w._box(p,Vector3(0,-.50,.22),Vector3(.63,.24,.63),EDGE)
	w._box(p,Vector3(0,-.27,.23),Vector3(.55,.38,.28),COPPER if kind=="boss_hammer" else WINE)
	for z in [-.27,0.,.27]:
		w._box(p,Vector3(0,-.74,z),Vector3(.69,.13,.20),IRON)
	var boot := _mount(model,p,Vector3(-.41,.80,0))
	legs.append(boot)
	var other := boot.duplicate() as Node3D
	model.add_child(other)
	other.position.x = .41
	legs.append(other)

# A factory press on work boots. The black/yellow crosshead swings from the
# right shoulder; its counterweight is the squat exhaust on the other side.
func _hammer() -> void:
	var p := Node3D.new()
	w._cyl(p,Vector3.ZERO,.64,.36,INK,10)
	w._box(p,Vector3(0,.52,-.08),Vector3(1.63,.98,1.15),"#af4930")
	w._box(p,Vector3(0,.74,-.08),Vector3(1.82,.38,1.32),YELLOW)
	w._box(p,Vector3(0,.39,.48),Vector3(1.28,.39,.22),INK)
	for i in 5:
		w._box(p,Vector3((i-2)*.22,.39,.60),Vector3(.10,.31,.06),EDGE)
	for x in [-.54,.50]:
		w._box(p,Vector3(x,.74,-.60),Vector3(.28,1.15,.42),IRON)
		w._cyl(p,Vector3(x,1.30,-.60),.205,.14,BRASS,8)
		w._cyl(p,Vector3(x,1.39,-.60),.145,.07,INK,8)
	w._cyl(p,Vector3(-.97,.91,-.33),.24,.74,IRON,10)
	w._cyl(p,Vector3(-.97,1.29,-.33),.26,.15,EDGE,10)
	w._cyl(p,Vector3(-.97,1.37,-.33),.19,.04,INK,10)
	_mount(body,p)

	# Hard hat with a rib down its centre, raised lip and angled work lamps.
	p = Node3D.new()
	w._box(p,Vector3.ZERO,Vector3(1.15,.72,.86),IRON)
	w._box(p,Vector3(0,0,.42),Vector3(1.11,.48,.21),INK)
	w._box(p,Vector3(0,.34,-.03),Vector3(1.21,.31,.96),YELLOW)
	w._box(p,Vector3(0,.25,.38),Vector3(1.36,.15,.32),BRASS)
	w._box(p,Vector3(0,.50,.02),Vector3(.24,.09,.83),BONE)
	var face := Node3D.new()
	for side in [-1,1]:
		w._box(p,Vector3(.59*side,0,0),Vector3(.11,.38,.44),COPPER)
		w._cyl(p,Vector3(.25*side,-.02,.52),.209,.067,COPPER,10).rotation.x = PI*.5
		w._cyl(face,Vector3(.25*side,-.02,.56),.15,.032,BONE,10).rotation.x = PI*.5
	head = _mount(body,p,Vector3(0,1.18,.32))
	eyes = _mount(head,face)
	eyes.material_override = w._mat("#ffda62",true)

	p = Node3D.new()
	w._cyl(p,Vector3.ZERO,.31,.47,IRON,10).rotation.z = PI*.5
	w._box(p,Vector3(0,-.38,.06),Vector3(.43,.64,.44),COPPER)
	w._box(p,Vector3(0,-.72,.18),Vector3(.63,.57,.67),INK)
	for i in 3:
		w._box(p,Vector3((i-1)*.20,-.77,.51),Vector3(.15,.43,.22),EDGE)
	w._box(p,Vector3(0,-.48,.21),Vector3(.68,.16,.71),YELLOW)
	arms.append(_mount(body,p,Vector3(-1.,.75,.08)))
	p = Node3D.new()
	w._cyl(p,Vector3.ZERO,.36,.63,IRON,10).rotation.z = PI*.5
	w._cyl(p,Vector3(.32,0,0),.25,.10,YELLOW,8).rotation.z = PI*.5
	w._cyl(p,Vector3(.38,0,0),.15,.07,INK,6).rotation.z = PI*.5
	w._box(p,Vector3(0,0,.75),Vector3(.36,.34,1.28),YELLOW)
	for x in [-.20,.20]:
		w._cyl(p,Vector3(x,.02,.72),.067,.87,EDGE,8).rotation.x = PI*.5
	w._box(p,Vector3(0,0,1.07),Vector3(.59,.51,.24),INK)
	var boom := _mount(body,p,Vector3(1.08,.78,0))
	arms.append(boom)

	p = Node3D.new()
	w._box(p,Vector3.ZERO,Vector3(1.06,.57,.67),IRON)
	for x in [-.54,.54]:
		w._box(p,Vector3(x,0,0),Vector3(.19,.71,.83),EDGE)
	w._box(p,Vector3(0,-.34,0),Vector3(1.18,.16,.74),INK)
	w._box(p,Vector3(0,.30,0),Vector3(.95,.11,.67),YELLOW)
	for i in 3:
		w._box(p,Vector3((i-1)*.304,.36,0),Vector3(.15,.054,.65),INK).rotation.y = -.32
	var ram := _mount(boom,p,Vector3(0,0,1.55))
	ram.name = "Tamper"
	var seam: MeshInstance3D = w._box(ram,Vector3(0,0,.35),Vector3(.80,.15,.049),BONE)
	seam.material_override = w._mat("#fff184",true)
	signals.append(seam)

# A live cable drum on two interleaved sets of four sprung legs. Its lids
# peel back like an iris: first a slit of white, then the whole winding.
func _spider() -> void:
	var p := Node3D.new()
	w._cyl(p,Vector3.ZERO,.71,.44,INK,12)
	w._cyl(p,Vector3(0,.15,-.28),.77,.38,OXIDE,12)
	for i in 3:
		w._cyl(p,Vector3(0,.36+i*.1,-.28),.64,.079,COPPER,12)
	w._cyl(p,Vector3(0,.63,-.28),.71,.12,IRON,12)
	w._cyl(p,Vector3(0,.70,-.28),.50,.08,BRASS,12)
	w._cyl(p,Vector3(0,.75,-.28),.43,.07,INK,12)
	_mount(body,p)
	signals.append(_light(body,Vector3(0,.80,-.28),.37,"#78fff0"))
	signals.append(_light(body,Vector3(0,.83,-.28),.20,"#fcffde"))
	p = Node3D.new()
	w._cyl(p,Vector3(0,.06,-.34),.39,.17,OXIDE,8).scale.z = 1.10
	w._cyl(p,Vector3(0,.13,-.34),.355,.13,JADE,8).scale.z = 1.06
	w._box(p,Vector3(0,.20,-.41),Vector3(.09,.046,.49),BONE)
	w._cyl(p,Vector3.ZERO,.112,.41,BRASS,8).rotation.z = PI*.5
	var lid := _mount(body,p)
	for i in 4:
		var angle := (i+.5)*PI*.5
		var petal := lid
		if i>0:
			petal = lid.duplicate() as MeshInstance3D
			body.add_child(petal)
		petal.name = "Shutter%d"%i
		petal.rotation.y = angle
		petal.position = Vector3(0,.69,-.28)+Vector3.BACK.rotated(Vector3.UP,angle)*.735
		shutters.append(petal)

	var face := Node3D.new()
	p = Node3D.new()
	w._box(p,Vector3.ZERO,Vector3(1.13,.53,.73),OXIDE)
	w._box(p,Vector3(0,.1,.24),Vector3(1.20,.50,.32),INK)
	for side in [-1,1]:
		for i in 2:
			var at := Vector3((.185+i*.292)*side,.11-i*.064,.41)
			var r := .18-i*.055
			w._cyl(p,at,r,.10,JADE,10).rotation.x = PI*.5
			w._cyl(face,at+Vector3.BACK*.06,r*.72,.05,BONE,10).rotation.x = PI*.5
		var claw := _wedge(p,Vector3(side*.32,-.24,.39),Vector3(.23,.44,.28),BRASS)
		claw.rotation.z = PI-side*.36
	head = _mount(body,p,Vector3(0,.23,.64))
	eyes = _mount(head,face)
	eyes.material_override = w._mat("#ff616e",true)

	# Pair both skins once, then reuse the pair around the drum.
	p = Node3D.new()
	w._box(p,Vector3(0,.16,.34),Vector3(.23,.22,.85),IRON).rotation.x = -.46
	w._box(p,Vector3(0,.26,.40),Vector3(.15,.16,.69),BRASS).rotation.x = -.46
	var femur := _mount(body,p)
	p = Node3D.new()
	w._box(p,Vector3(0,-.52,.23),Vector3(.18,1.19,.18),EDGE).rotation.x = -.42
	w._box(p,Vector3(0,-.27,.13),Vector3(.28,.65,.32),OXIDE).rotation.x = -.42
	w._cyl(p,Vector3.ZERO,.202,.33,JADE,8).rotation.z = PI*.5
	for x in [-.17,.17]:
		w._cyl(p,Vector3(x,0,0),.112,.055,INK,6).rotation.z = PI*.5
	w._box(p,Vector3(0,-1.03,.46),Vector3(.22,.28,.21),INK).rotation.x = -.42
	w._box(p,Vector3(0,-.93,.42),Vector3(.226,.10,.23),BRASS).rotation.x = -.42
	var knee := _mount(femur,p,Vector3(0,.34,.68))
	for i in 8:
		var leg := femur
		if i>0:
			leg = femur.duplicate() as MeshInstance3D
			body.add_child(leg)
		leg.get_child(0).name = "Knee%d"%i
		leg.position = Vector3.BACK.rotated(Vector3.UP,_bearing(i))*.61
		legs.append(leg)

func _bearing(i: int) -> float:
	return (.63+(i%4)*.68)*(-1. if i<4 else 1.)

# An old furnace in a riveted red mantle. Crown teeth lean back so the
# three-pronged silhouette and the dark gap between them survive overhead.
func _king() -> void:
	var p := Node3D.new()
	w._cyl(p,Vector3(0,.30,-.10),.84,.93,WINE,10)
	w._cyl(p,Vector3(0,.04,-.10),.88,.18,BRASS,10)
	w._cyl(p,Vector3(0,.67,-.10),.93,.29,VERMILION,10)
	w._cyl(p,Vector3(0,.85,-.10),.76,.13,BRASS,10)
	for side in [-1,1]:
		w._box(p,Vector3(side*.42,.29,-.62),Vector3(.76,1.29,.34),WINE).rotation.x = .49
		w._box(p,Vector3(side*.42,-.22,-.91),Vector3(.77,.14,.36),BRASS).rotation.x = .49
		w._box(p,Vector3(side*.39,.50,.60),Vector3(.15,.93,.14),BRASS).rotation.z = -side*.74
	w._cyl(p,Vector3(0,.32,.76),.24,.16,INK,8).rotation.x = PI*.5
	w._cyl(p,Vector3(0,.32,.86),.14,.11,BRASS,6).rotation.x = PI*.5
	_mount(body,p)

	p = Node3D.new()
	w._box(p,Vector3.ZERO,Vector3(1.01,.71,.78),IRON)
	w._box(p,Vector3(0,.04,.37),Vector3(.98,.41,.19),INK)
	w._box(p,Vector3(0,.34,.21),Vector3(1.40,.25,.57),BRASS)
	w._box(p,Vector3(0,.41,-.09),Vector3(1.12,.14,.54),WINE)
	var face := Node3D.new()
	for i in [-1,0,1]:
		var peak := _wedge(p,Vector3(i*.52,.73,.34),Vector3(.50,.75 if i else .99,.27),BRASS)
		peak.rotation.z = -.28*i
		w._box(p,Vector3(.21*i,-.25,.36),Vector3(.12,.27,.12),EDGE)
		if i:
			w._box(face,Vector3(i*.224,.05,.48),Vector3(.32,.128,.05),BONE).rotation.z = .26*i
	w._box(p,Vector3(0,.50,.51),Vector3(.32,.32,.10),INK).rotation.z = PI*.25
	w._box(p,Vector3(0,.50,.58),Vector3(.22,.22,.07),VERMILION).rotation.z = PI*.25
	head = _mount(body,p,Vector3(0,1.28,.30))
	eyes = _mount(head,face)
	eyes.material_override = w._mat("#ff8268",true)

	for side in [-1,1]:
		p = Node3D.new()
		w._box(p,Vector3(0,-.28,.02),Vector3(.43,.74,.43),INK)
		w._cyl(p,Vector3(0,-.51,.03),.36,.40,IRON,8)
		w._cyl(p,Vector3(0,-.38,.03),.38,.12,BRASS,8)
		w._box(p,Vector3(0,-.77,.08),Vector3(.54,.32,.54),WINE)
		for i in 3:
			w._box(p,Vector3((i-1)*.18,-.79,.32),Vector3(.138,.30,.15),BRASS)
		arms.append(_mount(body,p,Vector3(side*.95,.68,.10)))
		p = Node3D.new()
		w._cyl(p,Vector3.ZERO,.52,.33,BRASS,8)
		w._cyl(p,Vector3(0,.18,0),.48,.29,VERMILION,8)
		w._cyl(p,Vector3(0,.33,0),.28,.065,INK,8)
		w._cyl(p,Vector3(0,.38,0),.19,.08,BRASS,6)
		for i in 3:
			var x: float = side*(i-1)*.20
			w._box(p,Vector3(x,.08,-.53),Vector3(.18,.22,.88-.16*i),WINE)
			w._box(p,Vector3(x,.10,-.92+.08*i),Vector3(.196,.25,.23),BRASS)
		var flap := _mount(body,p,Vector3(side*.96,.94,0))
		flap.name = "Mantle%d"%mantle.size()
		mantle.append(flap)

	# Tower shield with a cog boss and three independently readable cells.
	p = Node3D.new()
	for i in 3:
		var tint: String = [INK,BRASS,"#42648b"][i]
		var width := 1.20-.14*i
		w._box(p,Vector3(0,.14,i*.068),Vector3(width,1.07-.12*i,.19),tint)
		var point := _wedge(p,Vector3(0,-.48+.06*i,i*.068),Vector3(width,.58-.04*i,.184),tint)
		point.rotation.z = PI
	for i in 4:
		w._box(p,Vector3(0,.11,.235),Vector3(.17,.66,.09),BRASS).rotation.z = i*PI*.25
	w._cyl(p,Vector3(0,.11,.29),.23,.09,IRON,8).rotation.x = PI*.5
	w._cyl(p,Vector3(0,.11,.34),.14,.06,BRASS,6).rotation.x = PI*.5
	shield = _mount(arms[0],p,Vector3(-.22,-.85,.64))
	for i in 3:
		var cell: MeshInstance3D = w._box(shield,Vector3((i-1)*.27,.49,.24),Vector3(.185,.085,.045),BONE)
		cell.material_override = w._mat("#baf8ff",true)
		signals.append(cell)

# Read the existing raid clocks. No tweens or independent attack countdowns:
# pausing, a stun or a change of playback speed cannot desynchronise the hit.
func pose(t: float,action: String,reduced: bool,unit: Dictionary) -> void:
	var stunned := action=="idle"
	var walking := action in ["walk","dash"]
	var stride := sin(t*(11. if action=="dash" else 6.)) if walking and not reduced else 0.
	body.position.y = .85+.057*absf(stride)
	body.rotation = Vector3.ZERO
	head.rotation.y = .068*sin(t*3.) if walking and not reduced else 0.
	if kind=="boss_spider":
		_spin(unit,t,reduced,stunned)
	else:
		for i in 2:
			var step := stride*(1. if i else -1.)
			legs[i].rotation.x = .33*step
			legs[i].position.y = .80+.095*maxf(0.,step)
		if kind=="boss_hammer":
			_swing(unit,stride,reduced)
		else:
			_command(unit,stride,reduced)
	if stunned:
		body.position.y -= .12
		head.rotation.x += .46
	elif not reduced and unit.get("flash",0.)>0.:
		body.rotation.x -= .12

# Leave the raid's origin and the touch target alone. Broad machines
# plant their feet just outside the intact panel; the spider arcs over it.
func gate_pose(unit: Dictionary,raid,reduced: bool) -> void:
	carriage.position = Vector3.ZERO
	if unit.state not in ["approach","breach","cross"]:
		return
	var offset: Vector2 = unit.at-raid.raid_ports[unit.panel]
	var outside := offset.dot(raid.normal(unit.panel))
	if kind=="boss_spider":
		if unit.state=="cross" and not reduced:
			carriage.position.y = JUMP_HEIGHT*sin(PI*clampf((.39-outside)/.91,0.,1.))
	elif unit.state=="cross":
		carriage.position.z = -.85*smoothstep(-.52,.39,outside)
	else:
		carriage.position.z = -.85*(1.-smoothstep(.39,2.50,outside))

func _swing(unit: Dictionary,stride: float,reduced: bool) -> void:
	var pending: bool = unit.get("state","")=="breach" and unit.get("slam_pending",false)
	var left: float = unit.get("windup",0.)
	var raise := 0.
	var drop := smoothstep(3.37,3.8,unit.get("ability_wait",0.))
	if pending:
		raise = 1. if reduced else (1.-smoothstep(.36,.8,left))*smoothstep(0.,.16,left)
		drop = 0. if reduced else 1.-smoothstep(0.,.16,left)
	elif reduced:
		drop = float(drop>.01)
	elif unit.get("state","")=="breach":
		# Short, unlit taps between the heavy blows.
		var delay: float = unit.get("delay",0.)
		raise = .39*(1.-smoothstep(.13,.41,delay))*smoothstep(.0,.13,delay)
		drop = maxf(drop,smoothstep(.57,.78,delay))
	body.rotation.x = .22*drop-.16*raise
	body.rotation.z = .085*raise-.076*drop
	head.rotation.x = -1.12-.12*raise-.20*drop
	arms[0].rotation.x = -.31+.19*stride-.20*raise
	arms[1].rotation.x = -.46+.08*stride-2.04*raise+1.23*drop
	arms[1].rotation.y = .21-.60*raise-.54*drop
	signals[0].visible = pending

func _spin(unit: Dictionary,t: float,reduced: bool,stunned: bool) -> void:
	var left: float = unit.get("ability_wait",1.3)
	var jam := maxf(1.-smoothstep(.13,.83,left),smoothstep(4.4,4.87,left))
	var tuck := 1. if unit.get("state","")=="cross" else 0.
	var dashing: bool = unit.get("dash",0.)>0.
	if reduced:
		jam = float(jam>.045)
	for lid in shutters:
		lid.rotation.x = .34+jam*1.97
	for light in signals:
		light.visible = jam>.045
	body.position.y += .18*jam+.44*tuck
	head.rotation.x = -.87-.18*jam
	var stride := sin(t*(18. if dashing else 12.)) if not reduced and not stunned else 0.
	for i in 8:
		var step := stride*(1. if (i+i/4)%2 else -1.)
		var rise := maxf(0.,step)
		legs[i].rotation.y = _bearing(i)+.18*step
		legs[i].rotation.x = -.29*rise-.62*tuck+.14*jam
		legs[i].get_child(0).rotation.x = .22*rise+.81*tuck

func _command(unit: Dictionary,stride: float,reduced: bool) -> void:
	var stage: int = unit.get("boss_stage",0)
	var charge := 0.
	if unit.get("state","") in ["approach","cross","inside"]:
		charge = 1.-smoothstep(.1,.62,unit.get("ability_wait",1.3))
		if reduced:
			charge = float(charge>.1)
	var dash := float(unit.get("dash",0.)>0.)
	body.position.y -= .17*charge
	body.rotation.x = .32*dash-.19*charge
	head.rotation.x = -1.21-.25*dash+.11*charge
	arms[0].rotation.x = -1.35-.46*dash+.16*charge
	arms[1].rotation.x = -.26+.26*stride-.92*charge
	shield.rotation.x = -.08+.51*dash
	for i in 2:
		var spread := 1. if stage>i else 0.
		var side := 1. if i else -1.
		mantle[i].rotation.y = -side*(.04+spread*.95+.30*charge)
		mantle[i].rotation.x = .12+.46*spread
		mantle[i].position.x = side*(.96+.16*spread)
	for i in signals.size():
		signals[i].visible = int(unit.get("shield",0))>i*2

func collapse(f: float) -> void:
	# Sink into a compact cold heap instead of scattering humanoid limbs.
	eyes.hide()
	for light in signals:
		light.hide()
	var fall := smoothstep(0.,.83,f)
	body.position.y = .85-.48*fall
	body.rotation = Vector3(.20*fall,0.,-.16*fall)
	head.rotation.x = -.57+.89*fall
	if kind=="boss_spider":
		carriage.position.y = minf(carriage.position.y,JUMP_HEIGHT*(1.-fall))
		for leg in legs:
			leg.rotation.x = -.20*fall
			leg.get_child(0).rotation.x = 1.42*fall
		for lid in shutters:
			lid.rotation.x = .34
	else:
		for i in 2:
			legs[i].rotation.x = 1.25*fall
			legs[i].position.y = .80-.23*fall
			arms[i].rotation.x = -.31*fall
		if shield:
			shield.hide()
