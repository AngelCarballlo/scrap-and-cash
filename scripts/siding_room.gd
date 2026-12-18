extends Node3D

const S := preload("res://scripts/siding.gd")
const Art := S.Art
const Fittings := preload("res://scripts/siding_fittings.gd")
const Lighting := preload("res://scripts/siding_light.gd")
const GridPlant := preload("res://scripts/siding_distribution_art.gd")
const Weather := preload("res://scripts/siding_weather.gd")
const WeatherArt := preload("res://scripts/siding_weather_art.gd")
const Boiler := preload("res://scripts/siding_boiler.gd")
const CoastCues := preload("res://scripts/siding_coast_cues.gd")
const CoastArt := preload("res://scripts/siding_coast_art.gd")
const TideCues := preload("res://scripts/siding_tide_cues.gd")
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
var weather_art:WeatherArt
var boiler:Boiler
var coast_cues:CoastCues
var coast_art:CoastArt
var tide_cues:TideCues
var grid_wires:Array[MeshInstance3D] = []
var grid_bus:MeshInstance3D
var grid_plant:GridPlant
var lighting:Lighting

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

func build(scene):
	w=scene
	position=S.ORIGIN
	lighting=Lighting.new()
	add_child(lighting)

func _furnish(id:int):
	if assembly:
		assembly.free()
		w.interact_meshes.erase("siding_exit")
	knobs.clear()
	status.clear()
	grid_wires.clear()
	grid_bus=null
	grid_plant=null
	action_labels.clear()
	notice=null
	sight_pin=null
	haul_rope=null
	boiler=null
	coast_cues=null
	coast_art=null
	tide_cues=null
	weather=Weather.new() if id==S.WEATHER else null
	weather_art=WeatherArt.new() if weather else null
	active = id
	lighting.configure(id)
	assembly = Node3D.new()
	add_child(assembly)
	var n:=Node3D.new()
	var paint:String = S.TINT[id]
	if id==S.GRID:
		grid_plant=GridPlant.new(self,n)
	elif weather_art:
		weather_art.deck(self,n)
	elif id not in [S.LIGHT,S.LOFT]:
		Fittings.deck(self,n,id)
	device=Node3D.new()
	assembly.add_child(device)
	device.position=Vector3(0,1.56,-2.2)
	if id in [S.LIGHT,S.LOFT]:
		coast_art=CoastArt.new(self,n,id)
	elif weather_art:
		weather_art.build(self)
	elif id!=S.GRID:
		Fittings.machinery(self,n,id)
	if id==S.STEAM:
		boiler=Boiler.new()
		assembly.add_child(boiler)
		boiler.build(self,n)
		Fittings.ThermalPlant.contact_shadows(w,assembly)
	elif id in [S.LIGHT,S.LOFT]:
		coast_cues=CoastCues.new(self,id)
	if id==S.SALT:
		var anchor:=S.obstacle(id).get_center()
		w._cyl(n,Vector3(anchor.x,.33,anchor.y),.29,.69,S.STEEL,10)
		w._cyl(n,Vector3(anchor.x,.71,anchor.y),.31,.1,S.GOLD,10)
	if id==S.LIGHT:
		# The needle is housed in the keeper's wired alignment receiver.
		var face:=S.Faro.SIGHT_FACE
		sight_pin=_box(assembly,face.x,face.y,face.z,.14,.14,.048,S.GOLD)
		sight_pin.rotation.z=PI*.25
	if id==S.LOFT:
		haul_rope=_box(assembly,0.,0.,0.,.052,.052,1.,S.PORCELAIN)
		haul_rope.hide()
	var control_count:=0 if id==S.LIGHT else (1 if id==S.LOFT else 3)
	for i in control_count:
		var target:int = S.digit(S.GOALS[id],i)
		var at:Vector2=S.controls(id)[i]
		var point:=Vector3(at.x,.91,at.y-.88)
		if id==S.STEAM:
			point=boiler.mount_point(i)
			boiler.mount(n,point,i)
		elif id==S.REED:
			Fittings.ReedArt.pedestal(self,n,point,i)
		elif weather_art:
			point.y+=S.WeatherLayout.height(at)
			weather_art.pedestal(n,point,i)
		else:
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
		if id==S.STEAM:
			status.append(_box(assembly,point.x,point.y+.073,point.z+.29,.37,.056,.073,BLACK))
		elif weather or id==S.REED:
			status.append(_box(assembly,point.x,.96,point.z+.52,.35,.075,.09,BLACK))
		else:
			status.append(_box(assembly,point.x,.96,point.z+.52,1.23,.096,.112,BLACK))
	if id==S.GRID:
		# The energized path actually crosses both room thresholds.
		for point:Vector2 in S.GridLayout.CONTROLS:
			var start:float=point.y-.32
			var length:float=2.17-start
			var middle:float=start+length*.5
			_box(n,point.x,.071,middle,.15,.059,length,S.STEEL)
			grid_wires.append(_box(assembly,point.x,.115,middle,.057,.032,length,BLACK))
		_box(n,0,.072,2.17,5.91,.068,.16,S.STEEL)
		grid_wires.append(_box(assembly,0,.115,2.17,5.82,.031,.064,BLACK))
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

