extends SceneTree
# Bake the exact prize meshes offline. The HUD only reads one small static sheet,
# even in reduced motion; no camera, extra viewport or 3D load on pickup.
const World := preload("res://scripts/world.gd")
const Shore := preload("res://scripts/coast.gd")
const SIDE := 80
const SS := 3
const COLS := 5

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	var existing := Node.get_orphan_node_ids()
	var w := World.new()
	root.add_child(w)
	for id in Node.get_orphan_node_ids():
		var loose := instance_from_id(id) as Node
		if id not in existing and loose.get_parent()==null:
			w.add_child(loose)
	var sheet := Image.create(COLS*SIDE,ceili(Shore.CACHES.size()/float(COLS))*SIDE,false,Image.FORMAT_RGBA8)
	for i in Shore.CACHES.size():
		var core := Node3D.new()
		w.add_child(core)
		World.CacheRewardsView.build(w,core,i,Shore.CACHE_COLORS[i])
		var photo := portrait(core)
		sheet.blit_rect(photo,Rect2i(Vector2i.ZERO,photo.get_size()),Vector2i(i%COLS,i/COLS)*SIDE)
		core.free()
	var err := sheet.save_png("res://assets/ui/cache-portraits.png")
	w.free()
	quit(int(err!=OK))

func portrait(core: Node3D) -> Image:
	var axis := Vector3(.65,1.35,1.85).normalized()
	var right := Vector3.UP.cross(axis).normalized()
	var up := axis.cross(right)
	var sun := Vector3(-.6,.9,.6).normalized()
	var triangles := []
	var bounds := Rect2()
	var first := true
	for item: MeshInstance3D in core.find_children("*","MeshInstance3D",true,false):
		var faces := item.mesh.get_faces()
		var mat := item.material_override as StandardMaterial3D
		for k in range(0,faces.size(),3):
			var t := PackedVector2Array()
			var z := PackedFloat32Array()
			for j in 3:
				var p := core.global_transform.affine_inverse()*(item.global_transform*faces[k+j])
				var at := Vector2(p.dot(right),-p.dot(up))
				z.append(p.dot(axis))
				t.append(at)
				bounds = Rect2(at,Vector2.ZERO) if first else bounds.expand(at)
				first = false
			if absf((t[1]-t[0]).cross(t[2]-t[0]))<.0000001: continue
			var normal := item.global_basis*((faces[k+1]-faces[k]).cross(faces[k+2]-faces[k])).normalized()
			if normal.dot(axis)<0.: normal = -normal
			var exposure := 1. if mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED else .65+.40*maxf(0.,normal.dot(sun))
			var c := mat.albedo_color*exposure
			c.a = 1.
			triangles.append([t,z,c])
	var image := Image.create(SIDE*SS,SIDE*SS,false,Image.FORMAT_RGBA8)
	var depth := PackedFloat32Array()
	depth.resize(image.get_width()*image.get_height())
	depth.fill(-INF)
	var scale_ := (SIDE-8.)*SS/maxf(bounds.size.x,bounds.size.y)
	for tri in triangles:
		var t: PackedVector2Array = tri[0]
		for k in 3: t[k] = (t[k]-bounds.get_center())*scale_+Vector2.ONE*SIDE*SS*.5
		var bbox := Rect2(t[0],Vector2.ZERO).expand(t[1]).expand(t[2])
		var u := t[1]-t[0]
		var v := t[2]-t[0]
		var det := u.cross(v)
		for y in range(floori(bbox.position.y),ceili(bbox.end.y)):
			for x in range(floori(bbox.position.x),ceili(bbox.end.x)):
				var q := Vector2(x+.5,y+.5)-t[0]
				var a := q.cross(v)/det
				var b := u.cross(q)/det
				if a<0. or b<0. or a+b>1.: continue
				var dz: float = tri[1][0]*(1.-a-b)+tri[1][1]*a+tri[1][2]*b
				var pos := y*image.get_width()+x
				if dz<depth[pos]: continue
				image.set_pixel(x,y,tri[2])
				depth[pos] = dz
	image.resize(SIDE,SIDE,Image.INTERPOLATE_LANCZOS)
	return image
