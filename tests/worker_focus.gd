extends SceneTree

const Yard = preload("res://scripts/yard.gd")
var failures := 0

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",why)

func work(y: RefCounted, seconds: float) -> void:
	for i in range(ceili(seconds*4)):
		y.tick(.25)

func _initialize() -> void:
	var y = Yard.new()
	if not y.has_method("set_worker_focus"):
		expect(false,"The hired worker cannot target materials yet")
		quit(1)
		return
	y.position = Yard.SHOP
	expect(not y.set_worker_focus(1),"No order until someone is hired")
	y.cash = 420
	y.tool = 1
	y.zone = 1
	y.day = 2
	expect(y.buy("worker") and y.cash==0 and y.workers==1,"The existing hiring route and wage still apply")
	y.position = Yard.HOME
	expect(not y.set_worker_focus(2),"Orders aren't issued remotely")
	y.position = Yard.SHOP
	expect(not y.set_worker_focus(4) and y.set_worker_focus(2),"Only the offered assignments are accepted")
	work(y,7)
	expect(not y.set_worker_focus(2) and y.worker_clock>=7.0,"Choosing the active assignment doesn't reset partial work")
	work(y,7.2)
	expect(y.warehouse[2]==1 and y.warehouse[0]==0 and y.warehouse[1]==0,"Focused helper uses existing time and stock to bring only a tube")
	y.warehouse[0] = y.storage_capacity()-y.stored()-1
	work(y,30)
	expect(y.warehouse[2]==1,"A tube doesn't squeeze into a one-kilogram space")
	y.warehouse[0] = 0
	y.stock[2] = 0
	work(y,9)
	expect(y.warehouse[2]==1 and y.warehouse[0]==0,"With no tubes, the helper waits instead of dumping other material")
	var saved: Dictionary = y.snapshot()
	var loaded = Yard.new()
	expect(loaded.restore(saved) and loaded.worker_focus==2,"A resumed crew keeps its assignment")
	saved.erase("worker_focus")
	expect(loaded.restore(saved) and loaded.worker_focus==-1,"Older saves default to normal mixed scrap")
	saved["worker_focus"] = 9
	expect(not loaded.restore(saved),"Malformed orders are rejected")
	y.stock[2] = 1
	work(y,.35)
	expect(y.warehouse[2]==2 and y.stock[2]==0,"When appropriate stock returns, the waiting worker resumes")
	expect(y.set_worker_focus(-1),"Returning to mixed is allowed in the shop")
	work(y,14.2)
	expect(y.warehouse[0]==1,"The original mixed behavior stays intact")
	freight_rules()
	print("Targeted crew stock: ", "PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)

func freight_rules() -> void:
	var y:=Yard.new()
	y.zone=3
	y.tool=3
	y.position=Yard.SHOP
	y.workers=1
	y.worker_focus=Yard.WORKER_KIT
	expect(not y.request_worker_freight(9),"A heavy request is not unlocked without Expedición")
	y.projects["dispatch"]=true
	expect(not y.request_worker_freight(2) and y.request_worker_freight(9),"An eligible request must use a supported rail-accessible pile")
	work(y,15)
	expect(y.worker_clock>14 and y.warehouse[9]==0,"The physical longer trip can't instantly drop heavy parts")
	var save:=y.snapshot()
	var loaded:=Yard.new()
	expect(loaded.restore(save) and loaded.worker_freight==9 and loaded.worker_clock>14,"Long pending trip and old assignment survive save")
	var invalid:=save.duplicate(true)
	invalid["worker_freight"]=5
	expect(not loaded.restore(invalid),"An invalid freight part cannot enter the route table")
	invalid=save.duplicate(true)
	invalid["zone"]=2
	invalid["projects"]["dispatch"]=false
	expect(not loaded.restore(invalid),"Impossible cross-zone freight cannot restore")
	var overnight:=Yard.new()
	expect(overnight.restore(save),"Isolated pending trip restores before dusk")
	overnight.day_mass=overnight.close_quota()
	overnight.mass_total=overnight.day_mass
	overnight.position=Yard.REST
	expect(overnight.close_shift(),"Pending work doesn't falsely block closing the day")
	overnight.tick(8.2)
	expect(overnight.worker_freight==9 and overnight.worker_clock==loaded.worker_clock and overnight.warehouse[9]==0,"Night neither delivers nor duplicates the pending job")
	work(overnight,4)
	expect(overnight.warehouse[9]==1 and overnight.worker_freight==-1,"The same single earlier request can finish after dawn")
	work(loaded,4)
	expect(loaded.warehouse[9]==1 and loaded.stock[18]==y.stock[18]-1 and loaded.worker_freight==-1 and loaded.worker_focus==Yard.WORKER_KIT,"One physical delivery, then usual Kit resumes")
	work(loaded,30)
	expect(loaded.warehouse[9]==1,"A completed order never loops")
	y.warehouse[0]=y.storage_capacity()
	work(y,20)
	expect(y.worker_clock==0.0 and y.warehouse[9]==0 and y.worker_freight==9,"A full warehouse pauses pending freight without consuming the pile")
	y.warehouse[0]=0
	y.stock[18]=0
	work(y,30)
	expect(y.worker_clock==0.0 and y.warehouse[9]==0,"A depleted pile is never replaced with phantom stock")
	y.stock[18]=1
	work(y,15)
	expect(y.warehouse[9]==0 and y.cancel_worker_freight() and y.stock[18]==1,"Restocking does not give instant material, and cancellation gives nothing")
	save.erase("worker_freight")
	save["worker_clock"]=0.0
	expect(loaded.restore(save) and loaded.worker_freight==-1 and loaded.worker_focus==Yard.WORKER_KIT,"Legacy saves continue the original role")
