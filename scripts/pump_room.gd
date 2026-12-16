extends Node3D
## Section through the wharf. Geometry stays local; solids, save state and
## interaction rules live on the yard side. Only moving assemblies remain split.
const Pump := preload("res://scripts/pump_station.gd")
const INK := "#182a37"
const IRON := "#30485a"
const ZINC := "#88aba9"
const PAINT := "#2d827c"
const OXIDE := "#a5573c"
const BRASS := "#e59935"
const YELLOW := "#ffc750"
const IVORY := "#ffedc3"
const RED := "#ed4e29"
const WATER := preload("res://assets/parts/settling.gdshader")
var w
var parts := Node3D.new()
var water: Array[ShaderMaterial] = []
var fluids: Array[MeshInstance3D] = []
var rake: MeshInstance3D
var rubbish: MeshInstance3D
var overflow: MeshInstance3D
var float_ball: MeshInstance3D
var tube: MeshInstance3D
var handle: MeshInstance3D
var wheel: MeshInstance3D
var needle: MeshInstance3D
var lock_bar: MeshInstance3D
var spray: CPUParticles3D
var lamp: OmniLight3D
var clear_time := 2.
var stable_time := 2.
var time := 0.
var notch := 0.
var turn_preview := 0.
var last_stage := -1

func _box(x,y,z,sx,sy,sz,tint) -> MeshInstance3D:
	return w._box(parts,Vector3(x,y,z),Vector3(sx,sy,sz),tint)

func _can(x,y,z,r,h,tint,sides := 16) -> MeshInstance3D:
	return w._cyl(parts,Vector3(x,y,z),r,h,tint,sides)

func _rim(x,y,z,r,thick,tint) -> Node3D:
	w._torus(parts,Vector3(x,y,z),r-thick,r+thick,tint)
	return parts.get_child(-1)

func _span(a:Vector3,b:Vector3,r:float,tint:String) -> void:
	var stem: MeshInstance3D = w._cyl(parts,(a+b)*.5,r,a.distance_to(b),tint,10)
	stem.quaternion = Quaternion(Vector3.UP,a.direction_to(b))

func _bend(path:Array,r:float,tint:String) -> void:
	# Round plumbing elbows with a continuous radius instead of mitred boxes.
	var start:Vector3 = path[0]
	for i in range(1,path.size()-1):
		var center:Vector3 = path[i]
		var a:Vector3 = center.direction_to(path[i-1])
		var b:Vector3 = center.direction_to(path[i+1])
		var radius := minf(1.7*r,minf(center.distance_to(path[i-1]),center.distance_to(path[i+1]))*.46)
		var arc := center+(a+b)*radius
		for j in 5:
			var end := arc-(a*sin(j*PI/8.)+b*cos(j*PI/8.))*radius
			_span(start,end,r,tint)
			start = end
	_span(start,path[-1],r,tint)

