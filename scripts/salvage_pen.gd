extends "res://scripts/workshop.gd"

# A retired roll-off bin. No change to the four jump colliders, the landing
# patch or the independent cache, which disappears after its valve is taken.
const STEEL := "#344d5c"
const OXIDE := "#793c2c"
const RED := "#bc5031"

func build(world,footprint:Rect2):
	w=world
	var p:=footprint.get_center()
	site=MeshInstance3D.new()
	site.name="SalvagePen"
	site.position=Vector3(p.x,0,p.y)
	w.stage.add_child(site)
	w._contact(w.stage,site.position,Vector2(4.3,4.2))
	frame=Node3D.new()
	# Ribbed bed lies below the crate, clear of the landing feet.
	box(0.,-.015,0.,2.46,.052,2.38,"#555553")
	for i in [-2,-1,0,1,2]:
		box(0.,.013,i*.388,2.37,.005,.044,STEEL)
	for s in [-1,1]:
		# Flared sides with a folded lip and old runner channels.
		box(s*1.257,.36,0.,.068,.64,2.42,RED).rotation.z=-s*.18
		box(s*1.23,.084,0.,.148,.073,2.45,DARK)
		box(s*1.32,.68,0.,.155,.076,2.52,STEEL)
		for z in [-.77,0.,.77]:
			box(s*1.317,.39,z,.069,.63,.156,OXIDE).rotation.z=-s*.18
		# Both ends have solid, darker kick plates. Fork pockets face the yard.
		box(0.,.328,s*1.216,2.515,.653,.077,OXIDE)
		box(0.,.416,s*1.267,2.47,.405,.045,RED)
		box(0.,.664,s*1.221,2.72,.071,.174,STEEL)
		for x in [-.64,.64]:
			box(x,.104,s*1.278,.43,.192,.075,PLATE)
			box(x,.116,s*1.322,.325,.098,.019,DARK)
		for x in [-1.25,1.25]:
			box(x,.378,s*1.25,.204,.697,.07,STEEL)
			box(x,.722,s*1.194,.305,.068,.36,BRASS)
			drum(x,.759,s*1.194,.083,.012,DARK,8)
	# Retractable towing bail and two pins on the workshop-facing end.
	for s in [-1,1]:
		box(.263*s,.423,1.345,.061,.311,.148,IRON)
		drum(.263*s,.423,1.427,.059,.041,BRASS,8).rotation.x=PI*.5
	drum(0.,.432,1.362,.057,.52,ZINC,8).rotation.z=PI*.5
	bake()
