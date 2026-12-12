extends "res://tests/dawn_salvage_touch.gd"

func after_shift() -> void:
	var y=game.state
	await go(Vector2(-.9,9.36))
	await go(Vector2(-4.20,9.36))
	await go(Vector2(-4.20,8.89))
	await open_action("vault")
	if game.overlay_name!="vault":
		return
	var texts: Array[String]=[]
	for l: Label in game.overlay.find_children("*","Label",true,false):
		texts.append(l.text)
		if l.text.contains(" procesados") or l.text.begins_with("Intrusos frenados:"):
			check(root.get_visible_rect().encloses(l.get_global_rect()),"The printed report fits the live touch surface")
	check("%d kg procesados" % int(y.last_shift.kg) in texts,"The real vault prints the completed shift's throughput")
	if OS.get_cmdline_user_args().has("ignore"):
		check("Intrusos frenados: 0" in texts and ("$%d robados" % int(y.last_shift.stolen)) in texts,"The ignored attack explains the exact lost cash")
	else:
		check("Caja intacta" in texts and "Intrusos frenados: 1" in texts,"The defended attack shows the result without fake income")
