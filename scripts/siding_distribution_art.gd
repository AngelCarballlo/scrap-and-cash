extends RefCounted

# Distribution is a copper bus substation, not a row of auxiliary consoles.
# All large surfaces are baked with the other fittings. Only the six small
# circuit meshes move, and none of these decorative objects blocks a route.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const INK := "#22303a"
const STEEL := "#576a70"
const PAVING := "#7b8380"
const DUCT := "#364d54"
const TEAL := "#2f6970"
const COPPER := "#be693e"
const AMBER := "#e6af56"
const PORCELAIN := "#f2dfb6"
const WIRE_LIT := "#89dde0"
const CONTACT_TINT := "#edba7e"
const CONTACT_TIME := .32

var w
var current:Array[MeshInstance3D] = []
var contacts:Array[MeshInstance3D] = []
var current_time := 0.
var contact_time := CONTACT_TIME
var was_open := false
var state_known := false

func _init(room,static_parts:Node3D):
	w=room.w
	_structure(static_parts)
	_plant(static_parts)
	_exit(room.assembly)
	var circuit:=Node3D.new()
	circuit.name="GridCircuit"
	room.assembly.add_child(circuit)
	for side in [-1,1]:
		var tracer:=_box(circuit,Vector3.ZERO,Vector3(.32,.021,.093),WIRE_LIT)
		tracer.name="CurrentLeft" if side<0 else "CurrentRight"
		tracer.material_override=w._mat(WIRE_LIT,true)
		tracer.hide()
		current.append(tracer)
	for i in 4:
		var mote:=_box(circuit,Vector3.ZERO,Vector3(.043,.043,.043),CONTACT_TINT)
		mote.name="Contact%d"%i
		mote.material_override=w._mat(CONTACT_TINT,true)
		mote.hide()
		contacts.append(mote)

func _box(n:Node3D,at:Vector3,extent:Vector3,tint:String) -> MeshInstance3D:
	return w._box(n,at,extent,tint)

func _roller(n:Node3D,at:Vector3,radius:float,height:float,tint:String):
	w._cyl(n,at,radius,height,tint,10)

