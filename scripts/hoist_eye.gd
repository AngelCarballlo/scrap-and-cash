extends Control

# A touchable extension of the metal eye when the bow hides it. All distances
# here are logical screen points, independent of resolution and render scale.
const RADIUS := 23.
var key := ""
var eye: Vector2
var handle: Vector2
var side := 1.

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func sync(w,keys: Array) -> void:
	var next := ""
	var nearest := INF
	var boat = w.current_interaction_yard.boat
	for item: String in keys:
		if item.length()==4 and item.begins_with("V03"):
			var d: float = boat.at.distance_squared_to(boat.sources()[int(item.right(1))])
			if d<nearest:
				next = item
				nearest = d
	if next.is_empty():
		key = ""
		hide()
		return
	var ratio: Vector2 = w.size/Vector2(w.viewport.size)
	var capstan: MeshInstance3D = w.interact_meshes[next][0]
	var hull: Vector3 = w.recovery_models.V03[0].global_position+Vector3.UP*.70
	var center: Vector2 = w.cam.unproject_position(hull)*ratio
	var edge: Vector2 = w.cam.unproject_position(hull+w.cam.global_transform.basis.x*1.32)*ratio
	eye = w.cam.unproject_position(capstan.to_global(Vector3(0,.463,0)))*ratio
	var clearance := center.distance_to(edge)+RADIUS
	if next!=key:
		side = 1. if eye.x>=center.x else -1.
		var dock: int = boat.dock_index(w.current_interaction_yard)
		if dock>=0:
			var land: Vector2 = w.Yard.Arch.PORTS[dock][1]
			var pier: Vector2 = w.cam.unproject_position(Vector3(land.x,0,land.y))*ratio
			side = 1. if pier.x<center.x else -1.
	key = next
	handle = eye
	if eye.distance_to(center)<clearance:
		handle.x = clampf(center.x+side*clearance,RADIUS+3.,w.size.x-RADIUS-3.)
	show()
	queue_redraw()

func hit(point: Vector2) -> bool:
	return point.distance_to(handle)<=RADIUS or point.distance_to(eye)<=14.

func _draw() -> void:
	if eye==handle:
		return
	var rope := handle.direction_to(eye)
	var end := handle+rope*16.
	var dark := Color("#233339")
	var brass := Color("#ffbf42")
	draw_line(eye,end,dark,5.,true)
	draw_line(eye,end,brass,2.,true)
	draw_circle(handle,18.,dark,true,-1.,true)
	draw_arc(handle,13.,0.,TAU,32,brass,5.,true)
	draw_arc(handle,13.,PI*1.05,PI*1.6,12,Color("#fff6ca"),2.,true)
	draw_circle(handle,5.,brass,true,-1.,true)
