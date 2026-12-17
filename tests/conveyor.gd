extends "res://tools/test_input.gd"

func exercise():
	var y:=Yard.new()
	y.zone=2
	y.tool=2
	y.belt=1
	y.intro_step=Yard.Intro.DONE
	y.position=Vector2(43.45,-11.2)
	var legacy:=y.snapshot()
	legacy.erase("installations")
	legacy.conveyor=[true,12,2.4,false]
	legacy.belt_reserve=7
	legacy.stock[12]-=1
	check(y.restore(legacy) and y.stock[12]==y.sites[12].limit,"In-flight motor returned")
	var next:=y.snapshot()
	check(not next.has("conveyor") and not next.has("belt_reserve"),"No line state in new saves")
	var cash:=y.cash
	check(y.restore(next) and y.cash==cash and y.stock[12]==y.sites[12].limit,"No duplicate motor")
	y.tick(5.)
	check(y.stock[12]==y.sites[12].limit and y.mass_pending==0,"No automatic extraction")
	legacy.stock[12]+=1
	check(y.restore(legacy) and y.cash>cash,"Full source at dawn settles the trapped piece")
	cash=y.cash
	check(y.restore(y.snapshot()) and y.cash==cash,"No repeat settlement")
	legacy.conveyor=[true,3,1.,false]
	check(not y.restore(legacy),"Invalid source rejected")
	quit(int(failed))
