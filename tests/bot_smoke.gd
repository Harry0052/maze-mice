extends Bot
## Play-test bot: plays Maze Mice with real touch events - a line drawn with
## a finger from the mouse, the finger lifted (the line stays and the mouse
## follows it: T04), a finger dragged across a hedge (the line never goes
## through: T01), the app sent to the background mid-maze, the first mazes
## finished, a maze with a yarn ball where a strawberry is found and then the
## mouse is bumped (back to the start, the star kept: T05), the rescue of the
## first lost mouse, the map, the burrow, and the grown-ups gate in front of
## the settings, then "All sound off". On every screen, every piece of text
## is checked for size and contrast, every button for a picture (T06) and
## its size, and nothing may lead out.
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 16


func _sim() -> MazeSim:
	return App.current.get("sim")


func _board() -> Control:
	return App.current.get("board")


func _at(c: Vector2i) -> Vector2:
	return _board().get_global_rect().position + _board().call("center", c)


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	var outward: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		for w in ["www", "http", "Rate", "Buy", "Shop", "Share", "Website", "More games"]:
			if text.contains(w):
				outward.append(text.left(24))
		var px := c.get_theme_font_size("font_size")
		var least := 13 if where in ["SettingsModal", "ParentGate"] else MIN_PX
		if px < least:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])
	expect(outward.is_empty(), "%s: nothing leads outside the game %s" % [where, ", ".join(outward)])


