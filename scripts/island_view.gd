extends RefCounted

const Road = preload("res://scripts/road.gd")
const Ground = preload("res://assets/parts/island.gdshader")
const Asphalt = preload("res://assets/parts/road.gdshader")
const GOLD := "#ffb53d"
const DARK := "#253540"
const STEEL := "#567589"
const STONE := ["#87553b","#556347","#486070","#97624a","#8e4432"]
const TOP := ["#daa269","#91a04f","#849ba8","#cda274","#c27547"]
var links: Array[Node3D] = []
var road_material := ShaderMaterial.new()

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
	surface.shader = Ground
	surface.set_shader_parameter("district",id)
	_surface(w.stage,builder,surface)
	for i in poly.size():
		var a := poly[i-1]
		var b := poly[i]
		var mid := (a+b)*.5
		var wall = w._box(w.stage,Vector3(mid.x,-.394,mid.y),Vector3(.19,.77,a.distance_to(b)+.05),STONE[id])
		wall.rotation.y = atan2(b.x-a.x,b.y-a.y)
		# Broken coastal shelves, below the walking plane.
		for k in ceili(a.distance_to(b)/1.62):
			var p := a.lerp(b,k*1.62/a.distance_to(b))
			var sheltered := false
			for r in Road.LINKS:
				if r.grow(1.).has_point(p):
					sheltered=true
			if sheltered or (p.y>11. and absf(p.x)<15.) or (p.y<=-41. and p.x<0. and p.x> -15.):
				continue
			var h := .23+.19*absf(sin(i*7.+k))
			var rock = w._cyl(w.stage,Vector3(p.x,-.41,p.y),1.04+h,h*1.77,TOP[id] if k%4==0 else STONE[id],7)
			rock.rotation.y=i+k*.83

func _lane(w, line: Array, layer: int):
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.
	for i in line.size():
		var a: Vector2 = line[maxi(0,i-1)]
		var p: Vector2 = line[i]
		var b: Vector2 = line[mini(i+1,line.size()-1)]
		var tangent := ((p-a).normalized()+(b-p).normalized()).normalized()
		var lateral := tangent.orthogonal()*Road.WIDTH*.5/maxf(.75,tangent.dot((b-a).normalized()))
		if i>0:
			length+=p.distance_to(a)
		for s in [-1,1]:
			var q: Vector2 = p+lateral*s
			builder.set_normal(Vector3.UP)
			builder.set_uv(Vector2(.5+.5*s,length))
			builder.add_vertex(Vector3(q.x,.011+.002*layer,q.y))
		if i==0:
			continue
		var over_water := false
		for rect in Road.LINKS:
			if rect.has_point((p+a)*.5):
				over_water=true
		if not over_water:
			for corner in [0,1,2,2,1,3]:
				builder.add_index((i-1)*2+corner)
	_surface(w.stage,builder,road_material)

func build(w):
	_shallows(w)
	_relief(w)
	_watershed(w)
	road_material.shader = Asphalt
	for i in Road.SHAPES.size():
		_land(w,i)
	for i in Road.ROUTES.size():
		_lane(w,Road.ROUTES[i],i)
	# The two outer crossings close the west and east circuits.
	for i in [4,5]:
		var rect: Rect2=Road.LINKS[i]
		var root : Node3D = w.art.pivot(w.stage,"Causeway",Vector3(rect.get_center().x,0,rect.get_center().y))
		links.append(root)
		w._box(root,Vector3(0,-.29,0),Vector3(rect.size.x,.62,rect.size.y+.05),STONE[Road.TIERS[i]])
		for s in [-1,1]:
			w._box(root,Vector3(2.42*s,.1,0),Vector3(.16,.22,rect.size.y),TOP[Road.TIERS[i]])
		for k in int(rect.size.y):
			w._box(root,Vector3(0,.026,k+.5-rect.size.y*.5),Vector3(4.6,.035,.94),STEEL if i==4 else "#b68055")
		w.batches.scenery(root,0)

