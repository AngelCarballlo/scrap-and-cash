extends "res://scripts/workshop.gd"

# Windward red and limewash stripes, a walkway around the lantern and
# the keeper's lean-to backed against the tapered drum.
const RED := "#c24237"
const LIME := "#eadfc8"
const LAMP := Vector3(.68,4.23,0)
var lantern: MeshInstance3D
var beam_light: MeshInstance3D

func build(world):
	place(world,Vector2(62.3,30.6),"WatchLight",Vector2(3.4,2.1))
	var x := LAMP.x
	box(0,.106,0,3.4,.212,2.1,PLATE)
	drum(x,.36,0,.963,.44,IRON,16)
	for i in 4:
		taper(x,.92+i*.725,0,.882-i*.071,.811-i*.071,.725,LIME if i%2==0 else RED,16)
	drum(x,.625,0,.90,.153,RED,16)
	for i in 3:
		var z := .861-.061*i
		box(x,1.33+i*.71,z,.252,.382,.078,IRON)
		box(x,1.33+i*.71,z+.052,.139,.266,.04,"#efc378")
	drum(x,3.53,0,.777,.18,LIME,16)
	taper(x,3.67,0,.71,1.,.181,PLATE,16)
	drum(x,3.79,0,1.025,.122,IRON,16)
	hoop(Vector3(x,4.18,0),.951,.057,IRON)
	for i in 12:
		var u := Vector2.from_angle(TAU*i/12.)
		drum(x+u.x*.95,4.,u.y*.95,.03,.35,IRON,6)
		if i%2==0:
			drum(x+u.x*.543,4.24,u.y*.543,.047,.89,IRON,6)
	drum(x,3.927,0,.623,.139,RED)
	drum(x,4.645,0,.746,.127,IRON)
	taper(x,4.905,0,.77,.111,.434,RED)
	drum(x,5.222,0,.057,.36,BRASS,8)
	_keeper()
	bake()
	frame=Node3D.new()
	drum(0,0,0,.41,.615,"#ffcd68")
	for i in 4:
		drum(0,(i-1.5)*.136,0,.446,.09,"#fff4bf")
	box(0,0,.31,.52,.62,.21,BRASS)
	lantern=bake("Lantern",LAMP)
	_beam()

func _keeper():
	box(-.924,.923,0,1.41,1.56,1.58,LIME)
	box(-.924,.409,0,1.44,.38,1.612,PLATE)
	box(-.924,1.866,0,1.61,.14,1.98,RED).rotation.z=.22
	for i in 6:
		box(-.924,1.943,-.86+i*.342,1.62,.057,.061,"#963836").rotation.z=.22
	box(-1.11,.88,.816,.62,1.294,.10,IRON)
	for i in 4:
		box(-1.31+i*.136,.846,.88,.116,1.177,.066,TEAL)
	drum(-.925,.84,.92,.048,.069,BRASS).rotation.x=PI*.5
	box(-.531,1.089,.811,.333,.468,.096,IRON)
	box(-.531,1.089,.879,.228,.366,.053,"#f7d688")
	for x in [-1.51,-.47]:
		box(x,1.06,-.838,.159,.74,.12,TEAL)
	box(-.99,1.06,-.83,.73,.60,.096,IRON)
	box(-.99,1.06,-.896,.61,.48,.07,"#ffca65")

func _beam():
	# One translucent tapered shaft, fading at its far end. No shadow or
	# realtime spotlight pass on mobile; the optic still turns in daylight.
	var cone := CylinderMesh.new()
	cone.radial_segments=12
	cone.rings=0
	cone.height=6.9
	cone.top_radius=.151
	cone.bottom_radius=.99
	cone.cap_bottom=false
	cone.cap_top=false
	var glass := StandardMaterial3D.new()
	glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("#ffe29f73"),Color("#ffe29f00")])
	# CylinderMesh maps its walls to 0..0.5 even when both caps are absent.
	fade.fill_to=Vector2(0,.50)
	glass.texture_repeat=false
	glass.albedo_texture=fade
	cone.material=glass
	beam_light=MeshInstance3D.new()
	beam_light.mesh=cone
	beam_light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.add_child(beam_light)
	beam_light.rotation.x=1.16
	beam_light.position=Vector3(0,-1.47,-3.39)
	beam_light.hide()

func pose(time:float,active:bool):
	lantern.rotation.y = TAU*time/6.
	beam_light.visible = active
