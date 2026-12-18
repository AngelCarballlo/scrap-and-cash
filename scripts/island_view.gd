extends RefCounted

const Road = preload("res://scripts/road.gd")
const Arch = preload("res://scripts/archipelago.gd")
const Ground = preload("res://assets/parts/island.gdshader")
const Shoreland := preload("res://scripts/shoreland.gd")
const NATURAL_EDGES := [0,4]
const S2 := Vector3(32,9,-67)
const S2_LANE := Rect2(26.4,-77.6,11.1,15.0)
const Landscape := preload("res://scripts/landscape.gd")
const Workyard := preload("res://scripts/workyard_art.gd")
const GOLD := "#ffb53d"
const DARK := "#253540"
const STEEL := "#567589"
const STONE := ["#87553b","#556347","#486070","#97624a","#8e4432"]
const TOP := ["#daa269","#91a04f","#849ba8","#cda274","#c27547"]
const OUTER_TREAD_Y := .026
const OUTER_TREAD_SIZE := Vector3(4.6,.035,.94)
var links: Array[Node3D] = []
var road_mask: ImageTexture
var shallows: ImageTexture
var margin_art := Shoreland.new()
var cliffs_view: MeshInstance3D
var shale: StandardMaterial3D
var shale_reveal: ShaderMaterial
const ROAD_SIZE := Vector2i(1280,896)

func _surface(parent: Node3D, builder: SurfaceTool, mat: Material):
	var node := MeshInstance3D.new()
	node.mesh = builder.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _land(w, id: int):
	var poly := Road.contour(id)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(poly):
		builder.set_normal(Vector3.UP)
		builder.add_vertex(Vector3(poly[i].x,0,poly[i].y))
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://assets/perimeter/ground.gdshader") if id==0 else Ground
	if id!=0:
		surface.set_shader_parameter("district",id)
		w.shift_atmosphere.bind_ground(id,surface)
	surface.set_shader_parameter("roads",road_mask)
	surface.set_shader_parameter("shore_rock",shallows)
	_surface(w.stage,builder,surface)
	Shoreland.build_shore(w.stage,poly,id)

# Bake the union into the terrain material. Junctions share one surface and
# the road ends at the coast because only land triangles sample this texture.
# Surface wear only. Keeping these off Road.ROUTES preserves gates, navigation
# and the seeded field. Each station widens where a vehicle turns or unloads.
const SERVICE_WEAR := [
	[Vector3(-46.2,1.03,1.28),Vector3(-44.82,.82,1.32),Vector3(-43.76,-.28,1.43),Vector3(-43.14,-1.96,1.55),Vector3(-42.6,-4.95,1.54),Vector3(-42.5,-7.46,1.64),Vector3(-42.5,-9.6,2.1)],
	[Vector3(-37.8,-1.40,1.19),Vector3(-38.14,-3.63,1.35),Vector3(-38.27,-5.66,1.58),Vector3(-38.27,-9.38,1.68)],
]

static func _service_wear(mask: Image) -> void:
	for path in SERVICE_WEAR:
		for i in range(1,path.size()):
			var from: Vector3 = path[i-1]
			var to: Vector3 = path[i]
			var a := Vector2(from.x,from.y)
			var b := Vector2(to.x,to.y)
			var span := b-a
			var side := span.orthogonal().normalized()
			var width := maxf(from.z,to.z)
			var origin := Vector2(80,86)
			var low := (Vector2(minf(a.x,b.x),minf(a.y,b.y))+origin-Vector2.ONE*width)*8.
			var high := (Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+origin+Vector2.ONE*width)*8.
			for z in range(floori(low.y),ceili(high.y)):
				for x in range(floori(low.x),ceili(high.x)):
					var p := Vector2(x,z)/8.-origin
					var along := clampf((p-a).dot(span)/span.length_squared(),0.,1.)
					var d := p.distance_to(a+span*along)
					var normalized := d/lerpf(from.z,to.z,along)
					var old := mask.get_pixel(x,z)
					var wear := 1.-normalized
					if wear>old.b:
						mask.set_pixel(x,z,Color(old.r,old.g,wear,clampf(absf((p-a).dot(side))/width,0.,1.)))

# Use the outcrops themselves as windbreaks. In the highlands only, the
# spare alpha outside the road stores how much powder settles downwind.
const PEAKS := [Vector3(10,4,-58),Vector3(23,6,-65),S2,Vector3(41,7,-65),Vector3(50,5,-61),Vector3(56,6,-54),Vector3(54,4,-42),Vector3(32,4,-36),Vector3(-42,3,-43),Vector3(-20,3,-47),Vector3(-14,2,-10),Vector3(14,2,-11),Vector3(57,3,-17),Vector3(-56,2,-14)]