func _structure(n:Node3D):
	# A raised equipment bank behind a drained, tiled control aisle.
	_box(n,Vector3(0,-.31,-.06),Vector3(8.7,.58,8.96),INK)
	_box(n,Vector3(0,-.064,-2.36),Vector3(6.42,.20,3.98),STEEL)
	_box(n,Vector3(0,.035,-2.27),Vector3(5.93,.11,3.73),DUCT)
	_box(n,Vector3(0,.05,-.36),Vector3(6.22,.19,.18),INK)
	for row in 5:
		for col in 6:
			var x:float=(col-2.5)*.906
			var z:float=.15+row*.88
			var tint:=PAVING if (col+row*2)%4!=0 else "#707a78"
			_box(n,Vector3(x,-.018,z),Vector3(.878,.066,.852),tint)
	_box(n,Vector3(0,-.15,4.24),Vector3(5.72,.35,.33),DUCT)
	_box(n,Vector3(0,.12,-4.06),Vector3(8.12,.51,.36),INK)
	for side in [-1,1]:
		var x:float=side*3.
		_box(n,Vector3(x,.12,.02),Vector3(.47,.26,8.18),DUCT)
		_box(n,Vector3(x,.24,.14),Vector3(.33,.10,7.88),INK)
		for i in 15:
			_box(n,Vector3(x,.30,-3.39+i*.51),Vector3(.35,.063,.17),STEEL)
		_box(n,Vector3(side*2.78,.075,2.1),Vector3(.045,.044,3.65),AMBER)
		_box(n,Vector3(side*3.22,.17,4.14),Vector3(.34,.34,.18),AMBER)
		# Side service walls: inset seams, raised ribs and diagonally braced guards.
		_box(n,Vector3(side*3.76,1.08,-1.62),Vector3(.31,2.29,4.72),DUCT)
		for i in 3:
			var z:float=-3.48+i*1.74
			_box(n,Vector3(side*3.53,1.14,z),Vector3(.19,2.48,.19),STEEL)
			_box(n,Vector3(side*3.56,1.78,z+.35),Vector3(.17,.24,.48),TEAL)
			Art._beam(w,n,Vector3(side*3.59,.48,z+.73),Vector3(side*3.59,1.95,z+.14),.12,.115,INK)
		# Raised rear sockets are visibly supported instead of floating above the floor.
		_box(n,Vector3(side*2.73,1.27,-3.98),Vector3(1.70,2.29,.29),INK)
		_box(n,Vector3(side*2.73,1.63,-3.77),Vector3(1.45,.91,.16),TEAL)
		for i in 4:
			_box(n,Vector3(side*2.73,1.35+i*.171,-3.66),Vector3(1.36,.047,.09),STEEL)
		for h in [.84,2.37]:
			_box(n,Vector3(side*2.73,h,-3.74),Vector3(1.69,.13,.35),STEEL)
	_box(n,Vector3(0,1.32,-4.19),Vector3(3.83,2.78,.23),STEEL)
	_box(n,Vector3(0,2.18,-4.03),Vector3(2.84,.49,.21),INK)
	for i in 6:
		_box(n,Vector3((i-2.5)*.44,2.19,-3.88),Vector3(.31,.28,.10),TEAL)
	# Corresponds to S.obstacle(GRID); not a new block.
	var p:=S.obstacle(S.GRID).get_center()
	_box(n,Vector3(p.x,.25,p.y),Vector3(.63,.53,.58),INK)
	_box(n,Vector3(p.x,.51,p.y),Vector3(.66,.09,.63),AMBER)
	for side in [-1,1]:
		_box(n,Vector3(p.x+.21*side,.56,p.y),Vector3(.09,.072,.46),INK).rotation.y=-.42

func _plant(n:Node3D):
	# Cooling banks, oil-filled housings and pale ceramic bushings make the
	# two big forms readable without decoration on the walking strip.
	for side in [-1,1]:
		var x:float=side*1.79
		_box(n,Vector3(x,.16,-2.24),Vector3(1.91,.26,2.42),INK)
		_box(n,Vector3(x,.66,-2.64),Vector3(1.60,.95,1.60),TEAL)
		_box(n,Vector3(x,1.16,-2.64),Vector3(1.76,.18,1.76),STEEL)
		_box(n,Vector3(x,.26,-1.80),Vector3(1.71,.14,.46),DUCT)
		_box(n,Vector3(x,.83,-1.66),Vector3(1.41,.84,.30),INK)
		for j in 7:
			_box(n,Vector3(x+(j-3)*.174,.79,-1.45),Vector3(.082,.74,.34),STEEL)
		for h in [.46,1.13]:
			Art._pipe(w,n,Vector3(x-.70,h,-1.23),Vector3(x+.70,h,-1.23),.065,COPPER)
		_box(n,Vector3(x,.70,-1.14),Vector3(.34,.23,.085),INK)
		_box(n,Vector3(x,.70,-1.08),Vector3(.22,.067,.045),AMBER)
		for i in 2:
			var at:=Vector3(x+(i-.5)*.61,1.30,-2.62+i*.41)
			var height:float=.78+i*.23
			_roller(n,at+Vector3.UP*(height*.5),.14,height,COPPER)
			_roller(n,at,.28,.12,INK)
			for k in 5:
				_roller(n,at+Vector3.UP*(.16+k*(height-.15)/5.),.27-k*.018,.094,PORCELAIN)
			var cap:=at+Vector3.UP*height
			_roller(n,cap,.119,.135,AMBER)
			_cable(n,cap,Vector3(side*(1.46+i*.24),2.59,-3.33),.13+i*.11)
		var front:=Vector3(side*2.,.20,.12)
		Art._pipe(w,n,Vector3(x,.26,-1.06),front,.062,COPPER)
	# Segmented busbar cage and main breaker, centered between the units.
	_box(n,Vector3(0,.18,-2.63),Vector3(1.39,.31,1.92),INK)
	_box(n,Vector3(0,1.02,-2.63),Vector3(1.16,1.66,.97),DUCT)
	_box(n,Vector3(0,1.23,-2.08),Vector3(.98,1.40,.17),TEAL)
	_box(n,Vector3(0,1.84,-1.98),Vector3(1.14,.20,.27),INK)
	for i in 3:
		_box(n,Vector3((i-1)*.29,1.62,-1.96),Vector3(.17,.26,.12),PORCELAIN)
		_box(n,Vector3((i-1)*.29,1.66,-1.88),Vector3(.108,.11,.053),STEEL)
	for j in 4:
		_box(n,Vector3(0,.62+j*.113,-1.98),Vector3(.73,.042,.08),INK)
	_box(n,Vector3(0,2.15,-3.28),Vector3(4.87,.17,.28),INK)
	for j in 3:
		var h:float=2.41+j*.21
		Art._pipe(w,n,Vector3(-2.39,h,-3.31),Vector3(2.39,h,-3.31),.067,COPPER)
		for x in [-2.32,0.,2.32]:
			_roller(n,Vector3(x,h,-3.31),.108,.136,PORCELAIN)
	for side in [-1,1]:
		Art._beam(w,n,Vector3(side*2.49,.22,-3.63),Vector3(side*2.49,2.92,-3.63),.19,.25,INK)
		Art._beam(w,n,Vector3(side*.35,2.14,-3.35),Vector3(side*2.24,2.95,-3.67),.097,.125,STEEL)