func _bake(id:String,at:=Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = id
	mesh.mesh = w.batches.bake(parts)
	parts.free()
	parts = Node3D.new()
	add_child(mesh)
	mesh.position = at
	return mesh

func _lamp(at:Vector3,color:String,energy:float,reach:float) -> OmniLight3D:
	var bulb := OmniLight3D.new()
	add_child(bulb)
	bulb.position = at
	bulb.omni_range = reach
	bulb.light_color = Color(color)
	bulb.light_energy = energy
	bulb.omni_attenuation = 1.32
	return bulb

func _light(at:Vector3,dims:Vector3,tint:String) -> MeshInstance3D:
	var strip: MeshInstance3D = w._box(self,at,dims,tint)
	strip.material_override = w._mat(tint,true)
	return strip

func _wet(mesh:MeshInstance3D,kind:int) -> MeshInstance3D:
	var liquid := ShaderMaterial.new()
	liquid.shader = WATER
	liquid.set_shader_parameter("surface",kind)
	water.append(liquid)
	mesh.material_override = liquid
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func _rail(a:Vector3,b:Vector3,n:int,h:float) -> void:
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		_span(p,p+Vector3.UP*h,.044,BRASS)
		_span(p,p+Vector3.UP*.15,.073,IRON)
	_span(a+Vector3.UP*h,b+Vector3.UP*h,.055,YELLOW)
	_span(a+Vector3.UP*h*.48,b+Vector3.UP*h*.48,.028,BRASS)

func _shell() -> void:
	# Cantilevered wings with an open drain between them. The dark blue
	# receiving channel continues through the sea-facing discharge window.
	_wet(w._box(self,Vector3(0,-1.,0),Vector3(56,.05,46),INK),0)
	_box(0,1.38,-3.35,12.84,5.25,.32,INK)
	for side in [-1,1]:
		var x:float = side*3.7
		_box(x,-.45,.02,5.54,.8,6.6,IRON)
		_box(x,-.42,3.32,5.52,.42,.18,INK)
		_box(x,-.12,3.36,5.62,.12,.19,ZINC)
		_box(x,1.97,-3.14,5.48,3.98,.14,"#306065")
		for i in 12:
			var col:float = x+(i-5.5)*.44
			_box(col,1.94,-3.,.065,3.81,.12,IRON)
			var stain := .16+.26*(1.+sin(i*4.86+side))
			_box(col+.14,3.7-stain*.5,-3.062,.17,stain,.02,"#664839")
		for level in [.13,1.03,3.91]:
			_box(x,level,-3.01,5.59,.18,.27,INK)
			_box(x,level+.08,-2.91,5.57,.055,.15,OXIDE)
		# Laid from opposite ends: no four panel corners meet at the seam.
		for i in 4:
			var z:float = -.69+i*1.13
			var seam:float = x+side*(.57 if i%2 else -.45)
			for edge:float in [x-2.755,x+2.755]:
				_box((edge+seam)*.5,-.05,z,absf(edge-seam)-.021,.104,1.105,["#5d7878","#607d7e","#587679"][i%3])
				for k in [-1,1]:
					_can(seam+.095*signf(edge-seam),.007,z+.42*k,.034,.014,INK,6)
		_box(x,.007,2.87,5.52,.055,.80,IRON)
		_box(x,.032,2.81,5.54,.015,.47,INK)
		for i in 41:
			_box(x-2.67+.134*i,.045,2.81,.061,.041,.44,ZINC)
		_box(x,.038,2.54,5.54,.024,.044,BRASS)
		_box(x,-.06,-2.22,5.45,.13,1.88,IRON)
		var outside:float = side*6.28
		_box(outside,1.6,-2.2,.32,3.38,2.08,IRON)
		_box(outside,.31,.89,.26,.61,4.42,INK)
		_box(outside,.61,.89,.27,.12,4.42,PAINT)
		_rail(Vector3(outside,.61,-1.3),Vector3(outside,.61,3.1),4,.5)
		for post:float in [outside,side*.9]:
			_box(post,1.92,-2.90,.26,4.14,.36,INK)
			_box(post,1.98,-2.73,.11,3.89,.04,BRASS)
			for height in [.55,3.69]:
				_box(post,height,-2.91,.37,.31,.46,IRON)
		# A cap protects the back wall. Short legs and hanging supply pipes
		# break the cutaway silhouette without introducing tall near walls.
		_box(x,4.05,-3.23,5.75,.144,.49,IRON)
		_box(x,4.11,-3.14,5.72,.068,.12,ZINC)
		_box(side*6.28,3.37,-2.16,.41,.13,2.35,PAINT)
		_box(side*6.28,1.88,-1.13,.37,3.04,.24,INK)
		_box(side*6.28,2.34,-.99,.16,1.89,.063,OXIDE)
		_bend([Vector3(side*6.38,-1.1,2.66),Vector3(side*6.38,.13,2.66),
			Vector3(side*6.38,.13,-1.91)],.118,OXIDE)
		for sz in [-.62,1.,2.34]:
			_can(side*6.38,.14,sz,.147,.13,BRASS,8).rotation.x=PI/2.
		for support in [1.32,5.84]:
			_box(side*support,-.54,3.27,.26,.95,.42,INK)
			_box(side*support,-.31,3.27,.35,.17,.54,BRASS)
		for stripe in range(3):
			_box(side*(5.6-.21*stripe),.019,.92+side*.22,.109,.024,.52,BRASS).rotation.y=-.44
		_box(side*5.45,.02,1.74,.96,.027,.039,ZINC)
		# Pendant inspection lamps and sagging textile power leads.
		var hook:float = side*4.18
		_can(hook,3.88,-1.94,.035,.67,INK)
		_span(Vector3(hook,4.1,-3.26),Vector3(hook,4.1,-1.94),.063,IRON)
		for layer in [[3.71,.13,.23,INK],[3.58,.22,.115,BRASS],[3.5,.32,.11,RED],[3.41,.4,.07,INK]]:
			_can(hook,layer[0],-1.94,layer[1],layer[2],layer[3])
		var glass := _light(Vector3(hook,3.255,-1.94),Vector3(.42,.28,.42),"#fff5b9")
		glass.rotation.y=.78
		_lamp(Vector3(hook,2.96,-1.3),"#ffb255",3.3,5.09)
		for k in 2:
			var prev := Vector3(hook,4.14,-2.22)
			for i in range(1,13):
				var t := i/12.
				var q := Vector3(lerpf(hook,side*.91,t),4.09-(.44+.24*k)*sin(PI*t),-2.22-.39*t)
				_span(prev,q,.029 if k==0 else .024,INK if k==0 else OXIDE)
				prev = q
		# Reflection of the rust streak by the hatch, along the wet boot path.
		for i in 13:
			var p := _can(x+.98*cos(4.24*i),.011,.36+.14*i,.12+.07*sin(i),.01,"#425f5d",7)
			p.scale.z = .33
			p.rotation.y = side*.34
		_box(side*1.06,-.27,1.42,.19,.53,3.18,PAINT)
		_box(side*1.06,.02,.0,.22,.17,.67,BRASS)
		_box(side*1.06,.02,2.8,.22,.17,.85,BRASS)
	# Riveted bridge, visible water down through the bars, open at both ends.
	for z in [.26,2.66]:
		_box(0,-.08,z,2.1,.22,.18,IRON)
		_rail(Vector3(-1.,0,z),Vector3(1.,0,z),2,.73 if z<1. else .46)
	for i in 19:
		_box(-.95+i*.106,-.011,1.46,.06,.065,2.29,ZINC)
	for z in [.5,.94,1.95,2.42]:
		_box(0,-.055,z,2.,.09,.07,INK)
	for z in [.88,2.07]:
		_box(0,.026,z,2.24,.037,.13,BRASS)
	# Broad mullioned skylight in the narrow central wall.
	_box(0,2.45,-3.12,1.77,3.08,.22,IRON)
	_light(Vector3(0,2.52,-2.96),Vector3(1.5,2.6,.12),"#83cbd5")
	for i in range(-1,2):
		_box(i*.37,2.5,-2.85,.055,2.65,.09,INK)
	for y in [1.32,2.62,3.74]:
		_box(0,y,-2.85,1.62,.082,.08,INK)
	for level in [1.41,3.16]:
		_box(0,level,-2.855,1.62,.044,.08,PAINT)
	for i in 11:
		_box(-.6+i*.12,.72,-3.138,.061,.9,.09,IRON)
	_box(0,1.1,-2.85,1.62,.082,.08,INK)
	_bake("ChannelAndWalk")
	_lamp(Vector3(0.,2.8,-1.2),"#6dcfff",1.94,5.8)
	for side in [-1,1]:
		w._contact(self,Vector3(3.49*side,.0,-.32),Vector2(7.7,3.17))

func _exit() -> void:
	# Folded grating at the cutaway. The chevrons echo the cabin's threshold.
	for x in [2.12,4.28]:
		_box(x,.26,3.25,.2,.6,.35,IRON)
		_box(x,.53,3.25,.24,.14,.35,YELLOW)
		_light(Vector3(x,.66,3.25),Vector3(.14,.13,.21),"#75ffe0")
	for a in [1.15,4.31]:
		_rail(Vector3(a,0.,3.2),Vector3(2.07 if a<2. else 6.18,0.,3.2),2,.47)
	_box(3.2,-.18,3.38,2.07,.32,1.56,INK)
	for i in 5:
		_box(3.2,-.22-i*.17,3.84+i*.27,1.92,.1,.26,IRON)
		_box(3.2,-.17-i*.17,3.95+i*.27,1.93,.032,.06,BRASS)
	_bake("Stairs")
	_box(0.,0.,0.,1.93,.06,1.23,PAINT)
	for x in [-.84,.84]:
		_box(x,.04,0.,.11,.03,1.21,YELLOW)
	for z in [-.23,.12]:
		for s in [-1,1]:
			_box(s*.23,.05,z,.57,.042,.113,IVORY).rotation.y=s*.52
	w.register_interaction_mesh("pump_exit",_bake("DoorSill",Vector3(3.2,.075,3.26)))

func _outfall() -> void:
	var x := -3.15
	for s in [-1,1]:
		_rail(Vector3(x+s*1.12,0.,3.17),Vector3(-1.17 if s>0 else -6.21,0.,3.17),2,.54)
		_box(x+s*1.05,.18,3.27,.14,.45,.43,IRON)
		_box(x+s*1.05,.38,3.27,.18,.091,.48,YELLOW)
	_box(x,.056,3.26,2.08,.13,.38,INK)
	_box(x,-.41,3.75,1.92,.12,1.19,IRON)
	for i in 8:
		_box(x-.81+i*.23,-.27,3.73,.082,.33,1.05,ZINC)
	for s in [-1,1]:
		_box(x+s*.97,-.33,3.75,.11,.44,1.2,OXIDE)
	_bake("Spillway")
	_wet(w._box(self,Vector3(x,-.22,3.76),Vector3(1.76,.08,1.05),INK),2)
	_wet(w._box(self,Vector3(x,-.59,4.26),Vector3(1.77,.84,.12),PAINT),2)

func _strainer() -> void:
	const X := 3.04
	const Z := -1.45
	# Lower half of the settling well visible on the roof. Drain emergency
	# overflow down its right cheek, separate from the basket's tipping tray.
	for layer in [[.08,1.48,.19,INK],[.22,1.39,.18,OXIDE],[.66,1.32,.81,PAINT],
			[.61,1.339,.12,IVORY],[1.04,1.43,.12,IRON],[1.15,1.36,.1,BRASS]]:
		_can(X,layer[0],Z,layer[1],layer[2],layer[3],28)
	_rim(X,1.22,Z,1.33,.066,YELLOW)
	for i in 16:
		var a := i*TAU/16.
		_can(X+1.29*cos(a),1.25,Z+1.29*sin(a),.046,.045,INK,6)
		if i%2==0:
			_box(X+1.33*cos(a),.65,Z+1.33*sin(a),.075,.73,.11,IRON).rotation.y=-a
	for a in [.42,1.26]:
		_can(X+1.32*cos(a),1.45,Z+1.32*sin(a),.035,.52,BRASS,8)
		_can(X+1.32*cos(a),1.706,Z+1.32*sin(a),.055,.084,ZINC,8)
	for i in 4:
		var a:=i*.21+.42
		_span(Vector3(X+1.32*cos(a),1.69,Z+1.32*sin(a)),Vector3(X+1.32*cos(a+.21),1.69,Z+1.32*sin(a+.21)),.038,YELLOW)
	for x in [2.12,3.98]:
		_box(x,1.93,Z-.26,.14,1.53,.21,IRON)
		_box(x,1.97,Z-.13,.059,1.52,.04,ZINC)
		_can(x,2.52,Z-.26,.17,.15,RED).rotation.x=PI/2.
	_box(X,2.74,Z-.26,2.22,.19,.28,BRASS)
	for i in 7:
		_box(X-.86+i*.28,2.74,Z-.11,.118,.217,.022,INK).rotation.z=-.49
	_box(X,3.02,Z-.29,.86,.37,.31,INK)
	_can(X,3.02,Z-.21,.19,1.1,PAINT).rotation.z=PI/2.
	for s in [-1,1]:
		_can(X+.5*s,3.02,Z-.19,.236,.09,BRASS).rotation.z=PI/2.
	# Filled wire chute. The rusted panels and empty tray sit under the path
	# of the debris, not on the player's route.
	for x in [4.6,5.75]:
		for z in [-2.08,-.52]:
			_can(x,.26,z,.085,.54,IRON,8)
	_box(5.17,.54,-1.3,1.4,.15,1.88,INK)
	for i in 8:
		_box(4.63+.156*i,.66,-1.32,.08,.08,1.77,ZINC)
	for x in [4.5,5.86]:
		_box(x,.79,-1.31,.1,.51,1.96,OXIDE)
		_box(x,1.06,-1.31,.124,.08,1.98,BRASS)
	for z in [-2.21,-.37]:
		_box(5.18,.79,z,1.44,.51,.1,IRON)
		_box(5.18,1.06,z,1.47,.07,.111,ZINC)
	for x in [5.,5.17,5.34]:
		_box(x,.83,-.299,.065,.31,.035,YELLOW).rotation.z=-.39
	_bend([Vector3(5.62,4.14,-2.62),Vector3(5.62,2.17,-2.62),
			Vector3(3.13,2.17,-2.62),Vector3(3.13,1.38,-2.62)],.22,PAINT)
	for x in [3.7,4.89]:
		_can(x,2.17,-2.62,.29,.145,OXIDE).rotation.z=PI/2.
	# Cadmium-plated control linkage and float guide.
	_box(2.56,.64,-.002,.96,1.12,.22,INK)
	for x in [2.24,2.87]:
		_box(x,.79,.112,.112,.85,.132,ZINC)
	for x in [1.66,1.88]:
		_can(x,1.15,-1.01,.04,1.78,ZINC,8)
	for h in [.37,1.96]:
		_can(1.77,h,-1.01,.22,.11,IRON)
	_bake("Strainer")
	_wet(w._cyl(self,Vector3(X,1.193,Z),1.24,.048,INK,24),1)
	float_ball = w._cyl(self,Vector3(1.77,.5,-1.01),.191,.32,RED,12)
	# Lift carriage and comb. Each moving assembly is one draw.
	for s in [-1,1]:
		_box(s*.82,.05,0,.117,.185,1.13,BRASS)
		_can(s*.82,.21,-.29,.132,.24,RED).rotation.z=PI/2.
	for i in 10:
		_box(-.73+i*.16,.01,0,.078,.09,1.05,ZINC)
		_box(-.73+i*.16,.121,.46,.078,.24,.082,ZINC)
	_box(0.,.04,.55,1.79,.15,.09,IRON)
	rake = _bake("Comb",Vector3(X,1.24,Z+.11))
	# Jam of a tyre, bent copper hose, bottles, tin and a broken propeller.
	_rim(-.33,.18,.04,.32,.115,INK).rotation.z=.34
	_rim(-.33,.215,.04,.21,.066,OXIDE).rotation.z=.34
	_can(.24,.22,.06,.24,.52,RED,10).rotation.z=-.58
	_can(.393,.45,.06,.242,.051,IVORY,10).rotation.z=-.58
	_can(.403,.472,.06,.18,.052,IRON,10).rotation.z=-.58
	_can(.03,.33,.31,.121,.49,"#1da5a2",9).rotation.z=1.28
	_can(-.25,.408,.31,.066,.15,BRASS,8).rotation.z=1.28
	_bend([Vector3(.58,.12,-.14),Vector3(.58,.57,-.14),Vector3(-.84,.57,-.14),
			Vector3(-.84,.22,-.14)],.072,OXIDE)
	for i in 7:
		_box(.62*cos(i*3.4),.185,.37*sin(i*2.7),.12,.34,.06,"#93a939").rotation.z=sin(i*4.6)
	rubbish = _bake("Flotsam",rake.position)
	var sluice := _wet(w._box(self,Vector3(3.89,.63,-.31),Vector3(.49,1.22,.123),PAINT),2)
	sluice.rotation.y=.62
	overflow = sluice
	spray = w.district_effects.particles(self,Vector3(3.92,.1,-.28),"#c9dd83",Vector3(.073,.073,.073),1.7,16)
	spray.lifetime = .39
	spray.direction = Vector3(.3,1.,.26)
	spray.spread = 36.

	for s in [-1,1]:
		_box(.315*s,-.165,0,.12,.43,.143,RED)
		_box(.105*s,.312,-.033,.32,.081,.081,IVORY).rotation.z=s*-.56
	_can(0.,0.,0.,.123,.97,YELLOW).rotation.z=PI/2.
	_can(0.,0.,0.,.134,.55,RED).rotation.z=PI/2.
	handle = _bake("LiftHandle",Vector3(2.56,.92,.238))
	w.register_interaction_mesh("pump_rake",handle)

func _regulator() -> void:
	# Two different pressure vessels match the paired tanks on the western roof.
	for i in 2:
		var x := -4.92+i*3.06
		var h := 2.71-.31*i
		_can(x,.12,-1.67,.77,.24,INK,24)
		_can(x,.34+h*.5,-1.67,.68,h,PAINT,24)
		for y in [.29,h+.26]:
			_can(x,y,-1.67,.748,.17,IRON,24)
			_rim(x,y+.075,-1.67,.72,.041,BRASS)
		for y in [.62,h-.02]:
			_can(x,y,-1.67,.688,.102,IVORY,24)
		_can(x,h+.46,-1.67,.54,.24,ZINC)
		_can(x,h+.65,-1.67,.28,.16,OXIDE)
		_bend([Vector3(x,h+.65,-1.67),Vector3(x,3.74,-1.67),
			Vector3(-3.33,3.74,-1.67),Vector3(-3.33,3.12,-1.67)],.124,BRASS)
		_box(x,1.53,-1.028,.621,1.91,.198,IRON)
		_box(x,1.53,-.911,.47,1.78,.09,INK)
		for s in [-1,1]:
			_box(x+.273*s,1.53,-.877,.035,1.853,.11,ZINC)
		for k in 9:
			_box(x-.202, .763+.192*k,-.821,.15 if k%4==0 else .094,.037,.052,IVORY)
		fluids.append(_light(Vector3(x,.79,-.826),Vector3(.283,1.,.047),"#77ffdd"))
		_bend([Vector3(x,.3,-1.67),Vector3(x,.3,-.51),Vector3(-3.34,.3,-.51)],
				.15,OXIDE)
	for side in [-1,1]:
		var sx:float = -3.36+.922*side
		_can(sx,.97,-1.13,.139,1.83,BRASS)
		for sy in [.32,1.78]:
			_can(sx,sy,-1.13,.21,.115,IRON)
	_box(-3.36,.43,-1.35,1.66,.814,1.52,INK)
	_box(-3.36,.81,-1.35,1.78,.165,1.58,BRASS)
	_can(-3.36,1.19,-1.07,.58,1.25,PAINT).rotation.x=PI/2.
	_can(-3.36,1.19,-.562,.61,.112,IRON).rotation.x=PI/2.
	_can(-3.36,1.19,-.329,.156,.54,ZINC).rotation.x=PI/2.
	for i in 10:
		_can(-3.36+.493*cos(i*PI*.2),1.19+.493*sin(i*PI*.2),-.473,.063,.071,BRASS,6).rotation.x=PI/2.
	_bake("Vessels")
	# The needle, coloured marks and lock share a physical detent.
	var dial := Node3D.new()
	add_child(dial)
	dial.position=Vector3(-3.36,2.32,-1.35)
	dial.rotation.x=-.57
	for ring in [[0.,1.02,.41,INK],[.226,.93,.12,BRASS],[.307,.817,.08,IVORY]]:
		_can(0.,0.,ring[0],ring[1],ring[2],ring[3],36).rotation.x=PI/2.
	_rim(0.,0.,.334,.854,.045,YELLOW).rotation.x=PI/2.
	for i in 21:
		var a := -1.84+i*.184
		var color := IRON
		if i<4 or i>17:
			color = RED
		if i>=12 and i<=15:
			color = "#008270"
		_box(.636*sin(a),.636*cos(a),.354,.114 if i in range(12,16) else .045,.235 if i%5==0 or color!=IRON else .131,.03,color).rotation.z=-a
	_can(0.,0.,.428,.108,.13,IRON).rotation.x=PI/2.
	_box(0.,-.376,.366,.54,.16,.03,INK)
	for i in 3:
		_box(-.16+i*.16,-.376,.39,.082,.08,.034,YELLOW if i==2 else IVORY)
	var face := _bake("Gauge")
	face.reparent(dial,false)
	_box(0.,.246,0.,.072,.821,.056,RED)
	needle = _bake("Needle",Vector3(0,0,.403))
	needle.reparent(dial,false)
	_rim(0.,0.,0.,.64,.096,RED).rotation.x=PI/2.
	for i in 3:
		_box(.0,.0,.0,.115,1.27,.1,RED).rotation.z=i*PI/3.
	_can(0.,0.,.0,.206,.183,IRON,12).rotation.x=PI/2.
	_can(0.,0.,.128,.128,.099,YELLOW,6).rotation.x=PI/2.
	_can(.0,.64,.094,.116,.21,BRASS,10).rotation.x=PI/2.
	_can(.0,.64,.224,.128,.124,IVORY,10).rotation.x=PI/2.
	wheel = _bake("Handwheel",Vector3(-3.36,1.16,-.086))
	wheel.rotation.x=-.49
	w.register_interaction_mesh("pump_wheel",wheel)
	lock_bar = w._box(self,Vector3(-2.51,1.56,-.1),Vector3(.17,.61,.21),YELLOW)

func _header() -> void:
	# Two bleeders drop from the inspection pipe into the sump. The visible
	# slug travels right to left when the comb clears, before any wheel turn.
	var y := 2.19
	var z := -1.73
	_span(Vector3(-1.32,y,z),Vector3(1.64,y,z),.209,INK)
	for x in [-1.17,-.72,.76,1.5]:
		_can(x,y,z,.342,.161,BRASS).rotation.z=PI/2.
		_can(x-.102,y,z,.317,.055,OXIDE).rotation.z=PI/2.
		_box(x,y+.23,z+.02,.05,.035,.28,IVORY)
	for x in [-.73,.79]:
		_can(x,.56,z,.097,3.01,PAINT)
		_can(x,.62,z,.141,.15,OXIDE)
		_rim(x,.724,z,.21,.045,BRASS)
	_box(.05,2.425,-1.62,2.53,.036,.034,ZINC)
	_box(.05,2.089,-1.511,2.55,.041,.034,IRON)
	for i in 3:
		for s in [-1,1]:
			_box(-.42+.414*i,1.493+.084*s,-1.82,.297,.081,.081,BRASS).rotation.z=.68*s
	_bake("Header")
	tube = _wet(w._cyl(self,Vector3(.1,y,z),.245,2.69,PAINT,24),3)
	tube.rotation.z = PI/2.
	lamp = _lamp(Vector3(-2.93,2.15,1.04),"#ffe399",1.28,5.8)

func build(scene) -> void:
	w = scene
	position = Pump.ORIGIN
	_shell()
	_exit()
	_outfall()
	_strainer()
	_regulator()
	_header()
	parts.free()
	_lamp(Vector3(3.12,3.66,3.2),"#fff0c8",1.71,5.6)
	_lamp(Vector3(.03,3.32,3.62),"#88c9ee",2.27,8.6)

func view(y,dt:float) -> void:
	if not visible:
		show()
		last_stage = -1
	w.sun.hide()
	w.env.background_color = Color("#14202e")
	w.env.ambient_light_color = Color("#abd2e3")
	w.env.ambient_light_energy = .54
	w.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var ratio:float = w.size.x/maxf(1.,w.size.y)
	w.cam.size = maxf(9.79,7.36/ratio)
	var span:float = w.cam.size*ratio
	var limit := maxf(0.,6.92-span*.5)
	var focus := Vector3(clampf(y.room_position.x*.87,-limit,limit),1.24,.08)
	var target := Pump.ORIGIN+focus
	w.cam.position = target+Vector3(1.11,9.89,12.16)
	w.cam.look_at(target,Vector3.UP)
	w.snap_camera_next = true
	_update(y,dt)

func _update(y,dt:float) -> void:
	var still:bool = y.reduced or y.fast_render
	if not still:
		time += dt
	if last_stage>=0 and y.pump_stage!=last_stage and not still:
		if y.pump_stage==1:
			clear_time = 0.
		elif y.pump_stage==2:
			stable_time = 0.
	elif last_stage<0 or still:
		clear_time = 2.
		stable_time = 2.
	var goal:float = 3. if y.pump_stage==2 else minf(3.,y.pump_notch+turn_preview)
	notch = goal if last_stage<0 or still else move_toward(notch,goal,dt*4.8)
	last_stage = y.pump_stage
	clear_time += dt
	stable_time += dt
	var open := smoothstep(.08,.72,clear_time) if last_stage>0 else 0.
	var steady := smoothstep(.08,1.02,stable_time) if last_stage==2 else 0.
	var fill := smoothstep(.54,1.46,clear_time) if last_stage>0 else 0.
	for mat in water:
		mat.set_shader_parameter("flow",time)
		mat.set_shader_parameter("clear_level",steady)
	var jam := (1.-open)*.051*pow(maxf(0.,sin(time*6.)),5.)
	handle.position.y=.92+.79*open+jam
	overflow.visible = open<.98
	overflow.scale.y = maxf(.01,1.-open)
	overflow.position.y = .63*overflow.scale.y
	spray.emitting = dt>0. and not still and overflow.visible
	spray.visible = spray.emitting
	float_ball.position.y = .5+1.22*open
	rake.position.y = 1.24+open*.836+jam
	rake.rotation.z = -open*.395
	var toss := smoothstep(.58,1.17,clear_time) if last_stage>0 else 0.
	rubbish.position = rake.position.lerp(Vector3(5.17,.713,-1.31),toss)
	rubbish.position.y += .61*sin(toss*PI)
	rubbish.rotation.z = -TAU*toss
	tube.scale.y=maxf(.001,fill)
	tube.position.x = .1+1.345*(1.-fill)
	for i in 2:
		var depth:float = lerpf(.106+fill*(1.51 if i==1 else .27),1.12,steady)
		fluids[i].scale.y = depth
		fluids[i].position.y = .695+.5*depth
	wheel.basis = Basis(Vector3.RIGHT,-.49)*Basis(Vector3.BACK,1.54-notch*1.14)
	needle.rotation.z = 1.566-.729*notch+.018*sin(time*15.)*fill*(1.-steady)
	lock_bar.position.y = 1.68-.45*steady
	lamp.light_color = Color("#ffd288").lerp(Color("#6dfff6"),steady)
