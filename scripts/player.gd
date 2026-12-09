extends CharacterBody3D
## First-person player. Each peer controls only its own player;
## the MultiplayerSynchronizer sends position/rotation to the other peer.

const WALK_SPEED := 5.0
const SNEAK_SPEED := 2.5
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.002
const INTERACT_RANGE := 4.0
const INTERACT_PROMPT := "Press E to interact"
const DROP_PROMPT := "Press E to drop"
## Physics runs 60 times a second, far less often than a fast screen draws, so the camera and a
## teammate's model are drawn between steps. Only what's seen moves; the body and its sync don't change.
const GLIDE_SPEED := 22.0
const SNAP_DISTANCE := 3.0

## Accent colour, picked by the host and set before this node enters the tree.
var variant: int = 0

## Which hotbar slot is in hand (0 to Carryable.SLOTS - 1). This player's own choice, synced like their
## movement; what's in each slot is the host's (see Hotbar).
@export var selected_slot := 0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var interact_prompt: Label = $PromptLayer/InteractPrompt
@onready var model: Node3D = $Model
@onready var hotbar: Hotbar = $Hotbar

var current_interactable: Node = null
var holding: bool = false
var _view_from: Vector3
var _view_to: Vector3
var _head_offset: Vector3
var _model_at: Vector3
var _model_offset: Vector3


func _enter_tree() -> void:
	# Must run before _ready so the synchronizer knows who owns this node.
	# The host names each player after its peer id (e.g. "1", "1593872234").
	set_multiplayer_authority(name.to_int())
	add_to_group("players")


func _ready() -> void:
	camera.current = is_multiplayer_authority()
	model.variant = variant
	model.visible = not is_multiplayer_authority()  # the first-person camera sits inside this body
	if is_multiplayer_authority():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	interact_ray.add_exception(self)
	_head_offset = head.position
	_model_offset = model.position
	reset_view_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn := MOUSE_SENSITIVITY * GameSettings.sensitivity()  # the player's own choice, from the settings
		rotate_y(-event.relative.x * turn)
		head.rotate_x(-event.relative.y * turn * (-1.0 if GameSettings.invert_y() else 1.0))
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))
	elif event.is_action_pressed("interact") and _pause_menu_open():
		return  # E does nothing behind the pause menu
	elif event.is_action_pressed("interact") and holding:
		get_tree().get_first_node_in_group("artifact").request_drop()
	elif event.is_action_pressed("interact") and current_interactable != null:
		_request_interact.rpc_id(1, current_interactable.get_path())
	elif event.is_action_pressed("ui_cancel"):
		var pause_menu := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
		if pause_menu and _heist_is_open():
			pause_menu.toggle()  # Esc opens the menu (and frees the mouse), Esc again closes it
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # Esc frees the mouse
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and _can_recapture_mouse():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED  # click to recapture


func _process(delta: float) -> void:
	_glide_between_steps(delta)

	# You only vanish from your own view while you're looking out through this body.
	if is_multiplayer_authority():
		model.visible = not camera.current
		camera.fov = GameSettings.fov()  # follows the settings slider at once

	# The host owns who holds the artifact; every peer just shows it.
	holding = GameState.artifact_state == GameState.ArtifactState.CARRIED and GameState.artifact_holder == name.to_int()
	if holding != model.carrying:
		model.carrying = holding

	# Every peer can see for itself who's on a plinth, so being a statue needs no network traffic.
	model.statue = not holding and not _hand_full() and _is_on_plinth()


## While the end card is up, the mouse belongs to its Restart button.
## The same while the pause menu is open: Resume or Esc closes it.
func _can_recapture_mouse() -> bool:
	return _heist_is_open() and not _pause_menu_open()


## The in-game Esc menu is up on this peer. Gravity still pulls and the heist goes on, but you can't move,
## jump or press E behind it.
func _pause_menu_open() -> bool:
	var pause_menu := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	return pause_menu != null and pause_menu.is_open()


