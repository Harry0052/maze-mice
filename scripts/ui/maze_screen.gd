extends Screen
## A maze. Put a finger on the mouse (or the end of the line) and draw along
## the paths; lift it and the mouse follows the line like a little train,
## with every cheese it picks up trailing behind. Yarn balls and pounce toys
## move one step each time the mouse does; while there's a line, faint copies
## show where they will be when the mouse reaches its end. A bump sends the
## mouse gently back to the start. The mouse hole, with every cheese, wins.
## Nothing needs reading: the goals are pictures, the first maze shows a
## finger drawing the way, and every button has a picture (T06).

var burrow: Burrow
var sim: MazeSim
var level_id: String = ""
var board: Board
var drawing: bool = false
var walking: bool = false
var walk_t: float = 0.0          # 0..1 between two cells while walking
var walk_from: Vector2i
var caught_t: float = 0.0        # the gentle trip back to the start
var won: bool = false
var shake: float = 0.0
var sparkles: Array = []
var _t: float = 0.0
var _leaving: bool = false
var _goals: Goals
var _retry: KitButton
var _pause: KitButton
var _demo_t: float = 0.0
var _idle: float = 0.0
var _last_dir: Vector2 = Vector2.DOWN


# ---- drawn parts -------------------------------------------------------------------------------------------

## The maze itself; it takes the finger.
class Board extends Control:
	var screen: Variant
	var cell: float = 48.0
	var origin: Vector2 = Vector2.ZERO

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_STOP

	func fit() -> void:
		var sim: MazeSim = screen.sim
		var mx := float(GameData.tuning()["max_cell"])
		cell = minf(minf(size.x / sim.w, size.y / sim.h), mx)
		origin = (size - Vector2(sim.w, sim.h) * cell) * 0.5

	func center(c: Vector2i) -> Vector2:
		return origin + (Vector2(c) + Vector2(0.5, 0.5)) * cell

	## The cell under a point, or (-1, -1) when the finger is too near a cell's edge to be sure (no jitter).
	func cell_at(p: Vector2, strict: bool = true) -> Vector2i:
		var q := (p - origin) / cell
		var c := Vector2i(floori(q.x), floori(q.y))
		if strict and (q - (Vector2(c) + Vector2(0.5, 0.5))).length() > 0.62:
			return Vector2i(-1, -1)
		return c

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var e := event as InputEventMouseButton
			if e.pressed:
				screen.finger_down(e.position)
			else:
				screen.finger_up(e.position)
			accept_event()
		elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			screen.finger_move((event as InputEventMouseMotion).position)
			accept_event()

	func _draw() -> void:
		screen.draw_board(self)


## The goals, as pictures: a cheese for each one needed (filled when picked up) and the two strawberries.
class Goals extends Control:
	var screen: Variant

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, Pal.WHITE, 18.0)
		var sim: MazeSim = screen.sim
		if sim == null or sim.s.is_empty():
			return
		var n := sim.cheese.size()
		var items := n + 2
		var step := minf(46.0, (size.x - 24.0) / maxf(items + 0.5, 1.0))
		var x := (size.x - step * (items + 0.5)) * 0.5 + step * 0.5
		var y := size.y * 0.5
		for i in n:
			var got := sim.has_cheese(i)
			var bump: float = 1.0 + (0.25 * sin(float(screen._t) * 20.0) if float(screen.shake) > 0.0 and not got else 0.0)
			MouseArt.cheese(self, Vector2(x, y), step * 0.36 * bump, 1.0 if got else 0.3)
			if got:
				_tick(Vector2(x + step * 0.3, y + step * 0.25))
			x += step
		x += step * 0.5
		for i in 2:
			var got: bool = screen.burrow.has_berry(screen.level_id, i)
			MouseArt.berry(self, Vector2(x, y), step * 0.34, 1.0, not got)
			x += step

	func _tick(p: Vector2) -> void:
		draw_circle(p, 8.0, Pal.MINT_DEEP)
		draw_polyline(PackedVector2Array([p + Vector2(-4, 0), p + Vector2(-1, 3), p + Vector2(4, -3)]), Pal.WHITE, 2.0, true)


# ---- setup -------------------------------------------------------------------------------------------------

