extends RefCounted

const P := preload("res://scripts/siding_faro_layout.gd")
const CREAM := "#dacbb7"
const BRICK := "#a54e42"
const IRON := "#344451"
const GUNMETAL := "#587477"
const BRASS := "#b0a269"
const FIR := "#7f674f"
const SEA := "#527d88"
const TOP := P.LANDING_Y
const Art := preload("res://scripts/workyard_art.gd")

static func build(w,base:Node3D,room:Node3D):
	var stair:=Node3D.new()
	var deck:=Node3D.new()
	_shaft(w,base,room)
	_receiver(w,room)
	var spacing:float=(P.STAIR_START-P.STAIR_TOP)/float(P.TREADS)
	for i in P.TREADS:
		var z:=P.STAIR_START-(i+.5)*spacing
		var y:=TOP*(i+.5)/float(P.TREADS)
		_box(w,stair,2.32,y-.071,z,.99,.142,spacing+.022,GUNMETAL if i%2 else IRON)
		_box(w,stair,2.32,y+.005,z+spacing*.45,1.012,.025,.048,BRASS)
		for edge in [2.01,2.63]:
			w._cyl(stair,Vector3(edge,y+.014,z),.027,.023,CREAM,6)
	for edge in [1.745,2.87]:
		for i in 7:
			var ratio:=i/6.
			var z:=lerpf(P.STAIR_START,P.STAIR_TOP,ratio)
			var y:=TOP*ratio
			_box(w,stair,edge,y+.39,z,.069,.78,.073,IRON)
			_box(w,stair,edge,y+.756,z,.083,.045,.080,BRASS)
		for h in [.36,.78]:
			Art._pipe(w,stair,Vector3(edge,h,P.STAIR_START),Vector3(edge,TOP+h,P.STAIR_TOP),.038 if h>.5 else .026,BRASS if h>.5 else IRON)
	for i in 4:
		var z:=P.STAIR_START-(i+1)*.92
		var y:=TOP*(i+1)*.92/(P.STAIR_START-P.STAIR_TOP)
		Art._beam(w,stair,Vector3(2.84,.04,z+.39),Vector3(2.84,y,z),.09,.088,IRON)
	# Behind the steel stairs read the same striped taper as the facade,
	# with the working side left open in cutaway so the player stays visible.
	for course in 4:
		var setback:=course*.072
		var yy:=.56+course*.82
		_box(w,stair,2.955+setback,yy,-.38,.22,.825,2.96-setback,CREAM if course%2 else BRICK)
		_box(w,stair,3.012+setback,yy+.402,-.32,.19,.031,3.06-setback,IRON)
		var z:float=-.65+course*.27
		_box(w,stair,2.804+setback,yy,z,.06,.36,.33,IRON)
		_box(w,stair,2.773+setback,yy+.019,z,.019,.24,.22,"#c29762")
	Art.batch(w,room,stair,"TowerStair",Vector3.ZERO)

	_box(w,deck,0.,TOP-.143,-2.84,5.74,.30,2.29,IRON)
	_box(w,deck,0.,TOP-.023,-2.84,5.67,.062,2.22,GUNMETAL)
	for i in 14:
		var x:float=(i-6.5)*.394
		_box(w,deck,x,TOP+.011,-2.84,.365,.015,2.11,FIR if i%3==0 else "#806f5d")
		for z in [-2.09,-3.68]:
			w._cyl(deck,Vector3(x,TOP+.021,z),.025,.016,IRON,6)
	# Three faces of the same faceted crown visible from outside. Angled
	# panes catch different water tones against the dark iron mullions.
	for i in 5:
		var offset:=i-2.
		var bay:=Node3D.new()
		deck.add_child(bay)
		bay.position=Vector3(offset*1.03,TOP,-4.+absf(offset)*absf(offset)*.086)
		bay.rotation.y=-offset*.17
		_box(w,bay,0.,.19,0.,1.02,.37,.13,BRICK)
		_box(w,bay,0.,.41,0.,1.00,.078,.195,CREAM)
		_box(w,bay,0.,1.16,-.075,.94,1.35,.043,"#456d82" if i<2 else SEA)
		_box(w,bay,0.,.80,-.048,.94,.60,.022,"#6b98a1" if i<2 else "#7e9c9b")
		_box(w,bay,0.,1.04,-.033,.94,.036,.023,"#b2b9a2")
		_box(w,bay,0.,.74,-.029,.94,.022,.023,"#acc3b9" if i%2==0 else "#93afa4")
		_box(w,bay,-.19,1.38,-.042,.28,.028,.022,"#94b8bf").rotation.z=.51
		_box(w,bay,-.23,1.31,-.041,.19,.018,.02,"#7da1a7").rotation.z=.51
		_box(w,bay,.47,1.13,.006,.097,1.46,.11,IRON)
		_box(w,bay,.41,1.13,.058,.025,1.39,.025,BRASS)
		_box(w,bay,0.,1.85,.004,1.04,.14,.24,IRON)
		_box(w,bay,0.,2.01,-.026,1.04,.19,.29,BRICK)
	for edge in [-1,1]:
		var x:float=edge*2.85
		for i in 4:
			_box(w,deck,x,TOP+.32,-3.9+.68*i,.069,.65,.065,IRON)
		_box(w,deck,x,TOP+.62,-2.89,.083,.051,2.17,BRASS)
		_box(w,deck,x,TOP+.30,-2.89,.045,.035,2.17,IRON)
	for i in 9:
		var x:float=-2.76+i*.56
		_box(w,deck,x,TOP+.24,-1.67,.063,.48,.071,IRON)
	_box(w,deck,-.51,TOP+.47,-1.67,4.57,.055,.083,BRASS)
	_box(w,deck,-.51,TOP+.20,-1.67,4.57,.035,.038,IRON)
	# Scuff plates, spare oil cans and a watch cup. All off the player path.
	for edge in [-1,1]:
		for i in 3:
			w._cyl(deck,Vector3(edge*(2.37+i*.15),TOP+.105,-3.69),.065+.012*i,.17+(-1+i)*.047,BRASS if i==0 else IRON,9)
	_box(w,deck,-2.52,TOP+.048,-3.48,.49,.09,.43,IRON)
	_box(w,deck,-2.49,TOP+.102,-3.47,.38,.034,.31,CREAM)
	for i in 4:
		_box(w,deck,-2.61+i*.078,TOP+.128,-3.47,.030,.017,.24,BRICK)
	Art.batch(w,room,deck,"LanternGallery",Vector3.ZERO)
	# Keeper annex: practical shelving and limewash match the left service wing.
	_box(w,base,-2.95,.66,1.95,.21,1.31,2.15,CREAM)
	_box(w,base,-2.944,1.29,1.95,.26,.092,2.24,BRICK)
	_box(w,base,-3.01,.37,2.50,.28,.69,.79,FIR)
	_box(w,base,-3.01,.73,2.50,.43,.075,.94,BRASS)
	_box(w,base,-3.01,.25,1.39,.30,.15,.57,GUNMETAL)
	for j in 3:
		w._cyl(base,Vector3(-3.01,.79+j*.018,2.31+j*.195),.063,.092+j*.033,BRASS if j==0 else BRICK,9)
	# The annex belongs to the keeper: a folded coast chart, oil measure
	# and a brass porthole, not another modular control station.
	var porthole:Vector3=Vector3(-2.01,1.54,.407)
	w._cyl(base,porthole,.303,.10,IRON,14).rotation.x=PI*.5
	w._cyl(base,porthole+Vector3.BACK*.057,.251,.041,BRASS,16).rotation.x=PI*.5
	w._cyl(base,porthole+Vector3.BACK*.083,.216,.020,"#92a999",16).rotation.x=PI*.5
	_box(w,base,porthole.x,porthole.y-.047,porthole.z+.097,.41,.035,.014,"#c0caae")
	for edge in [-1,1]:
		_box(w,base,porthole.x,porthole.y+edge*.13,porthole.z+.083,.446,.013,.028,IRON)
	_box(w,base,-2.14,.36,1.029,.90,.70,.48,FIR)
	_box(w,base,-2.14,.74,1.029,1.02,.097,.58,IRON)
	_box(w,base,-2.20,.801,1.051,.66,.019,.36,"#bbad88").rotation.y=.14
	for i in 4:
		_box(w,base,-2.30+i*.088,.813,1.047+.056*sin(i*1.5),.107,.011,.035,"#7a8e7c").rotation.y=.17+i*.27
	w._cyl(base,Vector3(-1.741,.862,.974),.077,.129,BRASS,10)
	_box(w,base,-2.016,.86,1.257,.36,.073,.15,"#916e4b").rotation.y=-.12
	_ambient(room)

