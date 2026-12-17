extends RefCounted

# Room-specific machinery. The shared walking strip and exit remain clear:
# all large equipment is behind z=.8 or outside x=+-2.8.
const S := preload("res://scripts/siding.gd")
const Art := S.Art
const IRON := "#293541"
const BRASS := "#b88b4c"
const OAK := "#805a3b"
const GLASS := "#8dd8d8"
const WATER := "#326e7c"
const STONE := "#737e83"

static func box(r,n:Node3D,p:Vector3,d:Vector3,c:String) -> MeshInstance3D:
	return r.w._box(n,p,d,c)

static func cyl(r,n:Node3D,p:Vector3,rad:float,h:float,c:String,segments:int=16) -> MeshInstance3D:
	return r.w._cyl(n,p,rad,h,c,segments)

static func pipe(r,n:Node3D,a:Vector3,b:Vector3,rad:float,c:String) -> void:
	Art._pipe(r.w,n,a,b,rad,c)

static func beam(r,n:Node3D,a:Vector3,b:Vector3,width:float,depth:float,c:String) -> void:
	Art._beam(r.w,n,a,b,width,depth,c)

static func wheel(r,n:Node3D,p:Vector3,rad:float,c:String,spokes:int=8) -> Node3D:
	var pivot:=Node3D.new()
	n.add_child(pivot)
	pivot.position=p
	cyl(r,pivot,Vector3.ZERO,rad,.15,IRON,24).rotation.x=PI*.5
	cyl(r,pivot,Vector3(0,0,.1),rad*.83,.09,c,24).rotation.x=PI*.5
	for i in spokes:
		var arm:=Node3D.new()
		pivot.add_child(arm)
		arm.rotation.z=TAU*i/float(spokes)
		box(r,arm,Vector3(0,rad*.48,.18),Vector3(rad*.13,rad*.76,.1),BRASS)
		box(r,arm,Vector3(0,rad*.99,0),Vector3(rad*.35,rad*.18,.28),c)
	cyl(r,pivot,Vector3(0,0,.19),rad*.23,.26,IRON,12).rotation.x=PI*.5
	return pivot

