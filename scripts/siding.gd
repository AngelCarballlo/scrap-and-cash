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
const OPTICS_MARK := Vector2(0.,2.31)
const OPTICS_RADIUS := .26
const LOFT_HOOK := Vector2(-1.9,2.30)
const LOFT_STOP := 1.85
const LOFT_LANE_Y := Vector2(1.78,3.15)
# The inner faces of the two portal piers in LoftLayout.
const LOFT_AISLE_HALF_WIDTH := 2.63
const FAULT := Rect2(37.25,-10.65,3.4,1.3)
const GridLayout := preload("res://scripts/siding_grid_layout.gd")
const ReedLayout := preload("res://scripts/siding_reed_layout.gd")
const OreLayout := preload("res://scripts/siding_ore_layout.gd")
const Faro := preload("res://scripts/siding_faro_layout.gd")
const LoftLayout := preload("res://scripts/siding_loft_layout.gd")
const SaltLayout := preload("res://scripts/siding_salt_layout.gd")
const WeatherLayout := preload("res://scripts/siding_weather_layout.gd")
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
	"Camina hasta las marcas de la lente","Calibra la veleta con la marca de viento",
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
			return "Engancha la eslinga" if a==0 else "Tira de la carga hacia la derecha"
		ORE:
			if a!=2 or c!=2: return "Libera y alinea los rodillos"
			return "Engrana el embrague"
		STEAM:
			if a<2: return "Aumenta la presión"
			if a>2: return "Exceso de presión · abre la purga"
			return "Presión correcta · deriva el vapor"
		LIGHT:
			return HINT[LIGHT]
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

# Reserve a service area, not just the original chest footprint. Keep
# the landing and approach outside these plots; the coast still owns land.
const BAY_SIZES := [Vector2(4.6,3.2),Vector2(2.8,2.4),Vector2(4.2,3.0),
	Vector2(2.7,2.2),Vector2(3.0,2.2),Vector2(2.2,2.0),Vector2(3.5,2.4),Vector2(3.8,2.6)]
var gates: Array[MeshInstance3D] = []
var opened: Array[MeshInstance3D] = []
var lamps: Array[MeshInstance3D] = []
var fault: MeshInstance3D
const REVEAL_LENGTH := 1.60
var reveal := -1
var remaining := 0.
var previous := -1

func show_result(w,y,dt:float,movement:Vector2):
	if y.in_siding:
		if previous==y.station and not y.reduced and y.station_open(y.station) and reveal!=y.station and gates[y.station].visible:
			reveal=y.station
			remaining=REVEAL_LENGTH
		previous=y.station
		return
	previous=-1
	if reveal<0:
		return
	if y.phase!="day" or y.reduced or not movement.is_zero_approx() or y.indoors or y.driving or y.has_cache(CACHES[reveal]):
		remaining=0.
	if remaining==REVEAL_LENGTH:
		w.snap_camera_next=true
	remaining=maxf(0.,remaining-dt)
	if remaining<=0.:
		reveal=-1

func cache_ready_for_view(id: int,y) -> bool:
	return y.station_open(id) and (reveal!=id or (not y.in_siding and remaining<=REVEAL_LENGTH-.42))

func cache_elevation(id: int) -> float:
	if reveal!=id:
		return 0.
	return -.62*(1.-smoothstep(.42,.85,REVEAL_LENGTH-remaining))

func camera_blend() -> float:
	var passed := REVEAL_LENGTH-remaining
	return smoothstep(.12,.49,passed)*(1.-smoothstep(1.06,REVEAL_LENGTH,passed))

static func obstacle(id:int) -> Rect2:
	if id in [LOFT,WEATHER,REED]:
		return Rect2(-.87,.76,1.74,.94)
	if id in [ORE,LIGHT]:
		return Rect2(-2.87,.76,1.74,.88)
	return Rect2(-2.84,2.17,.71,.64)

static func room_floor(id:int) -> Rect2:
	match id:
		SALT: return SaltLayout.FLOOR
		STEAM: return STEAM_FLOOR
		LIGHT: return Faro.FLOOR
		LOFT: return LoftLayout.FLOOR
		ORE: return OreLayout.FLOOR
		REED: return ReedLayout.FLOOR
		WEATHER: return WeatherLayout.FLOOR
	return GridLayout.FLOOR if id==GRID else FLOOR

