class_name MazeSim
extends RefCounted
## One maze, as plain rules (no nodes). The grid is cells: hedges (#) and paths.
## The child draws a line from the mouse (or from the end of the line already
## drawn) through the paths; every step of the line is one cell up, down, left
## or right, so it can never go through a hedge (T01) or cut a corner (T02). A
## finger that moves fast or diagonally is followed cell by cell along the
## corridor; going back over the line rubs it out. Letting go never erases the
## line (T04): the mouse sets off along it like a little train. Hazards move
## one step each time the mouse does: a yarn ball rolls back and forth along
## its track, and a pounce toy pops up for a few steps, then hides. Bumping
## into one sends the mouse gently back to the start (the line and the
## cheese go back too; strawberries already found are kept forever - T05).
## Reaching the mouse hole with every cheese wins.
## `s` is the attempt's state, a dictionary in the save, edited in place.

const DIRS := {"U": Vector2i(0, -1), "D": Vector2i(0, 1), "L": Vector2i(-1, 0), "R": Vector2i(1, 0)}

var level: Dictionary
var w: int = 0
var h: int = 0
var walls: Dictionary = {}       # Vector2i -> true
var start: Vector2i
var exit: Vector2i
var cheese: Array[Vector2i] = []
var goodies: Array[Vector2i] = []
var yarn: Array = []             # [{"track": Array[Vector2i], "offset": int}]
var pounce: Array = []           # [{"cell": Vector2i, "up": int, "down": int, "offset": int}]
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_level: Dictionary, state: Dictionary) -> void:
	level = p_level
	var rows: Array = level["map"]
	h = rows.size()
	w = str(rows[0]).length()
	for y in h:
		var row := str(rows[y])
		for x in w:
			var c := Vector2i(x, y)
			match row[x]:
				"#":
					walls[c] = true
				"S":
					start = c
				"E":
					exit = c
				"C":
					cheese.append(c)
				"g":
					goodies.append(c)
	for y0 in level.get("yarn", []):
		var track: Array[Vector2i] = []
		for c in y0["track"]:
			track.append(Vector2i(int(c[0]), int(c[1])))
		yarn.append({"track": track, "offset": int(y0.get("offset", 0))})
	for p in level.get("pounce", []):
		pounce.append({"cell": Vector2i(int(p["cell"][0]), int(p["cell"][1])), "up": int(p["up"]), "down": int(p["down"]), "offset": int(p.get("offset", 0))})
	s = state
	repair()


# ---- the grid ----------------------------------------------------------------------------------

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func open(c: Vector2i) -> bool:
	return inside(c) and not walls.has(c)


func adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1


func dead_end(c: Vector2i) -> bool:
	var n := 0
	for d in DIRS.values():
		if open(c + d):
			n += 1
	return n <= 1


# ---- hazards -----------------------------------------------------------------------------------

func yarn_at(i: int, t: int) -> Vector2i:
	var track: Array = yarn[i]["track"]
	var n := track.size()
	if n < 2:
		return track[0]
	var p := 2 * (n - 1)
	var k := posmod(t + int(yarn[i]["offset"]), p)
	if k >= n:
		k = p - k
	return track[k]


func pounce_up(i: int, t: int) -> bool:
	var p: Dictionary = pounce[i]
	return posmod(t + int(p["offset"]), int(p["up"]) + int(p["down"])) < int(p["up"])


## Is the mouse caught stepping from a to b, as time goes from t to t + 1?
func caught(a: Vector2i, b: Vector2i, t: int) -> bool:
	for i in yarn.size():
		if yarn_at(i, t + 1) == b or (yarn_at(i, t) == b and yarn_at(i, t + 1) == a):
			return true
	for i in pounce.size():
		if pounce[i]["cell"] == b and pounce_up(i, t + 1):
			return true
	return false


func period() -> int:
	var l := 1
	for y0 in yarn:
		var n: int = (y0["track"] as Array).size()
		if n >= 2:
			l = _lcm(l, 2 * (n - 1))
	for p in pounce:
		l = _lcm(l, int(p["up"]) + int(p["down"]))
	return l


static func _lcm(a: int, b: int) -> int:
	var x := a
	var y := b
	while y != 0:
		var r := x % y
		x = y
		y = r
	return a / x * b