func _drift_mask(mask: Image) -> void:
	for peak: Vector3 in PEAKS:
		var at := Vector2(peak.x,peak.z)
		if Road.region(at)!=4:
			continue
		var radius := minf(4.,peak.y*.48+1.)
		var center := (at+Vector2(80,86)+Vector2(.86,.50)*radius)*8.
		var extent := Vector2(1.14,.94)*radius*8.
		for y in range(floori(center.y-extent.y),ceili(center.y+extent.y)):
			for x in range(floori(center.x-extent.x),ceili(center.x+extent.x)):
				var offset := (Vector2(x,y)-center)/extent
				if offset.length_squared()>=1.:
					continue
				var texel := mask.get_pixel(x,y)
				if texel.r==1.:
					texel.a = maxf(texel.a,1.-smoothstep(.39,1.,offset.length()))
					mask.set_pixel(x,y,texel)

func _road_mask() -> ImageTexture:
	var mask := Image.create(ROAD_SIZE.x,ROAD_SIZE.y,false,Image.FORMAT_RGBA8)
	mask.fill(Color(1,0,0,0))
	for route in Road.ROUTES:
		var length := 0.
		for i in range(1,route.size()):
			var a: Vector2 = route[i-1]
			var b: Vector2 = route[i]
			var span := b-a
			var low := (Vector2(minf(a.x,b.x),minf(a.y,b.y))+Vector2(80,86)-Vector2.ONE*2.2)*8.
			var high := (Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2(80,86)+Vector2.ONE*2.2)*8.
			for z in range(maxi(0,floori(low.y)),mini(ROAD_SIZE.y,ceili(high.y))):
				for x in range(maxi(0,floori(low.x)),mini(ROAD_SIZE.x,ceili(high.x))):
					var p := Vector2(x,z)/8.-Vector2(80,86)
					var along := clampf((p-a).dot(span)/span.length_squared(),0.,1.)
					var d := p.distance_to(a+span*along)/2.2
					var old := mask.get_pixel(x,z)
					if d>=old.r:
						continue
					var lane := .5+.5*cos(TAU*(length+along*span.length())/3.2)
					mask.set_pixel(x,z,Color(d,lane,0.,1.))
			length+=span.length()
	_service_wear(mask)
	_drift_mask(mask)
	return ImageTexture.create_from_image(mask)

func build(w):
	road_mask = _road_mask()
	_shallows(w)
	_relief(w)
	_watershed(w)
	margin_art.finish(w.stage.get_node("TerrainRelief"))
	Landscape.verge(w.stage,w.collision_yard,herbs)
	_landmarks(w)
	for i in Road.SHAPES.size():
		_land(w,i)
	# The two outer crossings close the west and east circuits.
	for i in [4,5]:
		var rect: Rect2=Road.LINKS[i]
		var root : Node3D = w.art.pivot(w.stage,"Causeway",Vector3(rect.get_center().x,0,rect.get_center().y))
		links.append(root)
		for k in int(rect.size.y):
			var z := rect.size.y*.5-k-.5
			var slab: Node3D = w.art.pivot(root,"Section",Vector3(0,0,z))
			w._box(slab,Vector3(0,-.29,0),Vector3(rect.size.x,.62,1.),STONE[Road.TIERS[i]])
			w._box(slab,Vector3(0,OUTER_TREAD_Y,0),OUTER_TREAD_SIZE,STEEL if i==4 else "#b68055")
			for side in [-1,1]:
				w._box(slab,Vector3(2.42*side,.45,0),Vector3(.14,.15,1.),TOP[Road.TIERS[i]])
				w._box(slab,Vector3(2.42*side,-.22,0),Vector3(.23,.36,1.),DARK)
				if k in [0,int(rect.size.y*.5),int(rect.size.y)-1]:
					w._box(slab,Vector3(2.42*side,.18,0),Vector3(.17,.61,.19),STEEL)
					w._cyl(slab,Vector3(2.07*side,-.67,0),.32,1.12,STONE[Road.TIERS[i]],8)
			w.batches.scenery(slab,0)

const OUTER_START := .66
var crossing_progress := [-1.,-1.]

func sync(y):
	_reveal_summit(y)
	for i in links.size():
		var root := links[i]
		var open: bool = y.zone==3 if i==0 else y.ridge_open
		var building: bool = not open and y.zone==i+2 and y.construction>0. and not y.reduced
		var progress := 1. if open else 0.
		if building:
			progress = clampf((1.-y.construction/y.BUILD_SECONDS-OUTER_START)/(1.-OUTER_START),0.,1.)
		if crossing_progress[i]==progress:
			continue
		crossing_progress[i] = progress
		root.visible = progress>0.
		for slab: Node3D in root.get_children():
			var start := .73*slab.get_index()/maxi(1,root.get_child_count()-1)
			var raised := smoothstep(start,start+.26,progress)
			slab.visible = raised>0.
			slab.position.y = -1.6*(1.-raised)
			slab.rotation.x = .34*(1.-raised)

