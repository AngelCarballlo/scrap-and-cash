extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const World := preload("res://scripts/world.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var y := Yard.new()
	var w := World.new()
	root.add_child(w)
	w.setup(y)
	y.zone = 2
	y.tool = 1
	y.shovel.repaired = true
	y.position = y.shovel.at
	assert(y.use_loader())
	var shovel := y.shovel
	shovel.at = y.sites[0].at
	y.position = shovel.at
	shovel.heading = 0.
	shovel.speed = 3.
	y.stock.fill(0)
	y.stock[0] = 3
	var front_left := shovel.at+Vector2(-.42,1.51)
	var front_right := shovel.at+Vector2(.44,1.72)
	y.field.points[0][0] = front_left
	y.field.points[0][1] = front_right
	y.field.points[0][2] = shovel.at+Vector2(0,-.8)
	y.field.masks[0] = 7
	var dropped := shovel.at+Vector2(.25,1.25)
	y.ground_drops.append({"part":2,"count":2,"at":dropped})
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var holder := w.site_visuals[0]
	if not is_instance_valid(holder):
		holder = w._make_site(0,y)
	w.update_yard(y,0.,-1,Vector2.ZERO)
	assert(shovel.scoop(y))
	assert(y.stock[0]==1 and y.field.masks[0]==4, "One swipe must clear both front slots, not the piece behind")
	assert(y.ground_drops.is_empty() and shovel.cargo[0]==2 and shovel.cargo[2]==2, "Both dropped objects enter the bucket exactly once")
	assert(not shovel.scoop(y), "No repeated pickup while the bucket lifts")
	w.update_yard(y,.016,-1,Vector2.ZERO)
	var parts: MultiMesh = holder.get_node("Parts").multimesh
	assert(parts.visible_instance_count==1 and not holder.get_child(0).visible and not holder.get_child(1).visible)
	assert(w.drop_nodes.is_empty())
	var load := w.bucket.get_node("Load")
	assert(load.get_child_count()==4)
	var flight_points: Array[Vector2] = []
	for child in load.get_children():
		var p: Vector3 = child.global_position
		flight_points.append(Vector2(p.x,p.z))
	for source in [front_left,front_right]:
		assert(flight_points.any(func(p: Vector2): return p.is_equal_approx(source)), "The visible mesh starts where the ground piece was")
	y.reduced = true
	w.update_yard(y,.016,-1,Vector2.ZERO)
	for child in load.get_children():
		assert(child.position.length()<1., "Reduced motion snaps any pieces still flying into the bucket")
	var saved := y.snapshot()
	var copy := Yard.new()
	assert(copy.restore(saved) and copy.shovel.cargo==shovel.cargo)
	assert(copy.ground_drops.is_empty() and copy.stock[0]==1)
	shovel.pickup_wait = 0.
	shovel.cargo.fill(0)
	shovel.cargo[0] = shovel.capacity()-1
	y.ground_drops.append({"part":0,"count":2,"at":dropped})
	assert(shovel.scoop(y) and shovel.cargo[0]==shovel.capacity() and y.ground_drops[0].count==1, "Only pieces that fit disappear")
	print("PASS loader scoops a visible pile, keeps exactly what fits and saves it")
	quit()
