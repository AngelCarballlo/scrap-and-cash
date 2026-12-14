extends SceneTree

var failures := 0

func check(ok: bool,msg: String) -> void:
	if not ok:
		printerr(msg)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://scrap-yard-unload-proof.json"
	for suffix in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path+suffix))
	root.add_child(game)
	await process_frame
	var y = game.state
	y.intro_step = y.Intro.DONE  # Established-yard fixture; tutorial premium is tested separately.
	y.bag[0] = 4
	y.integrity = 50
	y.position = y.SCALE + Vector2(.76,.38)
	game._process(.03)
	check(y.kg()==4 and y.mass_pending==0,"Walking the angled route into maintenance cannot swallow tools or scrap")
	y.position = y.SCALE + Vector2(1.38,.05)
	check(game._context()=="repair" and y.can_repair(),"Distinct service bay authorizes repair without sale")
	check(y.repair() and y.integrity==65 and y.kg()==3 and y.mass_pending==0,"Actual repair uses only the single material, not the whole sack")
	y.bag[0] = 4
	y.position = y.SCALE + Vector2(1.33,0)
	game._process(.03)
	check(y.kg()==4 and y.mass_pending==0,"Walking by the plate must keep cargo for repairs or orders")
	y.position = y.SCALE
	game._process(.03)
	check(y.kg()==0 and y.mass_pending==4 and y.cash==0,"A loaded player entering the plate must unload with no button")
	y.bag[0] = 3
	game._process(.03)
	check(y.kg()==3 and y.mass_pending==4,"A busy plate must keep the next haul")
	y.tick(5)
	game._process(.03)
	check(y.mass_pending==3 and y.kg()==0 and y.cash==16,"Queued cargo must be kept and paid exactly once per run")
	y.tick(5)
	game._process(.03)
	check(y.mass_pending==0 and y.cash==28,"Standing empty does not trigger a repeat payment")
	y.energy = 0
	y.bag[1] = 2
	y.position = y.piece_at(0)
	var stock: int = y.stock[0]
	game._process(.05)
	check(y.stock[0]==stock and y.kg()==4 and not y.work(0,1.),"Exhaustion blocks pickups")
	check(game.intro_line.text.contains("vender"),"Guide points to a sale")
	y.position = y.SCALE
	check(y.nearby_sale_quote().get("total")==22,"Sale preview remains available")
	game._process(.03)
	check(y.mass_pending==4 and y.kg()==0 and y.energy==0,"Last haul accepted without energy")
	y.tick(5)
	game._process(.03)
	check(y.cash==50 and y.energy==0 and y.mass_pending==0,"Normal payout exactly once")
	y.zone = 3
	y.tool = 3
	y.salvage = 15
	y.crane = true
	y.position = y.COAST.CRANE
	y.bag[0] = 4
	game._process(.03)
	check(y.kg()==0 and y.money_pending==20,"Restored crane also unloads automatically at its premium")
	y.tick(5)
	y.phase = "night"
	y.position = y.SCALE
	y.bag[0] = 2
	game._process(.03)
	check(y.kg()==2 and y.mass_pending==0,"Night cannot unload sale stock")
	for suffix in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path+suffix))
	if not failures:
		print("Unload: walk-on, safe bypass lane, busy chute, crane premium, night and exact payout PASS")
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if not failures else 1)
