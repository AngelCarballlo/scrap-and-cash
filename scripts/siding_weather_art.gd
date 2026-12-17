extends RefCounted

const S := preload("res://scripts/siding.gd")
const Art := S.Art
const Layout := S.WeatherLayout
const RESCUE := "#dd5932"
const ICE_GLASS := "#b7d6df"
const SNOW := "#deebe9"
const GASKET := "#293541"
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
	for x in [-1.85,-.15]:
		w._contact(r.assembly,Vector3(x,.017,.66),Vector2(1.68,1.08))
	w._contact(r.assembly,Vector3(2.22,Layout.ROOF_Y+.017,-2.32),Vector2(1.45,.89))
	# The two cutaway layers follow the exterior weather cabin and right roof hatch.
	_box(n,Vector3(-.69,-.20,1.84),Vector3(4.44,.36,4.52),INK)
	_box(n,Vector3(1.99,-.20,3.54),Vector3(2.03,.36,1.00),INK)
	for j in 6:
		for i in 6:
			var x:float=-2.51+i*.71
			var z:float=.15+j*.69
			_box(n,Vector3(x,-.017,z),Vector3(.687,.064,.67),STEEL if (i+j)%3==0 else RIB)
	for z in [3.18,3.50,3.82]:
		_box(n,Vector3(2.21,-.013,z),Vector3(1.34,.066,.30),RIB)
	_box(n,Vector3(-2.86,.03,1.89),Vector3(.10,.12,4.11),SNOW)
	_box(n,Vector3(.60,.05,3.99),Vector3(4.56,.10,.10),INK)
	_stair(r.assembly)
	# Exact interaction origin and apron geometry used by the common deck.
	var apron:=Node3D.new()
	_box(apron,Vector3.ZERO,Vector3(1.86,.10,.74),"#293541")
	for i in 6:
		_box(apron,Vector3((i-2.5)*.28,.07,0),Vector3(.21,.045,.64),"#737e83")
	for side in [-1,1]:
		_box(apron,Vector3(side*.19,.103,0),Vector3(.46,.036,.105),S.PORCELAIN).rotation.y=side*.57
	w.register_interaction_mesh("siding_exit",Art.batch(w,r.assembly,apron,"Exit",Vector3(0,.04,4.03)))

func _stair(assembly_for_hatch:Node3D) -> void:
	var cx:=2.24
	var stair:=Node3D.new()
	for i in Layout.TREADS:
		var t:float=float(i+.5)/Layout.TREADS
		var z:=lerpf(Layout.FOOT,Layout.TOP,t)
		var y:=Layout.height(Vector2(cx,z))
		_box(stair,Vector3(cx,y-.075,z),Vector3(1.28,.15,.267),GASKET)
		_box(stair,Vector3(cx,y+.012,z+.11),Vector3(1.19,.028,.075),BOLT)
		for edge in [-1,1]:
			_box(stair,Vector3(cx+edge*.54,y+.026,z+.09),Vector3(.12,.026,.067),PALE)
	_box(stair,Vector3(cx,Layout.ROOF_Y-.12,-1.29),Vector3(1.42,.22,3.08),INK)
	for i in 8:
		_box(stair,Vector3(cx,Layout.ROOF_Y-.013,.12-i*.391),Vector3(1.36,.055,.374),STEEL if i%2==0 else RIB)
	_box(stair,Vector3(2.24,Layout.ROOF_Y+.073,.28),Vector3(1.36,.11,.14),PALE)
	for x in [1.58,2.91]:
		for z in [2.78,1.85,.94,.25,-.60,-1.78,-2.61]:
			if x<2. and z<-.30:
				continue # low roof-hatch trim, not a second furnace-like wall
			var h:=Layout.height(Vector2(cx,z))
			_box(stair,Vector3(x,h+.244,z),Vector3(.11,.50,.105),INK)
		var stop:=.24 if x<2. else -2.68
		Art._beam(w,stair,Vector3(x,.48,2.82),Vector3(x,Layout.ROOF_Y+.48,.24),.085,.085,PALE)
		if stop<.24:
			Art._beam(w,stair,Vector3(x,Layout.ROOF_Y+.48,.24),Vector3(x,Layout.ROOF_Y+.48,stop),.085,.085,PALE)
	_box(stair,Vector3(1.58,Layout.ROOF_Y+.12,-1.10),Vector3(.11,.30,2.76),RESCUE)
	_box(stair,Vector3(2.24,Layout.ROOF_Y+.27,-1.91),Vector3(1.25,.057,.085),PALE)
	for edge in [-1,1]:
		_box(stair,Vector3(cx+edge*.60,Layout.ROOF_Y+.12,-1.91),Vector3(.098,.30,.10),INK)
	# The lifted snow cap is the same rectangular raised hatch as on the façade.
	_box(stair,Vector3(1.56,Layout.ROOF_Y+.43,.10),Vector3(.09,.84,.83),GASKET)
	_box(stair,Vector3(1.50,Layout.ROOF_Y+.43,.10),Vector3(.042,.72,.69),SNOW)
	_box(stair,Vector3(1.60,Layout.ROOF_Y+.73,.29),Vector3(.13,.058,.112),COPPER)
	Art.batch(w,assembly_for_hatch,stair,"WeatherRoofHatch",Vector3.ZERO)

