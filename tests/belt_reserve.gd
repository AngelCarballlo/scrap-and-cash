extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")
const STEP := 1./60.
const PAIRS := {6:[12,16],7:[13,15],8:[14,17]}
var path := "user://belt-reserve-%d.json" % Time.get_ticks_usec()

func fixture() -> Yard:
	var y := Yard.new()
	y.begin_intro()
	y.intro_step = Yard.Intro.DONE
	y.zone = 2
	y.day = 6
	y.arms_port_day = 2
	y.central_awake = true
	y.belt = 1
	y.tool = 2
	y.position = Yard.Civic.WAREHOUSE
	var cost := y.civic.recipe("warehouse")
	for part:int in cost:
		y.bag[part] = cost[part]
	check(y.kg()<=y.capacity() and y.civic.build(y,"warehouse"),"Storage built before loading the test cargo")
	y.position = Yard.Conveyor.PANEL
	y.bag[6] = 1
	y.warehouse[7] = 1
	y.stock.fill(0)
	y.field.seed_value = 61374
	return y

func reload(y:Yard) -> Yard:
	var copy := Yard.new()
	check(Save.write(path,y) and Save.read(path,copy),"Disk save")
	check(copy.conveyor.pack()==y.conveyor.pack() and copy.stock==y.stock and copy.cash==y.cash,"No inventory change on reload")
	return copy

func set_filter(y:Yard,kind:int):
	var data := y.snapshot()
	data.belt_reserve = kind
	check(y.restore(data),"Load filter %d"%kind)

func exercise():
	for kind:int in PAIRS:
		var y := fixture()
		for i:int in PAIRS[kind]:
			y.stock[i] = 1
		set_filter(y,kind)
		check(y.conveyor.toggle(y),"Start belt")
		for frame in 1020:
			y.tick(STEP)
		print("WAIT reserve=",kind," pair=",PAIRS[kind]," stock=",y.stock.slice(12,18)," cash=",y.cash)
		check(y.stock[PAIRS[kind][0]]==1 and y.stock[PAIRS[kind][1]]==1 and y.cash==0 and y.conveyor.state()=="idle","Sold reserved pair "+str(PAIRS[kind]))
		y = reload(y)
		check(y.snapshot().get("belt_reserve")==kind,"Filter survives reload")
		set_filter(y,-1)
		for j in 1020:
			y.tick(STEP)
		check(y.cash==2*y._sale_amount(Yard.Port.MAIN,Yard.PARTS[kind][2]) and y.mass_total==2*Yard.PARTS[kind][1],"Resume exactly twice")

	var heap := fixture()
	heap.stock[12] = heap.sites[12].limit
	heap.stock[16] = heap.sites[16].limit
	heap.stock[13] = 1
	set_filter(heap,6)
	check(heap.conveyor.toggle(heap),"Full piles do not prevent belt selection")
	for i in 750:
		heap.tick(STEP)
	check(heap.stock[12]==heap.sites[12].limit and heap.stock[16]==heap.sites[16].limit and heap.cash==84,"Both full protected piles remain, even at maximum stock")
	heap.position = heap.piece_at(16)
	heap.bag.fill(0)
	heap.walk_and_collect(Vector2.ZERO,STEP)
	check(heap.stock[16]==heap.sites[16].limit-1 and heap.bag[6]==1,"Hand pickup independent of the reservation")
	print("FULL PILES protected=",heap.stock[12],"/",heap.stock[16]," allowed hand pickup=",heap.bag[6]," sales=",heap.cash)

	var y := fixture()
	y.stock[12] = 2
	for i in range(13,18):
		y.stock[i] = 1
	y.conveyor.toggle(y)
	y.tick(STEP)
	y.tick(1.5)
	check(y.stock[12]==1 and y.conveyor.source==12,"First motor departed")
	var old := y.snapshot()
	old.erase("belt_reserve")
	set_filter(y,6)
	y.conveyor.toggle(y)
	y.tick(30.)
	y = reload(y)
	check(y.cash==0 and y.conveyor.remaining==2.5 and y.stock[12]==1,"Stopped mid-run; no retroactive credit")
	y.conveyor.toggle(y)
	y.tick(2.5)
	check(y.mass_pending==7 and y.conveyor.processing and y.money_pending==72,"The first motor is already sold to the press")
	y = reload(y)
	for frame in 2400:
		y.tick(STEP)
	print("FLIGHT earned=",y.cash," mass=",y.mass_total," stock=",y.stock.slice(12,18)," bag=",y.bag[6]," warehouse=",y.warehouse[7])
	check(y.cash==72+2*84+2*58 and y.mass_total==33 and y.stock.slice(12,18)==[1,0,0,0,1,0],"One motor plus both alternators and both boards only")
	check(y.bag[6]==1 and y.warehouse[7]==1,"Inventory is independent")
	y.day_clock = Yard.DAY_LIMIT-STEP*.5
	y.tick(STEP)
	y = reload(y)
	y.tick(2.)
	y.tick(Yard.Raids.LIMIT)
	check(y.day==7 and y.phase=="day" and y.snapshot().get("belt_reserve")==6,"Carry selection through dawn")
	var count := y.stock[12]
	y.tick(STEP)
	check(y.stock[12]==count and y.conveyor.source!=16 and y.conveyor.source!=12,"Dawn does not reset protection")

	check(y.restore(old) and y.snapshot().get("belt_reserve")==-1 and y.conveyor.pack()==old.conveyor,"Old saves default to neutral with flight intact")
	y.tick(2.5)
	y.tick(5.)
	check(y.cash==72 and y.mass_total==7,"Legacy flight paid once")
	print("LEGACY filter=",y.snapshot().get("belt_reserve")," paid=",y.cash)
	var unowned := old.duplicate()
	unowned.conveyor = Yard.Conveyor.new().pack()
	unowned.belt = 0
	check(Yard.new().restore(unowned),"Neutral legacy state without a belt is valid")
	unowned.belt_reserve = 6
	check(not y.restore(unowned) and y.cash==72,"Reject a reserve on an unowned belt")
	for wrong in [-2,0,5,6.2,9,"6",true]:
		var broken := old.duplicate()
		broken.belt_reserve = wrong
		check(not y.restore(broken) and y.cash==72,"Reject invalid choice without mutating the running game: "+str(wrong))
	print("C1 belt reserve: ","FAIL" if failed else "PASS")
	quit(int(failed))
