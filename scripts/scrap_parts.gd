extends RefCounted

# One painted casting per inventory ID. Only the temporary mould has
# separate components. The field, portraits and moving props share the bake.
const INK := "#192c40"
const STEEL := "#506d82"
const ZINC := "#87a8b2"
const ENAMEL := "#e3ceaa"
const RUST := "#93472c"
const COPPER := "#e57535"
const BRASS := "#ffb047"
const RED := "#c54029"
const PETROL := "#217b83"

var w
var root := Node3D.new()

func _init(world):
	w = world

func _plate(x: float,y: float,z: float,sx: float,sy: float,sz: float,tint: String) -> MeshInstance3D:
	return w._box(root,Vector3(x,y,z),Vector3(sx,sy,sz),tint)

func _pin(x: float,y: float,z: float,r: float,h: float,tint: String,n := 10) -> MeshInstance3D:
	return w._cyl(root,Vector3(x,y,z),r,h,tint,n)

func _shaft(x: float,y: float,z: float,r: float,h: float,tint: String,n := 10) -> MeshInstance3D:
	var piece := _pin(x,y,z,r,h,tint,n)
	piece.rotation.z = PI*.5
	return piece

func _rim(y: float,inner: float,outer: float,tint: String) -> MeshInstance3D:
	w._torus(root,Vector3(0,y,0),inner,outer,tint)
	return root.get_child(-1)

func _spokes(y: float,r: float,count: int,width: float,tint: String) -> void:
	for j in count:
		var a := j*PI/count
		_plate(0,y,0,r*2.,.062,width,tint).rotation.y = a

