extends Node3D

const S := preload("res://scripts/siding.gd")
const Art := S.Art
const Fittings := preload("res://scripts/siding_fittings.gd")
const Weather := preload("res://scripts/siding_weather.gd")
const Boiler := preload("res://scripts/siding_boiler.gd")
const CoastCues := preload("res://scripts/siding_coast_cues.gd")
const TideCues := preload("res://scripts/siding_tide_cues.gd")
const ZINC := "#94acb3"
const DECK := "#435462"
const BLACK := "#152437"
var w
var active := -1
var assembly:Node3D
var knobs:Array[Node3D] = []
var status:Array[MeshInstance3D] = []
var notice:Label3D
var action_labels:Array[Label3D] = []
var sight_pin:MeshInstance3D
var haul_rope:MeshInstance3D
var device:Node3D
var weather:Weather
var boiler:Boiler
var coast_cues:CoastCues
var tide_cues:TideCues
var grid_wires:Array[MeshInstance3D] = []
var grid_bus:MeshInstance3D

func socket(pixel:Vector2) -> int:
	for i in knobs.size():
		if not knobs[i].visible:
			continue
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
	grid_wires.clear()
	grid_bus=null
	action_labels.clear()
	notice=null
	sight_pin=null
	haul_rope=null
	boiler=null
	coast_cues=null
	tide_cues=null
	weather=Weather.new() if id==S.WEATHER else null
	active = id
	assembly = Node3D.new()
	add_child(assembly)
	var n:=Node3D.new()
	var paint:String = S.TINT[id]
	if id==S.GRID:
		_hall(n)
	else:
		Fittings.deck(self,n,id)
	device=Node3D.new()
	assembly.add_child(device)
	device.position=Vector3(0,1.56,-2.2)
	Fittings.machinery(self,n,id)
	if id==S.STEAM:
		boiler=Boiler.new()
		assembly.add_child(boiler)
		boiler.build(self,n)
	elif id in [S.LIGHT,S.LOFT]:
		coast_cues=CoastCues.new(self,id)
	if id in [S.GRID,S.STEAM,S.SALT]:
		var anchor:=S.obstacle(id).get_center()
		w._cyl(n,Vector3(anchor.x,.33,anchor.y),.29,.69,S.STEEL,10)
		w._cyl(n,Vector3(anchor.x,.71,anchor.y),.31,.1,S.GOLD,10)
	if id==S.LIGHT:
		# The needle follows the operator against the lens scale.
		_box(n,0.,.94,-.69,2.4,.90,.18,S.DARK)
		for side in [-1,1]:
			_box(n,side*.19,.94,-.58,.10,.26,.045,S.PORCELAIN)
			_box(n,0.,.94+side*.19,-.58,.26,.10,.045,S.PORCELAIN)
		sight_pin=_box(assembly,0.,.94,-.53,.14,.14,.065,S.GOLD)
		sight_pin.rotation.z=PI*.25
	if id==S.LOFT:
		haul_rope=_box(assembly,0.,0.,0.,.052,.052,1.,S.PORCELAIN)
		haul_rope.hide()
	var control_count:=0 if id==S.LIGHT else (1 if id==S.LOFT else 3)
	for i in control_count:
		var target:int = S.digit(S.GOALS[id],i)
		var at:Vector2=S.controls(id)[i]
		var point:=Vector3(at.x,.91,at.y-.88)
		_box(n,point.x,.41,point.z,1.53,.81,1.15,paint)
		_box(n,point.x,.85,point.z,1.63,.13,1.23,S.DARK)
		# A reference mark belongs only to adjustable axes, not latches.
		if id==S.ORE and i!=1:
			var angle:float=-PI*.5*target
			var marker:=Vector2(0,-.52).rotated(-angle)
			_box(n,point.x+marker.x,.97,point.z+marker.y,.14,.12,.14,S.PORCELAIN)
		var knob := Node3D.new()
		assembly.add_child(knob)
		knob.position=point+Vector3.UP*.11
		knobs.append(knob)
		if id==S.STEAM:
			boiler.control(knob,i)
		elif TideCues.applies(id):
			TideCues.control(self,knob,id,i)
		elif weather:
			weather.fit(self,n,i,knob)
		else:
			Fittings.control(self,knob,id,i)
		if id not in [S.GRID,S.STEAM,S.LOFT,S.ORE,S.WEATHER] and not TideCues.applies(id):
			var label:=Label3D.new()
			assembly.add_child(label)
			label.position=point+Vector3(0,.66,.40)
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size=42
			label.pixel_size=.0058
			label.outline_size=9
			label.modulate=Color(S.PORCELAIN)
			label.text=S.ACTIONS[id][i]
			action_labels.append(label)
		if weather:
			status.append(_box(assembly,point.x,.96,point.z+.52,.35,.075,.09,BLACK))
		else:
			status.append(_box(assembly,point.x,.96,point.z+.52,1.23,.096,.112,BLACK))
	if id==S.GRID:
		# Three conduits join the breaker and cradles on the accessible apron.
		for x in [-2.,0.,2.]:
			_box(n,x,.055,1.10,.14,.062,.64,S.STEEL)
			grid_wires.append(_box(assembly,x,.092,1.10,.064,.03,.64,BLACK))
		_box(n,0,.055,1.41,4.14,.062,.15,S.STEEL)
		grid_wires.append(_box(assembly,0,.092,1.41,4.07,.03,.062,BLACK))
		_box(n,0,1.32,-1.89,.81,.48,.16,S.DARK)
		grid_bus=_box(assembly,0,1.33,-1.79,.56,.11,.08,BLACK)
	Art.batch(w,assembly,n,"Machinery",Vector3.ZERO)
	if TideCues.applies(id):
		tide_cues=TideCues.new()
		tide_cues.build(self,id)
		return
	if weather:
		return
	notice=Label3D.new()
	assembly.add_child(notice)
	notice.visible=id not in [S.GRID,S.STEAM,S.LIGHT,S.LOFT,S.ORE]
	notice.position=Vector3(0,3.55,-2.20) if id in [S.LIGHT,S.LOFT] else Vector3(0,3.72,-2.85)
	notice.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	notice.font_size=42
	notice.pixel_size=.007
	notice.outline_size=9
	notice.modulate=Color(S.PORCELAIN)

