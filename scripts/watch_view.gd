extends Node3D
const Raid = preload("res://scripts/yard_raids.gd")
const WIRE = preload("res://assets/parts/wire.gdshader")
var w
var panels := []
var fence_variants := []
var displayed_fence_tier := -1
var story_debris := Node3D.new()
var towers := []
var agents := []
var effects := {}
var rear_gate: Node3D
var night_only := Node3D.new()
var clock := 0.
var actor
var story := -1.
var previous_night := false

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

func _reinforced(parent: Node3D,length: float,tier: int) -> Node3D:
	var section := Node3D.new()
	parent.add_child(section)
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
	section.hide()
	return section

func _span(a: Vector2,b: Vector2,index := -1) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = _at((a+b)*.5)
	root.rotation.y = -(b-a).angle()
	var length := a.distance_to(b)
	var frames := ceili(length/2.95)
	for j in range(frames+1):
		var x := length*(float(j)/frames-.5)
		w._cyl(root,Vector3(x,.84,0),.059,1.68,"#354753",8)
		w._cyl(root,Vector3(x,1.68,0),.077,.10,"#d69250",8)
	if index<0:
		var basic := Node3D.new()
		root.add_child(basic)
		_wire(basic,length)
		fence_variants.append([basic,_reinforced(root,length,1),_reinforced(root,length,2)])
		return
	var section := Node3D.new()
	root.add_child(section)
	_wire(section,length)
	fence_variants.append([section,_reinforced(section,length,1),_reinforced(section,length,2)])
	var tear := Node3D.new()
	root.add_child(tear)
	for side in [-1,1]:
		var strip := Node3D.new()
		tear.add_child(strip)
		strip.position = Vector3(side*(length*.5-.19),.018,0)
		strip.rotation.z = side*.16
		_wire(strip,.39)
	var marker = w._box(root,Vector3(-length*.5,1.78,0),Vector3(.22,.19,.22),"#ee8864")
	var bar = w._combat_bar("#ff9767",true)
	bar.position = root.position+Vector3.UP*2.15
	panels.append([section,tear,marker,bar])
	w._register_meshes("mend_%d" % index,root)
	var plank := Node3D.new()
	night_only.add_child(plank)
	plank.position = root.position+_at(Raid.normal(index)*1.57,-.16)
	plank.rotation.y = root.rotation.y
	for k in range(10):
		w._box(plank,Vector3(0,.01,k*.32-1.44),Vector3(1.46,.16,.297),"#704935" if k%2 else "#875c40")
	for side in [-1,1]:
		w._box(plank,Vector3(side*.58,-.12,0),Vector3(.14,.2,3.54),"#283644")

func build(world) -> void:
	w = world
	w.stage.add_child(self)
	add_child(night_only)
	for i in Raid.PORTS.size():
		var p: Vector2 = Raid.PORTS[i]
		var along := Vector2.RIGHT if i in [2,3,4] else Vector2.DOWN
		_span(p-along*1.2,p+along*1.2,i)
	for x in [-14.45,14.45]:
		var previous := -42.6
		for k in ([0,1] if x<0 else [6,5]):
			var p: Vector2 = Raid.PORTS[k]
			if is_equal_approx(p.x,x):
				_span(Vector2(x,previous),Vector2(x,p.y-1.2))
				previous = p.y+1.2
		_span(Vector2(x,previous),Vector2(x,12.72))
	var left := -14.45
	for i in [2,3,4]:
		var x: float = Raid.PORTS[i].x
		_span(Vector2(left,12.72),Vector2(x-1.2,12.72))
		left = x+1.2
	_span(Vector2(left,12.72),Vector2(14.45,12.72))
	_span(Vector2(-14.45,-42.6),Vector2(-4.1,-42.6))
	_span(Vector2(-2.1,-42.6),Vector2(14.45,-42.6))
	_span(Vector2(-4.1,-42.6),Vector2(-2.1,-42.6))
	rear_gate = get_child(-1)
	for p: Vector2 in Raid.PADS:
		var pad := Node3D.new()
		add_child(pad)
		pad.position = _at(p)
		towers.append(pad)
	_glow(night_only,Vector3(-4.2,2.4,8.35),"#ffbf57",4.6,3.)
	_glow(night_only,Vector3(3.2,2.1,8.0),"#ff9b48",3.9,1.7)
	actor = _agent(false)
	night_only.add_child(story_debris)
	for i in 12:
		var scrap: MeshInstance3D = w._box(story_debris,Vector3.ZERO,Vector3(.07,.08,.28+.075*(i%4)),"#b0a387" if i%3==0 else "#5c797d")
		scrap.rotation.z = .8*i
	story_debris.hide()
	night_only.hide()

