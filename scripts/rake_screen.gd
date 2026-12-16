extends "res://scripts/workshop.gd"

# Upstream of the pump, an inclined bar rack separates solids from the
# outfall. Keep both ends low: a loose gear rolls up to the north lip;
# the original cache nestles into the cutback on the southwest corner.
const CLAY := "#a25837"
const SCALE := "#6b7563"
const RIM := "#909476"
const SUMP := "#344637"
const FILM := "#66763f"
const STEEL := "#446366"

func build(world,at:Vector3):
	w=world
	frame=Node3D.new()
	_trough()
	_rake()
	_outlet()
	_runoff()
	preload("res://scripts/workyard_art.gd").batch(w,w.stage,frame,"RakeScreen",at)

func _trough():
	box(.0,.035,-1.01,1.74,.076,3.91,SUMP)
	box(.0,.074,-1.62,1.39,.036,2.54,FILM)
	for s in [-1,1]:
		var x:float=s*.798
		box(x,.129,-1.02,.159,.278,3.838,SCALE)
		box(x,.262,-1.02,.181,.065,3.883,RIM)
		for z in [-2.58,-.93,.632]:
			box(x,.155,z,.244,.31,.078,IRON)
			drum(x,.318,z,.051,.064,RIM,6)
		beam(Vector3(x,.206,.56),Vector3(x,1.06,.56),.077,STEEL)
		beam(Vector3(x,.24,-.51),Vector3(x,.96,.56),.071,IRON)
	# Half-submerged inlet comb. No concrete apron or false walkable ramp.
	for i in 6:
		box((i-2.5)*.23,.114,-2.722,.064,.072,.545,"#869066")
	box(0,.154,-2.954,1.412,.117,.076,IRON)

func _rake():
	# Tines on the crosshead comb the gaps between the fixed rails.
	var angle:=-atan2(.865,2.835)
	var slope:=Vector2(.865,2.835).length()
	box(0,.546,-.79,1.328,.055,slope,SUMP).rotation.x=angle
	for s in [-1,1]:
		box(.668*s,.663,-.79,.129,.168,slope+.128,CLAY).rotation.x=angle
		box(.662*s,.751,-.766,.072,.032,slope+.108,"#cc8451").rotation.x=angle
	for j in 7:
		box((j-3)*.181,.601,-.79,.071,.118,slope,ZINC).rotation.x=angle
	for z in [-1.866,-.589,.329]:
		box(0,.598+(z+.79)*.305,z,1.211,.066,.081,STEEL)
	for j in 6:
		box((j-2.5)*.181,.842,-.29,.077,.115,.439,IRON).rotation.x=-.46
	box(0,.931,-.208,1.451,.107,.153,"#d1a65f")
	for s in [-1,1]:
		box(s*.647,.971,-.208,.119,.197,.288,IRON).rotation.x=angle
		drum(s*.647,1.075,-.208,.048,.053,ZINC,6)
	# Slotted scraper roller and the covered return drive on the east side.
	drum(0,1.088,.635,.209,1.41,STEEL,12).rotation.z=PI*.5
	for j in 5:
		var a:float=j*TAU/5.
		box(0,1.088+.207*cos(a),.635+.207*sin(a),1.308,.055,.064,SCALE).rotation.x=a
	for s in [-1,1]:
		drum(.754*s,1.088,.635,.262,.147,IRON,12).rotation.z=PI*.5
		drum(.854*s,1.088,.635,.156,.079,CLAY,10).rotation.z=PI*.5
		drum(.904*s,1.088,.635,.076,.091,RIM,6).rotation.z=PI*.5
	box(.824,.658,.68,.123,.779,.315,CLAY)
	box(.828,.299,.68,.159,.119,.365,STEEL)

func _outlet():
	# Off-centre skip and drain, narrowed on the chest side.
	box(.152,.074,1.93,1.444,.154,2.059,IRON)
	box(.151,.165,1.911,1.232,.048,1.913,"#4c6143")
	for s in [-1,1]:
		var x:float=.15+s*.652
		box(x,.282,1.958,.078,.421,2.082,SCALE)
		box(x,.494,1.958,.164,.065,2.072,RIM)
		box(x,.302,2.766,.163,.568,.077,STEEL)
	box(.145,.311,2.949,1.371,.419,.077,STEEL)
	box(.145,.537,2.94,1.385,.076,.117,RIM)
	# The chute sits below the roller. The slats end over the silt pocket.
	box(.112,.589,1.222,1.221,.061,1.19,STEEL).rotation.x=.505
	for s in [-1,1]:
		box(.097+s*.547,.681,1.263,.069,.204,1.209,CLAY).rotation.x=.505
	for x in [-.328,-.17,-.012,.146,.304,.462]:
		box(x,.232,2.392,.083,.054,1.006,"#869467")
	for j in 3:
		box(.152,.306+j*.054,1.944+j*.14,.947,.074,.196,SUMP if j%2 else FILM).rotation.y=.1-.16*j

func _runoff():
	# Two unequal rivulets, broken up where silt dries on the chute.
	var plate:=Transform3D(Basis(Vector3.RIGHT,.505),Vector3(.112,.589,1.222))
	_strip(plate,"#425744",[
		Vector3(-.29,.034,-.573),Vector3(-.11,.034,-.573),Vector3(-.31,.034,-.368),Vector3(-.124,.034,-.312),
		Vector3(-.238,.034,-.131),Vector3(-.143,.034,-.052),Vector3(-.221,.034,.327),Vector3(-.154,.034,.278),
		Vector3(-.263,.034,.593),Vector3(-.175,.034,.593)])
	_strip(plate,"#597044",[
		Vector3(.172,.034,-.565),Vector3(.252,.034,-.565),Vector3(.18,.034,-.25),Vector3(.247,.034,-.284),
		Vector3(.194,.034,-.01),Vector3(.215,.034,.096)])
	# Bent leaves bunched against one side of the comb, above the dark plug.
	for leaf in [[-.29,-1.481,-.89,"#89673d"],[-.185,-1.444,.38,"#8b843e"],[-.241,-1.359,1.05,"#655f32"],[-.123,-1.305,-.53,"#a17d4a"]]:
		var z:float=leaf[1]
		var pitch:=Basis(Vector3.RIGHT,-.296)
		var pose:=Transform3D(pitch*Basis(Vector3.UP,leaf[2]),Vector3(leaf[0],.68+(z+.79)*.305,z))
		_strip(pose,leaf[3],[
			Vector3(-.021,.03,-.167),Vector3(.051,.026,-.104),Vector3(-.088,.077,-.056),
			Vector3(.071,.05,.036),Vector3(-.071,.056,.051),Vector3(.016,.026,.171)])

func _strip(pose:Transform3D,tint:String,points:Array):
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,points.size()-2,2):
		for j in [i,i+1,i+2,i+2,i+1,i+3]:
			strip.add_vertex(points[j])
	strip.generate_normals()
	var patch:=MeshInstance3D.new()
	frame.add_child(patch)
	patch.transform=pose
	patch.mesh=strip.commit()
	patch.material_override=w._mat(tint)
