extends RefCounted

# Stable IDs double as indices in the workshop save record. All positions are X/Z.
enum { GRID, LOFT, ORE, STEAM, LIGHT, WEATHER, SALT, REED }
const NAMES := ["Distribución","Aparejos","Trituración","Calderas","Óptica","Anemómetro","Salinas","Acequia"]
const DOORS := [Vector2(60.6,-1.29),Vector2(-31,-45.14),Vector2(30,-48.24),
	Vector2(-45,30.77),Vector2(62.3,32.07),Vector2(-12.3,-71.88),Vector2(-39.4,-75.73),Vector2(-19.62,31.12)]
const CACHES := [6,7,11,14,15,16,17,18]
const ORIGIN := Vector3(172.,0.,0.)
const FLOOR := Rect2(-2.8,.8,5.6,3.2)
const ENTRY := Vector2(0.,3.31)
const EXIT := Vector2(0.,4.)
const FAULT := Rect2(37.25,-10.65,3.4,1.3)
const Art := preload("res://scripts/workyard_art.gd")
const DARK := "#223142"
const PORCELAIN := "#f4edc8"
const COPPER := "#d36937"
const GOLD := "#f5b34b"
const ENAMEL := "#296078"
const STEEL := "#50677a"
const ICE := "#96e9ee"
const TINT := ["#377e99","#ac5435","#8a4c32","#388779","#ca483a","#81b5be","#cc8a55","#397969"]
const COMPLETE := 1000
const GOALS := [121,212,131,222,323,213,312,123]
const HINT := ["Aísla el rojo · conecta los dos fusibles","Tensa los cabos de fuera hacia dentro",
	"Equilibra la carga · el central pesa el triple","Reparte el vapor entre los depósitos",
	"Orienta las lentes hacia las marcas","Ajusta los sensores de izquierda a derecha",
	"Suelta el freno antes de engranar","Despeja el cauce desde la salida"]
const ORDERS := [[0,2,1],[0,2,1],[],[],[],[0,1,2],[2,1,0],[2,1,0]]
var gates: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var fault: MeshInstance3D
var reveal := -1
var remaining := 0.
var previous := -1

func show_result(w,y,dt:float,movement:Vector2):
	if y.in_siding:
		if previous==y.station and not y.reduced and y.station_open(y.station) and gates[y.station].visible:
			reveal=y.station
			remaining=1.85
		previous=y.station
		return
	previous=-1
	if reveal<0:
		return
	if y.phase!="day" or y.reduced or not movement.is_zero_approx() or y.indoors or y.driving:
		remaining=0.
	if remaining==1.85:
		w.snap_camera_next=true
	remaining=maxf(0.,remaining-dt)
	if remaining<=0.:
		reveal=-1
		w.snap_camera_next=true

static func obstacle(id:int) -> Rect2:
	if id in [LOFT,WEATHER,REED]:
		return Rect2(-.87,.76,1.74,.94)
	if id in [ORE,LIGHT]:
		return Rect2(-2.87,.76,1.74,.88)
	return Rect2(-2.84,2.17,.71,.64)

static func walk(id:int,at:Vector2,step:Vector2) -> Vector2:
	var block:=obstacle(id)
	for axis in 2:
		var candidate:=at
		candidate[axis]+=step[axis]
		candidate=candidate.clamp(FLOOR.position,FLOOR.end)
		if not block.has_point(candidate):
			at=candidate
	return at

static func controls(id:int) -> Array:
	var coords := [Vector2(-2.,1.16),Vector2(0.,1.16),Vector2(2.,1.16)]
	if id in [LOFT,WEATHER,REED]:
		coords[1].y = 1.92
	elif id in [ORE,LIGHT]:
		coords[0].y = 1.85
		coords[2].y = 1.85
	return coords

static func accessible(y,id:int) -> bool:
	if id<0 or id>=DOORS.size() or y.phase!="day" or y.driving or y.indoors or y.jump_left>0.:
		return false
	if id>=STEAM:
		return y.boat.repaired and y.Arch.island_at(y.position)==id-2
	return not y.on_island() and y.zone>=mini(2+id,3) and (id!=ORE or y.ridge_open)

static func at_door(y,id:int) -> bool:
	if not accessible(y,id) or not y.near(DOORS[id]) or y.position.y<DOORS[id].y-.22 or not y.land(y.position,false):
		return false
	var approach := Rect2(y.position,DOORS[id]-y.position).abs().grow(.01)
	for r:Rect2 in y.parked_bounds():
		if r.intersects(approach):
			return false
	return true