func _enter() -> void:
	burrow = Progress.burrow(Save.data)
	level_id = str(screen_args.get("level", burrow.attempt_level() if burrow.attempt_level() != "" else burrow.next_level()))
	if burrow.level(level_id).is_empty() or not burrow.unlocked(level_id):
		level_id = burrow.next_level()
	sim = burrow.sim(level_id)
	Save.flush()
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	Audio.play_music("theme")
	var wd := burrow.world(int(burrow.level(level_id)["world"]))
	var bg := ColorRect.new()
	bg.color = Color(str(wd["ground"]))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 640.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	_pause = UI.icon_button("pause", 64.0, "secondary")
	_pause.name = "PauseButton"
	_pause.pressed.connect(func() -> void: App.pause())
	head.add_child(_pause)
	_goals = Goals.new(self)
	_goals.name = "Goals"
	_goals.custom_minimum_size = Vector2(0, 64)
	_goals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_goals)
	board = Board.new(self)
	board.name = "Board"
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(board)
	board.resized.connect(board.fit)
	var foot := UI.hbox(10)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(foot)
	_retry = UI.button("Again", "secondary", "retry")
	_retry.name = "RetryButton"
	_retry.custom_minimum_size = Vector2(170, 64)
	_retry.pressed.connect(restart)
	foot.add_child(_retry)
	if sim.won():
		_win.call_deferred()


# ---- the finger --------------------------------------------------------------------------------------------

func finger_down(p: Vector2) -> void:
	if _leaving or won or caught_t > 0.0 or App.is_paused():
		return
	_idle = 0.0
	var c := board.cell_at(p, false)
	# a touch right on or beside the mouse / the end of the line starts drawing (generous: within ~1 cell)
	var reach := float(GameData.tuning()["begin_reach"]) * board.cell
	var near_head := p.distance_to(board.center(sim.head())) <= reach + board.cell * 0.5
	var near_mouse := p.distance_to(_mouse_px()) <= reach + board.cell * 0.5
	if near_mouse and not sim.path().is_empty() and not near_head:
		c = sim.pos()
	elif near_head:
		c = sim.head() if c != sim.head() and not sim.adjacent(c, sim.head()) else c
	if sim.begin_at(c):
		drawing = true
		if c != sim.head():
			sim.draw_to(c)
		Audio.play("tap", -8.0)
		_after_events()
	else:
		# not near the line: show where to start (the finger demo appears)
		_idle = 7.0
		Audio.play("boop", -10.0)


func finger_move(p: Vector2) -> void:
	if not drawing:
		return
	var c := board.cell_at(p)
	if c.x < 0 and c.y < 0:
		return
	var before := sim.path().size()
	if sim.draw_to(c) > 0:
		if sim.path().size() > before:
			Audio.play("tick", -12.0, 1.0 + 0.02 * sim.path().size())
	_after_events()


## Lifting the finger never rubs the line out (T04): the mouse sets off along it.
func finger_up(_p: Vector2) -> void:
	if not drawing:
		return
	drawing = false
	Save.flush()
	if not sim.path().is_empty() and not walking:
		_start_walk()


func _start_walk() -> void:
	walking = true
	walk_t = 0.0
	walk_from = sim.pos()


func _mouse_px() -> Vector2:
	if walking and not sim.path().is_empty():
		return board.center(walk_from).lerp(board.center(MazeSim._v(sim.path()[0])), _ease(walk_t))
	return board.center(sim.pos())


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


# ---- every frame -------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if sim == null or _leaving:
		return
	shake = maxf(0.0, shake - delta)
	for sp in sparkles:
		sp["life"] = float(sp["life"]) - delta
		sp["p"] = (sp["p"] as Vector2) + (sp["v"] as Vector2) * delta
	sparkles = sparkles.filter(func(sp: Dictionary) -> bool: return float(sp["life"]) > 0.0)
	if caught_t > 0.0:
		caught_t -= delta
		if caught_t <= 0.0:
			Audio.play("pop", -6.0)
	elif walking:
		walk_t += delta / float(GameData.tuning()["step_secs"])
		if walk_t >= 1.0:
			walk_t = 0.0
			_step()
	if not drawing and not walking and not won:
		_idle += delta
	_demo_t += delta
	board.queue_redraw()
	_goals.queue_redraw()


