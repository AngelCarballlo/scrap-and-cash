extends RefCounted

# All inputs are real wall-clock frame intervals in milliseconds, not simulated delta.
static func summarize(samples: PackedFloat64Array) -> Dictionary:
	if samples.is_empty():
		return {}
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	var over_60 := 0
	var over_25 := 0
	var over_30 := 0
	for ms in sorted:
		total += ms
		over_60 += int(ms > 1000.0 / 60.0)
		over_25 += int(ms > 25.0)
		over_30 += int(ms > 1000.0 / 30.0)
	var tail := maxi(1, ceili(sorted.size() * .01))
	var tail_sum := 0.0
	for i in range(sorted.size() - tail, sorted.size()):
		tail_sum += sorted[i]
	return {
		"frames": sorted.size(), "fps": 1000.0 * sorted.size() / maxf(total, .001),
		"frame_p50_ms": percentile(sorted,.50), "frame_p90_ms": percentile(sorted,.90),
		"frame_p95_ms": percentile(sorted,.95), "frame_p99_ms": percentile(sorted,.99),
		"one_percent_low_fps": 1000.0 * tail / maxf(tail_sum,.001),
		"over_16_67_ms": over_60, "over_25_ms": over_25, "over_33_33_ms": over_30
	}

static func percentile(sorted: PackedFloat64Array, p: float) -> float:
	return sorted[clampi(ceili(sorted.size()*p)-1,0,sorted.size()-1)]