static func room_obstacles(id:int) -> Array[Rect2]:
	var obstacles:Array[Rect2] = []
	if id==GRID:
		obstacles.assign(GridLayout.OBSTACLES)
	elif id==STEAM:
		obstacles.assign(STEAM_SOLIDS)
	elif id==LIGHT:
		obstacles.assign(Faro.OBSTACLES)
	elif id==LOFT:
		obstacles.assign(LoftLayout.OBSTACLES)
	elif id==ORE:
		obstacles.assign(OreLayout.DIVIDERS+OreLayout.STANDS)
	elif id==REED:
		obstacles.assign(ReedLayout.OBSTACLES)
	elif id==WEATHER:
		obstacles.assign(WeatherLayout.OBSTACLES)
	else:
		obstacles.append(obstacle(id))
		if id==SALT: obstacles.append_array(SaltLayout.DECK_SOLIDS)
	return obstacles

static func room_entry(id:int) -> Vector2:
	if id==REED: return ReedLayout.ENTRY
	return GridLayout.ENTRY if id==GRID else ENTRY

static func room_exit(id:int) -> Vector2:
	if id==REED: return ReedLayout.EXIT
	return GridLayout.EXIT if id==GRID else EXIT

static func room_camera_width(id:int) -> float:
	if id==WEATHER: return 6.90
	if id==REED: return ReedLayout.CAMERA_WIDTH
	if id==ORE: return OreLayout.CAMERA_WIDTH
	if id==LOFT: return LoftLayout.CAMERA_WIDTH
	if id==SALT: return SaltLayout.CAMERA_WIDTH
	return GridLayout.CAMERA_WIDTH if id==GRID else 7.12

static func room_camera_focus(id:int) -> Vector2:
	if id==WEATHER: return Vector2(.16,.42)
	if id==REED: return ReedLayout.CAMERA_FOCUS
	if id==ORE: return OreLayout.CAMERA_FOCUS
	if id==LOFT: return LoftLayout.CAMERA_FOCUS
	if id==SALT: return SaltLayout.CAMERA_FOCUS
	return GridLayout.CAMERA_FOCUS if id==GRID else Vector2(0.,-.02)

static func walk(id:int,at:Vector2,step:Vector2) -> Vector2:
	var floor_rect:=room_floor(id)
	var solids:=room_obstacles(id)
	# Sweep custom layouts so a large frame cannot skip over a thin wall.
	var count:=maxi(1,ceili(step.length()/.10)) if floor_rect!=FLOOR or solids.size()!=1 else 1
	var delta:=step/float(count)
	for part in count:
		for axis in 2:
			var candidate:=at
			candidate[axis]+=delta[axis]
			candidate=candidate.clamp(floor_rect.position,floor_rect.end)
			var blocked:=false
			for block in solids:
				if block.has_point(candidate):
					blocked=true
					break
			if not blocked:
				at=candidate
	return at

static func loft_pull_distance(before:Vector2,after:Vector2) -> float:
	if before.y<LOFT_LANE_Y.x or before.y>LOFT_LANE_Y.y or after.y<LOFT_LANE_Y.x or after.y>LOFT_LANE_Y.y:
		return 0.
	# Only the travelled part inside the central aisles pulls the rope.
	return maxf(0.,clampf(after.x,-LOFT_AISLE_HALF_WIDTH,LOFT_AISLE_HALF_WIDTH)
		-clampf(before.x,-LOFT_AISLE_HALF_WIDTH,LOFT_AISLE_HALF_WIDTH))

static func controls(id:int) -> Array:
	if id==WEATHER:
		return WeatherLayout.CONTROLS
	if id==GRID:
		return GridLayout.CONTROLS
	if id==STEAM:
		return STEAM_CONTROLS
	if id==ORE:
		return OreLayout.CONTROLS
	if id==REED:
		return ReedLayout.CONTROLS
	var coords := [Vector2(-2.,1.16),Vector2(0.,1.16),Vector2(2.,1.16)]
	if id==LOFT:
		coords[0] = LOFT_HOOK
	elif id==SALT:
		coords[2] = SaltLayout.CLUTCH
	elif id==WEATHER:
		coords[1].y = 1.92
	elif id==LIGHT:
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
	var size:Vector2=BAY_SIZES[id]
	return Rect2(center-size*.5,size)

