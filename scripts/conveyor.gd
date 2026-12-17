extends RefCounted

# Read-only decoder for saves predating the dismantling of the sorting line.
const TRAVEL := 4.
const SOURCES := [12,13,14,15,16,17]
var enabled := false
var source := -1
var remaining := 0.
var processing := false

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