func _step() -> void:
	if sim.path().is_empty():
		walking = false
		return
	var next := MazeSim._v(sim.path()[0])
	_last_dir = Vector2(next - sim.pos())
	var r := sim.walk()
	_after_events()
	match r:
		"caught":
			walking = false
			caught_t = 0.05 if App.reduced_motion() else float(GameData.tuning()["catch_secs"])
			Audio.play("boing")
			App.haptic(40)
			Save.flush()
		"won":
			walking = false
			Save.flush()
			_win()
		"step":
			walk_from = sim.pos()
			if sim.path().is_empty():
				walking = false
				Save.flush()
		_:
			walking = false


## Sounds, sparkles and saving for what the rules just reported.
func _after_events() -> void:
	for e in sim.events:
		match str(e["type"]):
			"cheese":
				Audio.play("squeak", -2.0, 1.0 + 0.08 * sim.cheese_got().size())
				_sparkle(board.center(sim.cheese[int(e["index"])]), Pal.CHEESE)
				App.haptic(15)
			"goodie":
				# a strawberry is kept for good at once - even if the mouse is caught a moment later (T05)
				if burrow.berry(level_id, int(e["index"])):
					Audio.play("chime", -2.0)
					_sparkle(board.center(sim.goodies[int(e["index"])]), Pal.BERRY)
					Fx.float_text(self, board.get_global_rect().position + board.center(sim.goodies[int(e["index"])]), "★", Pal.CHEESE_DEEP, 40.0, 50.0, Pal.WHITE)
					Save.flush()
			"need_cheese":
				shake = 0.8
				Audio.play("boop", -4.0)
			"hedge":
				Audio.play("boop", -14.0)
			"redraw":
				Audio.play("back", -8.0)
	sim.events.clear()


func _sparkle(at: Vector2, c: Color) -> void:
	if App.reduced_motion():
		return
	for i in 10:
		var a := TAU * i / 10.0
		sparkles.append({"p": at, "v": Vector2.from_angle(a) * randf_range(50, 110), "life": 0.6, "c": c})


# ---- win / restart / leave ---------------------------------------------------------------------------------

func _win() -> void:
	if won:
		return
	won = true
	if App.state == "TUTORIAL":
		Save.data["tutorial_complete"] = true
	var res := burrow.finish(level_id)
	Save.flush()
	App.set_state("RESULTS")
	Audio.play("win")
	App.haptic(50)
	_sparkle(board.center(sim.exit), Pal.CHEESE)
	await get_tree().create_timer(0.1 if App.reduced_motion() else 0.9).timeout
	if not is_inside_tree():
		return
	var m := KitModal.new("Hooray!", false, 380.0)
	m.name = "ResultsModal"
	var stars := Stars.new(burrow.stars(level_id))
	stars.name = "LevelStars"
	m.add(stars)
	var rescued := str(res.get("rescued", ""))
	if rescued != "":
		var pic := Portrait.new(burrow.mouse(rescued))
		pic.name = "RescuedMouse"
		m.add(pic)
		Audio.play("unlock", -2.0)
	for fid in res.get("furniture", []):
		var f: Dictionary = burrow.furniture().filter(func(x: Dictionary) -> bool: return str(x["id"]) == str(fid))[0]
		var l := UI.label("New for the burrow: %s" % str(f["name"]), 18, Pal.INK, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.add(l)
	var idx := burrow.level_index(level_id)
	var last := idx >= burrow.levels().size() - 1
	if not last:
		m.add_button("Next", "primary", "next", Callable(), "arrow_right")
	m.add_button("Again", "secondary", "again", Callable(), "retry")
	m.add_button("Map", "ghost", "map", Callable(), "map")
	App.push_modal(m)
	var choice: String = await m.closed
	# the attempt is cleared only now, as the screen leaves (it is still drawn until then)
	_leaving = true
	burrow.end_attempt()
	Save.flush()
	match choice:
		"next":
			App.go("maze", {"level": str(burrow.levels()[idx + 1]["id"])})
		"again":
			App.go("maze", {"level": level_id})
		_:
			App.go("map", {})


class Stars extends Control:
	var n: int

	func _init(p_n: int) -> void:
		n = p_n
		custom_minimum_size = Vector2(240, 80)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x * 0.5 + (i - 1) * 74.0, size.y * 0.5 - (8.0 if i == 1 else 0.0))
			Draw.star(self, c, 32.0, Pal.CHEESE if i < n else Color(0, 0, 0, 0.12))
			if i < n:
				Draw.star(self, c, 18.0, Draw.lighten(Pal.CHEESE, 0.3))


