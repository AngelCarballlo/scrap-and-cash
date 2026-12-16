extends SceneTree

var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	root.size = Vector2i(320,568)
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://shop-coin-proof-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	await process_frame
	var y = game.state
	y.intro_step = y.Intro.DONE
	y.day = 3
	y.position = y.SHOP
	y.cash = 500
	game.shop()
	await process_frame
	var balance := game.overlay.get_node("Card/ModalKicker") as Label
	var artwork := balance.get_node_or_null("UntintedMoney") as RichTextLabel
	expect(artwork!=null and balance.self_modulate.a==0.0,"Balance uses untinted artwork, not a drawn font glyph")
	if artwork:
		expect(artwork.is_visible_in_tree() and artwork.get_parsed_text().contains("500") and not artwork.get_parsed_text().contains("●"),"Price stays text with independent replacement artwork")
		balance.text = "Caja ● 500 · Por ingresar ● 25"
		game._fit_text(balance)
		expect(artwork.get_parsed_text().contains("500") and artwork.get_parsed_text().contains("25"),"Dynamic two-amount balance keeps both prices")
		balance.text = "No disponible"
		game._fit_text(balance)
		expect(not artwork.visible and balance.self_modulate.a==1.0,"Plain text restores original label")
	var button: Button
	for b: Button in game.overlay.find_children("*","Button",true,false):
		if b.text.begins_with("Comprar") and b.text.ends_with("86"):
			button = b
			break
	expect(button!=null,"First equipment price present")
	if button:
		expect(button.icon!=null and not button.text.contains("●"),"Price uses a real independent coin icon")
		for style in ["normal","hover","pressed","disabled"]:
			expect(button.get_theme_stylebox(style).content_margin_left>=12.,
				"The coin has a left inset in every purchase state: %s"%style)

		expect(button.get_theme_color("icon_normal_color")==Color.WHITE and button.get_theme_color("font_color")!=Color.WHITE,"Strong price ink cannot tint icon")
		expect(button.get_theme_color("icon_disabled_color")==Color.WHITE and button.get_theme_color("icon_pressed_color")==Color.WHITE,"Coin art is untinted in other states")
		y.cash = 58
		for update: Callable in game.shop_cash_refresh:
			update.call()
		game._fit_all_text()
		expect(button.disabled and button.icon!=null and button.text.begins_with("Faltan"),"Disabled price retains coin and remains disabled")
		button.text = "Completado"
		game._fit_text(button)
		expect(button.icon==null,"Non-money state removes icon on the same button")
		expect(button.get_theme_stylebox("normal").content_margin_left<12.,"A plain button does not keep the coin inset")
		y.cash = 500
		for update: Callable in game.shop_cash_refresh:
			update.call()
		game._fit_all_text()
		var at := button.get_global_rect().get_center()
		for held: bool in [true,false]:
			var finger := InputEventScreenTouch.new()
			finger.index = 3
			finger.position = at
			finger.pressed = held
			root.push_input(finger,true)
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.device = InputEvent.DEVICE_ID_EMULATION
			mouse.position = at
			mouse.pressed = held
			root.push_input(mouse,true)
			await process_frame
		await process_frame
		expect(y.cash==414 and y.tool==1,"Actual tap charges base price, buys Palanca once")
	y.arms_port_day = 1
	y.day = 3
	y.merchant_intro_seen = true
	y.visit_time = 3.0
	y.cash = 1200
	game.arms_port_menu()
	await process_frame
	var offers := 0
	for offer: Button in game.overlay.find_children("*","Button",true,false):
		if not (offer.text.begins_with("Comprar") or offer.text.begins_with("Mejorar")):
			continue
		offers += 1
		expect(offer.icon!=null and not offer.text.contains("●") and offer.get_theme_color("icon_normal_color")==Color.WHITE,"Merchant prices use same untinted coin")
	expect(offers>0,"Visiting merchant presents priced offers")
	game._close()
	game.queue_free()
	await process_frame
	print("Shop coin failures ",failures)
	quit(int(failures>0))