static func _shaft(w,base:Node3D,room:Node3D) -> void:
	# The front is sectioned away. The real striped taper and ground
	# foundation remain behind the climb; no invisible wall is added.
	_box(w,base,0.,-.16,-1.34,5.63,.32,3.54,IRON)
	_box(w,base,-.12,.025,-1.70,5.46,.050,2.91,"#50636a")
	for x in [-2.57,2.57]:
		_box(w,base,x,.10,-2.62,.49,.20,1.31,GUNMETAL)
		_box(w,base,x,.23,-2.72,.39,.09,1.08,IRON)
	var wall:=SurfaceTool.new()
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers:=[.015,.25,1.03,1.79,2.58,3.37,3.74]
	var tone:=["#667c81",CREAM,BRICK,CREAM,BRICK,"#576467"]
	for i in 9:
		var from:=PI+i*PI/9.
		var to:=PI+(i+1)*PI/9.
		for j in tone.size():
			var lower:float=tiers[j]
			var upper:float=tiers[j+1]
			var tint:=Color(tone[j]).darkened(.065+.10*absf(float(i)-4.)/4.)
			var lip:=tint.darkened(.24)
			_shell_band(wall,from,to,lower,upper-.027,tint)
			_shell_band(wall,from,to,upper-.027,upper,lip)
	wall.generate_normals()
	var backing:=MeshInstance3D.new()
	backing.name="FaroTowerShaft"
	backing.mesh=wall.commit()
	backing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	backing.material_override=mat
	room.add_child(backing)
	# The east brace stays outside the stair; the annex side of the
	# removed front wall shows a continuous cut masonry abutment.
	var toe:=Vector3(2.52,.04,-2.54)
	var head:=Vector3(1.94,TOP-.11,-2.89)
	Art._beam(w,base,toe,head,.123,.14,IRON)
	Art._beam(w,base,toe+Vector3.BACK*.093,head+Vector3.BACK*.093,.039,.079,BRASS)
	_box(w,base,toe.x,.13,toe.z,.29,.26,.41,GUNMETAL)

	var keeper_foot:=Vector3(-2.41,.054,.352)
	var gallery_sill:=Vector3(-2.063,TOP-.092,-2.507)
	var courses:=[0.,.20,.42,.64,.84,1.]
	var paint:=["#617077","#9d9787","#854a42","#a19a88","#7c4942"]
	for i in paint.size():
		var start:=keeper_foot.lerp(gallery_sill,courses[i])
		var finish:=keeper_foot.lerp(gallery_sill,courses[i+1])
		var breadth:=lerpf(.523,.367,courses[i+1])
		Art._beam(w,base,start,finish,breadth,.374,paint[i])
		var joint:=finish.lerp(start,.044)
		Art._beam(w,base,joint,finish,breadth+.017,.388,"#55585a")
	_box(w,base,keeper_foot.x,.091,.389,.672,.181,.513,IRON)
	_box(w,base,keeper_foot.x,.196,.388,.573,.072,.448,GUNMETAL)
	_box(w,base,gallery_sill.x,TOP-.179,gallery_sill.z,.564,.199,.64,IRON)
	Art._pipe(w,base,keeper_foot+Vector3(.191,.20,-.111),gallery_sill+Vector3(.13,-.086,-.111),.046,"#79684c")

