extends Node3D

const Models := preload("res://scripts/civic_models.gd")
const Workshops := preload("res://scripts/civic_workshops.gd")
const Roads := preload("res://scripts/civic_roads.gd")
const CIVIC_GROUND := preload("res://assets/perimeter/ground.gdshader")
const GATES := [0,-3,4]
const Ruin := preload("res://scripts/civic_ruin.gd")
const Slip := preload("res://scripts/harbor_slip.gd")
const ANCHORS := ["foundry","robotics","ramp"]
const GATE_PAINT := {0:"#f4af53",-3:"#888b79",4:"#62d2d6"}

var w
var district: Node3D
var perimeter: Node3D
var ruins := {}
var displayed_civic
var repairs: Node3D
var sites := {}
var gates := {}
var walls: Array[Dictionary] = []
var armor_meshes := {}
var displayed_fence_tier := -1
var additions := {}
var arms := {}
var ground_meshes := {}
var expanded_mask: ImageTexture
var ground_marked := false

func setup(world,y) -> void:
	w = world
	name = "CivicPerimeter"
	w.stage.add_child(self)
	repairs = Node3D.new()
	repairs.name = "WarehouseRepair"
	add_child(repairs)
	# Repairs reuse the original warehouse silhouette; only the obstruction disappears.
	for i in 3:
		var board: MeshInstance3D = w._box(repairs,Vector3(-9.72,1.00+.225*i,4.35),Vector3(.99,.16,.09),"#876046")
		board.rotation.z = .07*(i-1)
	for id in ANCHORS:
		var station: Vector2 = y.Civic.site(id)
		var base := Node3D.new()
		base.name = str(id).capitalize()+"Site"
		base.position = _at(station)
		add_child(base)
		var tint := "#64c4c0" if id in ["robotics","ramp"] else "#dda760"
		w._box(base,Vector3(0,.35,0),Vector3(.12,.7,.13),"#354955")
		w._box(base,Vector3(0,.78,0),Vector3(.60,.28,.18),"#354955")
		w._box(base,Vector3(0,.79,.099),Vector3(.43,.11,.022),tint).material_override = w._mat(tint,true)
		w._register_meshes("civic_"+id,base)
		sites[id]=base
	hide()

func _at(p: Vector2,y := 0.) -> Vector3:
	return Vector3(p.x,y,p.y)

func _create_district(y) -> void:
	y._register_civic_solids()
	district = Node3D.new()
	district.name = "WorkshopRow"
	add_child(district)
	for id in ["foundry","robotics","dynamo","ramp"]:
		var door: Vector2 = y.Dynamo.FRONT if id=="dynamo" else y.Civic.site(id)
		var at := Vector3(door.x,0,Slip.BANK_Z) if id=="ramp" else _at(door-y.Civic.DOOR_OFFSET)
		ruins[id] = Ruin.new()
		ruins[id].mount(w,district,id,at)

func _create_shops() -> void:
	additions.foundry = Workshops.mount(w,"foundry",ruins.foundry.site.position)
	additions.robotics = Workshops.mount(w,"robot_garage",ruins.robotics.site.position)
	additions.dynamo = preload("res://scripts/dynamo_shop.gd").mount(w,ruins.dynamo.site.position)
	for id in additions:
		additions[id].reparent(district,true)
		additions[id].scale = ruins[id].site.scale
		if id=="dynamo":
			w._register_meshes("dynamo",additions[id])
		else:
			w._register_meshes("civic_"+id,additions[id])
			w._register_meshes("civic_"+id,ruins[id].site)
	additions.ramp = Slip.new().build(w,district,ruins.ramp.site.position.x)

func _create_perimeter(y) -> void:
	perimeter = Node3D.new()
	perimeter.name = "ExpandedPerimeter"
	add_child(perimeter)
	for span in y.civic_fence_spans():
		var a: Vector2 = span[0]
		var b: Vector2 = span[1]
		var id: int = span[2]
		var pivot := Node3D.new()
		pivot.position = _at((a+b)*.5)
		pivot.rotation.y = -(b-a).angle()
		perimeter.add_child(pivot)
		if id in GATES:
			_gate(pivot,id,a.distance_to(b))
		else:
			_wall(pivot,id,a.distance_to(b))
	var models := Models.new()
	for id: String in y.Raids.CIVIC_MOUNTS:
		var yaw := 0. if id=="coil" else (PI*.5 if id=="flak" else -PI*.5)
		arms[id] = models.mount(w,id,_at(y.Raids.CIVIC_MOUNTS[id],-.05 if id=="coil" else 0.),yaw)
		arms[id].reparent(perimeter,true)

