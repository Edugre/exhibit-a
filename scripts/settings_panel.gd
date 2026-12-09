class_name SettingsPanel
extends VBoxContainer
## The settings, in sections: Display, Sound, Controls and Help. Built in code, like the other bits of HUD;
## the Esc menu and the main menu's Settings window both hold one. Every change takes effect at once and
## is saved (GameSettings, and the graphics level in scripts/exterior_quality.gd).

const LABEL_WIDTH := 170.0
const CONTROL_WIDTH := 220.0
const INK := Color(0.96, 0.92, 0.84)
const GOLD := Color(0.94, 0.8, 0.52)
const DIM := Color(0.78, 0.74, 0.66)

var _graphics_option: OptionButton
var _fullscreen: CheckButton
var _fov: HSlider
var _volume: HSlider
var _ambience: HSlider
var _effects: HSlider
var _sensitivity: HSlider
var _invert_y: CheckButton
var _hints: CheckButton


func _ready() -> void:
	add_theme_constant_override("separation", 6)

	_section("Display")
	_graphics_option = OptionButton.new()
	for item in ["Auto", "Low", "Medium", "High"]:
		_graphics_option.add_item(item)
	_graphics_option.tooltip_text = "Auto picks for this computer and steps down if the game runs slowly. Low is for weak laptops."
	_graphics_option.item_selected.connect(func(index: int) -> void:
		var graphics := _graphics()
		if graphics:
			graphics.choose(index - 1))  # Auto is -1, so the list runs Auto, Low, Medium, High
	_row("Graphics", _graphics_option)
	_fullscreen = _check(func(on: bool) -> void: GameSettings.set_value("fullscreen", on))
	_row("Fullscreen", _fullscreen)
	_fov = _slider(GameSettings.FOV_MIN, GameSettings.FOV_MAX, 1.0, "fov", func(value: float) -> String: return "%d°" % roundi(value))
	_row("Field of view", _fov.get_parent())

	_section("Sound")
	var percent := func(value: float) -> String: return "%d%%" % roundi(value * 100.0)
	_volume = _slider(0.0, 1.0, 0.01, "volume", percent)
	_row("Master volume", _volume.get_parent())
	_ambience = _slider(0.0, 1.0, 0.01, "ambience_volume", percent)
	_ambience.tooltip_text = "Background sound: the rooms' hum, the city, fountains, rain and wind."
	_row("Ambience", _ambience.get_parent())
	_effects = _slider(0.0, 1.0, 0.01, "effects_volume", percent)
	_effects.tooltip_text = "What happens in the heist: loot, thrown things, the jammer, lasers, the staff's bell, the alarm."
	_row("Effects", _effects.get_parent())

	_section("Controls")
	_sensitivity = _slider(GameSettings.SENSITIVITY_MIN, GameSettings.SENSITIVITY_MAX, 0.05, "sensitivity", func(value: float) -> String: return "%.2f×" % value)
	_row("Mouse sensitivity", _sensitivity.get_parent())
	_invert_y = _check(func(on: bool) -> void: GameSettings.set_value("invert_y", on))
	_row("Invert mouse Y", _invert_y)

	_section("Help")
	_hints = _check(func(on: bool) -> void: GameSettings.set_value("hint_bubbles", on))
	_hints.tooltip_text = "The round bubbles over useful items. Aim at one to read what the item does."
	_row("Hint bubbles", _hints)

	refresh()


## Shows the current values, without saving anything (they may have changed in the other menu).
func refresh() -> void:
	var graphics := _graphics()
	_graphics_option.select((graphics.choice + 1) if graphics else 0)
	_graphics_option.disabled = graphics == null
	_fullscreen.set_pressed_no_signal(GameSettings.fullscreen())
	_fov.set_value_no_signal(GameSettings.fov())
	_volume.set_value_no_signal(GameSettings.volume())
	_ambience.set_value_no_signal(GameSettings.ambience_volume())
	_effects.set_value_no_signal(GameSettings.effects_volume())
	_sensitivity.set_value_no_signal(GameSettings.sensitivity())
	_invert_y.set_pressed_no_signal(GameSettings.invert_y())
	_hints.set_pressed_no_signal(GameSettings.hint_bubbles())
	for slider: HSlider in [_fov, _volume, _ambience, _effects, _sensitivity]:
		_show_value(slider)


func _graphics() -> Node:
	return get_tree().get_first_node_in_group("graphics_quality") if is_inside_tree() else null


func _section(title: String) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", GOLD)
	if get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 4.0
		add_child(gap)
	add_child(label)


func _row(title: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = LABEL_WIDTH
	label.add_theme_color_override("font_color", INK)
	row.add_child(label)
	control.custom_minimum_size.x = CONTROL_WIDTH
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	add_child(row)


func _check(on_toggled: Callable) -> CheckButton:
	var check := CheckButton.new()
	check.toggled.connect(on_toggled)
	return check


## A slider with its value written beside it, saved to GameSettings under `key` as it moves.
func _slider(low: float, high: float, step: float, key: String, show: Callable) -> HSlider:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(slider)
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 52.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_color_override("font_color", DIM)
	box.add_child(value_label)
	slider.set_meta("show", show)
	slider.set_meta("value_label", value_label)
	slider.value_changed.connect(func(value: float) -> void:
		GameSettings.set_value(key, value)
		_show_value(slider))
	return slider


func _show_value(slider: HSlider) -> void:
	var show: Callable = slider.get_meta("show")
	(slider.get_meta("value_label") as Label).text = show.call(slider.value)
