extends SceneTree
## Original, static, vertex-painted asset. Rebuild with Godot 4.8:
## godot --headless --path . -s tools/build_freighter.gd
## X runs from stern to stem, +Z is the low side; the scene supplies the list.

const STEEL := Color("#36424a")
const TAR := Color("#192931")
const BLUE := Color("#3b6b70")
const PATINA := Color("#477969")
const DECK := Color("#714936")
const RUST := Color("#93412f")
const OXIDE := Color("#bf5b36")
const BRASS := Color("#d5953b")
const CREAM := Color("#ddc491")
const LIGHT := Color("#f1dbab")
const RED := Color("#cd4d30")
const GLASS := Color("#1c3947")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var surface := SurfaceTool.new()

func _initialize() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One continuous shell for each half. The stations give X, deck Y, half-beam.
	_shell([
		[-6.06,1.46,1.03],[-5.7,1.46,1.39],[-5.0,1.46,1.54],[-3.8,1.46,1.57],
		[-2.65,1.46,1.57],[-1.42,1.46,1.54],[-.81,1.18,1.51],[-.31,.53,1.35]
	],false)
	_shell([
		[1.49,.62,1.37],[2.13,1.03,1.5],[2.76,1.37,1.53],[3.58,1.37,1.45],
		[4.37,1.64,1.23],[5.16,1.79,.86],[5.8,1.92,.4],[6.12,1.99,.052]
	],true)
	_breach()
	_bridge()
	_funnel()
	_derrick()
	_foredeck()
	surface.index()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = .8
	surface.set_material(paint)
	var mesh := surface.commit()
	mesh.resource_name = "Freighter"
	var path := "res://assets/parts/freighter.res"
	var result := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
	print(path,": ",mesh.get_faces().size()/3," triangles; ",error_string(result))
	quit(result)

# Winding is clockwise in Godot. Use a facing hint so mirrored details cannot
# silently reverse, and share vertices only where paint and normals agree.
func _tri(a: Vector3,b: Vector3,c: Vector3,out: Vector3,tint: Color) -> void:
	var normal := (b-a).cross(c-a).normalized()
	var flip := normal.dot(out)>0.
	surface.set_normal(normal if flip else -normal)
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(c if flip else b)
	surface.add_vertex(b if flip else c)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,out: Vector3,tint: Color) -> void:
	_tri(a,b,c,out,tint)
	_tri(a,c,d,out,tint)

# Split a painted face along an irregular, tapered runoff line. The chips and
# the enamel share every edge, so neither decals nor alpha sorting are needed.
func _weather(a: Vector3,b: Vector3,c: Vector3,d: Vector3,out: Vector3,color: Color,chip: Color) -> void:
	var tooth := [[0.,.26],[.08,.32],[.11,.07],[.15,.12],[.19,.74],[.21,.17],[.36,.06],
		[.58,.04],[.61,.12],[.65,.47],[.69,.19],[.77,.04],[.94,.09],[1.,.26]]
	# Bias the deepest streak away from the adjacent chip on each panel.
	if a.x > b.x or a.z > b.z:
		tooth[4][1] = .37
		tooth[9][1] = .81
	var start := a
	var edge := a.lerp(d,tooth[0][1])
	var end := d
	for i in range(1,tooth.size()):
		var top := a.lerp(b,tooth[i][0])
		var bottom := d.lerp(c,tooth[i][0])
		var tip := top.lerp(bottom,tooth[i][1])
		_quad(start,top,tip,edge,out,chip)
		_quad(edge,tip,bottom,end,out,color)
		start = top
		edge = tip
		end = bottom

func _box(p: Vector3,size: Vector3,color: Color,axes := Basis.IDENTITY) -> void:
	var a := axes.x*size.x*.5
	var b := axes.y*size.y*.5
	var c := axes.z*size.z*.5
	for side: int in [-1,1]:
		var f := p+a*side
		_quad(f-b-c,f+b-c,f+b+c,f-b+c,a*side,color)
		f = p+b*side
		_quad(f-a-c,f+a-c,f+a+c,f-a+c,b*side,color.lightened(.045) if side==1 else color.darkened(.24))
		f = p+c*side
		_quad(f-a-b,f+a-b,f+a+b,f-a+b,c*side,color)