# The remote shot starts as soon as the first tread can be read, not
# while its leading or trailing edge is still under the opaque sea.
func outer_tread_emerged(index: int, waterline: float) -> bool:
	var slab := links[index].get_child(0) as Node3D
	if not slab.is_visible_in_tree():
		return false
	var tread_top := OUTER_TREAD_Y+OUTER_TREAD_SIZE.y*.5
	var edge := OUTER_TREAD_SIZE.z*.5
	var near_y := slab.to_global(Vector3(0,tread_top,edge)).y
	var far_y := slab.to_global(Vector3(0,tread_top,-edge)).y
	return minf(near_y,far_y)>waterline+.035

# One visual mask on the crest above the quarry lane. Its vertices and
# the collision keep their original position, even when a face is hidden.
func _reveal_summit(y) -> void:
	var covered: bool = y.ridge_open and y.phase=="day" and not y.indoors and y.blackout_left<=0. and S2_LANE.has_point(y.position)
	if not covered:
		if shale_reveal!=null and cliffs_view.material_override==shale_reveal:
			cliffs_view.material_override=shale
		return
	if shale_reveal==null:
		shale_reveal=ShaderMaterial.new()
		shale_reveal.shader=preload("res://assets/parts/switch_house.gdshader")
		shale_reveal.set_shader_parameter("shale_only",true)
	var p: Vector2=y.position
	var center: float = .92+y.jump_height() if not y.driving else .99
	var radius := Vector2(1.29,1.41)
	if y.digger.occupied:
		radius=Vector2(2.05,1.82)
	elif y.shovel.occupied:
		radius=Vector2(2.40,1.87)
	elif y.driving:
		radius=Vector2(1.56,1.43)
	shale_reveal.set_shader_parameter("actor",Vector3(p.x,center,p.y))
	shale_reveal.set_shader_parameter("radius",radius)
	if cliffs_view.material_override!=shale_reveal:
		cliffs_view.material_override=shale_reveal

var rocks: Array[Node3D] = []
var herbs := preload("res://scripts/herb_layer.gd").new()
var piers := {}
var decks := {}
var cranes := {}
var rigs: Array[Node3D] = []
var status_lights: Array[MeshInstance3D] = []