static func deck(r,n:Node3D,id:int) -> void:
	var paint:String=S.TINT[id]
	var wood:bool=id in [S.LOFT,S.SALT,S.REED]
	var floor_color:String=OAK if wood else "#596674"
	# The actual traversable strip always matches S.FLOOR; the plant around it
	# varies in outline instead of forcing the machinery into a repeated hall.
	box(r,n,Vector3(0,-.16,2.1),Vector3(5.85,.30,4.45),IRON)
	for i in 12:
		box(r,n,Vector3(0,.01,.64+i*.29),Vector3(5.65,.045,.276),floor_color)
	for side in [-1,1]:
		box(r,n,Vector3(side*2.85,.045,2.38),Vector3(.09,.085,3.55),BRASS)
	var apron:=Node3D.new()
	box(r,apron,Vector3.ZERO,Vector3(1.86,.10,.74),IRON)
	for i in 6:
		box(r,apron,Vector3((i-2.5)*.28,.07,0),Vector3(.21,.045,.64),STONE)
	for side in [-1,1]:
		box(r,apron,Vector3(side*.19,.103,0),Vector3(.46,.036,.105),S.PORCELAIN).rotation.y=side*.57
	r.w.register_interaction_mesh("siding_exit",Art.batch(r.w,r.assembly,apron,"Exit",Vector3(0,.04,4.03)))
	match id:
		S.LOFT:
			box(r,n,Vector3(0,-.20,-1.95),Vector3(9.2,.36,4.5),OAK)
			for side in [-1,1]:
				for z in [-3.6,-.9,1.8]:
					box(r,n,Vector3(side*4.3,1.5,z),Vector3(.28,3.2,.3),OAK)
				beam(r,n,Vector3(side*4.3,3.12,-3.6),Vector3(0,4.05,-3.6),.24,.24,paint)
			box(r,n,Vector3(0,3.48,-3.68),Vector3(8.7,.26,.28),IRON)
		S.ORE:
			box(r,n,Vector3(0,-.19,-1.55),Vector3(7.7,.36,4.2),STONE)
			for i in 9:
				var x:float=(i-4)*.83
				box(r,n,Vector3(x,.9,-3.4),Vector3(.8,1.8+(i%3)*.35,.67),STONE)
			for side in [-1,1]:
				beam(r,n,Vector3(side*3.1,.05,-2.8),Vector3(side*3.1,2.95,-2.8),.24,.28,IRON)
		S.STEAM:
			box(r,n,Vector3(0,-.20,-1.9),Vector3(8.4,.36,4.7),IRON)
			for i in 7:
				box(r,n,Vector3((i-3)*1.12,1.65,-3.9),Vector3(1.08,3.3,.24),paint)
			for side in [-1,1]:
				box(r,n,Vector3(side*3.82,.12,-.25),Vector3(.24,.26,6.1),STONE)
		S.LIGHT:
			cyl(r,n,Vector3(0,-.17,-1.35),3.72,.34,STONE,32)
			for i in range(13):
				var a:float=PI+float(i)*PI/12.
				var p:=Vector3(cos(a)*3.63,1.48,-1.35+sin(a)*3.63)
				box(r,n,p,Vector3(.28,3.0,.90),S.PORCELAIN).rotation.y=-a
			for i in 5:
				box(r,n,Vector3(3.12,.13+i*.13,-.1-i*.52),Vector3(.72,.26,.46),IRON)
		S.WEATHER:
			box(r,n,Vector3(0,-.20,-1.1),Vector3(6.6,.38,3.2),OAK)
			box(r,n,Vector3(0,1.19,-2.68),Vector3(6.6,2.42,.20),paint)
			for i in 4:
				box(r,n,Vector3((i-1.5)*1.41,1.54,-2.53),Vector3(1.15,.88,.13),GLASS)
			for side in [-1,1]:
				box(r,n,Vector3(side*3.15,.76,-1.14),Vector3(.16,1.6,2.6),OAK)
		S.SALT:
			cyl(r,n,Vector3(0,-.18,-1.5),3.5,.34,OAK,12)
			for i in range(7):
				var a:float=PI+float(i)*PI/6.
				box(r,n,Vector3(cos(a)*3.35,1.48,-1.5+sin(a)*3.35),Vector3(.22,2.96,1.76),OAK).rotation.y=-a
		S.REED:
			box(r,n,Vector3(0,-.20,-1.75),Vector3(8.8,.35,4.8),STONE)
			box(r,n,Vector3(0,-.014,-1.88),Vector3(2.2,.035,4.35),WATER)
			for side in [-1,1]:
				box(r,n,Vector3(side*2.6,.02,-1.7),Vector3(2.85,.10,4.3),OAK)
				box(r,n,Vector3(side*1.17,.23,-1.75),Vector3(.20,.42,4.3),STONE)
				for z in [-3.5,-1.3,.1]:
					box(r,n,Vector3(side*3.75,1.12,z),Vector3(.21,2.24,.22),OAK)

