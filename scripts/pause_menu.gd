class_name PauseMenu
extends CanvasLayer
## The settings window (SettingsPanel), in two places:
##   - In a heist (in_game), on Esc: Resume, the settings, and Quit. The HUD adds one on every peer; the
##     player opens it. It's two-player online, so nothing actually stops: the heist, the timer and the
##     guards carry on while it's open (it says so). Your own player stands still behind it.
##   - In the main menu (not in_game), from its Settings button: the settings and Back.
## Built in code, like the other bits of HUD.

const INK := Color(0.96, 0.92, 0.84)
const GOLD := Color(0.94, 0.8, 0.52)
const DIM := Color(0.78, 0.74, 0.66)

## In a heist (the Esc menu), or over the main menu.
var in_game := true

var _settings: SettingsPanel
var _resume: Button


func _ready() -> void:
	layer = 10  # over the HUD, the hotbar, the hint bubbles and the main menu
	if in_game:
		add_to_group("pause_menu")
	visible = false

	# A dim backdrop that also takes the clicks, so a click beside the menu doesn't recapture the mouse
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.04, 0.92)
	style.border_color = Color(0.85, 0.72, 0.45, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "serif"])
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var title := Label.new()
	title.text = "Paused" if in_game else "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", serif)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", GOLD)
	column.add_child(title)
	if in_game:
		var note := Label.new()
		note.text = "The heist keeps going: the clock and the librarian don't wait."
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 13)
		note.add_theme_color_override("font_color", DIM)
		column.add_child(note)

	_settings = SettingsPanel.new()
	column.add_child(_settings)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	_resume = Button.new()
	_resume.text = "Resume" if in_game else "Back"
	_resume.custom_minimum_size.x = 120.0
	_resume.pressed.connect(close)
	buttons.add_child(_resume)
	if in_game:
		var quit := Button.new()
		quit.text = "Quit game"
		quit.custom_minimum_size.x = 120.0
		quit.pressed.connect(get_tree().quit)
		buttons.add_child(quit)

	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH


func is_open() -> bool:
	return visible


func open() -> void:
	_settings.refresh()  # they may have changed in the other menu
	visible = true
	if in_game:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	if in_game and _heist_is_open():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Over the main menu Esc closes it here; in a heist the player handles Esc.
func _unhandled_input(event: InputEvent) -> void:
	if not in_game and visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _process(_delta: float) -> void:
	if not visible or not in_game:
		return
	# Something else took the mouse back (a new heist starting), or the end card wants it: step aside,
	# leaving the mouse as it is.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not _heist_is_open():
		visible = false


func _heist_is_open() -> bool:
	return GameState.phase == GameState.Phase.LOBBY or GameState.phase == GameState.Phase.PLAYING