func _wall(p: Node3D,id: int,length: float) -> void:
	w._box(p,Vector3(0,.27,0),Vector3(length,.54,.39),"#465754")
	w._box(p,Vector3(0,.56,0),Vector3(length,.09,.43),"#777f72")
	var top := Node3D.new()
	p.add_child(top)
	w._box(top,Vector3(0,1.1,0),Vector3(length,.095,.25),"#647577")
	var n := maxi(2,roundi(length/.42))
	for i in n:
		var x := -.5*length+(i+.5)*length/n
		w._box(top,Vector3(x,.82,0),Vector3(.037,.53,.06),"#586e70")
	var spans := maxi(1,ceili(length/2.75))
	for i in spans+1:
		var x := -.5*length+float(i)*length/spans
		w._box(top,Vector3(x,.68,0),Vector3(.22,1.38,.26),"#3b4e56")
		w._box(top,Vector3(x,1.4,0),Vector3(.31,.09,.33),"#708082")
	w.batches.scenery(top,0)
	walls.append({"id":id,"cap":top,"plinth":p,"length":length,"skins":{}})
	if id>=0:
		w._register_meshes("mend_%d"%id,p)

func _fence_skin(section: Dictionary,tier: int) -> void:
	var skins: Dictionary = section.skins
	if tier>0 and not skins.has(tier):
		var length: float = section.length
		var key := Vector2(length,tier)
		if not armor_meshes.has(key):
			var rib := Node3D.new()
			var count := maxi(1,ceili(length/1.28))
			var pitch: float = length/count
			for i in count:
				var x: float = -.5*length+(i+.5)*pitch
				var h := .50 if tier==1 else .68
				w._box(rib,Vector3(x,.79,0),Vector3(pitch-.047,h,.14),"#8a9b9c" if tier==1 else "#384650")
				w._box(rib,Vector3(x,.79+h*.5,0),Vector3(pitch-.047,.07,.19),"#b9c5bb" if tier==1 else "#73919c")
				if tier==2:
					for side in [-1,1]:
						w._box(rib,Vector3(x,.74,side*.091),Vector3(pitch*.58,.35,.048),"#536874")
						for end in [-1,1]:
							w._box(rib,Vector3(x+end*pitch*.34,.99,side*.085),Vector3(.069,.076,.068),"#e2a454")
			armor_meshes[key] = w.batches.bake(rib)
			rib.free()
		var skin := MeshInstance3D.new()
		skin.name = "SteelPanels" if tier==1 else "ArmoredPanels"
		skin.mesh = armor_meshes[key]
		section.cap.add_child(skin)
		if section.id>=0:
			w.register_interaction_mesh("mend_%d" % section.id,skin)
		skins[tier] = skin
	for level in skins:
		skins[level].visible = level==tier

func _gate(p: Node3D,id: int,length: float) -> void:
	var tint: String = GATE_PAINT[id]
	var half := length*.5
	var leaves: Array[Node3D] = []
	for side in [-1,1]:
		w._box(p,Vector3(side*(half+.04),.82,0),Vector3(.36,1.65,.53),"#30404c")
		w._box(p,Vector3(side*(half+.04),1.70,0),Vector3(.42,.11,.58),tint)
		var hinge := Node3D.new()
		p.add_child(hinge)
		hinge.position.x = side*(half-.13)
		leaves.append(hinge)
		var x: float = -side*(half-.13)*.5
		w._box(hinge,Vector3(x,.66,0),Vector3(half-.13,1.24,.15),"#4c646b")
		for row in 4:
			w._box(hinge,Vector3(x,.29+row*.23,.088),Vector3(half-.20,.065,.037),"#6b8181")
		for z in [-.10,.10]:
			var brace: MeshInstance3D = w._box(hinge,Vector3(x,.65,z),Vector3(half-.04,.11,.075),"#303f49")
			brace.rotation.z = side*.59
		w._box(hinge,Vector3(x,1.05,.112),Vector3(.38,.115,.033),tint)
		w.batches.scenery(hinge,0)
	w._box(p,Vector3(0,1.60,0),Vector3(length+.29,.18,.42),"#465854")
	for i in 7:
		w._box(p,Vector3((i-3)*length*.118,1.61,.224),Vector3(.17,.068,.025),tint).material_override = w._mat(tint,true)
	gates[id]={"leaves":leaves,"progress":0.}
	if id>=0:
		w._register_meshes("mend_%d"%id,p)