# Sweep a closed profile, leaving invisible tube ends out of the mesh.
func _tube(a: Vector3,b: Vector3,r: float,tint: Color,n := 6,cap := false) -> void:
	var axis := a.direction_to(b)
	var x := axis.cross(X if absf(axis.x)<.8 else U).normalized()*r
	var y := x.cross(axis)
	var v := x
	for i in range(1,n+1):
		var angle := TAU*i/n
		var next := x*cos(angle)+y*sin(angle)
		_quad(a+v,b+v,b+next,a+next,v+next,tint)
		if cap:
			_tri(a,a+v,a+next,-axis,tint)
			_tri(b,b+v,b+next,axis,tint)
		v = next

func _cable(a: Vector3,b: Vector3,dip: float,r := .018,tint := TAR) -> void:
	var prev := a
	for i in range(1,7):
		var t := i/6.
		var p := a.lerp(b,t)-U*(4.*dip*t*(1.-t))
		_tube(prev,p,r,tint,4)
		prev = p

# Cut corners on the pilot house, its projecting roof, and the deck below.
func _cabin(p: Vector3,size: Vector3,cut: float,tint: Color) -> void:
	var x := size.x*.5
	var z := size.z*.5
	var shape := [Vector2(x-cut,-z),Vector2(x,-z+cut),Vector2(x,z-cut),Vector2(x-cut,z),
		Vector2(-x+cut,z),Vector2(-x,z-cut),Vector2(-x,-z+cut),Vector2(-x+cut,-z)]
	var up := U*size.y*.5
	for i in 8:
		var a := Vector3(shape[i-1].x,0,shape[i-1].y)
		var b := Vector3(shape[i].x,0,shape[i].y)
		if tint==CREAM and size.y>.3 and i%2==0:
			_weather(p+a+up,p+b+up,p+b-up,p+a-up,a+b,tint,OXIDE)
		else:
			_quad(p+a-up,p+a+up,p+b+up,p+b-up,a+b,tint)
		if tint==PATINA:
			# Failing roof enamel peels from the edges inward.
			var roof := p+up
			var ca := a*.72
			var cb := b*.72
			_weather(roof+a,roof+b,roof+cb,roof+ca,U,PATINA,DECK)
			_tri(roof,roof+ca,roof+cb,U,PATINA)
		else:
			_tri(p+up,p+a+up,p+b+up,U,tint.lightened(.055))
		_tri(p-up,p+a-up,p+b-up,-U,tint.darkened(.24))

