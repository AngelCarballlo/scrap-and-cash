extends "res://tools/test_input.gd"

const World := preload("res://scripts/world.gd")

func exercise():
	root.size=Vector2i(1056,594)
	game=load("res://main.tscn").instantiate()
	game.play_cutscenes=false
	game.save_path="user://fence-gate-tier-%d.json"%Time.get_ticks_usec()
	root.add_child(game)
	await frames(2)
	game.set_process(false)
	var y: Yard = game.state
	var w = game.world
	y.zone=2
	y.day=4
	y.intro_step=Yard.Intro.DONE
	y.arms_port_day=2
	y.central_awake=true
	y.civic.start_new()
	y.civic._built=31
	y.cash=10000
	y.position=Vector2(-19.1,18.)
	y.reduced=true
	w.update_yard(y,0.,-1,Vector2.ZERO)
	var past: Dictionary={}
	var base_hinges: Dictionary={}
	var base_bounds: Dictionary={}
	var west_wall_sig := 0
	var legacy_wall_sig := 0
	for tier in 3:
		if tier>0:
			y.position=Yard.SHOP
			var price := y.price("fence")
			var had := y.cash
			check(y.buy("fence") and y.cash==had-price,"Fence bought once at retail fee %d"%tier)
		y.position=Vector2(-19.1,18.)
		w.update_yard(y,0.,-1,Vector2.ZERO)
		var west_strip: Node3D = w.civic_view.walls[0].cap
		check(open_wire_count(west_strip)==int(tier==0),"Expanded wall reads as open metal mesh at tier 1 (not a concrete half-wall)")
		var wide_strip_shape:=gate_shape({"leaves":[west_strip]})
		y.civic._built=1
		w.update_yard(y,0.,-1,Vector2.ZERO)
		var legacy_strip: Node3D=w.night_view.fence_variants[0][0].get_parent()
		check(open_wire_count(legacy_strip)==int(tier==0),"Original wall still uses visible metal mesh at tier 1")
		var legacy_strip_shape:=gate_shape({"leaves":[legacy_strip]})
		y.civic._built=31
		w.update_yard(y,0.,-1,Vector2.ZERO)
		if tier>0:
			check(wide_strip_shape!=west_wall_sig,"Expanded outline changes visibly at tier %d"%tier)
			check(legacy_strip_shape!=legacy_wall_sig,"Original outline changes visibly at tier %d"%tier)
		west_wall_sig=wide_strip_shape
		legacy_wall_sig=legacy_strip_shape
		for id in [0,4,Yard.Raids.HOUSE_GATE]:
			var gate: Dictionary=w.civic_view.gates[id]
			var signature:= gate_shape(gate)
			var rests := hinges(gate)
			var bounds := leaf_bounds(gate)
			if tier==0:
				base_hinges[id]=rests
				base_bounds[id]=bounds
			check(rests==base_hinges[id] and bounds_match(bounds,base_bounds[id]),"Pivot positions and closed leaf envelope remain exact, gate %d"%id)
			print("GATE ",id," TIER ",tier," HP ",y.watch.panels[id] if id>=0 else -1," SIGNATURE ",signature)
			if tier>0:
				check(signature!=past[id],"Expanded gate %d did not visibly upgrade from tier %d to %d"%([id,tier-1,tier]))
			check(open_wire_count(gate.leaves[0])==int(tier==0),"Gate uses the same open steel mesh at tier 1")
			past[id]=signature
			check(gate.progress==0. and gate.leaves[0].is_visible_in_tree(),"distant gate closed and initially healthy")
			var center := y.civic_gate_center(id)
			var outer := Vector2.UP if id==Yard.Raids.HOUSE_GATE else Yard.Raids.normal(id)
			y.position=center+outer*.9
			w.civic_view.sync(y,0.)
			check(gate.progress==1. and not y.fence_walls().any(func(r:Rect2):return r.has_point(center)),"day gate opens and matching collision")
			check(is_equal_approx(gate.leaves[0].rotation.y,1.61) and is_equal_approx(gate.leaves[1].rotation.y,-1.61),"Same opposite leaf swing")
			y.phase="night"
			w.civic_view.sync(y,0.)
			check(gate.progress==0. and y.fence_walls().any(func(r:Rect2):return r.has_point(center)),"night gate closes physically and visually")
			y.phase="day"
			if id>=0:
				y.watch.panels[id]=0
				w.civic_view.sync(y,0.)
				check(not gate.leaves[0].is_visible_in_tree(),"destroyed leaf disappears")
				var repair := y.fence_repair_cost(id)
				var had := y.cash
				check(y.mend(id) and y.cash==had-repair and y.watch.panels[id]==y.watch.fence_hp(),"Gate repairs once at the current panel tier")
				w.civic_view.sync(y,0.)
				check(gate.leaves[0].is_visible_in_tree() and gate_shape(gate)==signature,"Repair restores the same visible leaf skin")
				for mode in 3:
					check(traverse(y,id,mode),"Walk/moto/pala routes stay open in daylight: %d / %d"%[id,mode])
			y.position=Vector2(-19.1,18.)
			w.civic_view.sync(y,0.)
		check(y.fence_walls().any(func(r:Rect2):return r.has_point(Vector2(-18.3,15.25))),"southwest L closed at the join")
		check(y.fence_walls().any(func(r:Rect2):return r.has_point(Vector2(18.1,15.25))),"southeast join closed")
		check(y.fence_walls().any(func(r:Rect2):return r.has_point(Vector2(-18.3,-.15))),"northwest join closed")
		check(y.fence_walls().any(func(r:Rect2):return r.has_point(Vector2(18.1,-.15))),"northeast join closed")
		for expanded in [false,true]:
			check(wall_jump(tier,expanded),"Same short blocked / full clears over the wall at tier %d in expanded=%s"%[tier,expanded])
		var saved:=Yard.new()
		check(saved.restore(JSON.parse_string(JSON.stringify(y.snapshot()))) and saved.watch.fence_tier==tier,"A normal save restores the current fence tier")
		var fresh: World = World.new()
		fresh.size=Vector2(root.size)
		root.add_child(fresh)
		fresh.setup(saved)
		for id in [0,4,Yard.Raids.HOUSE_GATE]:
			check(gate_shape(fresh.civic_view.gates[id])==past[id],"A fresh view rebuilds the exact paid leaf, gate %d"%id)
		fresh.queue_free()
		await frames(2)
	print("Gates visual tier audit: ", "FAIL" if failed else "PASS")
	game.queue_free()
	await frames(2)
	quit(int(failed))

