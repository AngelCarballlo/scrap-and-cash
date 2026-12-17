extends RefCounted

const S := preload("res://scripts/siding.gd")
const Art := S.Art
const INK := "#182b3b"
const STEEL := "#5b7885"
const RIB := "#40616f"
const PANEL := "#264756"
const BOLT := "#93a8a4"
const COPPER := "#c87850"
const PALE := "#f0e2ba"
const SIGNAL := "#82e9df"

var w
var wind_sock:Node3D
var meter:MeshInstance3D
var pulse:MeshInstance3D
var receivers:Array[MeshInstance3D]=[]
var elapsed:=0.

func _box(n:Node3D,at:Vector3,extent:Vector3,tint:String) -> MeshInstance3D:
	return w._box(n,at,extent,tint)

func _cyl(n:Node3D,at:Vector3,radius:float,height:float,tint:String,count:=12) -> MeshInstance3D:
	return w._cyl(n,at,radius,height,tint,count)

func deck(r,n:Node3D) -> void:
	w=r.w
	# A narrow catwalk over the edge rather than a solid flat floor extending
	# into the backdrop. The actual character bounds stay in S.FLOOR.
	_box(n,Vector3(0,-.27,.45),Vector3(6.6,.38,7.56),INK)
	_box(n,Vector3(0,-.06,-2.16),Vector3(6.38,.22,2.52),PANEL)
	for j in 5:
		for i in 5:
			var x:float=(i-2)*1.13
			var z:float=.30+j*.76
			_box(n,Vector3(x,.002,z),Vector3(1.09,.065,.727),STEEL if (i+j)%3==0 else RIB)
	for side in [-1,1]:
		var x:float=side*3.
		_box(n,Vector3(x,.018,.48),Vector3(.32,.095,6.34),INK)
		for j in 13:
			_box(n,Vector3(x,.068,-2.42+j*.48),Vector3(.273,.047,.115),BOLT)
		for z in [-2.27,-.67,1.14,3.54]:
			_box(n,Vector3(x,.42,z),Vector3(.13,.82,.14),RIB)
			_box(n,Vector3(x,.155,z),Vector3(.25,.095,.23),INK)
		Art._beam(w,n,Vector3(x,.81,-2.28),Vector3(x,.81,3.64),.075,.094,STEEL)
		Art._beam(w,n,Vector3(x,-.34,3.73),Vector3(x*1.10,-1.47,2.44),.17,.23,RIB)
		_box(n,Vector3(side*3.1,-.48,3.73),Vector3(.30,.28,.19),COPPER)
	# Exact interaction origin and apron geometry used by the common deck.
	var apron:=Node3D.new()
	_box(apron,Vector3.ZERO,Vector3(1.86,.10,.74),"#293541")
	for i in 6:
		_box(apron,Vector3((i-2.5)*.28,.07,0),Vector3(.21,.045,.64),"#737e83")
	for side in [-1,1]:
		_box(apron,Vector3(side*.19,.103,0),Vector3(.46,.036,.105),S.PORCELAIN).rotation.y=side*.57
	w.register_interaction_mesh("siding_exit",Art.batch(w,r.assembly,apron,"Exit",Vector3(0,.04,4.03)))

func pedestal(n:Node3D,at:Vector3,i:int) -> void:
	_box(n,Vector3(at.x,.23,at.z+.03),Vector3(1.32,.42,.90),INK)
	_box(n,Vector3(at.x,.50,at.z),Vector3(1.26,.50,1.04),PANEL)
	_box(n,Vector3(at.x,.86,at.z),Vector3(1.60,.14,1.20),INK)
	_box(n,Vector3(at.x,.73,at.z+.59),Vector3(1.33,.105,.076),RIB)
	for side in [-1,1]:
		_box(n,Vector3(at.x+side*.69,.82,at.z+.48),Vector3(.07,.10,.127),COPPER)
	Art._pipe(w,n,Vector3(at.x,.43,at.z-.38),Vector3(at.x,.43,-1.16),.055,COPPER if i==1 else BOLT)

