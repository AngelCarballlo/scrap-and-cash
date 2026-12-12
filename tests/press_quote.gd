extends SceneTree
const Yard=preload("res://scripts/yard.gd")
const Shore=preload("res://scripts/coast.gd")
var failures:=0
func expect(ok:bool,why:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",why)
func _initialize()->void:
	var y:=Yard.new()
	if not y.has_method("nearby_sale_quote"):
		expect(false,"No price is shown before committing a load at the press")
		quit(1)
		return
	y.bag[1]=2
	y.bag[2]=1
	y.position=Yard.HOME
	expect(y.nearby_sale_quote().is_empty(),"No phantom quote away from an intake")
	y.position=Yard.SCALE+Vector2(1.37,0)
	var q: Dictionary=y.nearby_sale_quote()
	expect(q.port==Yard.Port.MAIN and q.kg==7 and q.total==38 and y.mass_pending==0,"A real side approach gives a non-binding exact estimate")
	y.position=Yard.SCALE
	expect(y.feed()>0 and y.money_pending==q.total and y.nearby_sale_quote().is_empty(),"The exact estimate becomes the invoice, without showing stale inventory")
	var intro:=Yard.new()
	intro.begin_intro()
	intro.bag[0]=1
	intro.position=Yard.SCALE
	var first_total: int=intro.nearby_sale_quote().total
	expect(intro.feed()>0 and intro.money_pending==first_total and first_total>4,"Quote includes but does not award the tutorial bonus")
	var crane:=Yard.new()
	crane.zone=3
	crane.crane=true
	crane.belt=2
	crane.projects.sorter=true
	crane.position=Shore.CRANE
	crane.bag[2]=4
	var heavy: Dictionary=crane.nearby_sale_quote()
	expect(heavy.port==Yard.Port.CRANE and heavy.total>64 and crane.feed()>0 and crane.money_pending==heavy.total,"Crane and upgrade quotes honor their multipliers")
	print("Exact price before unloading: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
