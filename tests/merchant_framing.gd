extends "res://tools/test_input.gd"

var w
var yard

func screen(world_point: Vector3) -> Vector2:
	return w.global_position+w.cam.unproject_position(world_point)*w.size/Vector2(w.viewport.size)

func visor_rect() -> Rect2:
	var head: Node3D = w.art.head
	var box := Rect2(screen(head.to_global(Vector3(-.25,-.14,.29))),Vector2.ZERO)
	for x in [-.25,.25]:
		for y in [-.14,.14]:
			box = box.expand(screen(head.to_global(Vector3(x,y,.29))))
	return box

func player_head_rect() -> Rect2:
	var head: Node3D = w.gait.head
	var box := Rect2(screen(head.to_global(Vector3(-.35,-.10,-.28))),Vector2.ZERO)
	for x in [-.35,.35]:
		for y in [-.10,.48]:
			for z in [-.28,.28]:
				box = box.expand(screen(head.to_global(Vector3(x,y,z))))
	return box

func line_label(card: Control, copy: String) -> Label:
	for node in card.find_children("*","Label",true,false):
		if node.text==copy:
			return node
	return null

func exercise():
	var flags := OS.get_cmdline_user_args()
	root.size = Vector2i(320,568) if "small" in flags else Vector2i(390,844) if "portrait" in flags else Vector2i(1056,594)
	game = load("res://main.tscn").instantiate()
	game.play_cutscenes = false
	game.save_path = "user://merchant-framing-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	w = game.world
	w.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	yard = game.state
	yard.intro_step = yard.Intro.DONE
	yard.reduced = "reduced" in flags
	yard.day = 3
	yard.zone = 1
	yard.arms_port_day = 2 if not "broken" in flags else 0
	yard.position = yard.ARMS_PORT
	yard.visit_time = 3.
	w.snap_camera_next = true
	await frames(4)
	game.arms_port_menu()
	await frames(70)
	var last_button := Rect2()
	var before_shop := Vector3.ZERO
	for i in game.MERCHANT_LINES.size():
		var card := game.overlay.get_node("Card") as Control
		var panel := card.get_node("ModalPanel") as Panel
		var next := card.get_node_or_null("MerchantNext") as Button
		check(next!=null and not yard.merchant_intro_seen and game.merchant_line==i,"Exactly one activation advances one line (%d)"%i)
		if next==null:
			break
		var copy: String = game.MERCHANT_BROKEN_GREETING if i==0 and yard.arms_port_day==0 else game.MERCHANT_LINES[i]
		var line := line_label(card,copy)
		check(is_instance_valid(line),"Original line %d remains in full"%i)
		var view: Rect2 = game.get_global_rect()
		var bubble := panel.get_global_rect()
		var visor := visor_rect()
		var physical_scale := minf(root.size.x/view.size.x,root.size.y/view.size.y)
		var speaker := card.get_node("ModalTitle") as Label
		if root.size.x==320:
			check(not speaker.visible,"Compact footer omits the optional name rather than making it tiny")
		else:
			check(speaker.visible and speaker.get_theme_font_size("font_size")*physical_scale>=11.,"Full layout keeps the speaker name at a readable size")
		print("frame %d view=%s visor=%s panel=%s ratio=%.3f"%( [i,view,visor,bubble,bubble.get_area()/view.get_area()] ))
		check(card.visible and view.grow(-8.).encloses(bubble),"Dialogue card fits within safe logical margins")
		check(view.grow(-9.).encloses(visor),"Visor fully on screen")
		check(not bubble.grow(24.).intersects(visor),"Dialogue leaves breathing room around visor")
		check(not visor.intersects(player_head_rect()),"The player's shoulder/helmet does not eclipse the visor")
		var head: Node3D = w.art.head
		check(head.global_basis.z.dot((w.cam.position-head.global_position).normalized())>.49,"Actual amber eyes face the player")
		check(not (w.art.faces["unsure"] as Node3D).visible,"Show the visor's eyes, not a generic question mark")
		check(visor.size.x*physical_scale>=39.,"Merchant eyes readable in framing")
		check(bubble.get_area()/view.get_area() <= (.21 if root.size.x<root.size.y else .083),"Dialogue takes less of the screen")
		if last_button.has_area():
			check(last_button.position.distance_to(next.get_global_rect().position)<2. and last_button.size.distance_to(next.get_global_rect().size)<2.,"Continue does not jump under the finger")
		last_button = next.get_global_rect()
		check(next.get_global_rect().size.y*physical_scale>=43.,"Continue has touch-sized hitbox")
		if is_instance_valid(line):
			var fontsize := line.get_theme_font_size("font_size")
			var measured := line.get_theme_font("font").get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.,line.size.x-4.),fontsize)
			check(fontsize*line.get_global_transform().get_scale().y*physical_scale>=14.5 and measured.y<=line.size.y+.5,"Readable complete line %d"%i)
			check(bubble.encloses(line.get_global_rect()) and not line.get_global_rect().intersects(next.get_global_rect()),"Copy and continue inside bubble without overlap")
		before_shop = w.cam.position
		await _touch_button(next)
		if i==0 and not yard.reduced:
			check(w.merchant_scare_time>=0. and not card.visible,"Original scare triggers once and clears UI")
			await _touch_button(next)
			check(game.merchant_line==1,"Touch cannot skip a line during the scare")
			await frames(30)
			check(w.merchant_spanner.visible and w.worker.rotation.x>.28,"Merchant throw and hero dodge remain readable as separate poses")
			await frames(56)
			check(w.merchant_scare_time<0. and card.visible and not w.merchant_spanner.visible,"Scare recovers before next step")
		else:
			await frames(19)
			if i==0:
				check(w.merchant_scare_time<0. and not w.merchant_spanner.visible and card.visible,"Reduced motion keeps the dialogue and skips the throw")
			if i==1:
				check(absf(w.art.arm.rotation.z) < .01 if yard.reduced else w.art.arm.rotation.z>.55,"A natural arm cue on the coast line, disabled in reduced motion")
		if i==1 and "resize" in flags:
			root.size = Vector2i(1056,594) if root.size.x<root.size.y else Vector2i(320,568)
			last_button = Rect2()
			await frames(25)
	check(yard.merchant_intro_seen and w.merchant_scene and game.overlay.find_child("MerchantNext",true,false)==null,"Final touch opens shop without replay")
	check(game.overlay.find_children("*","Button",true,false).size()==4,"Shop has all three offers and close")
	check(w.cam.position.distance_to(before_shop)<.12,"Camera holds its angle as shop opens")
	check(not (game.overlay.get_node("Card/ModalPanel") as Panel).get_global_rect().intersects(visor_rect()),"The store still leaves visor visible")
	var persisted = yard.get_script().new()
	check(persisted.restore(yard.snapshot()) and persisted.merchant_intro_seen,"Dialogue completed flag survives save/load")
	var close := game.overlay.find_child("CloseModal",true,false) as Button
	await _touch_button(close)
	check(game.overlay_name=="" and not w.merchant_scene,"Close hands camera/control back")
	yard.day = 5
	yard.visit_time = 3.
	game.arms_port_menu()
	await frames(6)
	check(yard.merchant_intro_seen and game.overlay.find_child("MerchantNext",true,false)==null and game.overlay.find_children("*","Button",true,false).size()==4,"Later visits go straight to the same store")
	game.queue_free()
	await frames(2)
	print("Merchant framing ",root.size," ","FAIL" if failed else "PASS")
	quit(int(failed))
