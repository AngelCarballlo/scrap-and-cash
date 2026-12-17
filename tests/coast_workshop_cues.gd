extends "res://tools/test_input.gd"

const S := Yard.Siding
var w
var y:Yard
var capturing := false
var baseline := false
var output := ""
var aspect := "wide"

func inspect_cue(name_:String, expected:bool):
	var cue:Node3D=w.siding_room.assembly.get_node_or_null(name_)
	check(cue!=null and cue.is_visible_in_tree()==expected,"Visible 3D cue %s = %s" % [name_,expected])

func inspect_no_words():
	for node in w.siding_room.assembly.find_children("*","Label3D",true,false):
		check(not node.is_visible_in_tree() or node.text.is_empty(),"No visible instructional label: "+node.text)

func capture(name_:String):
	if not capturing:
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	var filename: String = output.path_join("%s-%s-%s.jpg" % ["before" if baseline else "after",aspect,name_])
	var pic:Image=root.get_texture().get_image()
	check(pic!=null and pic.save_jpg(filename,.88)==OK,"Save "+filename)

func enter(id:int) -> bool:
	y.position=S.DOORS[id]+Vector2.DOWN*.48
	return y.enter_siding(id)

func exercise():
	var flags := OS.get_cmdline_user_args()
	capturing="capture" in flags
	baseline="baseline" in flags
	aspect="small" if "small" in flags else ("portrait" if "portrait" in flags else "wide")
	root.size=Vector2i(320,568) if aspect=="small" else Vector2i(390,844) if aspect=="portrait" else Vector2i(1056,594)
	if capturing:
		output=flags[flags.find("capture")+1]
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.state.field.seed_value=61374
	game.save_path="user://coastal-cues-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	y=game.state
	w=game.world
	w.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if capturing else SubViewport.UPDATE_DISABLED
	y.zone=3
	y.ridge_open=true
	y.boat.repaired=true
	y.day=6
	y.day_clock=Yard.DAY_LIMIT*.3
	y.arms_port_day=2
	y.central_awake=true
	y.intro_step=Yard.Intro.DONE
	y.tool=3
	y.energy=100
	# All guidance must still work with static reduced-motion cues.
	y.reduced=true

	check(enter(S.LIGHT),"Enter optics")
	await frames(4)
	if not baseline:
		inspect_no_words()
		inspect_cue("OpticsApproach",true)
		inspect_cue("LensLive",false)
		var left:MeshInstance3D=w.siding_room.assembly.get_node_or_null("OpticsFootplateLeft")
		var right:MeshInstance3D=w.siding_room.assembly.get_node_or_null("OpticsFootplateRight")
		check(left!=null and right!=null and left.position.x<=S.OPTICS_MARK.x-.63 and right.position.x>=S.OPTICS_MARK.x+.63,"Optics entry shows footplates clear of the centered robot")
		check(w.siding_room.knobs.is_empty(),"Still only walking activates optics")
	await capture("optics-entry")
	for i in 18:
		y.walk_inside(Vector2.UP,1./60.)
	await frames(4)
	check(y.station_open(S.LIGHT),"Optics alignment still opens the exterior")
	if not baseline:
		inspect_no_words()
		inspect_cue("OpticsApproach",false)
		inspect_cue("LensLive",true)
	await capture("optics-lit")
	y.room_position=S.EXIT
	y.leave_siding()
	check(not y.indoors,"Exit optics")
	await frames(4)

	check(enter(S.LOFT),"Enter rigging")
	await frames(4)
	if not baseline:
		inspect_no_words()
		inspect_cue("HaulApproach",true)
		inspect_cue("HaulLane",false)
		inspect_cue("HaulLatched",false)
	await capture("rigging-entry")
	y.room_position=S.LOFT_HOOK
	y.operate_station(0)
	for i in 13:
		y.walk_inside(Vector2.RIGHT,1./60.)
	await frames(4)
	check(w.siding_room.haul_rope.is_visible_in_tree() and not y.station_open(S.LOFT),"Still needs hooked physical pull")
	if not baseline:
		inspect_no_words()
		inspect_cue("HaulApproach",false)
		inspect_cue("HaulLane",true)
		inspect_cue("HaulLatched",false)
	await capture("rigging-tension")
	for i in 85:
		y.walk_inside(Vector2.RIGHT,1./60.)
	await frames(4)
	check(y.station_open(S.LOFT) and not w.siding_room.haul_rope.is_visible_in_tree(),"Rigging still releases the rope and unlocks the route")
	if not baseline:
		inspect_no_words()
		inspect_cue("HaulLane",false)
		inspect_cue("HaulLatched",true)
	await capture("rigging-latched")
	y.room_position=S.EXIT
	y.leave_siding()
	check(not y.indoors,"Exit rigging")
	await frames(4)

	if capturing:
		game.queue_free()
		await frames(2)
		print("Coastal artwork rendered ",aspect)
		quit(int(failed))
		return
	# The other IDs must not accidentally acquire coastal cues.
	check(enter(S.GRID),"Enter neighbouring workshop")
	await frames(4)
	check(w.siding_room.assembly.get_node_or_null("OpticsApproach")==null and w.siding_room.assembly.get_node_or_null("HaulApproach")==null,"Coastal cues do not appear in distribution")
	game.queue_free()
	await frames(2)
	print("Coastal workshop cues ",aspect," ","FAIL" if failed else "PASS")
	quit(int(failed))
