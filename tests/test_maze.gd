extends TestCase
## The rules: the blueprint tests (T01 can't draw through hedges, T02 no
## diagonal corner-cutting, T03 every maze can be solved, T04 lifting the
## finger keeps the line, T05 a bump keeps stars already earned, T06 the
## game works without reading) plus progress, rescues, the burrow, save repair
## and random stress.

func _burrow(state: Dictionary = {}) -> Burrow:
	return Burrow.new(GameData.db(), state)


func _sim(id: String) -> MazeSim:
	return MazeSim.new(_burrow().level(id), {})


func _all_ids() -> Array:
	return _burrow().levels().map(func(lv: Dictionary) -> String: return str(lv["id"]))


## Checks a line is a chain of open cells, each one step from the one before, starting next to the mouse.
func _line_ok(sim: MazeSim) -> bool:
	var prev := sim.pos()
	for c in sim.path_cells():
		if not sim.open(c) or not sim.adjacent(prev, c):
			return false
		prev = c
	return true


# ---- T01 ----------------------------------------------------------------------------------------------------

func test_t01_the_line_never_goes_through_a_hedge() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2101
	for id in _all_ids():
		var sim := _sim(str(id))
		var bad := 0
		for k in 400:
			if rng.randf() < 0.1:
				sim.restart()
			var target := Vector2i(rng.randi_range(-2, sim.w + 1), rng.randi_range(-2, sim.h + 1))
			sim.draw_to(target)
			if not _line_ok(sim):
				bad += 1
				sim.restart()
		eq(bad, 0, "%s: 400 random finger moves never put the line on a hedge or outside the maze" % str(id))
	# directly across a hedge: the line stops at it
	var s2 := _sim("first_nibble")
	s2.draw_to(Vector2i(0, 0))
	eq(s2.path().size(), 0, "a finger on a hedge beside the mouse: no line")
	s2.draw_to(Vector2i(2, 3))
	eq(s2.head(), Vector2i(2, 3), "down the path is fine")
	s2.draw_to(Vector2i(4, 3))
	eq(s2.head(), Vector2i(2, 3), "sideways into the hedge: the line stays where it was")


# ---- T02 ----------------------------------------------------------------------------------------------------

func test_t02_no_diagonal_corner_cutting() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2102
	for id in _all_ids():
		var sim := _sim(str(id))
		var diag := 0
		var cut := 0
		for k in 300:
			if rng.randf() < 0.15:
				sim.restart()
			var hd := sim.head()
			# a finger moved diagonally, to a cell sharing only a corner with the end of the line
			var d := Vector2i([-1, 1][rng.randi_range(0, 1)], [-1, 1][rng.randi_range(0, 1)])
			var target := hd + d
			var before := sim.path_cells()
			sim.draw_to(target)
			var after := sim.path_cells()
			# the line only ever grows by whole up/down/left/right steps
			var prev := sim.pos()
			for c in after:
				if absi(c.x - prev.x) + absi(c.y - prev.y) != 1:
					diag += 1
				prev = c
			# when both cells beside the corner are hedges, the line must not get there at all
			if sim.open(target) and not sim.open(hd + Vector2i(d.x, 0)) and not sim.open(hd + Vector2i(0, d.y)) and sim.head() == target and not before.has(target) and target != sim.pos():
				cut += 1
		eq(diag, 0, "%s: no diagonal step in the line" % str(id))
		eq(cut, 0, "%s: never through a corner between two hedges" % str(id))
	# walking: every step of the mouse is one cell up, down, left or right
	var s2 := _sim("bean_rows")
	var route: String = s2.level["solution"]
	s2.restart()
	var prev2 := s2.pos()
	var odd := 0
	for ch in route:
		s2.path().append(MazeSim._a(s2.pos() + MazeSim.DIRS[ch]))
		s2.walk()
		if absi(s2.pos().x - prev2.x) + absi(s2.pos().y - prev2.y) != 1:
			odd += 1
		prev2 = s2.pos()
	eq(odd, 0, "the mouse walks only up, down, left and right")


# ---- T03 ----------------------------------------------------------------------------------------------------

func test_t03_every_maze_can_be_solved() -> void:
	var b := _burrow()
	eq(b.levels().size(), 18, "eighteen mazes")
	for w in [1, 2, 3]:
		eq(b.world_levels(w).size(), 6, "six mazes in world %d" % w)
	for id in _all_ids():
		var sim := _sim(str(id))
		var route := sim.solve()
		ok(route != "", "%s: there is a route with every cheese to the mouse hole" % str(id))
		eq(sim.play(route), "won", "%s: and playing it through the real rules wins" % str(id))
		var full := sim.solve(true)
		ok(full != "", "%s: and one that also takes both strawberries (3 stars are possible)" % str(id))
		eq(sim.play(full), "won", "%s: which wins too" % str(id))
		eq(sim.play(str(sim.level["solution"])), "won", "%s: the stored reference route wins" % str(id))
		eq(sim.solve().length(), str(sim.level["solution"]).length(), "%s: the stored route is a shortest one" % str(id))


