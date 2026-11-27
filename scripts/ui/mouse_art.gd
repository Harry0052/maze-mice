class_name MouseArt
extends RefCounted
## The mice, seen from above as they run the mazes (round body, big ears, a
## curly tail) and front-on for portraits. Each mouse has its own fur, ears
## and one extra (a bow, a scarf, glasses) so they can be told apart without
## names. Plus the maze things: cheese, strawberries, the mouse hole, yarn
## balls and pounce toys.


## A mouse from above, at `c`, `r` = body radius, facing `dir` (a unit vector).
static func top(ci: CanvasItem, m: Dictionary, c: Vector2, r: float, dir: Vector2, t: float, calm: bool, alpha: float = 1.0) -> void:
	var fur := Draw.alpha(Color(str(m.get("fur", "B9A898"))), alpha)
	var ear := Draw.alpha(Color(str(m.get("ear", "F3B6B0"))), alpha)
	var ang := dir.angle()
	var fwd := Vector2.from_angle(ang)
	var side := fwd.orthogonal()
	var wig := 0.0 if calm else sin(t * 12.0) * 0.25
	# tail
	var tail := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		tail.append(c - fwd * (r * 0.9 + k * r * 1.2) + side * sin(k * 4.0 + t * 6.0 * (0.0 if calm else 1.0)) * r * 0.35)
	ci.draw_polyline(tail, Draw.alpha(Draw.darken(ear, 0.1), alpha), maxf(2.0, r * 0.16), true)
	Draw.ellipse(ci, c + Vector2(0, r * 0.2), Vector2(r * 1.05, r * 0.85), Color(0, 0, 0, 0.12 * alpha), 20)
	# body (a teardrop pointing forward)
	var body := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var along := cos(a)
		var rr := r * (1.0 + 0.25 * maxf(0.0, along))
		body.append(c + fwd * along * rr + side * sin(a) * r * 0.82)
	ci.draw_colored_polygon(body, fur)
	# ears
	for sd in [-1.0, 1.0]:
		var ep: Vector2 = c + fwd * r * 0.45 + side * sd * r * 0.62
		ci.draw_circle(ep, r * 0.42, fur)
		ci.draw_circle(ep, r * 0.27, ear)
	# nose and eyes
	ci.draw_circle(c + fwd * r * 1.25, r * 0.14, Draw.alpha(Color("E07B8A"), alpha))
	for sd in [-1.0, 1.0]:
		ci.draw_circle(c + fwd * r * 0.85 + side * sd * r * 0.25, r * 0.1, Draw.alpha(Pal.INK, alpha))
	# whiskers
	for sd in [-1.0, 1.0]:
		for k in 2:
			var base: Vector2 = c + fwd * r * 1.1
			ci.draw_line(base, base + side * sd * r * 0.7 + fwd * r * (0.1 * k + wig * 0.2), Draw.alpha(Pal.INK_SOFT, alpha * 0.8), 1.2, true)
	_extra_top(ci, str(m.get("extra", "none")), c, r, fwd, side, alpha)


static func _extra_top(ci: CanvasItem, extra: String, c: Vector2, r: float, fwd: Vector2, side: Vector2, alpha: float) -> void:
	match extra:
		"bow":
			var p := c + fwd * r * 0.2
			ci.draw_colored_polygon(PackedVector2Array([p, p + side * r * 0.45 + fwd * r * 0.25, p + side * r * 0.45 - fwd * r * 0.25]), Draw.alpha(Pal.BERRY, alpha))
			ci.draw_colored_polygon(PackedVector2Array([p, p - side * r * 0.45 + fwd * r * 0.25, p - side * r * 0.45 - fwd * r * 0.25]), Draw.alpha(Pal.BERRY, alpha))
		"scarf":
			Draw.capsule(ci, c + side * r * 0.75, c - side * r * 0.75, r * 0.28, Draw.alpha(Color("4E9C73"), alpha))
		"glasses":
			for sd in [-1.0, 1.0]:
				Draw.ring(ci, c + fwd * r * 0.85 + side * sd * r * 0.25, r * 0.2, Draw.alpha(Pal.INK, alpha), maxf(1.0, r * 0.07), 14)