# ---- the attempt -------------------------------------------------------------------------------

func pos() -> Vector2i:
	return _v(s["pos"])


func steps() -> int:
	return int(s["steps"])


func path() -> Array:
	return s["path"]


func path_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in path():
		out.append(_v(c))
	return out


func head() -> Vector2i:
	return _v(path()[path().size() - 1]) if not path().is_empty() else pos()


func cheese_got() -> Array:
	return s["cheese"]


func has_cheese(i: int) -> bool:
	return cheese_got().has(i)


func all_cheese() -> bool:
	return cheese_got().size() >= cheese.size()


func won() -> bool:
	return bool(s["won"])


static func _v(c: Variant) -> Vector2i:
	return Vector2i(int(c[0]), int(c[1]))


static func _a(c: Vector2i) -> Array:
	return [c.x, c.y]


# ---- drawing -----------------------------------------------------------------------------------

## A finger goes down on a cell. Drawing continues from the end of the line (or the mouse) when the touch is on
## it or right next to it. A touch on the mouse itself starts a new line. Returns true if drawing can go on.
func begin_at(c: Vector2i) -> bool:
	if won():
		return false
	if c == pos() and not path().is_empty():
		path().clear()
		events.append({"type": "redraw"})
		return true
	return c == head() or adjacent(c, head())


## The finger is over cell `c`: the line follows it there, cell by cell along open paths. It stops at a hedge
## (never through one) and never moves diagonally. Going back over the line rubs it out; crossing it trims
## the loop. Returns how many cells changed.
func draw_to(c: Vector2i) -> int:
	if won():
		return 0
	var changed := 0
	var guard := 0
	while head() != c and guard < w * h:
		guard += 1
		var hd := head()
		var d := c - hd
		# step along the longer way first; if a hedge is there, try the other way; else stop
		var tries: Array[Vector2i] = []
		if absi(d.x) >= absi(d.y):
			tries = [Vector2i(signi(d.x), 0), Vector2i(0, signi(d.y))]
		else:
			tries = [Vector2i(0, signi(d.y)), Vector2i(signi(d.x), 0)]
		var moved := false
		for step in tries:
			if step == Vector2i.ZERO:
				continue
			var nxt := hd + step
			if not open(nxt):
				continue
			_step_line(nxt)
			changed += 1
			moved = true
			break
		if not moved:
			if changed == 0 and open(c) == false:
				events.append({"type": "hedge"})
			break
	return changed


func _step_line(nxt: Vector2i) -> void:
	var cells := path_cells()
	var prev := cells[cells.size() - 2] if cells.size() >= 2 else pos()
	if not cells.is_empty() and nxt == prev:
		path().pop_back()
		return
	if nxt == pos():
		path().clear()
		return
	var at := cells.find(nxt)
	if at >= 0:
		path().resize(at + 1)
		return
	path().append(_a(nxt))


## Clears the line (the Retry button also sends the mouse home; see restart()).
func clear_line() -> void:
	path().clear()


# ---- walking -----------------------------------------------------------------------------------

## The mouse takes the next step along the line. Returns what happened:
## "" (nothing to do), "step", "caught", "won".
func walk() -> String:
	if won() or path().is_empty():
		return ""
	var a := pos()
	var b := _v(path()[0])
	if not adjacent(a, b) or not open(b):
		# can't happen with a line drawn by draw_to; a damaged save is cleared instead
		path().clear()
		return ""
	var t := steps()
	if caught(a, b, t):
		events.append({"type": "caught", "at": b})
		restart()
		return "caught"
	path().pop_front()
	s["pos"] = _a(b)
	s["steps"] = t + 1
	(s["trail"] as Array).append(_a(b))
	var ci := cheese.find(b)
	if ci >= 0 and not has_cheese(ci):
		cheese_got().append(ci)
		events.append({"type": "cheese", "index": ci})
	var gi := goodies.find(b)
	if gi >= 0:
		events.append({"type": "goodie", "index": gi})
	if b == exit:
		if all_cheese():
			s["won"] = true
			path().clear()
			events.append({"type": "won"})
			return "won"
		events.append({"type": "need_cheese"})
	return "step"


