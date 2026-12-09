class_name GameSettings
extends RefCounted
## Each player's own settings: sound, screen, mouse and help. Changed in the settings panel (SettingsPanel,
## in the main menu and the Esc menu), saved on this computer, never sent over the network: none of them
## touches game state, so the two players can differ.
##
## The graphics level isn't here: scripts/exterior_quality.gd keeps and saves that one itself, since it
## also steps it down on its own when the frame rate drops.

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "settings"
const DEFAULTS := {
	"volume": 1.0,          # master volume, 0 to 1
	"ambience_volume": 1.0, # the Ambience bus: room tones, the city, weather (default_bus_layout.tres)
	"effects_volume": 1.0,  # the Effects bus: what happens in the heist, from loot to the alarm
	"fullscreen": false,
	"fov": 75.0,            # the first-person camera's vertical field of view, degrees
	"sensitivity": 1.0,     # times the player's base mouse sensitivity
	"invert_y": false,
	"hint_bubbles": true,   # ItemHint's bubbles over the items
}
const FOV_MIN := 60.0
const FOV_MAX := 100.0
const SENSITIVITY_MIN := 0.25
const SENSITIVITY_MAX := 3.0

static var _values := {}
static var _loaded := false


static func volume() -> float:
	return get_value("volume")


static func ambience_volume() -> float:
	return get_value("ambience_volume")


static func effects_volume() -> float:
	return get_value("effects_volume")


static func fullscreen() -> bool:
	return get_value("fullscreen")


static func fov() -> float:
	return get_value("fov")


static func sensitivity() -> float:
	return get_value("sensitivity")


static func invert_y() -> bool:
	return get_value("invert_y")


static func hint_bubbles() -> bool:
	return get_value("hint_bubbles")


static func get_value(key: String) -> Variant:
	_load()
	return _values.get(key, DEFAULTS[key])


## From the settings panel: takes effect at once and is saved for next time.
static func set_value(key: String, value: Variant) -> void:
	_load()
	_values[key] = value
	var saved := ConfigFile.new()
	for name: String in _values:
		saved.set_value(SECTION, name, _values[name])
	saved.save(SETTINGS_PATH)
	_apply(key)


## At start-up: the settings that act on the engine rather than being read when needed.
static func apply_all() -> void:
	_apply("volume")
	_apply("ambience_volume")
	_apply("effects_volume")
	_apply("fullscreen")


static func _apply(key: String) -> void:
	match key:
		"volume":
			_set_bus_volume(&"Master", volume())
		"ambience_volume":
			_set_bus_volume(&"Ambience", ambience_volume())
		"effects_volume":
			_set_bus_volume(&"Effects", effects_volume())
		"fullscreen":
			if DisplayServer.get_name() == "headless":
				return
			var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen() else DisplayServer.WINDOW_MODE_WINDOWED
			if DisplayServer.window_get_mode() != mode:
				DisplayServer.window_set_mode(mode)


## 0 to 1 on the slider, heard as a smooth fade; 0 is silent.
static func _set_bus_volume(bus_name: StringName, level: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return  # no such bus (default_bus_layout.tres missing): leave the sound as it is
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(level, 0.0001)))
	AudioServer.set_bus_mute(bus, level <= 0.001)


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var saved := ConfigFile.new()
	if saved.load(SETTINGS_PATH) != OK:
		return
	for key: String in DEFAULTS:
		var value: Variant = saved.get_value(SECTION, key, DEFAULTS[key])
		if typeof(value) == typeof(DEFAULTS[key]):  # a hand-edited file can't break the game
			_values[key] = value