## A mouse front-on, for portraits: `rect` is a square.
static func portrait(ci: CanvasItem, m: Dictionary, rect: Rect2, t: float, calm: bool, happy: bool = true) -> void:
	var s := rect.size.x
	var c := rect.get_center() + Vector2(0, s * 0.08)
	var fur := Color(str(m.get("fur", "B9A898")))
	var ear := Color(str(m.get("ear", "F3B6B0")))
	var bob := 0.0 if calm else sin(t * 2.5) * s * 0.01
	c.y += bob
	for sd in [-1.0, 1.0]:
		ci.draw_circle(c + Vector2(sd * s * 0.27, -s * 0.24), s * 0.18, fur)
		ci.draw_circle(c + Vector2(sd * s * 0.27, -s * 0.24), s * 0.12, ear)
	Draw.ellipse(ci, c + Vector2(0, s * 0.3), Vector2(s * 0.3, s * 0.12), fur, 24)
	ci.draw_circle(c, s * 0.27, fur)
	Draw.ellipse(ci, c + Vector2(0, s * 0.1), Vector2(s * 0.16, s * 0.11), Draw.lighten(fur, 0.3), 20)
	ci.draw_circle(c + Vector2(0, s * 0.05), s * 0.04, Color("E07B8A"))
	var blink := not calm and fmod(t + float(str(m.get("id", "")).length()), 3.6) < 0.12
	for sd in [-1.0, 1.0]:
		var e := c + Vector2(sd * s * 0.1, -s * 0.05)
		if blink:
			ci.draw_line(e - Vector2(s * 0.03, 0), e + Vector2(s * 0.03, 0), Pal.INK, maxf(1.5, s * 0.015), true)
		else:
			ci.draw_circle(e, s * 0.035, Pal.INK)
			ci.draw_circle(e + Vector2(-s * 0.01, -s * 0.012), s * 0.012, Pal.WHITE)
		ci.draw_circle(c + Vector2(sd * s * 0.17, s * 0.06), s * 0.035, Color(0.95, 0.55, 0.6, 0.45))
		for k in 2:
			ci.draw_line(c + Vector2(sd * s * 0.07, s * 0.07 + k * s * 0.03), c + Vector2(sd * s * 0.3, s * 0.04 + k * s * 0.05), Pal.INK_SOFT, 1.2, true)
	if happy:
		Draw.arc(ci, c + Vector2(0, s * 0.09), s * 0.05, 0.3, PI - 0.3, Pal.INK, maxf(1.5, s * 0.014))
	match str(m.get("extra", "none")):
		"bow":
			var p := c + Vector2(s * 0.2, -s * 0.22)
			ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-s * 0.1, -s * 0.07), p + Vector2(-s * 0.1, s * 0.07)]), Pal.BERRY)
			ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(s * 0.1, -s * 0.07), p + Vector2(s * 0.1, s * 0.07)]), Pal.BERRY)
			ci.draw_circle(p, s * 0.025, Draw.darken(Pal.BERRY, 0.2))
		"scarf":
			Draw.capsule(ci, c + Vector2(-s * 0.2, s * 0.22), c + Vector2(s * 0.2, s * 0.22), s * 0.07, Color("4E9C73"))
			Draw.capsule(ci, c + Vector2(s * 0.12, s * 0.24), c + Vector2(s * 0.16, s * 0.38), s * 0.06, Color("4E9C73"))
		"glasses":
			for sd in [-1.0, 1.0]:
				Draw.ring(ci, c + Vector2(sd * s * 0.1, -s * 0.05), s * 0.065, Pal.INK, maxf(1.5, s * 0.012), 18)
			ci.draw_line(c + Vector2(-s * 0.035, -s * 0.05), c + Vector2(s * 0.035, -s * 0.05), Pal.INK, maxf(1.5, s * 0.012), true)


static func cheese(ci: CanvasItem, c: Vector2, r: float, alpha: float = 1.0) -> void:
	var col := Draw.alpha(Pal.CHEESE, alpha)
	var pts := PackedVector2Array([c + Vector2(-r, r * 0.6), c + Vector2(r, r * 0.6), c + Vector2(r, -r * 0.1), c + Vector2(-r * 0.7, -r * 0.7)])
	ci.draw_colored_polygon(pts, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.7), c + Vector2(r, -r * 0.1), c + Vector2(r * 0.6, -r * 0.45), c + Vector2(-r * 0.85, -r * 0.85)]), Draw.alpha(Draw.lighten(Pal.CHEESE, 0.3), alpha))
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Draw.alpha(Pal.CHEESE_DEEP, alpha), maxf(1.5, r * 0.1), true)
	for p in [Vector2(-0.4, 0.2), Vector2(0.35, 0.25), Vector2(0.1, -0.05)]:
		ci.draw_circle(c + p * r, r * 0.13, Draw.alpha(Pal.CHEESE_DEEP, alpha * 0.8))


