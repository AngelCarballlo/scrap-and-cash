extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	var y := Yard.new()
	if not y.has_method("drink"):
		printerr("No purchasable later vending machine")
		quit(1)
		return
	y.cash = 2000
	y.position = Yard.SHOP
	check(not y.buy("vending"),"The vending machine should not unlock in the first shift")
	y.zone = 1
	y.day = 3
	check(y.buy("vending") and not y.buy("vending"),"One later machine after the workshop and third turn")
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and restored.vending,"Machine must persist in the existing save")
	y.position = y.sites[0]["at"]
	y.energy = 1
	var before: int = y.stock[0]
	y.walk_and_collect(Vector2.RIGHT,.02)
	check(y.energy==0 and y.stock[0]==before-1,"Even the lightest piece costs energy")
	y.walk_and_collect(Vector2.LEFT,.02)
	check(y.stock[0]==before-1 and not y.work(0,.25),"Not a single extra pickup at zero, even via direct work")
	y.position = Yard.SCALE
	check(y.feed()>0 and y.mass_pending>0 and y.kg()==0,"Exhaustion still allows the final sale")
	y.position = Yard.SHOP
	check(not y.buy("pack") and not y.drink(),"Energy cannot be bought from the regular shop or away from the machine")
	y.position = Yard.VEND
	var cash: int = y.cash
	check(y.drink() and y.energy==Yard.DRINK_ENERGY and y.cash==cash-Yard.DRINK_COST,"Pay the vendor and resume the shift")
	y.energy = 100
	check(not y.drink(),"No charge at full energy")
	y.energy = 0
	y.cash = Yard.DRINK_COST-1
	check(not y.drink() and y.energy==0 and y.cash==Yard.DRINK_COST-1,"Refuses an unaffordable purchase without losing cash")
	y.tick(5.)
	y.bag[0]=1
	y.position = Yard.REST
	check(y.close_shift(),"Sleeping is always the free alternative")
	y.tick(43)
	check(y.energy==100 and y.kg()>0,"Bed restores you and keeps any unfinished haul")
	if failures==0:
		print("Fatigue: hard cutoff, later vendor, exact fee, save, and bed fallback PASS")
	quit(0 if failures==0 else 1)
