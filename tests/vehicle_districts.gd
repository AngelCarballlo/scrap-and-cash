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
	old.loader.x=-42.48
	old.loader.z=-6.1
	assert(y.restore(old) and y.shovel.at.is_equal_approx(Vector2(-42.48,-6.1)))
	quit()