func _post(pad: Node3D,kind: int) -> void:
	for old in pad.get_children():
		old.queue_free()
	pad.set_meta("type",kind)
	var broken: bool = pad==towers[0] and kind==0
	if not kind and not broken:
		return
	var tint: String = Raid.TINT[kind]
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
				pad.get_child(-1).material_override = w._mat(tint,true)
		2:
			w._box(pad,Vector3.UP*1.3,Vector3(.86,.61,.45),"#34313b")
			w._box(pad,Vector3(0,1.32,.24),Vector3(.69,.45,.06),tint).material_override = w._mat(tint,true)
		3:
			for side in [-1,1]:
				w._cyl(pad,Vector3(side*.32,1.32,0),.29,.19,tint).rotation.z = PI/2.
	w._cyl(pad,Vector3.UP*1.59,.135,.2,tint).material_override = w._mat(tint,true)
	var aura := Node3D.new()
	night_only.add_child(aura)
	aura.position = pad.position
	_glow(aura,Vector3.UP*1.76,tint,3.25,1.65)

func _agent(big: bool,kind := "runner") -> Array:
	var model = w.WORKER.instantiate()
	night_only.add_child(model)
	model.scale = Vector3.ONE*(1.38 if big else (1.0 if kind=="dasher" else 1.12))
	for node in model.find_children("*","MeshInstance3D",true,false):
		for i in node.mesh.get_surface_count():
			var base = node.mesh.surface_get_material(i)
			if not base:
				continue
			var color := "#22223a"
			match base.resource_name:
				"uniform","bib": color = {"runner":"#c0394e","brute":"#9b428c","dasher":"#d89637","sapper":"#5e9870","shield":"#468bc0"}.get(kind,"#c0394e")
				"hat","hat_brim","hat_stitch","hat_dark": color = "#ff5043" if not big else "#ed72dc"
				"skin","cheek","warm_skin": color = "#c7815d"
				"white": color = "#fff8c4"
			node.set_surface_override_material(i,w._mat(color))
	if kind=="shield":
		w._box(model,Vector3(.35,.77,.31),Vector3(.36,.58,.12),"#749cb1")
	elif kind=="sapper":
		w._box(model,Vector3(0,.82,-.24),Vector3(.39,.42,.22),"#c89e4e")
	elif kind=="dasher":
		for side in [-1,1]:
			w._box(model,Vector3(side*.20,.15,.07),Vector3(.22,.15,.28),"#e7b453")
	var motor = model.find_child("AnimationPlayer",true,false)
	w._setup_anim(motor)
	var halo := Node3D.new()
	night_only.add_child(halo)
	w._torus(halo,Vector3.ZERO,.45,.51,"#ff6557")
	halo.get_child(0).material_override = w._mat("#ff6557",true)
	var bar = w._combat_bar("#ff7464",false)
	model.hide()
	halo.hide()
	return [model,motor,halo,bar]

func target(i: int) -> Vector2:
	var model: Node3D = agents[i][0]
	return w.cam.unproject_position(model.position+Vector3.UP*.94)*w.size/Vector2(w.viewport.size)

