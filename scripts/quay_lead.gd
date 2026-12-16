extends "res://scripts/workshop.gd"

# A return line on two flanged rollers, fastened to four existing footings.
# The loaded side is taut; the return hangs below the keeper.
const PAINT := "#994738"
const ROPE := "#ae8051"

func build(world):
	w = world
	site = MeshInstance3D.new()
	site.name = "QuayLead"
	site.position = Vector3(-10.2,0,-30.7)
	w.stage.add_child(site)
	frame = Node3D.new()
	for i in 4:
		var x := .57*i
		w._solid(Vector3(-10.2+x,0,-30.7),Vector3(.44,0,.44))
		box(x,.037,0,.43,.074,.43,DARK)
		box(x,.113,0,.33,.078,.29,PLATE)
		for edge: int in [-1,1]:
			drum(x+.163*edge,.103,.163,.046,.055,ZINC,6)
	box(.855,.187,0,2.08,.078,.30,IRON)
	box(.855,.244,0,2.03,.046,.24,PAINT)
	for i in 2:
		var x := .57+i*.57
		box(x,.45,0,.074,.41,.10,PLATE)
	drum(.855,.607,0,.073,.65,TEAL,8).rotation.z=PI/2
	_roller(0.,.53,-1)
	_roller(1.71,.72,1)
	_line(Vector3(0,.53,-.161), Vector3(1.71,.72,-.161))
	var last := Vector3(0,.53,.161)
	for i in range(1,6):
		var t := i*.2
		var p := Vector3(t*1.71,lerpf(.53,.72,t)-.21*sin(t*PI),.161)
		_line(last,p)
		last = p
	bake()

func _line(a: Vector3,b: Vector3):
	var center := (a+b)*.5
	var link := drum(center.x,center.y,center.z,.052,a.distance_to(b)+.025,ROPE,7)
	link.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _roller(x: float,h: float,side: int):
	taper(x,(h+.17)*.5,0,.181,.112,h-.33,TEAL,8)
	drum(x,h,0,.117,.212,IRON,10)
	for edge: int in [-1,1]:
		drum(x,h+edge*.11,0,.209,.071,PAINT,10)
	drum(x,h+.163,0,.139,.04,PINE,8)
	drum(x,h+.202,0,.075,.052,IRON,6)
	var last := Vector3(x,h,-.161)
	for i in range(1,6):
		var angle := PI*i/5.
		var point := Vector3(x+sin(angle)*.161*side,h,-cos(angle)*.161)
		_line(last,point)
		last = point
