extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")
const REPAIRS := ["foundry","robotics","ramp"]
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func exercise() -> void:
	root.size=Vector2i(640,480)
	var yard := Yard.new()
	yard.begin_intro()
	yard.field.seed_value = 161226
	var view := World.new()
	view.size=Vector2(640,480)
	root.add_child(view)
	view.setup(yard)
	var civic = view.civic_view
	check(view.old_quay.visible and view.night_view.legacy_fence.visible and not view.night_view.workshop_span.visible,"Original walls terminate at the workshops")
	check(civic.district.visible and civic.perimeter==null and not civic.ground_marked and civic.gates.is_empty(),"Ruins precede the expanded fence, gates and roads")
	var anchors := {}
	for id in ["foundry","robotics","ramp","dynamo"]:
		var site: MeshInstance3D = civic.ruins[id].site
		anchors[id] = site.global_transform
		check(site.is_visible_in_tree() and site.mesh.get_surface_count()==1 and civic.ruins[id].debris.is_visible_in_tree(),"Baked ruined shell and debris visible for "+id)
	check(yard.field.points.all(func(slots): return Array(slots).all(func(p): return not civic.Roads.worksite(p))),"No scrap inside the initial workshops or on the slip")
	var masks := yard.field.masks.duplicate()
	var solids := yard.solids.duplicate()
	check_access(yard)
	check_save(yard,civic)
	for id in REPAIRS:
		check(not civic.sites[id].visible,"No early repair at "+id+" during the introduction")
	yard.intro_step = Yard.Intro.DONE
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	for id in REPAIRS:
		yard.position = Yard.Civic.site(id)
		for part in yard.civic.recipe(id):
			yard.bag[part] = yard.civic.recipe(id)[part]
		check(yard.civic.can_build(yard,id) and civic.sites[id].visible,"Repair available at "+id+" without expanding")
		yard.bag.fill(0)
	yard.position = Yard.Dynamo.FRONT
	check(not yard.dynamo.at_counter(yard) and not view.interact_meshes.has("dynamo"),"No early dynamo counter")
	check(civic.repairs.visible and not civic.sites.has("expansion"),"Warehouse initially boarded; no expansion sign")
	var native := hash(view.island.road_mask.get_image().get_data())
	yard.day=2
	build(yard,"warehouse")
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(not civic.repairs.visible and not civic.sites.has("expansion"),"Warehouse boards removed without placing an expansion sign")
	build(yard,"expansion")
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(not view.old_quay.visible and not view.night_view.legacy_fence.visible and civic.perimeter.visible,"Expanded district replaces legacy walls without removing raid view")
	check(not civic.ruins.dynamo.site.visible and civic.additions.dynamo.visible and yard.dynamo.level==0,"Expansion fixes the booth without granting a rotor")
	for id in REPAIRS:
		check(civic.ruins[id].site.is_visible_in_tree() and civic.sites[id].visible and not civic.additions[id].visible,"Repair remains available at the same ruin for "+id)
		check(civic.ruins[id].site.global_transform==anchors[id],"Expansion keeps the anchor for "+id)
	check(yard.field.masks==masks and yard.solids==solids,"Expansion preserves inventory and foundation collisions")
	check_save(yard,civic)
	var original_signature := fence_signature(civic)
	var initial_hp: int = yard.watch.fence_hp()
	yard.watch.upgrade_fence()
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	var steel_signature := fence_signature(civic)
	var steel_hp: int = yard.watch.fence_hp()
	yard.watch.upgrade_fence()
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	var armored_signature := fence_signature(civic)
	print("fence HP = ", initial_hp, "/", steel_hp, "/", yard.watch.fence_hp())
	print("expanded visual signature = ",original_signature,"/",steel_signature,"/",armored_signature)
	check(original_signature!=steel_signature and steel_signature!=armored_signature,"Expanded level upgrades change rendered wall meshes")
	check(civic.gates.size()==3 and native!=hash(civic.expanded_mask.get_image().get_data()),"Three gates plus blended road marks")
	yard.position = yard.civic_gate_center(0)
	view.update_yard(yard,.5,-1,Vector2.ZERO)
	check(civic.gates[0].progress==1. and civic.gates[-3].progress==0.,"Only nearby day gate opens")
	build(yard,"foundry")
	view.update_yard(yard,.15,-1,Vector2.ZERO)
	var foundry = civic.ruins.foundry
	check(not foundry.site.visible and foundry.debris.visible and foundry.sparks.visible and civic.additions.foundry.scale.y<1.,"Rubble clears while one replacement assembles")
	view.update_yard(yard,.7,-1,Vector2.ZERO)
	check(not foundry.debris.visible and not foundry.sparks.visible and civic.additions.foundry.scale.y==1.,"Animation ends without debris or lingering particles")
	build(yard,"robotics")
	view.update_yard(yard,.08,-1,Vector2.ZERO)
	yard.reduced=true
	build(yard,"ramp")
	view.update_yard(yard,.01,-1,Vector2.ZERO)
	check(not civic.ruins.robotics.sparks.visible and civic.ruins.ramp.sparks==null,"Reduced motion cancels current effects and skips new ones")
	for id in anchors:
		check(civic.additions[id].global_transform.is_equal_approx(anchors[id]),"Repair keeps the original foundation for "+id)
		check(civic.additions[id].is_visible_in_tree() and not civic.ruins[id].site.visible and not civic.ruins[id].debris.visible,"One completed model at "+id)
	yard.reduced=false
	check(yard.solids==solids,"No duplicate or shifted collisions after repairs")
	check_access(yard)
	check_save(yard,civic)
	yard.civic._built=1279
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(civic.additions.foundry.visible and civic.additions.robotics.visible and civic.additions.ramp.visible,"Built workshops and ramp appear")
	check(civic.muzzle("tower")!=null and civic.muzzle("coil")!=null and civic.muzzle("mortar")!=null and civic.muzzle("flak")!=null,"Four prop muzzle anchors active")
	yard.phase="night"
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(civic.gates[0].progress==0. and view.night_view.night_only.visible,"Gates close at night and normal combat effects remain")
	yard.phase="day"
	yard.civic._built=1
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(native==hash(view.island.road_mask.get_image().get_data()) and view.old_quay.visible and not civic.ground_marked,"Original road texture/trim restored when displaying an unexpanded game")
	check(not civic.perimeter.visible and civic.ruins.dynamo.site.visible and not civic.additions.dynamo.visible,"Showing an earlier game restores the booth ruin and hides expanded walls")
	yard.field.clear_civic_paths(yard)
	var local := yard.field.points.duplicate(true)
	check(masks==yard.field.masks and local.all(func(pile): return Array(pile).all(func(p): return not civic.Roads.reserved(p))),"New roads and aprons stay clear without deleting any pieces")
	yard.civic._built=3
	var field := preload("res://scripts/scatter.gd").new()
	field.seed_value = yard.field.seed_value
	field.saved_masks.assign(masks)
	field.build(yard)
	check(field.points==local and field.masks==masks,"Reload puts the same pieces beside the new paths")
	view.queue_free()
	await process_frame
	print("Civic production visuals: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))

func build(yard: Yard,id: String) -> void:
	yard.position = Yard.Civic.site(id)
	for part in yard.civic.recipe(id):
		yard.bag[part] = yard.civic.recipe(id)[part]
	check(yard.civic.build(yard,id),"Repair using the existing recipe for "+id)

func check_access(yard: Yard) -> void:
	yard.position = Vector2(0,3.35)
	for door: Vector2 in [Yard.Civic.FOUNDRY,Yard.Dynamo.FRONT,Yard.Civic.ROBOTICS]:
		for i in 100:
			yard.walk((door-yard.position).limit_length(.07)*14.,1./60.)
			if yard.position.distance_to(door)<.04:
				break
		check(yard.position.distance_to(door)<.04,"Open approach to "+str(door))
		for i in 30:
			yard.walk(Vector2.UP,1./60.)
		check(yard.position.y>2.76 and yard.position.y<2.81,"Foundation stops movement before the northern fence")
		yard.position=door

func check_save(yard: Yard,civic) -> void:
	var copy := Yard.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(yard.snapshot()))),"Civic save loads")
	civic.sync(copy,.01)
	for id in civic.ruins:
		var built := yard.civic.has("expansion" if id=="dynamo" else id)
		var ruin = civic.ruins[id]
		check(ruin.site.visible!=built and ruin.debris.visible!=built and ruin.elapsed==ruin.BUILD_TIME,"Restore without replaying the repair for "+id)
		if built:
			check(civic.additions[id].visible and civic.additions[id].scale.y==1.,"Restored finished model for "+id)
	civic.sync(yard,.01)

func fence_signature(civic) -> int:
	var seen: Array = []
	for section in civic.walls:
		for node in section.plinth.find_children("*","MeshInstance3D",true,false):
			if node.is_visible_in_tree():
				seen.append([node.get_aabb(),node.transform,node.mesh.get_rid(),node.material_override])
	return hash(seen)
