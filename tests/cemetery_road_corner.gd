extends "res://tools/test_input.gd"

const Save := preload("res://scripts/local_save.gd")
const Route := preload("res://scripts/route.gd")
const ROAD_A := Vector2(-39.,-38.)
const ROAD_B := Vector2(-47.,-43.)
const PEAK := Vector2(-42.,-43.)
const MODES := ["walk","bike","loader"]
var describe_only := false

func exercise() -> void:
    describe_only = "describe" in OS.get_cmdline_user_args()
    var disk := "user://road-corner-%d.json"%Time.get_ticks_usec()
    root.size=Vector2i(1056,594) if "wide" in OS.get_cmdline_user_args() else Vector2i(320,568)
    game=load("res://main.tscn").instantiate()
    game.play_cutscenes=false
    game.save_path=disk
    game.state.field.seed_value=68131
    root.add_child(game)
    await frames(4)
    game.set_process(false)
    game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    var y: Yard=game.state
    y.zone=3
    y.day=6
    y.arms_port_day=2
    y.central_awake=true
    y.tool=3
    y.maul=3
    y.energy=100
    y.intro_step=Yard.Intro.DONE
    y.position=y.COAST.CACHES[7][0]
    check(not y.land(y.position,false) and y.recover()==-1,"Aparejos still seals its chest before completion")
    var siding:=Yard.Siding.LOFT
    y.position=Yard.Siding.DOORS[siding]+Vector2.DOWN*.30
    check(y.enter_siding(siding),"Enter the actual Aparejos room")
    y.room_position=Yard.Siding.LOFT_HOOK
    check(y.operate_station(0),"Use the actual Aparejos hook")
    y.walk_inside(Vector2.RIGHT,1.30)
    check(y.station_open(siding),"The real cable opens Aparejos")
    y.leave_siding()
    y.position=y.COAST.CACHES[7][0]+Vector2.DOWN*.62
    check(y.land(y.position,false),"Chest-7 retrieval stance is original land")
    check(y.recover()==7 and y.recover()==-1,"Real chest-7 claim occurs once")
    var pallet_was_closed:=y.blocked(4)
    check(pallet_was_closed,"Keep pallet #4 outside scope and unreopened")
    var clear_air:Vector2=ROAD_A.lerp(ROAD_B,.61)
    verify_look_and_solid(y,clear_air)
    y.position=ROAD_A
    check(Save.write(disk,y),"Persist a real post-reward path state")
    var original_node=game
    original_node.queue_free()
    await frames(2)
    game=load("res://main.tscn").instantiate()
    game.play_cutscenes=false
    game.save_path=disk
    root.add_child(game)
    await frames(4)
    game.set_process(false)
    game.world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    y=game.state
    check(y.has_cache(7) and y.station_open(siding) and y.blocked(4)==pallet_was_closed and y.position.is_equal_approx(ROAD_A),"Real scene reload preserves the award, road pose and pallet")
    for mode in MODES:
        for forward in [true,false]:
            drive(y,mode,forward)
    check(y.has_cache(7) and y.blocked(4)==pallet_was_closed,"Travelling preserves chest and pallet")
    game.queue_free()
    await frames(2)
    for suffix in ["",".bak",".tmp"]:
        var entry:=ProjectSettings.globalize_path(disk+suffix)
        if FileAccess.file_exists(entry):
            DirAccess.remove_absolute(entry)
    print("CEMETERY_CORNER_RESULT ", "FAIL" if failed else "PASS")
    quit(int(failed))

