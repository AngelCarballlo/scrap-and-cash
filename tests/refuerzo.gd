extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func payload(y: Yard) -> Dictionary:
	return JSON.parse_string(JSON.stringify(y.snapshot()))

func read(data: Dictionary) -> Yard:
	var copy := Yard.new()
	check(copy.restore(data),"Load JSON")
	return copy

func prepare(turn: int, buy: bool, amount := 5000) -> Yard:
	var y := Yard.new()
	y.field.seed_value = 87522
	y.begin_intro()
	y.intro_step = Yard.Intro.DONE
	y.central_awake = true
	y.zone = 3
	y.tool = 3
	y.boots = 1
	y.day = turn
	y.arms_port_day = 2
	y.energy = 100
	y.position = Yard.SHOP
	y.cash = amount
	if buy:
		y.cash += 2797
		check(y.install_project("reinforce") and not y.install_project("reinforce"),"One installation")
	var result := read(payload(y))
	check(result.cash==amount and result.projects.reinforce==buy,"Keep the exact price and paid bit")
	return result

func dusk(y: Yard) -> void:
	y.position = Yard.HOME
	y.day_clock = Yard.DAY_LIMIT-.01
	y.tick(1./60.)
	check(y.phase=="night" and y.passive_watch,"Outside the house, no manual help")
	y.tick(Yard.BLACKOUT_SECONDS+.1)

func _initialize() -> void:
	# Same balance and unexpanded perimeter as the audit, with and without the real purchase.
	for day in [4,7,10,15]:
		var bare := prepare(day,false)
		var safe := prepare(day,true)
		dusk(bare)
		dusk(safe)
		safe.tick(14.)
		check(safe.watch.lost>0 and safe.cash==5000,"Display losses, defer the debit")
		var halfway := payload(safe)
		var replay := read(halfway)
		replay.tick(.05)
		safe.tick(.05)
		check(replay.watch.lost==safe.watch.lost and replay.cash==5000,"Silent reconstruction does not debit")
		for y in [bare,safe,replay]:
			y.tick(42.)
		var loss := int(bare.last_shift.stolen)
		check(loss=={4:422,7:692,10:1014,15:1274}[day],"Control loss on D%d"%day)
		check(safe.cash==5000-loss/2 and safe.last_shift.stolen==loss/2,"Refuerzo halves D%d loss"%day)
		check(safe.last_shift.get("protected",-1)==loss/2,"Only actually retained money is reported")
		check(replay.cash==safe.cash and replay.last_shift==safe.last_shift,"Same dawn after loading during a raid")
		var paid := read(payload(replay))
		paid.position = Yard.SHOP
		check(paid.last_shift==safe.last_shift and not paid.install_project("reinforce") and paid.cash==safe.cash,"Paid state and report survive dawn")
		if day==7:
			halfway.watch.erase("defense_rules")
			halfway.watch.erase("dusk_cash")
			var old := read(halfway)
			old.tick(42.)
			check(old.cash==bare.cash and old.last_shift==bare.last_shift,"Do not change a pre-update night")
			dusk(old)
			old.tick(42.)
			check(old.last_shift.get("protected",0)>0,"Old purchase applies on the next night")
			halfway.watch.defense_rules = "yes"
			check(not Yard.new().restore(halfway),"Malformed replay version")
			var bad := payload(safe)
			bad.last_shift.protected = -1
			check(not Yard.new().restore(bad),"Invalid receipt")
	# Isolate the two aerial scouts from the rest of the real expanded wave.
	var sky := prepare(7,true)
	sky.civic._built = 3
	dusk(sky)
	for e in sky.watch.enemies:
		if e.kind!="skimmer":
			e.state = "done"
	sky.tick(42.)
	check(sky.last_shift.stolen==68 and sky.last_shift.get("protected",0)==68,"Flying arrivals use the same vault")
	var full := prepare(7,true,22000)
	full.cash_claim = 321
	dusk(full)
	full.tick(42.)
	check(full.cash==22000-346 and full.cash_claim==321,"Pending coins are outside the raid")
	full.tick(.1)
	check(full.cash==22000-25 and full.cash_claim==0,"Only the existing claim settles")
	for amount in [0,1,77]:
		var low := prepare(7,true,amount)
		dusk(low)
		low.tick(42.)
		check(low.cash==ceili(amount*.5) and low.last_shift.get("protected",0)==low.cash,"No repeated theft of protected coins or fabricated cash")
	# A sale can finish after the blackout. Its proceeds were not exposed at dusk.
	var batch := prepare(7,true,25)
	batch.position = Yard.SCALE
	batch.bag[0] = 4
	check(batch.feed()>0,"Start real press batch")
	var due := batch.money_pending
	dusk(batch)
	batch.tick(14.)
	check(batch.cash==25+due and due>0,"Night batch paid once")
	var mid := payload(batch)
	var restored := read(mid)
	batch.tick(42.)
	restored.tick(42.)
	check(batch.cash==13+due and batch.cash==restored.cash and restored.last_shift==batch.last_shift,"Dusk budget and press credit replay exactly")
	mid.watch.dusk_cash = mid.cash+1
	check(not Yard.new().restore(mid),"Budget cannot exceed real balance")
	print("Refuerzo: ", "PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
