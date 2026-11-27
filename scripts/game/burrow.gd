class_name Burrow
extends RefCounted
## The player's progress: which mazes are done (the next one opens - stars
## never gate progress), the strawberries found in each (kept forever, even
## if the mouse is caught afterwards: T05), the mice rescued, the burrow's
## furnishings and their colours, which mouse runs the mazes, and the maze
## attempt in progress (so a maze carries on after the app is closed).
## `s` is the "burrow" dictionary inside the save, edited in place.

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()


# ---- content -----------------------------------------------------------------------------------

func levels() -> Array:
	return db["mazes"]["levels"]


func level(id: String) -> Dictionary:
	for lv in levels():
		if str(lv["id"]) == id:
			return lv
	return {}


func level_index(id: String) -> int:
	for i in levels().size():
		if str(levels()[i]["id"]) == id:
			return i
	return -1


func worlds() -> Array:
	return db["world"]["worlds"]


func world(n: int) -> Dictionary:
	for wd in worlds():
		if int(wd["id"]) == n:
			return wd
	return {}


func world_levels(n: int) -> Array:
	return levels().filter(func(lv: Dictionary) -> bool: return int(lv["world"]) == n)


func mice() -> Array:
	return db["world"]["mice"]


func mouse(id: String) -> Dictionary:
	for m in mice():
		if str(m["id"]) == id:
			return m
	return {}


func furniture() -> Array:
	return db["world"]["furniture"]


# ---- progress ----------------------------------------------------------------------------------

func done(id: String) -> bool:
	var v: Variant = s["done"].get(id, false)
	return v is bool and bool(v)


## The first maze is always open; each other opens when the one before it is done.
func unlocked(id: String) -> bool:
	var i := level_index(id)
	if i < 0:
		return false
	return i == 0 or done(str(levels()[i - 1]["id"]))


## The first maze not yet done (or the last one), for CONTINUE and PLAY.
func next_level() -> String:
	for lv in levels():
		if not done(str(lv["id"])):
			return str(lv["id"])
	return str(levels()[levels().size() - 1]["id"])


func berries(id: String) -> Array:
	return s["berries"].get(id, [])


func has_berry(id: String, i: int) -> bool:
	return berries(id).has(i)


func stars(id: String) -> int:
	return (1 if done(id) else 0) + berries(id).size()


func total_stars() -> int:
	var n := 0
	for lv in levels():
		n += stars(str(lv["id"]))
	return n


func max_stars() -> int:
	return levels().size() * 3


## A strawberry found: kept for good, at once. Returns true if it is new.
func berry(id: String, i: int) -> bool:
	if level(id).is_empty() or i < 0 or i > 1 or has_berry(id, i):
		return false
	if not s["berries"].has(id):
		s["berries"][id] = []
	(s["berries"][id] as Array).append(i)
	events.append({"type": "berry", "level": id, "index": i})
	_check_furniture()
	return true


## A maze finished. Returns {"first": bool, "rescued": mouse id or "", "furniture": [ids newly unlocked]}.
func finish(id: String) -> Dictionary:
	var out := {"first": false, "rescued": "", "furniture": []}
	if level(id).is_empty() or done(id):
		return out
	var before := open_furniture()
	s["done"][id] = true
	out["first"] = true
	for m in mice():
		if str(m["rescued_by"]) == id and not rescued(str(m["id"])):
			(s["mice"] as Array).append(str(m["id"]))
			out["rescued"] = str(m["id"])
			events.append({"type": "rescued", "mouse": str(m["id"])})
	var after := open_furniture()
	for f in after:
		if not before.has(f):
			(out["furniture"] as Array).append(f)
	return out


func rescued(mouse_id: String) -> bool:
	return mouse_id == "nib" or (s["mice"] as Array).has(mouse_id)


func open_mice() -> Array:
	return mice().filter(func(m: Dictionary) -> bool: return rescued(str(m["id"])))


func runner() -> String:
	return str(s["runner"])


