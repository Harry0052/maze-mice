extends SceneTree
## Content report: every maze solved again with the game's own rules
## (blueprint T03), with no turning back on the spot except at a dead end or
## a pick-up, as a child draws:
##  - a route with every cheese to the mouse hole, and the stored reference
##    route, both win when played step by step;
##  - a route that also takes both strawberries (three stars are possible);
##  - where there are hazards, the plain shortest route gets caught (timing
##    matters), and no hazard sits on the start;
##  - every world has six mazes, and each lost mouse waits at a world's end.
##   godot --headless --path . --script res://tools/maze_report.gd
## Writes docs/maze_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var ok := true
	var b := Burrow.new(GameData.db(), {})
	_say("Maze Mice content report: %d mazes in %d worlds." % [b.levels().size(), b.worlds().size()])
	_say("")
	for lv in b.levels():
		var sim := MazeSim.new(lv, {})
		var problems: PackedStringArray = []
		var route := sim.solve()
		var full := sim.solve(true)
		if route == "":
			problems.append("no route with every cheese")
		elif sim.play(route) != "won":
			problems.append("the found route doesn't win when played")
		if full == "":
			problems.append("no route with both strawberries")
		elif sim.play(full) != "won":
			problems.append("the 3-star route doesn't win when played")
		if sim.play(str(lv["solution"])) != "won":
			problems.append("the stored reference route doesn't win")
		var hazards := sim.yarn.size() + sim.pounce.size()
		if hazards > 0:
			var plain := MazeSim.new(lv.duplicate(true), {})
			plain.yarn.clear()
			plain.pounce.clear()
			if sim.play(plain.solve()) == "won":
				problems.append("the hazards never need timing")
			for i in sim.yarn.size():
				if sim.yarn_at(i, 0) == sim.start:
					problems.append("a yarn ball starts on the mouse")
			for p in sim.pounce:
				if p["cell"] == sim.start or p["cell"] == sim.exit:
					problems.append("a pounce toy on the start or the hole")
		var turns := 0
		for i in range(1, route.length()):
			if route[i] != route[i - 1]:
				turns += 1
		if not problems.is_empty():
			ok = false
		_say("  %2d %-17s world %d  %dx%d  cheese %d  yarn %d  pounce %d  route %2d steps, %2d turns; 3 stars %2d steps  %s%s" % [
			b.level_index(str(lv["id"])) + 1, str(lv["name"]), int(lv["world"]), sim.w, sim.h, sim.cheese.size(), sim.yarn.size(), sim.pounce.size(),
			route.length(), turns, full.length(), "OK" if problems.is_empty() else "FAIL", "" if problems.is_empty() else "\n      " + "\n      ".join(problems)])
	_say("")
	for wd in b.worlds():
		var n := b.world_levels(int(wd["id"])).size()
		var last := str(b.world_levels(int(wd["id"]))[n - 1]["id"])
		var waiting := b.mice().filter(func(m: Dictionary) -> bool: return str(m["rescued_by"]) == last)
		var good := n == 6 and waiting.size() == 1
		if not good:
			ok = false
		_say("  %-12s %d mazes; at the end, %s waits  %s" % [str(wd["name"]), n, str(waiting[0]["name"]) if not waiting.is_empty() else "nobody", "OK" if good else "FAIL"])
	_say("")
	_say("RESULT: %s" % ("every maze can be solved the way a child draws, with three stars possible, and every hazard needs timing" if ok else "a maze needs work"))
	var f := FileAccess.open("res://docs/maze_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
