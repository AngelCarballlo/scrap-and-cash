extends RefCounted

# Distribution is a copper bus substation, not a row of auxiliary consoles.
# Static steelwork is baked; only the small current, contacts and fan move.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const Layout := S.GridLayout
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
var blower:MeshInstance3D
var contact_shadow:MeshInstance3D

func _init(room,static_parts:Node3D):
	w=room.w
	_structure(static_parts)
	_plant(static_parts)
	_cooler(room.assembly,static_parts)
	_exit(room.assembly)
	contact_shadow=w._contact(room.assembly,Vector3(0,.068,0),Vector2(.92,.67))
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
	# A lower switch-house hall sits between shallower service wings.
	# Each wing shares the exterior’s 2.9-unit column spacing.
	for i in 3:
		var x:float=(i-1)*2.9
		var central:=i==1
		var back:float=-3.51 if central else -2.96
		var front:float=4.18 if i<2 else 3.78
		var span:float=front-back
		_box(n,Vector3(x,-.29,(front+back)*.5),Vector3(2.89,.51,span),INK)
		_box(n,Vector3(x,-.05,-1.16),Vector3(2.83,.12,3.54),STEEL)
		_box(n,Vector3(x,.022,2.13),Vector3(2.83,.055,4.14 if i<2 else 3.48),["#62796e","#7c817d","#626b71"][i])
		_box(n,Vector3(x,.06,.19),Vector3(2.80,.091,.18),DUCT)
		_box(n,Vector3(x,.92,back),Vector3(2.88,1.94,.20),DUCT)
		_box(n,Vector3(x,1.92,back+.04),Vector3(2.87,.155,.29),STEEL)
		for seam in [-1.12,-.55,0.,.55,1.12]:
			_box(n,Vector3(x+seam,1.07,back+.126),Vector3(.022,1.73,.053),INK)
		for edge in [-1,1]:
			var end:float=x+edge*1.34
			_box(n,Vector3(end,1.125,back+.05),Vector3(.13,2.31,.27),STEEL)
			_box(n,Vector3(end,2.25,back+.07),Vector3(.29,.12,.43),INK)
		for k in 4:
			_box(n,Vector3(x+(k-1.5)*.57,1.91,back+.208),Vector3(.49,.081,.099),"#b9d1c6" if i==0 else PORCELAIN)
	# West: insulated tiles with alternating panel seams. Center: straight
	# grating crossing the door mouths. East: a riveted checkerplate loop.
	for z in [.63,1.02,1.41,1.80,2.19,2.58,2.97,3.36,3.75]:
		for i in 3:
			var x:float=Layout.WEST+(i-1)*.84
			_box(n,Vector3(x,.052,z),Vector3(.825,.024,.372),"#71877c" if (i+int(z*4.))%3 else "#799186")
	for z in [.77,1.25,1.73,2.69,3.17,3.65]:
		_box(n,Vector3(0,.054,z),Vector3(2.40,.027,.039),"#595f60")
	for ix in 9:
		for iz in 7:
			var x:float=1.77+ix*.255
			var z:float=.77+iz*.431
			_box(n,Vector3(x,.059,z),Vector3(.13,.027,.044),"#879295").rotation.y=.62 if (ix+iz)%2==0 else -.62
	for wall:Rect2 in Layout.DIVIDERS:
		var x:=wall.get_center().x
		var z:=wall.get_center().y
		var rear:=z<2.
		var h:=1.52 if rear else .53
		_box(n,Vector3(x,h*.5,z),Vector3(.31,h,wall.size.y),DUCT)
		_box(n,Vector3(x,h+.033,z),Vector3(.37,.072,wall.size.y+.05),STEEL)
		_box(n,Vector3(x,h+.083,wall.end.y-.063 if rear else wall.position.y+.063),Vector3(.39,.052,.11),AMBER)
		for side in [-1,1]:
			_box(n,Vector3(x+.164*side,h*.56,z),Vector3(.037,.12,wall.size.y*.61),INK)
	# Solid, steel-lined bulkheads run from each tall back edge to the
	# doorway jamb. No invisible obstruction is added in the main aisle.
	for side in [-1,1]:
		var x:float=side*1.42
		_box(n,Vector3(x,.91,-1.15),Vector3(.34,1.81,3.94),INK)
		_box(n,Vector3(x,1.84,-1.15),Vector3(.41,.14,3.99),STEEL)
		_box(n,Vector3(x,1.11,.60),Vector3(.47,2.25,.25),DUCT)
		_box(n,Vector3(x,2.24,.60),Vector3(.54,.116,.34),AMBER)
		for z in [-2.64,-1.55,-.43]:
			_box(n,Vector3(x,1.01,z),Vector3(.44,1.93,.155),STEEL)
			for face in [-1.,1.]:
				var dx:float=x+face*.216
				_box(n,Vector3(dx,.29,z+.39),Vector3(.033,.32,.71),TEAL)
				_box(n,Vector3(dx,1.36,z+.38),Vector3(.047,.065,.75),AMBER if side==1 else PORCELAIN)
		_box(n,Vector3(x,.236,3.02),Vector3(.43,.50,.23),DUCT)
		_box(n,Vector3(x,.496,3.02),Vector3(.51,.083,.30),AMBER)
	# Honest cutaway: no opaque ceiling or tall fourth wall covering the
	# robot. Low edge rails still make the room/atrium boundaries obvious.
	for side in [-1,1]:
		var x:float=side*4.29
		_box(n,Vector3(x,.27,.39),Vector3(.17,.57,6.54),DUCT)
		_box(n,Vector3(x,.57,.39),Vector3(.20,.09,6.57),STEEL)
		for z in [-2.64,-1.54,-.54,.56,1.66,2.76,3.6]:
			_box(n,Vector3(x,.44,z),Vector3(.24,.85,.16),STEEL)
	_box(n,Vector3(0,.255,4.08),Vector3(2.82,.52,.18),DUCT)
	_box(n,Vector3(0,.534,4.08),Vector3(2.88,.074,.21),STEEL)
	_box(n,Vector3(Layout.EAST,.214,3.61),Vector3(2.79,.44,.17),DUCT)
	_box(n,Vector3(Layout.EAST,.46,3.61),Vector3(2.81,.071,.21),STEEL)
	# Distinct threshold materials echo the factory’s steel and copper.
	for x in [-1.42,1.42]:
		_box(n,Vector3(x,.067,2.16),Vector3(.76,.044,1.39),INK)
		for k in 11:
			_box(n,Vector3(x,.099,1.57+k*.118),Vector3(.685,.039,.043),STEEL)
		for z in [1.50,2.86]:
			_box(n,Vector3(x,.112,z),Vector3(.78,.038,.058),AMBER)
	for side in [-1,1]:
		var x:float=Layout.WEST+side*.95
		_box(n,Vector3(x,.035,3.51),Vector3(.06,.046,.83),AMBER)

