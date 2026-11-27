extends Bot
## Captures the store-listing screenshots at full device resolution (portrait).
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(1290, 2796)


func _sim() -> MazeSim:
	return App.current.get("sim")


func _at(c: Vector2i) -> Vector2:
	var board: Control = App.current.get("board")
	return board.get_global_rect().position + board.call("center", c)


## Draws `moves` from the end of the line, holding the finger down at the end (no lift) when `hold`.
func _draw(moves: String, hold: bool) -> void:
	var c := _sim().head()
	touch_down(_at(c))
	await wait_frames(2)
	for ch in moves:
		var nxt: Vector2i = c + MazeSim.DIRS[ch]
		touch_move(_at(nxt))
		await wait_frames(2)
		c = nxt
	if not hold:
		touch_up(_at(c))
		await wait_until(func() -> bool: return not bool(App.current.get("walking")), 15.0)


func _finish_all(upto: String) -> void:
	var b := Progress.burrow(Save.data)
	for lv in b.levels():
		if str(lv["id"]) == upto:
			break
		b.finish(str(lv["id"]))
		b.berry(str(lv["id"]), 0)
		if b.level_index(str(lv["id"])) % 3 != 1:
			b.berry(str(lv["id"]), 1)
	Save.data["tutorial_complete"] = true
	Save.flush()


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_maze_mice", SIZE)
	await tap_node("PlayButton")
	await wait_screen("maze")
	await wait(1.2)
	# the first maze: a finger shows the way
	await shot_hires("02_draw_the_way", SIZE)
	await _draw("DDD", false)
	await wait(0.3)
	await _draw("DD", true)
	await wait(0.2)
	await shot_hires("03_a_little_train", SIZE)
	touch_up(_at(_sim().head()))
	await wait_until(func() -> bool: return not bool(App.current.get("walking")), 10.0)
	await wait(0.3)
	# a tunnel with yarn balls: the line drawn, the ghost balls show where they'll be
	_finish_all("mushroom_ring")
	App.go("maze", {"level": "mushroom_ring"})
	await wait_screen("maze")
	await wait(0.8)
	var route: String = _sim().solve()
	await _draw(route.substr(0, 8), true)
	await wait(0.4)
	await shot_hires("04_watch_the_yarn", SIZE)
	touch_up(_at(_sim().head()))
	await wait(2.5)
	# a rescue
	_finish_all("deep_burrow")
	App.go("maze", {"level": "deep_burrow"})
	await wait_screen("maze")
	await wait(0.5)
	var b := Progress.burrow(Save.data)
	var sim := _sim()
	sim.play(sim.solve())
	App.go("maze", {"level": "deep_burrow"})
	await wait_screen("maze")
	await wait_for("ResultsModal", 5.0)
	await wait(1.0)
	await shot_hires("05_rescue_lost_mice", SIZE)
	await tap_node("AgainButton")
	await wait_screen("maze")
	await wait(0.3)
	# the pantry: pounce toys
	_finish_all("cracker_crossing")
	App.go("maze", {"level": "cracker_crossing"})
	await wait_screen("maze")
	await wait(0.8)
	var r2: String = _sim().solve()
	var steps := 0
	for k in r2.length():
		if k > 0 and r2[k] != r2[k - 1] and steps >= 5:
			break
		steps += 1
	await _draw(r2.substr(0, steps), false)
	await wait(0.4)
	await shot_hires("06_pounce_toys", SIZE)
	App.go("map", {})
	await wait_screen("map")
	await wait(1.0)
	await shot_hires("07_eighteen_mazes", SIZE)
	b = Progress.burrow(Save.data)
	b.next_color("bed")
	b.next_color("rug")
	b.next_color("rug")
	b.set_runner("bramble")
	Save.flush()
	App.go("burrow", {})
	await wait_screen("burrow")
	await wait(1.0)
	await shot_hires("08_a_cosy_burrow", SIZE)
