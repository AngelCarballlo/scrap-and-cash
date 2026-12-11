extends SceneTree
# Original icon render from the game scene, rather than a screenshot of the UI.
const World = preload("res://scripts/world.gd")
const Yard = preload("res://scripts/yard.gd")

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	var y := Yard.new()
	var stage := World.new()
	stage.size = Vector2(1024,1024)
	root.add_child(stage)
	stage.setup(y)
	stage.cam.current = true
	stage.cam.size = 5.2
	var aim := Vector3(-2.51,.49,7.15)
	stage.cam.position = aim+Vector3(5.1,4.25,8.0)
	stage.cam.look_at(aim)
	stage.worker.position = Vector3(-1.04,.02,8.18)
	stage.worker.rotation.y = .39
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var filename := "/tmp/yard-coast-icon.png"
	var e := stage.viewport.get_texture().get_image().save_png(filename)
	quit(0 if e==OK else 1)
