extends "res://tools/test_input.gd"

func exercise():
	var y := Yard.new()
	var world := preload("res://scripts/world.gd").new()
	root.add_child(world)
	world.setup(y)
	var view := world.night_view
	for day in [5,10,15]:
		y.day = day
		y.phase = "night"
		var w := y.watch
		w.begin(y)
		var boss: Dictionary = w.enemies[-1]
		boss.panel = 3
		boss.at = w.raid_ports[3]
		boss.state = "approach"
		view.update(y,.1)
		var a: Array = view.agents[-1]
		var model: Node3D = a[0]
		var parts := model.find_children("*","MeshInstance3D",true,false)
		check(parts.size()<=30,"A single boss must fit the rigid mesh budget: "+boss.kind)
		y.reduced = true
		var point := view.target(view.agents.size()-1)
		# A touch or a dash must not make the ground marker jump in reduced mode.
		var halo: Node3D = a[2]
		var hp: int = boss.hp
		var shield: int = boss.get("shield",0)
		w._hurt(boss,1)
		view.update(y,.02)
		check(halo.visible and halo.scale.is_equal_approx(Vector3.ONE),
			"Reduced hit marker stays grounded: "+boss.kind+" scale="+str(halo.scale))
		check(boss.hp+int(boss.get("shield",0))==hp+shield-1,"Hit still lands")
		boss.dash = .30
		view.update(y,.02)
		check(halo.scale.is_equal_approx(Vector3.ONE),"Reduced dash marker stays grounded: "+boss.kind)
		y.reduced = false
		view.update(y,.02)
		check(halo.scale.x>1.5,"Default dash cue stays visible: "+boss.kind)
		boss.dash = 0.
		view.update(y,.02)
		check(halo.scale.x>1. and halo.scale.x<1.5,"Default hit cue stays visible: "+boss.kind)
		y.reduced = true
		view.update(y,.02)
		check(halo.scale.is_equal_approx(Vector3.ONE),"Switching back settles a live hit marker")
		boss.hp = hp
		boss.shield = shield
		boss.flash = 0.
		match day:
			5:
				var ram := model.find_child("Tamper",true,false) as Node3D
				check(ram!=null,"The hammer has its own articulated head")
				if ram:
					boss.state = "breach"
					boss.ability_wait = 0.
					w._boss_ability(boss)
					view.update(y,.1)
					var high := ram.global_position.y
					boss.windup = 0.
					w._boss_ability(boss)
					view.update(y,.1)
					check(high-ram.global_position.y>1.5,"Hammer visibly rises then strikes with reduced motion")
			10:
				var knees := model.find_children("Knee*","Node3D",true,false)
				var lid := model.find_child("Shutter0",true,false) as Node3D
				check(knees.size()==8 and lid!=null,"The spool has eight independent knees and opening shutters")
				if lid:
					var closed := lid.transform
					boss.ability_wait = .15
					view.update(y,.1)
					check(not lid.transform.is_equal_approx(closed),"Jam telegraph opens before the pulse")
					var open := lid.transform
					view.update(y,.7)
					check(lid.transform.is_equal_approx(open),"No shutter jitter with reduced motion")
			15:
				var mantle := model.find_child("Mantle0",true,false) as Node3D
				check(mantle!=null,"The King's shoulders signal his command phases")
				if mantle:
					var folded := mantle.transform
					w._hurt(boss,6)
					view.update(y,.1)
					check(not a[1].shield.visible,"No phantom cover after the shield breaks")
					w._hurt(boss,15)
					w._boss_ability(boss)
					view.update(y,.1)
					check(a[1].shield.visible and not mantle.transform.is_equal_approx(folded),"Rally restores the shield and deploys a shoulder")
		check(point.is_equal_approx(view.target(view.agents.size()-1)),"Pose must not move the aim point")
		var before := boss.duplicate(true)
		y.reduced = false
		view.update(y,.1)
		check(boss==before,"No raid writes from the pose")
		if day==10:
			boss.state = "cross"
			view.update(y,.1)
			check(a[1].carriage.position.y>.8,"The spool jumps over the intact fence")
		w._hurt(boss,100,"missile")
		view.update(y,.1)
		w.time += .55
		view.update(y,.1)
		if day==10:
			check(is_zero_approx(a[1].carriage.position.y),"A spool disabled in midair must settle")
		check(not a[2].visible and not a[3].visible,"A collapsed boss is no longer marked as a target")
		y.phase = "day"
		view.update(y,.1)
		await frames(1)
		check(not is_instance_valid(model) and view.agents.is_empty(),"No boss meshes carried into the next night")
	print("Boss rigs: ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
