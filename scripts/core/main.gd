extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.
## A children's game: settings sit behind the grown-ups gate, there are no
## links, ads or purchases, every sound can be switched off at once, and the
## game is played with pictures - nothing needs to be read (blueprint T06).

const HOW_TO_PLAY := "For grown-ups: Maze Mice is a calm maze game for young children.\n\nPut a finger on the mouse and draw a line along the paths to the cheese and then to the mouse hole. Lift the finger and the mouse follows the line like a little train. The line can't go through hedges. Lifting the finger never rubs the line out; going back over it does.\n\nYarn balls and pounce toys move one step each time the mouse does - while drawing, faint copies show where they will be when the mouse gets to the end of the line. Bumping into one sends the mouse gently back to the start, with nothing lost: strawberries found are kept for good.\n\nEvery maze finished opens the next; strawberries are optional stars that unlock furnishings for the mice's burrow. At the end of each garden a lost mouse is rescued.\n\nThe game works offline, shows no ads, has no purchases, no chat, no links and collects nothing. Settings are behind this grown-ups question."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/Baloo2-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 700), UI.weight(body, 800), UI.weight(display, 800), 22.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	Save.settings_changed.connect(_on_setting)
	apply_mute()
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"map": load("res://scenes/map.tscn"),
			"maze": load("res://scenes/maze.tscn"),
			"burrow": load("res://scenes/burrow.tscn"),
		},
		"first": "home",
		"bg": Pal.PAPER,
		"gate_settings": true,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"extra_toggles": [{"label": "All sound off", "key": "mute_all", "icon": "sound_on"}],
		"version": "Maze Mice %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Maze Mice\nGame design, mazes, code, art and sound are original to this project.\n\nFonts: Nunito and Baloo 2, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("For grown-ups", HOW_TO_PLAY))


## The pause menu, all pictures: play on, start the maze again, settings (behind the gate), home.
static func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 360.0)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	m.add_action("Start again", "secondary", func() -> void:
		m.close("restart")
		App.resume()
		if App.current != null and App.current.has_method("restart"):
			App.current.call("restart"), "retry")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Map", "ghost", func() -> void:
		m.close("home")
		App.resume()
		if App.current != null and App.current.has_method("leave_to_map"):
			App.current.call("leave_to_map")
		else:
			App.go("map"), "map")
	return m


func _on_setting(key: String) -> void:
	if key == "mute_all":
		apply_mute()


## "All sound off" silences everything at once: music, sounds, every bus.
static func apply_mute() -> void:
	AudioServer.set_bus_mute(0, bool(Save.setting("mute_all", false)))
