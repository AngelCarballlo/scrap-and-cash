extends SceneTree
const Raids := preload("res://scripts/yard_raids.gd")
class CivicMock extends RefCounted:
	var projects := ["expansion","ramp","tower","mortar","coil"]
	func has(id:String)->bool: return id in projects
class YardMock extends RefCounted:
	const VAULT := Vector2(-4.2,8.35)
	var civic := CivicMock.new()
	var projects := {"reinforce":false}
	var day := 4
	var zone := 1
	var night_clock := 0.
	var central_awake := true
	var watch_modules := [0,0,0]
	var solids := []
	var dog := false
	var cash := 500
	func max_energy()->int: return 100
	func has_cache(_i:int)->bool: return false
	func solid_active(_i:int)->bool: return false
	func civic_ports()->Array[Vector2]:
		return [Vector2(-18.3,6.35),Vector2(-18.3,9.),Vector2(-7,15.25),Vector2(0,15.25),Vector2(9.2,15.25),Vector2(18.1,9.),Vector2(18.1,5.)]
func _initialize():
	var y := YardMock.new()
	var watch := Raids.new()
	watch.begin(y)
	assert(watch.is_expanded and watch.raid_ports==y.civic_ports() and watch.enemies.size()==14)
	var seen := {}
	var water := false
	for i in range(1,601):
		watch.advance(y,i*Raids.STEP)
		assert(watch.shots.is_empty() and not watch.legacy_posts_active)
		for shot in watch.civic_shots:
			seen[shot.kind] = true
		for e in watch.enemies:
			if e.kind=="amphibian" and e.state=="approach" and e.on_water and e.at.y>22.:
				water = true
				assert(e.panel==4)
	assert(water and seen.has("tower") and seen.has("mortar") and seen.has("coil"))
	var reopened := Raids.new()
	assert(reopened.unpack(JSON.parse_string(JSON.stringify(watch.pack()))))
	y.night_clock = watch.time
	reopened.advance(y,y.night_clock)
	assert(reopened.stopped==watch.stopped and reopened.entered==watch.entered and reopened.lost==watch.lost and reopened.panels==watch.panels)
	y.zone = 2
	y.night_clock = 0.
	y.civic.projects.append("flak")
	var air := Raids.new()
	air.begin(y)
	assert(air.enemies.filter(func(e): return e.kind=="skimmer").size()==2,"Zone 3 adds two aerial scouts")
	var flight := false
	for i in range(1,481):
		air.advance(y,i*Raids.STEP)
		flight = flight or air.civic_shots.any(func(shot): return shot.kind=="flak" and shot.height>2.)
	assert(flight,"North AA intercepts flying scouts")
	y.civic.projects.clear()
	y.night_clock = 0.
	y.day = 1
	y.zone = 0
	var old := Raids.new()
	old.begin(y)
	assert(not old.is_expanded and old.raid_ports==Raids.PORTS and old.enemies.size()==5 and old.panels[1]==0 and old.panels[4]==0)
	for day in [1,2]:
		y.day = day
		var bare := Raids.new()
		bare.panels.fill(0) # No damage from breaching a fence.
		bare.begin(y)
		bare.advance(y,8.)
		assert(not bare.legacy_posts_active and bare.shots.is_empty() and bare.civic_shots.is_empty() and bare.stopped==0)
	print("Official civic raids: land+sea+air, four defenses, replay and manual start PASS")
	quit()