class Portrait extends Control:
	var m: Dictionary
	var _t: float = 0.0

	func _init(p_m: Dictionary) -> void:
		m = p_m
		custom_minimum_size = Vector2(140, 140)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var r := Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s))
		draw_circle(r.get_center(), s * 0.48, Pal.PAPER_DEEP)
		MouseArt.portrait(self, m, r, _t, App.reduced_motion())


func restart() -> void:
	if won or _leaving:
		return
	drawing = false
	walking = false
	sim.restart()
	sim.events.clear()
	Audio.play("back")
	Save.flush()


func leave_to_map() -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go("map", {})


func on_back() -> bool:
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		# a finger that was drawing is let go; the line stays (T04)
		drawing = false
		if Save != null and sim != null:
			Save.flush()


# ---- drawing -----------------------------------------------------------------------------------------------

func _hazard_time() -> float:
	return float(sim.steps()) + (walk_t if walking else 0.0)


func draw_board(ci: Board) -> void:
	if sim == null or sim.s.is_empty() or _leaving:
		return
	var wd := burrow.world(int(burrow.level(level_id)["world"]))
	var path_c := Color(str(wd["path"]))
	var hedge := Color(str(wd["hedge"]))
	var hedge_top := Color(str(wd["hedge_top"]))
	var cs := ci.cell
	var calm := App.reduced_motion()
	# paths, then hedges as soft bushes
	for y in sim.h:
		for x in sim.w:
			var c := Vector2i(x, y)
			var r := Rect2(ci.origin + Vector2(c) * cs, Vector2(cs, cs))
			if sim.open(c):
				Draw.rounded_rect(ci, r.grow(-1.0), path_c, cs * 0.2)
	for y in sim.h:
		for x in sim.w:
			var c := Vector2i(x, y)
			if not sim.open(c):
				var cc := ci.center(c)
				ci.draw_circle(cc + Vector2(0, cs * 0.06), cs * 0.5, hedge)
				ci.draw_circle(cc - Vector2(cs * 0.08, cs * 0.06), cs * 0.36, hedge_top)
				ci.draw_circle(cc + Vector2(cs * 0.16, -cs * 0.12), cs * 0.16, Draw.lighten(hedge_top, 0.15))
	# yarn tracks: a dotted line, so the roll is visible before it happens
	for i in sim.yarn.size():
		var track: Array = sim.yarn[i]["track"]
		for k in range(1, track.size()):
			Draw.dashed_line(ci, ci.center(track[k - 1]), ci.center(track[k]), Draw.alpha(Color("D9607A"), 0.55), 3.0, 6.0, 6.0)
	# the start mat and the mouse hole
	Draw.rounded_rect(ci, Rect2(ci.center(sim.start) - Vector2(cs, cs) * 0.38, Vector2(cs, cs) * 0.76), Draw.alpha(Pal.MINT, 0.5), cs * 0.2)
	MouseArt.hole(ci, ci.center(sim.exit), cs * 0.4, sim.all_cheese())
	# cheese still to find, strawberries (faint rings once found for good)
	for i in sim.cheese.size():
		if not sim.has_cheese(i):
			MouseArt.cheese(ci, ci.center(sim.cheese[i]) + Vector2(0, 0 if calm else sin(_t * 3.0 + i) * 2.0), cs * 0.3)
	for i in sim.goodies.size():
		MouseArt.berry(ci, ci.center(sim.goodies[i]), cs * 0.28, 1.0, burrow.has_berry(level_id, i))
	# the line: thick and bright, with a glowing end where drawing carries on
	var pts := PackedVector2Array([_mouse_px()])
	for c in sim.path_cells():
		pts.append(ci.center(c))
	if pts.size() >= 2:
		ci.draw_polyline(pts, Draw.alpha(Pal.WHITE, 0.9), cs * 0.34, true)
		ci.draw_polyline(pts, Pal.LINE, cs * 0.22, true)
		for p in pts:
			ci.draw_circle(p, cs * 0.11, Pal.LINE)
	var hd := ci.center(sim.head())
	if not won:
		var pulse := 1.0 if calm else 1.0 + 0.15 * sin(_t * 6.0)
		Draw.glow(ci, hd, cs * 0.55 * pulse, Draw.alpha(Pal.LINE, 0.35), 16)
		Draw.ring(ci, hd, cs * 0.3 * pulse, Pal.LINE, 3.0)
	# hazards now (sliding between steps), and faint copies where they'll be when the mouse reaches the end
	var t := _hazard_time()
	var later := sim.steps() + sim.path().size()
	for i in sim.yarn.size():
		var a := ci.center(sim.yarn_at(i, int(floor(t))))
		var b := ci.center(sim.yarn_at(i, int(floor(t)) + 1))
		if not sim.path().is_empty() and not walking:
			MouseArt.yarn(ci, ci.center(sim.yarn_at(i, later)), cs * 0.3, _t, true, 0.35)
		MouseArt.yarn(ci, a.lerp(b, _ease(fposmod(t, 1.0))), cs * 0.32, _t, calm)
	for i in sim.pounce.size():
		var c: Vector2i = sim.pounce[i]["cell"]
		var up_now := 1.0 if sim.pounce_up(i, sim.steps()) else 0.0
		if not sim.path().is_empty() and not walking and sim.pounce_up(i, later):
			MouseArt.pounce(ci, ci.center(c) + Vector2(cs * 0.22, 0), cs * 0.2, 1.0, _t, 0.35)
		MouseArt.pounce(ci, ci.center(c) + Vector2(0, cs * 0.18), cs * 0.32, up_now, _t)
	# the little train: every cheese picked up follows the mouse along the trail
	var trail: Array = sim.s["trail"]
	var got := sim.cheese_got().size()
	for k in got:
		var idx := trail.size() - 2 - k
		var at := ci.center(MazeSim._v(trail[idx])) if idx >= 0 else ci.center(sim.start)
		MouseArt.cheese(ci, at, cs * 0.22)
	# the mouse
	var m := burrow.mouse(burrow.runner())
	var mp := _mouse_px()
	var alpha := 1.0
	if caught_t > 0.0:
		alpha = clampf(caught_t / maxf(float(GameData.tuning()["catch_secs"]), 0.01), 0.0, 1.0)
		mp += Vector2(sin(_t * 40.0) * 4.0, -cs * 0.2 * (1.0 - alpha))
		MouseArt.top(ci, m, ci.center(sim.start), cs * 0.3, Vector2.DOWN, _t, true, 1.0 - alpha)
	MouseArt.top(ci, m, mp, cs * 0.3, _last_dir if _last_dir != Vector2.ZERO else Vector2.DOWN, _t if walking else 0.0, calm or not walking, alpha)
	for sp in sparkles:
		Draw.star(ci, sp["p"], 6.0, Draw.alpha(sp["c"], clampf(float(sp["life"]) * 2.0, 0.0, 1.0)))
	_draw_demo(ci)


