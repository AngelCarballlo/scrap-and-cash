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
	var at := Yard.Raids.PORTS[0] as Vector2
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x>at.x,"An intact west panel stops the actor from inside")
	expect(move(y,at+Vector2.LEFT*.7,Vector2.RIGHT).x<at.x,"The same panel stops the actor from outside")
	y.watch.panels[0] = 0
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x<at.x-.5,"A breach is walkable")
	y.cash=500
	y.position=at+Vector2.RIGHT*.5
	expect(y.mend(0),"Panel can be repaired from the inside")
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x>at.x,"Repair restores collision immediately")
	y.watch.upgrade_fence()
	expect(move(y,at+Vector2.RIGHT*.7,Vector2.LEFT).x>at.x,"Higher tiers keep their collision")
	var fixed := Vector2(-14.45,7.)
	expect(move(y,fixed+Vector2.RIGHT*.7,Vector2.LEFT).x>fixed.x,"Permanent fence between panels blocks")
	expect(move(y,Vector2(-13.8,2.4),Vector2.LEFT).x< -15.,"The opening north of the side fence still works")
	var dock := Vector2(10.3,12.72)
	expect(move(y,dock+Vector2.UP*.55,Vector2.DOWN,14).y<dock.y,"The dock span blocks before repairs")
	y.arms_port_day=2
	expect(move(y,dock+Vector2.UP*.55,Vector2.DOWN,14).y>dock.y,"The dock opening is walkable when its mesh is hidden")
	expect(move(y,at,Vector2.RIGHT).x > at.x+.9,"An old save inside the fence may walk out")
	y.position=at+Vector2.RIGHT*.7
	var route:=Route.new()
	var goal:=at+Vector2.LEFT
	route.plan(y,goal)
	expect(not route.path.is_empty() and route.path.size()>8,"Tap routing plans a detour around intact fences")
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
	print("Fence collision: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