func muzzle(id: String) -> Node3D:
	var model := arms.get(id) as Node3D
	return model.get_node("Muzzle") as Node3D if is_instance_valid(model) and model.is_visible_in_tree() else null

func _roads(on: bool) -> void:
	if ground_marked==on:
		return
	var mask: ImageTexture = w.island.road_mask
	if mask==null:
		return
	ground_marked = on
	if on and expanded_mask==null:
		expanded_mask = ImageTexture.create_from_image(mask.get_image())
		Roads.paint_texture(expanded_mask)
		for node in w.stage.get_children():
			if node is MeshInstance3D and node.material_override is ShaderMaterial:
				var ground: ShaderMaterial = node.material_override
				if ground.shader==CIVIC_GROUND:
					var expanded := ShaderMaterial.new()
					expanded.shader = CIVIC_GROUND
					expanded.set_shader_parameter("roads",expanded_mask)
					ground_meshes[node]=[ground,expanded]
	for node in ground_meshes:
		node.material_override = ground_meshes[node][int(on)]

func sync(y,dt: float) -> void:
	var enabled: bool = y.civic.enabled
	var expanded: bool = enabled and y.civic.has("expansion")
	visible = enabled
	repairs.visible = not y.civic.has("warehouse")
	for id in ANCHORS:
		sites[id].visible = y.civic._unlocked(y,id) and not y.civic.has(id)
	if enabled and district==null:
		_create_district(y)
	if enabled and additions.is_empty() and (expanded or ANCHORS.any(func(id): return y.civic.has(id))):
		_create_shops()
	if expanded and perimeter==null:
		_create_perimeter(y)
	_roads(expanded)
	if perimeter:
		perimeter.visible = expanded
	var animate: bool = displayed_civic==y.civic and y.phase=="day" and not y.reduced
	for id in ruins:
		# The expansion repairs the booth. Only an installed rotor powers it.
		var built: bool = expanded if id=="dynamo" else enabled and y.civic.has(id)
		ruins[id].show_state(additions.get(id),built,animate,dt)
	displayed_civic = y.civic
	if not expanded:
		return
	for id in arms:
		var model: Node3D = arms[id]
		model.visible = y.civic.has(id)
		if model.visible:
			var night: bool = y.phase=="night"
			var p: Vector2 = y.watch.civic_origin(id) if night else y.Raids.CIVIC_MOUNTS[id]
			model.position = _at(p,model.position.y)
			var beacon := model.get_node("Beacon") as Node3D
			beacon.visible = night
			if night:
				var bright := false
				for shot: Dictionary in y.watch.civic_shots:
					if shot.kind==id:
						bright = true
						break
				beacon.scale = Vector3.ONE*(1.16 if bright and not y.reduced else 1.)
	if displayed_fence_tier!=y.watch.fence_tier:
		displayed_fence_tier = y.watch.fence_tier
		for section in walls:
			_fence_skin(section,displayed_fence_tier)
	for section in walls:
		var hp: int = y.watch.fence_hp() if section.id<0 else y.watch.panels[section.id]
		section.plinth.visible = hp>0
		section.cap.scale.y = .58+.42*float(hp)/y.watch.fence_hp()
	for id in gates:
		var gate: Dictionary = gates[id]
		var open: bool = y.phase=="day" and y.automatic_gate_open(id)
		var target := 1. if open else 0.
		gate.progress = target if y.reduced or not open and y.phase!="day" else move_toward(gate.progress,target,dt*4.5)
		var angle := smoothstep(0.,1.,gate.progress)*1.61
		gate.leaves[0].rotation.y = angle
		gate.leaves[1].rotation.y = -angle
		for leaf in gate.leaves:
			leaf.visible = id<0 or y.watch.panels[id]>0
