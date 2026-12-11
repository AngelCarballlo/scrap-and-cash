extends "res://tools/coast_touch.gd"

const SAVE_PATH := "user://scrap-yard-no-write-defense-proof.json"

func exercise() -> void:
	out = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/scrap-defense"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(390,844)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH+tail))
	game.save_path = SAVE_PATH
	root.add_child(game)
	await frames(5)
	var y = game.state
	# Fixture represents an established third shift. Every transaction is routed through actual input.
	y.intro_step = y.Intro.DONE
	y.cash = 1000
	y.tool = 1
	y.day = 3
	y.mass_total = 100
	await go(Vector2(0,y.gate_z()+.61))
	check(game.gate_card.visible and game.gate_cost.text=="$215","Approach the physical boundary to see a price")
	capture("01-valla")
	await mouse(game.gate_pay.get_global_rect().get_center())
	check(y.zone==1 and y.cash==785 and not game.gate_card.visible,"Physical gate button charges and opens at once")
	await go(y.SHOP)
	game.shop_tab = "yard"
	await mouse(ACTION)
	await mouse(Vector2(189,537))
	check(y.vending and y.cash==135,"The later shop sells a physical vending machine")
	await mouse(Vector2(190,768))
	y.energy = 0
	await go(y.VEND)
	await mouse(ACTION)
	check(game.overlay_name=="vending","Exhaustion blocks work but the vendor still opens")
	capture("02-expendedora")
	await mouse(Vector2(187,373))
	check(y.energy==35 and y.cash==90,"Actual beverage restores energy for its price")
	y.integrity = 50
	y.warehouse[1] = 1
	y.warehouse[2] = 1
	await go(y.SCALE+Vector2(1.34,.08))
	await mouse(ACTION)
	check(game.overlay_name=="machine","Physical side grants maintenance without auto-selling stock")
	capture("03-reparacion")
	await mouse(Vector2(193,590))
	check(y.integrity==88 and y.warehouse[1]==0 and y.warehouse[2]==0,"Clicking full service preserves correct fee and integrity")
	await mouse(Vector2(195,768))
	await go(y.VAULT)
	await mouse(ACTION)
	check(game.overlay_name=="vault" and y.vault_capacity()==3800,"Safe shows balance and expandable capacity")
	capture("04-caja")
	await mouse(Vector2(196,768))
	for i in range(310):
		if y.mass_pending==0:
			break
		await process_frame
	var balance: int = y.cash
	var press_health: int = y.integrity
	check(y.mass_pending==0 and balance>=90,"The prior batch settles before entering bed")
	y.day = 1
	y.energy = 0
	await go(y.REST)
	await frames(21)
	check(y.phase=="night","Bed advances the shift after the queued payment")
	while y.night_clock<1.17 and y.phase=="night":
		await process_frame
	# Set up close-range encounter, then use real action input for both swings.
	y.position = y.raid_position()
	await frames(3)
	check(y.raid_hp==2 and game._context()=="hit","Actual attacker has life and presents melee action in range")
	await mouse(ACTION)
	check(y.raid_hp==1,"Actual hit button removes one point with bare hands")
	capture("05-pelea")
	for i in range(13):
		await process_frame
	y.position = y.raid_position()
	await frames(1)
	await mouse(ACTION)
	check(y.raid_hp==0 and y.deterred,"Two timed melee taps save the vault")
	game.world.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for i in range(330):
		if y.phase=="day":
			break
		await process_frame
	check(y.cash==balance and y.integrity==press_health,"Winning preserves the cash and the press")
	y.day = 1
	y.energy = 0
	await go(y.REST)
	await frames(18)
	for i in range(330):
		if y.phase=="day":
			break
		await process_frame
	check(y.cash<balance and y.night_theft>0 and y.integrity==press_health,"Ignoring the same encounter loses cash, never machine integrity")
	for tail in ["",".tmp",".bak",".bak.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH+tail))
	game.queue_free()
	await process_frame
	await process_frame
	print("4.8 viewport: local gate payment, vendor upshift, material service, vault capacity, melee, ignored theft: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
