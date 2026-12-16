extends RefCounted

# Render-only borders. The first rim follows Road.contour exactly; nothing is
# placed at walking height outside that line. Grove cells cull independently.
const Road := preload("res://scripts/road.gd")
const Arch := preload("res://scripts/archipelago.gd")
const BEDDING := preload("res://assets/parts/shore_bedding.gdshader")
const BARK := Color("#59423b")
# Profiles 1/2/3 are different cross sections, not palette swaps. Every
# exposed vertex stays inside the original navigable boat's .37 m clearance.
const LOW_SILT := [Vector2(.18,-.07),Vector2(.25,-.21),Vector2(.329,-.42),Vector2(.64,-.81)]
const DARK_BASALT := [Vector2(.05,-.21),Vector2(.14,-.38),Vector2(.29,-.548),Vector2(.38,-.91)]
const IRON_TILT := [Vector2(.22,-.12),Vector2(.14,-.28),Vector2(.30,-.48),Vector2(.56,-.86)]
const SHALE := [
	[Color("#57614b"),Color("#7e7861"),Color("#455855")],
	[Color("#555840"),Color("#837455"),Color("#45483b")],
	[Color("#4b575c"),Color("#727d82"),Color("#394650")],
	[Color("#625b50"),Color("#82725f"),Color("#4b514e")],
	[Color("#685746"),Color("#a0785e"),Color("#5a4949")],
]
const LEAF := [
	[Color("#355749"),Color("#4e734e"),Color("#8a9e60")],
	[Color("#40553a"),Color("#6a7c43"),Color("#aba45d")],
	[Color("#364c46"),Color("#53645a"),Color("#72886b")],
	[Color("#334d43"),Color("#526e56"),Color("#819566")],
	[Color("#273f36"),Color("#4c6b49"),Color("#78945e")],
]
var cells: Dictionary = {}

static func _mesh() -> SurfaceTool:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	return mesh

static func _attach(parent: Node3D, name_: String, builder: SurfaceTool, shadow: bool) -> void:
	builder.generate_normals()
	builder.index()
	var node := MeshInstance3D.new()
	node.name = name_
	node.mesh = builder.commit()
	var matte := StandardMaterial3D.new()
	matte.vertex_color_is_srgb = true
	matte.vertex_color_use_as_albedo = true
	matte.roughness = .93
	node.material_override = matte
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

static func _tri(mesh: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,ca:Color,cb:Color,cc:Color) -> void:
	mesh.set_color(ca)
	mesh.add_vertex(a)
	mesh.set_color(cb)
	mesh.add_vertex(b)
	mesh.set_color(cc)
	mesh.add_vertex(c)

static func _outer(poly: PackedVector2Array,a: Vector2,b: Vector2) -> Vector2:
	var side := (b-a).orthogonal().normalized()
	return -side if Geometry2D.is_point_in_polygon((a+b)*.5+side*.1,poly) else side

# A plain, wave-scoured cut next to the Central dock between two harder
# exposures. The flat dark rock is below the deck, not a landing.
static func _quiet_basalt(p:Vector2)->float:
	return smoothstep(60.5,61.8,p.x)*(1.-smoothstep(64.0,65.6,p.x))*smoothstep(4.9,6.2,p.y)

