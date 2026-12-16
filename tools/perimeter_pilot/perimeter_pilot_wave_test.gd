extends SceneTree
const Pilot = preload("perimeter_pilot_wave.gd")
func _initialize():
	var land := PackedVector2Array([Vector2(-16,0),Vector2(-3,0),Vector2(0,0)])
	var water := PackedVector2Array([Vector2(0,16),Vector2(0,4),Vector2(0,0)])
	var pilot = Pilot.new()
	var shots := {}
	var stalls := 0
	var group_peaks := {}
	pilot.fire.connect(func(kind:String,_p:Vector2,_t:Vector2): shots[kind] = shots.get(kind,0)+1)
	pilot.configure(land,water,{"tower":Vector2(-4,1),"mortar":Vector2(1,-1),"coil":Vector2(0,6)})
	for i in 320:
		pilot.tick(.05)
		for lane in ["land","water"]:
			var n = pilot.units.filter(func(u:Dictionary): return u.lane==lane).size()
			group_peaks[lane] = maxi(group_peaks.get(lane,0),n)
		stalls = maxi(stalls,pilot.units.filter(func(u:Dictionary): return u.lane=="water" and u.stalled).size())
	assert(not pilot.active and pilot.repelled>0 and pilot.deployed==pilot.repelled+pilot.breaches)
	assert(shots.has("tower") and shots.has("mortar") and shots.has("coil"))
	assert(group_peaks.land>=4 and group_peaks.water>=3 and stalls>=2)
	var forever = Pilot.new()
	forever.configure(land,water,{})
	for i in 320:
		forever.tick(.05)
	assert(not forever.active and forever.repelled==0 and forever.breaches==forever.deployed)
	forever.configure(land,water,{})
	forever.tick(.3)
	var unit:Dictionary = forever.units[0]
	assert(forever.tap(unit.pos) and unit.hp<unit.max_hp and not forever.tap(unit.pos))
	print("Pilot PASS ",shots," group peaks ",group_peaks," stalls ",stalls)
	quit()
