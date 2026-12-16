extends SceneTree
# Original thumbnails rendered from the very same models as the yard.
const World = preload("res://scripts/world.gd")

# Ortho span / target height. Keep small recipe components legible even
# in the 34 px inventory cells, without enlarging their in-world meshes.
const FRAMES := {
	12:Vector2(.76,.18),13:Vector2(.61,.24),19:Vector2(.75,.25),
	20:Vector2(1.13,.24),22:Vector2(.84,.12),23:Vector2(1.16,.39),24:Vector2(1.16,.39),
}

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
	photo.size = Vector2i(128,128)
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
	cam.position = Vector3(1.7,1.55,2.4)
	cam.current = true
	for i in range(World.Yard.PARTS.size()):
		var part: Node3D = maker._part(i)
		var frame: Vector2 = FRAMES.get(i,Vector2(1.5,.27))
		cam.size = frame.x
		cam.look_at(Vector3(0,frame.y,0))
		photo.add_child(part)
		part.rotation_degrees.y = -14
		await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		await RenderingServer.frame_post_draw
		var filename := ProjectSettings.globalize_path("res://assets/parts/thumbs/%02d.png" % i)
		var picture := photo.get_texture().get_image()
		if picture.get_used_rect().size.x < 14 or picture.save_png(filename) != OK:
			printerr("No usable thumbnail for part ",i)
			quit(1)
			return
		photo.remove_child(part)
		part.queue_free()
	print("Rendered all in-game part portraits.")
	quit()