func verify_look_and_solid(y: Yard,at: Vector2) -> void:
    var mesh: MeshInstance3D=game.world.stage.get_node("TerrainRelief/Cliffs")
    var vertices:=mesh.mesh.get_faces()
    var above:=Vector3(at.x,4.,at.y)
    var below:=Vector3(at.x,0.,at.y)
    var surface_hits:=0
    for i in range(0,vertices.size(),3):
        if Geometry3D.segment_intersects_triangle(above,below,vertices[i],vertices[i+1],vertices[i+2])!=null:
            surface_hits+=1
    var plain_hits:=0
    var mounted_hits:=0
    var rock_hits:=0
    for i in y.solids.size():
        if not y.solid_active(i):
            continue
        plain_hits+=int(y.solids[i].has_point(at))
        mounted_hits+=int(y.solids[i].grow(.42).has_point(at))
        rock_hits+=int(y.solids[i].has_point(PEAK))
    check(y.land(at,false),"Witness is dry walkable land before props")
    check(not y.land(Vector2(-57.,-53.),false),"Do not turn west sea into land")
    check(surface_hits==0 and rock_hits>0,"Road witness has no rock above ground; original rock core stays solid")
    for sample: Vector2 in [Vector2(-42.,-41.10),Vector2(-42.,-44.95),Vector2(-43.98,-43.05),Vector2(-40.,-43.)]:
        var occupied:=false
        for i in y.solids.size():
            occupied=occupied or (y.solid_active(i) and y.solids[i].has_point(sample))
        check(occupied,"Every original side outside the notch remains solid: "+str(sample))
    print("ROAD WITNESS ",at," visual_faces=",surface_hits," walk_blocks=",plain_hits," motor_blocks=",mounted_hits," rock_solids=",rock_hits)
    if not describe_only:
        check(plain_hits==0,"Invisible rock corner blocks the actual road center on foot")

func drive(y: Yard,mode: String,forward: bool) -> void:
    var a:=ROAD_A if forward else ROAD_B
    var b:=ROAD_B if forward else ROAD_A
    var direction:=a.direction_to(b)
    var dist:=a.distance_to(b)
    y.driving=false
    y.bike_speed=0.
    y.shovel.occupied=false
    y.shovel.at=Yard.Loader.HOME
    y.shovel.speed=0.
    y.shovel.joint=0.
    y.shovel.charge=100.
    y.car_position=Yard.CAR_HOME
    y.position=a
    var angle:=atan2(direction.x,direction.y)
    match mode:
        "bike":
            y.car_repaired=true
            y.car_position=a
            y.car_heading=angle
            check(y.board_car(),"Mount real repaired motorcycle from the lane")
        "loader":
            y.shovel.repaired=true
            y.shovel.at=a
            y.shovel.heading=angle
            check(y.use_loader(),"Mount real repaired loader from the lane")
    var off:=0.
    var stall:=0
    var best_stall:=0
    var dry:=true
    var samples=[]
    var ticks:=0
    for i in 200:
        var old:=y.position
        y.walk(direction,1./60.)
        var projection:float=(y.position-a).dot(direction)
        var lateral:float=direction.cross(y.position-a)
        off=maxf(off,absf(lateral))
        dry=dry and y.land(y.position,false)
        stall=stall+1 if (y.position-old).length()<.001 else 0
        best_stall=maxi(best_stall,stall)
        if i%12==0 or (projection>=dist-.06):
            samples.append([i,y.position,lateral])
        ticks=i+1
        if projection>=dist-.06:
            break
    var error:float=y.position.distance_to(b)
    print("ROAD MODE ",mode," forward=",forward," max_off=",off," end_error=",error," stalled=",best_stall," ticks=",ticks," samples=",samples)
    check(dry and best_stall<70,"Crossing must never enter the sea or stay jammed")
    if not describe_only:
        # Vehicle padding still detours round visible rock and other scenery.
        # The fix must not trade foot clearance for a worse vehicle route.
        var limit:=.055 if mode=="walk" else ((.709 if forward else .769) if mode=="bike" else (.742 if forward else .763))
        check(off<limit and error<limit+.02,"Road deviation regresses in %s, forward=%s"%[mode,forward])
        if mode!="walk":
            route_follow(y,a,b,angle,mode)
        
func route_follow(y: Yard,a: Vector2,b: Vector2,angle:float,mode:String) -> void:
    y.position=a
    if mode=="loader":
        y.shovel.at=a
        y.shovel.heading=angle
        y.shovel.speed=0.
        y.shovel.charge=100.
    else:
        y.car_position=a
        y.car_heading=angle
    var path:=Route.new()
    path.plan(y,b)
    var dry:=true
    for _i in 320:
        if path.path.is_empty() or y.position.distance_to(b)<.45:
            break
        y.walk(path.steer(y,1./60.),1./60.)
        dry=dry and y.land(y.position,false)
    print("ROAD VEHICLE ROUTE ",mode," from=",a," final=",y.position," toward=",b)
    check(dry and y.position.distance_to(b)<.70,"Actual vehicle route keeps the destination reachable")