func _plant(n:Node3D):
	# Incoming transformer on an oil catch pan; immediately distinguishable
	# from the horizontally louvered cooler in the opposite wing.
	var x:=Layout.WEST
	_box(n,Vector3(x,.135,-1.56),Vector3(2.32,.25,2.15),INK)
	_box(n,Vector3(x,.64,-1.66),Vector3(1.95,.94,1.38),TEAL)
	_box(n,Vector3(x,1.15,-1.66),Vector3(2.05,.17,1.48),STEEL)
	_box(n,Vector3(x,.64,-.90),Vector3(1.97,.81,.17),DUCT)
	for i in 8:
		_box(n,Vector3(x+(i-3.5)*.21,.65,-.79),Vector3(.092,.73,.19),STEEL)
	for j in 3:
		var at:=Vector3(x+(j-1)*.54,1.26,-1.68)
		_roller(n,at+Vector3.UP*.43,.10,.86,COPPER)
		_roller(n,at,.21,.115,INK)
		for k in 5:
			_roller(n,at+Vector3.UP*(.16+k*.125),.225-k*.015,.088,PORCELAIN)
		_roller(n,at+Vector3.UP*.88,.12,.11,AMBER)
		_cable(n,at+Vector3.UP*.91,Vector3(x+(j-1)*.48,2.14,-2.62),.13+j*.043)
	for i in [-1,1]:
		Art._pipe(w,n,Vector3(x+i*.82,.23,-.59),Vector3(x+i*.82,.28,-1.20),.089,COPPER)
	# Spill pan braces stop the big transformer reading as a painted box.
	for foot in [-1.,1.]:
		var dx:float=x+foot*.86
		_box(n,Vector3(dx,.111,-.48),Vector3(.31,.201,.48),INK)
		_box(n,Vector3(dx,.214,-.45),Vector3(.40,.092,.43),STEEL)
		for z in [-.60,-.33]:
			_roller(n,Vector3(dx,.278,z),.055,.052,PORCELAIN)
	# Facility cable risers sit in the rear elevation rather than in the aisle.
	for side in [-1,1]:
		var lead:float=side*1.41
		Art._pipe(w,n,Vector3(lead,.15,-2.55),Vector3(lead,2.36,-2.55),.09,COPPER)
		for h in [.53,1.68]:
			_roller(n,Vector3(lead,h,-2.55),.16,.13,INK)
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
	# Rear terminal diagram is connected, physical brass over black
	# enamel. It supports the breaker silhouette without textual prompts.
	for terminal in [-1.,1.]:
		var x_pin:float=terminal*.38
		_box(n,Vector3(x_pin,1.36,-1.945),Vector3(.18,.22,.076),INK)
		_roller(n,Vector3(x_pin,1.39,-1.854),.056,.089,AMBER)
		Art._pipe(w,n,Vector3(x_pin,1.27,-1.857),Vector3(x_pin*.58,1.08,-1.857),.031,COPPER)
	_box(n,Vector3(0,2.15,-3.28),Vector3(2.62,.17,.28),INK)
	for j in 3:
		var h:float=2.41+j*.21
		Art._pipe(w,n,Vector3(-1.22,h,-3.31),Vector3(1.22,h,-3.31),.067,COPPER)
		for bracket in [-1.15,0.,1.15]:
			_roller(n,Vector3(bracket,h,-3.31),.108,.136,PORCELAIN)
	for side in [-1,1]:
		Art._beam(w,n,Vector3(side*1.23,.22,-3.63),Vector3(side*1.23,2.92,-3.63),.19,.25,INK)
		Art._beam(w,n,Vector3(side*.35,2.14,-3.35),Vector3(side*1.12,2.95,-3.35),.097,.125,STEEL)

