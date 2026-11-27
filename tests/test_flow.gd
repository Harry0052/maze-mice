extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> PLAY (the first maze, guided: TUTORIAL) -> a line drawn with the finger
## -> the finger lifted (the line stays, the mouse sets off: T04) -> the app
## closed and reopened mid-maze (the mouse is where it was) -> the mouse hole
## -> RESULTS -> the next maze -> pause and resume -> the map -> the burrow ->
## the settings, behind the grown-ups gate -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _sim() -> MazeSim:
	return App.current.get("sim")


## A finger drawn from the mouse through the given moves, then lifted.
func _draw(moves: String) -> void:
	var board: Control = App.current.get("board")
	var c := _sim().head()
	App.current.call("finger_down", board.call("center", c))
	for ch in moves:
		c += MazeSim.DIRS[ch]
		App.current.call("finger_move", board.call("center", c))
	App.current.call("finger_up", board.call("center", c))


func _walked() -> bool:
	return await _wait(func() -> bool: return not bool(App.current.get("walking")), 2400)


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("maze"), "the first maze")
	eq(App.state, "TUTORIAL", "the first maze is guided")
	eq(str(App.current.get("level_id")), "first_nibble", "First Nibble")

	# ---- T04: the line stays when the finger lifts; the mouse follows it
	_draw("DD")
	eq(_sim().path().size(), 2, "lifting the finger keeps the line (T04)")
	ok(bool(App.current.get("walking")), "and the mouse sets off along it")
	ok(await _walked(), "the mouse walks the line")
	eq(_sim().pos(), Vector2i(2, 2), "two cells down")
	ok(Progress.burrow(Save.data).has_berry("first_nibble", 0), "the strawberry on the way is kept at once")
	eq(MazeSim._v(_disk()["burrow"]["attempt"]["pos"]), Vector2i(2, 2), "the mouse's place is saved")

	# ---- closed mid-maze, reopened
	await _close_app()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("maze"), "the maze")
	eq(_sim().pos(), Vector2i(2, 2), "the mouse is where it was")
	_draw("DDDD")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "ResultsModal", 2400), "the mouse hole: hooray")
	eq(App.state, "RESULTS", "RESULTS state")
	var b := Progress.burrow(Save.data)
	ok(b.done("first_nibble"), "the maze is done")
	eq(b.stars("first_nibble"), 2, "two stars (one strawberry missed)")
	ok(bool(Save.data["tutorial_complete"]), "the guide is done")
	ok(await _press("NextButton"), "next")
	ok(await _on("maze"), "the second maze")
	eq(_disk()["burrow"]["attempt"].get("level", ""), "one_turn", "the finished maze's attempt is cleared; the new one starts")
	eq(str(App.current.get("level_id")), "one_turn", "Round the Corner")
	eq(App.state, "PLAYING", "playing")

	# ---- the line never goes through a hedge, even when the finger does (T01)
	var board: Control = App.current.get("board")
	App.current.call("finger_down", board.call("center", _sim().pos()))
	App.current.call("finger_move", board.call("center", Vector2i(1, 4)))
	for c in _sim().path_cells():
		ok(_sim().open(c), "line cell %s is a path" % str(c))
	App.current.call("finger_up", board.call("center", Vector2i(1, 4)))
	await _walked()

	# ---- pause
	App.pause()
	eq(App.state, "PAUSED", "paused")
	ok(tree.paused, "the scene tree is frozen")
	App.resume()
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "resumed")
	App.current.call("restart")
	eq(_sim().pos(), _sim().start, "Again: the mouse is back at the start")

	# ---- the map and the burrow
	App.current.call("leave_to_map")
	ok(await _on("map"), "the map")
	ok(_button("Maze2Button") != null, "maze 2 is on the map")
	ok(await _press("Maze3Button"), "maze 3 is pressed")
	ok(await _on("map"), "but it's locked: still the map")
	ok(await _press("BurrowButton"), "the burrow")
	ok(await _on("burrow"), "the burrow")
	ok(await _press("MouseNibButton"), "Nib is chosen")
	eq(Progress.burrow(Save.data).runner(), "nib", "Nib runs the mazes")

	# ---- settings ask a grown-up first
	App.go("home", {})
	ok(await _on("home"), "home")
	ok(await _press("SettingsButton"), "the gear")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "ParentGate"), "the grown-ups question comes first")
	ok(await _press("CancelButton"), "a child taps cancel")
	await _wait(func() -> bool: return App.modal_count() == 0)
	no(tree.root.find_children("SettingsModal", "", true, false).any(func(n: Node) -> bool: return (n as Control).is_visible_in_tree()), "and the settings never open")

	# ---- reset
	Save.reset_progress()
	b = Progress.burrow(Save.data)
	eq(b.total_stars(), 0, "no stars after a reset")
	eq(b.next_level(), "first_nibble", "back to the first maze")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
