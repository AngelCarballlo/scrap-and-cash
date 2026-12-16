extends "res://scripts/workshop.gd"

# Steam bank above the orange spring. A relief valve discharges through
# the white ceramic throat, rather than through an arbitrary roof point.
const COPPER := "#c46e3e"
const ENAMEL := "#397579"
const VENT := Vector3(.84,3.54,-.05)
var handwheel: MeshInstance3D
var steam: CPUParticles3D

func build(world):
	place(world,Vector2(-45,29.3),"SteamBank",Vector2(3.8,2.1))
	box(0,.134,0,3.8,.268,2.10,IRON)
	# Riveted horizontal drum on two saddles with an iron access cap.
	for z in [-.59,.48]:
		box(-.91,.54,z,1.52,.62,.34,ENAMEL)
		drum(-.91,1.31,z,.834,.135,PLATE,16).rotation.x=PI*.5
	drum(-.91,1.31,-.06,.784,1.81,COPPER,16).rotation.x=PI*.5
	drum(-.91,1.31,.84,.83,.143,IRON,16).rotation.x=PI*.5
	drum(-.91,1.31,.935,.626,.086,ENAMEL,16).rotation.x=PI*.5
	for i in 12:
		var ray := Vector2.from_angle(i*TAU/12.)*.72
		drum(-.91+ray.x,1.31+ray.y,.943,.052,.082,BRASS,6).rotation.x=PI*.5
	drum(-.91,1.31,.99,.223,.118,DARK).rotation.x=PI*.5
	# Upper crossover from the boiler to the pressure vessel.
	drum(-.91,2.30,-.04,.17,.67,ZINC)
	drum(-.91,2.18,-.04,.243,.12,IRON)
	drum(-.02,2.599,-.04,.156,1.86,ZINC).rotation.z=PI*.5
	for x in [-.71,.15]:
		drum(x,2.599,-.04,.216,.145,BRASS).rotation.z=PI*.5
	# Banded copper separator with a porcelain dial and the relief flue.
	drum(.84,1.25,-.05,.72,2.02,"#9c5037")
	for y in [.42,1.3,2.22]:
		drum(.84,y,-.05,.77,.161,IRON)
	taper(.84,2.54,-.05,.72,.32,.56,COPPER)
	drum(.84,3.07,-.05,.29,.51,PLATE)
	for y in [2.91,3.13]:
		drum(.84,y,-.05,.326,.124,CREAM)
	taper(.84,3.43,-.05,.32,.43,.22,BRASS)
	drum(.84,3.544,-.05,.35,.03,DARK)
	for i in 5:
		box(.84+(i-2)*.151,.862,.645,.092,.457,.09,"#ff9b35")
	drum(.84,1.83,.646,.396,.20,IRON).rotation.x=PI*.5
	drum(.84,1.83,.765,.306,.05,CREAM).rotation.x=PI*.5
	box(.89,1.91,.80,.051,.27,.04,"#b23829").rotation.z=-.53
	drum(.84,1.83,.829,.063,.071,DARK).rotation.x=PI*.5
	# Exposed condenser loop and a flush intake from the spring.
	drum(1.63,1.29,.21,.096,2.18,BRASS)
	drum(1.48,2.35,.21,.094,.44,BRASS).rotation.z=PI*.5
	for i in 5:
		drum(1.63,.69+i*.22,.21,.139,.11,ENAMEL)
	drum(.78,.069,1.34,.116,1.32,PLATE).rotation.x=PI*.5
	drum(.78,.08,1.95,.212,.126,TEAL)
	bake()
	frame=Node3D.new()
	hoop(Vector3.ZERO,.411,.109,"#df482b").rotation.x=PI*.5
	for i in 3:
		box(0,0,0,.81,.067,.067,"#de5332").rotation.z=i*PI/3
	drum(0,0,0,.116,.15,BRASS,8).rotation.x=PI*.5
	box(.39,0,.066,.136,.10,.12,CREAM)
	handwheel=bake("Handwheel",Vector3(-.91,1.31,1.096))
	steam=vapor(VENT,"#f4f4e3",.51,2.14)
	steam.amount=18

func pose(time:float,active:bool):
	var t := fposmod(time,4.)
	handwheel.rotation.z = .24+(smoothstep(.0,.56,t)-smoothstep(1.44,2.48,t))*PI*1.17
	steam.visible = active
	steam.emitting = active and t>.30 and t<1.38
