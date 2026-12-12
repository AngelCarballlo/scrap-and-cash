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
	print("Targeted crew stock: ", "PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