func _shell(stations: Array,bow: bool) -> void:
	# Paint bands are the geometry itself, not decals over a second hull.
	var profile := [[-2.27,.49],[-1.46,.86],[-.64,.98],[-.28,1.],[-.12,1.],[0.,.99]]
	var trims := [PATINA,RUST,BLUE,OXIDE,CREAM]
	var tear := [-.19,.28,-.20,.09,-.22,.03]
	var cut := 0 if bow else stations.size()-1
	for side: int in [-1,1]:
		var prev: Array[Vector3] = []
		for i in stations.size():
			var station: Array = stations[i]
			var lip := Vector3(station[0],station[1],side*station[2])
			var row: Array[Vector3] = []
			for j in profile.size():
				var v := Vector3(lip.x,lip.y+profile[j][0],lip.z*profile[j][1])
				if i==cut:
					v.x += tear[j]*(1. if bow else -1.)
				elif bow:
					v.x += profile[j][0]*maxf(0.,lip.x-4.)*.15
				row.append(v)
				if i>0 and j>0:
					var paint: Color = trims[j-1]
					if (i+j*2)%4==0:
						paint = paint.darkened(.18)
					if (i+j)%3==0 and j in [2,3]:
						_weather(v,prev[j],prev[j-1],row[j-1],Z*side,paint,OXIDE)
					else:
						_quad(prev[j-1],prev[j],v,row[j-1],Z*side,paint)
			var keel := Vector3(lip.x,lip.y,0)
			if i==cut:
				# Dark transverse fracture with a narrow strip of exposed ochre steel.
				var dir := -X if bow else X
				for j in range(1,profile.size()):
					var a := row[j-1]
					var b := row[j]
					var u := Vector3(lip.x,a.y,0)
					var v := Vector3(lip.x,b.y,0)
					_quad(a,b,b.lerp(v,.09),a.lerp(u,.09),dir,OXIDE)
					_quad(a.lerp(u,.09),b.lerp(v,.09),v,u,dir,TAR)
			elif i==0 or i==stations.size()-1:
				for j in range(1,profile.size()):
					var a := row[j-1]
					var b := row[j]
					_quad(a,b,Vector3(b.x,b.y,0),Vector3(a.x,a.y,0),X if bow else -X,trims[j-1])
			if i:
				var prior: Array = stations[i-1]
				var prev_keel := Vector3(prior[0],prior[1],0)
				var a := prev[-1]
				var b := row[-1]
				_quad(a,b,b.lerp(keel,.11),a.lerp(prev_keel,.11),U,STEEL)
				# Dark caulking between planks and a splintered margin.
				for strip in 4:
					var f := .11+.2225*strip
					var t := f+.204
					var wood := DECK.lightened(.085) if (strip+i)%3==0 else DECK
					_quad(a.lerp(prev_keel,f),b.lerp(keel,f),b.lerp(keel,t),a.lerp(prev_keel,t),U,wood)
					_quad(a.lerp(prev_keel,t),b.lerp(keel,t),b.lerp(keel,f+.2225),a.lerp(prev_keel,f+.2225),U,TAR)
				# Broken handrails follow the sheer. A pair of missing spans exposes ribs.
				var bent := (bow and i<=2) or (not bow and i>=6)
				if not bent or (bow and i==2 and side<0):
					var post := U*.43
					_tube(a,a+post,.039,STEEL)
					if bow and i==4 and side==1:
						var bend := a.lerp(b,.6)+Vector3(-.12,.21,.23)
						_tube(a+post,bend,.039,RUST)
						_tube(bend,b+post,.039,CREAM)
					else:
						_tube(a+post,b+post,.039,CREAM)
					if not bow and i==5 or bow and i==7:
						_tube(b,b+post,.039,STEEL)
					if (a-b).length()>.9:
						_tube(a+post*.48,b+post*.48,.023,RUST,4)
				if i in [3,4,5]:
					# Scuppers and turquoise-edged hull stiffeners.
					var mid := prev[3].lerp(row[3],.48)
					var normal := prev[3].direction_to(row[3]).cross(U).normalized()*side
					_tube(mid-normal*.045,mid+normal*.043,.145,BRASS,10,true)
					_tube(mid+normal*.041,mid+normal*.068,.10,TAR,9,true)
					_tube(row[1],row[4],.046,RUST,5)
			prev = row

func _breach() -> void:
	# Two displaced frames and curled strips, not a row of intact deck plates.
	for side: int in [-1,1]:
		var sill := Vector3(-1.43,1.43,side*1.48)
		_tube(sill+U*.43,Vector3(-.69,1.42,side*1.67),.038,CREAM,6,true)
		_tube(Vector3(-.69,1.42,side*1.67),Vector3(-.23,.73,side*1.65),.038,RUST,6,true)
		_tube(Vector3(2.76,1.8,side*1.51),Vector3(1.86,.8,side*1.83),.043,OXIDE,6,true)
		for j in 3:
			var p := Vector3(1.67+j*.38,.10+j*.24,side*1.44)
			var tip := p+Vector3(-.25,.84+.29*(j%2),side*(.10-j*.12))
			_tube(p,tip,.071,OXIDE if j==1 else STEEL,5,true)
			_tube(tip,tip+Vector3(-.26,.11,-side*.27),.06,STEEL,5,true)
		var flap := Vector3(-.61,.76,side*1.31)
		_quad(flap,flap+Vector3(.58,.14,side*.26),flap+Vector3(.38,1.01,side*.36),
			flap+Vector3(-.1,.37,side*.07),Z*side,OXIDE)
	for i in 4:
		var span: float = [.68,.93,.53,1.06][i]
		_box(Vector3(2.04-span*.5,.92,i*.32-.48),Vector3(span,.11,.21),
			DECK if i%2 else STEEL,Basis(Z,.21+i*.09))
	# A listing, ribbed cargo crate still wedged below the bridge.
	var tilt := Basis(Z,-.42)*Basis(U,-.2)
	var at := Vector3(-.64,1.63,.32)
	_box(at,Vector3(1.17,.77,1.65),PATINA,tilt)
	for i in 7:
		_box(at+tilt*Vector3(0,.394,i*.207-.62),Vector3(1.,.049,.088),BLUE,tilt)
	for side: int in [-1,1]:
		_box(at+tilt*Vector3(side*.54,.39,0),Vector3(.09,.073,1.68),BRASS,tilt)
		_box(at+tilt*Vector3(side*.54,0,.83),Vector3(.095,.80,.067),OXIDE,tilt)
	_cable(Vector3(-1.51,2.38,-1.27),Vector3(2.3,.19,-1.44),1.08,.031)
	_cable(Vector3(-.66,1.48,1.59),Vector3(1.84,.85,1.58),1.32,.031)