func set_runner(id: String) -> bool:
	if not rescued(id):
		return false
	s["runner"] = id
	return true


func furniture_open(fid: String) -> bool:
	for f in furniture():
		if str(f["id"]) == fid:
			return total_stars() >= int(f["stars"])
	return false


func open_furniture() -> Array:
	var out: Array = []
	for f in furniture():
		if furniture_open(str(f["id"])):
			out.append(str(f["id"]))
	return out


func _check_furniture() -> void:
	for fid in open_furniture():
		if not s["colors"].has(fid):
			s["colors"][fid] = 0
			events.append({"type": "furniture", "id": fid})


func color_of(fid: String) -> int:
	return int(s["colors"].get(fid, 0))


## Tapping a furnishing in the burrow tries its next colour.
func next_color(fid: String) -> int:
	if not furniture_open(fid):
		return -1
	for f in furniture():
		if str(f["id"]) == fid:
			s["colors"][fid] = (color_of(fid) + 1) % (f["colors"] as Array).size()
	return color_of(fid)


# ---- the attempt in progress -------------------------------------------------------------------

func attempt_level() -> String:
	return str(s["attempt"].get("level", ""))


## The saved attempt for a maze (a fresh one if the saved attempt is for another maze).
func attempt(id: String) -> Dictionary:
	if attempt_level() != id:
		(s["attempt"] as Dictionary).clear()
		s["attempt"]["level"] = id
	return s["attempt"]


func end_attempt() -> void:
	(s["attempt"] as Dictionary).clear()


func sim(id: String) -> MazeSim:
	return MazeSim.new(level(id), attempt(id))


# ---- repair ------------------------------------------------------------------------------------

func repair() -> void:
	for key in ["done", "berries", "colors", "attempt"]:
		if typeof(s.get(key)) != TYPE_DICTIONARY:
			s[key] = {}
	if typeof(s.get("mice")) != TYPE_ARRAY:
		s["mice"] = []
	for id in (s["done"] as Dictionary).keys():
		var v: Variant = s["done"][id]
		if level(str(id)).is_empty() or typeof(v) != TYPE_BOOL or not bool(v):
			s["done"].erase(id)
	for id in (s["berries"] as Dictionary).keys():
		var v: Variant = s["berries"][id]
		if level(str(id)).is_empty() or typeof(v) != TYPE_ARRAY:
			s["berries"].erase(id)
			continue
		var clean: Array = []
		for i in v:
			if typeof(i) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(i)) and int(i) in [0, 1] and not clean.has(int(i)):
				clean.append(int(i))
		(s["berries"][id] as Array).assign(clean)
	var ms: Array = []
	for m in s["mice"]:
		var mid := str(m)
		# a mouse is rescued only by finishing its maze
		if not mouse(mid).is_empty() and mid != "nib" and done(str(mouse(mid)["rescued_by"])) and not ms.has(mid):
			ms.append(mid)
	# and finishing that maze always rescues it
	for m in mice():
		if str(m["rescued_by"]) != "" and done(str(m["rescued_by"])) and not ms.has(str(m["id"])):
			ms.append(str(m["id"]))
	(s["mice"] as Array).assign(ms)
	if not rescued(str(s.get("runner", ""))):
		s["runner"] = "nib"
	for fid in (s["colors"] as Dictionary).keys():
		var f := furniture().filter(func(x: Dictionary) -> bool: return str(x["id"]) == str(fid))
		var v: Variant = s["colors"][fid]
		if f.is_empty() or not (typeof(v) in [TYPE_INT, TYPE_FLOAT]) or not is_finite(float(v)):
			s["colors"].erase(fid)
		else:
			s["colors"][fid] = posmod(int(v), (f[0]["colors"] as Array).size())
	_check_furniture()
	events.clear()
	var a: Dictionary = s["attempt"]
	if not a.is_empty():
		var lid := str(a.get("level", ""))
		if level(lid).is_empty() or not unlocked(lid):
			a.clear()
		else:
			MazeSim.new(level(lid), a)    # repairs the attempt in place
