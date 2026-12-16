extends SceneTree

const Yard := preload("res://scripts/yard.gd")

func _init() -> void:
	var y := Yard.new()
	y.zone = 2
	y.tool = 1
	y.shovel.repaired = true
	y.position = y.shovel.at
	assert(y.use_loader())
	var shovel := y.shovel
	y.field.seed_value = 23
	y.field.build(y)
	# Put the nearest piece behind the axle and a different slot at the bucket.
	shovel.heading = 0.
	shovel.speed = 3.
	var original := y.field.points[0].duplicate()
	y.field.points[0][0] = shovel.at-Vector2(0,.1)
	y.field.points[0][1] = shovel.at+Vector2(0,1.4)
	var mask := y.field.masks[0]
	var before := y.stock[0]
	assert(shovel.scoop(y))
	assert(y.field.masks[0]==(mask & ~2) and y.stock[0]==before-1)
	assert(shovel.cargo[0]==1 and shovel.charge<100.)
	y.field.points[0] = original
	var charge := shovel.charge
	shovel.travel_power(y,0.)
	assert(shovel.charge==charge)
	shovel.at = Yard.Loader.CELLS[1]
	y.position = shovel.at
	shovel.charge = 20.
	shovel.travel_power(y,0.)
	assert(shovel.charge==20. and shovel.used_cells==0 and not shovel.cell_available(y,1))
	y.cleared = 1
	shovel.travel_power(y,0.)
	shovel.travel_power(y,0.)
	assert(shovel.charge==60. and not shovel.cell_available(y,1))
	assert(y.kg()==0 and y._mass(shovel.cargo)==1)
	var saved := y.snapshot()
	var loaded := Yard.new()
	assert(loaded.restore(saved))
	loaded.field.build(loaded)
	assert(loaded.shovel.charge==60. and loaded.shovel.used_cells==2)
	assert(loaded.field.masks[0]==(mask & ~2) and loaded.shovel.cargo[0]==1)
	saved.loader.erase("charge")
	saved.loader.erase("used_cells")
	var legacy := Yard.new()
	assert(legacy.restore(saved) and legacy.shovel.charge==100.)
	saved.loader.charge = 101.
	assert(not Yard.new().restore(saved))
	var parked_at := shovel.at
	y._restock_at_dawn()
	assert(shovel.charge==100. and shovel.used_cells==0)
	assert(shovel.at==parked_at and shovel.cargo[0]==1)
	assert(shovel.cell_available(y,1))
	y.zone=3
	y.ridge_open=true
	for i in Yard.Loader.CELLS.size():
		var p: Vector2 = Yard.Loader.CELLS[i]
		assert(Yard.Road.region(p)==i)
		shovel.at=p
		shovel.charge=0.
		shovel.travel_power(y,0.)
		assert(shovel.charge==40.)
	shovel.charge = 0.
	shovel.pickup_wait = 0.
	shovel.at = Yard.SCALE
	assert(not shovel.scoop(y) and shovel.can_dump(y))
	assert(shovel.move(Vector2.DOWN,.1,y).length()>0.)
	assert(shovel.start_dump(y))
	shovel.tick(y,2.)
	assert(y.mass_pending==1)
	# Actual night-to-day transition, both normal and missed-bed shifts.
	for missed_bed: bool in [false,true]:
		var overnight := Yard.new()
		overnight.zone = 1
		overnight.shovel.repaired = true
		overnight.shovel.at = Yard.Loader.CELLS[1]
		overnight.shovel.charge = 0.
		overnight.shovel.used_cells = 2
		overnight.shovel.cargo[0] = 1
		overnight.energy = 0
		overnight._open_night(missed_bed)
		assert(overnight.shovel.charge==0.)
		if overnight.blackout_left>0.:
			overnight.tick(overnight.blackout_left)
		overnight.tick(Yard.Raids.LIMIT)
		assert(overnight.phase=="day" and overnight.day==2)
		assert(overnight.energy==overnight.max_energy())
		assert(overnight.shovel.charge==100. and overnight.shovel.used_cells==0)
		assert(overnight.shovel.at==Yard.Loader.CELLS[1] and overnight.shovel.cargo[0]==1)
	print("PASS loader cells, collection and saves")
	quit()
