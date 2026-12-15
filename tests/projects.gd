extends SceneTree

const Yard = preload("res://scripts/yard.gd")
const Projects = preload("res://scripts/yard_projects.gd")

func _initialize():
	var y := Yard.new()
	y.position=Yard.SHOP
	y.intro_step=Yard.Intro.DONE
	y.zone=2
	y.cash=5000
	assert(Projects.price("unknown")==-1 and not y.install_project("unknown"))
	assert(not y.install_project("dispatch"))
	y.zone=3
	y.bag[1]=2
	for id in Projects.IDS:
		var price := Projects.price(id)
		assert(price>0 and Projects.needs(id).is_empty())
		y.cash=price-1
		assert(not y.install_project(id) and y.cash==price-1)
		y.cash=2*price
		assert(y.install_project(id) and not y.install_project(id))
		assert(y.cash==price and y.bag[1]==2 and y.projects[id])
	var copy := Yard.new()
	assert(copy.restore(y.snapshot()) and copy.projects==y.projects)
	print("Shop projects, one payment and persistence PASS")
	quit()