func works(w):
	for i in 4:
		var p: Vector2 = Road.GATES[i]
		var span: float = Road.LENGTH[i]
		var site : Node3D = w.art.pivot(w.stage,"Works",Vector3(p.x,0,p.y))
		site.rotation.y = [PI/2,-PI/2,0.,0.][i]
		var barrier : Node3D = w.art.pivot(site,"Barrier",Vector3.ZERO)
		w.gate_zones.append(barrier)
		var rig : Node3D = w.art.pivot(site,"Builder",Vector3.ZERO)
		rigs.append(rig)
		var panel = w._box(barrier,Vector3(0,.64,0),Vector3(4.65,.37,.14),DARK)
		for j in 11:
			w._box(barrier,Vector3(j*.4-2,.64,.078),Vector3(.19,.36,.025),GOLD).rotation.z=-.42
		for s in [-1,1]:
			w._box(barrier,Vector3(2.12*s,.36,0),Vector3(.14,.72,.16),STEEL)
			w._box(site,Vector3(2.66*s,.45,0),Vector3(.48,.98,.62),DARK)
			var lens = w._cyl(site,Vector3(2.66*s,1.04,0),.18,.24,GOLD)
			status_lights.append(lens)
		w.register_interaction_mesh("gate_%d"%i,panel)
		w._register_meshes("gate_%d"%i,barrier)
		if i==3:
			w._box(rig,Vector3.ZERO,Vector3(.78,.45,.63),GOLD)
			w._box(rig,Vector3(0,.04,.32),Vector3(.56,.21,.08),DARK)
			for s in [-1,1]:
				w.art.light(w,rig,Vector3(s*.14,.06,.37),Vector3(.095,.12,.02))
				w._box(rig,Vector3(s*.4,-.17,0),Vector3(.21,.24,.77),DARK)
		if i in [0,2]:
			var deck : Node3D = w.art.pivot(site,"Deck",Vector3.ZERO)
			decks[i]=deck
			piers[i]=[]
			var crane: Node3D = w.art.pivot(site,"Gantry",Vector3.ZERO)
			cranes[i]=crane
			w._box(crane,Vector3(0,2.4,0),Vector3(5.85,.26,.38),GOLD)
			w._box(crane,Vector3(0,2.16,0),Vector3(.58,.29,.62),STEEL)
			w._box(crane,Vector3(0,1.56,0),Vector3(.06,1.02,.08),DARK)
			w._box(crane,Vector3(0,1.02,0),Vector3(.64,.16,.34),GOLD)
			for side in [-1,1]:
				w._box(crane,Vector3(side*2.75,1.1,0),Vector3(.19,2.25,.25),STEEL)
				w._box(crane,Vector3(side*2.74,.17,0),Vector3(.45,.32,1.),DARK)
				w.art.light(w,crane,Vector3(side*2.74,2.57,0),Vector3(.16,.14,.16),GOLD)
			for k in 9:
				var plank : Node3D = w.art.pivot(deck,"Span",Vector3(0,0,-span*(k+.5)/9.))
				var depth := span/9.
				w._box(plank,Vector3(0,-.074,0),Vector3(5.23,.19,depth-.012),("#a66939" if k%2 else "#b98351") if i==0 else STEEL)
				for s in [-1,1]:
					w._box(plank,Vector3(2.16*s,.026,0),Vector3(.16,.024,depth-.036),DARK)
					for offset in [-.24,.24]:
						w._cyl(plank,Vector3(2.18*s,.054,offset),.065,.044,STEEL,6)
					var brace = w._box(plank,Vector3(2.31*s,-.23,0),Vector3(.15,.16,depth*1.35),STEEL)
					brace.rotation.x=.58*(-1. if k%2 else 1.)
					w._box(plank,Vector3(2.48*s,.355,0),Vector3(.12,.69,.14),DARK)
					w._box(plank,Vector3(2.48*s,.72,0),Vector3(.13,.12,depth),GOLD)
				w.batches.scenery(plank,0)
			for s in [-1,1]:
				w._box(site,Vector3(2.13*s,-.30,-span*.5),Vector3(.34,.28,span),DARK).name="Girder"+str(s)
				for k in [0.,.5,1.]:
					var footing = w._cyl(site,Vector3(2.13*s,-.49,-span*k),.48,.78,STEEL,8)
					piers[i].append(footing)
					w._box(footing,Vector3(0,.35,0),Vector3(.92,.20,.63),DARK)
		else:
			w._box(site,Vector3(0,-.31,-span*.5),Vector3(5.3,.64,span),STONE[4 if i==3 else 2])
			if i==1:
				for k in ceili(span/.55):
					var depth := span/ceili(span/.55)
					w._box(site,Vector3(0,.026,-depth*(k+.5)),Vector3(4.86,.043,depth-.03),"#475454" if k%2 else "#52605c")
				for side in [-1,1]:
					var x: float = 2.56*side
					w._box(site,Vector3(x,.23,-span*.5),Vector3(.17,.3,span),DARK)
					w._box(site,Vector3(x,.66,-span*.5),Vector3(.12,.12,span),GOLD)
					for z in [-.25,-span*.5,-span+.25]:
						w._box(site,Vector3(x,.39,z),Vector3(.16,.76,.18),STEEL)
						w._cyl(site,Vector3(x,-.64,z),.25,1.30,"#675d51",8)
					w._box(site,Vector3(x,2.38,-.72),Vector3(.55,4.76,.78),"#344b49")
					w._box(site,Vector3(x,.49,-.29),Vector3(.31,.75,.22),"#826044")
					for j in 4:
						w._cyl(site,Vector3(x,4.65+j*.18,-.72),.27,.125,GOLD,8)
				w._box(site,Vector3(0,4.69,-.72),Vector3(5.65,.35,.62),DARK)
				w._box(site,Vector3(0,4.91,-.72),Vector3(1.13,.53,.80),"#344b49")
				w._box(barrier,Vector3(0,1.1,-.72),Vector3(4.86,2.2,.35),"#576b63")
				for j in 6:
					w._box(barrier,Vector3(0,.23+.34*j,-.49),Vector3(4.72,.10,.14),DARK)
				for x in [-2.18,-1.1,1.1,2.18]:
					for h in [.35,1.12,1.93]:
						w._cyl(barrier,Vector3(x,h,-.38),.051,.045,"#958170",6).rotation.x=PI*.5
			else:
				for k in 13:
					var stone = w._cyl(barrier,Vector3(2.25*sin(k*2.7),.45+k*.055,-1.2-.89*cos(k)),.63+k*.039,1.35,STONE[4] if k%3 else TOP[4],6)
					rocks.append(stone)
					stone.rotation.z=sin(k*.86)*.81

