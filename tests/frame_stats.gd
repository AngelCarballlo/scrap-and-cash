extends SceneTree

const Stats := preload("res://tools/frame_stats.gd")

func _initialize() -> void:
	var times := PackedFloat64Array()
	for i in 100:
		times.append(10.0 if i<95 else (20.0 if i<98 else (30.0 if i==98 else 50.0)))
	var s := Stats.summarize(times)
	var ok: bool = s.frames==100 and s.frame_p50_ms==10.0 and s.frame_p95_ms==10.0 and s.frame_p99_ms==30.0
	ok = ok and s.over_16_67_ms==5 and s.over_25_ms==2 and s.over_33_33_ms==1
	ok = ok and is_equal_approx(s.one_percent_low_fps,20.0) and Stats.summarize(PackedFloat64Array()).is_empty()
	print("Frame statistics: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
