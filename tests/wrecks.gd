extends SceneTree
const Yard = preload("res://scripts/yard.gd")

func _initialize() -> void:
	for i in Yard.Wrecks.CENTERS.size():
		var y := Yard.new()
		var p: Vector2 = Yard.Wrecks.CENTERS[i]
		var level: int = Yard.Wrecks.LEVEL[i]
		y.zone = y.area_at(p)
		y.position = p+Vector2.DOWN*1.35
		y.walk(Vector2.UP,.25)
		assert(y.position.y>=p.y+.72)
		assert(y.nearby_wreck()==i)
		y.maul = level-1
		assert(not y.dismantle_wreck())
		y.maul = 3
		y.phase = "night"
		assert(not y.dismantle_wreck())
		y.phase = "day"
		y.energy = 0
		assert(not y.dismantle_wreck())
		y.energy = 70
		assert(y.dismantle_wreck() and not y.dismantle_wreck())
		var copy := Yard.new()
		assert(copy.restore(JSON.parse_string(JSON.stringify(y.snapshot()))))
		assert(not copy.blocked(i))
		copy.walk(Vector2.UP,.25)
		assert(copy.position.y<p.y)
	var shop := Yard.new()
	shop.position = Yard.SHOP
	shop.intro_step = Yard.Intro.DONE
	for i in range(3):
		shop.zone = i
		shop.cash = shop.price("maul")
		assert(shop.buy("maul"))
		shop.zone = i+1
		shop.position = Yard.Wrecks.CENTERS[2*i]+Vector2.DOWN
		assert(shop.dismantle_wreck())
		shop.position = Yard.SHOP
	for gear in ["tool","boots","jump_boots"]:
		for rank in range(1,4):
			shop.cash = shop.price(gear)
			assert(shop.buy(gear))
			assert(shop.get(gear)==rank)
		assert(shop.price(gear)<0)
	var saved := Yard.new()
	assert(saved.restore(JSON.parse_string(JSON.stringify(shop.snapshot()))))
	assert(saved.maul==3 and saved.jump_boots==3 and saved.boots==3 and saved.tool==3)
	print("Wreck collision, purchase, tiers and save PASS")
	quit()
