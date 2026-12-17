extends RefCounted

const S := preload("res://scripts/siding.gd")
const PORCELAIN := S.PORCELAIN
const INK := "#25323a"
var approach:Node3D
var work:Node3D
var result:Node3D

func _init(room, id:int):
	if id==S.LIGHT:
		_optics(room)
	elif id==S.LOFT:
		_loft(room)

func _piece(room, title:String) -> Node3D:
	var root:=Node3D.new()
	root.name=title
	room.assembly.add_child(root)
	return root

func _box(room, root:Node3D, at:Vector3, size:Vector3, tint:String) -> MeshInstance3D:
	return room.w._box(root,at,size,tint)

func _floor_line(room, root:Node3D, a:Vector2, b:Vector2, tint:String, width:float):
	var center:Vector2=(a+b)*.5
	var segment:MeshInstance3D=_box(room,root,Vector3(center.x,.068,center.y),Vector3(a.distance_to(b),.036,width),tint)
	segment.rotation.y=-a.angle_to_point(b)

func _arrow(room, root:Node3D, tip:Vector2, direction:Vector2):
	var tail:=tip-direction*.25
	var side:=direction.orthogonal()*.14
	for end in [tail+side,tail-side]:
		_floor_line(room,root,end,tip,INK,.135)
		var center:Vector2=(end+tip)*.5
		var stripe:MeshInstance3D=_box(room,root,Vector3(center.x,.093,center.y),Vector3(tip.distance_to(end),.014,.078),PORCELAIN)
		stripe.rotation.y=-end.angle_to_point(tip)

func _optics(room):
	approach=_piece(room,"OpticsApproach")
	var mark:=S.OPTICS_MARK
	# Guide each side of the centerline: the robot cannot hide both cues.
	for side in [-1,1]:
		_arrow(room,approach,mark+Vector2(side*.63,.36),Vector2(-side*.66,-1.).normalized())
		var x:float=mark.x+side*.70
		var plate:=_box(room,room.assembly,Vector3(x,.067,mark.y),Vector3(.33,.062,.61),INK)
		plate.name="OpticsFootplateLeft" if side<0 else "OpticsFootplateRight"
		_box(room,room.assembly,Vector3(x,.107,mark.y-.10),Vector3(.24,.025,.27),PORCELAIN)
		_box(room,room.assembly,Vector3(x,.107,mark.y+.12),Vector3(.15,.025,.13),PORCELAIN)
	result=_piece(room,"LensLive")
	# The fitted jewel and its shutters are proud of the same receiver face.
	var face:=S.Faro.SIGNAL_FACE
	var lit:MeshInstance3D=room.w._cyl(result,face,.151,.064,S.ICE,20)
	lit.rotation.x=PI*.5
	lit.material_override=room.w._mat(S.ICE,true)
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		var offset:Vector2=axis*.239
		var shutter:MeshInstance3D=_box(room,result,face+Vector3(offset.x,offset.y,.021),Vector3(.14,.047,.045),PORCELAIN)
		shutter.rotation.z=Vector2.RIGHT.angle_to(axis)
		shutter.material_override=room.w._mat(PORCELAIN,true)
	result.hide()

func _loft(room):
	approach=_piece(room,"HaulApproach")
	var hook:=S.LOFT_HOOK
	var toward_hook:=Vector2(-.88,-.48).normalized()
	_arrow(room,approach,hook+Vector2(.58,.52),toward_hook)
	_arrow(room,approach,hook+Vector2(1.0,.76),toward_hook)
	# A raised wire eye, fixed to the lever, identifies the attachment point.
	_box(room,approach,Vector3(hook.x+.19,1.32,hook.y-.88),Vector3(.13,.27,.11),S.COPPER)
	room.w._torus(approach,Vector3(hook.x+.19,1.51,hook.y-.88),.12,.21,PORCELAIN)
	work=_piece(room,"HaulLane")
	for x in [-.81,.12,1.05]:
		_arrow(room,work,Vector2(x,2.77),Vector2.RIGHT)
	work.hide()
	# The rail has a fixed stop, and its catch drops when the load is secure.
	var stop:=Vector3(S.LOFT_STOP,.14,2.74)
	_box(room,room.assembly,stop,Vector3(.29,.19,.50),INK)
	for side in [-1,1]:
		_box(room,room.assembly,stop+Vector3(0,.12,side*.18),Vector3(.19,.13,.09),S.GOLD)
	result=_piece(room,"HaulLatched")
	var catch_bar:=_box(room,result,stop+Vector3(0,.10,0),Vector3(.22,.095,.33),PORCELAIN)
	catch_bar.material_override=room.w._mat(PORCELAIN,true)
	result.hide()

func show_stage(open:bool, attached:bool=false):
	approach.visible=not open and not attached
	if work!=null:
		work.visible=attached
	result.visible=open