func _lifering(p: Vector3) -> void:
	# Alternating canvas wraps, with a round, hollow section.
	for i in 16:
		var a := PI*i/8.
		var b := PI*(i+1)/8.
		var n := X*cos(a)+U*sin(a)
		var m := X*cos(b)+U*sin(b)
		var color := CREAM if i%4==0 else RED
		for j in 6:
			var u := TAU*j/6.
			var v := TAU*(j+1)/6.
			var c := .285+.078*cos(u)
			var d := .285+.078*cos(v)
			var h := Z*.077*sin(u)
			var k := Z*.077*sin(v)
			_quad(p+n*c+h,p+m*c+h,p+m*d+k,p+n*d+k,n*cos((u+v)*.5)+Z*sin((u+v)*.5),color)

func _bridge() -> void:
	# Recessed turquoise base, side walkways, deep eaves and a glazed bridge
	# with chipped skylights. Cut corners read even at the sailing camera.
	_cabin(Vector3(-3.01,1.69,0),Vector3(3.35,.46,2.47),.13,BLUE)
	_cabin(Vector3(-3.01,2.25,0),Vector3(3.34,.66,2.46),.13,CREAM)
	_cabin(Vector3(-2.95,2.63,0),Vector3(3.76,.10,2.88),.19,RUST)
	_cabin(Vector3(-2.95,2.73,0),Vector3(3.73,.10,2.83),.18,STEEL)
	_cabin(Vector3(-2.43,2.91,0),Vector3(1.96,.26,2.27),.20,CREAM)
	_cabin(Vector3(-2.43,3.32,0),Vector3(2.03,.56,2.36),.29,GLASS)
	_cabin(Vector3(-2.46,3.68,0),Vector3(2.46,.16,2.77),.28,CREAM)
	_cabin(Vector3(-2.46,3.79,0),Vector3(2.39,.06,2.7),.26,PATINA)
	for side: int in [-1,1]:
		for i in 4:
			var p := Vector3(-3.13+i*.472,3.32,side*1.19)
			if i==1 and side==1:
				_box(p+U*.17,Vector3(.075,.25,.084),OXIDE,Basis(Z,-.41))
				# The remaining unbroken corner of the shattered pane.
				_tri(p+Vector3(.01,-.28,.01),p+Vector3(.43,-.28,.01),p+Vector3(.37,-.04,.01),Z,BLUE)
			else:
				_box(p,Vector3(.075,.57,.084),LIGHT)
			if i!=3 and i!=1:
				_box(p+Vector3(.237,.166,side*.012),Vector3(.38,.151,.033),BLUE)
		for i in 3:
			var p := Vector3(-4.18+i*.53,2.26,side*1.23)
			_tube(p-Z*side*.03,p+Z*side*.046,.177,STEEL,10,true)
			_tube(p+Z*side*.048,p+Z*side*.072,.127,GLASS,10,true)
			_tube(p+Vector3(-.19,.18,0),p+Vector3(.19,.18,0),.044,RUST,5)
		_lifering(Vector3(-2.46,2.08,side*1.32))
		# The rust seam around the sliding access door is structural trim.
		_box(Vector3(-1.78,1.99,side*1.245),Vector3(.48,1.02,.083),RUST)
		_box(Vector3(-1.78,2.03,side*1.302),Vector3(.41,.89,.074),PATINA)
		_box(Vector3(-1.78,2.22,side*1.35),Vector3(.26,.26,.042),GLASS)
		_box(Vector3(-1.9,1.88,side*1.35),Vector3(.15,.049,.048),BRASS)
		for i in 3:
			var p := Vector3(-4.57+i*.49,2.78,side*1.33)
			_tube(p,p+U*.37,.028,CREAM,5)
		_tube(Vector3(-4.57,3.15,side*1.33),Vector3(-3.59,3.15,side*1.33),.03,BRASS,5)
		# Pilot house wrap-around glazing, with a pair of broken panes.
		for i in 5:
			var p := Vector3(-2.43+side*1.026,3.32,i*.445-.89)
			_box(p,Vector3(.069,.57,.066),LIGHT)
			if i==1 or i==3:
				_box(p+Vector3(side*.004,.158,.214),Vector3(.032,.15,.36),BLUE)
	# Rooftop ventilation, one torn grille, a bent radio mast and sagging lead.
	_box(Vector3(-2.12,3.87,.26),Vector3(.62,.096,1.46),STEEL)
	for j in 6:
		_box(Vector3(-2.12,3.96,j*.21-.27),Vector3(.59,.069,.118),
			CREAM if j not in [1,4] else OXIDE,Basis(X,-.36 if j!=4 else .61))
	_box(Vector3(-2.99,3.88,-.49),Vector3(.45,.12,.43),RUST)
	_tube(Vector3(-2.96,3.9,.54),Vector3(-2.96,4.14,.54),.157,STEEL,9,true)
	_tube(Vector3(-2.96,4.11,.54),Vector3(-2.96,4.21,.54),.19,RUST,9,true)
	var joint := Vector3(-2.98,4.76,-.51)
	var head := Vector3(-3.49,5.04,-.42)
	_tube(Vector3(-2.89,3.81,-.49),joint,.069,STEEL,7)
	_tube(joint,head,.049,OXIDE,6,true)
	_tube(joint-Z*.76,joint+Z*.76,.043,CREAM,6,true)
	_cable(head,Vector3(-5.83,1.89,-.97),.52)
	_cable(joint+Z*.71,Vector3(-1.08,.13,1.25),.55)
	# Caged ladder down the front of the bridge.
	for s: int in [-1,1]:
		_tube(Vector3(-1.19,1.31,-.68+s*.24),Vector3(-1.19,2.96,-.68+s*.24),.036,RUST)
	for j in 6:
		var p := Vector3(-1.17,1.5+j*.23,-.68)
		_tube(p-Z*.22,p+Z*.22,.032,BRASS)