func build(kind: int) -> Node3D:
	match kind:
		0: # Crimped drink can. Its centre is the pivot for a rolled can.
			_pin(0,0,0,.232,.49,RED,12)
			for sign_ in [-1,1]:
				_pin(0,.248*sign_,0,.241,.048,STEEL,12)
				_pin(0,.275*sign_,0,.214,.027,ZINC,12)
			_pin(0,.292,.066,.088,.021,INK,8)
			_plate(0,.306,-.023,.075,.018,.146,ENAMEL).rotation.y = .26
			_pin(0,-.053,0,.238,.085,ENAMEL,12).rotation.z = -.36
			_plate(-.067,.13,.215,.118,.061,.033,RUST).rotation.z = -.24
		1: # Loops of insulated cable, tie and exposed copper end.
			_rim(.081,.177,.343,"#b94d25")
			_rim(.195,.183,.339,"#ec832e").position.x += .025
			_plate(-.249,.135,.014,.189,.297,.116,INK).rotation.y = .06
			_plate(-.249,.297,.014,.198,.032,.092,ZINC)
			_shaft(.135,.101,.303,.060,.43,COPPER).rotation.y = .14
			_shaft(.365,.101,.27,.074,.103,INK).rotation.y = .14
			_shaft(.442,.101,.257,.039,.087,BRASS,7).rotation.y = .14
		2: # Patinated pipe with an open elbow, flange and repair collar.
			_shaft(-.017,.171,0,.139,.683,"#418c99")
			_shaft(-.28,.171,0,.176,.126,RUST)
			_shaft(-.372,.171,0,.174,.077,ZINC)
			_shaft(-.415,.171,0,.113,.022,INK)
			_pin(.22,.225,0,.154,.31,PETROL)
			_pin(.22,.384,0,.183,.098,ZINC)
			_pin(.22,.436,0,.121,.012,INK)
			_shaft(-.038,.171,0,.152,.088,BRASS)
		3: # Crushed radiator with fins still showing through the fan.
			_plate(0,.123,0,.83,.237,.596,INK)
			for i in 7:
				_plate((i-3)*.095,.249,0,.038,.039,.536,STEEL)
			for s in [-1,1]:
				_plate(s*.388,.164,0,.10,.269,.625,"#669698")
				_plate(0,.227,s*.296,.77,.061,.055,ZINC)
			_rim(.297,.206,.264,INK)
			for j in 4:
				var a := PI*.5*j
				_plate(cos(a)*.132,.304,sin(a)*.132,.184,.049,.114,ENAMEL).rotation.y = -.42-a
			_pin(0,.328,0,.08,.085,BRASS,8)
			_pin(-.36,.344,.195,.072,.11,RUST,8)
		4: # Pleated filter in two metal cups. Pivot between the two rims.
			root.position.y = -.262
			_pin(0,.262,0,.241,.418,RUST)
			for k in 10:
				var a := k*TAU/10.
				_plate(.232*sin(a),.26,.232*cos(a),.089,.401,.048,BRASS).rotation.y = a
			_pin(0,.05,0,.272,.1,STEEL,12)
			_pin(0,.474,0,.272,.079,"#7896a0",12)
			_pin(0,.531,0,.151,.055,INK)
			_pin(0,.558,0,.087,.026,RUST,8)
		5: # Tyre and inset five-spoke rim.
			_rim(.148,.245,.532,"#20303a")
			_rim(.218,.236,.337,ZINC)
			for j in 5:
				var a := TAU*j/5.
				_plate(cos(a)*.158,.193,sin(a)*.158,.227,.067,.092,ZINC).rotation.y = .18-a
			_pin(0,.198,0,.125,.118,STEEL)
			_pin(0,.263,0,.069,.055,BRASS,6)
		6: # V engine. Black manifold gap, orange heads and proud air cleaner.
			_plate(0,.192,0,.66,.355,.45,STEEL)
			for s in [-1,1]:
				_plate(0,.352,s*.225,.67,.202,.205,RED).rotation.x = s*.42
				_plate(0,.44,s*.274,.59,.055,.153,COPPER).rotation.x = s*.42
				for x in [-.2,0.,.2]:
					_pin(x,.211,s*.295,.046,.344,ZINC,6).rotation.x = -s*.24
			_pin(.064,.447,0,.22,.149,INK,12)
			_pin(.064,.54,0,.233,.061,ENAMEL,12)
			_pin(.064,.585,0,.084,.048,STEEL,6)
			_shaft(-.388,.213,0,.195,.121,INK)
			_shaft(-.46,.213,0,.106,.069,BRASS)
		7: # Slotted alternator housing and exposed windings.
			_shaft(-.04,.321,0,.267,.56,"#7b658b",12)
			_shaft(.09,.321,0,.276,.146,COPPER,12)
			for j in 8:
				var a := j*PI/4.
				_plate(-.078,.32+.264*cos(a),.264*sin(a),.345,.050,.083,"#b4a7cb").rotation.x = a
			for x in [-.282,.192]:
				_shaft(x,.321,0,.318,.091,STEEL,12)
			_shaft(.253,.321,0,.242,.067,ZINC,12)
			_shaft(.338,.321,0,.14,.161,INK)
			_shaft(.419,.321,0,.079,.056,BRASS,6)
		8: # Broken board, card contacts, raised chip and two tall capacitors.
			_plate(0,.052,0,.811,.075,.636,INK)
			_plate(0,.101,0,.785,.057,.602,"#36926c")
			_plate(-.065,.176,-.052,.31,.104,.285,INK)
			_plate(-.065,.239,-.052,.184,.026,.162,STEEL)
			for s in [-1,1]:
				for j in 4:
					_plate(-.065+.182*s,.146,j*.064-.143,.092,.044,.03,ZINC)
			for j in 6:
				_plate(.079*j-.279,.125,.283,.052,.036,.158,BRASS)
			for z in [-.146,.051]:
				_pin(.267,.23,z,.072,.22,PETROL,8)
				_pin(.267,.35,z,.068,.032,ZINC,8)
			_plate(-.327,.152,.035,.046,.04,.351,BRASS)
		9: # Oxidised compressor with reservoir and a pressure dial.
			_plate(0,.038,0,.668,.074,.428,INK)
			_shaft(0,.283,0,.245,.669,PETROL,12)
			for s in [-1,1]:
				_shaft(s*.311,.283,0,.254,.063,ZINC,12)
				_shaft(s*.352,.283,0,.202,.089,"#45ada7",12)
			_plate(-.063,.522,0,.336,.10,.302,RUST)
			for x in [-.173,.039]:
				_pin(x,.643,0,.08,.172,STEEL,8)
				_pin(x,.716,0,.107,.052,BRASS,8)
			_pin(.235,.528,.023,.045,.193,INK,7)
			_pin(.235,.631,.023,.108,.061,RUST)
			_pin(.235,.665,.023,.082,.018,ENAMEL)
		10: # Cracked cast block with three cylinder bores and a torn gasket.
			_plate(0,.226,0,.771,.416,.45,"#6c7c85")
			_plate(0,.426,0,.857,.066,.506,ZINC)
			for x in [-.275,0.,.275]:
				_pin(x,.46,0,.123,.034,INK)
				for s in [-1,1]:
					_plate(x,.252,s*.246,.168,.187,.073,RUST)
					_plate(x,.173,s*.284,.128,.063,.038,INK)
			for s in [-1,1]:
				_plate(0,.076,s*.215,.881,.111,.153,STEEL)
		11: # Galvanised sheets bent into an open zigzag. One exposed rusty edge.
			_plate(-.052,.048,.041,.623,.071,.44,STEEL).rotation.y = -.19
			_plate(-.011,.113,.063,.617,.05,.36,"#83aab9").rotation.x = -.232
			_plate(-.011,.168,.224,.626,.041,.071,RUST).rotation.x = -.232
			_plate(-.011,.204,-.141,.622,.054,.311,"#638595").rotation.x = .96
			_plate(-.011,.329,-.282,.626,.052,.185,"#a7b4b5").rotation.x = -.265
			_plate(.165,.357,-.304,.231,.023,.065,RUST).rotation.y = .13
			for x in [-.182,.175]:
				_plate(x,.224,-.116,.057,.044,.304,RUST if x<0 else STEEL).rotation.x = .96
		12: # Stripped copper bundle; bent strands and one wire binding.
			for j in 3:
				var a := (j-1)*.205
				var p := _shaft(.004,.111,.097*(j-1),.061,.75,COPPER,7)
				p.rotation.y = -a
				_shaft(-.309,.111,.033*(j-1),.063,.128,RUST,7).rotation.y = -a
				_shaft(.396,.128,.18*(j-1),.052,.138,BRASS,7).rotation = Vector3(0,-a,1.27)
			_shaft(-.012,.13,0,.182,.122,INK).scale.x = .72
			_shaft(-.014,.131,0,.185,.052,ZINC).scale.x = .72
		13: # Stacked porcelain skirts on a threaded pin.
			_pin(0,.313,0,.121,.568,PETROL)
			_pin(0,.055,0,.175,.11,STEEL,8)
			for j in 3:
				_pin(0,.141+j*.143,0,.256-.023*j,.081,ENAMEL if j else "#a68968",12)
			_pin(0,.538,0,.116,.116,STEEL,6)
			_pin(0,.615,0,.087,.056,BRASS,8)
		14:
			_shaft(0,.203,0,.158,.545,PETROL)
			for s in [-1,1]:
				_shaft(s*.277,.203,0,.2,.096,ZINC,10)
				_shaft(s*.331,.203,0,.131,.026,INK,10)
			_pin(0,.358,0,.076,.279,BRASS,8)
			_rim(.519,.166,.268,RED)
			_spokes(.517,.217,2,.058,RED)
			_pin(0,.546,0,.065,.058,ZINC,6)
		15:
			_spring()
		16: # Punched centre, missing tooth and one rusted tooth.
			_rim(.101,.111,.313,"#9bb1ad").scale.y = .94
			for j in 9:
				var a := j*TAU/10.
				_plate(cos(a)*.321,.091,sin(a)*.321,.134,.147,.076,RUST if j==3 else STEEL).rotation.y = -a
			_rim(.158,.089,.16,BRASS)
		17: # Swept blades with broad, pitched tips and a brass boss.
			for j in 3:
				var a := j*TAU/3.
				_plate(cos(a)*.257,.17,sin(a)*.257,.368,.11,.22,"#d59a47").rotation = Vector3(.434,.41-a,0.)
				_plate(cos(a)*.332,.163,sin(a)*.332,.162,.048,.211,BRASS).rotation = Vector3(.434,.41-a,0.)
			_pin(0,.183,0,.136,.294,RUST,12)
			_pin(0,.343,0,.126,.053,BRASS)
			_pin(0,.379,0,.064,.04,INK,6)
		18:
			_rim(.076,.213,.326,STEEL).scale.y = 1.36
			_rim(.071,.088,.155,ZINC).scale.y = 2.
			for j in 8:
				var a := j*TAU/8.
				_pin(cos(a)*.19,.131,sin(a)*.19,.058,.098,ENAMEL,8)
		19: # Bobbin flanges wider than the winding, through-hole and lead.
			_pin(0,.284,0,.233,.422,RUST)
			for j in 4:
				_rim(.136+j*.097,.205,.279,COPPER if j%2 else "#fc9342")
			for y in [.044,.49]:
				_pin(0,y,0,.316,.08,STEEL,12)
			_pin(0,.552,0,.23,.061,ZINC,12)
			_pin(0,.584,0,.122,.044,INK,12)
			_shaft(.13,.103,.266,.033,.438,BRASS,7).rotation.y = -.243
		20: # Shrouded turbine, fluted waist and exposed vanes.
			_shaft(0,.342,0,.274,.687,STEEL,12)
			for x in [-.28,-.147,-.016,.116]:
				_shaft(x,.342,0,.297,.048,ZINC,12)
			_shaft(.272,.342,0,.342,.147,"#306e9d",12)
			_shaft(.36,.342,0,.301,.058,INK,12)
			for j in 7:
				var a := j*TAU/7.
				_plate(.411,.342+.171*cos(a),.171*sin(a),.05,.176,.068,BRASS).rotation.x = a+.48
			_shaft(.437,.342,0,.11,.136,ZINC,10)
		21: # Stock, shank, flukes and the ring for the mooring chain.
			_plate(0,.091,-.033,.117,.157,.786,STEEL)
			_plate(0,.098,-.243,.57,.12,.074,ZINC)
			_rim(.086,.077,.156,BRASS).position.z = -.451
			for s in [-1,1]:
				_plate(s*.171,.091,.297,.416,.134,.103,STEEL).rotation.y = s*.444
				_plate(s*.345,.09,.175,.159,.12,.211,RUST).rotation.y = -s*.36
				_plate(s*.365,.17,.154,.158,.044,.154,ZINC).rotation.y = -s*.36
		22:
			_rim(.102,.291,.389,"#955333")
			_spokes(.115,.432,3,.059,"#cb8644")
			for j in 6:
				var a := j*TAU/6.
				_pin(.421*cos(a),.109,.421*sin(a),.047,.118,BRASS,6)
			_pin(0,.122,0,.117,.232,STEEL)
			_pin(0,.244,0,.078,.062,BRASS,6)
		23:
			# Pump rotor on a cast shoe; a broken casing reveals the copper vanes.
			w._box(root,Vector3(0,.055,0),Vector3(.80,.11,.61),"#31454b")
			var drum := Node3D.new()
			root.add_child(drum)
			drum.position = Vector3(0,.39,0)
			drum.rotation = Vector3(-.18,.44,0)
			for spec in [[0.,.32,.48,"#238f86"],[-.25,.25,.10,"#6bcec2"],[.21,.34,.12,"#ffc25e"],[.275,.277,.04,"#263944"],[.30,.122,.11,"#ef9833"],[.359,.060,.06,"#fff0b0"]]:
				w._cyl(drum,Vector3(0,0,spec[0]),spec[1],spec[2],spec[3],16).rotation.x=PI*.5
			for j in 8:
				var a := j*TAU/8
				w._box(drum,Vector3(.192*cos(a),.192*sin(a),.305),Vector3(.138,.072,.052),"#fd8635" if j%2 else "#ffd26e").rotation.z=a+.30
			for j in 3:
				w._box(drum,Vector3(0,.296,-.18+j*.124),Vector3(.38,.072,.055),"#69cec0")
		24:
			# A violet capacitor with ceramic feet, polarity paint and brass tabs.
			w._cyl(root,Vector3(0,.33,0),.28,.56,"#7b539e",14)
			for h in [.054,.58]:
				w._cyl(root,Vector3(0,h,0),.298,.091,"#42355f",14)
			w._cyl(root,Vector3(0,.632,0),.268,.065,"#ddd9ba",14)
			w._cyl(root,Vector3(0,.203,0),.283,.078,"#c9a3dc",14)
			for side in [-1,1]:
				w._cyl(root,Vector3(side*.127,.69,0),.094,.091,"#ab4732" if side==1 else "#35475b",10)
				w._cyl(root,Vector3(side*.127,.78,0),.061,.12,"#ffbe57",8)
			for j in 4:
				var axis := j*PI*.5+.71
				var p := Vector3(sin(axis)*.277,.399,cos(axis)*.277)
				w._box(root,p,Vector3(.19,.049,.026),"#fff0b8").rotation.y=axis
				if j%2==0:
					w._box(root,p,Vector3(.05,.178,.026),"#fff0b8").rotation.y=axis
	return root

func _spring() -> void:
	# Bend a hexagonal wire into one helix, not a pile of separate hoops.
	var coil := CylinderMesh.new()
	coil.top_radius = .051
	coil.bottom_radius = .051
	coil.height = 1.
	coil.rings = 39
	coil.radial_segments = 6
	var arrays := coil.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var p := points[i]
		var a := p.y*TAU*4.
		var outward := Vector3(0,cos(a),sin(a))
		points[i] = Vector3(p.y*.682,.225,0)+outward*(.174+p.x)+Vector3(0,sin(a),-cos(a))*p.z
		var n := normals[i]
		normals[i] = outward*n.x+Vector3(n.y,n.z*sin(a),-n.z*cos(a))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var spring := MeshInstance3D.new()
	spring.mesh = shape
	spring.material_override = w._mat("#8eb1c1")
	root.add_child(spring)
