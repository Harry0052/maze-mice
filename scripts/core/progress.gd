class_name Progress
extends RefCounted
## SaveV1 (kid-safe: nothing personal, nothing typed): mazes done, strawberries
## found, mice rescued, the burrow's colours, and the maze attempt in progress.

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	# empty on purpose: the save store keeps an empty-default dictionary whole, and Burrow.repair()
	# checks every field of it (a listed key here would make the store drop every unlisted one)
	"burrow": {},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("burrow")) != TYPE_DICTIONARY:
		d["burrow"] = {}
	var b := Burrow.new(GameData.db(), d["burrow"])
	if typeof(d.get("completed_level_ids")) == TYPE_ARRAY:
		for id in b.s["done"]:
			if not (d["completed_level_ids"] as Array).has(str(id)):
				(d["completed_level_ids"] as Array).append(str(id))


static func burrow(d: Dictionary) -> Burrow:
	return Burrow.new(GameData.db(), d["burrow"])