func test_t03_hazards_really_need_timing() -> void:
	# in every maze with a hazard, the plain shortest route (ignoring hazards) gets caught
	for id in _all_ids():
		var sim := _sim(str(id))
		if sim.yarn.is_empty() and sim.pounce.is_empty():
			continue
		var plain := MazeSim.new(sim.level.duplicate(true), {})
		plain.yarn.clear()
		plain.pounce.clear()
		var naive := plain.solve()
		ok(naive != "", "%s: a route exists without hazards" % str(id))
		ne(sim.play(naive), "won", "%s: but the hazards make that one fail - timing matters" % str(id))


# ---- T04 ----------------------------------------------------------------------------------------------------

func test_t04_lifting_the_finger_keeps_the_line() -> void:
	var sim := _sim("one_turn")
	ok(sim.begin_at(sim.pos()), "a finger on the mouse")
	sim.draw_to(Vector2i(3, 1))
	var line := sim.path().duplicate(true)
	eq(line.size(), 2, "two cells drawn")
	# the finger lifts: nothing in the rules runs; a new touch on the end of the line carries on
	ok(sim.begin_at(sim.head()), "a new touch on the end of the line")
	eq(sim.path(), line, "the line is still there")
	sim.draw_to(Vector2i(3, 3))
	eq(sim.path().size(), 4, "and it carries on")
	# a touch away from the line doesn't erase it either
	no(sim.begin_at(Vector2i(1, 4)), "a touch far from the line doesn't start drawing")
	eq(sim.path().size(), 4, "and doesn't erase anything")
	# only going back over the line, or a touch on the mouse, rubs it out
	sim.draw_to(Vector2i(3, 2))
	eq(sim.path().size(), 3, "going back over the line rubs out one cell")
	ok(sim.begin_at(sim.pos()), "a touch on the mouse")
	eq(sim.path().size(), 0, "starts a new line")


# ---- T05 ----------------------------------------------------------------------------------------------------

func test_t05_a_bump_keeps_stars_already_earned() -> void:
	var b := _burrow()
	for id in _all_ids():
		b.finish(str(id))
	var hazard_levels := 0
	for id in _all_ids():
		var sim := b.sim(str(id))
		if sim.yarn.is_empty() and sim.pounce.is_empty():
			continue
		hazard_levels += 1
		# take the 3-star route until a strawberry is found, then walk into a hazard
		var full := sim.solve(true)
		sim.restart()
		var got_berry := false
		var i := 0
		while i < full.length() and not got_berry:
			sim.path().append(MazeSim._a(sim.pos() + MazeSim.DIRS[full[i]]))
			sim.walk()
			for e in sim.events:
				if str(e["type"]) == "goodie":
					b.berry(str(id), int(e["index"]))
					got_berry = true
			sim.events.clear()
			i += 1
		var stars_before := b.stars(str(id))
		var total_before := b.total_stars()
		# now bump into something: try every step until caught
		var caught := false
		for guard in 200:
			var opts: Array = []
			for d in MazeSim.DIRS.values():
				if sim.open(sim.pos() + d):
					opts.append(sim.pos() + d)
			for c in opts:
				if sim.caught(sim.pos(), c, sim.steps()):
					sim.path().clear()
					sim.path().append(MazeSim._a(c))
					caught = sim.walk() == "caught"
					break
			if caught:
				break
			sim.path().clear()
			sim.path().append(MazeSim._a(opts[guard % opts.size()]))
			sim.walk()
			if sim.won():
				break
		if not caught:
			continue
		eq(sim.pos(), sim.start, "%s: a bump sends the mouse back to the start" % str(id))
		eq(sim.cheese_got().size(), 0, "%s: the cheese goes back for another try" % str(id))
		eq(b.stars(str(id)), stars_before, "%s: but its stars stay" % str(id))
		eq(b.total_stars(), total_before, "%s: every star stays" % str(id))
		ok(b.done(str(id)), "%s: and it is still finished" % str(id))
	ge(hazard_levels, 10, "most mazes have hazards")


