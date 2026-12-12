extends SceneTree
const Yard = preload("res://scripts/yard.gd")
var failures := 0

func check(ok:bool, why:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",why)

func scene(balance:int,shift:int,zone:int) -> Yard:
	var y:=Yard.new()
	y.intro_step=Yard.Intro.DONE
	y.boots=1
	y.cash=balance
	y.day=shift
	y.zone=zone
	y.position=Yard.REST
	y.energy=0
	return y

func loss(y:Yard) -> int:
	if not y.close_shift():
		return -1
	for i in range(510):
		if y.phase=="day":
			break
		y.tick(1.0/60)
	return int(y.last_shift.get("stolen",-1))

func _initialize() -> void:
	var y:=scene(280,3,1)
	if not y.has_method("passive_loss_quote"):
		printerr("FAIL: no concrete exposure or before-buying defense comparison")
		quit(1)
		return
	for day in [1,3,4,8]:
		for cash in [0,6,140,600,2100]:
			var control:=scene(cash,day,1)
			var before:=control.snapshot()
			var first:int=control.passive_loss_quote()
			check(first>=0 and first<=cash and control.snapshot()==before,"Quote is bounded and does not change a real shift")
			check(first==loss(control),"The exact ignored raid debit agrees with the pre-night quote")
			for id in ["lights","fence","alarm","fortified"]:
				var defended:=scene(cash,day,1)
				var forecast:int=defended.passive_loss_quote(id)
				defended.set(id,true)
				check(forecast<=first and forecast==loss(defended),"Compare gear at the same cash balance across all waves")
	check(y.passive_loss_quote("trap")==y.passive_loss_quote(),"The conditional trap is not presented as a passive saving")
	print("Night exposure versus actual vault debits: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
