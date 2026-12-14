extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var y = preload("res://scripts/yard.gd").new()
	var w = preload("res://scripts/world.gd").new()
	root.add_child(w)
	w.setup(y)
	y.dog=true
	y.workers=2
	w.update_yard(y,.016,-1,Vector2.ZERO)
	assert(w.dog and w.staff.size()==2)
	for id in ["neutral","unsure","happy","angry"]:
		y.react(id)
		w.art.react(y,0.)
		for key in w.art.faces:
			assert(w.art.faces[key].visible==(key==id))
	for zone in 4:
		y.zone=zone
		w.update_yard(y,.016,-1,Vector2.ZERO)
		assert(w.loader_root.visible==(zone>0))
		assert(w.art.bridge[0].get_child(24).visible==(zone>0))
		assert(w.art.bridge[1].get_child(24).visible==(zone>2))
	for kind in ["boss_spider","boss_hammer","boss_king"]:
		var agent = w.night_view._agent(true,kind)
		w.night_view._pose_agent(agent,1.,"strike",false)
	print("SCRAPPYARD OK")
	quit()