static func machinery(r,n:Node3D,id:int) -> void:
	var device:Node3D=r.device
	var paint:String=S.TINT[id]
	match id:
		S.GRID:
			for side in [-1,1]:
				var x:float=side*2.0
				box(r,n,Vector3(x,.55,-2.45),Vector3(1.55,1.1,1.3),IRON)
				for i in 5:
					box(r,n,Vector3(x+(i-2)*.24,.58,-1.76),Vector3(.11,.88,.18),S.STEEL)
				for dx in [-.42,.42]:
					cyl(r,n,Vector3(x+dx,1.65,-2.4),.15,1.05,S.PORCELAIN)
					for h in [1.32,1.53,1.74,1.95]:
						cyl(r,n,Vector3(x+dx,h,-2.4),.25,.12,S.PORCELAIN)
					pipe(r,n,Vector3(x+dx,2.15,-2.4),Vector3(x+dx,2.15,-3.5),.09,S.COPPER)
			for i in 3:
				pipe(r,n,Vector3(-2.6,2.34+i*.19,-3.52),Vector3(2.6,2.34+i*.19,-3.52),.065,S.COPPER)
			box(r,n,Vector3(0,.63,-2.4),Vector3(.78,1.25,.85),paint)
			box(r,device,Vector3.ZERO,Vector3(.62,.10,.55),S.GOLD)
		S.LOFT:
			for side in [-1,1]:
				beam(r,n,Vector3(side*2.65,.08,-2.5),Vector3(side*2.65,3.36,-2.5),.29,.35,IRON)
			box(r,n,Vector3(0,3.36,-2.5),Vector3(5.6,.34,.36),S.GOLD)
			wheel(r,n,Vector3(0,3.02,-2.44),.47,BRASS,6)
			for x in [-1.4,1.4]:
				pipe(r,device,Vector3(x,-.25,0),Vector3(0,1.35,-.3),.045,S.PORCELAIN)
			box(r,device,Vector3(0,1.65,-.3),Vector3(.34,.32,.50),IRON)
			box(r,device,Vector3(0,-.46,0),Vector3(3.25,.52,1.18),paint)
			for i in 4:
				box(r,n,Vector3(-.72+i*.72,.066,2.30),Vector3(.36,.03,.075),S.GOLD).rotation.y=-.48
			for x in [-1.42,1.42]:
				box(r,device,Vector3(x,-.43,.63),Vector3(.18,.6,.12),IRON)
			wheel(r,n,Vector3(3.49,.72,-.85),.56,paint)
		S.ORE:
			_ore_mill(r,n,device,paint)
		S.STEAM:
			cyl(r,n,Vector3(0,1.38,-2.56),1.25,2.62,paint,24)
			for h in [.26,1.1,2.36]:
				cyl(r,n,Vector3(0,h,-2.56),1.32,.16,IRON,24)
			cyl(r,n,Vector3(0,2.82,-2.56),.48,.61,S.COPPER)
			for side in [-1,1]:
				var x:float=side*2.47
				cyl(r,n,Vector3(x,.96,-2.37),.68,1.85,S.STEEL,20)
				pipe(r,n,Vector3(0,2.85,-2.56),Vector3(x,2.85,-2.56),.13,S.COPPER)
				pipe(r,n,Vector3(x,2.85,-2.56),Vector3(x,1.90,-2.56),.13,S.COPPER)
				wheel(r,n,Vector3(x,1.11,-1.68),.35,S.COPPER,5)
		S.LIGHT:
			cyl(r,n,Vector3(0,.47,-2.24),1.25,.92,IRON,24)
			cyl(r,n,Vector3(0,1.05,-2.24),.83,.24,BRASS,24)
			cyl(r,device,Vector3.ZERO,.59,1.55,GLASS,24)
			for i in 7:
				cyl(r,device,Vector3(0,(i-3)*.23,0),.68,.09,S.PORCELAIN,24)
			for side in [-1,1]:
				beam(r,n,Vector3(side*.94,.84,-2.24),Vector3(side*.94,2.47,-2.24),.13,.14,BRASS)
			box(r,n,Vector3(0,2.54,-2.24),Vector3(2.15,.16,.68),BRASS)
			box(r,n,Vector3(0,.15,-.72),Vector3(2.8,.12,.08),S.GOLD)
		S.WEATHER:
			box(r,n,Vector3(0,.53,-2.08),Vector3(4.4,1.04,.76),OAK)
			for i in 3:
				var x:float=(i-1)*1.36
				cyl(r,n,Vector3(x,1.32,-1.73),.39,.12,S.PORCELAIN).rotation.x=PI*.5
				box(r,n,Vector3(x,1.43,-1.63),Vector3(.05,.24,.05),IRON).rotation.z=(i-1)*.65
			pipe(r,n,Vector3(0,1.04,-2.28),Vector3(0,2.67,-2.28),.09,IRON)
			for i in 3:
				var arm:=Node3D.new()
				device.add_child(arm)
				arm.position=Vector3(0,1.2,0)
				arm.rotation.y=TAU*i/3.
				box(r,arm,Vector3(.42,0,0),Vector3(.82,.05,.05),IRON)
				cyl(r,arm,Vector3(.82,0,0),.18,.18,S.COPPER)
		S.SALT:
			wheel(r,device,Vector3.ZERO,1.15,OAK,12)
			pipe(r,n,Vector3(0,1.56,-3.37),Vector3(0,1.56,-1.74),.17,IRON)
			box(r,n,Vector3(0,2.95,-2.36),Vector3(.45,.37,2.1),OAK)
			pipe(r,n,Vector3(0,1.52,-2.65),Vector3(0,2.85,-2.65),.15,BRASS)
			box(r,n,Vector3(-2.18,.28,-1.1),Vector3(1.58,.53,1.38),STONE)
			box(r,n,Vector3(-2.18,.56,-1.1),Vector3(1.27,.04,1.07),S.PORCELAIN)
		S.REED:
			wheel(r,device,Vector3(0,-.48,0),1.02,OAK,10)
			pipe(r,n,Vector3(-1.55,1.08,-2.2),Vector3(1.55,1.08,-2.2),.15,IRON)
			for z in [-3.7,-.64]:
				for side in [-1,1]:
					box(r,n,Vector3(side*.91,.72,z),Vector3(.16,1.44,.24),OAK)
				if z< -1.0:
					for x in [-.64,-.32,0,.32,.64]:
						box(r,n,Vector3(x,.40,z),Vector3(.075,.78,.12),IRON)
			box(r,n,Vector3(0,.055,-.11),Vector3(2.45,.16,.75),OAK)