static func digit(code:int,index:int) -> int:
	return int(code/[100,10,1][index])%10

static func adjust(id:int,code:int,index:int) -> int:
	if code==COMPLETE or id==LIGHT or id<0 or id>=DOORS.size() or index<0 or index>2:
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
			if index==0 and a==0: a=1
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
		var bay:=sealed_area(y,id)
		var center:=bay.get_center()
		var base:=Vector3(center.x,0,center.y)
		var closed_parts:=Node3D.new()
		var open_parts:=Node3D.new()
		_bay(w,closed_parts,open_parts,id,bay.size)
		gates.append(Art.batch(w,w.stage,closed_parts,"BlockedPlant%d"%id,base))
		opened.append(Art.batch(w,w.stage,open_parts,"RepairedPlant%d"%id,base))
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
		var progress:=smoothstep(.14,.91,REVEAL_LENGTH-remaining) if lifting else 0.
		gates[id].position.y = 0.
		gates[id].scale=Vector3.ONE
		if lifting:
			# Move the old barrier along its own mechanism, keeping its
			# mass through the reveal rather than scaling the whole scene.
			var travel := 0.8 if id in [SALT,REED,STEAM] else 1.35
			var side := 1. if id in [LIGHT,WEATHER] else -1.
			match id:
				LOFT: gates[id].position.y = 2.4*progress
				ORE: gates[id].position.y = -1.05*progress
				_: gates[id].position.y = side*travel*progress
			gates[id].visible = progress<.93
		var lit := cache_ready_for_view(id,y)
		opened[id].visible = open and (not lifting or progress>=.55)
		lamps[id].material_override = w._mat(ICE if lit else GOLD,true)
	fault.visible = not y.station_open(GRID)
	fault.position.y = .0 if y.reduced else .04*sin(w.ticker*18.)