func pedestal(n:Node3D,at:Vector3,i:int) -> void:
	_box(n,Vector3(at.x,at.y-.68,at.z+.03),Vector3(1.32,.42,.90),INK)
	_box(n,Vector3(at.x,at.y-.41,at.z),Vector3(1.26,.50,1.04),PANEL)
	_box(n,Vector3(at.x,at.y-.05,at.z),Vector3(1.60,.14,1.20),INK)
	_box(n,Vector3(at.x,at.y-.18,at.z+.59),Vector3(1.33,.105,.076),RIB)
	for side in [-1,1]:
		_box(n,Vector3(at.x+side*.69,at.y-.09,at.z+.48),Vector3(.07,.10,.127),COPPER)
	if i<2:
		Art._pipe(w,n,Vector3(at.x,.43,at.z-.38),Vector3(at.x,.43,-.50),.055,COPPER if i==1 else BOLT)

func build(r) -> void:
	var structure:=Node3D.new()
	_panorama(structure)
	_stations(structure)
	Art.batch(w,r.assembly,structure,"ObservatoryStructure",Vector3.ZERO)
	_mast(r)
	_wind_sock(r)
	meter=_box(r.assembly,Vector3(-.15,1.42,-.19),Vector3(.46,.072,.062),INK)
	meter.name="WeatherInstrument"
	# The receiver's two indicator windows are stacked above the right rail,
	# outside the worker's silhouette and separate from the wind sock.
	var bracket:=Node3D.new()
	_box(bracket,Vector3(2.83,2.39,-2.21),Vector3(.085,1.38,.12),INK)
	_box(bracket,Vector3(2.83,2.95,-2.19),Vector3(.29,.68,.14),GASKET)
	for i in 2:
		_box(bracket,Vector3(2.83,2.75+i*.42,-2.105),Vector3(.23,.21,.027),BOLT)
	Art.batch(w,r.assembly,bracket,"ReceiverSignalBracket",Vector3.ZERO)
	for i in 2:
		var lens:=_box(r.assembly,Vector3(2.83,2.75+i*.42,-2.078),Vector3(.187,.154,.034),SIGNAL)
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
		var x:=lerpf(-2.78,1.40,float(i)/float(peaks.size()-1))
		var next:=lerpf(-2.78,1.40,float(i+1)/float(peaks.size()-1))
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
	# Rescue orange, zinc and four panes, including the amber pane on the outside.
	_box(n,Vector3(-.70,1.30,-1.14),Vector3(4.30,2.53,.20),RESCUE)
	_box(n,Vector3(-.70,1.53,-1.02),Vector3(4.09,1.63,.085),INK)
	_ridge(n,[1.70,1.94,1.62,2.12,1.69,1.93,1.51],-.947,"#61899f")
	for i in 4:
		var x:float=-2.23+i*1.03
		var tint:=ICE_GLASS if i!=2 else "#ffd680"
		var pane:=_box(n,Vector3(x,1.90,-.968),Vector3(.93,.73,.027),tint)
		pane.material_override=w._mat(tint,true)
		_box(n,Vector3(x,1.49,-.916),Vector3(.94,.11,.073),SNOW)
		_box(n,Vector3(x-.24,2.06,-.909),Vector3(.035,.237,.018),"#e7f2ef").rotation.z=.44
	for x in [-2.84,-1.75,-.72,.31,1.43]:
		_box(n,Vector3(x,1.85,-.854),Vector3(.086,.89,.147),INK)
	_box(n,Vector3(-.7,2.52,-1.035),Vector3(4.32,.16,.42),RESCUE)
	_box(n,Vector3(-.7,2.63,-1.035),Vector3(4.37,.10,.42),SNOW)
	_box(n,Vector3(-2.79,.65,-.27),Vector3(.16,1.29,1.74),RESCUE)
	_box(n,Vector3(-2.75,1.33,-.28),Vector3(.24,.09,1.8),SNOW)
	for z in [-.84,-.35,.17]:
		_box(n,Vector3(-2.68,.67,z),Vector3(.081,1.18,.075),BOLT)
	_box(n,Vector3(-.73,.63,-.69),Vector3(4.02,1.19,.55),INK)
	_box(n,Vector3(-.66,1.29,-.65),Vector3(4.14,.097,.63),PANEL)