func _view_distribution(code:int,open:bool,reduced:bool,dt:float,worker_at:Vector2):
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
	grid_plant.update(open,reduced,dt,worker_at)


func view(y,dt:float):
	if y.station!=active:
		_furnish(y.station)
	show()
	w.sun.hide()
	w.env.background_color=Color(["#132338","#2d2726","#302c2a","#24373a","#263747","#27373c","#3a3028","#243b32"][active])
	# Neutralize the Calderas fill without spending more ambient energy.
	w.env.ambient_light_color=Color("#c1d5ce" if active==S.REED else ("#f4e7d6" if active==S.STEAM else "#adc7e6"))
	w.env.ambient_light_energy=.54 if active==S.STEAM else .49
	w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	var min_height:=S.GridLayout.CAMERA_MIN_HEIGHT if active==S.GRID else 8.76
	w.cam.size=maxf(min_height,S.room_camera_width(active)*w.size.y/w.size.x)
	var framing:=S.room_camera_focus(active)
	var focus:=S.ORIGIN+Vector3(framing.x,.98,framing.y)
	if active==S.ORE:
		w.cam.size=maxf(w.cam.size,S.OreLayout.CAMERA_HEIGHT)
	w.cam.position=focus+Vector3(0,13.4,10.8)
	w.cam.look_at(focus,Vector3.UP)
	w.snap_camera_next=true
	var open:bool=y.station_open(active)
	var code:int=S.GOALS[active] if open else y.circuits[active]
	if active==S.GRID:
		_view_distribution(code,open,y.reduced,dt,y.room_position)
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
		coast_art.haul(1. if open else y.loft_pull,open,y.reduced,dt)
		# Keep the latch tied while exploring either bay, but don't draw the
		# taut line through a partition or make the side wings working rails.
		haul_rope.visible=attached and absf(y.room_position.x)<=S.LOFT_AISLE_HALF_WIDTH
		if haul_rope.visible:
			var start:=Vector3(y.room_position.x,.62,y.room_position.y)
			var finish:=device.position+Vector3(0.,-.43,.64)
			var span:=finish-start
			haul_rope.transform=Transform3D(Basis.looking_at(span,Vector3.UP),(start+finish)*.5)
			haul_rope.scale.z=span.length()
	elif tide_cues!=null:
		tide_cues.sync(self,active,code,open,y.reduced,dt)
	elif active==S.WEATHER:
		w.env.ambient_light_color=Color("#ccdce8")
		w.worker.position.y=position.y+S.WeatherLayout.height(y.room_position)+.062
		w.boot_shadow.position.y=position.y+S.WeatherLayout.contact_height(y.room_position)
		weather.show_state(self,code,open,y.reduced,dt)
		weather_art.sync(code,y.reduced,dt)
	elif active==S.LIGHT:
		var deck_y:=S.Faro.height(y.room_position)
		w.worker.position.y=position.y+deck_y+.062
		w.boot_shadow.position.y=position.y+S.Faro.contact_height(y.room_position)
		var tower_focus:=S.ORIGIN+Vector3(.06,1.52+deck_y*.16,-.64)
		w.cam.size=maxf(10.52,7.60*w.size.y/w.size.x)
		w.cam.position=tower_focus+Vector3(0,13.4,10.8)
		w.cam.look_at(tower_focus,Vector3.UP)
		coast_cues.show_stage(open)
		coast_art.beacon(open,y.reduced,dt)
		var delta:Vector2=y.room_position-S.OPTICS_MARK
		var offset_x:=clampf(delta.x*.65,-1.03,1.03)
		var offset_y:=clampf(-delta.y*.35,-.32,.32)
		sight_pin.position=S.Faro.SIGHT_FACE if open else S.Faro.SIGHT_FACE+Vector3(offset_x,offset_y,0.)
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
