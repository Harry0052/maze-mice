extends Screen
## Home: the mouse with a big cheese, one big PLAY button (the next maze, or
## the maze in progress), the map and the burrow. The settings button asks a
## grown-up first. Every button has a picture.


class Hello extends Control:
	var _t: float = 0.0
	var m: Dictionary

	func _init(p_m: Dictionary) -> void:
		m = p_m
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x * 0.8, size.y)
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		draw_circle(c, s * 0.46, Pal.MINT)
		draw_circle(c, s * 0.4, Draw.lighten(Pal.MINT, 0.25))
		MouseArt.portrait(self, m, Rect2(c - Vector2(s, s) * 0.42, Vector2(s, s) * 0.84), _t, App.reduced_motion())
		MouseArt.cheese(self, c + Vector2(s * 0.3, s * 0.26), s * 0.13)


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var burrow := Progress.burrow(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.PAPER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(16.0, 560.0)
	add_child(safe)
	var col := UI.vbox(12)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("%d ★" % burrow.total_stars(), Pal.WHITE, Pal.INK, 20)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 56.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("MAZE MICE", 54.0 / UI.text_scale, Pal.BLUE_DEEP)), 0.8))
	col.add_child(Hello.new(burrow.mouse(burrow.runner())))
	var play := UI.button("PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 84
	play.pressed.connect(func() -> void: App.go("maze", {}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)
	var row := UI.hbox(10)
	col.add_child(row)
	var mapb := UI.button("Map", "secondary", "map")
	mapb.name = "MapButton"
	mapb.custom_minimum_size.y = 72
	mapb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mapb.pressed.connect(func() -> void: App.go("map", {}))
	row.add_child(mapb)
	var bur := UI.button("Burrow", "secondary", "heart")
	bur.name = "BurrowButton"
	bur.custom_minimum_size.y = 72
	bur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bur.pressed.connect(func() -> void: App.go("burrow", {}))
	row.add_child(bur)


func on_back() -> bool:
	return false
