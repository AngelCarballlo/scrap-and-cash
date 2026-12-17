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
	for id in ["neutral","wary","wry","alert","satisfied"]:
		w.art.expression = id
		y.react("angry")
		w.art.react(y,0.)
		for key in w.art.faces:
			assert(w.art.faces[key].visible==(key==id))
	y.construction=1.5
	w.update_yard(y,.016,-1,Vector2.ZERO)
	assert(w.island.decks[0].get_child(2).visible)
	assert(w.island.cranes[0].visible and w.island.decks[0].get_child(2).position.y>0.)
	assert(not w.island.decks[0].get_child(4).visible)
	y.construction=0.
	y.reduced=true
	w.update_yard(y,.016,-1,Vector2.ZERO)
	for emitter in w.art.emitters:
		assert(not emitter.emitting)
	y.reduced=false
	for zone in 4:
		y.zone=zone
		w.update_yard(y,.016,-1,Vector2.ZERO)
		assert(w.loader_root.visible==(zone>=2))
		assert(w.island.decks[0].get_child(8).visible==(zone>0))
		assert(w.island.decks[2].get_child(8).visible==(zone>2))
	assert(w.island.links[0].visible)
	assert(not w.island.links[1].visible)
	y.ridge_open=true
	w.update_yard(y,.016,-1,Vector2.ZERO)
	assert(w.island.links[1].visible)
	var row := Control.new()
	root.add_child(row)
	w.art.portrait(row)
	assert(row.get_child(0).world_3d==w.art.head.get_world_3d())
	for index in 3:
		var preview := Control.new()
		row.add_child(preview)
		w.art.preview(w,preview,index,2)
		var model_name := "A0%d"%(index+1)
		var model := preview.get_child(0).get_node(model_name)
		assert(model.get_node("Rank1").visible and not model.get_node("Rank2").visible)
		assert(not w.night_view.night_only.has_node(model_name))
	for kind in ["boss_spider","boss_hammer","boss_king"]:
		var agent = w.night_view._agent(true,kind)
		w.night_view._pose_agent(agent,1.,"strike",false)
	print("SCRAPPYARD OK")
	quit()