func test_t05_strawberries_are_kept_the_moment_they_are_found() -> void:
	var b := _burrow()
	ok(b.berry("first_nibble", 0), "a strawberry found")
	eq(b.stars("first_nibble"), 1, "is a star at once, before the maze is finished")
	no(b.berry("first_nibble", 0), "the same one again: nothing new")
	b.finish("first_nibble")
	eq(b.stars("first_nibble"), 2, "finishing adds a star")
	b.berry("first_nibble", 1)
	eq(b.stars("first_nibble"), 3, "three stars at most")
	no(b.berry("first_nibble", 2), "there is no third strawberry")


# ---- T06 ----------------------------------------------------------------------------------------------------

func test_t06_the_game_works_without_reading() -> void:
	# every button a child can press has a picture
	var missing: PackedStringArray = []
	var re := RegEx.create_from_string("UI\\.button\\(([^)]*)\\)")
	for f in ["res://scripts/ui/home_screen.gd", "res://scripts/ui/map_screen.gd", "res://scripts/ui/maze_screen.gd", "res://scripts/ui/burrow_screen.gd", "res://scripts/core/main.gd"]:
		var text := FileAccess.get_file_as_string(f)
		for m in re.search_all(text):
			if m.get_string(1).split(",").size() < 3:
				missing.append("%s: %s" % [f.get_file(), m.get_string(0)])
		for line in text.split("\n"):
			if (line.contains("add_button(") or line.contains("add_action(")) and not line.contains("\", \"") :
				continue
			if line.contains("add_button(") and line.count(",") < 4 and not line.contains("Callable()"):
				missing.append("%s: %s" % [f.get_file(), line.strip_edges()])
	eq(missing, PackedStringArray(), "every button has an icon as well as a word")
	# the goals are pictures: the maze screen draws cheese and strawberries, not counts in words
	var maze := FileAccess.get_file_as_string("res://scripts/ui/maze_screen.gd")
	ok(maze.contains("MouseArt.cheese(self") and maze.contains("MouseArt.berry(self"), "the goals bar shows cheese and strawberries as pictures")
	ok(maze.contains("KitIcon.paint(ci, \"hand\""), "the first maze shows a finger drawing the way")
	# and a maze can be finished by someone who reads nothing: drawn straight from the mouse, by shape alone
	var sim := _sim("first_nibble")
	sim.begin_at(sim.pos())
	sim.draw_to(sim.exit)
	var r := ""
	while not sim.path().is_empty():
		r = sim.walk()
	eq(r, "won", "the first maze: draw from the mouse to the hole, and it's done")


# ---- progress ----------------------------------------------------------------------------------------------

func test_mazes_open_in_order_and_mice_are_rescued_once() -> void:
	var b := _burrow()
	ok(b.unlocked("first_nibble"), "the first maze is open")
	no(b.unlocked("one_turn"), "the second waits")
	eq(b.next_level(), "first_nibble", "PLAY goes to the first maze")
	var r := b.finish("first_nibble")
	ok(bool(r["first"]), "finished the first time")
	ok(b.unlocked("one_turn"), "the second opens - stars never gate progress")
	r = b.finish("first_nibble")
	no(bool(r["first"]), "finishing again isn't new")
	var rescued: Array = []
	for id in _all_ids():
		var rr := b.finish(str(id))
		if str(rr["rescued"]) != "":
			rescued.append(str(rr["rescued"]))
	eq(rescued, ["pip", "bramble", "clover"], "three mice rescued, one at the end of each world, once each")
	eq(b.open_mice().size(), 4, "Nib and the three friends")
	eq(b.total_stars(), 18, "one star for each maze finished")
	ok(b.set_runner("clover"), "Clover can run the mazes")
	no(b.set_runner("nobody"), "an unknown mouse can't")


func test_furnishings_open_with_stars_and_change_colour() -> void:
	var b := _burrow()
	eq(b.open_furniture(), [], "nothing at the start")
	eq(b.next_color("bed"), -1, "a locked bed can't change")
	for id in ["first_nibble", "one_turn", "two_turns"]:
		b.finish(id)
	eq(b.open_furniture(), ["bed"], "three stars open the bed")
	eq(b.next_color("bed"), 1, "tap: the next colour")
	eq(b.next_color("bed"), 2, "and the next")
	eq(b.next_color("bed"), 0, "and back round")
	for id in _all_ids():
		b.finish(str(id))
		b.berry(str(id), 0)
		b.berry(str(id), 1)
	eq(b.total_stars(), 54, "every star")
	eq(b.open_furniture().size(), 4, "every furnishing")


# ---- save ---------------------------------------------------------------------------------------------------

