extends RefCounted

# Render-only borders. The first rim follows Road.contour exactly; nothing is
# placed at walking height outside that line. Grove cells cull independently.
const Road := preload("res://scripts/road.gd")
const BEDDING := preload("res://assets/parts/shore_bedding.gdshader")
const BARK := Color("#59423b")
const SHALE := [
	[Color("#57614b"),Color("#7e7861"),Color("#455855")],
	[Color("#5d6651"),Color("#7b755b"),Color("#4b584e")],
	[Color("#586469"),Color("#79868c"),Color("#3d535a")],
	[Color("#6e5d50"),Color("#8b7560"),Color("#525b5b")],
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

static func _lip(p:Vector2,side:Vector2,ward:int,at_quay:bool) -> PackedVector3Array:
	var chip := sin(p.x*3.13+p.y*1.72)+.5*sin(p.x*1.84-p.y*1.59)
	var crack := sin(p.x*1.27-p.y*2.39+ward)
	var width := .38 if at_quay else 1.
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
		var slices := maxi(1,ceili(a.distance_to(b)/1.45))
		for j in slices:
			var p := a.lerp(b,float(j)/slices)
			var side := (outward+prev).normalized() if j==0 else outward
			var narrow := ward==0 and ((p.x>17.7 and p.y>17.2) or (absf(p.x-9.2)<1.32 and p.y>18.3))
			for link in Road.LINKS:
				narrow = narrow or link.grow(.36).has_point(p)
			var end := _lip(p,side,ward,narrow)
			# Two different-length folds give collisions of strata, not a
			# repeated row of teeth. Narrowings stay clear of ramps and links.
			var notch := sin(p.x*1.63-p.y*.91)
			var fault := .64*sin(p.x*.56+p.y*.83)+.36*sin(p.x*2.39+p.y*1.26)
			if not narrow and fault>.26 and last_bed.distance_squared_to(p)>2.85:
				var here:=a.lerp(b,(j+.51+.31*notch)/slices)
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
	if ward==4 or ward==3 or (ward==0 and sin(p.x*1.4+p.z*.46)>.26):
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