func _funnel() -> void:
	# The lip has an actual open bore and soot-dark lining, not a black decal.
	var base := Vector3(-4.16,2.78,0)
	var stack := [[0.,.61,STEEL],[.19,.57,RUST],[.79,.54,RED],[1.08,.54,CREAM],
		[1.36,.54,RED],[1.52,.62,STEEL],[1.68,.62,TAR],[1.68,.44,STEEL],[.6,.44,TAR]]
	for j in 14:
		var a := X*cos(TAU*j/14.)+Z*sin(TAU*j/14.)
		var b := X*cos(TAU*(j+1)/14.)+Z*sin(TAU*(j+1)/14.)
		for i in range(1,stack.size()):
			var r: Array = stack[i-1]
			var s: Array = stack[i]
			var out := U if i==7 else -a if i==8 else a
			var c: Color = s[2]
			if j in [4,5,11] and i in [2,3,4]:
				c = RUST if i!=3 else DECK
			var dent_a := U*(-.13 if j in [2,3] else 0.)
			var dent_b := U*(-.13 if j in [1,2] else 0.)
			var low := 1. if i in [7,8] else 0.
			var high := 1. if i in [6,7] else 0.
			_quad(base+U*r[0]+a*r[1]+dent_a*low,base+U*r[0]+b*r[1]+dent_b*low,
				base+U*s[0]+b*s[1]+dent_b*high,base+U*s[0]+a*s[1]+dent_a*high,out,c)
		_tri(base+U*.6,base+U*.6+a*.44,base+U*.6+b*.44,U,TAR)
	# Stern tow winch; one loose hawser disappears into the water.
	var p := Vector3(-5.35,1.73,.11)
	_tube(p-Z*.73,p+Z*.73,.267,STEEL,12,true)
	for j in 5:
		var z := j*.265-.54
		_tube(p+Z*z,p+Z*(z+.082),.32,BRASS if j in [0,4] else RUST,12,true)
	_cable(p+U*.31,Vector3(-6.31,.24,.63),.18,.041)

