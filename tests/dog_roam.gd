extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const Roam := preload("res://scripts/dog_roam.gd")

func _initialize():
	var dog := Roam.new()
	dog._rng.seed=44
	var y := Yard.new()
	y.position=Vector2(7.,8.)
	var actions: Dictionary = {}
	var poses: Dictionary = {}
	for i in 2700:
		dog.tick(y,.06,y.position)
		assert(y.land(dog.at,false) and dog.at.distance_to(y.position)<5.)
		actions[dog.action]=true
		poses[dog.at.snapped(Vector2.ONE*.45)]=true
	for act in ["trot","sniff","rest","bark","mark"]:
		assert(actions.has(act))
	assert(poses.size()>12)
	y.zone=1
	y.position=Yard.ARMS_PORT
	dog.tick(y,.06,y.position)
	assert(y.land(dog.at,false) and dog.at.distance_to(y.position)<5.)
	quit()
