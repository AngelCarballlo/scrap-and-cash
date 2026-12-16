extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")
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
	yard.civic.start_new()
	var view := World.new()
	view.size=Vector2(640,480)
	root.add_child(view)
	view.setup(yard)
	var civic = view.civic_view
	check(view.old_quay.visible and view.night_view.legacy_fence.visible and civic.district==null,"Original strip/walls visible before expansion")
	check(civic.repairs.visible and not civic.sites.expansion.visible,"Warehouse initially boarded; expansion not tappable early")
	var native := hash(view.island.road_mask.get_image().get_data())
	yard.day=2
	yard.civic._built=1
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(not civic.repairs.visible and civic.sites.expansion.visible,"Warehouse boards removed; expansion post ready")
	yard.civic._built=3
	view.update_yard(yard,.05,-1,Vector2.ZERO)
	check(not view.old_quay.visible and not view.night_view.legacy_fence.visible and civic.district.visible,"Expanded district replaces legacy walls without removing raid view")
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
	check(civic.additions.foundry.visible==false and civic.sites.foundry.visible,"Unbuilt foundry has construction marker only")
	check(civic.gates.size()==3 and native!=hash(civic.expanded_mask.get_image().get_data()),"Three gates plus blended road marks")
	yard.position = yard.civic_gate_center(0)
	view.update_yard(yard,.5,-1,Vector2.ZERO)
	check(civic.gates[0].progress==1. and civic.gates[-3].progress==0.,"Only nearby day gate opens")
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
	var masks := yard.field.masks.duplicate()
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

func fence_signature(civic) -> int:
	var seen: Array = []
	for section in civic.walls:
		for node in section.plinth.find_children("*","MeshInstance3D",true,false):
			if node.is_visible_in_tree():
				seen.append([node.get_aabb(),node.transform,node.mesh.get_rid(),node.material_override])
	return hash(seen)
