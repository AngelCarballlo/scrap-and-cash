extends SceneTree

const Yard=preload("res://scripts/yard.gd")
var failures:=0
func expect(ok:bool,why:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",why)

func _initialize()->void:
	var y:=Yard.new()
	y.day=4
	y.day_mass=y.close_quota()
	y.mass_total=y.day_mass
	y.cash=476
	y.position=Yard.REST
	expect(y.close_shift(),"Use the real three-wave schedule")
	for i in range(13):
		y.tick(.25)
	var middle:Dictionary=JSON.parse_string(JSON.stringify(y.snapshot()))
	var loaded:=Yard.new()
	expect(loaded.restore(middle),"A resume after the first theft restores")
	var false_midnight:=middle.duplicate(true)
	false_midnight["night_waves"]=[-1]
	expect(not loaded.restore(false_midnight),"A fictitious mid-shift stop cannot replace a recorded debit")
	var first:int=476-loaded.cash
	expect(first>0,"The first wave really takes cash")
	# Redirect this isolated model trial to a finished defense on wave two.
	loaded.deterred=true
	loaded.raid_hp=0
	for i in range(30):
		loaded.tick(.25)
	var report:=loaded.last_shift
	var waves:Array=report.get("waves",[])
	expect(waves.size()==3 and waves[0]==first and waves[1]==-1 and waves[2]==report.stolen-first and waves[2]>0,"Receipt distinguishes both real losses and the stopped wave")
	var finished:Dictionary=JSON.parse_string(JSON.stringify(loaded.snapshot()))
	expect(y.restore(finished) and y.last_shift==report,"Detailed report survives JSON round-trip")
	if not waves.is_empty():
		finished["last_shift"]["waves"][0]=1000000000
		expect(not y.restore(finished) and y.last_shift==report,"Loss mismatches are rejected, without changing the prior report")
	finished["last_shift"].erase("waves")
	finished.erase("night_waves")
	expect(y.restore(finished) and not y.last_shift.has("waves"),"An old receipt keeps honest totals without imaginary details")
	middle.erase("night_waves")
	expect(y.restore(middle),"An old mid-night file remains playable")
	for i in range(30):
		y.tick(.25)
	expect(not y.last_shift.has("waves") and int(y.last_shift.get("stolen",0))>0,"No fictional first leg is filled in on a legacy mid-night restore")
	y=Yard.new()
	y.day_mass=y.close_quota()
	y.mass_total=y.day_mass
	y.position=Yard.REST
	expect(y.close_shift(),"An empty vault still plays its raid")
	y.tick(8.2)
	expect(y.last_shift.get("waves",[])==[0] and y.last_shift.repelled==0,"A raider visiting an empty vault isn't marked as driven away")
	# Isolated carry-over case, separate from the real-touch lane test.
	y=Yard.new()
	y.zone=3
	y.tool=3
	y.day=8
	y.day_mass=y.close_quota()
	y.mass_total=y.day_mass
	y.raid_salvage=true
	y.raid_salvage_till=true
	y.position=Yard.REST
	expect(y.close_shift(),"A second shift starts while the original till parcel is pending")
	y.deterred=true
	y.raid_hp=0
	y.tick(3.2)
	y.tick(5.1)
	expect(y.day==9 and y.raid_salvage and y.dawn_parcel_at()==Yard.TILL_SALVAGE,"A later safe defense never overwrites the pending till parcel")
	var continued:Dictionary=JSON.parse_string(JSON.stringify(y.snapshot()))
	expect(loaded.restore(continued) and loaded.raid_salvage_till and loaded.last_shift.get("till_wave",-1)==1,"Till parcel and second report survive a JSON round trip")
	var forged:=continued.duplicate(true)
	forged["last_shift"]["till_wave"]=2
	expect(not loaded.restore(forged),"A lane cannot be attributed to an intruder that had no till target")
	forged=continued.duplicate(true)
	forged["raid_salvage"]=false
	expect(not loaded.restore(forged),"No lane marker is accepted without a live parcel")
	loaded.position=Yard.TILL_SALVAGE
	loaded.bag[0]=loaded.capacity()
	expect(not loaded.recover_raid_stock() and loaded.raid_salvage_till,"Full sack leaves the same parcel in place")
	loaded.bag[0]=0
	expect(loaded.recover_raid_stock() and loaded.kg()==5 and not loaded.recover_raid_stock(),"Opening space recovers one kit exactly once")
	continued.erase("raid_salvage_till")
	continued["last_shift"].erase("till_wave")
	expect(loaded.restore(continued) and loaded.raid_salvage and loaded.dawn_parcel_at()==Yard.DAWN_SALVAGE and not loaded.last_shift.has("till_wave"),"Older saves retain the original parcel site and no invented lane metadata")
	print("Raid receipt and backward-compatible resume: ","PASS" if failures==0 else "FAIL (%d)"%failures)
	quit(failures)
