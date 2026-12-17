extends SceneTree
const Yard := preload("res://scripts/yard.gd")
const S := Yard.Siding

func _initialize() -> void:
	var y := Yard.new()
	for version in [1,2]:
		for code in [230,S.COMPLETE]:
			var data := y.snapshot()
			data.installations.version=version
			data.installations.circuits[S.LIGHT]=code
			var restored:=Yard.new()
			if not restored.restore(data):
				push_error("Cannot restore installation schema %d"%version)
				quit(1)
				return
			var expected:int = code if version==2 or code==S.COMPLETE else 0
			if restored.circuits[S.LIGHT]!=expected or restored.station_open(S.LIGHT)!=(code==S.COMPLETE):
				push_error("Restored optics unexpectedly changed completion %d/%d"%[version,code])
				quit(1)
				return
			if code!=S.COMPLETE:
				restored.phase="day"
				restored.indoors=true
				restored.in_siding=true
				restored.station=S.LIGHT
				restored.room_position=Vector2(0.,2.75)
				restored.walk_inside(Vector2.UP,.14)
				if not restored.station_open(S.LIGHT):
					push_error("Partial state prevented new alignment")
					quit(1)
					return
	print("Optics v1/v2 partial and complete PASS")
	quit()
