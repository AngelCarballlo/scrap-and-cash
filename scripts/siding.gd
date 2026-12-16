extends RefCounted

# SwitchHouse faces north; this service hatch is on the south facade,
# directly below the western coil. The apron remains ordinary open land.
const DOOR := Vector2(60.6,-1.29)
const APPROACH := Vector2(60.6,-.5)
const ORIGIN := Vector3(172.,0.,0.)
const FLOOR := Rect2(-2.8,.8,5.6,3.2)
const ENTRY := Vector2(0.,3.31)
const EXIT := Vector2(0.,4.)
const BENCH := Vector2(0.,1.2)
const KINDS := [-1,6,7,8]
const Art := preload("res://scripts/workyard_art.gd")
const DARK := "#223142"
const PORCELAIN := "#f4edc8"
const COPPER := "#d36937"
const GOLD := "#f5b34b"
const ENAMEL := "#296078"
const STEEL := "#50677a"
const ICE := "#96e9ee"

static func accessible(y) -> bool:
	return y.zone>=2 and y.phase=="day" and not y.driving and not y.indoors and y.jump_left<=0.

static func at_door(y) -> bool:
	if not accessible(y) or not y.near(DOOR) or y.position.y < -1.48 or not y.land(y.position,false):
		return false
	var approach := Rect2(y.position,DOOR-y.position).abs().grow(.01)
	for r:Rect2 in y.parked_bounds():
		if r.intersects(approach):
			return false
	return true

# A smaller version of the same ceramic saddle secures the pattern outside.
# Its open middle leaves the shape of the part visible from above.
static func saddle(w,n:Node3D):
	w._box(n,Vector3(0,.17,.48),Vector3(1.19,.19,.12),GOLD)
	w._box(n,Vector3(0,.17,.57),Vector3(.56,.25,.18),ENAMEL)
	w._cyl(n,Vector3(0,.31,.57),.12,.045,PORCELAIN,10)
	for side in [-1,1]:
		var x:float=side*.558
		w._box(n,Vector3(x,.19,.12),Vector3(.12,.14,.82),COPPER)
		w._box(n,Vector3(x,.25,-.23),Vector3(.17,.26,.18),PORCELAIN)
		w._cyl(n,Vector3(x,.29,.31),.092,.47,DARK,10)
		for h in [.16,.30,.44]:
			w._cyl(n,Vector3(x,h,.31),.139,.102,PORCELAIN,10)
		w._cyl(n,Vector3(x,.535,.31),.09,.098,GOLD,10)

static func seat(w,node:MeshInstance3D,part:int,height:float):
	var sample: Mesh = w.batches.part(w,part)
	if node.mesh!=sample:
		node.mesh=sample
	node.position.y=height-sample.get_aabb().position.y*node.scale.y

static func tongue(w,n:Node3D):
	# Split safety shoe on a common pivot.
	for side in [-1,1]:
		w._box(n,Vector3(-.51,.06,side*.095),Vector3(1.,.11,.14),GOLD).rotation.y=side*.118
	w._cyl(n,Vector3(0,.11,0),.18,.15,DARK,12)
	w._cyl(n,Vector3(0,.202,0),.11,.055,PORCELAIN,8)

var held:MeshInstance3D
var clamp_mesh:MeshInstance3D
var blade:MeshInstance3D
var kind := -2

func build(w,at:Vector3):
	var n:=Node3D.new()
	w._box(n,Vector3(0,.76,0),Vector3(2.04,1.48,.12),DARK)
	w._box(n,Vector3(0,.68,.07),Vector3(1.54,1.25,.04),"#121d29")
	w._box(n,Vector3(0,1.44,.11),Vector3(2.16,.16,.34),ENAMEL)
	w._box(n,Vector3(0,1.346,.19),Vector3(1.43,.069,.08),ICE)
	for side in [-1,1]:
		w._box(n,Vector3(side*.81,.67,.12),Vector3(.15,1.32,.21),GOLD)
		w._box(n,Vector3(side*.81,.29,.17),Vector3(.19,.37,.25),STEEL)
		w._cyl(n,Vector3(side*.48,.77,.16),.057,1.04,STEEL,10)
		for i in 3:
			w._cyl(n,Vector3(side*.48,.62+i*.16,.16),.108,.094,PORCELAIN,10)
	for i in 3:
		w._box(n,Vector3(0,.084-i*.03,.22+i*.17),Vector3(1.41,.081,.17),STEEL)
	var door:=Art.batch(w,w.stage,n,"SidingHatch",Vector3(DOOR.x,0,-1.66))
	w.register_interaction_mesh("siding_door",door)

	n=Node3D.new()
	var branch:=Vector3(1.57,.255,-1.04)
	var outlet:=Vector3(2.65,.255,-.14)
	var across := branch.direction_to(outlet).cross(Vector3.UP)
	Art._beam(w,n,branch,outlet,.83,.12,DARK)
	for side in [-1,1]:
		var rim: Vector3 = across*.41*side + Vector3.UP*.047
		Art._beam(w,n,branch+rim,outlet+rim,.053,.087,ENAMEL)
	for i in 6:
		var pos:=branch.lerp(outlet,(i+.5)/6.)+Vector3.UP*.045
		Art._pipe(w,n,pos-across*.374,pos+across*.374,.054,STEEL)
	w._box(n,branch+Vector3(0,.087,-.05),Vector3(1.08,.091,.79),ENAMEL)
	w._box(n,branch+Vector3(0,-.09,0),Vector3(.99,.25,.74),DARK)
	Art.batch(w,w.stage,n,"BeltSiding",at)
	n=Node3D.new()
	tongue(w,n)
	blade=Art.batch(w,w.stage,n,"BeltTongue",at+Vector3(2.68,.36,-.28))
	blade.scale=Vector3.ONE*.76
	n=Node3D.new()
	saddle(w,n)
	clamp_mesh=Art.batch(w,w.stage,n,"BeltKeeper",at+branch+Vector3.UP*.13)
	clamp_mesh.scale=Vector3.ONE*.86
	held=MeshInstance3D.new()
	clamp_mesh.add_child(held)
	held.position=Vector3(0,.08,-.05)
	held.rotation.y=-.3
	held.scale=Vector3.ONE*.93

func sync(w,y):
	if y.belt_reserve!=kind:
		kind=y.belt_reserve
		clamp_mesh.visible=kind!=-1
		blade.rotation.y=-.69 if kind!=-1 else .02
		if kind!=-1:
			seat(w,held,kind,.011)
	var source:int=y.conveyor.source
	w.belt_piece.visible=source>=0
	if source>=0:
		seat(w,w.belt_piece,y.sites[source].part,.332)
		var fraction:=clampf(y.conveyor.remaining*y.belt/y.Conveyor.TRAVEL,0.,1.)
		w.belt_piece.position.x=w.power_panel.position.x+lerpf(.65,3.02,fraction)
