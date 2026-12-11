extends SceneTree
# Original thumbnails rendered from the very same models as the yard.
const World = preload("res://scripts/world.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var maker := World.new()
	root.add_child(maker)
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
	cam.size = 1.5
	photo.add_child(cam)
	cam.position = Vector3(1.7,1.55,2.4)
	cam.look_at(Vector3(0,.27,0))
	cam.current = true
	for i in range(World.Yard.PARTS.size()):
		var part: Node3D = maker._part(i)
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
