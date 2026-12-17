extends "res://tools/test_input.gd"

func exercise():
	var y:=Yard.new()
	y.zone=2
	y.intro_step=Yard.Intro.DONE
	y.tool=2
	y.position=Yard.SCALE
	y.bag[0]=4
	var speed:=y.throughput()
	var amount:=y._sale_amount(Yard.Port.MAIN,100)
	var old:=y.snapshot()
	old.belt=2
	old.belt_reserve=8
	old.conveyor=[false,-1,0.,false]
	check(y.restore(old) and y.throughput()>speed and y._sale_amount(Yard.Port.MAIN,100)==amount+12,"Preserve paid press bonuses")
	check(y.feed_touched(Yard.Port.MAIN)>0,"Main batch")
	var batch:=y.snapshot()
	batch.conveyor=[true,-1,0.,true]
	check(y.restore(batch) and y.mass_pending==batch.mass_pending and y.money_pending==batch.money_pending,"Processing batch preserved")
	var expected:=y.money_pending+y.cash
	y.tick(20.)
	check(y.cash==expected and y.mass_pending==0,"Exactly one settlement")
	quit(int(failed))