static func _lip(p:Vector2,side:Vector2,ward:int,at_quay:bool) -> PackedVector3Array:
	var chip := sin(p.x*3.13+p.y*1.72)+.5*sin(p.x*1.84-p.y*1.59)
	var crack := sin(p.x*1.27-p.y*2.39+ward)
	var width := .38 if at_quay else 1.
	if ward in [1,2,3]:
		var levels: Array=[LOW_SILT,DARK_BASALT,IRON_TILT][ward-1]
		var lip:=PackedVector3Array([Vector3(p.x,0.,p.y)])
		for i in levels.size():
			var level:Vector2=levels[i]
			var bite:=sin(p.x*.72+p.y*.55)*sin(p.x*1.53-p.y*1.27)
			var fold:=sin(p.x*2.46+p.y*1.38+ward)
			var shoulder:=level.x+.051*chip*float(i>0)+.097*bite
			var rise:=.034*crack+.018*chip
			match ward:
				1:
					shoulder+=.079*bite-.07*fold*float(i==0)
					rise+=.048*fold*float(i in [0,1])
				2:
					var tooth:=smoothstep(-.48,.51,fold*.69+bite*.86)
					shoulder+=.19*(tooth-.46)*float(i>0)
					rise+=.088*(tooth-.30)*float(i in [0,1])
					var quiet:=_quiet_basalt(p)
					var wall:float=[.027,.061,.185,.37][i]
					shoulder=lerpf(shoulder,wall,quiet)
					rise*=1.-.76*quiet
				3:
					shoulder+=.092*(fold*.85+bite*.38)
					rise+=.051*bite*float(i in [0,1])
			if i<3:
				shoulder=clampf(shoulder,.023,.342)
			var shift:=Vector2.ZERO
			if ward==3 and not at_quay:
				shift=side.orthogonal()*.125*float(i+1)*crack*.25
			var at:=p+side*shoulder*width+shift
			lip.append(Vector3(at.x,minf(-.04,level.y+rise*float(i<3)),at.y))
		return lip
	var ledge := .26+.29*pow(.5+.5*sin(p.x*1.18+p.y*1.05),2.4)
	return PackedVector3Array([
		Vector3(p.x,0.,p.y),
		Vector3(p.x,-.12+.043*crack,p.y)+Vector3(side.x,0,side.y)*width*(.55*ledge+.095*chip),
		Vector3(p.x,-.37+.055*chip,p.y)+Vector3(side.x,0,side.y)*width*(.23+.58*ledge+.145*crack),
		Vector3(p.x,-.56+.032*crack,p.y)+Vector3(side.x,0,side.y)*width*(.24+ledge+.165*chip),
		Vector3(p.x,-.87,p.y)+Vector3(side.x,0,side.y)*width*(.25+ledge+.18*crack),
	])

static func _tone(p:Vector3,level:int,ward:int) -> Color:
	var colors: Array = SHALE[ward]
	var speck := .024*sin(p.x*5.2-p.z*3.6)+.036*sin(p.x*.89+p.z*1.34)
	var exposed := smoothstep(.18,.82,.52+.34*sin(p.x*.51+p.z*.76)+.26*sin(p.x*1.26-p.z*.44))
	if ward in [1,2,3]:
		var low:Color=colors[2]
		var pale:Color=colors[1]
		var top:Color=colors[0]
		if ward==1:
			# Marsh turf, then earthy silt darkening into still water.
			return [top,top.lerp(pale,.52),pale.lerp(low,.49+.28*exposed),low,low.darkened(.21)][level].lightened(speck)
		if ward==2:
			# Slate brows the plain; pale fractured edges interrupt dense rock.
			var bed:Color=[top,pale.lerp(top,.48+.44*exposed),low.lerp(top,.61),low.darkened(.22),low.darkened(.33)][level].lightened(speck)
			return bed.lerp(Color("#38434a").lightened(.07*float(level==0)),_quiet_basalt(Vector2(p.x,p.z))*.79)
		return [top,pale,pale.lerp(low,.49+.25*exposed),low,low.darkened(.18)][level].lightened(speck)
	match level:
		0: return colors[0].lightened(speck)
		1: return colors[1].lerp(colors[0],.62-.40*exposed).lightened(speck)
		2: return colors[1].lerp(colors[2],.45+.28*exposed).lightened(speck)
		3: return colors[2].lerp(colors[1],.18-.08*exposed).lightened(speck)
		_: return colors[2].darkened(.17)