## The first maze, and whenever nothing has happened for a while on it: a finger draws the way, no words.
func _draw_demo(ci: Board) -> void:
	var show := not won and not drawing and not walking and sim.path().is_empty() and caught_t <= 0.0 and (App.state == "TUTORIAL" or _idle > 6.0)
	if not show:
		return
	var route: String = burrow.level(level_id).get("solution", "")
	var cells: Array[Vector2i] = [sim.pos()]
	var c := sim.pos()
	if sim.pos() == sim.start:
		for ch in route.substr(0, 6):
			c += MazeSim.DIRS[ch]
			cells.append(c)
	else:
		return
	var k := fposmod(_demo_t, 2.4) / 2.4
	var f := clampf(k * 1.3, 0.0, 1.0) * (cells.size() - 1)
	var i := mini(int(floor(f)), cells.size() - 2)
	var p := ci.center(cells[i]).lerp(ci.center(cells[i + 1]), f - i)
	var ghost := PackedVector2Array()
	for j in i + 1:
		ghost.append(ci.center(cells[j]))
	ghost.append(p)
	if ghost.size() >= 2:
		ci.draw_polyline(ghost, Draw.alpha(Pal.LINE, 0.45), ci.cell * 0.18, true)
	var a := 1.0 - clampf((k - 0.85) / 0.15, 0.0, 1.0)
	ci.draw_set_transform(p + Vector2(-6, -2), 0.0, Vector2(2.4, 2.4))
	KitIcon.paint(ci, "hand", Draw.alpha(Pal.INK, 0.85 * a))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
