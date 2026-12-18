extends RefCounted

const INK := "#263847"
const OXIDE := "#b94c32"
const BRASS := "#f2ae45"
const PAINT := "#e6dac1"
const CYAN := "#86f3ff"

# Keep the landing identical from the story camera and from the road.
static func waterfront(w, dock: Node3D, boat: Node3D) -> void:
	for side: int in [-1,1]:
		var x := side*1.04
		w._box(dock,Vector3(x,-.14,1.8),Vector3(.16,.18,2.1),INK)
		for z in [1.05,2.48]:
			w._cyl(dock,Vector3(x,.08,z),.118,1.68,"#60422e",10)
			for h in [.42,.76]:
				w._cyl(dock,Vector3(x,h,z),.132,.115,INK,10)
			w._cyl(dock,Vector3(x,.86,z),.145,.09,BRASS,10)
			w._cyl(dock,Vector3(x,.96,z),.094,.14,PAINT,10).material_override = w._mat("#ffe7a2",true)
			w._cyl(dock,Vector3(x,1.07,z),.123,.07,INK,10)
		for i in 4:
			var u := (i+.5)/4.
			var rope = w._cyl(dock,Vector3(x,.67-.17*sin(PI*u),1.05+u*1.43),.026,.39,"#dab77c",6)
			rope.rotation.x = PI/2+.36*cos(PI*u)
		for i in 7:
			w._cyl(dock.get_child(i),Vector3(side*.81,.095,0),.031,.02,INK,8)
		w._box(boat,Vector3(side*1.35,.09,3.8),Vector3(.08,.14,3.82),OXIDE)
		w._box(boat,Vector3(side*1.36,-.09,3.8),Vector3(.07,.055,3.8),PAINT)
		for z in [2.78,4.87]:
			w._torus(boat,Vector3(side*1.42,.02,z),.13,.29,INK)
			boat.get_child(-1).rotation.z = PI/2
		w._box(boat,Vector3(side*.44,.88,4.1),Vector3(.66,.36,.065),"#5d9fa8")
		w._box(boat,Vector3(side*.8,.51,1.98),Vector3(.94,.07,.07),PAINT)
		for i in 2:
			w._cyl(boat,Vector3(side*(.38+.82*i),.38,1.98),.035,.33,INK)
		w._cyl(boat,Vector3(side*1.1,.42,2.19),.092,.27,OXIDE if side<0 else "#4ba79f")
	w._box(boat,Vector3(0,.02,1.88),Vector3(2.72,.16,.09),OXIDE)
	w._cyl(boat,Vector3(.63,2.32,4.5),.041,1.2,INK)
	w._box(boat,Vector3(.63,2.63,4.5),Vector3(.91,.065,.09),PAINT)
	w._cyl(boat,Vector3(.63,2.98,4.5),.077,.14,BRASS).material_override = w._mat("#ff9354",true)
	w._torus(boat,Vector3(-.72,.43,1.89),.17,.27,"#fa6331")
	boat.get_child(-1).rotation.x = PI/2
	for i in 4:
		var ring = w.art.pivot(boat,"Tape",Vector3(-.72,.43,1.89))
		ring.rotation.z = PI*.5*i
		w._box(ring,Vector3(0,.22,-.004),Vector3(.073,.104,.097),PAINT)

static func airframe(w, ship: Node3D) -> void:
	for side: int in [-1,1]:
		for j in 3:
			w._box(ship,Vector3(side*.85,2.27,-1.+.8*j),Vector3(.33,.145,.55),INK)
		var tail = w.art.pivot(ship,"Tail",Vector3(side*1.88,1.17,-3.3))
		tail.rotation.z = -side*.36
		w._box(tail,Vector3.ZERO,Vector3(.23,2.16,1.43),OXIDE).rotation.x = -.35
		w._box(tail,Vector3(0,.66,-.24),Vector3(.25,.23,1.45),PAINT)
		w._box(ship,Vector3(side*2.15,-.08,0),Vector3(.54,.44,5.6),OXIDE)
		for j in 5:
			w._box(ship,Vector3(side*2.44,-.06,j-2.),Vector3(.08,.25,.58),INK)
		for k in 2:
			var x := side*(1.18+2.18*k)
			for j in 3:
				w._torus(ship,Vector3(x,-.5,-4.21-j*.37),.46,.68,BRASS if j==1 else INK)
				ship.get_child(-1).rotation.x = PI/2
			var glow := OmniLight3D.new()
			ship.add_child(glow)
			glow.position = Vector3(x,-.48,-5.45)
			glow.light_color = Color(CYAN)
			glow.omni_range = 2.45
			glow.light_energy = 1.65
			for i in 2:
				var exhaust := CPUParticles3D.new()
				ship.add_child(exhaust)
				exhaust.position = Vector3(x,-.5,-5.1)
				exhaust.emitting = false
				exhaust.local_coords = false
				exhaust.amount = 22
				exhaust.lifetime = .65 if i==0 else 1.4
				exhaust.direction = Vector3.FORWARD
				exhaust.gravity = Vector3(0,.33,0)
				exhaust.spread = 5. if i==0 else 12.
				exhaust.initial_velocity_min = 6.
				exhaust.initial_velocity_max = 9.
				var mesh := SphereMesh.new()
				mesh.radial_segments = 8
				mesh.rings = 4
				var mat := StandardMaterial3D.new()
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.vertex_color_use_as_albedo = true
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mesh.material = mat
				exhaust.mesh = mesh
				exhaust.scale_amount_min = .42 if i==0 else .9
				exhaust.scale_amount_max = .69 if i==0 else 1.55
				var ramp := Gradient.new()
				ramp.colors = PackedColorArray([Color("#abfbffbf") if i==0 else Color("#ffecdb38"),Color("#98bedb00")])
				exhaust.color_ramp = ramp

static func city(w, root: Node3D) -> void:
	# Two staggered streets behind the same generating station, before the collapse.
	for i in 15:
		var h := 4.+float((i*7)%11)*.72
		var tower = w.art.pivot(root,"Factory",Vector3(-21.+3.1*i,0.,-13.-4.*(i%2)))
		w._box(tower,Vector3(0,h*.5,0),Vector3(2.95,h,3.4),["#48647a","#3c5269","#61818a"][i%3])
		w._box(tower,Vector3(0,h,0),Vector3(3.12,.34,3.54),PAINT)
		for j in 4:
			w._box(tower,Vector3(0,h-.6-.75*j,1.72),Vector3(2.43,.22,.07),INK).material_override = w._mat("#ffd489" if (i+j)%3 else CYAN,true)
		if i%2==0:
			w._cyl(tower,Vector3(.5,h+1.,0),.46,2.,OXIDE)
			w._cyl(tower,Vector3(.5,h+1.7,0),.48,.29,PAINT)
			var smoke = w.district_effects.particles(tower,Vector3(.5,h+2.,0),"#b9d1d1",Vector3(.44,.55,.44),2.,10)
			smoke.gravity = Vector3(.9,.6,0)
			smoke.direction = Vector3.UP
			smoke.spread = 14.
			smoke.lifetime = 2.6
			smoke.emitting = true