func _cast(shot: Dictionary) -> Node3D:
	var trail := Node3D.new()
	night_only.add_child(trail)
	var origin: Vector3 = towers[shot.post].position+Vector3.UP*1.52
	var to := _at(shot.at,.86)
	var color: String = Raid.TINT[shot.kind]
	if shot.kind==3:
		w._torus(trail,origin-Vector3.UP*1.36,3.8,4.,color)
		trail.get_child(0).material_override = w._mat(color,true)
	else:
		var last := origin
		for i in range(1,6):
			var point := origin.lerp(to,i*.2)
			if i!=5 and shot.kind==1:
				point.y += .23 if i%2 else -.23
			var beam = w._box(trail,(point+last)*.5,Vector3(.082,.082,last.distance_to(point)),color)
			beam.material_override = w._mat(color,true)
			beam.look_at(point,Vector3.RIGHT if absf((point-last).normalized().y)>.95 else Vector3.UP)
			last = point
	return trail

func update(y,dt: float) -> void:
	var active: bool = y.phase=="night"
	var watch = y.watch
	if displayed_fence_tier!=watch.fence_tier:
		displayed_fence_tier = watch.fence_tier
		for variants: Array in fence_variants:
			# The destructible mesh is the parent of its reinforced overlay.
			if variants[1].get_parent()==variants[0]:
				for child in variants[0].get_children():
					child.visible = watch.fence_tier==0 if child not in [variants[1],variants[2]] else child==variants[watch.fence_tier]
			else:
				for tier in 3:
					variants[tier].visible = tier==watch.fence_tier
	night_only.visible = active
	rear_gate.visible = y.barge_state==0
	for key in effects.keys():
		if not active or key<watch.time or y.reduced:
			effects[key].queue_free()
			effects.erase(key)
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
		section[3].visible = hp>0 and hp<max_hp and (active or y.position.distance_to(Raid.PORTS[i])<6.)
		if section[3].visible:
			w._paint_bar(section[3],float(hp)/max_hp)
	for i in towers.size():
		if towers[i].get_meta("type",-1)!=watch.towers[i]:
			_post(towers[i],watch.towers[i])
	if not active:
		if previous_night:
			for a in agents:
				for j in [0,2,3]:
					a[j].queue_free()
			agents.clear()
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
		var visible_now: bool = e.state not in ["done","waiting"] and story<0
		model.visible = visible_now
		a[2].visible = visible_now
		a[3].visible = visible_now
		if not visible_now:
			continue
		var point := _at(e.at,.04)
		var drift := point-model.position
		if drift.length()>.001:
			model.rotation.y = atan2(drift.x,drift.z)
		model.position = point
		var clip := "idle" if e.state=="breach" else "walk"
		if a[1].current_animation!=clip:
			a[1].play(clip,.1)
		if not y.reduced and e.state=="breach":
			model.rotation.x = .27*sin(clock*9.)
		else:
			model.rotation.x = 0.
		a[2].position = point+Vector3.UP*.1
		a[2].scale = Vector3.ONE*(1.65 if e.get("dash",0.)>0 else (1.4 if e.flash>0 else 1.))
		a[3].position = point+Vector3.UP*2.+w.cam.basis.y*.39
		a[3].pixel_size = maxf(.017,w.cam.size/w.size.y*.61)
		w._paint_bar(a[3],float(e.hp)/e.max,e.flash>0)
	if not y.reduced:
		for shot in watch.shots:
			var key: float = shot.end+shot.post*.0001
			if not effects.has(key):
				effects[key] = _cast(shot)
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
	actor[0].visible = (story>=4 and story<8) or story>=12
	actor[2].visible = story>=12
	if story>=12:
		actor[0].position = _at(Raid.PORTS[1]+Vector2(.6+(story-12.)*.66,0),.06)
		actor[0].rotation.y = PI*.5
		actor[0].rotation.x = 0.
		actor[2].position = actor[0].position+Vector3.UP*.1
		actor[2].scale = Vector3.ONE*(1.2 if y.reduced else 1.21+.19*sin(clock*6))
		if actor[1].current_animation!="walk":
			actor[1].play("walk")
	elif actor[0].visible:
		actor[0].position = _at(Raid.PORTS[1]+Vector2(-2.4+minf(2.0,(story-4.)*1.12),0),.06)
		actor[0].rotation.x = .27*sin((story-5.8)*18.) if story>=5.8 and story<6.4 and not y.reduced else 0.
		actor[0].rotation.y = PI*.5
		if actor[1].current_animation!="walk":
			actor[1].play("walk")
