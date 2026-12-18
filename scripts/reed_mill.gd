extends "res://scripts/workshop.gd"

# A pump house on pilings. The wheel projects over the impounded channel,
# not the walkable bank, and the spray rises from its retreating buckets.
const Siding := preload("res://scripts/siding.gd")
const GREEN := "#427e70"
const PATINA := "#63a092"
const WET := "#643f35"
const HUB := Vector3(-.776,1.02,1.491)
var wheel: MeshInstance3D
var spray: CPUParticles3D
var wheel_start := -1.

func build(world):
	place(world,Vector2(-20.5,29.3),"ReedMill",Vector2(4.,2.8))
	for x in [-1.77,-.05,1.76]:
		for z in [-1.09,.819]:
			drum(x,.54,z,.15,1.15,WET,7)
			drum(x,.22,z,.172,.177,IRON,7)
		beam(Vector3(x,.16,-1.03),Vector3(x,.875,.812),.126,OAK)
	box(0,.84,-.09,3.98,.239,2.44,OAK)
	box(1.09,.965,.82,1.71,.122,1.16,PINE)
	box(0,1.57,-.276,3.69,1.388,1.94,WET)
	for i in 16:
		var x := -1.738+i*.231
		for side in [-1,1]:
			box(x,1.585,-.276+side*.981,.206,1.385,.116,"#ae7343" if i%3 else OAK)
	for side in [-1,1]:
		for k in 6:
			box(side*1.867,1.581,-1.052+.318*k,.101,1.386,.291,PINE if k%4 else OAK)
		for y in [1.01,2.227]:
			box(0,y,-.276+side*.996,3.976,.14,.191,WET)
		for x in [-1.79,-.063,1.774]:
			box(x,1.591,-.276+side*1.03,.102,1.47,.112,OAK)
	# Half-open shutters with an amber oil lamp over the service deck.
	box(.851,1.546,.783,.872,1.229,.128,IRON)
	for i in 5:
		box(.851+(i-2)*.142,1.56,.86,.126,1.077,.101,GREEN)
	box(.851,1.581,.921,.716,.083,.061,TEAL)
	box(.851,1.801,.934,.356,.248,.076,CREAM)
	for x in [1.581,.158]:
		drum(x,1.258,1.285,.062,.64,WET,7)
		drum(x,1.531,1.285,.072,.149,BRASS,8)
	beam(Vector3(.158,1.421,1.285),Vector3(1.581,1.421,1.285),.076,OAK)
	drum(1.531,1.936,1.011,.123,.241,"#ffbf63",8)
	for y in [1.784,2.095]:
		drum(1.531,y,1.011,.165,.075,IRON,8)
	beam(Vector3(1.531,2.12,1.011),Vector3(1.531,2.23,.741),.061,IRON)
	drum(HUB.x,HUB.y,.912,.18,1.77,IRON).rotation.x=PI*.5
	_roof()
	bake()
	_wheel()
	spray=plume("Wake",Vector3(HUB.x-.431,.065,HUB.z+.087),19,"#bcf4df",Vector3(.069,.122,.061),2.45)
	spray.direction=Vector3(-.48,1.,.165)
	spray.particle_flag_align_y=true
	spray.spread=41
	spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents=Vector3(.101,.016,.205)
	spray.gravity=Vector3.DOWN*10.
	spray.lifetime=.448

func _roof():
	# Oxidised seam roof; fill the two triangular ends under the peak.
	for s in [-1,1]:
		for j in 5:
			box(s*1.75,2.27+j*.105,-.276,.24,.112,2.-j*.371,OAK)
		for k in 9:
			var x := (k-4)*.458
			box(x,2.518,-.276+s*.646,.465,.141,1.533,GREEN if k%4 else PATINA).rotation.x=s*.441
			box(x-.225,2.584,-.276+s*.646,.045,.086,1.544,PATINA).rotation.x=s*.441
	box(0,2.889,-.276,4.264,.129,.232,TEAL)
	drum(1.39,2.914,-.517,.123,.77,PLATE,8)
	drum(1.39,3.28,-.517,.195,.074,IRON,8)

func _wheel():
	frame=Node3D.new()
	for z in [-.249,.249]:
		hoop(Vector3(0,0,z),.924,.121,WET).rotation.x=PI*.5
		hoop(Vector3(0,0,z),.822,.063,PINE).rotation.x=PI*.5
		for i in 4:
			box(0,0,z,1.83,.083,.093,OAK).rotation.z=i*PI/4.
	for i in 16:
		var a := i*TAU/16.
		var dir := Vector2.from_angle(a)
		box(dir.x*.967,dir.y*.967,0,.24,.093,.592,PINE if i%3 else OAK).rotation.z=a+.214
		if i%2==0:
			drum(dir.x*.853,dir.y*.853,.31,.05,.083,BRASS,6).rotation.x=PI*.5
	drum(0,0,0,.235,.73,IRON,10).rotation.x=PI*.5
	drum(0,0,.383,.169,.059,BRASS,8).rotation.x=PI*.5
	wheel=bake("Paddles",HUB)

func powered(yard) -> bool:
	return yard.station_open(Siding.REED)

func pose(time:float,active:bool):
	if not active:
		wheel_start=-1.
	elif wheel_start<0.:
		wheel_start=time
	wheel.rotation.z=fposmod(-(time-wheel_start)*.932,TAU) if active else 0.
	spray.visible=active
	spray.emitting=active
	spray.initial_velocity_max=2.46+.33*sin(wheel.rotation.z*16.)