func construction(w,y,t):
	for i in 4:
		var gate: Node3D = w.gate_zones[i]
		var finished: bool = y.zone>i or y.ridge_open
		var working: bool = y.zone==i and y.construction>0. and not y.reduced
		var amount: float = 1. if finished else (1.-y.construction/y.BUILD_SECONDS if working else 0.)
		if i>=2:
			amount = minf(1.,amount/OUTER_START)
		gate.visible = i==1 or (not finished and amount<1.)
		gate.position.y = 2.35*smoothstep(.18,.93,amount) if i==1 else -1.1*smoothstep(.65,1.,amount)
		if i==3:
			for k in rocks.size():
				var rock := rocks[k]
				var start := .06+.038*k
				var cleared := smoothstep(start,start+.43,amount)
				rock.scale = Vector3.ONE*maxf(.01,1.-cleared)
				rock.rotation.x = cleared*(1. if k%2 else -1.)
		var rig := rigs[i]
		rig.visible = working and amount<1. and i==3
		if i in decks:
			var crane: Node3D = cranes[i]
			# Keep the finished gantry in the near shot until the far deck can take over.
			var done_in_shot := outer_tread_emerged(0,w.SEA_WATERLINE) if i==2 and working else amount>=1.
			crane.visible = working and not done_in_shot
			crane.position.z=-Road.LENGTH[i]*lerpf(.07,.94,smoothstep(.33,.9,amount))
			for j in piers[i].size():
				var footing: Node3D = piers[i][j]
				var raised := smoothstep(.025+.031*j,.14+.031*j,amount)
				footing.visible=raised>0.
				footing.position.y=lerpf(-1.35,-.49,raised)
			for plank: Node3D in decks[i].get_children():
				var start := .34+plank.get_index()*.058
				var placed := smoothstep(start,start+.145,amount)
				plank.visible=placed>0.
				plank.position.y=(1.-placed)*1.06
				plank.rotation.x=(1.-placed)*.44
		rig.position = Vector3(sin(amount*TAU)*1.25,.49+.05*sin(t*9.),.65-smoothstep(.46,1.,amount)*Road.LENGTH[i])
		for s in [-1,1]:
			var lamp := status_lights[i*2+int(s>0)]
			lamp.material_override = w._mat("#69ebd1" if finished else (GOLD if i==y.zone else "#b5432c"),true)
			if i in [0,2]:
				var beam := gate.get_parent().get_node("Girder"+str(s)) as Node3D
				beam.scale.z = maxf(.07,smoothstep(.19,.42,amount))
				beam.position.z = -.5*Road.LENGTH[i]*beam.scale.z

# Rasterise just the narrow strip around each shore. The water reads a single
# filtered distance per fragment, independent of the number of headlands.
func _shallows(w):
	var map := Image.create(736,564,false,Image.FORMAT_R8)
	map.fill(Color.WHITE)
	var contours: Array[PackedVector2Array] = []
	for i in 5:
		contours.append(Road.contour(i))
	for i in Road.BLUFFS.size():
		contours.append(Road.bluff(i))
	for i in Arch.CENTERS.size():
		contours.append(Arch.island_polygon(i))
	for poly in contours:
		for i in poly.size():
			var a := (poly[i-1]+Vector2(92,96))*4.
			var b := (poly[i]+Vector2(92,96))*4.
			for x in range(maxi(0,int(minf(a.x,b.x))-16),mini(map.get_width(),int(maxf(a.x,b.x))+17)):
				for y in range(maxi(0,int(minf(a.y,b.y))-16),mini(map.get_height(),int(maxf(a.y,b.y))+17)):
					var p := Vector2(x,y)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))*.0625
					if d<map.get_pixel(x,y).r:
						map.set_pixel(x,y,Color(d,0,0))
	shallows = ImageTexture.create_from_image(map)
	w.water.set_shader_parameter("shore",shallows)

func _cliff_solid(w,peak: Vector3,radius: float) -> void:
	var center := Vector3(peak.x,0,peak.z)
	var width := radius*1.52
	if peak!=Vector3(-42,3,-43):
		w._solid(center,Vector3(width,0,width))
		return
	# The west cemetery road grazes the southwest corner of this square,
	# where the rock triangles sit below grade. Keep every other side.
	var base := Rect2(Vector2(peak.x,peak.z)-Vector2.ONE*width*.5,Vector2.ONE*width)
	var shave := Vector2(-43.56,-41.33)
	var top := Rect2(base.position,Vector2(base.size.x,shave.y-base.position.y))
	var east := Rect2(shave,base.end-shave)
	for part in [top,east]:
		var at: Vector2 = part.get_center()
		w._solid(Vector3(at.x,0,at.y),Vector3(part.size.x,0,part.size.y))