static func _shell_band(surface:SurfaceTool,a:float,b:float,y0:float,y1:float,tone:Color) -> void:
	for corner in [Vector2(a,y0),Vector2(b,y0),Vector2(b,y1),Vector2(a,y0),Vector2(b,y1),Vector2(a,y1)]:
		var y:float=corner.y
		var taper:=y/TOP
		var x:=cos(corner.x)*lerpf(2.74,2.13,taper)
		var z:=-2.54+sin(corner.x)*lerpf(1.46,1.12,taper)
		surface.set_color(tone)
		surface.add_vertex(Vector3(x,y,z))

static func _receiver(w,room:Node3D) -> void:
	var unit:=Node3D.new()
	var face:=P.SIGHT_FACE
	_box(w,unit,0.,.10,.546,2.48,.20,.30,IRON)
	_box(w,unit,0.,.94,.459,2.43,1.74,.32,GUNMETAL)
	_box(w,unit,0.,face.y,.63,2.31,.80,.095,IRON)
	_box(w,unit,0.,1.66,.61,1.22,.56,.11,IRON)
	_box(w,unit,0.,1.92,.563,1.24,.073,.30,BRASS)
	for side in [-1,1]:
		_box(w,unit,side*1.15,.84,.64,.082,1.56,.084,BRASS)
		_box(w,unit,side*.19,face.y,.683,.10,.26,.033,CREAM)
		_box(w,unit,0.,face.y+side*.19,.683,.26,.10,.033,CREAM)
		_box(w,unit,side*.95,.263,.645,.14,.31,.16,IRON)
		for iy in [.151,.441,1.416]:
			w._cyl(unit,Vector3(side*1.15,iy,.695),.026,.028,CREAM,6).rotation.x=PI*.5
	var signal_face:=P.SIGNAL_FACE
	w._cyl(unit,signal_face-Vector3.BACK*.048,.199,.067,BRASS,16).rotation.x=PI*.5
	w._cyl(unit,signal_face-Vector3.BACK*.012,.141,.032,"#4c6870",16).rotation.x=PI*.5
	Art._pipe(w,unit,Vector3(1.18,.19,.56),Vector3(1.47,.19,.56),.058,BRASS)
	Art._pipe(w,unit,Vector3(1.47,.19,.56),Vector3(1.47,.19,.29),.058,BRASS)
	Art.batch(w,room,unit,"FaroOpticalReceiver",Vector3.ZERO)