# Controls remain at the existing tested hit positions but look like the
# component the robot actually manipulates rather than identical safe dials.
static func control(r,pivot:Node3D,id:int,slot:int) -> void:
	match id:
		S.GRID:
			box(r,pivot,Vector3.ZERO,Vector3(.86,.12,.67),IRON)
			if slot==0:
				# Opposing bus contacts and a visible hinged knife.
				for z in [-.24,.24]:
					box(r,pivot,Vector3(0,.08,z),Vector3(.34,.14,.17),BRASS)
				var blade:=Node3D.new()
				blade.name="GridBlade"
				pivot.add_child(blade)
				blade.position=Vector3(0,.15,-.24)
				box(r,blade,Vector3(0,0,.24),Vector3(.20,.08,.54),S.COPPER)
				box(r,blade,Vector3(0,.09,.43),Vector3(.30,.14,.17),S.PORCELAIN)
			else:
				# A dark socket gap remains visible below the raised fuse.
				for side in [-1,1]:
					box(r,pivot,Vector3(.32*side,.10,0),Vector3(.15,.16,.39),BRASS)
					box(r,pivot,Vector3(.25*side,.035,0),Vector3(.18,.065,.37),S.STEEL)
				var fuse:=Node3D.new()
				fuse.name="GridFuse"
				pivot.add_child(fuse)
				cyl(r,fuse,Vector3.ZERO,.14,.50,S.PORCELAIN,12).rotation.z=PI*.5
				for side in [-1,1]:
					cyl(r,fuse,Vector3(.24*side,0,0),.15,.12,S.COPPER,12).rotation.z=PI*.5
		S.LOFT:
			cyl(r,pivot,Vector3.ZERO,.26,.25,IRON)
			box(r,pivot,Vector3(.23,.18,0),Vector3(.54,.13,.10),BRASS)
			cyl(r,pivot,Vector3(.45,.29,0),.10,.23,OAK)
		S.ORE:
			box(r,pivot,Vector3.ZERO,Vector3(.71,.14,.57),IRON)
			if slot==1:
				box(r,pivot,Vector3(0,.23,-.09),Vector3(.11,.42,.13),BRASS).rotation.x=.42
				box(r,pivot,Vector3(0,.43,-.17),Vector3(.42,.14,.18),S.COPPER)
			else:
				r.w._torus(pivot,Vector3(0,.16,0),.24,.39,BRASS)
				for i in 3:
					box(r,pivot,Vector3(0,.155,0),Vector3(.63,.08,.075),S.STEEL).rotation.y=i*PI/3.
				# Porcelain pointer mates with the existing stationary detent.
				box(r,pivot,Vector3(0,.18,-.41),Vector3(.14,.12,.23),S.PORCELAIN)
		S.STEAM,S.REED:
			r.w._torus(pivot,Vector3(0,.13,0),.27,.41,S.COPPER if id==S.STEAM else OAK)
			for i in 4:
				box(r,pivot,Vector3.ZERO+Vector3.UP*.13,Vector3(.65,.09,.075),BRASS).rotation.y=i*PI/4.
			cyl(r,pivot,Vector3.ZERO,.14,.30,IRON)
		S.LIGHT:
			cyl(r,pivot,Vector3.ZERO,.37,.14,BRASS)
			box(r,pivot,Vector3(0,.28,0),Vector3(.60,.54,.11),GLASS)
			box(r,pivot,Vector3(0,.28,-.06),Vector3(.65,.075,.05),S.PORCELAIN)
		S.WEATHER:
			cyl(r,pivot,Vector3.ZERO,.37,.13,S.PORCELAIN)
			box(r,pivot,Vector3(0,.12,-.13),Vector3(.10,.08,.56),IRON)
			box(r,pivot,Vector3(0,.18,-.34),Vector3(.24,.12,.19),S.COPPER)
		S.SALT:
			cyl(r,pivot,Vector3.ZERO,.32,.20,IRON,16)
			for i in 8:
				var a:float=TAU*i/8.
				box(r,pivot,Vector3(cos(a)*.33,.06,sin(a)*.33),Vector3(.14,.15,.13),BRASS).rotation.y=-a
			box(r,pivot,Vector3(0,.15,-.17),Vector3(.12,.12,.42),BRASS)

