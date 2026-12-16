extends RefCounted

signal flow_changed(state: String,part: int)
# Separate the belt's work area from the T-02 loading apron.
const PANEL := Vector2(43.45,-11.2)
const TRAVEL := 4.
const SOURCES := [12,13,14,15,16,17]
var enabled := false
var source := -1
var remaining := 0.
var processing := false

func state() -> String:
	if processing:
		return "processing"
	if not enabled:
		return "off"
	if source<0:
		return "idle"
	return "sorting" if remaining<1. else "transport"

func can_reach(y) -> bool:
	return y.zone>=2 and y.phase=="day" and not y.driving and not y.indoors and y.near(PANEL)

func toggle(y) -> bool:
	if not can_reach(y) or y.belt==0:
		return false
	enabled = not enabled
	flow_changed.emit(state(),-1)
	y._emit("conveyor")
	return true

func tick(y,dt: float) -> void:
	if processing:
		if y.mass_pending==0:
			processing = false
			flow_changed.emit("complete",-1)
		return
	if not enabled or y.phase!="day" or y.zone<2 or y.belt==0:
		return
	if source<0:
		for i in SOURCES:
			var kind: int = y.sites[i].part
			# Protect both sites of a kind before taking a new part. A part
			# already on the rollers or in the press is never put back.
			if kind!=y.belt_reserve and y.stock[i]>0 and y.PARTS[kind][3]<=y.tool:
				source = i
				y.stock[i] -= 1
				remaining = TRAVEL/y.belt
				flow_changed.emit(state(),kind)
				y._emit("conveyor")
				break
		return
	var before := state()
	remaining = maxf(0.,remaining-dt)
	var part: int = y.sites[source].part
	if remaining>0. or y.mass_pending>0 or y.shovel.dump_left>0.:
		if before!=state():
			flow_changed.emit(state(),part)
		return
	var item: Array = y.PARTS[part]
	source = -1
	processing = true
	y._begin_feed(y.Port.MAIN,item[1],y._sale_amount(y.Port.MAIN,item[2]),false,false)
	flow_changed.emit(state(),part)

func pack() -> Array:
	return [enabled,source,remaining,processing]

func unpack(y,data: Variant,save: Dictionary) -> bool:
	if not data is Array or data.size()!=4 or not data[0] is bool or not data[3] is bool:
		return false
	if not y._int(data[1],-1,17) or not y._finite(data[2]) or data[2]<0 or data[2]>TRAVEL:
		return false
	source = int(data[1])
	enabled = data[0]
	remaining = data[2]
	processing = data[3]
	if (enabled or source!=-1 or processing) and (save.zone<2 or save.belt==0):
		return false
	if processing and (source!=-1 or save.mass_pending<=0 or save.get("batch_port")!=y.Port.MAIN):
		return false
	return (source==-1 and remaining==0.) or source in SOURCES