static func _ambient(room:Node3D) -> void:
	# One vertex-gradient decal. A grounded foot falls off to clear; no
	# extra light pass, texture file, animation or dynamic cast shadow.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soot:=Color(.033,.050,.067,.37)
	var cold:=Color(.084,.18,.24,.14)
	var warmth:=Color(.74,.477,.194,.13)
	for i in P.TREADS:
		var fraction:float=(i+.5)/float(P.TREADS)
		var z:float=lerpf(P.STAIR_START,P.STAIR_TOP,fraction)
		var y:float=TOP*fraction+.019
		for x in [1.874,2.767]:
			_patch(surface,Vector3(x,y,z),Vector2(.115,.115),soot)
		_patch(surface,Vector3(2.30,y,z),Vector2(.319,.109),cold.lerp(warmth,fraction))
	_patch(surface,Vector3(0.,TOP+.033,-3.18),Vector2(1.15,.85),soot)
	_patch(surface,Vector3(-1.23,TOP+.029,-3.56),Vector2(1.17,.54),cold)
	_patch(surface,Vector3(1.11,TOP+.030,-3.39),Vector2(1.26,.68),warmth)
	_patch(surface,Vector3(-2.22,.026,1.12),Vector2(.65,.56),soot)
	_patch(surface,Vector3(-2.15,.027,2.43),Vector2(.69,.75),warmth)
	_patch(surface,Vector3(1.61,.028,2.89),Vector2(.34,.59),soot)
	_patch(surface,Vector3(.08,.034,.764),Vector2(1.26,.36),soot)
	for side in [-1,1]:
		_patch(surface,Vector3(side*2.4,.059,-2.60),Vector2(.35,.47),soot)
	var overlay:=MeshInstance3D.new()
	overlay.name="FaroAmbientContacts"
	overlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.mesh=surface.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	overlay.material_override=material
	room.add_child(overlay)

static func _patch(surface:SurfaceTool,at:Vector3,size:Vector2,tone:Color) -> void:
	var faint:=tone
	faint.a=0.
	var edge:=tone
	edge.a*=.37
	for i in 8:
		var start:=Vector2.from_angle(i*TAU/8.)*size
		var end:=Vector2.from_angle((i+1)*TAU/8.)*size
		var a:=Vector3(start.x,0.,start.y)
		var b:=Vector3(end.x,0.,end.y)
		for pair:Array in [[Vector3.ZERO,tone],[a*.44,edge],[b*.44,edge],
			[a*.44,edge],[a,faint],[b,faint],[a*.44,edge],[b,faint],[b*.44,edge]]:
			surface.set_color(pair[1])
			surface.add_vertex(at+pair[0])

static func _box(w,n:Node3D,x:float,y:float,z:float,sx:float,sy:float,sz:float,paint:String):
	return w._box(n,Vector3(x,y,z),Vector3(sx,sy,sz),paint)