func test_a_damaged_save_is_repaired() -> void:
	var junk := {"done": {"first_nibble": true, "nope": true, "one_turn": "yes"},
		"berries": {"first_nibble": [0, 0, 5, "x", 1], "two_turns": "x", "zzz": [0]},
		"mice": ["pip", "clover", "ghost"], "runner": "clover", "colors": {"bed": 7, "sofa": 1, "rug": NAN},
		"attempt": {"level": "one_turn", "pos": [3, 1], "steps": -4, "path": [[3, 2], [3, 3], [9, 9], [3, 4]], "cheese": [0, 0, 3], "trail": "x", "won": true}}
	var b := Burrow.new(GameData.db(), junk)
	ok(b.done("first_nibble"), "a real finished maze is kept")
	no(b.done("one_turn"), "a non-true value is dropped")
	eq(b.s["done"].has("nope"), false, "unknown mazes dropped")
	eq(b.berries("first_nibble"), [0, 1], "strawberries: only 0 and 1, once each")
	eq(b.s["berries"].has("two_turns"), false, "a non-list dropped")
	eq(b.s["mice"], [], "mice only count when their maze is finished")
	eq(b.runner(), "nib", "so the runner falls back to Nib")
	eq(b.s["colors"].has("sofa"), false, "unknown furnishings dropped")
	eq(b.s["colors"].has("rug"), false, "a NaN colour dropped")
	eq(b.attempt_level(), "one_turn", "the attempt in an open maze is kept")
	var sim := b.sim("one_turn")
	eq(sim.steps(), 0, "negative steps reset")
	eq(sim.path_cells(), [Vector2i(3, 2), Vector2i(3, 3)], "the line is cut where it stops making sense")
	eq(sim.cheese_got(), [0], "cheese indices made unique and real")
	no(sim.won(), "an attempt can't claim a win it hasn't made")
	var locked := Burrow.new(GameData.db(), {"attempt": {"level": "big_cheese", "pos": [0, 0]}})
	eq(locked.attempt_level(), "", "an attempt in a locked maze is dropped")
	# repair is in place: a live attempt keeps working after a save repair
	var live := _burrow()
	var s2 := live.sim("first_nibble")
	s2.draw_to(Vector2i(2, 2))
	Progress.sanitize({"burrow": live.s})
	s2.draw_to(Vector2i(2, 3))
	eq((live.s["attempt"]["path"] as Array).size(), 3, "the save still sees the live line after a repair")


func test_random_stress_never_breaks_a_maze() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2121
	for id in _all_ids():
		var b := _burrow()
		var sim := b.sim(str(id))
		var broken := 0
		for k in 1500:
			match rng.randi_range(0, 5):
				0, 1, 2:
					sim.draw_to(Vector2i(rng.randi_range(-1, sim.w), rng.randi_range(-1, sim.h)))
				3:
					sim.begin_at(Vector2i(rng.randi_range(0, sim.w - 1), rng.randi_range(0, sim.h - 1)))
				4:
					for j in rng.randi_range(1, 6):
						sim.walk()
				5:
					if rng.randf() < 0.1:
						sim.restart()
			if not _line_ok(sim) or not sim.open(sim.pos()) or sim.steps() < 0:
				broken += 1
				break
			if sim.won():
				sim.restart()
		eq(broken, 0, "%s: 1,500 random touches and steps never break the maze" % str(id))


func test_nothing_in_the_game_leads_outside_it() -> void:
	var banned := ["shell_open", "OS.execute", "create_process", "HTTPRequest", "HTTPClient", "http://", "https://", "JavaScriptBridge", "request_permission", "StreamPeerTCP", "WebSocket"]
	var found: PackedStringArray = []
	for dir in ["res://scripts", "res://kit"]:
		for f in _scripts(dir):
			var text := FileAccess.get_file_as_string(f)
			for w in banned:
				if text.contains(w):
					found.append("%s: %s" % [f, w])
	eq(found, PackedStringArray(), "no script opens links, other apps, the network or permissions")
	ok(FileAccess.get_file_as_string("res://scripts/core/main.gd").contains("\"gate_settings\": true"), "settings sit behind the grown-ups gate")
	no(FileAccess.get_file_as_string("res://export_presets.cfg").contains("permissions/internet=true"), "the Android build asks for no internet permission")


func _scripts(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out += _scripts(dir.path_join(sub))
	return out


func test_every_sound_can_be_switched_off() -> void:
	Save.path_override = temp_path("mute")
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	Save.set_setting("mute_all", true)
	load("res://scripts/core/main.gd").call("apply_mute")
	ok(AudioServer.is_bus_mute(0), "'All sound off' mutes the master bus")
	Save.set_setting("mute_all", false)
	load("res://scripts/core/main.gd").call("apply_mute")
	no(AudioServer.is_bus_mute(0), "and back on")