func _view_distribution(code:int,open:bool,reduced:bool,dt:float):
	var isolated:=not open and S.digit(code,0)==1
	var both:=S.digit(code,1)==1 and S.digit(code,2)==1
	var blade:=knobs[0].get_node("GridBlade") as Node3D
	var hinge:float=-1.07 if isolated else 0.
	blade.rotation.x=hinge if reduced else move_toward(blade.rotation.x,hinge,dt*7.)
	var breaker_action:=not open and (not isolated or both)
	status[0].material_override=w._mat(S.ICE if open else (S.GOLD if breaker_action else BLACK),open or breaker_action)
	for i in [1,2]:
		var fitted:=S.digit(code,i)==1
		var fuse:=knobs[i].get_node("GridFuse") as Node3D
		var height:float=.15 if fitted else .48
		fuse.position.y=height if reduced else move_toward(fuse.position.y,height,dt*2.7)
		var fuse_action:=isolated and not fitted
		status[i].material_override=w._mat(S.ICE if fitted else (S.GOLD if fuse_action else BLACK),fitted or fuse_action)
	for wire in grid_wires:
		wire.material_override=w._mat(S.ICE if open else BLACK,open)
	grid_bus.material_override=w._mat(S.ICE if open else ("#a64a35" if not isolated else BLACK),open)


func view(y,dt:float):
	if y.station!=active:
		_furnish(y.station)
	show()
	w.sun.hide()
	w.env.background_color=Color(["#132338","#2d2726","#302c2a","#24373a","#263747","#27373c","#3a3028","#243b32"][active])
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
	if active==S.GRID:
		_view_distribution(code,open,y.reduced,dt)
	elif notice!=null:
		notice.text=S.RESULTS[active] if open else S.instruction(active,code)
	for i in (0 if active==S.GRID else knobs.size()):
		var value := S.digit(code,i)
		var correct := open or (value>0 and value==S.digit(S.GOALS[active],i))
		var goal := -PI*.5*value
		knobs[i].rotation.y=goal if y.reduced else rotate_toward(knobs[i].rotation.y,goal,dt*9.)
		var paint:String="#69efb5" if correct else (S.GOLD if S.adjust(active,code,i)!=code else "#71392e")
		if not weather:
			status[i].material_override=w._mat(paint,correct)
	if active==S.ORE:
		Fittings.view_ore(device,code,open,y.reduced,dt)
	elif active==S.LOFT:
		var attached:=not open and S.digit(code,0)==1
		device.position.x=lerpf(-1.35,1.35,1. if open else y.loft_pull)
		knobs[0].visible=not attached and not open
		coast_cues.show_stage(open,attached)
		haul_rope.visible=attached
		if attached:
			var start:=Vector3(y.room_position.x,.62,y.room_position.y)
			var finish:=device.position+Vector3(0.,-.43,.64)
			var span:=finish-start
			haul_rope.transform=Transform3D(Basis.looking_at(span,Vector3.UP),(start+finish)*.5)
			haul_rope.scale.z=span.length()
	elif tide_cues!=null:
		tide_cues.sync(self,active,code,open,y.reduced,dt)
	elif active==S.WEATHER:
		weather.show_state(self,code,open,y.reduced,dt)
	elif active==S.LIGHT:
		coast_cues.show_stage(open)
		var delta:Vector2=y.room_position-S.OPTICS_MARK
		var offset_x:=clampf(delta.x*.65,-1.03,1.03)
		var offset_y:=clampf(-delta.y*.35,-.32,.32)
		sight_pin.position=Vector3(0.,.94,-.53) if open else Vector3(offset_x,.94+offset_y,-.53)
		sight_pin.material_override=w._mat(S.ICE if open else S.GOLD,open)
	elif active==S.STEAM:
		var pressure:=S.digit(code,0)
		boiler.reading(pressure,open,y.reduced,dt)
		knobs[1].rotation.z=-.50 if boiler.relief.visible else 0.
		knobs[2].rotation.y=-PI*.5 if open else 0.
		var ready:=pressure==2
		status[0].material_override=w._mat(Boiler.HOT if pressure==3 else S.COPPER)
		status[1].material_override=w._mat(Boiler.HOT if pressure==3 or boiler.relief.visible else S.DARK,pressure==3)
		status[2].material_override=w._mat(Boiler.SAFE if ready else S.DARK,ready)