# Closed and restored plants are independently baked. All restored
# walk surfaces are flush and shelter the permanent reward.
func _bay(w,closed:Node3D,restored:Node3D,id:int,size:Vector2) -> void:
	var x:=size.x*.5
	var z:=size.y*.5
	var paint:String=TINT[id]
	var ground:String=["#455764","#726049","#777575","#58747b","#657b80","#777c77","#bfad88","#667b55"][id]
	w._box(restored,Vector3(0,.014,0),Vector3(size.x,.035,size.y),ground)
	match id:
		GRID:
			for side in [-1,1]:
				for j in 3:
					w._cyl(closed,Vector3(side*(x-.35),.44,(j-1)*z*.65),.23,.84,PORCELAIN,12)
					w._cyl(closed,Vector3(side*(x-.35),.84,(j-1)*z*.65),.29,.10,COPPER,12)
				for k in 5:
					var v:float=(k-2)*x*.36
					Art._pipe(w,closed,Vector3(v,.18,side*z*.78),Vector3(v+.38,.65,-side*z*.78),.064,ICE)
				w._box(restored,Vector3(0,.036,side*(z-.19)),Vector3(size.x-.32,.026,.13),GOLD)
			for i in 5:
				w._box(restored,Vector3((i-2)*.50,.044,z-.42),Vector3(.28,.023,.24),PORCELAIN)
		LOFT:
			w._box(closed,Vector3(0,.74,0),Vector3(size.x-.16,1.25,size.y-.20),paint)
			for side in [-1,1]:
				Art._pipe(w,closed,Vector3(side*x*.73,1.30,0),Vector3(0,2.35,0),.043,PORCELAIN)
				w._box(restored,Vector3(side*(x-.1),.05,0),Vector3(.12,.10,size.y),GOLD)
			for i in 7:
				w._box(closed,Vector3(0,.74,(i-3)*z*.27),Vector3(size.x-.10,.095,.07),STEEL)
				w._box(restored,Vector3(0,.045,(i-3)*z*.26),Vector3(size.x-.24,.035,.075),DARK)
		ORE:
			for i in 11:
				var p:=Vector3(sin(i*2.39)*x*.78,.24+float(i%3)*.10,cos(i*2.39)*z*.75)
				var rock:MeshInstance3D=w._box(closed,p,Vector3(.64,.52+float(i%3)*.17,.77),["#67666a","#85766d","#4d5a60"][i%3])
				rock.rotation=Vector3(.17*i,.41*i,.12*i)
			for side in [-1,1]:
				w._box(restored,Vector3(side*(x-.2),.052,0),Vector3(.095,.06,size.y-.2),STEEL)
				for i in 5:
					w._box(restored,Vector3(side*(x-.2),.064,(i-2)*z*.40),Vector3(.44,.028,.12),COPPER)
		STEAM:
			w._box(closed,Vector3(0,.16,0),Vector3(size.x,.32,size.y),"#576b71")
			for i in 5:
				w._cyl(closed,Vector3((i-2)*x*.36,.51+float(i%2)*.21,0),.25,.84,PORCELAIN,12)
			for side in [-1,1]:
				w._box(restored,Vector3(side*(x-.17),.044,0),Vector3(.12,.035,size.y-.12),GOLD)
			for i in 6:
				w._box(restored,Vector3(0,.035,(i-2.5)*z*.31),Vector3(size.x-.2,.026,.085),STEEL)
		LIGHT:
			for i in 6:
				w._box(closed,Vector3((i-2.5)*x*.30,.27,0),Vector3(.37,.53,size.y*.86),DARK).rotation.y=.30
			for i in 5:
				var p:=Vector3((i-2)*x*.36,.043,0)
				w._box(restored,p,Vector3(.21,.024,size.y*.80),PORCELAIN)
			for side in [-1,1]:
				w._box(restored,Vector3(side*(x-.10),.042,0),Vector3(.10,.024,size.y),GOLD)
		WEATHER:
			w._box(closed,Vector3(0,.20,0),Vector3(size.x,.38,size.y),DARK)
			for i in 3:
				w._box(closed,Vector3((i-1)*x*.58,.64,0),Vector3(.18,.84,.18),COPPER)
				w._box(closed,Vector3((i-1)*x*.58,1.1,0),Vector3(.64,.10,.27),STEEL).rotation.y=i*.72
			for i in 12:
				var a:float=TAU*i/12.
				w._box(restored,Vector3(cos(a)*x*.76,.043,sin(a)*z*.76),Vector3(.15,.024,.21),PORCELAIN).rotation.y=-a
			w._box(restored,Vector3(0,.044,-z*.32),Vector3(.16,.025,z*.78),GOLD)
		SALT:
			w._box(closed,Vector3(0,.085,0),Vector3(size.x,.16,size.y),"#73a4a9")
			for side in [-1,1]:
				w._box(closed,Vector3(side*(x-.11),.14,0),Vector3(.20,.29,size.y),paint)
				w._box(restored,Vector3(side*(x-.11),.044,0),Vector3(.18,.032,size.y),"#e6dcc0")
			for i in 8:
				w._box(restored,Vector3((i-3.5)*x*.20,.042,z*.75),Vector3(.20,.023,.36),PORCELAIN)
		REED:
			w._box(closed,Vector3(0,.086,0),Vector3(size.x,.17,size.y),"#345f62")
			for i in 12:
				var p:=Vector3(sin(i*2.4)*x*.87,.25,cos(i*2.4)*z*.86)
				w._box(closed,p,Vector3(.13,.5,.13),"#768646").rotation.z=.15*sin(i)
			for i in 8:
				w._box(restored,Vector3(0,.047,(i-3.5)*z*.22),Vector3(size.x-.15,.05,.22),"#91734e")
			for side in [-1,1]:
				w._box(restored,Vector3(side*(x-.1),.048,0),Vector3(.12,.05,size.y),"#64533d")

func BRASS_COLOR() -> String:
	return "#b88b4c"

# The two working bays share the pit-free crosswalk behind their equipment.
const STEAM_FLOOR := Rect2(-3.4,-3.6,6.8,7.6)
const STEAM_SOLIDS := [Rect2(-3.4,-2.48,2.30,2.80),Rect2(.93,-3.01,2.48,2.66)]
const STEAM_CONTROLS := [Vector2(-2.04,.74),Vector2(-.37,-.30),Vector2(2.16,.41)]
