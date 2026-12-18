extends "res://tools/test_input.gd"

var yard
var world

func measure(label: Label, panel: Control, tag: String, min_pixels := 14.5) -> void:
	var viewport: Rect2 = game.get_global_rect()
	var actual := minf(root.size.x/viewport.size.x,root.size.y/viewport.size.y)
	var font := label.get_theme_font("font")
	var point := label.get_theme_font_size("font_size")
	var visual := absf(label.get_global_transform().get_scale().y)*actual*point
	var rect := label.get_global_rect()
	var card := panel.get_global_rect()
	check(label.is_visible_in_tree() and not label.text.is_empty(),tag+": copy visible")
	check(viewport.grow(-5.).encloses(card),tag+": card fits viewport")
	check(card.grow(.5).encloses(rect),tag+": text stays inside card")
	check(visual>=min_pixels,tag+": effective glyph size %.1f px < %.1f px"%[visual,min_pixels])
	var measured := font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point) if label.autowrap_mode==TextServer.AUTOWRAP_OFF else font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.,label.size.x-1.),point)
	var rows := maxi(1,label.get_line_count())
	var spacing := label.get_theme_constant("line_spacing")*(rows-1)
	check(measured.x<=label.size.x+1. and measured.y+spacing<=label.size.y+2.,tag+": full text bounds "+str(measured)+" for "+str(label.size))
	check(label.get_visible_line_count()>=rows,tag+": no hidden or trimmed line")
	print(tag,": ",snappedf(visual,.1),"px, ",rows," line(s), ",label.text)

func fit_stack() -> void:
	var previous:Rect2
	for card: Control in [game.status_panel,game.intro_card,game.gain_pill]:
		if not card.is_visible_in_tree():
			continue
		var next:=card.get_global_rect()
		if previous.has_area():
			check(next.position.y>=previous.end.y+2.,"HUD bubbles do not overlap")
		previous=next

func wait_hud() -> void:
	await frames(2)
	game._hud()
	await frames(1)

func shown_event(event: String, value: int, part: int, tag: String, on_rail := false) -> void:
	# Deterministic fixtures at the real state → controller event boundary;
	# other cases above and below actually move, load, dispatch and use touch.
	game.shift_notice_time=0.
	game.receipt_time=0.
	yard._emit(event,value,part)
	game._flush_event()
	await wait_hud()
	if on_rail:
		measure(game.status_label,game.status_panel,tag)
	else:
		measure(game.receipt,game.gain_pill,tag)
	fit_stack()

func check_modal_notices() -> void:
	yard.position = yard.HOME
	yard.bag[0] = 2
	game._show_backpack()
	await frames(3)
	var menu = game.cargo_menu
	check(is_instance_valid(menu) and not menu.notice.visible,"No empty cargo feedback stripe")
	var grab: Vector2 = menu.slots[0].control.get_global_rect().get_center()
	var drop := Vector2(grab.x,menu.lanes[0].get_global_rect().end.y+21.)
	touch(grab,8,true)
	var drag := InputEventScreenDrag.new()
	drag.index=8
	drag.position=drop
	root.push_input(drag,true)
	touch(drop,8,false)
	await frames(3)
	check(yard.bag[0]==1 and yard.ground_drops.size()==1,"Actual backpack drag still puts one piece in the world")
	measure(menu.note,menu.notice,"backpack: deliberate drop")
	check(not menu.notice.get_global_rect().intersects(menu.lanes[0].get_global_rect()),"Backpack feedback stays outside the inventory grid")
	var hint := menu.get_node("CargoHint") as Label
	check(not hint.visible or not hint.get_global_rect().intersects(menu.notice.get_global_rect()),"Backpack feedback does not overlap its helper")
	game._close()
	await frames(2)

	yard.day=3
	yard.arms_port_day=2
	yard.merchant_intro_seen=true
	yard.visit_time=4.
	yard.position=yard.ARMS_PORT
	yard.cash=0
	game.arms_port_menu()
	await frames(3)
	var card := game.overlay.get_node("Card") as Control
	var stock := card.find_children("*","Button",true,false)
	var first: Button
	for control in stock:
		if control.text.begins_with("Comprar ·"):
			first=control
			break
	check(is_instance_valid(first),"Visible merchant stock remains interactive when short on money")
	if first:
		await _touch_button(first)
		var copy := card.get_node_or_null("MerchantFundsNotice/MerchantFundsCopy") as Label
		check(is_instance_valid(copy),"Tapping an unaffordable purchase shows the deficit")
		if copy:
			measure(copy,copy.get_parent(),"shop: purchase refused")
			check("Faltan" in copy.text and yard.cash==0,"Deficit keeps semantics and does not charge")
			check(copy.get_parent().get_global_rect().end.y<first.get_parent().get_global_rect().position.y,"Deficit stays above the merchant's stock")
	game._close()
	await frames(2)