func _relief(w):
	var rng := RandomNumberGenerator.new()
	rng.seed=74326
	# Connected rock skirts and caps instead of stacked cylinder terraces.
	shale = StandardMaterial3D.new()
	shale.vertex_color_use_as_albedo = true
	shale.vertex_color_is_srgb = true
	shale.roughness = .92
	var cliffs := SurfaceTool.new()
	cliffs.begin(Mesh.PRIMITIVE_TRIANGLES)
	cliffs.set_smooth_group(-1)
	for peak in PEAKS:
		var radius: float = minf(4.,peak.y*.48+1.)
		_cliff_solid(w,peak,radius)
		var district := maxi(0,Road.region(Vector2(peak.x,peak.z)))
		cliffs.set_uv(Vector2(1. if peak==S2 else 0.,0.))
		if district==4:
			_iron_seams(cliffs,peak,radius)
		else:
			_outcrop(cliffs,peak,radius,Color(STONE[district]),Color(TOP[district]))
	cliffs.generate_normals()
	var terrain_relief := Node3D.new()
	terrain_relief.name = "TerrainRelief"
	w.stage.add_child(terrain_relief)
	_surface(terrain_relief,cliffs,shale)
	cliffs_view=terrain_relief.get_child(0) as MeshInstance3D
	cliffs_view.name = "Cliffs"
	for id in 5:
		var poly := Road.contour(id)
		for i in poly.size():
			var p := poly[i].lerp(poly[i-1],.45)
			var inward := (poly[i]-poly[i-1]).orthogonal().normalized()
			if Road.region(p+inward)!=id:
				inward = -inward
			for j in 4:
				var pos := p+inward*rng.randf_range(.8,3.8)+inward.orthogonal()*rng.randf_range(-2.,2.)
				if preload("res://scripts/industrial_rows.gd").on_apron(pos):
					continue
				if Road.region(pos)!=id or Road.reserved(pos) or (id==0 and pos.y>9. and absf(pos.x)<15.) or (id==3 and pos.x>-15. and pos.x<0.):
					continue
				var base := Vector3(pos.x,0,pos.y)
				var h := rng.randf_range(.65,1.8)
				# Keep foliage and loose stone out of the landing. Consume the same
				# seeded sample so the rest of the coast stays in place.
				if id==0 and preload("res://scripts/coast.gd").CORRAL.grow(.80).has_point(pos):
					continue
				if w.collision_yard.Wrecks.reserved(pos) or Workyard.bank_floor(pos):
					continue
				if id==1:
					herbs.reeds(pos,h)
				elif id in NATURAL_EDGES:
					if j%2==0:
						margin_art.tree(base,h,id,true)
					else:
						margin_art.loose_shale(base,h,id)
				else:
					var boulder = w._cyl(w.stage,base,.38*h,.44*h,STONE[id] if j%2 else TOP[id],6)
					boulder.rotation.z=.43*sin(i+j)

# Shared with the mill establishing shot. Preserve the old footprint, UV mask
# and collision bounds while breaking up the silhouettes with tilted ore beds.
func _iron_seams(mesh: SurfaceTool, peak: Vector3, radius: float) -> void:
	const SIDES := 13
	const LEVELS := [0.,.17,.25,.29,.48,.54,.59,.79,.87,1.]
	const WIDTH := [1.24,.91,.85,.77,.71,.76,.61,.54,.39,.26]
	const PALETTE := ["#774437","#a55535","#e18b4d","#884432","#583936","#ca7847","#974832","#773832","#d6854c"]
	var lower := PackedVector3Array()
	var lean := Vector3(cos(peak.z),0,sin(peak.x))*.36*radius
	for layer in LEVELS.size():
		var u: float = LEVELS[layer]
		var ring := PackedVector3Array()
		for i in SIDES:
			var a := TAU*i/SIDES+.16*sin(peak.x)
			var r: float = radius*WIDTH[layer]*(.94+.14*sin(i*2.39+peak.z)+.058*cos(i*2.+layer))
			var height := peak.y*u*(1.+.14*cos(a+peak.x)+.05*sin(i*1.72+peak.z))
			ring.append(peak+Vector3(r*cos(a),height-peak.y-.09,r*.82*sin(a))+lean*u)
		if layer>0:
			for i in SIDES:
				var j := (i+1)%SIDES
				mesh.set_color(Color(PALETTE[layer-1]).darkened(.13+.12*sin(2.2*i+peak.x)))
				for point in [lower[i],ring[j],ring[i],lower[i],lower[j],ring[j]]:
					mesh.add_vertex(point)
		lower = ring
	for i in SIDES:
		mesh.set_color(Color("#da955a").darkened(.15+.11*cos(i)))
		mesh.add_vertex(peak+lean+Vector3.UP*.16)
		mesh.add_vertex(lower[i])
		mesh.add_vertex(lower[(i+1)%SIDES])