static func build_shore(parent:Node3D,poly:PackedVector2Array,ward:int) -> void:
	var mesh := _mesh()
	var previous := PackedVector3Array()
	var first := PackedVector3Array()
	var last_bed := Vector2(1000.,1000.)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i+1)%poly.size()]
		var outward := _outer(poly,a,b)
		var prev := _outer(poly,poly[i-1],a)
		var slices := maxi(1,ceili(a.distance_to(b)/(1.19 if ward==2 else 1.45)))
		for j in slices:
			var step := float(j)
			if j>0 and ward in [1,2,3]:
				step+=.27*sin(a.x+2.11*j+b.y)
			var p := a.lerp(b,step/slices)
			var side := (outward+prev).normalized() if j==0 else outward
			var narrow := ward==0 and ((p.x>17.7 and p.y>17.2) or (absf(p.x-9.2)<1.32 and p.y>18.3))
			for link in Road.LINKS:
				narrow = narrow or link.grow(.36).has_point(p)
			if ward in [1,2,3]:
				var port: Array=Arch.PORTS[ward]
				narrow=narrow or p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,port[1],port[2]))<2.56
				narrow=narrow or (ward==1 and Arch.OUTLET.grow(.89).has_point(p))
				narrow=narrow or (ward==3 and Arch.BARGE.grow(.56).has_point(p))
			var end := _lip(p,side,ward,narrow)
			# Two different-length folds give collisions of strata, not a
			# repeated row of teeth. Narrowings stay clear of ramps and links.
			var notch := sin(p.x*1.63-p.y*.91)
			var fault := .64*sin(p.x*.56+p.y*.83)+.36*sin(p.x*2.39+p.y*1.26)
			var where := (j+.51+.31*notch)/slices
			var here := a.lerp(b,where)
			var space := minf(where,1.-where)*a.distance_to(b)
			var second_lot := ward in [1,2,3]
			var threshold := .14 if second_lot else .26
			var spacing := 2.65 if second_lot else 2.85
			if not narrow and fault>threshold and last_bed.distance_squared_to(p)>spacing and (not second_lot or space>1.1):
				if ward==1:
					_silt_pocket(mesh,here,outward,fault)
				elif ward in [2,3]:
					if ward==3 or _quiet_basalt(here)<.28:
						_rock_seam(mesh,here,outward,ward,fault)
				else:
					_spur(mesh,here,outward,ward)
				last_bed=here
			if not previous.is_empty():
				_join_shore(mesh,previous,end,ward)
			else:
				first=end
			previous=end
	_join_shore(mesh,previous,first,ward)
	_attach(parent,"ShoreStrata%d"%ward,mesh,false)
	# Concave notches can show the backs of a stratum from across the inlet.
	var material := ShaderMaterial.new()
	material.shader = BEDDING
	material.set_shader_parameter("tide_face",true)
	if ward in [1,2,3]:
		material.set_shader_parameter("shore_profile",ward)
	parent.get_child(-1).material_override = material

# Embedded head of a bed of stone. Nothing reaches the height of the ground
# or reads as a second stepping surface. The dark foot sits under the foam.
static func _spur(mesh:SurfaceTool,p:Vector2,outward:Vector2,ward:int)->void:
	var base:=Vector3(p.x,-.49,p.y)
	var normal:=Vector3(outward.x,0,outward.y)
	var span:=Vector3(normal.z,0,-normal.x)
	var seam:=.5+.5*sin(.83*p.x+2.13*p.y)
	var width:=.55+.58*seam
	var nose:=base+normal*(.44+.28*seam)+span*(.35-.59*seam)
	var a:=base-span*width-normal*.047
	var b:=base+span*width*(1.13-.42*seam)
	var c:=base+span*(.18+.17*seam)+normal*.33+Vector3.UP*(.23+.15*seam)
	var d:=base-span*width*.47+normal*.17+Vector3.UP*(.32+.065*sin(p.x+p.y))
	nose.y+=.095
	var stain:Color=SHALE[ward][2]
	var toe:Color=SHALE[ward][1].lerp(stain,.22)
	var upper:=toe.lightened(.12)
	_tri(mesh,a,d,nose,stain,upper,toe)
	_tri(mesh,d,c,nose,upper,toe.lightened(.02),toe)
	_tri(mesh,c,b,nose,upper,stain,toe)
	var bite:=base+normal*.71+span*.32-Vector3.UP*.16
	_tri(mesh,a,nose,bite,stain,toe,stain.darkened(.17))
	_tri(mesh,nose,b,bite,toe,stain,stain.darkened(.17))