static func sealed_area(y,id:int) -> Rect2:
	var center:Vector2 = y.COAST.CACHES[CACHES[id]][0]
	return Rect2(center-Vector2(1.05,.88),Vector2(2.1,1.76))

static func digit(code:int,index:int) -> int:
	return int(code/[100,10,1][index])%10

static func adjust(id:int,code:int,index:int) -> int:
	if code==COMPLETE or index<0 or index>2:
		return code
	var goal:int = GOALS[id]
	var amount:int = [100,10,1][index]
	var value := digit(code,index)
	var order:Array = ORDERS[id]
	if not order.is_empty():
		for channel:int in order:
			if digit(code,channel)!=digit(goal,channel):
				if index!=channel:
					return code
				break
		# A complete channel latches in place until the other cables are seated.
		if value==digit(goal,index):
			return code
		code += amount
	elif id==STEAM:
		# A full tank vents back to zero. Total pressure cannot exceed six.
		var total := digit(code,0)+digit(code,1)+digit(code,2)
		if value==3 or total>=6:
			code -= amount*value
		else:
			code += amount
	elif id==ORE:
		# Middle counterweight is also a ratchet on both side drums.
		code += amount*((value+1)%4-value)
		if index==1:
			for side in [0,2]:
				var v := digit(code,side)
				code += (100 if side==0 else 1)*((v+1)%4-v)
	else:
		# A mirror turns the next one counter-clockwise.
		var next := (index+1)%3
		var other := digit(code,next)
		code += amount*((value+1)%4-value)
		code += [100,10,1][next]*((other+3)%4-other)
	return COMPLETE if code==goal else code

func build(w,y):
	for id in DOORS.size():
		var at:Vector2 = DOORS[id]
		var n:=Node3D.new()
		w._box(n,Vector3(0,.70,0),Vector3(1.42,1.4,.15),DARK)
		for j in 6:
			w._box(n,Vector3(0,.18+j*.191,.089),Vector3(1.19,.173,.06),TINT[id])
		for side in [-1,1]:
			w._box(n,Vector3(side*.7,.7,.08),Vector3(.1,1.4,.17),GOLD)
			w._box(n,Vector3(side*.18,.18,.38),Vector3(.47,.035,.11),PORCELAIN).rotation.y=side*-.6
		w._box(n,Vector3(0,1.45,.13),Vector3(1.63,.18,.44),TINT[id])
		w._box(n,Vector3(0,.07,.29),Vector3(1.48,.13,.69),STEEL)
		var door:=Art.batch(w,w.stage,n,"ServiceHatch%d"%id,Vector3(at.x,0,at.y-.33))
		w.register_interaction_mesh("workshop_%d"%id,door)
		lamps.append(w._box(door,Vector3(0,1.46,.37),Vector3(.82,.084,.085),GOLD))
		n = Node3D.new()
		for side in [-1,1]:
			for z in [-.79,.79]:
				w._box(n,Vector3(side*.98,.62,z),Vector3(.106,1.24,.106),STEEL)
			for h in [.22,.68,1.14]:
				w._box(n,Vector3(side*.98,h,0),Vector3(.09,.1,1.63),TINT[id])
				w._box(n,Vector3(0,h,side*.79),Vector3(1.97,.1,.09),TINT[id])
			w._box(n,Vector3(side*.43,.71,.83),Vector3(1.27,.14,.08),GOLD).rotation.z=side*.67
		var cache:Vector2 = y.COAST.CACHES[CACHES[id]][0]
		gates.append(Art.batch(w,w.stage,n,"SafetyShutter%d"%id,Vector3(cache.x,0,cache.y)))
	var wiring := Node3D.new()
	for i in 12:
		for side in [-1,1]:
			w._box(wiring,Vector3((i-5.5)*.28,.045,side*.62),Vector3(.15,.06,.22),GOLD).rotation.y=.43
		Art._pipe(w,wiring,Vector3((i-6)*.28,.14+(i%2)*.22,0),Vector3((i-5)*.28,.14+((i+1)%2)*.22,0),.038,ICE)
	var center := FAULT.get_center()
	fault = Art.batch(w,w.stage,wiring,"ArcFault",Vector3(center.x,0,center.y))

func sync(w,y):
	for id in gates.size():
		var open:bool = y.station_open(id)
		var lifting:bool=id==reveal and not y.in_siding
		gates[id].visible = not open or lifting
		gates[id].position.y = -1.32*smoothstep(.15,1.23,1.85-remaining) if lifting else 0.
		lamps[id].material_override = w._mat(ICE if open else GOLD,true)
	fault.visible = not y.station_open(GRID)
	fault.position.y = .0 if y.reduced else .04*sin(w.ticker*18.)