## Bodies stand still once a heist is decided, so nobody wanders through the getaway shot.
func _heist_is_open() -> bool:
	return GameState.phase == GameState.Phase.LOBBY or GameState.phase == GameState.Phase.PLAYING


func _is_on_plinth() -> bool:
	for plate: PressurePlate in get_tree().get_nodes_in_group("plates"):
		if plate.overlaps_body(self):
			return true
	return _is_on_statue_spot()


func _is_on_statue_spot() -> bool:
	for spot: Area3D in get_tree().get_nodes_in_group("statue_spots"):
		if spot.overlaps_body(self):
			return true
	return false


## True while standing on one of the empty plinths outside with nothing to give them away. The guard
## takes them for one more statue. The plates indoors don't count: she knows what belongs on those.
func is_posing_as_statue() -> bool:
	return not holding and not _hand_full() and _is_on_statue_spot()


## A statue doesn't hold a marble foot, a coin or a gadget. Whatever's stowed in the hotbar doesn't show.
func _hand_full() -> bool:
	return hotbar.in_hand() != null


func _glide_between_steps(delta: float) -> void:
	if is_multiplayer_authority():
		var between := _view_from.lerp(_view_to, Engine.get_physics_interpolation_fraction())
		head.global_position = between + global_basis * _head_offset
		return
	_model_at = _model_at.lerp(global_position, 1.0 - exp(-GLIDE_SPEED * delta))
	if _model_at.distance_to(global_position) > SNAP_DISTANCE:
		_model_at = global_position
	model.global_position = _model_at + _model_offset


## Jump straight to where the body is, after a teleport.
func reset_view_smoothing() -> void:
	_view_from = global_position
	_view_to = global_position
	_model_at = global_position


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
		
	_update_interact_target()

	if not is_on_floor():
		velocity += get_gravity() * delta

	var free_to_move := _heist_is_open() and not _pause_menu_open()  # you stop where you are behind the menu
	if free_to_move and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var speed := SNEAK_SPEED if Input.is_action_pressed("sneak") else WALK_SPEED
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if free_to_move else Vector2.ZERO
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)

	move_and_slide()
	_view_from = _view_to
	_view_to = global_position
	if _view_from.distance_to(_view_to) > SNAP_DISTANCE:
		_view_from = _view_to


func _update_interact_target() -> void:
	var new_target: Node = null

	if interact_ray.is_colliding():
		var collider := interact_ray.get_collider() as Node
		if collider and collider.is_in_group("interactable"):
			new_target = collider

	current_interactable = new_target
	var pry := not holding and current_interactable == null and hotbar.pry_target() != null
	interact_prompt.visible = holding or current_interactable != null or pry
	interact_prompt.text = DROP_PROMPT if holding else INTERACT_PROMPT
	if not holding and current_interactable != null and current_interactable.has_method("prompt"):
		interact_prompt.text = current_interactable.prompt()
	if pry:
		interact_prompt.text = Hotbar.PRY_TEXT
	if not holding and current_interactable is Carryable and hotbar.is_full():
		interact_prompt.text = Hotbar.FULL_TEXT
		
@rpc("any_peer", "call_local", "reliable")
func _request_interact(target_path: NodePath) -> void:
	if not multiplayer.is_server():
		return

	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != name.to_int():
		return
	if holding:
		return  # hands full: put the book down first

	var target := get_node_or_null(target_path)
	if target == null or not target.is_in_group("interactable"):
		return
	if not target.has_method("interact"):
		return
	if global_position.distance_to(target.global_position) > INTERACT_RANGE:
		return

	target.interact(sender_id)

## Host → owner: move this player (used on restart). The owner applies it,
## and the synchronizer carries the new position to everyone.
@rpc("any_peer", "call_local", "reliable")
func teleport(to: Vector3) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return  # only the host may teleport players
	global_position = to
	reset_view_smoothing()
	velocity = Vector3.ZERO
	rotation.y = 0.0
	head.rotation.x = 0.0
	selected_slot = 0  # a new run starts with an empty hotbar and the first slot picked
