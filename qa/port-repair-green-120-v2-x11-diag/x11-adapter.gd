extends "res://tests/port_mission.gd"

var port_scene: Node
var boot_count := 0

func _initialize() -> void:
	node_added.connect(_prepare_fixture_scene)
	super._initialize()

func _prepare_fixture_scene(node: Node) -> void:
	if node.scene_file_path!="res://main.tscn":
		return
	var path: Variant = node.get("save_path")
	if node.is_node_ready() or not path is String or not path.begins_with("user://qa-port-mission-"):
		printerr("PORT_GREEN_ADAPTER_UNEXPECTED_BOOT")
		quit(2)
		return
	# The old fixture is implicitly film-free in headless; preserve only that
	# setup detail via its existing control when using X11 for real sizes.
	node.set("play_cutscenes",false)
	port_scene = node
	boot_count+=1
	print("PORT_GREEN_BOOT ",boot_count)

func check(ok: bool, why: String) -> void:
	super.check(ok,why)
	if not ok:
		return
	if why.begins_with("PORT_UI_44PX_SAFE "):
		var key := why.get_slice(" ",1)
		var button := port_button(port_scene,key)
		if not is_instance_valid(button):
			printerr("PORT_GREEN_METRIC_TARGET_MISSING")
			quit(2)
			return
		var physical: Vector2i = root.size
		var pixel_scale: float = port_scene.get("notice_pixels")
		var rect := button.get_global_rect()
		print("PORT_GREEN_MET ",key," ",physical.x," ",physical.y," ",roundi(rect.size.x*pixel_scale*1000.)," ",roundi(rect.size.y*pixel_scale*1000.))
	elif why.begins_with("Dock paid once without skipping visit on day "):
		print("PORT_GREEN_DAY ",why.get_slice(" ",8))
	elif why=="Late first contact reads the repaired-dock greeting after real reload":
		if boot_count!=2 or failures!=0:
			printerr("PORT_GREEN_ADAPTER_FLOW_INCOMPLETE")
			quit(2)
			return
		print("PORT_GREEN_FLOW_OK")
