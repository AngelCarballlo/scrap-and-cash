extends "res://scripts/workshop.gd"

# Fixed work in the substation, not loose inventory or a second loader cell.
const RED := "#b34b34"
const PORCELAIN := "#bedbd6"
const COPPER := "#d47744"
const BLUE := "#305977"
const RIB_TINT := "#658a9b"

func stores(world):
	# These two footprints sit between the landfill box and the depot in
	# the scatter registry. Preserve that order as well as the dimensions.
	place(world,Vector2(54,-8),"CablePayoff",Vector2(1.38,2.82))
	_reel()
	bake()
	place(world,Vector2(36,3),"StationBattery",Vector2(1.38,2.82))
	_cells()
	bake()

func _reel():
	# Cable pays off an upright reel, turns through the porcelain rollers,
	# then around the front sheave and down into the covered duct.
	for s in [-1,1]:
		box(s*.52,.119,0,.173,.223,2.76,IRON)
		for z in [-1.251,1.251]:
			box(s*.515,.105,z,.314,.189,.284,PLATE)
			drum(s*.515,.21,z,.072,.072,ZINC,6)
	box(.0,.211,.087,1.20,.077,2.45,PLATE)
	drum(0,.255,-.57,.632,.205,IRON,18)
	drum(0,.357,-.57,.675,.066,ZINC,18)
	for i in 5:
		drum(0,.442+i*.131,-.57,.538,.124,COPPER if i%2 else "#ac5331",18)
	# Open spokes and a brake dog, unlike the solid drum of a collectible.
	drum(0,.495,-.57,.373,.922,DARK)
	drum(0,.959,-.57,.548,.043,IRON,18)
	for i in 3:
		box(0,1.009,-.57,1.242,.07,.123,BLUE).rotation.y=TAU*i/6.+.37
	hoop(Vector3(0,1.011,-.57),.587,.133,ZINC)
	drum(0,1.037,-.57,.202,.085,BLUE)
	drum(0,1.107,-.57,.106,.084,BRASS,6)
	box(.079,1.152,-.57,.336,.047,.059,CREAM).rotation.y=-.63
	beam(Vector3(.525,.584,-.617),Vector3(.197,.584,.409),.064,COPPER)
	beam(Vector3(.197,.584,.409),Vector3(0,.584,.548),.064,COPPER)
	beam(Vector3(0,.584,.548),Vector3(0,.584,1.003),.064,COPPER)
	for s in [-1,1]:
		var x:float=s*.185
		var z:=.54 if s<0 else .711
		drum(x,.456,z,.105,.431,IRON,8)
		drum(x,.572,z,.137,.201,PORCELAIN,10)
		for h in [.472,.681]:
			drum(x,h,z,.165,.066,ZINC,10)
		drum(x,.74,z,.062,.082,IRON,6)
		box(s*.326,.386,1.017,.111,.364,.474,BLUE)
	box(0,.255,1.211,.472,.038,.251,DARK)
	drum(0,.464,1.024,.116,.716,PLATE).rotation.z=PI*.5
	hoop(Vector3(.0,.46,1.024),.128,.058,COPPER).rotation.z=PI*.5
	beam(Vector3(0,.481,1.15),Vector3(0,.244,1.15),.062,COPPER)

func _cells():
	# A bank of four ceramic jars. A heavy common yoke keeps them captive;
	# feed and return terminate in opposite corners of the rack.
	for s in [-1,1]:
		box(0,.093,s*1.14,1.347,.199,.31,IRON)
		box(0,.387,s*1.306,1.263,.44,.073,BLUE)
		for k in 4:
			box((k-1.5)*.244,.369,s*1.354,.142,.068,.067,ZINC)
		box(s*.562,.516,0,.116,.07,2.624,PLATE)
	box(0,.183,0,1.273,.149,2.723,PLATE)
	for i in 4:
		var z:float=(i-1.5)*.59
		box(0,.515,z,1.011,.567,.555,PORCELAIN)
		box(0,.808,z,1.051,.078,.565,IRON)
		var side:=1. if i%2 else -1.
		for s in [-1,1]:
			drum(.313*s,.868,z,.138,.066,RED if side==s else ZINC,10)
			drum(.313*s,.934,z,.07,.108,CREAM,6)
		if i!=3:
			box(.313*side,.932,z+.295,.142,.068,.745,COPPER)
	hoop(Vector3(.0,.895,1.235),.134,.049,ZINC).rotation.x=PI*.5
	box(0,.924,0,.122,.066,2.637,BLUE)
	for s in [-1,1]:
		box(0,.637,s*1.261,.114,.59,.068,BLUE)
		box(.451,.932,s*.885,.366,.068,.119,COPPER)
		drum(.611,.528,s*.885,.064,.824,IRON,8)
		for y in [.364,.785]:
			drum(.611,y,s*.885,.076,.062,CREAM,8)
	# Folded-back ventilated guard along the coast-facing edge.
	box(-.545,.731,0,.057,.788,2.68,BLUE).rotation.z=.228
	for i in 6:
		box(-.627,.923,(i-2.5)*.408,.065,.242,.076,RIB_TINT).rotation.z=.228
	drum(-.633,1.115,0,.045,2.746,ZINC,8).rotation.x=PI*.5

func feed(world,at:Vector2):
	place(world,at,"PorcelainFeeder",Vector2(2.38,1.43))
	for x in [-.91,.91]:
		box(x,.144,0,.298,.307,1.391,PLATE)
		for z in [-.55,.55]:
			drum(x,.312,z,.082,.068,ZINC,6)
	box(0,.323,0,2.368,.146,.972,BLUE)
	for i in 3:
		var x:float=(i-1)*.689
		drum(x,.434,0,.252,.123,IRON)
		drum(x,.778,0,.128,.672,BLUE,10)
		for j in 3:
			taper(x,.569+j*.18,0,.233,.148,.112,"#ecf1e5",10)
		drum(x,1.102,0,.14,.121,PLATE,8)
		drum(x,1.203,0,.081,.146,CREAM,6)
		# A copper leg emerges from each gland behind its porcelain stack.
		drum(x,.493,-.356,.141,.232,IRON,8)
		drum(x,.85,-.356,.057,.597,COPPER,8)
		beam(Vector3(x,1.11,-.356),Vector3(x,1.18,.0),.078,COPPER)
	box(0,1.166,0,1.67,.076,.184,COPPER)
	# Cover the flush bus between feeder and hall. Loose copper windings
	# can occupy the same paving; leave no bare conductor between them.
	beam(Vector3(.761,1.166,0),Vector3(.952,1.114,.223),.077,COPPER)
	drum(.952,.647,.223,.055,.961,COPPER,8)
	drum(.952,.412,.223,.134,.132,IRON,10)
	drum(.952,.119,.223,.112,.235,IRON,8)
	_duct(Vector2(.952,.223),Vector2(1.548,.223))
	_duct(Vector2(1.548,.223),Vector2(2.946,-1.154))
	_duct(Vector2(2.946,-1.154),Vector2(4.211,-1.154))
	bake()

func _duct(a:Vector2,b:Vector2):
	var p:=(a+b)*.5
	var span:=a.distance_to(b)
	var yaw:=atan2(b.x-a.x,b.y-a.y)
	box(p.x,0,p.y,.19,.013,span+.057,"#343f42").rotation.y=yaw
	box(p.x,.008,p.y,.143,.005,span+.028,"#434d4d").rotation.y=yaw