func _outcrop(mesh: SurfaceTool, peak: Vector3, radius: float, stone: Color, cap: Color) -> void:
	const SIDES := 9
	var rings: Array[PackedVector3Array] = []
	for level in 5:
		var ring := PackedVector3Array()
		for i in SIDES:
			var angle := TAU*i/SIDES+.18*sin(peak.x)
			var spread: float = radius*[1.28,.75,.70,.54,.32][level]*(.94+.08*sin(i*2.16+peak.z))
			var height: float = peak.y*[0.,.16,.47,.77,1.][level]
			var ridge := height*(.94+.11*sin(i*1.82+peak.x)+.05*cos(i*2.73+level))
			ring.append(Vector3(peak.x+cos(angle)*spread+.13*level,ridge-.10,peak.z+sin(angle)*spread*.82))
		rings.append(ring)
	for level in 4:
		for i in SIDES:
			var j := (i+1)%SIDES
			var tint := stone.lerp(cap,[.18,.43,.31,.64][level]).darkened(.10+.08*sin(i*1.65+peak.x))
			for point in [rings[level][i],rings[level+1][j],rings[level+1][i],rings[level][i],rings[level][j],rings[level+1][j]]:
				mesh.set_color(tint)
				mesh.add_vertex(point)
	for i in SIDES:
		mesh.set_color(cap.lerp(stone,.18+.07*sin(i)))
		mesh.add_vertex(Vector3(peak.x+.52,peak.y*.99,peak.z))
		mesh.add_vertex(rings[4][i])
		mesh.add_vertex(rings[4][(i+1)%SIDES])

# Make continuous hills behind the route. No elevation is added inside the playable island.
func _bank_height(p: Vector2,ring: PackedVector2Array,id: int) -> float:
	var edge := 6.0
	for i in ring.size():
		var closest := Geometry2D.get_closest_point_to_segment(p,ring[i-1],ring[i])
		edge = minf(edge,p.distance_to(closest))
	if edge<.2 or Road.reserved(p):
		return -.14
	for offset: Vector2 in [Vector2.ZERO,Vector2(2.6,0),Vector2(-2.6,0),Vector2(0,2.6),Vector2(0,-2.6)]:
		if Road.region(p+offset)>=0:
			return -.14
	var fold := .58+.25*sin(p.x*.22+p.y*.09+id)+.17*cos(p.y*.34-p.x*.06)
	return -.14+smoothstep(.2,5.4,edge)*(1.02+fold*3.25)

# The east bluff begins in greener coastal weather and warms to iron
# scree on its mountain-facing flank. Its plants follow the same gradient.
func _upland(p:Vector2,id:int) -> float:
	return (1.-smoothstep(-39.,-28.,p.y))*smoothstep(18.,28.,p.x) if id==2 else 0.

func _old_bluff_ward(p:Vector2,id:int) -> int:
	if id==0:
		return 3 if p.y< -27.4+.52*sin(p.x*.7) else 1
	return 4 if p.y< -33.6+.78*sin(p.x*.61) else 2

func _bank_vertex(mesh: SurfaceTool,p: Vector2,cache: Dictionary,ring: PackedVector2Array,id: int) -> Vector3:
	var key := Vector2i(roundi(p.x*1000),roundi(p.y*1000))
	if not cache.has(key):
		cache[key] = _bank_height(p,ring,id)
	var height: float = cache[key]
	var patch := .5+.5*sin(p.x*.49+.2*sin(p.y*.8))*cos(p.y*.37);
	var earth := Color("#a58560" if id!=3 else "#ac805e")
	var meadow := Color(["#719550","#6b9044","#68934d","#948a58","#819b55"][id])
	var grass := smoothstep(.08,1.31,height+(patch-.45)*.34)
	if id in [1,2,4]:
		var ore:= _upland(p,id)
		var shade:=.55+.45*sin(p.x*.75+p.y*.46)*cos(p.y*.63-p.x*.21)
		var moss:=smoothstep(.15,.83,grass*.67+shade*.36)
		var dark:Color=Shoreland.SHALE[0][2].lerp(Shoreland.SHALE[4][2],ore)
		var light:Color=Shoreland.SHALE[0][1].lerp(Shoreland.SHALE[4][1],ore)
		earth = dark.lerp(light,.37+.33*shade).darkened(.22*(1.-smoothstep(-.35,.24,height)))
		meadow = Color("#586c42").lerp(Color("#536453"),ore).lerp(Color("#747d50"),moss*.56)
		grass = smoothstep(.18,1.55,height+shade*.89-.29)
	else:
		var shore_ward := _old_bluff_ward(p,id)
		var stone: Array=Shoreland.SHALE[shore_ward]
		var wet := 1.-smoothstep(-.14,.65,height)
		var mantle:=smoothstep(.30,.72,patch)
		var leaf: Color=Shoreland.LEAF[shore_ward][1].lerp(Shoreland.LEAF[shore_ward][0],.28+.26*mantle)
		earth=stone[1].lerp(stone[2],.24+.38*wet+.12*mantle)
		meadow=leaf.lightened(.13+.09*patch)
		grass=smoothstep(.28,1.73,height+(patch-.5)*.72)
	mesh.set_uv(Vector2(1.,float(id in [0,3])))
	mesh.set_color(earth.lerp(meadow,grass).lightened((patch-.55)*.17))
	# The lower wet toe is visual only. Plant acceptance and draws from
	# the original grove's decorative RNG still use _bank_height above.
	var toe := -.22*(1.-smoothstep(-.14,1.06,height)) if id in [1,2,4] else 0.
	var vertex:=Vector3(p.x,height+toe,p.y)
	mesh.add_vertex(vertex)
	return vertex