func _cooler(root:Node3D,n:Node3D):
	var x:=Layout.EAST
	_box(n,Vector3(x,.16,-1.14),Vector3(2.39,.30,2.33),INK)
	_box(n,Vector3(x,.88,-1.76),Vector3(2.05,1.32,.84),STEEL)
	_box(n,Vector3(x,1.46,-1.74),Vector3(2.18,.16,.89),TEAL)
	_box(n,Vector3(x,.74,-1.28),Vector3(1.87,.99,.14),DUCT)
	for i in 8:
		_box(n,Vector3(x+(i-3.5)*.211,.78,-1.19),Vector3(.091,.83,.16),STEEL)
	for side in [-1,1]:
		var at:=Vector3(x+side*.90,.44,-.90)
		Art._pipe(w,n,at,at+Vector3(0,0,-1.61),.129,COPPER)
		Art._pipe(w,n,at+Vector3(0,0,-1.59),at+Vector3(0,.62,-1.59),.129,COPPER)
		_box(n,at+Vector3(0,-.116,-.42),Vector3(.32,.23,.27),STEEL)
	# Recessed floor cut/tread grounds the cooler and carries its oil line.
	_box(n,Vector3(x,.042,-.13),Vector3(2.31,.10,.46),INK)
	for i in 10:
		_box(n,Vector3(x+(i-4.5)*.216,.099,-.13),Vector3(.113,.041,.39),STEEL)
	for side in [-1.,1.]:
		var feet:float=x+.87*side
		_box(n,Vector3(feet,.14,-.38),Vector3(.30,.27,.39),DUCT)
		for z in [-.49,-.28]:
			_roller(n,Vector3(feet,.292,z),.047,.048,PORCELAIN)
	var hub:=Vector3(x,.98,-.84)
	var shell:MeshInstance3D=w._cyl(n,hub,.65,.29,INK,18)
	shell.rotation.x=PI*.5
	var ring:MeshInstance3D=w._cyl(n,hub+Vector3(0,0,.17),.585,.075,TEAL,18)
	ring.rotation.x=PI*.5
	var assembly:=Node3D.new()
	for i in 5:
		var angle:=TAU*i/5.+.18
		var blade:=_box(assembly,Vector3(.27*cos(angle),.27*sin(angle),0),Vector3(.45,.17,.062),STEEL)
		blade.rotation.z=angle+.35
	var rotor:MeshInstance3D=w._cyl(assembly,Vector3.ZERO,.15,.11,AMBER,12)
	rotor.rotation.x=PI*.5
	blower=Art.batch(w,root,assembly,"CoolingFan",hub+Vector3(0,0,.23))
	for side in [-1,1]:
		var bracket:float=x+side*.73
		_box(n,Vector3(bracket,.80,-.71),Vector3(.075,1.18,.15),INK)
		_box(n,Vector3(bracket,.39,-.64),Vector3(.17,.12,.095),AMBER)
	_box(n,Vector3(x,1.62,-2.24),Vector3(1.62,.26,.25),DUCT)
	for i in 2:
		var socket:=Vector3(x+(i-.5)*.99,1.69,-2.22)
		Art._pipe(w,n,socket,socket+Vector3(.21,.39,-.40),.09,COPPER)
		_roller(n,socket,.20,.14,PORCELAIN)

