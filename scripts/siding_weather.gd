extends RefCounted

const S := preload("res://scripts/siding.gd")
const BACK := "#23374a"
const OFF := "#5b7583"
const ON := "#a3f6e8"

var needle:Node3D
var bars:Array[MeshInstance3D] = []

# All moving parts are parented to the actual touch targets. The wind arrow
# is painted on the stationary console, so it remains a readable reference.
func fit(r,n:Node3D,slot:int,pivot:Node3D) -> void:
	var w=r.w
	var at:=pivot.position
	match slot:
		0:
			var wind:=Node3D.new()
			wind.name="WindDirection"
			r.assembly.add_child(wind)
			wind.position=at+Vector3(.53,-.035,.035)
			_arrow(w,wind,Vector3.ZERO,Vector3(.055,.027,.42),S.ICE)
			w._cyl(pivot,Vector3.ZERO,.43,.13,BACK)
			w._cyl(pivot,Vector3(0,.067,0),.34,.04,S.STEEL)
			var vane:=Node3D.new()
			pivot.add_child(vane)
			vane.rotation.y=PI
			_arrow(w,vane,Vector3(0,.121,0),Vector3(.085,.071,.60),S.GOLD)
			w._cyl(pivot,Vector3(0,.10,0),.087,.10,S.PORCELAIN,10)
		1:
			w._cyl(pivot,Vector3.ZERO,.32,.13,BACK)
			w._cyl(pivot,Vector3(0,.092,0),.20,.12,S.GOLD,16)
			w._cyl(pivot,Vector3(0,.16,0),.145,.037,S.PORCELAIN,16)
			# A gauge adjacent to the calibration button. Tick/needle position,
			# not colour alone, distinguishes an uncalibrated reading.
			var gauge=at+Vector3(0,.045,-.55)
			w._cyl(n,gauge,.36,.065,BACK,20)
			for i in 3:
				var arc:float=(i-1)*.92
				var offset:=Vector3(0,0,-.254).rotated(Vector3.UP,arc)
				w._box(n,gauge+offset+Vector3.UP*.044,Vector3(.043,.027,.079),S.PORCELAIN if i!=2 else S.ICE).rotation.y=arc
			needle=Node3D.new()
			needle.name="CalibrationNeedle"
			r.assembly.add_child(needle)
			needle.position=gauge+Vector3.UP*.118
			w._box(needle,Vector3(0,0,-.12),Vector3(.052,.031,.27),S.GOLD)
		2:
			w._cyl(pivot,Vector3.ZERO,.33,.13,BACK)
			w._cyl(pivot,Vector3(0,.12,0),.10,.24,S.COPPER,10)
			var dish:MeshInstance3D=w._cyl(pivot,Vector3(0,.26,-.04),.30,.079,S.ICE,16)
			dish.rotation.x=.65
			w._box(pivot,Vector3(0,.37,.09),Vector3(.11,.12,.19),BACK)
			var receiver=at+Vector3(0,.044,-.53)
			w._box(n,receiver,Vector3(.65,.09,.28),BACK)
			for i in 2:
				var p:Vector3=receiver+Vector3((i-.5)*.24,.058,0)
				var bar:MeshInstance3D=w._box(r.assembly,p,Vector3(.15,.024,.10+i*.072),OFF)
				bars.append(bar)

func _arrow(w,parent:Node3D,at:Vector3,dims:Vector3,color:String) -> void:
	w._box(parent,at,dims,color)
	for side in [-1,1]:
		var tip:=at+Vector3(side*dims.z*.15,0,dims.z*.37)
		w._box(parent,tip,Vector3(dims.x,dims.y,dims.z*.48),color).rotation.y=-side*.73

func show_state(r,code:int,open:bool,reduced:bool,dt:float) -> void:
	var aligned:=S.digit(code,0)==2
	var calibrated:=S.digit(code,1)==1
	var signal_level:=S.digit(code,2)
	var next:=0 if not aligned else (1 if not calibrated else 2)
	needle.rotation.y=.92 if calibrated else -.92
	for i in bars.size():
		var lit:=i<signal_level
		bars[i].material_override=r.w._mat(ON if lit else OFF,lit)
	for i in r.status.size():
		var ready:bool=not open and i==next
		r.status[i].material_override=r.w._mat(S.GOLD if ready else BACK,ready)
	r.device.rotation.y=0. if reduced else r.device.rotation.y+dt*(1.4 if aligned else .25)
