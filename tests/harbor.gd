extends SceneTree

const Yard = preload("res://scripts/yard.gd")

func _initialize():
	var y := Yard.new()
	y.zone=3
	y.tool=3
	y.pack=3
	y.intro_step=Yard.Intro.DONE
	y.position=Yard.COAST.DISPATCH
	y.bag[1]=2
	var kg := y.kg()
	assert(y.stash_all()==0 and y.kg()==kg)
	y.projects["dispatch"]=true
	assert(y.dispatch_load_kg()==kg and y.kg()==kg)
	assert(y.stash_all()==2 and y.stash_all()==0)
	assert(y.kg()==0 and y.cash==2*Yard.PARTS[1][2] and y.day_mass==kg and y.mass_total==kg)
	y.position=Yard.COAST.CRANE
	assert(not y.take_crane_return())
	y.salvage=15
	assert(y.start_crane() and y.take_crane_return())
	assert(y.position==Yard.COAST.CRANE_RETURN and not y.take_crane_return())
	y.position=Yard.COAST.BARGE_MOOR
	y.cash=Yard.BARGE_REPAIR_COST
	assert(not y.land(Yard.COAST.BARGE_LOCKER))
	assert(y.moor_barge() and not y.moor_barge() and y.cash==0)
	assert(y.land(Yard.COAST.BARGE_LOCKER))
	for i in 32:
		y.walk(Vector2.UP,.05)
	assert(y.position.y>=Yard.COAST.BARGE_END and y.position.y<Yard.COAST.BARGE_LOCKER.y)
	y.walk(Vector2.DOWN,.13)
	assert(y.near_barge_spares())
	var copy := Yard.new()
	assert(copy.restore(y.snapshot()))
	assert(copy.recover_barge_spares() and not copy.recover_barge_spares())
	assert(copy.kg()==Yard.COAST.BARGE_SPARES_KG)
	assert(y.restore(copy.snapshot()) and not y.recover_barge_spares())
	print("Dispatch, crane return, barge boundary and one-time salvage PASS")
	quit()