func _cable(n:Node3D,a:Vector3,b:Vector3,drop:float):
	var old:=a
	for i in range(1,6):
		var t:=float(i)/5.
		var at:=a.lerp(b,t)+Vector3.DOWN*sin(PI*t)*drop
		Art._pipe(w,n,old,at,.044,COPPER)
		old=at

func _exit(room_root:Node3D):
	# The warm west threshold aligns with the outside service hatch.
	var apron:=Node3D.new()
	_box(apron,Vector3.ZERO,Vector3(1.96,.11,.88),S.DARK)
	for i in 6:
		_box(apron,Vector3((i-2.5)*.33,.062,0),Vector3(.285,.034,.75),S.STEEL)
	for side in [-1,1]:
		_box(apron,Vector3(side*.19,.097,0),Vector3(.48,.037,.104),S.PORCELAIN).rotation.y=side*.57
	var exit:=Art.batch(w,room_root,apron,"Exit",Vector3(Layout.EXIT.x,.021,Layout.EXIT.y+.05))
	w.register_interaction_mesh("siding_exit",exit)

func update(open:bool,reduced:bool,dt:float,worker_at:Vector2):
	contact_shadow.position.x=worker_at.x
	contact_shadow.position.z=worker_at.y
	if state_known and open and not was_open and not reduced:
		contact_time=0.
	state_known=true
	was_open=open
	if open and not reduced:
		current_time=fposmod(current_time+dt*.88,1.)
		blower.rotation.z=fposmod(blower.rotation.z-dt*3.2,TAU)
	contact_time=CONTACT_TIME if reduced else minf(CONTACT_TIME,contact_time+dt)
	for i in current.size():
		var trace:=current[i]
		var side:float=-1. if i==0 else 1.
		trace.visible=open and not reduced
		# Luminous markers travel above the permanent floor conduit.
		trace.position=Vector3(side*(.17+current_time*2.52),.128,2.17)
	for i in contacts.size():
		var mote:=contacts[i]
		mote.visible=open and not reduced and contact_time<CONTACT_TIME
		if mote.visible:
			var t:=contact_time/CONTACT_TIME
			var spread:=Vector2.RIGHT.rotated(.57+TAU*i/4.)
			mote.position=Vector3(spread.x*.32*t,1.16+.42*t-.24*t*t,.31+spread.y*.30*t)
			mote.scale=Vector3.ONE*(1.-t*.72)