func _stations(n:Node3D) -> void:
	for x in [-2.04,-1.66,-1.28,-.85,.26,.68,1.06]:
		_box(n,Vector3(x,.58,-.38),Vector3(.25,.68,.069),RIB)
		_box(n,Vector3(x,.71,-.333),Vector3(.128,.045,.045),BOLT)
	# Globe cage, route cards and a physical insulated conduit for the signal.
	_cyl(n,Vector3(-1.28,1.41,-.49),.17,.094,INK,10)
	_cyl(n,Vector3(-1.28,1.52,-.49),.136,.16,PALE,10).material_override=w._mat("#ffd594",true)
	for i in 4:
		var card:=_box(n,Vector3(.78+i*.097,1.367,-.33),Vector3(.08,.069,.29),PALE if i%2==0 else RESCUE)
		card.rotation.y=.27
	Art._pipe(w,n,Vector3(-.15,1.42,-.31),Vector3(1.43,1.42,-.31),.045,COPPER)
	Art._pipe(w,n,Vector3(1.43,1.42,-.31),Vector3(1.43,2.02,-1.85),.045,COPPER)
	Art._pipe(w,n,Vector3(1.43,2.02,-1.85),Vector3(2.23,2.22,-2.12),.045,COPPER)

func _mast(r) -> void:
	var static_base:=Node3D.new()
	var at:=Vector3(.72,3.56,-1.45)
	_cyl(static_base,Vector3(at.x,1.81,at.z),.28,.20,INK)
	_cyl(static_base,Vector3(at.x,2.63,at.z),.087,1.64,STEEL)
	for h in [1.89,2.17,2.49,3.08]:
		_cyl(static_base,Vector3(at.x,h,at.z),.14,.098,COPPER,10)
	for side in [-1,1]:
		Art._beam(w,static_base,Vector3(at.x,2.75,at.z),Vector3(at.x+side*.46,1.835,at.z+.16),.063,.073,RIB)
	Art._pipe(w,static_base,Vector3(at.x,2.03,at.z),Vector3(1.43,2.02,-1.85),.046,COPPER)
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
	# Keep the fabric above the antenna's sightline; its horizontal pull
	# matches the striped sock seen to the right of the exterior cup mast.
	_cyl(post,Vector3(1.58,2.52,-2.62),.058,1.63,STEEL,8)
	_cyl(post,Vector3(1.58,1.78,-2.62),.12,.14,COPPER,8)
	Art._pipe(w,post,Vector3(1.58,3.38,-2.62),Vector3(1.80,3.38,-2.62),.04,INK)
	Art.batch(w,r.assembly,post,"WeatherWindsockPost",Vector3.ZERO)
	wind_sock=Node3D.new()
	wind_sock.name="WeatherSock"
	r.assembly.add_child(wind_sock)
	wind_sock.position=Vector3(1.66,3.38,-2.59)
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
	wind_sock.rotation=Vector3(-.11,PI*.5,0.) if reduced else Vector3(-.11+.07*sin(elapsed*3.),PI*.5+.12*sin(elapsed*2.),.055*sin(elapsed*4.))
	meter.material_override=w._mat(SIGNAL if calibrated else INK,calibrated)
	for i in receivers.size():
		receivers[i].visible=i<level
	pulse.visible=calibrated and not reduced
	if pulse.visible:
		pulse.position=Vector3(-.05+fposmod(elapsed*.71,1.)*1.45,1.448,-.281)
