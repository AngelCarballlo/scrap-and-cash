extends RefCounted

# A walking transformer. The dark slit down the back splits into two enamel
# covers, exposing the same copper windings as the Central's collectors.
const COPPER := "#dc7042"
const BRASS := "#ffbc5b"
const INK := "#22263d"
const SHELL := "#843e58"
const EMBER := "#ff5268"
const LEMON := "#fff4a8"

static func build(view,model: Node3D) -> Array:
	var w = view.w
	model.scale = Vector3.ONE*1.14
	var body: Node3D = view._joint(model,Vector3.UP*.72)
	var head: Node3D = view._joint(body,Vector3(0,.41,.42))
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	var wings: Array[Node3D] = []
	# Lantern abdomen: iron cradle, porcelain spacers, wound coil and bull's-eye.
	w._box(body,Vector3(0,.17,-.12),Vector3(.88,.52,1.05),INK)
	w._cyl(body,Vector3(0,.45,-.27),.46,.32,SHELL,12)
	for i in 3:
		w._cyl(body,Vector3(0,.42+.14*i,-.27),.49-.025*i,.084,COPPER,12)
	w._cyl(body,Vector3(0,.82,-.27),.42,.16,BRASS,12)
	w._cyl(body,Vector3(0,.93,-.27),.37,.11,INK,12)
	w._box(head,Vector3.ZERO,Vector3(.82,.47,.48),COPPER)
	w._box(head,Vector3(0,.03,.20),Vector3(.69,.34,.19),INK)
	for side in [-1,1]:
		var arm: Node3D = view._joint(body,Vector3(side*.43,.33,.31))
		var leg: Node3D = view._joint(model,Vector3(side*.26,.70,-.09))
		arms.append(arm)
		legs.append(leg)
		w._box(leg,Vector3(0,-.26,0),Vector3(.26,.55,.3),INK)
		w._box(leg,Vector3(0,-.56,.04),Vector3(.37,.26,.56),SHELL)
		w._box(leg,Vector3(0,-.48,.29),Vector3(.35,.15,.13),COPPER)
		w._cyl(arm,Vector3.ZERO,.21,.23,BRASS,8).rotation.z = PI*.5
		w._box(arm,Vector3(0,-.26,0),Vector3(.18,.49,.19),INK)
		w._cyl(arm,Vector3(0,-.48,.07),.16,.19,COPPER,8)
		w._box(head,Vector3(side*.21,.38,0),Vector3(.055,.54,.055),INK).rotation.z = -side*.43
		w._cyl(head,Vector3(side*.33,.62,0),.084,.13,BRASS,8)
		w._cyl(head,Vector3(side*.17,.07,.29),.115,.06,BRASS,10).rotation.x = PI*.5
		# Each wing is one opaque batch plus two illuminated inspection windows.
		var wing: Node3D = view._joint(body,Vector3(side*.22,1.,.31))
		wings.append(wing)
		var shell := Node3D.new()
		w._cyl(shell,Vector3(0,0,-.65),.37,.16,INK,12).scale.z = 2.
		w._cyl(shell,Vector3(0,.09,-.65),.32,.08,BRASS,12).scale.z = 2.17
		w._cyl(shell,Vector3(0,.15,-.67),.285,.07,COPPER,12).scale.z = 2.14
		w._box(shell,Vector3(0,.20,-.60),Vector3(.065,.04,.72),SHELL)
		for z in [-.48,-.94]:
			w._cyl(shell,Vector3(0,.225,z),.14,.055,INK,8)
		var skin := MeshInstance3D.new()
		skin.mesh = w.batches.bake(shell)
		wing.add_child(skin)
		shell.free()
		for z in [-.48,-.94]:
			w._cyl(wing,Vector3(0,.26,z),.082,.04,EMBER,8).material_override = w._mat(EMBER,true)
		w._cyl(wing,Vector3(0,.17,-.09),.12,.12,SHELL,8)
		w._cyl(wing,Vector3(0,.24,-.09),.075,.05,BRASS,6)
		var eye: MeshInstance3D = w._cyl(head,Vector3(side*.17,.07,.338),.079,.042,EMBER,10)
		eye.rotation.x = PI*.5
		eye.material_override = w._mat(EMBER,true)
	var core: MeshInstance3D = w._cyl(body,Vector3(0,1.02,-.27),.305,.11,LEMON,12)
	core.material_override = w._mat(LEMON,true)
	w._cyl(core,Vector3.UP*.08,.215,.055,"#fffde1",12).material_override = w._mat("#fffde1",true)
	w._cyl(core,Vector3.UP*.13,.10,.045,"#ffd373",8).material_override = w._mat("#ffd373",true)
	var halo: Node3D = view._joint(view.night_only,Vector3.ZERO)
	w._torus(halo,Vector3.ZERO,.58,.65,EMBER)
	halo.get_child(0).material_override = w._mat(EMBER,true)
	var bar: Sprite3D = w._combat_bar("#ff7464",false)
	model.hide()
	halo.hide()
	bar.hide()
	return [model,{"body":body,"head":head,"arms":arms,"legs":legs,"wings":wings,"core":core,"shield":null,"kind":"firefly"},halo,bar]

static func pose(rig: Dictionary,unit: Dictionary,windup: float,reduced: bool) -> void:
	var left: float = unit.get("charge",0.)
	var t := windup-left
	var open := 0.
	if left>0.:
		open = 1. if reduced else smoothstep(0.,.32,t)
	elif unit.has("charge"):
		open = 0. if reduced else smoothstep(.34,.64,unit.dash)
	for i in 2:
		var side := -1. if i==0 else 1.
		var wing: Node3D = rig.wings[i]
		wing.rotation.y = -side*(.21+1.12*open)
		wing.rotation.x = -.06+.27*open
		wing.rotation.z = side*(.15-.31*open)
		if left>0.:
			rig.arms[i].rotation.z = side*.84*open
			rig.legs[i].rotation.x = .18*side
	rig.core.visible = open>.01
	rig.core.scale = Vector3.ONE*(maxf(.01,open)*(1. if reduced else 1.+.12*sin(t*12.)))
	rig.core.position.y = .96+.18*open
