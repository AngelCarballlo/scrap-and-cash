extends SceneTree
const Yard := preload("res://scripts/yard.gd")
var failures := 0
func check(ok:bool, why:String):
	if not ok:
		printerr(why)
		failures += 1
func _initialize():
	for tier in 3:
		var y := Yard.new()
		y.jump_boots=1
		for i in tier:
			y.watch.upgrade_fence()
		var fence: Vector2 = y.Raids.PORTS[1]
		var inside := fence+Vector2.RIGHT*1.65
		var outside := fence+Vector2.LEFT*1.65
		y.position=inside
		for i in 45:
			y.walk(Vector2.LEFT,1./60.)
		check(y.position.x>fence.x,"Ordinary walking blocked at tier %d"%tier)
		y.position=inside
		check(y.start_jump(Vector2.LEFT,1.),"Start charged jump")
		y.tick(y.JUMP_TIME*.5)
		check(y.jump_height()>1.75,"Feet clear reinforced panel")
		y.tick(y.JUMP_TIME*.5)
		check(y.position.x<fence.x-.19,"Jump exits yard at tier %d"%tier)
		y.position=outside
		check(y.start_jump(Vector2.RIGHT,1.),"Start return jump")
		y.tick(y.JUMP_TIME)
		check(y.position.x>fence.x+.19,"Jump enters yard at tier %d"%tier)
		y.position=fence+Vector2.RIGHT*.42
		check(y.start_jump(Vector2.LEFT,.15),"Start short jump")
		y.tick(y.JUMP_TIME)
		check(y.position.x>fence.x,"Short hop leaves player on original side")
		y.position=fence+Vector2.RIGHT*1.65
		check(y.start_jump(Vector2.LEFT,.88),"Start grazing jump")
		y.tick(y.JUMP_TIME)
		check(y.position.x>=fence.x+.19,"A grazing jump cannot land inside a fence")
	quit(int(failures>0))