# Soft undercut in the wet bank: a lip of root-dark earth above a clot
# of lighter silt. This is part of the shore strip, never a loose rock.
static func _silt_pocket(mesh:SurfaceTool,p:Vector2,outward:Vector2,fault:float)->void:
	var head:=Vector3(p.x,-.076,p.y)
	var out:=Vector3(outward.x,0,outward.y)
	var side:=Vector3(out.z,0,-out.x)
	var left:=head-side*(.46+.4*fault)+out*.078-Vector3.UP*.115
	var right:=head+side*(.68+.27*fault)+out*.088-Vector3.UP*.077
	var brow:=head+out*.224
	var sag:=head+out*.32-Vector3.UP*(.26+.065*fault)-side*.19
	var foot:=head+out*.30-Vector3.UP*.535+side*.17
	var earth:=Color("#625a42")
	var light:=Color("#8b7652").lightened(.035*sin(p.x))
	var wet:=Color("#494437")
	_tri(mesh,left,brow,sag,earth,earth.lightened(.12),light)
	_tri(mesh,brow,right,sag,earth.lightened(.12),earth,light)
	_tri(mesh,left,sag,foot,earth,light,wet)
	_tri(mesh,sag,right,foot,light,earth,wet)

# A tilted slate fracture or a broader iron seam, built into the face.
# The highest point is buried under the existing contour; no new step.
static func _rock_seam(mesh:SurfaceTool,p:Vector2,outward:Vector2,ward:int,fault:float) -> void:
	var at:=Vector3(p.x,-.57,p.y)
	var out:=Vector3(outward.x,0,outward.y)
	var side:=Vector3(out.z,0,-out.x)
	var span:=.47+.46*fault
	var lean:=side*(.17 if ward==2 else -.32)
	var head:=at+out*(.095 if ward==2 else .24)+Vector3.UP*(.46 if ward==2 else .39)
	var toe:=at+out*.345+lean
	var cut:=head+side*span*.6-Vector3.UP*(.20 if ward==2 else .085)+out*.043
	var rim:=head-side*span*.76-Vector3.UP*.13-out*.065
	var hues: Array=SHALE[ward]
	var cap:Color=hues[1].lerp(hues[0],.44)
	var dark:Color=hues[2].darkened(.08)
	_tri(mesh,rim,head,toe,dark,cap,hues[0])
	_tri(mesh,head,cut,toe,cap,cap.lightened(.10),dark)
	_tri(mesh,cut,at+side*span, toe,cap,dark,dark)

static func _join_shore(mesh:SurfaceTool,a:PackedVector3Array,b:PackedVector3Array,ward:int) -> void:
	for i in range(a.size()-1):
		var a0:=_tone(a[i],i,ward)
		var b0:=_tone(b[i],i,ward)
		var a1:=_tone(a[i+1],i+1,ward)
		var b1:=_tone(b[i+1],i+1,ward)
		_tri(mesh,a[i],b[i],b[i+1],a0,b0,b1)
		_tri(mesh,a[i],b[i+1],a[i+1],a0,b1,a1)

func _cell(p:Vector3) -> SurfaceTool:
	var key:=Vector2i(floori(p.x/10.),floori(p.z/10.))
	if not cells.has(key):
		cells[key]=_mesh()
	return cells[key]

func finish(parent:Node3D) -> void:
	var grove:=Node3D.new()
	grove.name="CoastalGroves"
	parent.add_child(grove)
	for key:Vector2i in cells:
		_attach(grove,"Copse%d_%d"%[key.x,key.y],cells[key],true)
	cells.clear()

static func _branch(mesh:SurfaceTool,a:Vector3,b:Vector3,ar:float,br:float) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.FORWARD).normalized()
	var z := x.cross(axis)
	for side in 5:
		var theta:=side*TAU/5.
		var phi:=(side+1)*TAU/5.
		var u:=x*cos(theta)+z*sin(theta)
		var v:=x*cos(phi)+z*sin(phi)
		var bark := BARK.lightened(.045*sin(2.35*side))
		_tri(mesh,a+u*ar,b+v*br,b+u*br,bark,bark.lightened(.13),bark.lightened(.08))
		_tri(mesh,a+u*ar,a+v*ar,b+v*br,bark,bark,bark.lightened(.13))

