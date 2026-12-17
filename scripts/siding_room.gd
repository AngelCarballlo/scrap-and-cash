extends Node3D

const S := preload("res://scripts/siding.gd")
const Art := S.Art
const ZINC := "#94acb3"
const DECK := "#435462"
const BLACK := "#152437"
var w
var active := -1
var assembly:Node3D
var knobs:Array[Node3D] = []
var status:Array[MeshInstance3D] = []
var notice:Label3D
var device:Node3D

func socket(pixel:Vector2) -> int:
	for i in knobs.size():
		var center:Vector2=w.cam.unproject_position(knobs[i].global_position)
		var edge:Vector2=w.cam.unproject_position(knobs[i].global_position+Vector3.RIGHT*.83)
		if pixel.distance_to(center)<center.distance_to(edge):
			return i
	return -1

func _box(n:Node3D,x,y,z,sx,sy,sz,c:String) -> MeshInstance3D:
	return w._box(n,Vector3(x,y,z),Vector3(sx,sy,sz),c)

func _lamp(at:Vector3,color:String,power:float,reach:float):
	var light:=OmniLight3D.new()
	add_child(light)
	light.position=at
	light.light_color=Color(color)
	light.light_energy=power
	light.omni_range=reach

func _hall(n:Node3D):
	_box(n,0,-.27,.01,10.9,.51,8.87,BLACK)
	_box(n,0,1.82,-4.37,10.9,4.28,.24,S.ENAMEL)
	for k in range(-6,7):
		_box(n,k*.83,1.94,-4.18,.048,3.94,.15,S.STEEL)
	for x in [-4.95,-2.95,2.95,4.95]:
		_box(n,x,2.0,-4.12,.23,4.1,.34,S.DARK)
		_box(n,x,2.88,-3.92,.22,.13,.1,S.GOLD)
	# A steel junction crown under the ceiling. The sinuous pipe makes it
	# obvious these are the ends of separate windings, not lamps.
	Art._pipe(w,n,Vector3(-4.12,3.39,-4.03),Vector3(-2.4,3.39,-4.03),.126,S.COPPER)
	_box(n,-3.64,3.43,-3.99,.49,.72,.27,S.DARK)
	_box(n,-3.64,3.61,-3.82,.26,.24,.09,S.PORCELAIN)
	for i in 3:
		_box(n,-3.64,3.15+i*.092,-3.80,.32,.041,.061,ZINC)
	_box(n,3.68,3.06,-4.04,1.06,.52,.18,S.DARK)
	for j in 4:
		_box(n,3.68,2.87+j*.11,-3.94,.91,.043,.083,S.STEEL)
	# Copper supply from the two rooftop windings, behind the work and out
	# of the reach of the player. The aisle cuts the room open at the foot.
	for side in [-1,1]:
		var x:float=side*2.02
		w._cyl(n,Vector3(x,3.63,-3.88),.29,3.21,S.DARK,12)
		for k in 6:
			w._cyl(n,Vector3(x,3.1+k*.185,-3.88),.47,.14,S.COPPER,14)
		for h in [2.90,4.25]:
			w._cyl(n,Vector3(x,h,-3.88),.54,.17,S.STEEL,14)
			w._cyl(n,Vector3(x,h+.11,-3.88),.45,.065,S.GOLD,14)
		for h in [2.17,2.42,2.67]:
			w._cyl(n,Vector3(x,h,-3.88),.403,.16,S.PORCELAIN,12)
		Art._pipe(w,n,Vector3(x,2.8,-3.88),Vector3(side*.83,2.8,-3.88),.106,S.COPPER)
		Art._pipe(w,n,Vector3(side*.83,2.8,-3.88),Vector3(side*.83,1.2,-3.88),.106,S.COPPER)
		for dz in [-2.4,.26,2.93]:
			_box(n,side*5.14,1.28,dz,.47,2.96,2.59,S.STEEL)
			for i in 4:
				_box(n,side*4.88,1.91,dz-.9+i*.55,.12,.99,.47,"#5989a6" if i!=1 else "#e9d69c")
		_box(n,side*4.,.39,-.45,1.76,.89,4.9,S.DARK)
		_box(n,side*4.,.94,-.45,1.79,.2,4.87,S.ENAMEL)
		for xoff in [-.28,.28]:
			Art._pipe(w,n,Vector3(side*4.+xoff,1.19,1.69),Vector3(side*4.+xoff,1.19,-3.82),.14,S.COPPER)
		for z in [-2.41,-1.85,-1.29,.28,1.63]:
			_box(n,side*4.,1.35,z,1.66,.1,.11,S.STEEL)
		var post:float=side*3.08
		_box(n,post,.55,2.15,.11,.09,3.5,S.GOLD)
		for z in [.57,2.0,3.77]:
			_box(n,post,.27,z,.096,.58,.096,S.STEEL)
		_box(n,side*3.23,-.32,4.4,4.23,.86,.26,S.STEEL)
		_box(n,side*1.16,.18,4.24,.26,.41,.57,S.GOLD)
	for k in 9:
		_box(n,(k-4)*.67,.002,2.43,.659,.047,3.99,DECK)
	for side in [-1,1]:
		_box(n,side*2.67,.033,2.45,.27,.05,3.89,BLACK)
		for k in 16:
			_box(n,side*2.67,.062,.66+k*.23,.26,.038,.069,S.STEEL)
		for k in 6:
			_box(n,side*2.41,.044,.97+k*.57,.045,.018,.36,ZINC)
	var apron:=Node3D.new()
	_box(apron,0,0,0,1.96,.11,.88,S.DARK)
	for i in 6:
		_box(apron,(i-2.5)*.33,.062,0,.285,.034,.75,S.STEEL)
	for side in [-1,1]:
		_box(apron,side*.19,.097,0,.48,.037,.104,S.PORCELAIN).rotation.y=side*.57
	var exit:=Art.batch(w,assembly,apron,"Exit",Vector3(0,.021,4.05))
	w.register_interaction_mesh("siding_exit",exit)
	for i in 3:
		_box(n,0,-.1-i*.18,4.67+i*.38,2.14,.20,.39,S.STEEL)
		_box(n,0,-.014-i*.18,4.82+i*.38,2.01,.046,.066,ZINC)

