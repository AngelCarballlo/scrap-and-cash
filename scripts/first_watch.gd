extends RefCounted

# One timeline for staging, subtitles, foley and the return to the playable camera.
const COT := 2.15
const FENCE := 2.15
const PRY := 3.38
const IMPACT := 4.48
const WAKE := 5.20
const SAFE := 7.65
const PULLBACK := 7.65
const GESTURE := 10.55
const END := 13.20
const CUTS := [FENCE,WAKE,PULLBACK,GESTURE,END]
const SOUND := [
	[.45,"socket",-3.,.78],[1.11,"hatch",-2.,.82],
	[2.34,"foot_grit",-3.,.87],[2.91,"foot_grit",-2.,.74],[3.62,"girder",-3.,1.16],
	[IMPACT,"break",1.,.72],[4.82,"drop",-5.,1.1],[5.52,"switch",-3.,1.25],
	[6.28,"foot_plate",-6.,.74],[8.02,"foot_grit",-4.,.86]
]

static func in_cabin(t: float) -> bool:
	return t>=WAKE and t<PULLBACK

static func bedroom(w,t: float,reduced: bool,origin: Vector3) -> void:
	var awake := smoothstep(WAKE+.21,WAKE+.41,t)
	var rise := float(t>=WAKE+.34) if reduced else smoothstep(WAKE+.27,WAKE+1.14,t)
	w.worker.position = origin+Vector3(-2.18,1.08-.18*rise,.87-.96*rise)
	w.worker.rotation = Vector3(lerpf(-PI*.5,-.32,rise),.41*rise,0.)
	w.cargo.hide()
	for eye in w.eyes:
		eye.scale.y = lerpf(.08,1.08,awake)
	var close := t>=WAKE
	var target: Vector3 = w.eyes[0].global_position.lerp(w.eyes[1].global_position,.5) if close else origin+Vector3(-1.83,.96,.08)
	# Keep the cot and the awakened visor in the same shot; no overhead cut.
	w.cam.position = target+(Vector3(2.15,2.25,3.6).lerp(Vector3(1.6,1.55,3.9),rise) if close else Vector3(3.,6.,4.))
	w.cam.look_at(target,Vector3.UP)
	var aspect: float = w.size.x/w.size.y
	w.cam.size = maxf(2.05,1.68/aspect) if close else maxf(3.55,3.6/aspect)

static func exterior(w,t: float,reduced: bool,target: Vector3,offset: Vector3,span: float) -> void:
	var aspect: float = w.size.x/w.size.y
	var safe: Vector3 = w.vault_body.position+Vector3.UP*.56
	var gate: Vector3 = w.night_view._at(w.night_view.Raid.PORTS[1],.86)
	if t<COT:
		var close := 0. if reduced else smoothstep(.3,COT,t)
		target = safe+Vector3(.38,.17,.22)
		offset = Vector3(-2.6,2.1,4.7)
		span = maxf(2.42,3.10/aspect)*(1.-.1*close)
		w.worker.position = w.vault_body.position+Vector3(.84,.03,.87)
		w.worker.rotation.y = -2.29
		w.cargo.hide()
	elif t<WAKE:
		var track := 1. if reduced else smoothstep(FENCE,IMPACT-.4,t)
		target = gate-Vector3.RIGHT*lerpf(1.45,.38,track)
		offset = Vector3(-3.25,1.75,4.0)
		span = maxf(3.05,2.72/aspect)
	elif t<PULLBACK:
		var push := 0. if reduced else smoothstep(SAFE,PULLBACK,t)
		target = safe
		offset = Vector3(-1.4,1.35,4.)
		span = maxf(1.88,2.23/aspect)*(1.-.08*push)
	else:
		var progress := float(t>=PULLBACK+.3) if reduced else smoothstep(PULLBACK+.15,GESTURE,t)
		target = (gate-Vector3.RIGHT*1.65).lerp(target,progress)
		offset = Vector3(-4.,3.55,4.6).lerp(offset,progress)
		span = lerpf(maxf(3.6,5.25/aspect),span,progress)
	w.cam.size = span
	w.cam.position = target+offset
	w.cam.look_at(target,Vector3.UP)

# A touch trace only. Never send input to the raid or spend energy.
static func hint(canvas: Control,center: Vector2,t: float,reduced: bool) -> void:
	var fraction := 1. if reduced else smoothstep(.05,.81,fposmod(t-GESTURE,1.3))
	var start := center+Vector2(-39.,29.)
	var tip := start.lerp(center+Vector2(39.,-29.),fraction)
	canvas.draw_line(start,tip,Color("#132532"),8.,true)
	canvas.draw_line(start,tip,Color("#ffcf6a"),3.,true)
	canvas.draw_circle(tip,11.,Color("#182638d0"))
	canvas.draw_arc(tip,10.,0.,TAU,32,Color("#ffefd0"),2.6,true)
	canvas.draw_circle(tip,4.,Color("#ffcf6a"))