func build(r) -> void:
	var structure:=Node3D.new()
	_panorama(structure)
	_stations(structure)
	Art.batch(w,r.assembly,structure,"ObservatoryStructure",Vector3.ZERO)
	_mast(r)
	_wind_sock(r)
	meter=_box(r.assembly,Vector3(0,1.56,-1.535),Vector3(.46,.072,.062),INK)
	meter.name="WeatherInstrument"
	for i in 2:
		var lens:=_box(r.assembly,Vector3(1.70+i*.3,1.50,-1.51),Vector3(.15,.16,.07),SIGNAL)
		lens.material_override=w._mat(SIGNAL,true)
		lens.name="WeatherSignal%d"%(i+1)
		lens.hide()
		receivers.append(lens)
	pulse=_box(r.assembly,Vector3.ZERO,Vector3(.16,.039,.036),SIGNAL)
	pulse.material_override=w._mat(SIGNAL,true)
	pulse.name="WeatherRelayPulse"
	pulse.hide()

func _ridge(n:Node3D,peaks:Array,z:float,tint:String) -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(peaks.size()-1):
		var x:=lerpf(-2.95,2.95,float(i)/float(peaks.size()-1))
		var next:=lerpf(-2.95,2.95,float(i+1)/float(peaks.size()-1))
		var bl:=Vector3(x,1.09,z)
		var tl:=Vector3(x,peaks[i],z)
		var tr:=Vector3(next,peaks[i+1],z)
		var br:=Vector3(next,1.09,z)
		for p in [bl,tl,tr,bl,tr,br]:
			surface.set_normal(Vector3.BACK)
			surface.add_vertex(p)
	var m:=MeshInstance3D.new()
	m.mesh=surface.commit()
	m.material_override=w._mat(tint,true)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)

func _panorama(n:Node3D) -> void:
	_box(n,Vector3(0,2.25,-3.65),Vector3(6.33,2.49,.12),"#6596ad").material_override=w._mat("#6596ad",true)
	_ridge(n,[1.70,2.18,1.82,2.63,2.04,2.37,1.83,2.13,1.67],-3.57,"#64879b")
	_ridge(n,[1.59,1.53,1.81,1.58,2.03,1.63,1.92,1.57,1.49],-3.54,"#3b657f")
	for p in [Vector3(-1.93,2.87,-3.52),Vector3(.27,3.08,-3.52),Vector3(2.08,2.71,-3.52)]:
		_box(n,p,Vector3(.68,.05,.024),"#a9c5c6").material_override=w._mat("#a9c5c6",true)
		_box(n,p+Vector3(.32,-.085,.009),Vector3(.45,.034,.024),"#a9c5c6").material_override=w._mat("#a9c5c6",true)
	for y in [1.01,3.44]:
		_box(n,Vector3(0,y,-3.47),Vector3(6.44,.22,.52),INK)
		_box(n,Vector3(0,y+.115,-3.27),Vector3(6.29,.061,.16),STEEL)
	for x in [-3.17,-.98,1.04,3.17]:
		_box(n,Vector3(x,2.24,-3.47),Vector3(.125,2.38,.30),RIB)
	for side in [-1,1]:
		var x:float=side*3.18
		Art._beam(w,n,Vector3(x,3.54,-3.48),Vector3(x*.92,2.95,-2.75),.19,.25,INK)
		Art._beam(w,n,Vector3(x,1.13,-3.47),Vector3(side*2.82,.38,-2.59),.14,.20,STEEL)
		_box(n,Vector3(x,1.43,-3.22),Vector3(.25,.41,.13),COPPER)
	_box(n,Vector3(0,3.55,-3.12),Vector3(6.4,.15,.78),INK)
	for i in 8:
		_box(n,Vector3((i-3.5)*.70,3.635,-3.14),Vector3(.063,.044,.66),STEEL)
	_box(n,Vector3(0,.72,-3.43),Vector3(6.40,.50,.23),PANEL)

func _stations(n:Node3D) -> void:
	# Two linked instrument banks sit behind the interactive apron.
	for x in [0.,1.86]:
		_box(n,Vector3(x,.53,-2.01),Vector3(1.18,1.00,.62),INK)
		_box(n,Vector3(x,1.19,-1.78),Vector3(1.14,.61,.41),PANEL)
		_box(n,Vector3(x,1.56,-1.82),Vector3(1.23,.16,.47),STEEL)
		for i in 5:
			_box(n,Vector3(x+(i-2)*.154,.95-i*.022,-1.55),Vector3(.098,.040,.095),BOLT)
		Art._pipe(w,n,Vector3(x,.49,-1.91),Vector3(x,.09,-.86),.059,COPPER)
	Art._pipe(w,n,Vector3(0,1.36,-1.55),Vector3(1.84,1.36,-1.55),.04,COPPER)
	Art._pipe(w,n,Vector3(-2.57,.49,-2.54),Vector3(2.53,.49,-2.54),.068,COPPER)
	for x in [-2.32,-1.57,-.16,.60,1.57,2.32]:
		_cyl(n,Vector3(x,.49,-2.54),.10,.095,STEEL,8).rotation.z=PI*.5
	_box(n,Vector3(-2.40,.32,-1.80),Vector3(.78,.65,.76),PANEL)
	for i in 5:
		_box(n,Vector3(-2.40,.17+i*.10,-1.38),Vector3(.61,.041,.08),RIB)