func exercise():
	var flags := OS.get_cmdline_user_args()
	root.size = Vector2i(1056,594)
	if "small" in flags:
		root.size=Vector2i(320,568)
	elif "tiny-wide" in flags:
		root.size=Vector2i(568,320)
	elif "portrait" in flags:
		root.size=Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.play_cutscenes = false
	game.save_path = "user://notice-readability-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(4)
	yard = game.state
	world = game.world
	world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	yard.reduced = "reduced" in flags
	measure(game.intro_title,game.intro_card,"new game objective")
	measure(game.intro_line,game.intro_card,"new game instruction")
	yard.position = yard.piece_at(0)
	var was: int = yard.kg()
	yard.walk_and_collect(Vector2.RIGHT,.02)
	game._flush_event()
	await wait_hud()
	check(yard.kg()>was,"Actual walkover collected scrap")
	check(not game.gain_pill.visible and game.shift_notice_time<=0.,"Walk-over pickup still does not spam weight notices")
	yard.position = yard.SCALE
	world.snap_camera_next=true
	game._start_action("press")
	await wait_hud()
	check(yard.mass_pending>0 and yard.kg()==0,"Actual Mandíbula loading moved the haul")
	measure(game.status_label,game.status_panel,"press progress")
	measure(game.intro_line,game.intro_card,"tutorial during processing",15.)
	check(game.intro_line.get_line_count()==1 and "recogiendo" in game.intro_line.text,"Press suggestion stays on one legible line")
	if root.size==Vector2i(320,568):
		var head := world.machine.find_child("MandibulaHeader",true,false) as Node3D
		var point: Vector2 = world.cam.unproject_position(head.to_global(Vector3(0,.34,0)))*world.size/Vector2(world.viewport.size)+world.global_position
		var viewport: Rect2 = game.get_global_rect()
		var hint: Rect2 = game.intro_card.get_global_rect()
		var actual := minf(root.size.x/viewport.size.x,root.size.y/viewport.size.y)
		check(viewport.has_point(point) and not hint.has_point(point),"Press header remains in the picture outside the 320 tutorial card")
		print("Clearance from tutorial to press header: ",snappedf((point.y-hint.end.y)*actual,.1),"px")
	measure(game.intro_title,game.intro_card,"processing title and progress")
	check("2/3" in game.intro_title.text and game.intro_title.get_line_count()==1,"Processing title keeps 2/3 with its action without shrinking")
	fit_stack()
	yard.tick(10.)
	game._flush_event()
	await wait_hud()
	measure(game.receipt,game.gain_pill,"paid haul receipt")
	measure(game.intro_line,game.intro_card,"boot savings after sale")
	var progress := ("● %d / %d" % [yard.cash,yard.INTRO_GOAL]).replace(" "," ")
	check(progress in game.intro_line.text,"Boot savings shows the currency, amount, slash and target as one unbreakable group")
	fit_stack()

	yard.day=2
	yard.intro_step=yard.Intro.DONE
	yard.position=yard.ARMS_PORT
	yard.arms_port_day=0
	await wait_hud()
	check("Repara el puerto" in game.intro_title.text,"Day two port mission is still the target")
	measure(game.intro_line,game.intro_card,"day two mission",15.)
	check(Yard.money(yard.ARMS_PORT_PRICE).replace(" "," ") in game.intro_line.text,"Port cost keeps its currency symbol and number together")
	yard.zone=1
	yard.position=yard.Road.GATES[1]
	await wait_hud()
	measure(game.gate_name,game.gate_card,"object-anchored gate name")
	measure(game.gate_hint,game.gate_card,"object-anchored gate lock",15.)
	measure(game.gate_cost,game.gate_card,"object-anchored gate cost",15.)
	check("Palanca N2" in game.gate_hint.text,"Gate keeps the tool and tier as one unit")
	check(Yard.money(yard.price("zone")).replace(" "," ") in game.gate_cost.text,"Gate price keeps its currency symbol and number together")
	check(not game.gate_name.get_global_rect().intersects(game.gate_cost.get_global_rect()),"Gate price never overlaps its title")

	yard.arms_port_day=2
	yard.cash=0
	yard.position=yard.Freight.STATIONS[0]+Vector2(0,1.3)
	await wait_hud()
	check("freight_0" in game._available_objects(),"Real station target available")
	game._start_action("freight_0")
	await wait_hud()
	measure(game.status_label,game.status_panel,"freight rejected - price")
	yard.freight.open_mask|=1
	game.shift_notice_time=0.
	yard.bag[0]=4
	await wait_hud()
	measure(game.status_label,game.status_panel,"freight can send - weight")
	game._start_action("freight_0")
	await wait_hud()
	check(yard.kg()==0 and yard.freight.jobs.size()==1,"Actual freight input ships exactly one load")
	check(not game.status_panel.visible,"Active shipment receipt replaces the matching station's duplicate transit notice")
	measure(game.receipt,game.gain_pill,"freight confirmation")
	check("4 kg" in game.receipt.text and "prensa" in game.receipt.text,"Visible confirmation preserves actual weight and destination")
	fit_stack()

	yard.freight.open_mask|=2
	yard.freight.dispatch(1,7,130)
	yard.zone=2
	yard.position=yard.Freight.STATIONS[1]+Vector2(0,1.3)
	await wait_hud()
	measure(game.status_label,game.status_panel,"other station retains its own transit notice")
	check("T-02" in game.status_label.text and game.gain_pill.visible,"Unrelated busy station does not hide its status or the receipt")
	yard.zone=1
	yard.position=yard.Freight.STATIONS[0]+Vector2(0,1.3)
	yard._emit("loader_charged",35,-1)
	game._flush_event()
	await wait_hud()
	measure(game.status_label,game.status_panel,"priority battery notice remains visible")
	check("Pala" in game.status_label.text and game.gain_pill.visible,"Unrelated temporary status still coexists with the shipment receipt")
	game.shift_notice_time=0.
	yard._emit("drink",24,-1)
	game._flush_event()
	await wait_hud()
	measure(game.status_label,game.status_panel,"non-shipment receipt does not hide transit status")
	check("energía" in game.receipt.text and game.gain_pill.visible,"Different receipt still coexists with ongoing status")
	game.receipt_time=0.
	await wait_hud()
	measure(game.status_label,game.status_panel,"station transit outlasts confirmation")
	fit_stack()

	yard.position = Vector2(9,8)
	yard.energy=0
	await wait_hud()
	measure(game.intro_line,game.intro_card,"exhaustion - route to rest")
	yard.energy=100
	yard.day=1
	yard.central_awake=true
	yard.phase="night"
	yard.watch.told=false
	for i in 4:
		game.tale_time=4.*i+.5
		game._story_frame(0.)
		await wait_hud()
		measure(game.line,game.narrator,"first watch %d"%i)
	check(game.narrator.visible,"First night story preserved")
	game._end_story()
	await wait_hud()
	check(not game.narrator.visible,"Story still dismisses")
	yard.phase="day"
	yard.central_awake=false
	yard.position=Vector2(12.,8.)
	yard.day=4
	yard.arms_port_day=2
	yard.last_shift={"repelled":23,"protected":3240}
	await shown_event("dawn",1845,-1,"ordinary dawn: attacks and loss",true)
	measure(game.receipt,game.gain_pill,"ordinary dawn: protected cash")
	yard.day=3
	await shown_event("dawn",0,-1,"merchant dawn: port notice",true)
	check(game.status_label.text==game.MERCHANT_NOTICE,"Existing invitation/visit cadence does not change")
	await shown_event("loader_charged",35,-1,"loader battery feedback",true)
	await shown_event("cash_arrived",0,-1,"vault full: pending payout")
	await shown_event("freight_waiting",8,-1,"secondary hopper occupied")
	for index in game.Shore.CACHE_NAMES.size():
		await shown_event("cache_opened",999,index,"cache reward %d"%index,true)
		var portrait := game.status_panel.get_node_or_null("InstalledPart") as TextureRect
		var title := game.status_panel.get_node_or_null("InstalledName") as Label
		check(portrait!=null and portrait.is_visible_in_tree() and portrait.texture!=null,"real reward portrait for cache %d"%index)
		check(title!=null and title.text==game.Shore.CACHE_NAMES[index],"installed part name %d"%index)
		if portrait and title:
			if "tiny-wide" in flags:
				var px: float = minf(root.size.x/game.size.x,root.size.y/game.size.y)*portrait.get_global_rect().size.y
				print("Portrait ",index,": ",snappedf(px,.1),"px")
				check(px>=40.,"short landscape: mechanical portrait stays at least 40 px high")
			if root.size==Vector2i(320,568):
				var scale_: float = minf(root.size.x/game.size.x,root.size.y/game.size.y)
				var rail: Rect2 = game.status_panel.get_global_rect()
				for row: Label in [title,game.status_label]:
					var face := row.get_theme_font("font")
					var point := row.get_theme_font_size("font_size")
					var advance := face.get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x
					var row_scale: float = row.get_global_transform().get_scale().x
					var clearance: float = (rail.end.x-row.get_global_rect().position.x-advance*row_scale)*scale_
					check(clearance>=7.0,"receipt right margin after shaped advance %.2fpx for #%d"%[clearance,index])
				if game.reward_badge.visible:
					var badge: Label = game.reward_badge
					var box := badge.get_global_rect()
					var badge_advance := badge.get_theme_font("font").get_string_size(badge.text,HORIZONTAL_ALIGNMENT_LEFT,-1,badge.get_theme_font_size("font_size")).x
					var badge_end := box.get_center().x+badge_advance*badge.get_global_transform().get_scale().x*.5
					var gap: float = (minf(title.get_global_rect().position.x,game.status_label.get_global_rect().position.x)-badge_end)*scale_
					var start := box.get_center().x-badge_advance*badge.get_global_transform().get_scale().x*.5
					print("Badge #",index," text clearance: ",snappedf(gap,.01),"px at ",root.size)
					check(gap>=7.0,"badge-to-copy clearance after shaped advance %.2fpx for #%d"%[gap,index])
					check((start-rail.position.x)*scale_>=6.0,"badge left edge stays away from card border")
			measure(title,game.status_panel,"installed name %d"%index)
			check(title.accessibility_name.begins_with("Mejora permanente instalada") and title.accessibility_name.contains(game.Shore.CACHE_REWARDS[index]),"screen reader receives installed name and effect")
			var slice := portrait.texture as AtlasTexture
			check(slice!=null and slice.region==Rect2(index%5*80,index/5*80,80,80),"cache %d shows its own model"%index)
			check(game.reward_badge.visible==(index<4 or index in [8,9,10,11]),"no lost secondary crane part or vehicle blueprint")
			if game.reward_badge.visible:
				check(game.status_panel.get_global_rect().grow(.5).encloses(game.reward_badge.get_global_rect()),"secondary mark inside receipt")
			check(title.get_line_count()==1 and not portrait.get_global_rect().intersects(title.get_global_rect()),"name and icon separated")
			check(not portrait.get_global_rect().intersects(game.status_label.get_global_rect()),"effect stays beside the icon")
			check(portrait.mouse_filter==Control.MOUSE_FILTER_IGNORE and game.status_panel.mouse_filter==Control.MOUSE_FILTER_IGNORE,"receipt does not consume movement")
		check(game.status_label.text==game.Shore.CACHE_REWARDS[index] and game.status_label.get_line_count()==1 and not game.gain_pill.visible,"single effect, not a payment or another card")
	await check_modal_notices()
	yard.day=2
	yard.arms_port_day=0
	if "rotate" in flags:
		var old:=root.size
		root.size=Vector2i(old.y,old.x)
		await frames(4)
		await wait_hud()
		measure(game.intro_line,game.intro_card,"objective after rotation")
	print("Legacy notice readability ",root.size," ","FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(int(failed))
