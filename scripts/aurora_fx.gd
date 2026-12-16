extends RefCounted

# Screen-space veils have the same silhouette on a rotated phone. No ground emitter.
static func link(canvas: Control,a: Vector2,b: Vector2,life: float,first: bool,reverse: bool,reduced: bool) -> void:
	var mint := Color("#6effde" if not reverse else "#ffef83")
	var lilac := Color("#9c7dff" if not reverse else "#ff7dbe")
	var fade := clampf(life*1.75,0.,1.)
	if first:
		a = b-Vector2(0.,126.)
	if reduced:
		canvas.draw_line(a,b,Color(mint,fade),2.,true)
		canvas.draw_arc(b,13.,0.,TAU,24,Color(mint,fade),2.,true)
		return
	var normal := (b-a).orthogonal().normalized()
	var curve := PackedVector2Array()
	var offset := PackedVector2Array()
	var bow := clampf(a.distance_to(b)*.18,7.,38.)
	for i in 19:
		var t := i/18.
		var bell := sin(t*PI)
		var point := a.lerp(b,t)+normal*bell*bow*sin(t*5.+life*2.7)
		var tail := point + normal*bell*13.
		curve.append(point)
		offset.append(tail)
		if i%2==1:
			canvas.draw_line(point,tail,Color(mint,fade*.55),1.6,true)
	canvas.draw_polyline(curve,Color(lilac,fade*.37),9.,true)
	canvas.draw_polyline(offset,Color(lilac,fade*.72),2.2,true)
	canvas.draw_polyline(curve,Color(mint,fade),3.7,true)
	canvas.draw_polyline(curve,Color("#ffffff",fade),1.5,true)
	var radius := 8.+(1.-life)*(25. if reverse else 13.)
	canvas.draw_arc(b,radius,0.,TAU,32,Color(mint,fade*.87),2.,true)
	for i in 4:
		var star := b+Vector2.from_angle(i*PI*.5+life*.35)*radius
		canvas.draw_line(star-Vector2.UP*5.*fade,star+Vector2.UP*5.*fade,Color(mint,fade),1.6,true)
		canvas.draw_line(star-Vector2.RIGHT*3.*fade,star+Vector2.RIGHT*3.*fade,Color("#ffffff",fade),1.5,true)

static func warning(canvas: Control,center: Vector2,radius: float,progress: float,reduced: bool) -> void:
	var tint := Color("#ff8052")
	var hot := Color("#fff09c")
	var start := -PI*.5
	var gap := 6. if reduced else 3.+(1.-progress)*11.
	canvas.draw_arc(center,radius,start,start+TAU,48,Color("#201126bd"),5.,true)
	canvas.draw_arc(center,radius,start,start+TAU*progress,48,hot,2.7,true)
	for i in 3:
		var dir := Vector2.from_angle(start+TAU*i/3.)
		var point := center+dir*(radius+gap)
		var mid := point+dir*6.
		canvas.draw_polyline(PackedVector2Array([mid-dir.orthogonal()*5.,point,mid+dir.orthogonal()*5.]),tint,3.,true)
