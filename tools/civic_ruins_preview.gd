extends SceneTree

# Run with Godot's GL Compatibility renderer. Identical camera transforms
# across all three milestones make moving or duplicated fixtures visible.
const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")
const OUT := "res://docs/ruinas/"
var y := Yard.new()
var w := World.new()

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	root.size=Vector2i(1280,720)
	y.begin_intro()
	y.field.seed_value = 161226
	y.day_clock = 36.
	w.size=Vector2(root.size)
	root.add_child(w)
	w.setup(y)
	await capture("01-inicio")
	y.intro_step = Yard.Intro.DONE
	y.day=2
	build("warehouse")
	build("expansion")
	await capture("02-ampliacion")
	for id in ["foundry","robotics","ramp"]:
		build(id)
	await capture("03-reparacion")
	w.queue_free()
	await process_frame
	quit()

func build(id: String) -> void:
	y.position = Yard.Civic.site(id)
	for part in y.civic.recipe(id):
		y.bag[part] = y.civic.recipe(id)[part]
	var done := y.civic.build(y,id)
	assert(done)

func capture(prefix: String) -> void:
	for shop in [true,false]:
		y.position = Vector2(8.30,4.52) if shop else Vector2(9.2,18.05)
		w.snap_camera_next = true
		w.update_yard(y,1.,-1,Vector2.ZERO)
		var focus := Vector3(8.30,.72,1.66) if shop else Vector3(9.2,.03,20.18)
		w.cam.position = focus+(Vector3(1.55,5.10,8.45) if shop else Vector3(-2.20,3.54,4.32))
		w.cam.fov=39.
		w.cam.look_at(focus)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path := OUT+prefix+("-talleres.jpg" if shop else "-rampa.jpg")
		var error := w.viewport.get_texture().get_image().save_jpg(path,.93)
		assert(error==OK)
		print(path)