func gate_shape(gate:Dictionary) -> int:
	var items: Array = []
	for leaf:Node3D in gate.leaves:
		for m:MeshInstance3D in leaf.find_children("*","MeshInstance3D",true,false):
			if m.is_visible_in_tree():
				for i in m.mesh.get_surface_count():
					var a:=m.mesh.surface_get_arrays(i)
					items.append([m.get_aabb(),m.transform,a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_COLOR]])
	return hash(items)


func open_wire_count(part:Node3D) -> int:
	var count:=0
	var shader:=preload("res://assets/parts/wire.gdshader")
	for piece:MeshInstance3D in part.find_children("*","MeshInstance3D",true,false):
		if piece.is_visible_in_tree() and piece.material_override is ShaderMaterial and piece.material_override.shader==shader:
			count+=1
	return count

func hinges(gate:Dictionary) -> Array:
	return [gate.leaves[0].position,gate.leaves[1].position]

func leaf_bounds(gate:Dictionary) -> Array[AABB]:
	var result: Array[AABB]=[]
	for leaf:Node3D in gate.leaves:
		var box:=AABB()
		for m:MeshInstance3D in leaf.find_children("*","MeshInstance3D",true,false):
			if m.is_visible_in_tree():
				var local:=leaf.global_transform.affine_inverse()*m.global_transform
				var child_bound:=local*m.get_aabb()
				box=child_bound if not box.has_volume() else box.merge(child_bound)
		result.append(box)
	return result

func bounds_match(b:Array, a:Array) -> bool:
	return a.size()==2 and b.size()==2 and a[0].is_equal_approx(b[0]) and a[1].is_equal_approx(b[1])

func traverse(source:Yard,id:int,mode:int) -> bool:
	var actor:=Yard.new()
	actor.zone=source.zone
	actor.day=source.day
	actor.arms_port_day=source.arms_port_day
	actor.civic.start_new()
	actor.civic._built=source.civic._built
	actor.watch.fence_tier=source.watch.fence_tier
	actor.watch.panels.assign(source.watch.panels)
	actor.solids.assign(source.solids)
	actor.solid_unlocks.assign(source.solid_unlocks)
	var center:=actor.civic_gate_center(id)
	var normal:=Yard.Raids.normal(id)
	actor.position=center+normal*2.15
	actor.car_repaired=true
	actor.shovel.repaired=true
	actor.driving=mode!=0
	if mode==1:
		actor.car_position=actor.position
	if mode==2:
		actor.shovel.occupied=true
		actor.shovel.at=actor.position
		actor.shovel.heading=atan2(-normal.x,-normal.y)
	var inside:=center-normal*1.65
	for i in 200:
		if actor.position.distance_to(inside)<.12:
			break
		actor.walk(actor.position.direction_to(inside),1./60.)
	print("GATE ",id," TERRITORY ",actor.zone," TIER ",actor.watch.fence_tier," MODE ",mode," crossed distance ",actor.position.distance_to(inside))
	return actor.position.distance_to(inside)<.14


func wall_jump(tier:int,expanded:bool) -> bool:
	var actor:=Yard.new()
	actor.zone=2
	actor.jump_boots=1
	actor.civic.start_new()
	actor.civic._built=3 if expanded else 1
	for i in tier:
		actor.watch.upgrade_fence()
	var outer:Vector2=actor.civic_ports()[1]
	var inside:=outer+Vector2.RIGHT*1.65
	actor.position=inside
	for i in 45:
		actor.walk(Vector2.LEFT,1./60.)
	if actor.position.x<=outer.x:
		return false
	actor.position=inside
	if not actor.start_jump(Vector2.LEFT,1.):
		return false
	actor.tick(actor.JUMP_TIME*.5)
	var clear_height:=actor.jump_height()>=actor.JUMP_FENCE_CLEARANCE
	actor.tick(actor.JUMP_TIME*.5)
	var clears:=actor.position.x<outer.x-.19
	actor.position=outer+Vector2.RIGHT*.42
	if not actor.start_jump(Vector2.LEFT,.15):
		return false
	actor.tick(actor.JUMP_TIME)
	return clear_height and clears and actor.position.x>outer.x