func build(scene):
	w=scene
	position=S.ORIGIN
	_lamp(Vector3(0,3.6,2.4),"#ffe6be",1.66,6.4)
	_lamp(Vector3(-2.64,3.64,-2.07),"#79c8ff",1.78,6.86)
	_lamp(Vector3(2.72,3.4,-2.21),"#ffbb73",1.26,5.8)

func _furnish(id:int):
	if assembly:
		assembly.free()
		w.interact_meshes.erase("siding_exit")
	knobs.clear()
	status.clear()
	active = id
	assembly = Node3D.new()
	add_child(assembly)
	var n:=Node3D.new()
	var paint:String = S.TINT[id]
	if id==S.GRID:
		_hall(n)
	else:
		_box(n,0,-.24,0,9.7,.45,8.7,BLACK)
		for j in 17:
			_box(n,0,-.037,-3.9+j*.49,9.48,.085,.475,"#896147" if id in [S.LOFT,S.REED,S.SALT] else DECK)
		for side in [-1,1]:
			_box(n,side*3.79,.44,.28,1.43,.88,7.88,paint)
			for k in 6:
				_box(n,side*3.79,.94,k*1.25-2.95,1.28,.13,1.12,S.DARK)
				w._cyl(n,Vector3(side*3.8,1.18,k*1.25-2.95),.39,.45,S.COPPER if id in [S.STEAM,S.ORE] else ZINC,10)
			_box(n,side*1.92,.1,4.02,2.,.18,.18,S.GOLD)
		for x in range(-4,5):
			_box(n,x,1.48,-4.06,.98,3.14,.2,paint)
			_box(n,x,1.74,-3.9,.77,1.3,.16,"#9dd2d4")
			_box(n,x,1.75,-3.8,.086,1.4,.15,S.STEEL)
		_box(n,0,3.1,-3.91,9.65,.23,.49,S.DARK)
		var apron:=Node3D.new()
		_box(apron,0,0,0,1.83,.07,.71,S.STEEL)
		for side in [-1,1]:
			_box(apron,side*.19,.07,0,.48,.037,.104,S.PORCELAIN).rotation.y=side*.57
		w.register_interaction_mesh("siding_exit",Art.batch(w,assembly,apron,"Exit",Vector3(0,.04,4.03)))
	device=Node3D.new()
	assembly.add_child(device)
	device.position=Vector3(0,1.56,-2.2)
	match id:
		S.GRID,S.STEAM:
			for x in [-2,0,2]:
				w._cyl(n,Vector3(x,1.24,-2.34),.75,2.48,paint,16)
				for j in 6:
					w._cyl(n,Vector3(x,.26+j*.39,-2.34),.79,.12,S.COPPER if id==S.GRID else ZINC,16)
				Art._pipe(w,n,Vector3(x,2.49,-2.34),Vector3(x,2.49,-3.85),.18,S.COPPER)
		S.LOFT,S.REED,S.SALT:
			for side in [-1,1]:
				_box(n,side*2.35,1.4,-2.28,.26,2.8,.29,"#96623f")
				Art._pipe(w,n,Vector3(side*2.35,2.68,-2.24),Vector3(side*1.1,.38,-.27),.049,S.PORCELAIN)
			_box(n,0,2.81,-2.25,5.24,.24,.31,"#ae7646")
			if id==S.LOFT:
				for x in [-1,0,1]:
					w._cyl(device,Vector3(x,0,0),.48,.28,S.GOLD,14).rotation.x=PI*.5
					Art._pipe(w,device,Vector3(x,.4,0),Vector3(x,1.23,0),.046,S.PORCELAIN)
			else:
				for j in (8 if id==S.REED else 4):
					var spin := Node3D.new()
					device.add_child(spin)
					spin.rotation.z=TAU*j/(8. if id==S.REED else 4.)
					_box(spin,0,.73,0,.16,1.45,.14,S.GOLD)
					_box(spin,.22,1.,0,.47,.86,.27,"#965735" if id==S.REED else S.PORCELAIN)
				w._cyl(device,Vector3.ZERO,.32,.54,S.COPPER,12).rotation.x=PI*.5
		S.ORE:
			for i in 7:
				w._cyl(n,Vector3((i-3)*.65,.53,-2.3),.34,2.5,ZINC,12).rotation.x=PI*.5
			_box(device,0,0,0,4.76,.29,.45,S.GOLD)
			for side in [-1,1]:
				_box(device,side*1.91,-.41,0,.78,.7,.76,S.STEEL)
		S.LIGHT,S.WEATHER:
			for i in 3:
				var pos := Vector3((i-1)*1.87,1.03,-2.34)
				w._cyl(n,pos,.16,2.,S.STEEL,10)
				w._cyl(n,pos+Vector3.UP*.8,.58,.73,S.ICE if id==S.LIGHT else S.PORCELAIN,12)
				w._cyl(n,pos+Vector3.UP*1.23,.66,.17,paint,12)
				if id==S.WEATHER:
					_box(n,pos.x,2.54,-2.34,1.64,.065,.11,S.GOLD).rotation.y=.63*i
	if id in [S.GRID,S.STEAM,S.SALT]:
		var anchor:=S.obstacle(id).get_center()
		w._cyl(n,Vector3(anchor.x,.33,anchor.y),.29,.69,S.STEEL,10)
		w._cyl(n,Vector3(anchor.x,.71,anchor.y),.31,.1,S.GOLD,10)
	for i in 3:
		var target:int = S.digit(S.GOALS[id],i)
		var at:Vector2=S.controls(id)[i]
		var point:=Vector3(at.x,.91,at.y-.88)
		_box(n,point.x,.41,point.z,1.53,.81,1.15,paint)
		_box(n,point.x,.85,point.z,1.63,.13,1.23,S.DARK)
		for k in target:
			_box(n,point.x+(k-(target-1)*.5)*.24,.98,point.z-.47,.155,.14,.18,S.PORCELAIN)
		var knob := Node3D.new()
		assembly.add_child(knob)
		knob.position=point+Vector3.UP*.11
		knobs.append(knob)
		w._cyl(knob,Vector3.ZERO,.4,.16,S.STEEL,12)
		_box(knob,0,.12,-.17,.12,.12,.43,S.GOLD)
		w._cyl(knob,Vector3(0,.18,-.34),.086,.16,S.COPPER,10)
		status.append(_box(assembly,point.x,.96,point.z+.52,1.23,.096,.112,BLACK))
	Art.batch(w,assembly,n,"Machinery",Vector3.ZERO)
	notice=Label3D.new()
	assembly.add_child(notice)
	notice.position=Vector3(0,3.42,-2.6)
	notice.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	notice.font_size=42
	notice.pixel_size=.0057
	notice.outline_size=9
	notice.modulate=Color(S.PORCELAIN)