func _derrick() -> void:
	# Two pivot feet, a bent kingpost and the old lattice boom over the tear.
	var foot := Vector3(3.28,1.35,-.2)
	var pivot := Vector3(3.2,1.98,.17)
	var top := Vector3(3.08,4.64,-.83)
	var head := Vector3(.84,2.77,1.13)
	_tube(foot,foot+U*.35,.49,STEEL,12,true)
	_tube(foot+U*.34,foot+U*.48,.41,BRASS,12,true)
	for side: int in [-1,1]:
		var a := foot+Vector3(.06,.41,side*.33)
		_tube(a,top+Z*side*.17,.117,BRASS,7,true)
		_tube(a,pivot,.097,STEEL,6,true)
		_cable(top,Vector3(4.73,1.7,side*1.03),.17,.029)
	_tube(top-Z*.26,top+Z*.26,.147,STEEL,8,true)
	var line := pivot.direction_to(head)
	var across := U.cross(line).normalized()
	var up := line.cross(across)
	for side: int in [-1,1]:
		var a := pivot+across*.189*side
		var b := head+across*.125*side
		_tube(a,b,.071,BRASS,6,true)
		_tube(a+up*.45,b+up*.22,.061,BRASS,6,true)
		var prev := a
		for i in range(1,7):
			var t := i/6.
			var tip := a.lerp(b,t)+up*((i%2)*lerpf(.45,.22,t))
			_tube(prev,tip,.042,OXIDE,5)
			prev = tip
	_tube(pivot-across*.34,pivot+across*.34,.17,RUST,9,true)
	_tube(head-across*.21,head+across*.21,.161,STEEL,9,true)
	_tube(head+up*.16,top,.032,TAR)
	# Torn pennant hanging off the broken spreader.
	var yard := Vector3(4.23,4.35,-1.21)
	_tube(top,yard,.038,STEEL,5,true)
	var a := top.lerp(yard,.32)
	var b := top.lerp(yard,.61)
	var c := yard-U*.51
	var d := a+Vector3(.12,-.42,.09)
	# Give the torn cloth thickness. Each side is visible on the approach
	# from its shore; no coincident, double-sided triangle pairs.
	var tip := c+Vector3(.38,-.29,.19)
	var torn := c.lerp(d,.42)
	var tail := d+Vector3(.55,-.56,.14)
	var hem := Z*.014
	for side: int in [-1,1]:
		var shift := hem*side
		_quad(a+shift,b+shift,c+shift,d+shift,Z*side,RED)
		_tri(d+shift,torn+shift,tail+shift,Z*side,RUST)
		_tri(c+shift,torn+shift,tip+shift,Z*side,OXIDE)
	var edge := [a,b,c,tip,torn,tail,d]
	for i in edge.size():
		var from: Vector3 = edge[i-1]
		var to: Vector3 = edge[i]
		_quad(from-hem,from+hem,to+hem,to-hem,Z.cross(to-from),DECK)
	# Hoist block, snapped cable and curved, open hook.
	var hook := head-U*.73
	_tube(head,hook,.035,TAR)
	_box(hook,Vector3(.19,.28,.19),OXIDE)
	var last := hook
	for i in range(1,7):
		var angle := PI*(.5+i*.27)
		var p := hook+Vector3(.15*cos(angle),-.3+.15*sin(angle),0)
		_tube(last,p,.045,STEEL,6,true)
		last = p

func _foredeck() -> void:
	# Breakwater, mooring bitts and raised hatches.
	for side: int in [-1,1]:
		_tube(Vector3(4.28,1.61,side*1.03),Vector3(4.97,1.75,side*.68),.106,STEEL,7,true)
		_tube(Vector3(5.43,1.78,side*.32),Vector3(5.43,2.07,side*.32),.072,STEEL,7,true)
		_tube(Vector3(5.3,2.07,side*.32),Vector3(5.56,2.07,side*.32),.066,BRASS,7,true)
	var tilt := Basis(Z,.18)
	_box(Vector3(4.69,1.83,0),Vector3(.94,.23,1.07),RUST,tilt)
	for i in 4:
		var at := Vector3(4.69,1.83,0)+tilt*Vector3(i*.21-.32,.145,0)
		_box(at,Vector3(.151,.11,.99),STEEL if i==1 else PATINA,tilt)
	# Anchor at the starboard hawse, one fluke under the waterline.
	var hole := Vector3(4.93,1.26,.94)
	var ring := hole+Vector3(.12,.06,.22)
	var end := ring+Vector3(.06,-1.1,.21)
	_tube(hole-Z*.15,ring,.235,STEEL,10,true)
	_tube(ring,ring+Z*.046,.165,TAR,9,true)
	_tube(ring,end,.063,TAR,7)
	_tube(ring-X*.32-U*.28,ring+X*.34-U*.23,.053,STEEL,7,true)
	for side: int in [-1,1]:
		var p := end+X*.37*side+U*.19
		_tube(end,p,.095,STEEL,7,true)
		_tube(p,p+Vector3(.06*side,.23,0),.087,STEEL,6,true)