static func berry(ci: CanvasItem, c: Vector2, r: float, alpha: float = 1.0, ghost: bool = false) -> void:
	if ghost:
		Draw.ring(ci, c + Vector2(0, r * 0.1), r * 0.75, Draw.alpha(Pal.BERRY, 0.5 * alpha), 2.0, 18)
		return
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * r * 0.8 * (1.0 - 0.25 * maxf(0.0, sin(a))), sin(a) * r * 0.9 + r * 0.1))
	ci.draw_colored_polygon(pts, Draw.alpha(Pal.BERRY, alpha))
	for p in [Vector2(-0.3, 0.1), Vector2(0.25, 0.2), Vector2(0.0, 0.5), Vector2(-0.1, -0.15), Vector2(0.35, -0.2)]:
		ci.draw_circle(c + p * r, r * 0.07, Draw.alpha(Color("FDE7A6"), alpha))
	for k in 3:
		var a := -PI / 2 + (k - 1) * 0.7
		ci.draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, -r * 0.6) + Vector2.from_angle(a) * r * 0.45, Draw.alpha(Pal.MINT_DEEP, alpha), maxf(2.0, r * 0.16), true)


static func hole(ci: CanvasItem, c: Vector2, r: float, open: bool) -> void:
	ci.draw_circle(c, r, Draw.darken(Pal.BLUE_DEEP, 0.2))
	var arch := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		arch.append(c + Vector2(cos(a) * r * 0.62, r * 0.45 + sin(a) * r * 0.9))
	ci.draw_colored_polygon(arch, Color("2A2320"))
	Draw.ring(ci, c, r, Pal.CHEESE if open else Pal.WHITE, 3.0, 28)


static func yarn(ci: CanvasItem, c: Vector2, r: float, t: float, calm: bool, alpha: float = 1.0) -> void:
	var col := Draw.alpha(Color("D9607A"), alpha)
	ci.draw_circle(c, r, col)
	var spin := 0.0 if calm else t * 3.0
	for k in 3:
		Draw.arc(ci, c, r * (0.35 + 0.2 * k), spin + k, spin + k + 2.2, Draw.alpha(Draw.lighten(Color("D9607A"), 0.35), alpha), maxf(1.5, r * 0.1))
	ci.draw_line(c + Vector2(r * 0.6, r * 0.6), c + Vector2(r * 1.2, r * 0.9), col, maxf(1.5, r * 0.1), true)


static func pounce(ci: CanvasItem, c: Vector2, r: float, up: float, t: float, alpha: float = 1.0) -> void:
	# a spring toy in a box: the box always, the springy cat head when up (0..1)
	Draw.rounded_rect(ci, Rect2(c - Vector2(r, r * 0.45), Vector2(r * 2.0, r * 1.2)), Draw.alpha(Color("8E6CC2"), alpha), r * 0.2)
	Draw.rounded_rect(ci, Rect2(c - Vector2(r, r * 0.45), Vector2(r * 2.0, r * 0.3)), Draw.alpha(Color("B49AD6"), alpha), r * 0.12)
	if up <= 0.01:
		return
	var head := c - Vector2(0, r * 0.4 + r * 0.9 * up)
	for k in 4:
		var y := lerpf(c.y - r * 0.4, head.y, (k + 0.5) / 4.0)
		ci.draw_line(Vector2(c.x - r * 0.25, y), Vector2(c.x + r * 0.25, y), Draw.alpha(Pal.INK_SOFT, alpha), 2.0, true)
	ci.draw_circle(head, r * 0.55, Draw.alpha(Color("F2A24E"), alpha))
	for sd in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(sd * r * 0.5, -r * 0.1), head + Vector2(sd * r * 0.45, -r * 0.65), head + Vector2(sd * r * 0.1, -r * 0.45)]), Draw.alpha(Color("F2A24E"), alpha))
		ci.draw_circle(head + Vector2(sd * r * 0.2, -r * 0.05), r * 0.08, Draw.alpha(Pal.INK, alpha))
	Draw.arc(ci, head + Vector2(0, r * 0.12), r * 0.15, 0.2, PI - 0.2, Draw.alpha(Pal.INK, alpha), 1.5)
