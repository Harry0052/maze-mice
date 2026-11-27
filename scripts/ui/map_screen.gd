extends Screen
## The map: three gardens, six mazes each, along a winding path. Each maze is
## a big round button with its number and up to three stars; the next one to
## play glows, later ones show a lock (a maze opens when the one before it is
## done - stars never gate progress). At the end of each garden a lost mouse
## waits behind a little gate until its maze is finished.


class WorldPath extends Control:
	var wd: Dictionary
	var count: int
	var waiting: Dictionary
	var rescued: bool
	var _t: float = 0.0

	func _init(p_wd: Dictionary, p_count: int, p_waiting: Dictionary, p_rescued: bool) -> void:
		wd = p_wd
		count = p_count
		waiting = p_waiting
		rescued = p_rescued
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	## Where maze i sits on a world's winding path (three to a row, snaking back and forth).
	static func node_pos(i: int, sz: Vector2) -> Vector2:
		var row := i / 3
		var col := i % 3
		if row % 2 == 1:
			col = 2 - col
		return Vector2(sz.x * (0.2 + 0.3 * col), 70.0 + row * 108.0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, Color(str(wd["ground"])), 26.0)
		# a few hedge bushes around the edge
		for i in 6:
			var c := Vector2(size.x * (0.08 + 0.17 * i), 18.0 + (i % 2) * 8.0)
			draw_circle(c, 16.0, Color(str(wd["hedge"])))
			draw_circle(c - Vector2(3, 4), 11.0, Color(str(wd["hedge_top"])))
		var pts := PackedVector2Array()
		for i in count:
			pts.append(node_pos(i, size))
		draw_polyline(pts, Color(str(wd["path"])), 26.0, true)
		for p in pts:
			draw_circle(p, 13.0, Color(str(wd["path"])))
		# the lost mouse at the end
		if not waiting.is_empty():
			var end := node_pos(count - 1, size) + Vector2(0, 74)
			var s := 70.0
			MouseArt.portrait(self, waiting, Rect2(end - Vector2(s, s) * 0.5, Vector2(s, s)), _t, App.reduced_motion(), rescued)
			if not rescued:
				for k in 5:
					var x := end.x - s * 0.4 + k * s * 0.2
					draw_line(Vector2(x, end.y - s * 0.45), Vector2(x, end.y + s * 0.42), Color("8A6A4F"), 4.0, true)



func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var burrow := Progress.burrow(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.PAPER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("home", 64.0, "secondary")
	back.name = "HomeButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("home", {}))
	head.add_child(back)
	var badge := UI.badge("%d ★" % burrow.total_stars(), Pal.WHITE, Pal.INK, 22)
	badge.name = "StarsBadge"
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(badge)
	var home := UI.icon_button("heart", 64.0, "secondary")
	home.name = "BurrowButton"
	home.pressed.connect(func() -> void: App.go("burrow", {}))
	head.add_child(home)
	var body := UI.vbox(16)
	var scroll := UI.scroll(body)
	scroll.name = "MapScroll"
	col.add_child(scroll)
	var focus: Control = null
	var next := burrow.next_level()
	for wd in burrow.worlds():
		var lvs := burrow.world_levels(int(wd["id"]))
		var waiting := {}
		for m in burrow.mice():
			for lv in lvs:
				if str(m["rescued_by"]) == str(lv["id"]):
					waiting = m
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(0, 70.0 + 108.0 * ceili(lvs.size() / 3.0) + (90.0 if not waiting.is_empty() else 0.0))
		holder.name = "World%d" % int(wd["id"])
		body.add_child(holder)
		var path := WorldPath.new(wd, lvs.size(), waiting, burrow.rescued(str(waiting.get("id", ""))))
		path.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(path)
		for i in lvs.size():
			var lid := str(lvs[i]["id"])
			var b := MazeNode.new(burrow.level_index(lid) + 1, burrow.stars(lid), burrow.unlocked(lid), lid == next and burrow.unlocked(lid) and not burrow.done(lid))
			b.name = "Maze%dButton" % (burrow.level_index(lid) + 1)
			holder.add_child(b)
			b.pressed.connect(func() -> void: _open(lid))
			holder.resized.connect(func() -> void:
				b.size = Vector2(76, 76)
				b.position = WorldPath.node_pos(i, holder.size) - Vector2(38, 38))
			if lid == next:
				focus = b
	if focus != null:
		_scroll_to.call_deferred(scroll, focus)


func _scroll_to(scroll: ScrollContainer, c: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(c):
		scroll.ensure_control_visible(c)


func _open(lid: String) -> void:
	var burrow := Progress.burrow(Save.data)
	if not burrow.unlocked(lid):
		Audio.play("boop")
		return
	App.go("maze", {"level": lid})


func on_back() -> bool:
	App.go("home", {})
	return true


## A maze on the map: a round button with its number, its stars below, a lock when closed.
class MazeNode extends BaseButton:
	var n: int
	var stars: int
	var open: bool
	var next: bool
	var _t: float = 0.0

	func _init(p_n: int, p_stars: int, p_open: bool, p_next: bool) -> void:
		n = p_n
		stars = p_stars
		open = p_open
		next = p_next
		custom_minimum_size = Vector2(76, 76)
		focus_mode = Control.FOCUS_NONE
		pressed.connect(func() -> void: Audio.play("tap" if open else "boop"))

	func _process(dt: float) -> void:
		_t += dt
		if next:
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		if next:
			Draw.glow(self, c, r * 1.7 * (1.0 if App.reduced_motion() else 1.0 + 0.08 * sin(_t * 4.0)), Draw.alpha(Pal.CHEESE, 0.5), 18)
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.15))
		draw_circle(c, r, Pal.CHEESE if next else (Pal.WHITE if open else Color("D8D0C2")))
		Draw.ring(self, c, r, Pal.CHEESE_DEEP if open else Color("A9A091"), 3.0)
		if open and UI.font_display != null:
			Draw.text(self, UI.font_display, c + Vector2(0, 2), str(n), 30, Pal.INK)
		elif not open:
			draw_set_transform(c - Vector2(18, 18), 0.0, Vector2(1.5, 1.5))
			KitIcon.paint(self, "lock", Color("6F6658"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 3:
			var sp := c + Vector2((i - 1) * 20.0, r + 10.0)
			Draw.star(self, sp, 9.0, Pal.CHEESE_DEEP if i < stars else Color(0, 0, 0, 0.15))
