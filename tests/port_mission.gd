extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://port-mission-%d.json" % Time.get_ticks_usec()
	root.size = Vector2i(390,844)
	root.add_child(game)
	await process_frame
	var y: Yard = game.state
	y.begin_intro()
	y.cash = Yard.INTRO_GOAL
	y.position = Yard.ARMS_PORT
	check(y.land(y.position) and not y.repair_arms_port(),"Port is on starter land but boots and day two come first")
	y.position = Yard.SHOP
	y.intro_step = Yard.Intro.BOOTS
	check(y.buy("boots"),"Day one is about acquiring the starter boots")
	game._hud_guide(false)
	check(not game.intro_card.visible,"No second-day mission on the first day")
	y.day = 2
	y.energy = 100
	y.tool = 1
	y.mass_total = 35
	y.cash = 550
	y.position = Yard.Road.GATES[0]
	check(y.requirement("zone").contains("puerto") and not y.begin_work() and y.cash==550,"No unlocking the west before repairing the port")
	game._hud_guide(false)
	check(game.intro_card.visible and game.intro_title.text.contains("Repara el puerto"),"The second day shows the port objective")
	var route = load("res://scripts/route.gd").new()
	route.plan(y,Yard.ARMS_PORT)
	check(not route.path.is_empty() and route.path[-1].distance_to(Yard.ARMS_PORT)<.33,"Port can be reached without crossing a gate")
	y.position = Yard.ARMS_PORT
	game._start_action("arms_port")
	var repair: Button = game.overlay.find_child("RepairPort",true,false)
	check(is_instance_valid(repair) and not repair.disabled,"Repair is available in the actual port menu")
	if is_instance_valid(repair):
		repair.pressed.emit()
	check(y.arms_port_day==2 and y.cash>=y.price("zone"),"Day two repair leaves enough from normal earnings to open the bridge")
	game._close()
	game._hud_guide(false)
	check(not game.intro_card.visible,"Repair completes the active objective")
	y.position = Yard.Road.GATES[0]
	check(y.buy("zone") and y.zone==1 and y.Road.region(Yard.CAR_HOME)==1,"The bridge now opens the west and its motorcycle")
	y.day = 3
	y.visit_time = 3.
	y.position = Yard.ARMS_PORT
	game._start_action("arms_port")
	check(dialogue_contains(game,"baliza"),"The trader noticed the repaired dock")
	var card = game.overlay.get_node("Card")
	var next: Button = card.find_child("MerchantNext",true,false)
	next.pressed.emit()
	check(card.visible and game.overlay.get_node("Card")==card,"The same conversation stays on screen")
	check(dialogue_contains(game,"volvió el sol") and game.world.art.expression=="alert","The trader watches the horizon")
	var restored := Yard.new()
	check(restored.restore(y.snapshot()) and restored.merchant_line==1,"Interrupted conversation survives reload")
	var player_at := y.position
	game._close()
	game.arms_port_menu()
	check(dialogue_contains(game,"volvió el sol") and y.position==player_at,"Resume on the same line at the mooring")
	next = game.overlay.find_child("MerchantNext",true,false)
	next.pressed.emit()
	check(dialogue_contains(game,"oeste") and dialogue_contains(game,"moto"),"Trader gives a hint about the bike")
	for i in 2:
		next = game.overlay.find_child("MerchantNext",true,false)
		if is_instance_valid(next):
			next.pressed.emit()
	check(y.merchant_intro_seen,"Trade opens after the conversation")
	game._close()
	y.merchant_intro_seen = false
	y.arms_port_day = 0
	game._start_action("arms_port")
	check(dialogue_contains(game,"noray"),"The unrepaired variant still sounds natural")
	check(y.requirement("zone")!="Repara primero el puerto","Already unlocked saves are not relocked")
	game.queue_free()
	await process_frame
	quit(int(failures>0))

func dialogue_contains(game, fragment: String) -> bool:
	for label in game.overlay.find_children("*","Label",true,false):
		if label.text.contains(fragment):
			return true
	return false
