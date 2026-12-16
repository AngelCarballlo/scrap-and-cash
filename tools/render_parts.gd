extends SceneTree
# Original thumbnails rendered from the very same models as the yard.
const World = preload("res://scripts/world.gd")

const PartArt := preload("res://scripts/part_art.gd")
const SIDE := 128
const INK := 112 # Leave 8px clear even on the long edge.

func portrait(picture: Image) -> Image:
	var box := picture.get_used_rect()
	var edge := maxi(box.size.x,box.size.y)
	if edge < 14 or not Rect2i(Vector2i.ZERO,picture.get_size()).grow(-1).encloses(box):
		return null
	var model := picture.get_region(box)
	var ratio := float(INK) / edge
	model.resize(roundi(box.size.x*ratio),roundi(box.size.y*ratio),Image.INTERPOLATE_CUBIC)
	var result := Image.create(SIDE,SIDE,false,model.get_format())
	result.blit_rect(model,Rect2i(Vector2i.ZERO,model.get_size()),(result.get_size()-model.get_size())/2)
	return result

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	# World.setup() normally adopts these nodes. The portrait pass skips
	# the island, so give the freshly allocated lights and rigs an owner.
	var before := Node.get_orphan_node_ids()
	var maker := World.new()
	root.add_child(maker)
	for id in Node.get_orphan_node_ids():
		var loose:=instance_from_id(id) as Node
		if id not in before and loose.get_parent()==null:
			maker.add_child(loose)
	var photo := SubViewport.new()
	photo.size = Vector2i(512,512)
	photo.own_world_3d = true
	photo.transparent_bg = true
	photo.msaa_3d = Viewport.MSAA_4X
	photo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(photo)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-55,-35,0)
	key.light_energy = 1.25
	photo.add_child(key)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#d6edff")
	env.environment.ambient_light_energy = .66
	photo.add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	photo.add_child(cam)
	cam.position = Vector3(1.7,1.95,2.4)
	cam.size = 2.0
	cam.look_at(Vector3(0,.32,0))
	cam.current = true
	for i in range(World.Yard.PARTS.size()):
		var part: Node3D = maker._part(i)
		photo.add_child(part)
		part.rotation_degrees.y = -14
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		var filename := ProjectSettings.globalize_path(PartArt.PATH % i)
		var picture := portrait(photo.get_texture().get_image())
		if picture == null or picture.save_png(filename) != OK:
			printerr("No usable thumbnail for part ",i)
			quit(1)
			return
		photo.remove_child(part)
		part.queue_free()
	print("Rendered all in-game part portraits.")
	quit()
