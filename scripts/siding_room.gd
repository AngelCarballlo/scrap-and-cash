extends Node3D

# A real length of the belt behind a rack of captive reference parts.
# Nothing here withdraws stock. Only the roller already in flight is shown.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const BASE := Vector3(-2.10,.95,-.26)
const PITCH := 1.40
const ZINC := "#94acb3"
const DECK := "#435462"
const BLACK := "#152437"
var w
var preview := -1.
var jaw:MeshInstance3D
var gate:MeshInstance3D
var carriage:MeshInstance3D
var samples:Array[MeshInstance3D]=[]
var unlinked:MeshInstance3D
var contact:MeshInstance3D
var beam:MeshInstance3D
var travel := -1.

func anchor(i:int) -> Vector3:
	return S.ORIGIN+BASE+Vector3(i*PITCH,.25,.03)

# The orthographic camera is fixed. Physical detents also define the hit
# targets, including an open central area for the porcelain handle.
func slide(pixel:Vector2) -> float:
	var a:Vector2=w.cam.unproject_position(anchor(0))
	var b:Vector2=w.cam.unproject_position(anchor(3))
	return 3.*(pixel.x-a.x)/(b.x-a.x)

func socket(pixel:Vector2) -> int:
	var d:=slide(pixel)
	var a:Vector2=w.cam.unproject_position(anchor(0))
	var b:Vector2=w.cam.unproject_position(anchor(1))
	if d<-.46 or d>3.46 or absf(pixel.y-a.y)>(b.x-a.x)*.52:
		return -1
	return roundi(d)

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
	var exit:=Art.batch(w,self,apron,"Exit",Vector3(0,.021,4.05))
	w.register_interaction_mesh("siding_exit",exit)
	for i in 3:
		_box(n,0,-.1-i*.18,4.67+i*.38,2.14,.20,.39,S.STEEL)
		_box(n,0,-.014-i*.18,4.82+i*.38,2.01,.046,.066,ZINC)

func _rollers(n:Node3D,a:Vector3,b:Vector3,count:int):
	var axis:=a.direction_to(b)
	var across:=axis.cross(Vector3.UP)
	Art._beam(w,n,a,b,.90,.25,BLACK)
	for side in [-1,1]:
		var rail:Vector3=across*.46*side+Vector3.UP*.135
		Art._beam(w,n,a+rail,b+rail,.078,.19,S.ENAMEL)
	for k in count:
		var center:=a.lerp(b,(k+.5)/count)+Vector3.UP*.135
		Art._pipe(w,n,center-across*.39,center+across*.39,.078,ZINC if k%3==0 else S.STEEL)

func _junction(n:Node3D):
	_box(n,0,.49,-2.38,6.22,1.,2.81,S.DARK)
	for x in [-2.77,-1.63,1.75,2.79]:
		_box(n,x,.74,-2.75,.21,1.53,1.84,S.STEEL)
	_rollers(n,Vector3(3.41,1.21,-1.96),Vector3(-3.38,1.21,-1.96),29)
	_rollers(n,Vector3(.39,1.21,-2.12),Vector3(-1.42,1.21,-3.33),10)
	_rollers(n,Vector3(-1.44,1.21,-3.33),Vector3(-2.69,1.21,-3.33),5)
	for x in [-2.63,-2.29]:
		_box(n,x,1.55,-3.33,.16,.41,1.01,S.COPPER)
		_box(n,x,1.81,-3.33,.18,.12,1.09,S.GOLD)
	for side in [-1,1]:
		var x:float=side*3.04
		_box(n,x,2.15,-1.93,.46,.41,1.64,S.ENAMEL)
		_box(n,x,2.16,-1.13,.44,.4,.08,S.GOLD)
		_box(n,x,1.63,-1.22,.34,.92,.16,S.STEEL)
		_box(n,x,1.63,-2.62,.34,.92,.16,S.STEEL)
	var fork:=Node3D.new()
	S.tongue(w,fork)
	gate=Art.batch(w,self,fork,"Diverter",Vector3(.92,1.526,-2.38))
	gate.scale=Vector3.ONE*1.52
	carriage=MeshInstance3D.new()
	add_child(carriage)
	carriage.position=Vector3(0,1.47,-1.90)
	carriage.scale=Vector3.ONE*.82
	# Split high-voltage connection: gap and exposed terminals if unowned.
	contact=_box(self,0,2.8,-3.82,1.48,.18,.2,S.COPPER)
	unlinked=_box(self,-.45,2.41,-3.82,.94,.17,.21,S.COPPER)
	unlinked.rotation.z=-.87
	for side in [-1,1]:
		_box(n,side*.75,2.8,-3.83,.19,.42,.31,S.PORCELAIN)
	beam=_box(self,0,2.81,-3.687,.84,.08,.08,S.ICE)