static func _ore_mill(r,n:Node3D,device:Node3D,paint:String) -> void:
	for side in [-1,1]:
		var x:float=side*1.08
		box(r,n,Vector3(x,.60,-2.36),Vector3(.66,1.2,2.0),IRON)
		box(r,n,Vector3(side*1.23,1.72,-2.9),Vector3(.25,1.42,1.48),paint).rotation.z=side*.36
		# Two slotted guides and matching witness marks make the target
		# height visible even when the status strips are not distinguishable.
		for dx in [-.15,.15]:
			box(r,n,Vector3(x+dx,.94,-1.34),Vector3(.10,.94,.13),S.STEEL)
		box(r,n,Vector3(x,.94,-1.25),Vector3(.35,.07,.07),S.PORCELAIN)
		pipe(r,n,Vector3(x,.16,-1.26),Vector3(side*2.,.16,.36),.065,BRASS)
		var rotor:=Node3D.new()
		cyl(r,rotor,Vector3.ZERO,.40,1.66,STONE,18).rotation.x=PI*.5
		for i in 8:
			var a:float=TAU*i/8.
			var tooth:=Vector2(0.,.39).rotated(a)
			box(r,rotor,Vector3(tooth.x,tooth.y,0),Vector3(.23,.095,1.53),IRON).rotation.z=a
		cyl(r,rotor,Vector3(0,0,.91),.22,.19,BRASS,16).rotation.x=PI*.5
		Art.batch(r.w,device,rotor,"OreRollLeft" if side<0 else "OreRollRight",Vector3(side*.48,-.62,-.13))
	box(r,n,Vector3(0,.26,-1.1),Vector3(2.7,.42,1.13),STONE)
	for side in [-1,1]:
		box(r,n,Vector3(side*1.30,.53,-1.1),Vector3(.12,.27,1.17),IRON)
	box(r,n,Vector3(0,1.94,-3.18),Vector3(3.8,.24,.31),S.GOLD)
	box(r,n,Vector3(0,1.30,-1.18),Vector3(.84,.24,.24),IRON)
	var bolt:=box(r,device,Vector3(0.,-.23,1.17),Vector3(.34,.14,.18),S.COPPER)
	bolt.name="OreClutchBolt"
	var feed:=Node3D.new()
	for i in 3:
		box(r,feed,Vector3((i-1)*.31,0.,.04*(i%2)),Vector3(.32,.33,.31),BRASS).rotation.y=i*.63
	Art.batch(r.w,device,feed,"OreFeed",Vector3(0,-.96,.68))
	var output:=Node3D.new()
	for i in 7:
		box(r,output,Vector3((i-3)*.255,0.,.095*(i%2)),Vector3(.14,.12,.16),BRASS).rotation.y=i*.61
	Art.batch(r.w,device,output,"OreOutput",Vector3(0,-1.03,1.37))

static func view_ore(device:Node3D,code:int,open:bool,reduced:bool,dt:float) -> void:
	var left:=device.get_node("OreRollLeft") as Node3D
	var right:=device.get_node("OreRollRight") as Node3D
	var a:=S.digit(code,0)
	var c:=S.digit(code,2)
	left.position.y=-.62-.18*(2-a)
	right.position.y=-.62+.18*(2-c)
	left.rotation.z=left.rotation.z+dt*2.7 if open and not reduced else 0.
	right.rotation.z=right.rotation.z-dt*2.7 if open and not reduced else 0.
	var bolt:=device.get_node("OreClutchBolt") as MeshInstance3D
	bolt.position.x=.38 if a==2 and c==2 else 0.
	bolt.visible=not open
	(device.get_node("OreFeed") as Node3D).visible=not open
	(device.get_node("OreOutput") as Node3D).visible=open
