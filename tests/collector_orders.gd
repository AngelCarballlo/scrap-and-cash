extends SceneTree

const Yard := preload("res://scripts/yard.gd")
var failures := 0

func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		printerr(why)

func work(y: Yard, seconds: float) -> void:
	for i in roundi(seconds*4.):
		y.tick(.25)

func pair() -> Yard:
	var y := Yard.new()
	y.zone = 2
	y.day = 3
	y.workers = 2
	y.position = Yard.SHOP
	y.stock.fill(0)
	return y

func split_sources() -> void:
	var y := pair()
	y.stock[1] = 1
	y.stock[5] = 1
	check(y.order_worker(0,1) and y.order_worker(0,1,true),"Both robots accept cables")
	y.tick(.25)
	var first := y.worker_site()
	var second := y.worker_site(true)
	check(first in [1,5] and second in [1,5] and first!=second,"Identical orders split the two cable piles")
	if first<0 or second<0:
		return
	y.stock[first] = 0 # Player took the last piece before the robot arrived.
	y.tick(.05)
	check(y.worker_returning() and y.worker_load_count()==0,"Turn back early instead of chasing an empty pile")
	y.stock[30] = 1
	work(y,1.)
	check(y.worker_site()==30 and y.worker_site(true)==second,"Retarget another free cable pile, not the partner's")
	work(y,22.)
	check(y.warehouse[1]==2 and y.cash==0 and y.kg()==0,"Only the two remaining cables reach storage")

func shared_source() -> void:
	var y := pair()
	y.stock[1] = 1
	y.stock[2] = 1
	y.order_worker(0,1)
	y.order_worker(0,1,true)
	y.tick(.25)
	check(y.worker_site()==1 and y.worker_site(true)==-1 and y.stock[1]==1,"Only one robot leaves for the last cable; it stays collectible")
	check(y.worker_order_status(true)=="Otro robot va a recogerlo","The idle robot explains the shared target")
	check(y.order_worker(0,2),"Change the first order before pickup")
	work(y,1.5)
	check(y.worker_site()==2 and y.worker_site(true)==1,"The second robot takes over the released pile")
	work(y,15.)
	check(y.warehouse[1]==1 and y.warehouse[2]==1,"Both deliver once, even after reassignment")
	check(y.worker_order_status()=="Sin piezas · cambia la orden","No silent change to Todo when a part runs out")

func shared_warehouse() -> void:
	var y := pair()
	y.stock[1] = 4
	y.stock[2] = 4
	y.warehouse[0] = y.storage_capacity()-5 # One cable (2 kg) and one tube (3 kg).
	y.order_worker(0,1)
	y.order_worker(0,2,true)
	for i in 50:
		y.tick(.25)
		if y.worker_load_count()>0:
			break
	check(y.worker_load_count()==1 and y.worker_returning(),"Leave room for the second robot's tube before leaving the cable pile")
	var restored := Yard.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(y.snapshot()))),"Restore both orders mid-delivery")
	work(restored,20.)
	check(restored.stored()==restored.storage_capacity() and restored.warehouse[1]==1 and restored.warehouse[2]==1,"Two different weights fill the last five kilos exactly")
	check(restored.stock[1]==3 and restored.stock[2]==3 and restored.worker_load_count()+restored.worker_load_count(true)==0,"No stranded loads or lost stock")
	check(restored.worker_order_status()=="Haz sitio en el almacén","An idle robot reports a full warehouse")
	check(restored.order_worker(0,-1,true),"Switch the second robot to the press")
	work(restored,20.)
	check(restored.cash>0 and restored.warehouse[1]==1,"Warehouse limits do not block Todo deliveries")

func player_priority() -> void:
	var y := pair()
	y.stock[1] = 2
	y.stock[5] = 2
	y.warehouse[0] = y.storage_capacity()-2
	y.order_worker(0,1)
	y.order_worker(0,1,true)
	y.tick(.25)
	check(y.worker_site()>=0 and y.worker_site(true)==-1,"Only one robot leaves if there is room for just one piece")
	for i in 50:
		y.tick(.25)
		if y.worker_load_count()>0:
			break
	y.position = Yard.STOCKROOM
	y.bag[0] = 1
	check(y.move_warehouse_piece(0,true) and y.order_worker(1,-1),"Player can still store items and queue a new order")
	work(y,10.)
	check(y.worker_load_count()==1 and y.worker_order_status()=="Haz sitio en el almacén","Queued order never hides a blocked delivery")
	check(y.move_warehouse_piece(0,false),"Player can clear the missing space")
	work(y,1.)
	check(y.warehouse[1]==1 and y.worker_load_count()==0 and y.worker_order_status()=="Tolva por reparar","Deliver once to the original destination before switching orders")

