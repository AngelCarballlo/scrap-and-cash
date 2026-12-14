extends "res://tests/dawn_salvage_touch.gd"

func exercise() -> void:
	var reopen:=OS.get_cmdline_user_args().has("reopen")
	root.size=Vector2i(320,568)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.save_path="user://shop-earned-claim.json"
	root.add_child(game)
	await frames(4)
	game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var y=game.state
	# Established Entrance save with a full $1200 vault. New payout and purchases are real gestures.
	y.intro_step=Yard.Intro.DONE
	y.zone=0
	y.day=3
	y.boots=1
	y.tool=1
	y.cash=1200
	y.position=Vector2(1.3,6.2)
	if OS.get_cmdline_user_args().has("partial"):
		await partial_and_pending()
		game.queue_free()
		await frames(3)
		quit(1 if failed else 0)
		return
	if OS.get_cmdline_user_args().has("works"):
		await works_claim()
		game.queue_free()
		await frames(3)
		quit(1 if failed else 0)
		return
	await go(Vector2(4.6,4.4))
	await frames(90)
	check(y.bag[3]==2 and y.kg()==10,"Two real radiator pickups fit the original early sack")
	await go(Vector2(1.3,6.2))
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	check(y.mass_pending==10 and y.money_pending==80,"Actual physical sale starts with original $80 value")
	await wait_for_press()
	check(y.cash==1200 and y.cash_claim==80 and y.mass_pending==0 and y.day_mass==10,"The already-earned $80 awaits space rather than reporting another active lot")
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(Yard.SHOP)
	await open_action("shop")
	await spend("Valla","390")
	check(y.fence and y.state_event=="upgrade","Fence posts once and preserves its single-slot purchase event")
	print("AFTER FIRST reopen=",reopen," available=",y.cash," owed=",y.cash_claim," elapsed=",y.elapsed)
	if reopen:
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await frames(5)
		await open_action("shop")
	else:
		check(y.cash==890 and y.cash_claim==0,"First purchase pays the already-earned $80 into the newly opened room while still at the shop")
		var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
		check(saved.cash==890 and saved.cash_claim==0 and saved.fence,"The same purchase atomically saves the correct cash and reduced claim")
	await spend("Pelea","380")
	await spend("Patio","280")
	await _touch_button(_find_button("Planta"))
	var belt:=_find_button("Comprar  $170")
	var same_visit:bool=belt!=null and not belt.disabled
	check(same_visit,"No reopening needed after the actual earned sale; Cinta becomes affordable")
	print("NEXT reopen=",reopen," available=",y.cash," owed=",y.cash_claim," belt enabled=",same_visit)
	if not same_visit:
		await _touch_button(game.overlay.get_node("Card/CloseModal"))
		await frames(4)
		await open_action("shop")
		belt=_find_button("Comprar  $170")
	if belt and not belt.disabled:
		await _touch_button(belt)
	check(y.cash==60 and y.cash_claim==0 and y.belt==1 and y.baton and y.dog,"Original four prices sum to exactly $1220 without an extra payout")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(70)
	check(y.cash==60 and y.mass_pending==0 and y.day_mass==10,"Later frames never pay the claim twice or advance sold mass")
	print("FINISH reopen=",reopen," cash=",y.cash," debt=",y.cash_claim," mass=",y.day_mass)
	game.queue_free()
	await frames(3)
	quit(1 if failed else 0)

func spend(tab:String,price:String) -> void:
	await _touch_button(_find_button(tab))
	var buy:=_find_button("Comprar  $"+price)
	check(buy!=null and not buy.disabled,"Shop displays the real affordable purchase $"+price)
	if buy and not buy.disabled:
		await _touch_button(buy)

func partial_and_pending() -> void:
	var y=game.state
	for lot in range(2):
		await go(Vector2(1.3,6.2))
		await go(Vector2(4.6,4.4))
		await frames(100)
		await go(Vector2(1.3,6.2))
		await go(Vector2(-.9,8.35))
		await go(Yard.SCALE)
		await wait_for_press()
	check(y.cash==1200 and y.cash_claim==160 and y.day_mass==20,"Two paid lots leave more earned money than the first purchase frees")
	await approach_shop()
	var header:=game.overlay.get_node("Card/ModalKicker") as Label
	var measured:=header.get_theme_font("font").get_string_size(header.text,HORIZONTAL_ALIGNMENT_LEFT,-1,header.get_theme_font_size("font_size")).x
	check(header.text.contains("Por ingresar") and header.text.contains("$160") and measured<=header.size.x and root.get_visible_rect().encloses(header.get_global_rect()),"Existing compact header distinguishes available money from already-earned overflow")
	await spend("Valla","120")
	check(y.lights and y.cash==1200 and y.cash_claim==40 and y.state_event=="upgrade","Only $120 fits; $40 stays safely unclaimed without replacing the upgrade event")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await go(Vector2(1,8.7))
	await go(Vector2(1.3,6.2))
	await go(Vector2(4.4,6.0))
	await frames(145)
	await go(Vector2(1.3,6.2))
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	await approach_shop()
	var before:float=y.process_left
	var lot:int=y.mass_pending
	var due:int=y.money_pending
	check(before>0 and lot>0 and due>0,"A genuine separately staged Main batch is still in flight at the shop")
	await spend("Valla","390")
	await frames(60)
	check(y.cash==850 and y.cash_claim==0 and y.mass_pending==lot and y.money_pending==due and y.process_left==before and y.day_mass==20,"A purchase settles old earnings but never treats this Main lot as money already earned")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await wait_for_press()
	check(y.cash==850+due and y.cash_claim==0 and y.day_mass==20+lot,"The second invoice pays once only on normal physical settlement")
	print("PARTIAL cash=",y.cash," remaining=",y.cash_claim," due=",due," mass=",y.day_mass)

func approach_shop() -> void:
	await go(Vector2(-.9,8.35))
	await go(Vector2(1.0,8.7))
	await go(Yard.SHOP)
	await open_action("shop")

func works_claim() -> void:
	var y=game.state
	# Separate late fixture with components earned before this test.
	y.zone=3
	y.tool=3
	y.pack=1
	y.day=8
	y.cash=y.vault_capacity()
	y.warehouse[2]=2
	y.warehouse[8]=4
	y.warehouse[9]=2
	var filled:int=y.cash
	await go(Vector2(4.6,4.4))
	await frames(115)
	await go(Vector2(1.3,6.2))
	await go(Vector2(-.9,8.35))
	await go(Yard.SCALE)
	var lot:int=y.mass_pending
	var credit:int=y.money_pending
	await wait_for_press()
	check(lot>0 and credit>0 and y.cash_claim==credit and y.cash==filled,"Existing late vault has actual earned overflow from the same press route")
	await approach_shop()
	await _touch_button(_find_button("Obras"))
	var install:=_find_button("Instalar $2.450")
	check(install and not install.disabled,"Actual redeemable project is inside the same shop")
	if install:
		await _touch_button(install)
	check(y.projects["sorter"] and y.cash==filled-2450+credit and y.cash_claim==0 and y.state_event=="upgrade","An actual finished installation also frees room and keeps its upgrade event")
	check(y.warehouse[2]==0 and y.warehouse[8]==0 and y.warehouse[9]==0 and y.day_mass==lot,"Project pays existing exact materials and never duplicates throughput")
	await _touch_button(game.overlay.get_node("Card/CloseModal"))
	await frames(50)
	check(y.cash==filled-2450+credit and y.cash_claim==0,"There is no second credit after leaving")
	print("WORKS cash=",y.cash," credit=",credit," real lot=",lot)