## Back to the start: the line, the cheese and the clock go back. (Strawberries are kept by the burrow.)
func restart() -> void:
	s["pos"] = _a(start)
	s["steps"] = 0
	path().clear()
	cheese_got().clear()
	(s["trail"] as Array).clear()
	s["won"] = false


# ---- solving (T03) -----------------------------------------------------------------------------

## The shortest route (a string of U/D/L/R) from the start to the mouse hole with every cheese - and every
## strawberry when `with_goodies` - or "" if there is none. `natural`: no turning back on the spot except at a
## dead end or where something was just picked up (how a child draws).
func solve(with_goodies: bool = false, natural: bool = true) -> String:
	var targets: Array[Vector2i] = cheese.duplicate()
	if with_goodies:
		targets.append_array(goodies)
	var full := (1 << targets.size()) - 1
	var l := period()
	var back := {"U": "D", "D": "U", "L": "R", "R": "L"}
	var start_key := [start, 0, 0, ""]
	var prev := {str(start_key): null}
	var queue: Array = [start_key]
	var head_i := 0
	while head_i < queue.size():
		var st: Array = queue[head_i]
		head_i += 1
		var p: Vector2i = st[0]
		if p == exit and int(st[2]) == full:
			var out := ""
			var k: Variant = str(st)
			while prev[k] != null:
				out = str(prev[k][1]) + out
				k = prev[k][0]
			return out
		for mv in DIRS:
			var b: Vector2i = p + DIRS[mv]
			if not open(b):
				continue
			if natural and str(st[3]) != "" and mv == back[str(st[3])] and not dead_end(p) and not targets.has(p):
				continue
			if caught(p, b, int(st[1])):
				continue
			var m2 := int(st[2])
			var ti := targets.find(b)
			if ti >= 0:
				m2 |= 1 << ti
			var ns := [b, (int(st[1]) + 1) % l, m2, mv]
			var key := str(ns)
			if not prev.has(key):
				prev[key] = [str(st), mv]
				queue.append(ns)
	return ""


## Plays a move string from the start, through the real rules; returns the result of the last step.
func play(moves: String) -> String:
	restart()
	var last := ""
	for ch in moves:
		var nxt: Vector2i = pos() + DIRS[ch]
		path().clear()
		path().append(_a(nxt))
		last = walk()
		if last in ["caught", "won"]:
			return last
	return last


# ---- repair ------------------------------------------------------------------------------------

func repair() -> void:
	if typeof(s.get("pos")) != TYPE_ARRAY or (s["pos"] as Array).size() != 2 or not open(_v(s["pos"])):
		s["pos"] = _a(start)
		s["steps"] = 0
		s["path"] = []
		s["cheese"] = []
	if not (typeof(s.get("steps")) in [TYPE_INT, TYPE_FLOAT]) or not is_finite(float(s["steps"])) or int(s["steps"]) < 0:
		s["steps"] = 0
	s["steps"] = int(s["steps"])
	for key in ["path", "cheese", "trail"]:
		if typeof(s.get(key)) != TYPE_ARRAY:
			s[key] = []
	# the line must be a chain of open cells, each next to the one before, starting next to the mouse
	var clean: Array = []
	var prev := pos()
	for c in s["path"]:
		if typeof(c) != TYPE_ARRAY or (c as Array).size() != 2:
			break
		var v := _v(c)
		if not open(v) or not adjacent(prev, v):
			break
		clean.append(_a(v))
		prev = v
	(s["path"] as Array).assign(clean)
	var got: Array = []
	for i in s["cheese"]:
		if typeof(i) in [TYPE_INT, TYPE_FLOAT] and int(i) >= 0 and int(i) < cheese.size() and not got.has(int(i)):
			got.append(int(i))
	(s["cheese"] as Array).assign(got)
	var trail: Array = []
	for c in s["trail"]:
		if typeof(c) == TYPE_ARRAY and (c as Array).size() == 2 and open(_v(c)):
			trail.append(_a(_v(c)))
	(s["trail"] as Array).assign(trail.slice(maxi(0, trail.size() - 200)))
	s["won"] = bool(s.get("won", false)) and pos() == exit and all_cheese()
