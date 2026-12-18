extends SceneTree
const Yard := preload("res://scripts/yard.gd")
func _initialize():
	var y:=Yard.new()
	assert(Yard.Road.region(y.car_position)==1)
	assert(Yard.Road.region(y.shovel.at)==2)
	y.position=y.car_position
	assert(not y.near_car())
	y.zone=1
	assert(y.near_car())
	y.position=y.shovel.at
	assert(not y.near_loader())
	y.zone=2
	assert(y.near_loader())
	var original:=Yard.new()
	var old:=original.snapshot()
	old.car_x=-8.9
	old.car_z=7.15
	old.loader.x=-39.
	old.loader.z=-5.
	assert(y.restore(old) and y.car_position==Yard.CAR_HOME and y.shovel.at==y.shovel.HOME)
	old.zone=1
	old.car_repaired=true
	old.loader.repaired=true
	# The originally tested parking spot now overlaps the closed bay
	# gate. The neighboring legal position must remain untouched.
	assert(y.restore(old) and y.car_position.is_equal_approx(Vector2(-8.9,7.15)))
	assert(y.shovel.at==Yard.Wrecks.CHARGER_EXIT)
	var parking := Vector2(-42.48,-6.1)
	old.loader.x=parking.x
	old.loader.z=parking.y
	old.loader.charge=41.
	old.loader.used_cells=2
	old.loader.cargo[1]=7
	assert(Yard.Pump.lane(parking) and Yard.Road.open(parking,old.zone))
	for stage in [0,1]:
		old.pump_stage=stage
		assert(y.restore(old) and y.pump_stage==stage and not y.land(parking,false))
		assert(not y.shovel.at.is_equal_approx(parking) and y.land(y.shovel.at,false))
		assert(y.shovel.charge==41. and y.shovel.used_cells==2 and y.shovel.cargo[1]==7)
	var pump := Yard.new()
	pump.zone=old.zone
	pump.day=6
	pump.arms_port_day=2
	pump.position=Yard.Pump.DOOR
	assert(pump.enter_pump())
	# Visit the real controls; normal movement between them is covered by pump_touch.
	pump.room_position=Yard.Pump.EAST
	assert(pump.operate_pump("pump_rake") and pump.pump_stage==1)
	pump.room_position=Yard.Pump.WEST
	for _notch in 3:
		assert(pump.operate_pump("pump_wheel"))
	pump.room_position=Yard.Pump.EXIT
	assert(pump.operate_pump("pump_exit") and not pump.indoors and pump.pump_stage==2)
	old.pump_stage=pump.pump_stage
	assert(y.restore(old) and y.shovel.at.is_equal_approx(Vector2(-42.48,-6.1)))
	assert(y.pump_stage==2 and y.land(parking,false))
	assert(y.shovel.charge==41. and y.shovel.used_cells==2 and y.shovel.cargo[1]==7)
	print("Vehicle districts: PASS (wet rescue and drained parking)")
	quit()