func _bench(n:Node3D):
	_box(n,0,.39,-.31,5.95,.78,1.5,S.ENAMEL)
	_box(n,0,.22,.46,5.74,.35,.14,S.DARK)
	_box(n,0,.72,-.27,5.84,.27,1.42,S.STEEL)
	for x in [-2.86,-1.4,0,1.4,2.86]:
		_box(n,x,.51,.50,.13,.60,.18,ZINC)
		_box(n,x,.61,.596,.08,.11,.04,S.DARK)
	# A recessed cradle takes the jaw home. Captive castings sit on their
	# own trunnions, so none looks like a spare pickup for the backpack.
	for i in 4:
		var x:=BASE.x+i*PITCH
		w._cyl(n,Vector3(x,.895,BASE.z),.585,.11,BLACK,12)
		if i==0:
			for side in [-1,1]:
				_box(n,x+side*.43,.971,BASE.z+.03,.17,.157,.64,S.STEEL)
				_box(n,x+side*.414,1.06,BASE.z+.28,.153,.033,.113,S.PORCELAIN)
			_box(n,x,.975,BASE.z-.27,.868,.115,.115,S.GOLD)
		else:
			w._cyl(n,Vector3(x,.97,BASE.z),.47,.085,S.STEEL,12)
			for side in [-1,1]:
				_box(n,x+side*.49,1.015,BASE.z-.283,.142,.12,.11,S.ENAMEL)
				w._cyl(n,Vector3(x+side*.49,1.079,BASE.z-.283),.04,.026,S.PORCELAIN,6)
			var part:=MeshInstance3D.new()
			add_child(part)
			part.position=Vector3(x,1.043,BASE.z)
			part.rotation.y=-.26
			part.scale=Vector3.ONE*.95
			S.seat(w,part,S.KINDS[i],1.043)
			samples.append(part)
	for z in [-.985,.35]:
		Art._pipe(w,n,Vector3(-2.84,.951,z),Vector3(2.84,.951,z),.067,ZINC)
	for side in [-1,1]:
		_box(n,side*2.91,.931,-.314,.11,.245,1.53,S.COPPER)
	var grip:=Node3D.new()
	S.saddle(w,grip)
	jaw=Art.batch(w,self,grip,"Porcelain",BASE)

func build(scene):
	w=scene
	position=S.ORIGIN
	var n:=Node3D.new()
	_hall(n)
	_junction(n)
	_bench(n)
	Art.batch(w,self,n,"SwitchHall",Vector3.ZERO)
	_lamp(Vector3(0,3.6,2.4),"#ffe6be",1.66,6.4)
	_lamp(Vector3(-2.64,3.64,-2.07),"#79c8ff",1.78,6.86)
	_lamp(Vector3(2.72,3.4,-2.21),"#ffbb73",1.26,5.8)

func view(y,dt:float):
	show()
	w.sun.hide()
	w.env.background_color=Color("#132338")
	w.env.ambient_light_color=Color("#adc7e6")
	w.env.ambient_light_energy=.49
	w.cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	w.cam.size=maxf(8.37,6.49*w.size.y/w.size.x)
	var focus:=S.ORIGIN+Vector3(0,.98,-.02)
	w.cam.position=focus+Vector3(0,13.4,10.8)
	w.cam.look_at(focus,Vector3.UP)
	w.snap_camera_next=true
	var locked:=S.KINDS.find(y.belt_reserve)
	var goal:=preview if preview>=0. else float(locked)
	travel=goal if y.reduced or preview>=0. or travel<0. else move_toward(travel,goal,dt*11.)
	jaw.position.x=BASE.x+PITCH*travel
	jaw.position.y=BASE.y+.14*absf(sin(PI*travel))
	gate.rotation.y=lerpf(.055,-.61,clampf(travel,0.,1.))
	for i in samples.size():
		var catch:=clampf(1.-absf(travel-i-1.)*3.,0.,1.)
		var pattern := samples[i]
		pattern.position.y=1.043-pattern.mesh.get_aabb().position.y*pattern.scale.y+.126*catch
	contact.visible=y.belt>0
	unlinked.visible=not contact.visible
	beam.visible=contact.visible
	beam.material_override=w._mat(S.ICE if y.conveyor.enabled else S.DARK,y.conveyor.enabled)
	var source:int=y.conveyor.source
	carriage.visible=source>=0
	if source>=0:
		S.seat(w,carriage,y.sites[source].part,1.437)
		carriage.position.x=lerpf(-3.32,3.32,clampf(y.conveyor.remaining*y.belt/y.Conveyor.TRAVEL,0.,1.))