## T06 on the real screen: every button a child can press has a picture, and is at least 48 x 48.
func _audit_buttons(where: String) -> void:
	var blind: PackedStringArray = []
	var small: PackedStringArray = []
	var count := 0
	for n in App.get_tree().root.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if not b.is_visible_in_tree() or b.disabled:
			continue
		count += 1
		var sz := b.get_global_rect().size
		if sz.x < 47.5 or sz.y < 47.5:
			small.append("%s %dx%d" % [b.name, int(sz.x), int(sz.y)])
		# a KitButton needs an icon; the drawn map, burrow and toggle buttons are pictures themselves
		if b is KitButton and (b as KitButton).icon_name.is_empty() and not (b as KitButton).text.is_empty():
			blind.append(str(b.name))
	if where in ["SettingsModal", "ParentGate"]:
		blind.clear()   # the grown-ups' screens are for reading
	expect(blind.is_empty() and count > 0, "%s: every button has a picture (%d checked) %s" % [where, count, ", ".join(blind)])
	expect(small.is_empty(), "%s: every button is at least 48 px %s" % [where, ", ".join(small)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.PAPER


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout(48.0)
	var where := App.screen_name if App.modal_count() == 0 else str(App.top_modal().name)
	_audit_text(where)
	_audit_buttons(where)


## A finger draws from the end of the line (the mouse) through `moves`, then lifts. Returns after the mouse stops.
func _stroke(moves: String, lift_wait: bool = true) -> void:
	var c := _sim().head()
	touch_down(_at(c))
	await wait_frames(2)
	for ch in moves:
		var nxt: Vector2i = c + MazeSim.DIRS[ch]
		touch_move(_at(c).lerp(_at(nxt), 0.5))
		await wait_frames(1)
		touch_move(_at(nxt))
		await wait_frames(1)
		c = nxt
	touch_up(_at(c))
	await wait_frames(2)
	if lift_wait:
		await wait_until(func() -> bool: return not bool(App.current.get("walking")), 15.0)
		await wait(0.15)


## A whole route, split into strokes wherever it turns back on itself or crosses its own line.
func _route(moves: String) -> String:
	var stroke := ""
	var cells: Array[Vector2i] = []
	var c := _sim().pos()
	var back := {"U": "D", "D": "U", "L": "R", "R": "L"}
	for ch in moves:
		var nxt: Vector2i = c + MazeSim.DIRS[ch]
		if stroke != "" and (ch == back[stroke[stroke.length() - 1]] or cells.has(nxt) or nxt == _sim().pos()):
			await _stroke(stroke)
			if _sim().won() or _sim().steps() == 0:
				return "stopped"
			stroke = ""
			cells.clear()
		stroke += ch
		cells.append(nxt)
		c = nxt
	if stroke != "":
		await _stroke(stroke)
	return "won" if _sim().won() else "stopped"


func run() -> void:
	step("cold start: home")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")

	step("the first maze: a finger shows the way")
	await tap_node("PlayButton")
	await wait_screen("maze")
	await wait(1.4)
	_screen()
	expect(App.state == "TUTORIAL", "the first maze is guided")
	await shot("first_maze_demo")

	step("T04: draw, lift - the line stays and the mouse follows")
	await _stroke("DD", false)
	expect(_sim().path().size() >= 1, "lifting the finger keeps the line (T04)")
	expect(bool(App.current.get("walking")), "and the mouse follows it")
	await wait(0.15)
	await shot("mouse_follows_line")
	await wait_until(func() -> bool: return not bool(App.current.get("walking")), 6.0)
	expect(_sim().pos() == Vector2i(2, 2), "the mouse walked the line, two cells")
	expect(Progress.burrow(Save.data).has_berry("first_nibble", 0), "a strawberry on the way is kept at once")

	step("T01: a finger across a hedge")
	var p0 := _at(_sim().pos())
	touch_down(p0)
	await wait_frames(2)
	for k in 8:
		touch_move(p0 + Vector2(k * 14.0, 4.0))
		await wait_frames(1)
	var through := 0
	for c in _sim().path_cells():
		if not _sim().open(c):
			through += 1
	expect(through == 0, "the line never goes through a hedge (T01)")
	touch_up(p0 + Vector2(112, 4))
	await wait_until(func() -> bool: return not bool(App.current.get("walking")), 6.0)

	step("the app goes to the background mid-maze")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	expect(MazeSim._v(_disk()["burrow"]["attempt"]["pos"]) == _sim().pos(), "the mouse's place is on disk")

	step("finish the first mazes")
	await _route("DDDD")
	expect(await wait_for("ResultsModal", 5.0) != null, "the mouse hole: hooray")
	await wait(0.4)
	_screen()
	await shot("hooray")
	await tap_node("NextButton")
	await wait_screen("maze")
	await wait(0.5)
	expect(App.state == "PLAYING", "the guide is done after the first maze")
	await _route(str(_sim().level["full"]))
	expect(await wait_for("ResultsModal", 5.0) != null, "maze 2 done, with both strawberries")
	expect(Progress.burrow(Save.data).stars("one_turn") == 3, "three stars")
	await tap_node("NextButton")
	await wait_screen("maze")
	await wait(0.5)
	_screen()
	await shot("zig_and_zag")

	step("T05: a strawberry, then a bump from the yarn ball")
	var b := Progress.burrow(Save.data)
	for id in ["two_turns", "bean_rows", "daisy_loop"]:
		b.finish(id)
	Save.flush()
	App.go("maze", {"level": "rolling_yarn"})
	await wait_screen("maze")
	await wait(0.6)
	_screen()
	await shot("yarn_ball")
	var full := _sim().solve(true)
	# walk the 3-star route until the first strawberry...
	var i := 0
	var seg := ""
	while i < full.length() and not Progress.burrow(Save.data).has_berry("rolling_yarn", 0) and not Progress.burrow(Save.data).has_berry("rolling_yarn", 1):
		seg = full[i]
		await _stroke(seg)
		i += 1
	var stars_before := Progress.burrow(Save.data).stars("rolling_yarn")
	expect(stars_before >= 1, "a strawberry: a star at once")
	# ...then step wherever the yarn ball will be
	var bumped := false
	for guard in 30:
		var opts: Array = []
		for d in MazeSim.DIRS:
			var c: Vector2i = _sim().pos() + MazeSim.DIRS[d]
			if _sim().open(c):
				opts.append([d, c])
		for o in opts:
			if _sim().caught(_sim().pos(), o[1], _sim().steps()):
				await _stroke(str(o[0]), false)
				bumped = true
				break
		if bumped:
			break
		await _stroke(str(opts[guard % opts.size()][0]))
	expect(bumped, "walked into the yarn ball")
	await wait(0.3)
	await shot("bumped")
	await wait_until(func() -> bool: return float(App.current.get("caught_t")) <= 0.0, 4.0)
	expect(_sim().pos() == _sim().start, "back to the start, gently (T05)")
	expect(Progress.burrow(Save.data).stars("rolling_yarn") == stars_before, "and the strawberry's star is kept (T05)")

	step("the first rescue")
	var r := await _route(_sim().solve())
	expect(r == "won", "Rolling Yarn done, timed right")
	expect(await wait_for("ResultsModal", 5.0) != null, "hooray")
	expect(find("RescuedMouse") != null, "Pip is rescued")
	await wait(0.5)
	_screen()
	await shot("rescued")
	await tap_node("MapButton")
	await wait_screen("map")
	await wait(0.8)
	_screen()
	await shot("map")

	step("the burrow")
	await tap_node("BurrowButton")
	await wait_screen("burrow")
	await wait(0.5)
	_screen()
	var bed_before := Progress.burrow(Save.data).color_of("bed")
	await tap_node("FurnitureBedButton")
	await wait(0.3)
	expect(Progress.burrow(Save.data).color_of("bed") != bed_before, "tap the bed: a new colour")
	await tap_node("MousePipButton")
	await wait(0.3)
	expect(Progress.burrow(Save.data).runner() == "pip", "Pip runs the mazes now")
	await shot("burrow")

	step("the grown-ups gate, then all sound off")
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.4)
	await tap_node("SettingsButton")
	var gate := await wait_for("ParentGate")
	expect(gate != null, "the settings ask a grown-up first")
	await wait(0.3)
	_screen()
	await tap_node("RightButton")
	expect(await wait_for("SettingsModal") != null, "the right answer opens the settings")
	await wait(0.4)
	var t := await wait_for("MuteAllToggle")
	if t != null:
		var sc := _scroll_parent(t)
		if sc != null:
			sc.ensure_control_visible(t)
			await wait(0.2)
		await tap(t.get_global_rect().get_center())
		await wait(0.2)
	expect(AudioServer.is_bus_mute(0), "'All sound off' silences everything")
	_screen()
	await shot("settings")
