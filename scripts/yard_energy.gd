extends RefCounted

const MAX_ENERGY := 100
const BASE_COST := [1,2,3,6,5,7,9,10,7,12,14,2,3,1,6,4,5,9,4,8,13,15,12]
const EFFICIENCY := [1.0,0.75,0.56]
const TOOL_TIME := [1.0,0.88,0.77,0.66]

static func cost(part: int, efficiency: int) -> int:
	if part < 0 or part >= BASE_COST.size() or BASE_COST[part] == 0:
		return 0
	return maxi(1, ceili(float(BASE_COST[part])*EFFICIENCY[clampi(efficiency,0,2)]))

static func seconds(base: float, tool: int, energy: int, efficiency: int, part: int) -> float:
	var spend_: int = cost(part,efficiency)
	var physical_time: float = maxf(0.06,base) * TOOL_TIME[clampi(tool,0,3)]
	if spend_ <= 0 or energy >= spend_:
		return physical_time
	# A last partial effort is slower; the yard locks all work at zero.
	return physical_time * (1.0 + .62 * (1.0 - clampf(float(energy)/spend_,0.0,1.0)))

static func spend(energy: int, part: int, efficiency: int) -> int:
	return maxi(0,clampi(energy,0,MAX_ENERGY)-cost(part,efficiency))
