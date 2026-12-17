extends SceneTree
const Yard := preload("res://scripts/yard.gd")
func _initialize():
    var y := Yard.new()
    var old := y.snapshot()
    old.erase("jump_boots")
    old["boost"]=2
    old["boost_wait"]=3.
    var p := Vector2(-21.,15.)
    for wall in y.COAST.CORRAL_PANELS:
        y.add_solid(wall,&"jump_platform")
    y.add_solid(y.COAST.JUMP_PLATFORM,&"jump_platform")
    assert(y.restore(old) and y.jump_boots==2)
    y.position = p+Vector2.RIGHT*1.3
    assert(y.recover()==-1)
    y.position = p+Vector2.RIGHT*3.1
    assert(y.start_jump(Vector2.LEFT,1.))
    y.tick(.26)
    assert(y.jump_height()>.7 and y.recover()==-1)
    y.tick(.38)
    assert(y.COAST.CORRAL.has_point(y.position))
    assert(y.recover()==12 and y.bag[3]==0 and y.jump_charge_rate()>1.4 and y.recover()==-1)
    for i in 45:
        y.walk(Vector2.RIGHT,1./60.)
    assert(y.COAST.CORRAL.has_point(y.position))
    assert(y.start_jump(Vector2.RIGHT,1.))
    y.tick(y.JUMP_TIME)
    assert(not y.COAST.CORRAL.has_point(y.position))
    y.zone=2
    y.position=Vector2(67.6,-11.8)+Vector2.LEFT*3.1
    assert(y.start_jump(Vector2.RIGHT,1.))
    y.tick(y.JUMP_TIME)
    assert(y.raised_level(y.position)>.7 and y.recover()==13)
    var save := y.snapshot()
    assert(not save.has("boost") and Yard.new().restore(save))
    print("Jump migration, arc, corral and platform caches: PASS")
    quit()
