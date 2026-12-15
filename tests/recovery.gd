extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	for marine in [true,false]:
		var y := Yard.new()
		y.zone = 3
		y.ridge_open = not marine
		y.cash = 3000
		y.tool = 3
		var m := y.boat if marine else y.digger
		var home := m.at
		y.bag[6] = 1
		y.warehouse[7 if marine else 9] = 1
		y.position = m.PIER if marine else home
		check(m.use(y) and m.use(y) and m.occupied,"Enter "+m.id())
		check(not m.begin(y,2),"Remote extraction denied")
		for i in 12:
			y.walk(Vector2.UP,.1)
		check(m.at.y<home.y and m.at==y.position,"Moves on own terrain")
		m.at = m.sources()[0]+Vector2.DOWN
		y.position = m.at
		check(m.begin(y,0) and not m.use(y),"Lock while extracting")
		for i in 4:
			check(m.state()==(m.LIFT if marine else m.DIG)[i],"Extraction phase")
			y.walk(Vector2.ZERO,.25)
			var clone := Yard.new()
			check(clone.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Save during extraction")
			y = clone
			m = y.boat if marine else y.digger
			y.walk(Vector2.ZERO,.25)
		check(m.cargo==1 and not m.begin(y,0),"No duplicate source")
		if marine:
			m.at = m.ISLAND+Vector2.RIGHT*1.5
			y.position = m.at
			check(m.use(y) and y.on_island(),"Disembark on island")
			var copy := Yard.new()
			check(copy.restore(y.snapshot()) and copy.boat.use(copy),"Return to boat after reload")
			y = copy
			m = y.boat
		m.at = home
		y.position = home
		y.energy = 0
		var cash := y.cash
		check(m.use(y) and m.cargo==0 and y.mass_pending>0 and y.cash==cash,"Unload only")
		var due := y.money_pending
		check(m.use(y) and not y.driving,"Safe exit")
		y.tick(30.)
		y.tick(30.)
		check(y.cash==cash+due and due>0,"Only one sale")
	quit(int(failures>0))