func _cable(n:Node3D,a:Vector3,b:Vector3,drop:float):
	var old:=a
	for i in range(1,6):
		var t:=float(i)/5.
		var at:=a.lerp(b,t)+Vector3.DOWN*sin(PI*t)*drop
		Art._pipe(w,n,old,at,.044,COPPER)
		old=at

func _exit(room_root:Node3D):
	# Same interaction mesh origin, geometry and pick point as before.
	var apron:=Node3D.new()
	_box(apron,Vector3.ZERO,Vector3(1.96,.11,.88),S.DARK)
	for i in 6:
		_box(apron,Vector3((i-2.5)*.33,.062,0),Vector3(.285,.034,.75),S.STEEL)
	for side in [-1,1]:
		_box(apron,Vector3(side*.19,.097,0),Vector3(.48,.037,.104),S.PORCELAIN).rotation.y=side*.57
	var exit:=Art.batch(w,room_root,apron,"Exit",Vector3(0,.021,4.05))
	w.register_interaction_mesh("siding_exit",exit)

func update(open:bool,reduced:bool,dt:float):
	if state_known and open and not was_open and not reduced:
		contact_time=0.
	state_known=true
	was_open=open
	if open and not reduced:
		current_time=fposmod(current_time+dt*.88,1.)
	contact_time=CONTACT_TIME if reduced else minf(CONTACT_TIME,contact_time+dt)
	for i in current.size():
		var trace:=current[i]
		var side:float=-1. if i==0 else 1.
		trace.visible=open and not reduced
		# Luminous markers travel above the permanent floor conduit.
		trace.position=Vector3(side*(.15+current_time*1.70),.111,1.41)
	for i in contacts.size():
		var mote:=contacts[i]
		mote.visible=open and not reduced and contact_time<CONTACT_TIME
		if mote.visible:
			var t:=contact_time/CONTACT_TIME
			var spread:=Vector2.RIGHT.rotated(.57+TAU*i/4.)
			mote.position=Vector3(-2.+spread.x*.32*t,1.16+.42*t-.24*t*t,.31+spread.y*.30*t)
			mote.scale=Vector3.ONE*(1.-t*.72)
