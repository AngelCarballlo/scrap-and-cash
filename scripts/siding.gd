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
# Version 2 uses the same three decimal storage slots, but they describe
# physical state, not the digits of a combination lock. COMPLETE stays stable.
const GOALS := [11,131,212,201,231,212,111,111]
const HINT := ["Aísla la alimentación antes de tocar los fusibles","Sujeta la carga al cable",
	"Equilibra los dos rodillos antes de arrancar","Ajusta la presión a dos marcas",
	"Orienta los espejos hacia el faro","Calibra la veleta con la marca de viento",
	"Quita el freno del eje","Limpia primero la salida del canal"]
const ORDERS := [[0],[0],[],[],[],[0],[0],[2]]
const ACTIONS := [
	["Interruptor","Fusible A","Fusible B"],["Anclaje","Cabrestante","Trinquete"],
	["Rodillo izq.","Embrague","Rodillo der."],["Presurizar","Purga","Derivar"],
	["Espejo A","Espejo B","Luz"],["Veleta","Calibrar","Antena"],
	["Freno","Engranaje","Embrague"],["Rejilla","Compuerta","Salida"]]
const RESULTS := ["Patio eléctrico seguro","Carga elevada · paso naval","Trituradora liberada",
	"Vapor derivado","Baliza encendida","Rumbo de corriente calibrado","Transmisión activa","Cauce despejado"]

static func instruction(id:int,code:int) -> String:
	if code==COMPLETE:
		return RESULTS[id]
	var a:=digit(code,0)
	var b:=digit(code,1)
	var c:=digit(code,2)
	match id:
		GRID:
			if a==0: return "Aísla la alimentación"
			if b==0 or c==0: return "Encaja los fusibles"
			return "Restablece la alimentación"
		LOFT:
			if a==0: return "Sujeta la carga al cable"
			if b<3: return "Eleva la carga con el cabrestante"
			return "Bloquea el trinquete"
		ORE:
			if a!=2 or c!=2: return "Libera y alinea los rodillos"
			return "Engrana el embrague"
		STEAM:
			if a<2: return "Aumenta la presión"
			if a>2: return "Exceso de presión · abre la purga"
			return "Presión correcta · deriva el vapor"
		LIGHT:
			if a!=2 or b!=3: return "Orienta ambos espejos hacia las marcas"
			return "Enciende la baliza"
		WEATHER:
			if a!=2: return "Alinea la veleta con el viento"
			if b==0: return "Calibra el sensor"
			return "Orienta la antena a la señal"
		SALT:
			if a==0: return "Libera el freno"
			if b==0: return "Acopla los engranajes"
			return "Engrana la transmisión"
		REED:
			if c==0: return "Abre la salida de agua"
			if a==0: return "Limpia la rejilla"
			return "Abre la compuerta"
	return HINT[id]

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
	if code==COMPLETE or id<0 or id>=DOORS.size() or index<0 or index>2:
		return code
	var a:=digit(code,0)
	var b:=digit(code,1)
	var c:=digit(code,2)
	match id:
		GRID:
			# Disconnect before handling either fuse, then re-energize.
			if index==0:
				if a==1 and b==1 and c==1: return COMPLETE
				a=1-a
			elif a==1:
				if index==1: b=1
				else: c=1
		LOFT:
			# The hoist cannot lift until the sling is attached; the load
			# must reach its stop before the ratchet holds it.
			if index==0 and b==0: a=1
			elif index==1 and a==1: b=mini(3,b+1)
			elif index==2 and b==3: return COMPLETE
		ORE:
			# Two independent roller clearances and an interlocked clutch.
			if index==0: a=(a+1)%3
			elif index==2: c=(c+1)%3
			elif a==2 and c==2: return COMPLETE
		STEAM:
			# Inlet and relief change the same pressure. A failed transfer
			# is recoverable: the relief valve can always lower pressure.
			if index==0: a=mini(3,a+1)
			elif index==1: a=maxi(0,a-1)
			elif a==2: return COMPLETE
		LIGHT:
			# Both optical axes must align before the lamp can be powered.
			if index==0: a=(a+1)%4
			elif index==1: b=(b+1)%4
			elif a==2 and b==3: return COMPLETE
		WEATHER:
			if index==0:
				a=(a+1)%4
				b=0
				c=0
			elif index==1 and a==2: b=1
			elif index==2 and b==1:
				c+=1
				if c==2: return COMPLETE
		SALT:
			if index==0 and b==0: a=1-a
			elif index==1 and a==1: b=1
			elif index==2 and b==1: return COMPLETE
		REED:
			if index==2: c=1
			elif index==0 and c==1: a=1
			elif index==1 and a==1 and c==1: return COMPLETE
	return a*100+b*10+c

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