func _mast(r) -> void:
	var static_base:=Node3D.new()
	var at:=Vector3(-1.22,2.99,-2.56)
	_cyl(static_base,Vector3(at.x,.17,at.z),.36,.33,INK)
	_cyl(static_base,Vector3(at.x,1.48,at.z),.087,2.68,STEEL)
	for h in [.66,1.36,2.25,2.75]:
		_cyl(static_base,Vector3(at.x,h,at.z),.14,.098,COPPER,10)
	for side in [-1,1]:
		Art._beam(w,static_base,Vector3(at.x,.91,at.z),Vector3(at.x+side*.46,.21,at.z+.16),.063,.073,RIB)
	Art._pipe(w,static_base,Vector3(at.x,1.33,at.z),Vector3(0,.44,-2.53),.046,COPPER)
	Art.batch(w,r.assembly,static_base,"WeatherMast",Vector3.ZERO)
	r.device.position=at
	var rotor:=Node3D.new()
	_cyl(rotor,Vector3.ZERO,.139,.24,INK,10)
	_cyl(rotor,Vector3(0,.14,0),.09,.10,COPPER,8)
	for i in 3:
		var branch:=Node3D.new()
		rotor.add_child(branch)
		branch.rotation.y=TAU*i/3.
		_box(branch,Vector3(.41,.084,0),Vector3(.77,.053,.058),COPPER)
		_cyl(branch,Vector3(.78,.096,.06),.182,.105,COPPER,10).rotation.x=.64
		_cyl(branch,Vector3(.78,.128,.097),.151,.029,PALE,10).rotation.x=.64
		_cyl(branch,Vector3(.78,.139,.109),.115,.026,INK,10).rotation.x=.64
	Art.batch(w,r.device,rotor,"WeatherRotorCups",Vector3.ZERO)

func _wind_sock(r) -> void:
	var post:=Node3D.new()
	_cyl(post,Vector3(2.47,1.72,-2.97),.062,2.16,STEEL,8)
	_cyl(post,Vector3(2.47,.72,-2.97),.13,.14,COPPER,8)
	Art._pipe(w,post,Vector3(2.47,2.71,-2.97),Vector3(2.15,2.71,-2.97),.038,INK)
	Art.batch(w,r.assembly,post,"WeatherWindsockPost",Vector3.ZERO)
	wind_sock=Node3D.new()
	wind_sock.name="WeatherSock"
	r.assembly.add_child(wind_sock)
	wind_sock.position=Vector3(2.13,2.67,-2.91)
	for i in 4:
		var fabric:=MeshInstance3D.new()
		var sleeve:=CylinderMesh.new()
		sleeve.top_radius=.202-.034*i
		sleeve.bottom_radius=.168-.034*i
		sleeve.height=.262
		sleeve.radial_segments=9
		sleeve.rings=0
		fabric.mesh=sleeve
		fabric.material_override=w._mat("#c45e44" if i%2==0 else PALE)
		wind_sock.add_child(fabric)
		fabric.position=Vector3(0,-.045*i,.128+i*.257)
		fabric.rotation.x=-PI*.5-.16

func sync(code:int,reduced:bool,dt:float) -> void:
	var calibrated:=S.digit(code,1)==1
	var level:=S.digit(code,2)
	if not reduced:
		elapsed=fposmod(elapsed+dt,TAU*4.)
	wind_sock.rotation=Vector3(-.14,0.,0.) if reduced else Vector3(-.14+.09*sin(elapsed*3.),.14*sin(elapsed*2.),.06*sin(elapsed*4.))
	meter.material_override=w._mat(SIGNAL if calibrated else INK,calibrated)
	for i in receivers.size():
		receivers[i].visible=i<level
	pulse.visible=calibrated and not reduced
	if pulse.visible:
		pulse.position=Vector3(.19+fposmod(elapsed*.71,1.)*1.48,1.372,-1.482)