static func _lobe(mesh:SurfaceTool,p:Vector3,scale_:Vector3,twist:float,colors:Array) -> void:
	var low:=p-Vector3.UP*scale_.y*.63
	var crest:=p+Vector3(.17,.77,-.18)*scale_
	for i in 6:
		var a:=twist+i*TAU/6.
		var b:=twist+(i+1)*TAU/6.
		var u:=p+Vector3(cos(a),.25*sin(i*1.62),sin(a))*scale_*(.91+.14*sin(i*2.4+twist))
		var v:=p+Vector3(cos(b),.25*sin((i+1)%6*1.62),sin(b))*scale_*(.91+.14*sin((i+1)%6*2.4+twist))
		var tint:Color=colors[1].lightened(.062*sin(a*2.2))
		_tri(mesh,u,v,crest,tint,tint.lightened(.06),colors[2])
		_tri(mesh,v,u,low,tint,tint,colors[0])

static func _needle(mesh:SurfaceTool,root:Vector3,azimuth:float,reach:float,h:float,colors:Array) -> void:
	var dir:=Vector3(cos(azimuth),0,sin(azimuth))
	var rim:=Vector3(dir.z,0,-dir.x)
	var tip:=root+dir*reach-Vector3.UP*h*.14
	var left:=root+dir*reach*.46+rim*reach*.51-Vector3.UP*h*.18
	var right:=root+dir*reach*.62-rim*reach*.38-Vector3.UP*h*.23
	var crown:=root+dir*reach*.09+Vector3.UP*h*.24
	var heel:=root-dir*reach*.24-Vector3.UP*h*.125
	var color:Color=colors[1].lightened(.055*sin(azimuth*1.7))
	for side in [[heel,left],[left,tip],[tip,right],[right,heel]]:
		_tri(mesh,side[0],side[1],crown,color,color.lightened(.07),colors[2])
		_tri(mesh,side[1],side[0],root-Vector3.UP*h*.18,colors[0],color,colors[0])

static func _pine(mesh:SurfaceTool,p:Vector3,h:float,spin:float,colors:Array) -> void:
	var lean:=Vector3(cos(spin),0,sin(spin))*h*.23
	var shoulder:=p+Vector3.UP*h*.62+lean*.35
	var tip:=p+Vector3.UP*h*1.35+lean
	_branch(mesh,p,shoulder,h*.082,h*.053)
	_branch(mesh,shoulder,tip,h*.053,h*.021)
	for tier in 3:
		var ring:=p.lerp(tip,[.46,.65,.82][tier])
		var forks:int=[5,4,3][tier]
		for k in forks:
			var angle:=spin+tier*.83+k*TAU/forks
			var reach:float=h*[.57,.43,.28][tier]*(.89+.15*sin(2.2*k+spin))
			_needle(mesh,ring+Vector3.UP*h*.06*sin(k*2.+spin),angle,reach,h,colors)
	# New growth at the crooked leader, not the flat top of a stack.
	_needle(mesh,tip-Vector3.UP*h*.085,spin+1.35,h*.17,h*.74,colors)

static func _oak(mesh:SurfaceTool,p:Vector3,h:float,spin:float,colors:Array) -> void:
	var lean:=Vector3(cos(spin),0,sin(spin))*h*.21
	var shoulder:=p+Vector3.UP*h*.55+lean
	_branch(mesh,p,shoulder,h*.105,h*.068)
	var limit:=p+Vector3.UP*h*1.31+lean
	for fork in 3:
		var angle:=spin+fork*TAU/3.
		var dir:=Vector3(cos(angle),0,sin(angle))
		var bud:=limit+dir*h*(.30+.055*fork)-Vector3.UP*h*.12*fork
		_branch(mesh,shoulder,bud-Vector3.UP*h*.075,h*.048,h*.027)
		_lobe(mesh,bud,Vector3(.47,.37,.45)*h,angle,colors)
	_lobe(mesh,limit+Vector3.UP*h*.12,Vector3(.36,.34,.39)*h,spin-.3,colors)

static func _bracken(mesh:SurfaceTool,p:Vector3,h:float,spin:float,colors:Array) -> void:
	for i in 5:
		var angle:=spin+TAU*i/5.
		var dir:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3(dir.z,0,-dir.x)
		var elbow:=p+dir*h*.49+Vector3.UP*h*(.61+.1*sin(i*2.))
		var tip:=p+dir*h+Vector3.UP*h*(.30+.14*cos(i*3.))
		var stem:=p+Vector3.UP*.012
		var leaf:Color=colors[1].lerp(colors[2],.33+.19*sin(i+spin))
		for sign_ in [-1,1]:
			var frond:Vector3=elbow+side*h*.24*sign_-Vector3.UP*h*.10
			_tri(mesh,stem,elbow,frond,colors[0],leaf,colors[1])
			_tri(mesh,tip,frond,elbow,colors[2],colors[1],leaf)

