extends SceneTree

const Yard:=preload("res://scripts/yard.gd")
var failures:=0
func expect(ok:bool,what:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",what)

func make_yard()->Yard:
	var y:=Yard.new()
	y.day=4
	y.cash=476
	y.boots=1
	y.intro_step=Yard.Intro.DONE
	y.day_mass=y.close_quota()
	y.mass_total=y.day_mass
	y.position=Yard.SHOP
	return y

func _initialize()->void:
	var y:=make_yard()
	if not y.has_method("remaining_after_passive_night"):
		expect(false,"Purchase view does not show both the price and the remaining stake")
	else:
		var old:=y.passive_loss_quote("lights")
		expect(y.remaining_after_passive_night()==207 and y.remaining_after_passive_night("lights")==162,"Compare the same starting stake with and without paying for the light")
		expect(y.cash==476 and not y.lights and y.passive_loss_quote("lights")==old,"Budget comparison neither buys nor replaces the matched-cash effect")
		for purchase in ["","lights"]:
			y=make_yard()
			var expected:int=y.remaining_after_passive_night(purchase)
			if not purchase.is_empty():
				expect(y.buy(purchase),"Actually pay the advertised amount")
			y.position=Yard.REST
			expect(y.close_shift(),"Actual bed starts the monitored night")
			for i in range(40):
				y.tick(.25)
			expect(y.cash==expected and y.day==5,"The number matches the receipt if you don't intervene")
		y.cash=10
		expect(y.remaining_after_passive_night("alarm")==-1,"An unaffordable upgrade is never quoted as purchased")
	print("After-purchase defense budget: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
