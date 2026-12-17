extends "res://tools/test_input.gd"

func exercise():
	var y:=Yard.new()
	y.zone=2
	y.tool=2
	y.salvage=1<<Yard.COAST.RELAY_COMPONENT
	y.intro_step=Yard.Intro.DONE
	y.position=Vector2(39.,-10.)
	y.bag[0]=4
	check(y.unload_if_ready()==0 and y.feed_touched(Yard.Port.RELAY)==0 and y.nearby_sale_quote().is_empty(),"Old pad cannot sell")
	y.position=Yard.SCALE
	check(y.feed_touched(Yard.Port.MAIN)>0,"Mandíbula still accepts the sack")
	var legacy:=y.snapshot()
	legacy.batch_port=Yard.Port.RELAY
	legacy.erase("installations")
	var cash:=y.cash+y.money_pending
	check(y.restore(legacy) and y.batch_port==Yard.Port.MAIN,"Old relay batch moves to press")
	y.tick(20.)
	check(y.cash==cash and y.mass_pending==0,"Settle old batch once")
	check(y.restore(y.snapshot()),"New save")
	y.tick(20.)
	check(y.cash==cash,"No double sale")
	y.position=Yard.Siding.FAULT.get_center()
	var energy:=y.energy
	y.tick(.1)
	y.tick(.1)
	check(y.energy==energy-3,"Arc cooldown")
	y.circuits[0]=Yard.Siding.COMPLETE
	y.tick(3.)
	check(y.energy==energy-3,"Repaired switchboard isolates arc")
	quit(int(failed))