static func _alder(mesh:SurfaceTool,p:Vector3,h:float,spin:float,colors:Array) -> void:
	var bend:=Vector3(cos(spin),0,sin(spin))*h*.19
	var fork:=p+bend+Vector3.UP*h*.46
	_branch(mesh,p,fork,h*.074,h*.061)
	for i in 3:
		var angle:=spin+i*TAU/3.
		var arm:=Vector3(cos(angle),0,sin(angle))*h*(.26+.08*i)
		var bud:=fork+arm+Vector3.UP*h*(.63+.12*sin(i*2.8+spin))
		_branch(mesh,fork,bud,h*.039,h*.015)
		_lobe(mesh,bud,Vector3(.27,.43,.30)*h,angle,colors)

static func _salt_crown(mesh:SurfaceTool,p:Vector3,h:float,spin:float,colors:Array) -> void:
	var bend:=Vector3(-.38,0,.22)*h
	var fork:=p+bend*.30+Vector3.UP*h*.37
	_branch(mesh,p,fork,h*.081,h*.049)
	var step:=fork+bend+Vector3.UP*h*.37
	_branch(mesh,fork,step,h*.049,h*.025)
	var bud:=step+bend*.44+Vector3.UP*h*.12
	_branch(mesh,step,bud,h*.025,h*.015)
	_lobe(mesh,bud,Vector3(.43,.23,.31)*h,spin,colors)
	_lobe(mesh,step+bend*.62,Vector3(.30,.19,.24)*h,spin+.6,colors)
	_lobe(mesh,step-bend*.26+Vector3.UP*h*.08,Vector3(.27,.24,.25)*h,spin+1.9,colors)

func tree(p:Vector3,h:float,ward:int,rim:=false) -> void:
	var patch:=sin(p.x*.74+p.z*.51)*cos(p.z*.71)+.24*sin(p.x*1.8+p.z)
	var spin:=p.x*1.61+p.z*.49
	var colors: Array=LEAF[ward]
	var mesh:=_cell(p)
	# At the accessible shore, keep the old centres and leave the lane empty.
	# Stunted pairs in exposed places give way to a few taller trees in lee.
	if rim and (h<.83 or (h<1.24 and patch<-.48)):
		_lobe(mesh,p+Vector3.UP*h*.295,Vector3(.46,.47,.41)*h,spin,colors)
		_lobe(mesh,p+Vector3(sin(spin)*.31,.24,cos(spin)*.21)*h,Vector3(.32,.32,.37)*h,spin+.4,colors)
		_bracken(mesh,p+Vector3(h*.30,.04,-h*.19),h*.47,spin,colors)
		return
	h *= (1.055 if rim else 1.08)+.105*patch
	if ward==1:
		_alder(mesh,p,h,spin,colors)
	elif ward in [2,3]:
		_salt_crown(mesh,p,h*(.93 if ward==2 else .78),spin,colors)
	elif ward==4 or (ward==0 and sin(p.x*1.4+p.z*.46)>.26):
		_pine(mesh,p,h,spin,colors)
	else:
		_oak(mesh,p,h,spin,colors)
	if patch>.03 and rim:
		_bracken(mesh,p+Vector3(.31,.025,.17)*h,h*.35,spin,colors)

func loose_shale(p:Vector3,h:float,ward:int):
	var mesh:=_cell(p)
	var flip:=sin(2.5*p.x+p.z)
	var stone:Color=SHALE[ward][1].darkened(.16)
	var center:=p+Vector3(.14*flip,.22,-.07)*h
	for i in 5:
		var theta:=i*TAU/5.+flip
		var phi:=(i+1)*TAU/5.+flip
		var a:=p+Vector3(cos(theta)*.48,-.012,sin(theta)*.27)*h
		var b:=p+Vector3(cos(phi)*.48,-.012,sin(phi)*.27)*h
		_tri(mesh,a,b,center,stone.darkened(.21),stone.darkened(.18),stone.lightened(.13*sin(theta)))
