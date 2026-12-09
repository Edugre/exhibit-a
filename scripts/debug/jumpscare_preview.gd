extends Node
## Preview for the librarian's jumpscare (scripts/jumpscare.gd), before it's hooked into a catch.
## Run this scene on its own: it plays once after a moment, then Space or a click plays it again.

const FIRST_DELAY := 1.0

@onready var jumpscare: Jumpscare = $Jumpscare
@onready var prompt: Label = $Prompt


func _ready() -> void:
	jumpscare.finished.connect(func() -> void: prompt.visible = true)
	prompt.visible = false
	await get_tree().create_timer(FIRST_DELAY).timeout
	jumpscare.play()


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE) \
			or (event is InputEventMouseButton and event.pressed)
	if pressed and not jumpscare.is_playing():
		prompt.visible = false
		jumpscare.play()
