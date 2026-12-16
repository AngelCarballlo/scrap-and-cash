extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Save := preload("res://scripts/local_save.gd")
const Game := preload("res://main.tscn")
const MISS := Vector2(30.,4.)
var game
var heard: Array[String] = []

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var y := Yard.new()
	y.position = y.REST
	y.day = 5
	y.cash = 1000
	y.central_awake = true
	y.watch.told = true
	y.watch.towers.assign([1,1,2,1,3])
	y.watch.arsenal.assign([1,1,1])
	y._open_night(false)
	# The saved state contains a lingering blast trail from an intentional miss.
	y.tick(19.2)
	assert(y.watch.fire(2,MISS,MISS))
	y.tick(.8)
	assert(y.phase=="night" and y.watch.wave==3)
	assert(y.watch.combat_fx.any(func(fx): return fx.kind=="blast"))
	reopen(y)
	game._process(.016)
	var restored: Yard = game.state
	y.tick(.016)
	assert(restored.watch.time==y.watch.time and restored.watch.enemies==y.watch.enemies)
	assert(restored.watch.panels==y.watch.panels and restored.watch.lost==y.watch.lost)
	if not heard.is_empty():
		printerr("Restoring a raid played past sounds: ",heard)
		await close_game()
		quit(1)
		return
	await close_game()

	# When the saved run has a strike still in the air, impact on the very
	# first resumed frame must play. Do not blanket-mute that frame.
	y.tick(4.)
	assert(y.phase=="night" and y.watch.fire(2,MISS,MISS))
	y.tick(.54)
	assert(y.watch.missiles.size()==1)
	reopen(y)
	game._process(.05)
	assert(heard.count("blast")==1,"A new impact at the replay boundary must be audible: "+str(heard))
	assert(not "falling" in heard and not "boss" in heard,"Do not replay past launch or entrance: "+str(heard))
	assert(game.state.watch.fire(0,MISS,MISS+Vector2.RIGHT))
	assert("swipe" in heard)
	heard.clear()
	game._mute()
	assert(game.state.muted and game.state.watch.fire(1,MISS,MISS))
	assert(heard.is_empty(),"Mute must still block live effects")
	game._mute()
	assert(not game.state.muted and heard==["switch"],"Unmute must preserve its deliberate feedback")
	await close_game()
	print("Raid foley: quiet replay, live impact on first resumed frame, swipe and mute toggle PASS")
	quit()

func reopen(y: Yard) -> void:
	heard.clear()
	game = Game.instantiate()
	game.play_cutscenes = false
	game.save_path = "user://foley-night-%s.json"%Time.get_ticks_usec()
	assert(Save.write(game.save_path,y))
	game.sfx.enabled = true  # Opt in to the Dummy audio driver under --headless.
	root.add_child(game)
	game.set_process(false)
	game.sfx.played.connect(func(key: String): heard.append(key))

func close_game() -> void:
	game.sfx.hush()
	game.score.advance(0,.1,false)
	game.queue_free()
	# Fixed simulation frames can finish ahead of the audio thread.
	var release := Time.get_ticks_msec()+150
	while Time.get_ticks_msec()<release:
		await process_frame