func _watershed(w):
	const STEPS := 8
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for id in Road.BLUFFS.size():
		var ring := Road.bluff(id)
		var triangles := Geometry2D.triangulate_polygon(ring)
		var cache := {}
		var reshaped := id in [1,2,4]
		# Do not move any triangles. Smooth the light over the long faces of
		# the two old bluffs, not over the first lot's hand-painted ridges.
		mesh.set_smooth_group(-1 if reshaped else id+1)
		var ground := PackedVector3Array()
		for t in range(0,triangles.size(),3):
			var a := ring[triangles[t]]
			var u := (ring[triangles[t+1]]-a)/STEPS
			var v := (ring[triangles[t+2]]-a)/STEPS
			for i in STEPS:
				for j in STEPS-i:
					var point := a+u*i+v*j
					for point_ in [point,point+u,point+v]:
						ground.append(_bank_vertex(mesh,point_,cache,ring,id))
					if i+j<STEPS-1:
						for point_ in [point+u,point+u+v,point+v]:
							ground.append(_bank_vertex(mesh,point_,cache,ring,id))
		var bounds := Rect2(ring[0],Vector2.ZERO)
		for point in ring:
			bounds = bounds.expand(point)
		var grove: Array[Vector2] = []
		for k in 166:
			var p := bounds.position+bounds.size*Vector2(rng.randf(),rng.randf())
			if not Geometry2D.is_point_in_polygon(p,ring):
				continue
			var height := _bank_height(p,ring,id)
			if height<.05 or grove.any(func(at: Vector2): return at.distance_squared_to(p)<2.2):
				continue
			grove.append(p)
			var base := Vector3(p.x,height-.24,p.y)
			var plant_height := rng.randf_range(1.05,2.46)
			# Contact comes from the actual triangulated support, not only
			# the height function being sampled around the edge of the hill.
			for i in range(0,ground.size(),3):
				var foot = Geometry3D.segment_intersects_triangle(base+Vector3.UP*6.,base-Vector3.UP*5.,ground[i],ground[i+1],ground[i+2])
				if foot!=null:
					if reshaped:
						margin_art.tree(foot-Vector3.UP*.044,plant_height,4 if _upland(p,id)>.48 else 0)
					else:
						var ward := _old_bluff_ward(p,id)
						# Bury the asymmetrical foot on the downhill side as
						# well, without raising, widening or moving the bluff.
						var normal := (ground[i+1]-ground[i]).cross(ground[i+2]-ground[i]).normalized()
						var root_sink := .067+.18*(1.-absf(normal.y))
						margin_art.tree(foot-Vector3.UP*root_sink,plant_height,ward)
					break
	mesh.generate_normals()
	var relief: Node3D = w.stage.get_node("TerrainRelief")
	var bedding := ShaderMaterial.new()
	bedding.shader = Shoreland.BEDDING
	_surface(relief,mesh,bedding)
	relief.get_child(-1).name = "Watershed"

func _landmarks(w):
	# A landmark on the shoulder of each district. Keep foundations off
	# the reserved corridor and leave the main routes and caches accessible.
	for id in 5:
		var at: Vector2 = [Vector2(12.,5.8),Vector2(-55.,-3.),Vector2(55.,-1.),Vector2(-23.,-49.),Vector2(37.,-51.)][id]
		if Road.region(at)!=id or Road.reserved(at):
			continue
		var base := Vector3(at.x,0,at.y)
		match id:
			0:
				w._solid(base,Vector3(2.15,0,1.88))
				w._box(w.stage,base+Vector3.UP*.13,Vector3(2.1,.26,1.9),DARK)
				for k in 4:
					w._cyl(w.stage,base+Vector3.UP*(.27+k*.26),.81,.22,"#35383a",12)
			1:
				w._cyl(w.stage,base+Vector3.DOWN*.045,1.63,.105,"#4f7839",14)
				for k in 6:
					herbs.reeds(at+Vector2.from_angle(k*2.39+id)*(1.19+.13*sin(k)),.84+.27*cos(k))
			2:
				preload("res://scripts/grid_spares.gd").new().feed(w,at)
			3:
				w._solid(base,Vector3(1.87,0,1.73))
				preload("res://scripts/sail_store.gd").beacon(w,base)
			4:
				# The elevated feed and its hopper share the backing mill mesh.
				w._solid(base,Vector3(2.1,0,1.8))
