extends Node3D
const Raid = preload("res://scripts/yard_raids.gd")
const Firefly = preload("res://scripts/firefly.gd")
const WIRE = preload("res://assets/parts/wire.gdshader")
var w
var panels := []
var fence_variants := []
var fence_meshes := {}
var displayed_fence_tier := -1
var story_debris := Node3D.new()
var towers := []
var agents := []
var effects := {}
var civic_effects := {}
var automatic_gates := {}
var night_only := Node3D.new()
var legacy_fence := Node3D.new()
var legacy_posts := Node3D.new()
var legacy_night := Node3D.new()
var clock := 0.
var actor
var story_crew: Array = []
var story := -1.
var previous_night := false
var death_props: Array[Node3D] = []

func _at(p: Vector2,y := 0.) -> Vector3:
	return Vector3(p.x,y,p.y)

func _glow(parent: Node3D,at: Vector3,tint: String,radius: float,energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(tint)
	l.omni_range = radius
	l.light_energy = energy
	parent.add_child(l)

func _wire(parent: Node3D,span: float) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(span,1.42)
	var m := ShaderMaterial.new()
	m.shader = WIRE
	m.set_shader_parameter("span",span)
	var net := MeshInstance3D.new()
	net.mesh = mesh
	net.material_override = m
	net.position.y = .77
	net.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(net)
	for y in [.10,1.51]:
		w._box(parent,Vector3(0,y,0),Vector3(span,.057,.058),"#54676b")

func _reinforced(length: float,tier: int) -> Mesh:
	var key := Vector2(length,tier)
	if fence_meshes.has(key):
		return fence_meshes[key]
	var section := Node3D.new()
	var count := ceili(length/1.2)
	var width := length/count
	for j in count:
		var x := (j+.5)*width-length*.5
		if tier==1:
			for bar in 5:
				w._box(section,Vector3(x+(bar-2)*width*.18,.81,0),Vector3(.09,1.52,.13),"#607b84")
			for rail: float in [.15,.78,1.50]:
				w._box(section,Vector3(x,rail,.063),Vector3(width-.025,.12,.10),"#b4a07a")
		else:
			w._box(section,Vector3(x,.86,0),Vector3(width-.035,1.65,.18),"#354f61")
			w._box(section,Vector3(x,1.53,.115),Vector3(width-.07,.14,.08),"#d5a257")
			w._box(section,Vector3(x,.75,.115),Vector3(.12,1.34,.08),"#879b9b").rotation.z = .38
	fence_meshes[key] = w.batches.bake(section)
	section.free()
	return fence_meshes[key]

func _fence(parent: Node3D,length: float):
	var basic := Node3D.new()
	parent.add_child(basic)
	_wire(basic,length)
	var armor := MeshInstance3D.new()
	parent.add_child(armor)
	armor.hide()
	fence_variants.append([basic,armor,length])

func _span(a: Vector2,b: Vector2,index := -1) -> void:
	var root := Node3D.new()
	legacy_fence.add_child(root)
	root.position = _at((a+b)*.5)
	root.rotation.y = -(b-a).angle()
	var length := a.distance_to(b)
	var is_gate := index in Raid.AUTO_GATES
	var frames := 1 if is_gate else ceili(length/2.95)
	for j in range(frames+1):
		var x := length*(float(j)/frames-.5)
		w._cyl(root,Vector3(x,.84,0),.059,1.68,"#354753",8)
		w._cyl(root,Vector3(x,1.68,0),.077,.10,"#d69250",8)
	if is_gate:
		for side: int in [-1,1]:
			w._box(root,Vector3(side*length*.5,1.76,0),Vector3(.14,3.52,.17),"#354753")
			w._box(root,Vector3(side*length*.5,3.30,.11),Vector3(.20,.24,.14),"#d69250")
		w._box(root,Vector3(0,3.49,0),Vector3(length+.18,.15,.19),"#354753")
	w.batches.scenery(root,0)
	if index<0 and not is_gate:
		_fence(root,length)
		return
	var section := Node3D.new()
	root.add_child(section)
	_fence(section,length)
	if is_gate:
		var lamp = w._box(root,Vector3(0,3.31,.13),Vector3(.26,.12,.08),"#6cddbc")
		automatic_gates[index] = [section,lamp]
	if index==Raid.HOUSE_GATE:
		return
	var tear := Node3D.new()
	root.add_child(tear)
	for side in [-1,1]:
		var strip := Node3D.new()
		tear.add_child(strip)
		strip.position = Vector3(side*((length-Raid.TORN_END)*.5),.018,0)
		strip.rotation.z = side*.16
		_wire(strip,Raid.TORN_END)
	var marker = w._box(root,Vector3(-length*.5,1.78,0),Vector3(.22,.19,.22),"#ee8864")
	var bar = w._combat_bar("#ff9767",true)
	bar.position = root.position+Vector3.UP*2.15
	panels.append([section,tear,marker,bar])
	w._register_meshes("mend_%d" % index,root)
	var plank := Node3D.new()
	legacy_night.add_child(plank)
	plank.position = root.position+_at(Raid.normal(index)*1.57,-.16)
	plank.rotation.y = root.rotation.y
	for k in range(10):
		w._box(plank,Vector3(0,.01,k*.32-1.44),Vector3(1.46,.16,.297),"#704935" if k%2 else "#875c40")
	for side in [-1,1]:
		w._box(plank,Vector3(side*.58,-.12,0),Vector3(.14,.2,3.54),"#283644")

	w.batches.scenery(plank,0)

func build(world) -> void:
	w = world
	w.stage.add_child(self)
	add_child(night_only)
	add_child(legacy_fence)
	add_child(legacy_posts)
	night_only.add_child(legacy_night)
	for span in Raid.fence_spans():
		_span(span[0],span[1],span[2])
	for p: Vector2 in Raid.PADS:
		var pad := Node3D.new()
		legacy_posts.add_child(pad)
		pad.position = _at(p)
		towers.append(pad)
	_glow(night_only,Vector3(-4.2,2.4,8.35),"#ffbf57",4.6,3.)
	_glow(night_only,Vector3(3.2,2.1,8.0),"#ff9b48",3.9,1.7)
	actor = _agent(false,"runner")
	story_crew.append(_agent(true,"brute"))
	story_crew.append(_agent(false,"dasher"))
	night_only.add_child(story_debris)
	for i in 12:
		var scrap: MeshInstance3D = w._box(story_debris,Vector3.ZERO,Vector3(.07,.08,.28+.075*(i%4)),"#b0a387" if i%3==0 else "#5c797d")
		scrap.rotation.z = .8*i
	story_debris.hide()
	night_only.hide()

func _post(pad: Node3D,kind: int,disabled := false) -> void:
	for old in pad.get_children():
		pad.remove_child(old)
		old.queue_free()
	if pad.has_meta("post_light"):
		var previous_light: Node3D = pad.get_meta("post_light")
		if is_instance_valid(previous_light):
			previous_light.hide()
			previous_light.queue_free()
		pad.remove_meta("post_light")
	pad.set_meta("wall",pad.position.y>1.)
	pad.set_meta("type",kind)
	pad.set_meta("disabled",disabled)
	var broken: bool = pad==towers[0] and kind==0
	if not kind and not broken:
		return
	var tint: String = "#8b6352" if disabled else Raid.TINT[kind]
	if pad.position.y>1.:
		_wall_post(pad,kind,tint,disabled)
		return
	w._cyl(pad,Vector3.UP*.13,.5,.26,"#263546",8)
	w._cyl(pad,Vector3.UP*.29,.41,.09,"#b9743a",8)
	w._cyl(pad,Vector3.UP*.74,.23,.96,"#334456",10)
	for i in 4:
		w._cyl(pad,Vector3.UP*(.46+.16*i),.32,.081,"#c87239",12)
	if broken:
		for i in 3:
			w._torus(pad,Vector3.UP*(1.1+.13*i),.23,.32,"#714431")
			pad.get_child(-1).rotation.z = .14+i*.19
		w._box(pad,Vector3(0,.82,.29),Vector3(.32,.43,.09),"#352923")
		for side in [-1,1]:
			w._box(pad,Vector3(0,.82,.35),Vector3(.05,.35,.04),"#ff6944").rotation.z = side*.64
		return
	match kind:
		1:
			for i in 3:
				w._torus(pad,Vector3.UP*(1.12+.17*i),.23-i*.04,.32-i*.04,tint)
				pad.get_child(-1).material_override = w._mat(tint,not disabled)
		2:
			w._box(pad,Vector3.UP*1.3,Vector3(.86,.61,.45),"#34313b")
			w._box(pad,Vector3(0,1.32,.24),Vector3(.69,.45,.06),tint).material_override = w._mat(tint,not disabled)
		3:
			for side in [-1,1]:
				w._cyl(pad,Vector3(side*.32,1.32,0),.29,.19,tint).rotation.z = PI/2.
	w._cyl(pad,Vector3.UP*1.59,.135,.2,tint).material_override = w._mat(tint,not disabled)
	if disabled:
		w._box(pad,Vector3(0,.82,.35),Vector3(.34,.075,.05),"#e68c57").rotation.z = -.48
		return
	var aura := Node3D.new()
	pad.set_meta("post_light",aura)
	legacy_night.add_child(aura)
	aura.position = pad.position
	_glow(aura,Vector3.UP*1.76,tint,3.25,1.65)

func _wall_post(pad: Node3D,kind: int,tint: String,disabled: bool) -> void:
	# Two jaws grip the upper rail; the signal is on top for the overhead camera.
	var steel := Node3D.new()
	w._box(steel,Vector3(0,.12,0),Vector3(.94,.24,.84),"#303e4d")
	for side in [-1,1]:
		w._box(steel,Vector3(0,-.28,side*.19),Vector3(.68,.77,.15),"#59707c")
		w._box(steel,Vector3(0,-.42,side*.28),Vector3(.84,.12,.10),"#e59437")
		w._box(steel,Vector3(side*.48,.18,0),Vector3(.11,.35,.92),"#e7a250")
		for end in [-1,1]:
			w._cyl(steel,Vector3(side*.47,.39,end*.29),.058,.09,"#384e55",6)
	w._cyl(steel,Vector3.UP*.31,.43,.20,"#152536",10)
	match kind:
		1:
			w._cyl(steel,Vector3.UP*.68,.23,.69,"#364359",10)
			for i in 3:
				w._torus(steel,Vector3.UP*(.50+i*.18),.22,.39,"#d0783f")
			w._torus(pad,Vector3.UP*.98,.29,.45,tint)
			pad.get_child(-1).material_override = w._mat(tint,not disabled)
			w._cyl(pad,Vector3.UP*1.07,.15,.22,tint,8).material_override = w._mat(tint,not disabled)
		2:
			w._box(steel,Vector3.UP*.61,Vector3(.84,.56,.63),"#39444f")
			for side in [-1,1]:
				w._box(steel,Vector3(side*.43,.58,0),Vector3(.14,.37,.31),"#c58536")
			for i in 3:
				var lamp: MeshInstance3D = w._box(pad,Vector3(0,.84-i*.10,.12+i*.11),Vector3(.64,.145,.16),tint)
				lamp.material_override = w._mat(tint,not disabled)
				lamp.rotation.x = -.52
		3:
			for side in [-1,1]:
				w._cyl(steel,Vector3(side*.31,.65,0),.32,.56,"#53485d",8)
				w._cyl(pad,Vector3(side*.31,.96,0),.27,.1,tint,8).material_override = w._mat(tint,not disabled)
				w._cyl(steel,Vector3(side*.31,1.02,0),.11,.07,"#493c56",8)
	var shell := MeshInstance3D.new()
	shell.mesh = w.batches.bake(steel)
	steel.free()
	pad.add_child(shell)
	if disabled:
		var mark := _joint(pad,Vector3.UP*1.24)
		mark.name = "Outage"
		for sign_ in [-1,1]:
			var bar = w._box(mark,Vector3.ZERO,Vector3(1.13,.09,.16),"#ff6844")
			bar.rotation.y = sign_*.785
			bar.material_override = w._mat("#ff6844",true)

func _joint(parent: Node3D,at: Vector3) -> Node3D:
	var joint := Node3D.new()
	parent.add_child(joint)
	joint.position = at
	return joint

func _agent(big: bool,kind := "runner") -> Array:
	var model := Node3D.new()
	night_only.add_child(model)
	model.name = "Raider_"+kind
	if kind=="firefly":
		return Firefly.build(self,model)
	var boss := kind.begins_with("boss_")
	var archetype: String = {"boss_hammer":"brute","boss_spider":"dasher","boss_king":"shield"}.get(kind,kind)
	var color: String = {"runner":"#bd634c","brute":"#905773","dasher":"#d4a449","sapper":"#729363","shield":"#577f9f","amphibian":"#4d8c92","skimmer":"#785fa1"}.get(archetype,"#bd634c")
	var dark := "#253044"
	var steel := "#667c83"
	var edge := "#d4b28b"
	var shape := 1.24 if big else (.88 if kind=="dasher" else 1.0)
	var body := _joint(model,Vector3(0,.72,0))
	body.scale.x = shape
	w._box(body,Vector3(0,.25,0),Vector3(.62,.54,.42),color)
	w._box(body,Vector3(0,.22,.23),Vector3(.48,.33,.10),dark)
	w._box(body,Vector3(0,.07,.29),Vector3(.49,.08,.05),edge)
	for side in [-1,1]:
		w._box(body,Vector3(side*.24,.44,.12),Vector3(.13,.19,.31),steel)
	var head := _joint(body,Vector3(0,.64,0))
	# Masked salvage bandits, no recycled daytime worker faces.
	w._box(head,Vector3(0,.18,0),Vector3(.64,.52,.57),color)
	w._box(head,Vector3(0,.18,.30),Vector3(.55,.36,.15),dark)
	w._box(head,Vector3(0,.39,.19),Vector3(.69,.10,.43),color)
	w._box(head,Vector3(0,.10,.39),Vector3(.36,.09,.04),steel)
	for side in [-1,1]:
		w._cyl(head,Vector3(side*.137,.25,.39),.112,.055,edge,10).rotation.x = PI*.5
		var lens: MeshInstance3D = w._cyl(head,Vector3(side*.137,.25,.425),.074,.022,"#ff572c",10)
		lens.rotation.x = PI*.5
		lens.material_override = w._mat("#ff572c",true)
		w._cyl(head,Vector3(side*.34,.18,0),.10,.08,dark,8).rotation.z = PI*.5
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	for side in [-1,1]:
		var arm := _joint(body,Vector3(side*.36,.40,0))
		arms.append(arm)
		w._box(arm,Vector3(0,-.17,0),Vector3(.22,.35,.24),color)
		w._box(arm,Vector3(0,-.34,.04),Vector3(.23,.18,.25),steel)
		w._box(arm,Vector3(0,-.47,.06),Vector3(.23,.17,.24),dark)
		var leg := _joint(model,Vector3(side*.17,.70,0))
		legs.append(leg)
		w._box(leg,Vector3(0,-.24,0),Vector3(.24,.45,.26),dark)
		w._box(leg,Vector3(0,-.42,.09),Vector3(.26,.18,.25),steel)
		w._box(leg,Vector3(0,-.59,.08),Vector3(.32,.23,.43),dark)
	var equipment := _joint(body,Vector3(0,.20,-.26))
	var shield: Node3D = null
	match archetype:
		"runner":
			w._box(equipment,Vector3(0,0,0),Vector3(.34,.36,.22),"#82533e")
			w._box(arms[1],Vector3(0,-.50,.24),Vector3(.075,.52,.08),"#8b9b9b").rotation.x = .55
			w._box(arms[1],Vector3(0,-.30,.42),Vector3(.18,.09,.08),"#8b9b9b").rotation.x = .55
		"brute":
			w._box(head,Vector3(0,.45,0),Vector3(.70,.17,.58),"#b28a79")
			for side in [-1,1]:
				w._box(body,Vector3(side*.39,.42,0),Vector3(.34,.29,.42),steel)
				w._box(arms[0 if side<0 else 1],Vector3(0,-.42,.03),Vector3(.31,.28,.33),"#a7856e")
			model.scale = Vector3.ONE*1.19
		"dasher":
			for side in [-1,1]:
				w._cyl(equipment,Vector3(side*.19,.12,-.05),.13,.46,steel,8)
				w._cyl(equipment,Vector3(side*.19,-.13,-.05),.10,.08,"#ffb74f",8).material_override = w._mat("#ffb74f",true)
			for leg in legs:
				w._box(leg,Vector3(0,-.54,-.17),Vector3(.26,.23,.20),color)
			head.scale = Vector3(.91,.91,.91)
		"sapper":
			w._box(equipment,Vector3(0,.12,-.07),Vector3(.52,.57,.34),color)
			for side in [-1,1]:
				w._cyl(equipment,Vector3(side*.14,.12,-.26),.09,.39,"#c0aa74",8)
			w._box(arms[1],Vector3(0,-.48,.23),Vector3(.15,.54,.13),edge).rotation.x = .65
			w._box(arms[1],Vector3(0,-.30,.46),Vector3(.37,.19,.19),steel)
		"amphibian":
			for side in [-1,1]:
				w._box(equipment,Vector3(side*.37,.02,-.16),Vector3(.26,.26,.88),"#37676e")
				w._box(legs[0 if side<0 else 1],Vector3(0,-.55,.13),Vector3(.31,.10,.55),"#d0a56a")
			w._box(head,Vector3(0,.43,.13),Vector3(.72,.12,.58),"#526f74")
		"skimmer":
			for limb in legs+arms:
				limb.hide()
			head.position.y = .34
			head.scale = Vector3.ONE*.82
			for side in [-1,1]:
				w._box(body,Vector3(side*.48,.30,-.03),Vector3(.56,.07,.28),"#a07eaa")
				w._cyl(body,Vector3(side*.70,.39,-.06),.21,.17,dark,12)
				w._torus(body,Vector3(side*.70,.44,-.06),.16,.22,"#805797")
				w._cyl(body,Vector3(side*.70,.27,-.06),.09,.06,"#e7b5ff",10).material_override = w._mat("#e7b5ff",true)
		"shield":
			shield = _joint(arms[0],Vector3(0,-.33,.22))
			w._box(shield,Vector3(-.08,0,.03),Vector3(.60,.78,.14),steel)
			w._box(shield,Vector3(-.08,0,.12),Vector3(.46,.61,.07),color)
			w._box(shield,Vector3(-.08,.06,.17),Vector3(.09,.47,.045),edge)
			w._box(shield,Vector3(-.08,.06,.18),Vector3(.34,.09,.045),edge)
	if boss:
		model.scale = Vector3.ONE*1.91
		w._box(head,Vector3(0,.52,0),Vector3(.76,.13,.56),"#e4ad55")
		if kind=="boss_hammer":
			w._box(arms[1],Vector3(0,-.45,.42),Vector3(.15,.83,.15),"#ad8e64")
			w._box(arms[1],Vector3(0,-.80,.42),Vector3(.70,.34,.38),"#586671")
		elif kind=="boss_spider":
			for limb in arms+legs:
				limb.hide()
			head.position=Vector3(0,.14,.29)
			var lens = w._cyl(head,Vector3(0,.2,.44),.13,.09,"#ff331c")
			lens.rotation.x=PI/2
			lens.material_override=w._mat("#ff331c",true)
			for side in [-1,1]:
				for j in 4:
					var hip := _joint(body,Vector3(side*.28,.14,(j-1.5)*.24))
					hip.add_to_group("spider_leg")
					hip.rotation.y=side*(j-1.5)*.48
					w._box(hip,Vector3(side*.34,.19,0),Vector3(.84,.15,.18),steel).rotation.z=side*.51
					w._box(hip,Vector3(side*.84,-.16,0),Vector3(.16,1.13,.15),dark).rotation.z=side*.34
					w._cyl(hip,Vector3(side*.65,.35,0),.14,.21,color,8).rotation.x=PI/2
		else:
			if shield:
				shield.scale = Vector3(1.48,1.32,1.)
			for i in 5:
				w._box(head,Vector3((i-2)*.154,.66,0),Vector3(.105,.32 if i%2==0 else .19,.13),"#ffc052")
	var halo := Node3D.new()
	night_only.add_child(halo)
	w._torus(halo,Vector3.ZERO,.45,.51,color)
	halo.get_child(0).material_override = w._mat(color,true)
	var bar: Sprite3D = w._combat_bar("#ff7464",false)
	model.hide()
	halo.hide()
	bar.hide()
	return [model,{"body":body,"head":head,"arms":arms,"legs":legs,"shield":shield,"kind":kind},halo,bar]

func _pose_agent(a: Array,t: float,action: String,reduced: bool,flash := 0.0) -> void:
	var model: Node3D = a[0]
	var rig: Dictionary = a[1]
	var body: Node3D = rig.body
	var head: Node3D = rig.head
	var arms: Array = rig.arms
	var legs: Array = rig.legs
	var cycle := t*(15.0 if action=="dash" else 9.0)
	var swing := sin(cycle)
	var stride := .72 if action=="dash" else .42
	var walking := action in ["walk","dash","sneak"]
	if reduced:
		swing = 0.
	body.position.y = .72+(.04*absf(swing) if walking else 0.)
	body.rotation.x = (-.23 if action=="dash" else (-.15 if action=="sneak" else 0.))
	head.rotation.y = .09*sin(t*3.) if not reduced else 0.
	for i in 2:
		var arm: Node3D = arms[i]
		var leg: Node3D = legs[i]
		var side := 1.0 if i==0 else -1.0
		leg.rotation.x = side*swing*stride if walking else 0.
		arm.rotation.x = -side*swing*stride if walking else -.12
		if action=="strike":
			arm.rotation.x = -1.15-.95*sin(t*12.) if not reduced else -.8
		elif action=="pry":
			arm.rotation.x = -.95-.28*sin(t*11.) if not reduced else -.95
		arm.rotation.z = side*.06
	if rig.kind=="boss_spider":
		body.position.y = .56
		for child in body.get_children():
			if child.is_in_group("spider_leg"):
				child.rotation.x = .31*swing*(1 if child.get_index()%2 else -1) if walking else 0.
	if rig.kind in ["shield","boss_king"]:
		arms[0].rotation.x = -.78
	if flash>0 and not reduced:
		body.position.y += .035
		body.rotation.x += .17

func _death_fx(a: Array,e: Dictionary,y,elapsed: float) -> void:
	var model: Node3D = a[0]
	var rig: Dictionary = a[1]
	var body: Node3D = rig.body
	var style: String = e.get("death","defense")
	if not model.has_meta("death_started"):
		model.set_meta("death_started",true)
		if y.show_blood and death_props.size()<32:
			var stain := Node3D.new()
			night_only.add_child(stain)
			stain.position = _at(e.at,.018)
			var color := "#783d3c"
			for i in 5:
				var p: Vector3 = Vector3(sin(i*2.39)*.24,0.,cos(i*2.39)*.23)
				w._cyl(stain,p,.12+.03*(i%3),.012,color,8)
			death_props.append(stain)
		if not y.reduced and style in ["blade","missile"]:
			var count := 9 if style=="missile" else 4
			for i in count:
				if death_props.size()>=52:
					break
				var part: MeshInstance3D = w._box(night_only,_at(e.at,.6),Vector3(.14,.12,.19),"#b48c68" if i%3==0 else "#42515b")
				var direction := Vector3(cos(i*2.39),0,sin(i*2.39))
				var end := _at(e.at,.07)+direction*(.7+.12*i)
				part.rotation = Vector3(i*.5,i*.9,i*.7)
				var tween := part.create_tween()
				tween.tween_property(part,"position",(_at(e.at,1.15)+end)*.5+Vector3.UP*.5,.16)
				tween.tween_property(part,"position",end,.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				death_props.append(part)
	var f := clampf(elapsed/.50,0.,1.)
	if y.reduced:
		f = 1.
	if style=="blade":
		model.rotation.x = 0.
		body.position.y = .72+.28*sin(f*PI)
		body.position.x = .55*f
		body.rotation.z = -f*1.35
		for leg in rig.legs:
			leg.rotation.x = -f*1.35
	elif style=="missile":
		model.rotation.x = -f*PI*.5
		model.position.y += .75*sin(f*PI)
		for i in 2:
			rig.arms[i].position.x = (-1. if i==0 else 1.)*(.36+.70*f)
			rig.legs[i].position.x = (-1. if i==0 else 1.)*(.17+.48*f)
			rig.arms[i].rotation.z = f*(1. if i==0 else -1.)
		body.position.y = .72+.52*f
	else:
		model.rotation.x = -f*PI*.5
		body.rotation.x = .08*sin(f*PI)

func target(i: int) -> Vector2:
	var model: Node3D = agents[i][0]
	return w.cam.unproject_position(model.position+Vector3.UP*.94)*w.size/Vector2(w.viewport.size)

func _cast(shot: Dictionary) -> Node3D:
	var trail := Node3D.new()
	night_only.add_child(trail)
	var pad: Node3D = towers[shot.post]
	var origin := pad.position+Vector3.UP*(.99 if pad.position.y>1. else 1.52)
	var to := _at(shot.at,.86)
	var color: String = Raid.TINT[shot.kind]
	if shot.kind==3:
		var radius: float = shot.radius
		w._torus(trail,Vector3(origin.x,.16,origin.z),radius-.16,radius,color)
		trail.get_child(0).material_override = w._mat(color,true)
	else:
		var last := origin
		for i in range(1,6):
			var point := origin.lerp(to,i*.2)
			if i!=5 and shot.kind==1:
				point.y += .23 if i%2 else -.23
			var width := .092 if shot.kind==1 else .13
			var beam = w._box(trail,(point+last)*.5,Vector3(width,width,last.distance_to(point)),color)
			beam.material_override = w._mat(color,true)
			beam.look_at(point,Vector3.RIGHT if absf((point-last).normalized().y)>.95 else Vector3.UP)
			last = point
	return trail

func _civic_cast(shot: Dictionary) -> Node3D:
	var trace := Node3D.new()
	night_only.add_child(trace)
	var marker: Node3D = w.civic_view.muzzle(shot.kind)
	var from := marker.global_position if is_instance_valid(marker) else _at(shot.from,1.45)
	var to := _at(shot.to,.46+float(shot.get("height",0.)))
	var color: String = {"tower":"#ffda82","mortar":"#ffa660","coil":"#65eff7","flak":"#d4a3ff"}.get(shot.kind,"#ffeab4")
	var steps: int = {"tower":1,"mortar":7,"coil":6}.get(shot.kind,1)
	var last := from
	for index in range(1,steps+1):
		var t := float(index)/steps
		var point := from.lerp(to,t)
		if shot.kind=="mortar":
			point.y += sin(t*PI)*1.32
		elif shot.kind=="coil" and index<steps:
			point.y += .24 if index%2 else -.15
			point.x += -.12 if index%2 else .16
		var delta := point-last
		if delta.length_squared()>.0001:
			var width := .16 if shot.kind=="coil" else .115
			var beam: MeshInstance3D = w._box(trace,(last+point)*.5,Vector3(width,width,delta.length()),color)
			beam.material_override = w._mat(color,true)
			beam.look_at(point,Vector3.RIGHT if absf(delta.normalized().y)>.94 else Vector3.UP)
		last = point
	if shot.kind=="mortar":
		w._torus(trace,_at(shot.to,.12),1.01,1.15,color)
		trace.get_child(-1).material_override = w._mat(color,true)
	return trace

func update(y,dt: float) -> void:
	var active: bool = y.phase=="night"
	var watch = y.watch
	if displayed_fence_tier!=watch.fence_tier:
		displayed_fence_tier = watch.fence_tier
		for variants: Array in fence_variants:
			var armor: MeshInstance3D = variants[1]
			variants[0].visible = watch.fence_tier==0
			armor.visible = watch.fence_tier>0
			if armor.visible:
				armor.mesh = _reinforced(variants[2],watch.fence_tier)
	night_only.visible = active
	var expanded: bool = y.civic.enabled and y.civic.has("expansion")
	legacy_fence.visible = not expanded
	legacy_posts.visible = not expanded
	legacy_night.visible = not expanded
	for index: int in automatic_gates.keys():
		var gate: Array = automatic_gates[index]
		var opened: bool = y.automatic_gate_open(index)
		var target := 1.84 if opened else 0.
		var leaf: Node3D = gate[0]
		leaf.position.y = target if y.reduced or active else move_toward(leaf.position.y,target,dt*6.8)
		gate[1].material_override = w._mat("#6cddbc" if opened else "#ee8864",true)
	for key in effects.keys():
		if not active or key<watch.time or y.reduced:
			effects[key].queue_free()
			effects.erase(key)
	for key in civic_effects.keys():
		var entry: Array = civic_effects[key]
		if not active or not expanded or entry[0]<watch.time or y.reduced:
			entry[1].queue_free()
			civic_effects.erase(key)
	for i in panels.size():
		var hp: int = watch.panels[i]
		# The intro stages the same two scripted starting breaches before play begins.
		if active and y.day==1 and story>=0 and i in [1,4]:
			hp = watch.fence_hp() if story<6.2 else 0
		var max_hp: int = watch.fence_hp()
		var section: Array = panels[i]
		section[0].visible = hp>0
		section[0].scale.y = .58+.42*float(hp)/max_hp
		section[1].visible = hp==0
		section[2].material_override = w._mat("#ff593a" if hp==0 else ("#f7bd4c" if hp<max_hp else "#6cddbc"),true)
		section[3].visible = not expanded and hp>0 and hp<max_hp and (active or y.position.distance_to(Raid.PORTS[i])<6.)
		if section[3].visible:
			w._paint_bar(section[3],float(hp)/max_hp)
	if not expanded:
		for i in towers.size():
			var pad: Node3D = towers[i]
			var p: Vector2 = watch.post_at(i) if active else Raid.PADS[i]
			var wall: bool = i!=0 and p==Raid.PADS[i]
			pad.position = _at(p,1.55 if wall else 0.)
			pad.rotation.y = (-PI*.5 if i==1 else PI*.5) if wall and i in [1,4] else 0.
			if pad.get_meta("type",-1)!=watch.towers[i] or pad.get_meta("disabled",false)!=watch.post_disabled(i) or pad.get_meta("wall",false)!=wall:
				_post(pad,watch.towers[i],watch.post_disabled(i))
	if not active:
		if previous_night:
			for a in agents:
				for j in [0,2,3]:
					a[j].queue_free()
			agents.clear()
			for prop in death_props:
				if is_instance_valid(prop):
					prop.queue_free()
			death_props.clear()
		previous_night = false
		return
	previous_night = true
	clock += dt
	for i in watch.enemies.size():
		var e: Dictionary = watch.enemies[i]
		if i>=agents.size():
			agents.append(_agent(e.big,e.get("kind","runner")))
		var a: Array = agents[i]
		var model: Node3D = a[0]
		var dying: bool = e.has("death_time") and watch.time-float(e.death_time)<1.6
		var visible_now: bool = (e.state not in ["done","waiting"] or dying) and story<0
		model.visible = visible_now
		a[2].visible = visible_now and not dying
		a[3].visible = visible_now and not dying
		if not visible_now:
			continue
		var height: float = e.get("height",-.23 if e.get("on_water",false) else .04)
		if dying and e.kind=="skimmer":
			height = maxf(.04,height-pow((watch.time-float(e.death_time))*2.4,2.))
		var point := _at(e.at,height)
		var drift := point-model.position
		if drift.length()>.001:
			model.rotation.y = atan2(drift.x,drift.z)
		model.position = point
		if dying:
			_death_fx(a,e,y,watch.time-float(e.death_time))
			continue
		model.rotation.x = 0.
		var action := "idle" if e.get("stun",0.)>0. else ("strike" if (e.state=="breach" or e.has("sabotage_until")) else ("dash" if e.get("dash",0.)>0 else "walk"))
		_pose_agent(a,clock+i*.39,action,y.reduced,e.flash)
		if e.kind=="firefly":
			Firefly.pose(a[1],e,Raid.FIREFLY_WINDUP,y.reduced)
		if e.kind=="skimmer" and not y.reduced:
			model.position.y += .10*sin(clock*8.+i)
		if e.get("slam_pending",false):
			var rig: Dictionary = a[1]
			rig.arms[1].rotation.x = -2.35
		if e.get("stun",0.)>0. and not y.reduced:
			model.rotation.z = .12*sin(clock*18.)
		else:
			model.rotation.z = 0.
		if e.kind=="boss_spider" and e.state=="cross" and not y.reduced:
			model.position.y = .04+.65*sin(clampf((e.at.distance_to(watch.raid_ports[e.panel])+.05)/.60,0.,1.)*PI)
		if a[1].shield!=null:
			a[1].shield.visible = e.get("shield",0)>0
		a[2].position = point+Vector3.UP*.1
		a[2].scale = Vector3.ONE*(1.65 if e.get("dash",0.)>0 else (1.4 if e.flash>0 else 1.))
		a[3].position = point+Vector3.UP*(3.25 if e.has("boss") else 2.)+w.cam.basis.y*.39
		if e.kind=="firefly":
			a[3].position += w.cam.basis.y*.93
		a[3].pixel_size = maxf(.017,w.cam.size/w.size.y*.61)
		w._paint_bar(a[3],float(e.hp)/e.max,e.flash>0)
	if not y.reduced:
		for shot in watch.shots:
			var key: float = shot.end+shot.post*.0001
			if not effects.has(key):
				effects[key] = _cast(shot)
		if expanded:
			for shot in watch.civic_shots:
				var key := "%s@%.6f"%[shot.kind,shot.end]
				if not civic_effects.has(key):
					civic_effects[key] = [shot.end,_civic_cast(shot)]
	story_debris.visible = story>=6.2 and story<7.8
	if story_debris.visible:
		var elapsed := story-6.2
		var origin := _at(Raid.PORTS[1],.72)
		for i in story_debris.get_child_count():
			var shard := story_debris.get_child(i) as Node3D
			var direction := Vector3(cos(i*2.39),0,sin(i*2.39))
			shard.position = origin+direction*elapsed*(.8+.12*i)
			shard.position.y = maxf(.08,.72+elapsed*(2.+.12*i)-2.9*elapsed*elapsed)
			shard.rotation.x = elapsed*(4.+i*.2)
	_update_story(y)

func _update_story(y) -> void:
	actor[0].visible = (story>=4 and story<8) or story>=12
	actor[2].hide()
	actor[3].hide()
	for a in story_crew:
		a[0].visible = story>=4.8 and story<8.0 or story>=12.
		a[2].hide()
		a[3].hide()
	if story<4 or (story>=8 and story<12):
		return
	var gate: Vector2 = Raid.PORTS[1]
	var model: Node3D = actor[0]
	model.rotation.y = PI*.5
	var action := "sneak"
	if story<8:
		var advance := smoothstep(4.,5.65,story)
		var crossed := smoothstep(6.2,7.8,story)
		model.position = _at(gate+Vector2(-3.1+advance*2.70+crossed*1.35,0),.04)
		action = "pry" if story>=5.65 and story<6.2 else ("dash" if story>=6.2 else "sneak")
	else:
		model.position = _at(gate+Vector2(.6+(story-12.)*.95,0),.04)
		action = "walk"
	_pose_agent(actor,story,action,y.reduced)
	for i in story_crew.size():
		var a: Array = story_crew[i]
		var follower: Node3D = a[0]
		follower.rotation.y = PI*.5
		var lag := .60+i*.53
		if story<8:
			var progress := smoothstep(4.5+lag,6.1+lag,story)
			follower.position = _at(gate+Vector2(-3.8+progress*3.1+smoothstep(6.4+lag,8.0,story)*1.2,(i-.5)*.8),.04)
			_pose_agent(a,story+lag,"sneak" if story<6.2 else "walk",y.reduced)
		else:
			follower.position = _at(gate+Vector2(-.5+(story-12.)*.95-lag,(i-.5)*.8),.04)
			_pose_agent(a,story+lag,"walk",y.reduced)
