extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func exercise() -> void:
	var y := Yard.new()
	if not y.has_method("parts_recipe"):
		check(false,"Material-only recipes are available")
		quit(1)
		return
	y.intro_step = Yard.Intro.DONE
	y.position = Yard.SHOP
	y.energy = 30
	y.cash = 0
	y.bag[1] = 3
	var before_serial := y.serial
	check(not y.buy("battery") and y.bag[1]==3 and y.serial==before_serial,"Short materials do not charge or emit a purchase")
	y.bag[1] = 2
	y.warehouse[1] = 3
	check(y.parts_available(1)==5 and y.price("battery")==0,"First battery combines sack and storage without a currency price")
	check(y.buy("battery") and y.battery_tier==1 and y.max_energy()==140 and y.energy==70,"Parts permanently increase first battery capacity")
	check(y.bag[1]==1 and y.warehouse[1]==0 and y.cash==0,"Exactly four cables consumed, storage first")
	check(y.parts_recipe("battery").is_empty() and y.price("battery")==570,"Later battery tiers keep the old currency prices")
	y.cash=1000
	check(y.buy("battery") and y.cash==430 and y.bag[1]==1,"Later battery does not consume any material")
	y.cash=0
	y.zone=2
	y.tool=2
	y.bag.fill(0)
	y.bag[5]=1
	y.warehouse[2]=2
	check(not y.buy("grip") and y.bag[5]==1 and y.warehouse[2]==2,"Cannot bypass the motorcycle blueprint")
	y.salvage=1<<10
	check(not y.buy("grip"),"Unrepaired motorcycle remains locked")
	y.car_repaired=true
	check(y.buy("grip") and y.bike_grip and y.cash==0,"Blueprint allows the real grip with zero cash")
	check(y.bag[5]==0 and y.warehouse[2]==0 and not y.buy("grip"),"Wheel and tubes consumed once")
	y.bag[6]=1
	y.warehouse[8]=1
	y.zone=0
	check(not y.buy("press_intake"),"Press keeps the existing biome unlock")
	y.zone=2
	y.warehouse[8]=0
	check(not y.buy("press_intake") and y.bag[6]==1,"A missing plate cannot take the motor early")
	y.warehouse[8]=1
	y.position=Yard.HOME
	check(not y.buy_press_upgrade() and y.warehouse[8]==1,"Parts cannot be spent from outside the shop")
	y.position=Yard.SHOP
	check(y.buy_press_upgrade() and y.freight.press_upgraded and y.cash==0,"Motor and plate unlock second press intake")
	check(y.bag[6]==0 and y.warehouse[8]==0 and not y.buy_press_upgrade(),"Second press upgrade can only consume stock once")
	var old := Yard.new()
	check(old.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and old.bike_grip and old.freight.press_upgraded and old.battery_tier==2,"Already installed upgrades load without extra recipe fields")

	root.size = Vector2i(390,844)
	var game = preload("res://main.tscn").instantiate()
	game.save_path = "user://part-upgrades-ui-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.state.intro_step=Yard.Intro.DONE
	game.state.position=Yard.SHOP
	game.state.zone=2
	game.state.bag[1]=2
	game.state.warehouse[1]=1
	game.shop_tab="plant"
	game.shop()
	var card: Control=game.overlay.get_node("Card")
	check(card.get_node("UpgradeMaterials_battery").text.contains("Cable 3/4"),"Battery UI displays total material count and requirement")
	check(card.get_node("UpgradeMaterials_press_intake").text.contains("Motor 0/1"),"Second intake displays motor required, not cash")
	check(not card.get_node("PressSecondIntake").text.contains("●") and card.get_node("PressSecondIntake").disabled,"Parts-only press cannot be purchased empty")
	game.shop_tab="plans"
	game.shop()
	card=game.overlay.get_node("Card")
	check(card.get_node("UpgradeMaterials_grip").text.contains("Llanta 0/1") and card.get_node("UpgradeMaterials_grip").text.contains("Tubo 0/2"),"Blueprint pane shows both actual recipes")
	game.queue_free()
	await process_frame
	print("Part upgrades: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
