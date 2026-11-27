extends Screen
## The burrow: a cosy room under the garden where the rescued mice live. Four
## furnishings open with stars; tap one to try another colour. Tap a mouse to
## choose who runs the mazes (a ring shows who). Locked things are grey
## shapes with a lock and the stars they need.


class Room extends Control:
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# an earthy round room with roots
		Draw.rounded_rect(self, r, Color("C9A57E"), 40.0)
		Draw.rounded_rect(self, r.grow(-14.0), Color("E8CFA8"), 34.0)
		draw_rect(Rect2(r.position.x + 14, r.end.y - r.size.y * 0.3, r.size.x - 28, r.size.y * 0.3 - 14), Color("D6B88F"))
		for i in 4:
			var x := r.size.x * (0.15 + 0.23 * i)
			draw_line(Vector2(x, 14), Vector2(x + 10, 50 + 14 * (i % 2)), Color("A9845E"), 4.0, true)


class Piece extends BaseButton:
	var f: Dictionary
	var open: bool
	var color_i: int

	func _init(p_f: Dictionary, p_open: bool, p_color: int) -> void:
		f = p_f
		open = p_open
		color_i = p_color
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if not open:
			Draw.rounded_rect(self, r.grow(-4), Color(1, 1, 1, 0.35), 18.0)
			Draw.rounded_outline(self, r.grow(-4), Color(0, 0, 0, 0.18), 18.0, 2.0)
		var col := Color(str(f["colors"][color_i])) if open else Color("BDB3A4")
		var c := r.get_center()
		var s := minf(size.x, size.y)
		match str(f["id"]):
			"bed":
				Draw.ellipse(self, c + Vector2(0, s * 0.1), Vector2(s * 0.42, s * 0.22), Draw.darken(col, 0.2), 24)
				Draw.ellipse(self, c + Vector2(0, s * 0.05), Vector2(s * 0.38, s * 0.17), col, 24)
				for k in 3:
					draw_line(c + Vector2(-s * 0.25 + k * s * 0.25, -s * 0.05), c + Vector2(-s * 0.2 + k * s * 0.25, s * 0.15), Draw.lighten(col, 0.3), 2.0, true)
			"rug":
				Draw.ellipse(self, c + Vector2(0, s * 0.12), Vector2(s * 0.46, s * 0.18), col, 28)
				Draw.ellipse(self, c + Vector2(0, s * 0.12), Vector2(s * 0.3, s * 0.11), Draw.lighten(col, 0.3), 24)
				Draw.ellipse(self, c + Vector2(0, s * 0.12), Vector2(s * 0.14, s * 0.05), col, 18)
			"lamp":
				draw_line(c + Vector2(0, s * 0.35), c + Vector2(0, -s * 0.05), Color("8A6A4F"), 4.0, true)
				Draw.rounded_rect(self, Rect2(c + Vector2(-s * 0.18, -s * 0.38), Vector2(s * 0.36, s * 0.36)), Color(1, 1, 1, 0.6), 8.0)
				if open:
					Draw.glow(self, c - Vector2(0, s * 0.2), s * 0.35, Draw.alpha(col, 0.5), 16)
				for k in 3:
					draw_circle(c + Vector2(-s * 0.08 + k * s * 0.08, -s * 0.22 + (k % 2) * s * 0.06), s * 0.03, col)
			"shelf":
				draw_rect(Rect2(c + Vector2(-s * 0.4, -s * 0.05), Vector2(s * 0.8, s * 0.06)), Draw.darken(col, 0.2))
				draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.25), Vector2(s * 0.8, s * 0.06)), Draw.darken(col, 0.2))
				for k in 3:
					var a := c + Vector2(-s * 0.25 + k * s * 0.25, -s * 0.13)
					draw_circle(a, s * 0.07, col)
					draw_rect(Rect2(a + Vector2(-s * 0.07, -s * 0.09), Vector2(s * 0.14, s * 0.05)), Draw.darken(col, 0.35))
		if not open:
			draw_set_transform(c - Vector2(15, 30), 0.0, Vector2(1.25, 1.25))
			KitIcon.paint(self, "lock", Pal.INK_SOFT)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if UI.font_bold != null:
				Draw.text(self, UI.font_bold, c + Vector2(0, s * 0.32), "%d ★" % int(f["stars"]), 18, Pal.INK)


class Mouse extends BaseButton:
	var m: Dictionary
	var got: bool
	var chosen: bool
	var _t: float = 0.0

	func _init(p_m: Dictionary, p_got: bool, p_chosen: bool) -> void:
		m = p_m
		got = p_got
		chosen = p_chosen
		focus_mode = Control.FOCUS_NONE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var r := Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s))
		if chosen:
			Draw.ring(self, r.get_center(), s * 0.47, Pal.CHEESE_DEEP, 4.0, 32)
		if got:
			MouseArt.portrait(self, m, r.grow(-4), _t, App.reduced_motion())
		else:
			MouseArt.portrait(self, {"fur": "CFC6B8", "ear": "DDD4C6", "extra": "none", "id": "x"}, r.grow(-4), 0.0, true, false)
			if UI.font_display != null:
				Draw.text(self, UI.font_display, r.get_center() + Vector2(0, -s * 0.02), "?", 34, Pal.INK_SOFT)


func _enter() -> void:
	App.set_state("HOME")
	_build()


func _build() -> void:
	for c in get_children():
		c.queue_free()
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
	var title := UI.fit(UI.title("The burrow", 30, Pal.INK))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var badge := UI.badge("%d ★" % burrow.total_stars(), Pal.WHITE, Pal.INK, 20)
	badge.name = "StarsBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(badge)
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(room)
	var art := Room.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.add_child(art)
	var grid := GridContainer.new()
	grid.name = "Furniture"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 26
	grid.offset_right = -26
	grid.offset_top = 60
	grid.offset_bottom = -26
	room.add_child(grid)
	for f in burrow.furniture():
		var fid := str(f["id"])
		var p := Piece.new(f, burrow.furniture_open(fid), burrow.color_of(fid))
		p.name = "Furniture%sButton" % fid.to_pascal_case()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(120, 96)
		p.pressed.connect(func() -> void: _recolor(fid))
		grid.add_child(p)
	var mice := HBoxContainer.new()
	mice.name = "Mice"
	mice.add_theme_constant_override("separation", 8)
	col.add_child(mice)
	for m in burrow.mice():
		var mid := str(m["id"])
		var b := Mouse.new(m, burrow.rescued(mid), burrow.runner() == mid)
		b.name = "Mouse%sButton" % mid.to_pascal_case()
		b.custom_minimum_size = Vector2(76, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _choose(mid))
		mice.add_child(b)


func _recolor(fid: String) -> void:
	var burrow := Progress.burrow(Save.data)
	if burrow.next_color(fid) < 0:
		Audio.play("boop")
		return
	Audio.play("pop")
	Save.flush()
	var p := find_child("Furniture%sButton" % fid.to_pascal_case(), true, false)
	if p != null:
		p.set("color_i", burrow.color_of(fid))
		(p as Control).queue_redraw()
		Fx.punch(p, 0.12)


func _choose(mid: String) -> void:
	var burrow := Progress.burrow(Save.data)
	if not burrow.set_runner(mid):
		Audio.play("boop")
		return
	Audio.play("squeak")
	Save.flush()
	for m in burrow.mice():
		var b := find_child("Mouse%sButton" % str(m["id"]).to_pascal_case(), true, false)
		if b != null:
			b.set("chosen", str(m["id"]) == mid)


func on_back() -> bool:
	App.go("home", {})
	return true