func sync(y):
	links[0].visible=y.zone==3
	links[1].visible=y.ridge_open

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
		w._box(rig,Vector3.ZERO,Vector3(.78,.45,.63),GOLD)
		w._box(rig,Vector3(0,.04,.32),Vector3(.56,.21,.08),DARK)
		for s in [-1,1]:
			w.art.light(w,rig,Vector3(s*.14,.06,.37),Vector3(.095,.12,.02))
			w._box(rig,Vector3(s*.4,-.17,0),Vector3(.21,.24,.77),DARK)
		if i in [0,2]:
			var deck : Node3D = w.art.pivot(site,"Deck",Vector3.ZERO)
			w.art.bridge.append(deck)
			for k in 9:
				var plank : Node3D = w.art.pivot(deck,"Span",Vector3(0,0,-span*(k+.5)/9.))
				var depth := span/9.
				w._box(plank,Vector3(0,-.074,0),Vector3(5.23,.19,depth-.012),("#a66939" if k%2 else "#b98351") if i==0 else STEEL)
				for s in [-1,1]:
					w._box(plank,Vector3(1.43*s,.035,0),Vector3(.28,.023,depth-.01),GOLD if k%2 else DARK)
					w._box(plank,Vector3(2.48*s,.355,0),Vector3(.12,.69,.14),DARK)
					w._box(plank,Vector3(2.48*s,.72,0),Vector3(.13,.12,depth),GOLD)
				w.batches.scenery(plank,0)
			for s in [-1,1]:
				w._box(site,Vector3(2.13*s,-.30,-span*.5),Vector3(.34,.28,span),DARK).name="Girder"+str(s)
				for k in [0.,.5,1.]:
					w._cyl(site,Vector3(2.13*s,-.49,-span*k),.37,.79,STEEL,8)
		else:
			w._box(site,Vector3(0,-.31,-span*.5),Vector3(5.3,.64,span),STONE[4 if i==3 else 2])
			if i==1:
				for s in [-1,1]:
					w._box(site,Vector3(2.64*s,1.55,-.7),Vector3(.62,3.15,.88),STEEL)
					for k in 4:
						w._cyl(site,Vector3(2.64*s,3.25+k*.23,-.7),.30,.16,GOLD)
				w._box(barrier,Vector3(0,1.1,-.7),Vector3(4.86,2.2,.35),STEEL)
				for k in 5:
					w._box(barrier,Vector3(0,.3+.37*k,-.47),Vector3(4.72,.092,.14),DARK)
			else:
				for k in 13:
					var stone = w._cyl(barrier,Vector3(2.25*sin(k*2.7),.45+k*.055,-1.2-.89*cos(k)),.63+k*.039,1.35,STONE[4] if k%3 else TOP[4],6)
					stone.rotation.z=sin(k*.86)*.81

func construction(w,y,t):
	for i in 4:
		var gate: Node3D = w.gate_zones[i]
		var finished: bool = y.zone>i or y.ridge_open
		var working: bool = y.zone==i and y.construction>0. and not y.reduced
		var amount: float = 1. if finished else (1.-y.construction/y.BUILD_SECONDS if working else 0.)
		gate.visible = not finished
		gate.position.y = -2.35*smoothstep(.57,1.,amount) if i in [1,3] else 0.
		var rig := rigs[i]
		rig.visible = working
		rig.position = Vector3(sin(t*4.)*1.35,.49+.05*sin(t*9.),-amount*Road.LENGTH[i] if i in [0,2] else .6)
		for s in [-1,1]:
			var lamp := status_lights[i*2+int(s>0)]
			lamp.material_override = w._mat("#69ebd1" if finished else (GOLD if i==y.zone else "#b5432c"),true)
			if i in [0,2]:
				var beam := gate.get_parent().get_node("Girder"+str(s)) as Node3D
				beam.scale.z = clampf(amount*3.,.115,1.)
				beam.position.z = -.5*Road.LENGTH[i]*beam.scale.z

# Rasterise just the narrow strip around each shore. The water reads a single
# filtered distance per fragment, independent of the number of headlands.
func _shallows(w):
	var map := Image.create(560,400,false,Image.FORMAT_R8)
	map.fill(Color.WHITE)
	for id in 5+Road.BLUFFS.size():
		var poly := Road.contour(id) if id<5 else Road.bluff(id-5)
		for i in poly.size():
			var a := (poly[i-1]+Vector2(70,76))*4.
			var b := (poly[i]+Vector2(70,76))*4.
			for x in range(int(minf(a.x,b.x))-16,int(maxf(a.x,b.x))+17):
				for y in range(int(minf(a.y,b.y))-16,int(maxf(a.y,b.y))+17):
					var p := Vector2(x,y)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))*.0625
					if d<map.get_pixel(x,y).r:
						map.set_pixel(x,y,Color(d,0,0))
	w.water.set_shader_parameter("shore",ImageTexture.create_from_image(map))

