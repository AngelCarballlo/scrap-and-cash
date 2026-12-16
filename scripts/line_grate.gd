extends "res://scripts/workshop.gd"

# Service cover over the three outgoing lines. All treads are flush;
# the cache and the jumping volume are still registered by World.
const BLUE := "#376580"
const COPPER := "#b76837"
const MARK := "#d5a351"

func build(world,at:Vector2,shape:Vector3):
	w=world
	site=MeshInstance3D.new()
	site.name="LineGrate"
	site.position=Vector3(at.x,0.,at.y)
	w.stage.add_child(site)
	frame=Node3D.new()
	var width:=shape.x
	var depth:=shape.z
	var top:=shape.y
	# Two trestles with splayed legs and a dark access well between them.
	box(0,.244,0,width-.59,.492,depth-.70,DARK)
	for side in [-1,1]:
		var x:float=side*(width*.5-.277)
		box(x,.076,0,.41,.158,depth-.12,PLATE)
		for s in [-1,1]:
			beam(Vector3(x,.118,s*.975),Vector3(x,.56,s*.71),.177,BLUE)
			drum(x,.165,s*1.025,.08,.055,ZINC,6)
			beam(Vector3(x,.109,s*.875),Vector3(x-side*.307,.51,s*.875),.077,IRON)
		box(x,top-.219,0,.21,.131,depth-.136,IRON)
	# Three lines can be seen through the south face below the slats.
	for x in [-.414,0.,.414]:
		drum(x,.31,.887,.122,.29,BLUE,10).rotation.x=PI*.5
		drum(x,.31,1.003,.124,.071,ZINC,10).rotation.x=PI*.5
		drum(x,.31,1.054,.081,.081,COPPER,10).rotation.x=PI*.5
		drum(x,.247,1.09,.045,.189,COPPER,8).rotation.x=-.42
		drum(x,.093,1.111,.084,.186,IRON,8)
	# Open tread slots in two leaves; reveal the joists, not the void.
	box(0,top-.146,0,width-.026,.153,depth-.026,IRON)
	for side in [-1,1]:
		box(0,top-.058,side*(depth*.5-.079),width,.116,.158,BLUE)
		box(side*(width*.5-.151),top-.057,0,.302,.114,depth-.316,ZINC)
		for s in [-1,1]:
			box(side*(width*.5-.142),top-.153,s*(depth*.5-.169),.265,.076,.337,MARK)
		for j in 10:
			var z:float=(j-4.5)*(depth-.33)/10.
			box(side*.598,top-.038,z,.968,.076,.146,PLATE if j%4 else "#567586")
	box(0,top-.052,0,.19,.104,depth-.316,BLUE)
	bake()
