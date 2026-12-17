extends SceneTree

const Yard := preload("res://scripts/yard.gd")
const Raids := Yard.Raids
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func create(turn: int, zone: int, expanded: bool, equipped: bool) -> Yard:
	var y := Yard.new()
	y.begin_intro()
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.cash = 5000
	y.day = turn
	y.tool = 3
	y.zone = zone
	y.energy = 0
	y.position = Yard.REST
	if expanded:
		y.civic._built = 23 # Warehouse, extension, foundry and marine ramp.
		if equipped:
			y.civic._built |= 32|64|128|1024
		y._register_civic_solids()
	check(y.close_shift(),"Close real watch")
	if equipped and not expanded:
		# Only a saved, in-progress watch can use these original posts.
		var data := y.snapshot()
		data.watch.posts = [1,1,3,2,1]
		check(y.restore(data),"Load a night with paid guards")
		y.watch.advance(y,0.)
	return y

func replay(y:Yard,old := false,vault_only := false)->Yard:
	var data: Dictionary = JSON.parse_string(JSON.stringify(y.snapshot()))
	if old or vault_only:
		data.watch.erase("wall_rules")
	if vault_only:
		data.projects.reinforce = true
	if old:
		data.watch.erase("defense_rules")
		data.watch.erase("dusk_cash")
	var copy := Yard.new()
	check(copy.restore(data),"Restore wall watch")
	copy.watch.advance(copy,copy.night_clock)
	return copy

func _initialize() -> void:
	var patrol := create(7,3,false,true)
	for i in Raids.PADS.size():
		var fixed := false
		for span in patrol.civic_fence_spans():
			if span[2]==-1 and Geometry2D.get_closest_point_to_segment(Raids.PADS[i],span[0],span[1]).distance_to(Raids.PADS[i])<.01:
				fixed = true
		check(fixed,"Every defense must ride a fixed span, not a lane or gate: %d"%i)
	check(Raids.PADS[0].distance_to(Yard.VAULT)<Raids.RANGE[1],"Starter mount still covers the safe")
	for i in Raids.PADS.size():
		check(patrol.watch.post_at(i)==Raids.PADS[i],"Wall-era replay uses the visible wall seat")
		for j in i:
			check(Raids.PADS[i].distance_to(Raids.PADS[j])>1.1,"Seats never overlap")
	# Before all five moved up, only the four optional posts were on rails.
	# Resume a mid-watch save twice: no changed outcome, replacement or fee.
	var previous := create(10,3,false,true)
	previous.tick(10.)
	var data: Dictionary = JSON.parse_string(JSON.stringify(previous.snapshot()))
	data.watch.erase("wall_starter")
	var resumed := Yard.new()
	check(resumed.restore(data),"Load wall-era save")
	resumed.watch.advance(resumed,resumed.night_clock)
	var again := replay(resumed)
	check(again.watch.post_at(0)==Vector2(-5.65,9.54) and again.watch.post_at(2)==Raids.PADS[2],"Legacy night keeps its original rules")
	again.tick(42.)
	var refund := 90+320+255+180+320
	check(again.cash==4822+refund and again.last_shift.repelled==12 and again.last_shift.crossed==11 and again.last_shift.gaps==3,"Legacy night matches pre-move receipt")
	check(again.watch.towers.count(0)==5 and not again.watch.legacy_posts_active,"Owned posts retire at dawn")
	data.watch.wall_starter = 1
	check(not Yard.new().restore(data),"Reject invalid seat history")
	for day in [4,7,10,15]:
		for expanded in [false,true]:
			var bare := create(day,3,expanded,false)
			var live := create(day,3,expanded,true)
			var old := replay(live,true)
			live.tick(10.)
			var peer := replay(live)
			# 732bf3d paid vault saves used the new cash budget but the old posts.
			var vault := replay(replay(live,false,true))
			check(live.watch.enemies==peer.watch.enemies and live.watch.panels==peer.watch.panels,"Replay restores exact wave")
			for game in [old,live,peer,bare,vault]:
				game.tick(42.)
			var baseline: int = ({4:84,7:346,10:772,15:1338} if expanded else {4:0,7:238,10:332,15:844})[day]
			check(vault.last_shift.stolen==baseline/2 and vault.cash==5000-baseline/2+(0 if expanded else refund),"Pre-wall protected loss: %d (expanded=%s)"%[day,expanded])
			check(old.last_shift.stolen==baseline,"Pre-update equipped loss: %d (expanded=%s)"%[day,expanded])
			check(live.last_shift==peer.last_shift and live.cash==peer.cash,"Same dawn")
			check(live.last_shift.stolen<bare.last_shift.stolen,"Visible gain from working defenses")
			if day>=10:
				check(live.last_shift.stolen>0,"Late guard cannot be automated for free")
	for day in [1,2,3]:
		var y := create(day,0,false,false)
		var legacy := replay(y,true)
		y.tick(42.)
		legacy.tick(42.)
		check(y.last_shift==legacy.last_shift,"Opening remains unchanged")
	# Isolate one illuminated rival on the south-east rail: strip its shell,
	# not its HP. The King's own shield remains a boss mechanic.
	for day in [7,15]:
		var station := create(day,3,false,true)
		station.watch.towers.assign([0,0,0,2,0])
		var kind := "shield" if day==7 else "boss_king"
		var rival: Dictionary = station.watch.enemies.filter(func(e): return e.kind==kind)[0]
		var hp: int = rival.hp
		rival.at = Raids.PADS[3]+Vector2.DOWN
		rival.state = "approach"
		station.watch._defend_legacy_posts()
		check(rival.hp==hp and rival.slow>0. and rival.shield==(0 if day==7 else 6),"Focus affects ordinary shields only")
	var big := create(7,3,true,false)
	for id in ["tower","flak"]:
		var attached := false
		for span in big.civic_fence_spans():
			if span[2]==-1 and Geometry2D.get_closest_point_to_segment(Raids.CIVIC_MOUNTS[id],span[0],span[1]).distance_to(Raids.CIVIC_MOUNTS[id])<.01:
				attached = true
		check(attached,"Expanded rail must not float over a breach: "+id)
	big.tick(6.)
	check(big.watch.wave==1 and big.watch.enemies.filter(func(e): return e.kind=="amphibian" and e.state=="waiting").size()==2,"One marine per wave; no third-wave warning at second 5")
	check(big.watch.enemies.any(func(e):return e.kind=="shield" and e.panel==1),"Dock shield pair takes a second western approach")
	big.tick(6.)
	check(big.watch.wave==2,"Second wave readable before third")
	var shallow := create(4,1,true,false)
	shallow.tick(6.)
	check(not shallow.watch.enemies.any(func(e):return e.kind in ["shield","skimmer"]),"No advanced enemies in the landfill")
	print("Wall watch: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
