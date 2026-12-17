extends RefCounted

const DARK := "#283c44"
const STEEL := "#bfd0c7"
const BRASS := "#d7a452"

# Each core is a readable installed component, not inventory scrap or a coin stack.
static func build(w,root: Node3D,i: int,tint: String) -> void:
	match i:
		0,4,13:
			_gear(w,root,Vector3.ZERO,.25,tint)
			if i==13: _gear(w,root,Vector3(.24,.06,-.075),.15,STEEL)
			elif i==0: _gear(w,root,Vector3(-.22,.10,0),.145,BRASS)
		1,2,6,7,12:
			_cell(w,root,i,tint)
		3,5:
			_bar(w,root,Vector3(0,0,-.135),Vector3(.49,.105,.12),DARK)
			for side in [-1.,1.]:
				_bar(w,root,Vector3(.185*side,0,-.018),Vector3(.12,.105,.28),tint)
				_bar(w,root,Vector3(.185*side,0,.12),Vector3(.126,.11,.084),STEEL if side<0 else BRASS)
			if i==5:
				_bar(w,root,Vector3(0,.05,-.17),Vector3(.32,.045,.055),BRASS)
		8,9,10,11:
			_blueprint(w,root,i,tint)
		14:
			_gear(w,root,Vector3.ZERO,.24,tint)
			w._cyl(root,Vector3(0,.14,0),.085,.14,BRASS)
		15:
			w._cyl(root,Vector3(0,-.07,0),.22,.13,DARK,12)
			w._cyl(root,Vector3(0,.054,0),.139,.135,tint,12).material_override = w._mat(tint,true)
			w._cyl(root,Vector3(0,.145,0),.19,.055,STEEL,12)
			for end in [-1.,1.]:
				_bar(w,root,Vector3(end*.144,.045,0),Vector3(.032,.19,.055),DARK)
		16:
			w._cyl(root,Vector3.ZERO,.19,.065,DARK,12)
			_bar(w,root,Vector3(0,.065,0),Vector3(.45,.07,.065),STEEL)
			for sign_ in [-1.,1.]:
				_bar(w,root,Vector3(.17,.071,sign_*.085),Vector3(.19,.067,.059),tint).rotation.y = sign_*.72
			_bar(w,root,Vector3(-.19,.065,0),Vector3(.12,.082,.19),BRASS)
		17:
			_bar(w,root,Vector3.ZERO,Vector3(.61,.125,.18),tint)
			for side in [-1.,1.]:
				_bar(w,root,Vector3(.12*side,-.055,0),Vector3(.24,.075,.31),STEEL).rotation.y = side*.24
			_bar(w,root,Vector3(0,.082,0),Vector3(.42,.04,.074),BRASS)
		18:
			_bar(w,root,Vector3.ZERO,Vector3(.54,.11,.33),DARK)
			for n in 5:
				_bar(w,root,Vector3((n-2)*.096,.057,0),Vector3(.052,.062,.30),STEEL if n%2 else tint)
			for end in [-1.,1.]:
				_bar(w,root,Vector3(0,.091,end*.131),Vector3(.53,.052,.045),BRASS)

# A shallow lift in the rebuilt bay, flush enough to walk over once claimed.
static func build_platform(w,root: Node3D) -> void:
	_bar(w,root,Vector3(0,-.087,0),Vector3(1.21,.25,.88),DARK)
	_bar(w,root,Vector3(0,.036,0),Vector3(1.25,.082,.91),"#718480")
	for side in [-1.,1.]:
		_bar(w,root,Vector3(side*.56,.08,0),Vector3(.105,.026,.86),STEEL)
		for end in [-1.,1.]:
			w._cyl(root,Vector3(.554*side,.101,.359*end),.035,.022,DARK,8)
	for i in 5:
		_bar(w,root,Vector3((i-2)*.215,.06,.428),Vector3(.097,.028,.037),BRASS)

static func _bar(w,root: Node3D,at: Vector3,dimensions: Vector3,hex: String) -> MeshInstance3D:
	return w._box(root,at,dimensions,hex)

static func _gear(w,root: Node3D,at: Vector3,radius: float,tint: String) -> void:
	w._cyl(root,at,radius*.82,.082,DARK,12)
	for i in 8:
		var a := TAU*i/8.
		var tooth := _bar(w,root,at+Vector3(sin(a),0,cos(a))*radius*.84,Vector3(radius*.37,.103,radius*.48),tint)
		tooth.rotation.y = a
	w._cyl(root,at+Vector3.UP*.049,radius*.52,.054,tint,12)
	w._cyl(root,at+Vector3.UP*.081,radius*.25,.04,STEEL,8)

static func _cell(w,root: Node3D,i: int,tint: String) -> void:
	if i==12:
		w._cyl(root,Vector3.ZERO,.125,.44,STEEL,12).rotation.z = PI*.5
		for n in 6:
			w._cyl(root,Vector3((n-2.5)*.064,0.,0.),.157,.034,tint if n%2==0 else BRASS,12).rotation.z = PI*.5
		for end in [-1.,1.]:
			w._cyl(root,Vector3(.23*end,0.,0.),.133,.055,DARK,12).rotation.z = PI*.5
		return
	_bar(w,root,Vector3.ZERO,Vector3(.45,.16,.28),DARK)
	for end in [-1.,1.]:
		_bar(w,root,Vector3(.205*end,.014,0.),Vector3(.08,.188,.283),STEEL)
		_bar(w,root,Vector3(.251*end,0.,0.),Vector3(.08,.096,.10),BRASS)
	for k in (4 if i==7 else 3):
		var lane := (k-1.5)*.081
		_bar(w,root,Vector3(lane,.094,0.),Vector3(.045,.024,.16),tint).material_override = w._mat(tint,true)
	if i==2:
		w._cyl(root,Vector3(.04,.161,0),.075,.12,BRASS,8)

static func _blueprint(w,root: Node3D,i: int,tint: String) -> void:
	_bar(w,root,Vector3(0,-.063,0),Vector3(.60,.056,.37),DARK)
	_bar(w,root,Vector3(0,-.028,0),Vector3(.55,.02,.321),tint)
	match i:
		8:
			_bar(w,root,Vector3(0,.032,0),Vector3(.34,.076,.155),STEEL)
			for f in [-1,0,1]:
				_bar(w,root,Vector3(f*.092,.026,.117),Vector3(.07,.069,.10),STEEL)
		9:
			_gear(w,root,Vector3(0,.036,0),.153,STEEL)
		10:
			for n in 4:
				_bar(w,root,Vector3((n-1.5)*.084,.034,0),Vector3(.057,.082,.185),STEEL).rotation.y=.36
		11:
			for side in [-1.,1.]:
				_bar(w,root,Vector3(side*.09,.026,.038),Vector3(.078,.084,.168),STEEL).rotation.y=side*.52
			_bar(w,root,Vector3(0,.032,-.066),Vector3(.193,.081,.066),STEEL)