func _relief(w):
	var rng := RandomNumberGenerator.new()
	rng.seed=74326
	# Terraced iron outcrops and the low sea cliffs behind the shipyard.
	for peak in [Vector3(10,4,-58),Vector3(23,6,-65),Vector3(32,9,-67),Vector3(41,7,-65),Vector3(50,5,-61),Vector3(56,6,-54),Vector3(54,4,-42),Vector3(32,4,-36),Vector3(-42,3,-43),Vector3(-20,3,-47),Vector3(-14,2,-10),Vector3(14,2,-11),Vector3(57,3,-17),Vector3(-56,2,-14)]:
		var radius: float = minf(4.,peak.y*.48+1.)
		var center := Vector3(peak.x,0,peak.z)
		w._solid(center,Vector3(radius*1.52,0,radius*1.52))
		for k in 5:
			var band := w._cyl(w.stage,center+Vector3.UP*(k+.45)*peak.y*.2,radius*(1.-k*.146),peak.y*.23,["#784735","#ab5a39","#d68a4d","#984331","#e79e58"][k],7) as Node3D
			band.mesh=band.mesh.duplicate()
			band.mesh.top_radius*=.74
			band.scale.z=.72+.21*absf(sin(peak.z))
			band.rotation.y=peak.x+.13*k
			center.x+=.13
	for id in 5:
		var poly := Road.contour(id)
		for i in poly.size():
			var p := poly[i].lerp(poly[i-1],.45)
			var inward := (poly[i]-poly[i-1]).orthogonal().normalized()
			if Road.region(p+inward)!=id:
				inward = -inward
			for j in 4:
				var pos := p+inward*rng.randf_range(.8,3.8)+inward.orthogonal()*rng.randf_range(-2.,2.)
				if Road.region(pos)!=id or Road.reserved(pos) or (id==0 and pos.y>9. and absf(pos.x)<15.) or (id==3 and pos.x>-15. and pos.x<0.):
					continue
				var base := Vector3(pos.x,0,pos.y)
				var h := rng.randf_range(.65,1.8)
				if id==1:
					for n in 5:
						w._box(w.stage,base+Vector3(.1*n,h*.24,.13*sin(n*3.)),Vector3(.065,h*.52,.06),"#c1aa49" if n%2 else "#69934c").rotation.z=.28*sin(n+pos.x)
				elif id in [0,4] and j%2==0:
					w._cyl(w.stage,base+Vector3.UP*h*.41,.105,h*.86,"#653927",6)
					for n in 3:
						w._cyl(w.stage,base+Vector3.UP*h*(.8+n*.26),h*(.53-n*.134),h*.36,["#25534b","#36745c","#659657"][n],7)
				else:
					var boulder = w._cyl(w.stage,base,.38*h,.44*h,STONE[id] if j%2 else TOP[id],6)
					boulder.rotation.z=.43*sin(i+j)

func _pine(w,base: Vector3,h: float):
	w._cyl(w.stage,base+Vector3.UP*h*.34,.11*h,h*.68,"#604734",5)
	for k in 2:
		var crown = w._cyl(w.stage,base+Vector3.UP*h*(.74+.36*k),h*(.55-.17*k),h*.91,["#215c4a","#548644"][k],6)
		crown.mesh=crown.mesh.duplicate()
		crown.mesh.top_radius=.025
		crown.rotation.y=base.x

func _watershed(w):
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	for id in Road.BLUFFS.size():
		var ring := Road.bluff(id)
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bounds := Rect2(ring[0],Vector2.ZERO)
		for p in ring:
			bounds=bounds.expand(p)
		for i in Geometry2D.triangulate_polygon(ring):
			builder.set_normal(Vector3.UP)
			builder.add_vertex(Vector3(ring[i].x,-.15,ring[i].y))
		_surface(w.stage,builder,w._mat("#547341" if id!=3 else "#ac673e"))
		for i in ring.size():
			var a := ring[i-1]
			var b := ring[i]
			for k in ceili(a.distance_to(b)/1.55):
				var pt := a.lerp(b,k*1.55/a.distance_to(b))
				if Road.region(pt)<0:
					w._cyl(w.stage,Vector3(pt.x,-.42,pt.y),1.32,.81,"#b58a54",7)
		for k in 265:
			var p := bounds.position+bounds.size*Vector2(rng.randf(),rng.randf())
			if not Geometry2D.is_point_in_polygon(p,ring) or Road.region(p)>=0 or Road.reserved(p):
				continue
			var h := rng.randf_range(.8,2.7)
			var pos := Vector3(p.x,-.16,p.y)
			var rock = w._cyl(w.stage,pos,h*.89,h,["#657444","#718543","#3c6846","#a8633b","#758e4a"][id],7)
			rock.mesh=rock.mesh.duplicate()
			rock.mesh.top_radius*=.56
			rock.rotation.y=h*2.
			if k%3!=0:
				_pine(w,pos+Vector3.UP*.48*h,h*.83)