func blocked_target() -> void:
	var y := pair()
	y.workers = 1
	y.stock[4] = 2
	y.order_worker(0,3)
	check(y.worker_order_status()=="Necesitas palanca N1","Missing tool is not reported as missing scrap")
	y.tool = 1
	y.add_solid(Rect2(y.sites[4].at-Vector2(2,2),Vector2(4,4)))
	y.tick(.25)
	check(y.worker_site()==-1 and y.worker_order_status()=="Ruta bloqueada · cambia de bioma","Explain a blocked route without taking the part")
	y.solids.clear()
	y.solid_unlocks.clear()
	work(y,1.5)
	check(y.worker_site()==4 and y.worker_order_status()=="De camino","Retry the same filter once the route reopens")

func _initialize() -> void:
	blocked_target()
	shared_warehouse()
	player_priority()
	split_sources()
	shared_source()
	var y := Yard.new()
	if not y.has_method("order_worker"):
		check(false,"Missing persistent orders for individual collectors")
		quit(1)
		return
	y.zone = 1
	y.tool = 1
	y.intro_step = Yard.Intro.DONE
	y.workers = 2
	y.position = Yard.SHOP
	check(not y.call("order_worker",3,-1),"Cannot send a collector to a locked biome")
	check(y.call("order_worker",1,3),"Accept radiators from the Vertedero")
	check(y.call("order_worker",0,-1,true),"Second collector accepts independent Todo order")
	check(y.call("worker_filter")==3 and y.call("worker_filter",true)==-1,"Orders are independent")
	var original := y.stock.duplicate()
	for id in ["shovel","speed","battery","load"]:
		var recipe: Dictionary = y.call("worker_upgrade_recipe",id)
		check(not recipe.is_empty() and not y.call("upgrade_worker",id),"Upgrade requires parts: "+id)
		for kind in recipe:
			y.warehouse[kind] = recipe[kind]
		check(y.call("upgrade_worker",id) and y.call("worker_upgrade_level",id)==1,"Build "+id)
		for kind in recipe:
			check(y.warehouse[kind]==0,"Consumes exactly the recipe for "+id)
	var loaded := Yard.new()
	check(loaded.restore(y.snapshot()) and loaded.call("worker_zone")==1 and loaded.call("worker_upgrade_level","shovel")==1,"Assignments and upgrades survive reload")

	for i in 220:
		y.tick(.25)
		if y.call("worker_load_count")>0:
			break
	check(y.call("worker_load_count")>1,"Shovel fills the rack with several matching real parts")
	check(y.call("order_worker",0,-1) and y.call("worker_zone")==0,"Accept next order while carrying without diverting existing cargo")
	for i in y.sites.size():
		if y.sites[i].zone==1 and y.sites[i].part!=3:
			check(y.stock[i]==original[i],"Filtered collector ignored other parts")
	var saved := Yard.new()
	check(saved.restore(y.snapshot()) and saved.call("worker_load_count")==y.call("worker_load_count"),"Collected pieces are not lost on reload")
	work(saved,43.)
	check(saved.warehouse[3]>0,"Filtered pieces arrive intact in storage")
	check(saved.cash>0,"Todo from Desguace goes to the working press and pays out")

	var remote := Yard.new()
	remote.zone = 1
	remote.tool = 1
	remote.intro_step = Yard.Intro.DONE
	remote.workers = 1
	remote.position = Yard.SHOP
	check(remote.call("order_worker",1,-1),"Can assign an open zone before repairing its tolva")
	var before := remote.stock.duplicate()
	work(remote,8.)
	check(before==remote.stock and remote.cash==0,"No remote cash or removed parts without repaired transport")
	remote.freight.open_mask = 1
	for i in 240:
		remote.tick(.25)
		if remote.freight.station_busy(0):
			break
	check(remote.freight.station_busy(0),"Unfiltered remote collector physically delivers to the repaired tolva")
	work(remote,13.)
	check(remote.cash>0,"Freight pays only after processing")
	print("Collector orders: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
