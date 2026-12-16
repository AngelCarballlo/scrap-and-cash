extends "res://scripts/workshop.gd"

# A snowbound observation cabin in rescue orange. The cups spin with the
# gust; the fabric tube lags slightly, pulled out away from the headland.
const POLAR := "#deebe9"
const RESCUE := "#dd5932"
const POST := Vector3(-.44,4.21,-.19)
var cups: MeshInstance3D
var sock: MeshInstance3D

func build(world):
	place(world,Vector2(-12.3,-73.25),"WeatherHut",Vector2(2.55,1.95))
	box(0,.162,0,2.55,.325,1.95,IRON)
	box(0,1.06,0,2.26,1.54,1.73,RESCUE)
	for s in [-1,1]:
		box(s*1.092,.98,0,.155,1.523,1.76,PLATE)
		box(0,1.35,.86*s,2.12,.75,.115,IRON)
		for j in 4:
			box((j-1.5)*.49,1.35,.938*s,.42,.55,.067,"#b7d6df" if j!=2 else "#ffd680")
		box(0,.96,.93*s,2.28,.092,.147,POLAR)
		for k in 6:
			box(s*1.19,.86+k*.114,.0,.12,.064,.74,ZINC).rotation.z=s*.18
	box(0,1.853,0,2.48,.207,1.96,IRON)
	box(0,1.99,0,2.49,.129,1.962,POLAR)
	for i in 7:
		var x := -.954+i*.28
		var length := .169+.116*sin(i*2.7+.61)
		taper(x,1.938-length*.46,.982,.012,.056,length,"#c1dfe8",6)
	for i in 5:
		box(-.72+i*.328,.58,.926,.16,.29,.074,CREAM if i%2 else IRON).rotation.z=.34
	# A raised instrument hatch and the short safety rail on its lee side.
	box(.668,2.088,.21,.76,.119,.992,IRON)
	box(.668,2.17,.21,.624,.086,.854,PLATE)
	for j in 3:
		box(.668,2.218,.108+j*.182,.475,.038,.072,ZINC)
	for x in [.213,1.083]:
		drum(x,2.24,-.709,.042,.41,IRON,6)
	beam(Vector3(.213,2.438,-.709),Vector3(1.083,2.438,-.709),.073,BRASS)
	_mast()
	bake()
	frame=Node3D.new()
	drum(0,0,0,.122,.24,BRASS,8)
	for i in 3:
		var angle := TAU*i/3.
		var dir := Vector3(cos(angle),0,sin(angle))
		var tangent := dir.cross(Vector3.UP)
		beam(Vector3.ZERO,dir*.68,.066,IRON)
		var cup := taper(.686*dir.x,0,.686*dir.z,.21,.091,.235,RESCUE,8)
		cup.quaternion=Quaternion(Vector3.UP,tangent)
		var p := dir*.686-tangent*.132
		drum(p.x,p.y,p.z,.172,.037,IRON,8).quaternion=cup.quaternion
	cups=bake("Anemometer",POST)
	frame=Node3D.new()
	for i in 5:
		taper(.161+.322*i,0,0,.303-.035*i,.268-.035*i,.322,RESCUE if i%2==0 else POLAR,10).rotation.z=-PI*.5
	hoop(Vector3.ZERO,.307,.064,IRON).rotation.z=PI*.5
	drum(1.61,0,0,.087,.044,PLATE,8).rotation.z=PI*.5
	sock=bake("Windsock",Vector3(.32,3.26,-.19))

func _mast():
	for s in [-1,1]:
		beam(Vector3(POST.x+.54*s,2.,-.19),Vector3(POST.x,3.81,-.19),.084,IRON)
		beam(Vector3(POST.x,2.,-.19+.58*s),Vector3(POST.x,3.81,-.19),.077,ZINC)
	for k in 4:
		drum(POST.x,2.16+.31*k,-.19,.38-.076*k,.073,RESCUE if k%2 else PLATE,8)
	drum(POST.x,3.11,-.19,.088,2.08,IRON,8)
	beam(Vector3(POST.x,3.26,-.19),Vector3(.32,3.26,-.19),.084,BRASS)
	beam(Vector3(POST.x,2.82,-.19),Vector3(.18,3.26,-.19),.055,PLATE)

func pose(time:float,_active:bool):
	cups.rotation.y=time*3.4-.41*cos(time*1.33)
	sock.rotation.z=-.194+.094*sin(time*1.33-.56)
	sock.rotation.y=.138*sin(time*2.13)
