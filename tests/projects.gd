extends SceneTree

class Fixture extends RefCounted:
	var zone := 3
	var cash := 9000
	var bag: Array[int] = [0,0,2,0,0,0,0,0,0,0,0]
	var warehouse: Array[int] = [0,0,0,0,2,2,0,3,4,4,4]
	var projects: Dictionary = {}

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/yard_projects.gd"):
		printerr("FAIL: no late-yard projects implementation")
		quit(1)
		return
	var projects = load("res://scripts/yard_projects.gd")
	var y := Fixture.new()
	check(projects.title("sorter") != projects.title("dispatch"), "late rewards have distinct named jobs")
	check(projects.price("invalid") == -1 and not projects.install("invalid",y), "unknown project rejected")
	var needs: Dictionary = projects.needs("sorter")
	needs.clear()
	check(projects.needs("sorter").size() == 3, "public quote cannot mutate the authored recipe")
	y.zone = 2
	check(not projects.can_install("sorter",y) and not projects.install("sorter",y), "cannot install outside unlocked press")
	check(y.cash == 9000 and y.bag[2] == 2, "locked purchase has zero side effects")
	y.zone = 3
	y.warehouse[8] = 3
	check(not projects.install("sorter",y) and y.cash == 9000, "missing one plate leaves money and materials unchanged")
	y.warehouse[8] = 4
	check(projects.can_install("sorter",y) and projects.install("sorter",y), "specific mix of bag and bin material builds sorter")
	check(y.cash == 6550 and y.bag[2] == 0 and y.warehouse[8] == 0 and y.warehouse[9] == 2, "withdrawal and price are exactly the previewed recipe")
	check(y.projects.get("sorter",false) and not projects.install("sorter",y) and y.cash == 6550, "double input cannot charge twice")
	check(projects.install("reinforce",y) and projects.install("dispatch",y), "other two material-specific projects can be completed")
	check(y.cash == 1650 and y.projects.size() == 3, "three projects settle unique costs and persist three states")
	print("Late press projects: ", "all checks passed" if failures == 0 else str(failures)+" failed")
	quit(0 if failures == 0 else 1)
