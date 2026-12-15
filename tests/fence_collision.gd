extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Route := preload("res://scripts/route.gd")
var failures := 0

func expect(ok:bool, why:String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func move(y:Yard,start:Vector2,dir:Vector2,frames:=28) -> Vector2:
	y.position=start
	for i in frames:
		y.walk(dir,1./60.)
	return y.position

func _initialize() -> void:
	var y := Yard.new()
	var at := Yard.Raids.PORTS[1] as Vector2
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x>at.x,"An intact west panel stops the actor from inside")
	expect(move(y,at+Vector2.LEFT*.7,Vector2.RIGHT).x<at.x,"The same panel stops the actor from outside")
	y.watch.panels[1] = 0
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x<at.x-.5,"A breach is walkable")
	y.cash=500
	y.position=at+Vector2.RIGHT*.5
	expect(y.mend(1),"Panel can be repaired from the inside")
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x>at.x,"Repair restores collision immediately")
	y.watch.upgrade_fence()
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x>at.x,"Higher tiers keep their collision")
	var fixed := Vector2(-14.45,7.3)
	expect(move(y,fixed+Vector2.RIGHT*.7,Vector2.LEFT).x>fixed.x,"Permanent fence between panels blocks")
	expect(move(y,Vector2(-13.8,2.4),Vector2.LEFT).x> -14.45,"The former north-west gap is sealed")
	var dock := Vector2(10.3,12.72)
	expect(move(y,dock+Vector2.UP*.55,Vector2.DOWN,14).y<dock.y,"The dock span blocks before repairs")
	y.arms_port_day=2
	expect(move(y,dock+Vector2.UP*.55,Vector2.DOWN,14).y>dock.y,"The dock opening is walkable when its mesh is hidden")
	expect(move(y,at,Vector2.RIGHT).x > at.x+.9,"An old save inside the fence may walk out")
	var press := Yard.Raids.gate_center(Yard.Raids.PRESS_GATE)
	var house := Yard.Raids.gate_center(Yard.Raids.HOUSE_GATE)
	y.position=Yard.HOME
	for index: int in Yard.Raids.AUTO_GATES:
		var center := Yard.Raids.gate_center(index)
		expect(not y.automatic_gate_open(index),"Distant gates stay closed")
		expect(y.fence_walls().any(func(rect: Rect2): return rect.has_point(center)),"Closed leaf has collision")
		expect(not y.fence_walls(true).any(func(rect: Rect2): return rect.has_point(center)),"Navigation can plan through the gate")
		y.position=center
		expect(y.automatic_gate_open(index),"Robot opens gate by proximity")
		expect(not y.fence_walls().any(func(rect: Rect2): return rect.has_point(center)),"Open gate removes collision")
		y.phase="night"
		expect(not y.automatic_gate_open(index,true),"Gates remain shut at night")
		expect(y.fence_walls().any(func(rect: Rect2): return rect.has_point(center)),"Night restores gate collision")
		y.phase="day"
		y.position=Yard.HOME
	expect(move(y,house+Vector2.DOWN*.7,Vector2.UP).y<house.y-.5,"Walk through house entrance")
	expect(move(y,press+Vector2.RIGHT*.7,Vector2.LEFT).x<press.x-.5,"Walk through press entrance")
	y.position=press+Vector2.RIGHT*.7
	var route:=Route.new()
	var goal:=press+Vector2.LEFT
	route.plan(y,goal)
	expect(not route.path.is_empty(),"Tap routing plans through automatic entrance")
	for i in 420:
		y.walk(route.steer(y,1./60.),1./60.)
	expect(y.position.distance_to(goal)<.25,"Tap routing still reaches the far side")
	y.car_repaired=true
	y.car_position=at+Vector2.RIGHT*1.35
	y.position=y.car_position
	y.car_heading=-PI/2.
	expect(y.board_car(),"Mount by the fence")
	for i in 35:
		y.walk(Vector2.LEFT,1./60.)
	expect(y.position.x>at.x,"The rider cannot drive through an intact fence")
	y.driving=false
	y.car_position=press+Vector2.RIGHT*1.35
	y.position=y.car_position
	y.car_heading=-PI/2.
	expect(y.board_car(),"Mount by automatic entrance")
	for i in 45:
		y.walk(Vector2.LEFT,1./60.)
	expect(y.position.x<press.x,"Motorcycle passes through automatic entrance")
	print("Fence collision: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