func view(y,dt:float):
	if y.station!=active:
		_furnish(y.station)
	show()
	w.sun.hide()
	w.env.background_color=Color("#132338")
	w.env.ambient_light_color=Color("#adc7e6")
	w.env.ambient_light_energy=.49
	w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	w.cam.size=maxf(8.76,7.12*w.size.y/w.size.x)
	var focus:=S.ORIGIN+Vector3(0,.98,-.02)
	w.cam.position=focus+Vector3(0,13.4,10.8)
	w.cam.look_at(focus,Vector3.UP)
	w.snap_camera_next=true
	var open:bool=y.station_open(active)
	var code:int=S.GOALS[active] if open else y.circuits[active]
	notice.text="Paso abierto · "+y.COAST.CACHE_NAMES[S.CACHES[active]] if open else S.HINT[active]
	var first := -1
	for slot:int in S.ORDERS[active]:
		if S.digit(code,slot)!=S.digit(S.GOALS[active],slot):
			first=slot
			break
	for i in 3:
		var value := S.digit(code,i)
		var correct := value==S.digit(S.GOALS[active],i)
		var goal := -PI*.5*value
		knobs[i].rotation.y=goal if y.reduced else rotate_toward(knobs[i].rotation.y,goal,dt*9.)
		status[i].material_override=w._mat("#69efb5" if correct else (S.GOLD if first<0 or first==i else "#71392e"),correct or first==i)
	if active==S.ORE:
		device.rotation.z=.13*(S.digit(code,0)-S.digit(code,2))
	elif active==S.LOFT:
		device.position.y=1.56+.12*(S.digit(code,0)+S.digit(code,2))
	elif active in [S.SALT,S.REED] and open and not y.reduced:
		device.rotation.z+=dt*.88
