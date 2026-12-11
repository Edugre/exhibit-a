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
const HIDDEN_STATUS := "Hidden in the closet: guards can't see you"
## Physics runs 60 times a second, far less often than a fast screen draws, so the camera and a
## teammate's model are drawn between steps. Only what's seen moves; the body and its sync don't change.
const GLIDE_SPEED := 22.0
const SNAP_DISTANCE := 3.0
## The first-person view drops this far while sneaking (HW5: P5 asked for a crouch), eased in and out.
const CROUCH_VIEW_DROP := 0.45
const CROUCH_VIEW_SPEED := 4.0
## Holding right click narrows the view to this share of the player's field of view, to read plaques and look
## at things up close (HW5: P5 asked for it). The mouse slows by the same share, so aiming stays steady.
const ZOOM_FOV_SCALE := 0.4
const ZOOM_SPEED := 10.0
## How far up or down the view can tilt. Kept as a number and clamped before it's applied: clamping the
## head's rotation after turning it let a fast flick past straight up flip the view over (HW5: P7).
const PITCH_LIMIT := deg_to_rad(89.0)
## Small things are hard to hit exactly with the centre of the screen (HW5: P6, P7). When the aim ray
## misses, the nearest interactable within this angle of the aim, and within the ray's reach, counts as
## aimed at, if nothing solid stands between it and the camera.
const AIM_ASSIST_ANGLE := deg_to_rad(6.0)

## Accent colour, picked by the host and set before this node enters the tree.
var variant: int = 0

## Which hotbar slot is in hand (0 to Carryable.SLOTS - 1). This player's own choice, synced like their
## movement; what's in each slot is the host's (see Hotbar).
@export var selected_slot := 0
## Holding the sneak key. This player's own body, synced like their movement, so the partner sees them crouch.
@export var sneaking := false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var interact_prompt: Label = $PromptLayer/InteractPrompt
@onready var model: Node3D = $Model
@onready var hotbar: Hotbar = $Hotbar

var current_interactable: Node = null
var holding: bool = false
## Authority only: a hold-to-use thing (one with release_hold(), like the GridPanel) this player is keeping
## E held on. Let go of E, or look away from it, and the host is told to stop counting the hold.
var _held_target: Node = null
var _view_from: Vector3
var _view_to: Vector3
var _head_offset: Vector3
var _model_at: Vector3
var _model_offset: Vector3
var _crouch_view := 0.0  # authority only: how far the view has dropped, 0 to CROUCH_VIEW_DROP
var _zoom := 1.0  # authority only: the share of the field of view shown, 1 (none) to ZOOM_FOV_SCALE
var _pitch := 0.0  # authority only: the view's tilt, -PITCH_LIMIT to PITCH_LIMIT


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
		var turn := MOUSE_SENSITIVITY * GameSettings.sensitivity() * _zoom  # the player's own choice, from the settings
		rotate_y(-event.relative.x * turn)
		_pitch = clampf(_pitch - event.relative.y * turn * (-1.0 if GameSettings.invert_y() else 1.0),
			-PITCH_LIMIT, PITCH_LIMIT)
		head.rotation.x = _pitch
	elif event.is_action_pressed("interact") and _pause_menu_open():
		return  # E does nothing behind the pause menu
	elif event.is_action_pressed("interact") and holding:
		get_tree().get_first_node_in_group("artifact").request_drop()
	elif event.is_action_pressed("interact") and current_interactable != null:
		_request_interact.rpc_id(1, current_interactable.get_path())
		if current_interactable.has_method("release_hold"):
			_held_target = current_interactable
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

	# You only vanish from your own view while you're looking out through this body. In a closet you're
	# out of everyone's sight (HidingSpot), so the partner doesn't see a body poking through the doors.
	# During the getaway the thieves are in the van (HW #4's "model glitch during the escape": the getaway
	# camera showed your own first-person body, and the bay's floor goes when the van drives off).
	var hiding := is_hiding() or GameState.phase == GameState.Phase.WON
	if is_multiplayer_authority():
		model.visible = not camera.current and not hiding
		var zooming := Input.is_action_pressed("zoom") and _heist_is_open() and not _pause_menu_open()
		_zoom = move_toward(_zoom, ZOOM_FOV_SCALE if zooming else 1.0, ZOOM_SPEED * delta)
		camera.fov = GameSettings.fov() * _zoom  # follows the settings slider at once
	else:
		model.visible = not hiding

	# The host owns who holds the artifact; every peer just shows it.
	holding = GameState.artifact_state == GameState.ArtifactState.CARRIED and GameState.artifact_holder == name.to_int()
	if holding != model.carrying:
		model.carrying = holding

	# Every peer can see for itself who's on a plinth, so being a statue needs no network traffic.
	model.statue = not holding and not _hand_full() and _is_on_plinth()
	model.crouching = sneaking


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
		_crouch_view = move_toward(_crouch_view, CROUCH_VIEW_DROP if sneaking else 0.0, CROUCH_VIEW_SPEED * delta)
		head.global_position = between + global_basis * (_head_offset - Vector3(0.0, _crouch_view, 0.0))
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

	# You stop where you are behind the menu, and stand still in a closet (E gets you out).
	var hidden := is_hiding()
	var free_to_move := _heist_is_open() and not _pause_menu_open() and not hidden
	if hidden:
		_show_hidden_status()
	if free_to_move and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	sneaking = free_to_move and Input.is_action_pressed("sneak")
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
	if new_target == null:
		new_target = _nearly_aimed_at()

	if new_target != current_interactable:
		_set_aimed(current_interactable, false)
		_set_aimed(new_target, true)
	current_interactable = new_target
	_check_held_target()
	var pry := not holding and current_interactable == null and hotbar.pry_target() != null
	var locked := "" if holding or current_interactable != null or pry else hotbar.locked_case_text()
	interact_prompt.visible = holding or current_interactable != null or pry or not locked.is_empty()
	interact_prompt.text = DROP_PROMPT if holding else INTERACT_PROMPT
	if not holding and current_interactable != null and current_interactable.has_method("prompt"):
		interact_prompt.text = current_interactable.prompt()
	if pry:
		interact_prompt.text = Hotbar.PRY_TEXT
	if not locked.is_empty():
		interact_prompt.text = locked
	if not holding and current_interactable is Carryable and hotbar.is_full():
		interact_prompt.text = Hotbar.FULL_TEXT
		
## The interactable closest to the aim, within AIM_ASSIST_ANGLE of it and the aim ray's reach, with a clear
## line from the camera to it. Null if there's none. A thing behind glass or a wall stays out of reach.
func _nearly_aimed_at() -> Node:
	var from := camera.global_position
	var aim := -camera.global_basis.z
	var reach := interact_ray.target_position.length()
	var best: Node3D = null
	var best_angle := AIM_ASSIST_ANGLE
	for node: Node in get_tree().get_nodes_in_group("interactable"):
		var thing := node as Node3D
		if thing == null or not thing.is_visible_in_tree():
			continue
		var to := thing.global_position - from
		var distance := to.length()
		if distance > reach or distance < 0.05:
			continue
		var angle := aim.angle_to(to)
		if angle < best_angle:
			best = thing
			best_angle = angle
	if best == null:
		return null
	var query := PhysicsRayQueryParameters3D.create(from, best.global_position, interact_ray.collision_mask,
		[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit["collider"] != best:
		return null
	return best


## In a closet your own screen says so: being hidden isn't shown only by the view through the slats.
func _show_hidden_status() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_status(HIDDEN_STATUS)


## Things that answer being looked at (loot's rim) are told, on this peer only.
func _set_aimed(target: Node, on: bool) -> void:
	if target != null and is_instance_valid(target) and target.has_method("set_aimed"):
		target.set_aimed(on)


## Ends a hold once E is up, the aim has left the thing, or the thing is gone (a restart rebuilds the rooms).
func _check_held_target() -> void:
	if _held_target == null:
		return
	if not is_instance_valid(_held_target):
		_held_target = null
		return
	if _held_target == current_interactable and Input.is_action_pressed("interact") and not _pause_menu_open():
		return
	_request_release.rpc_id(1, _held_target.get_path())
	_held_target = null


@rpc("any_peer", "call_local", "reliable")
func _request_release(target_path: NodePath) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != name.to_int():
		return
	var target := get_node_or_null(target_path)
	if target != null and target.has_method("release_hold"):
		target.release_hold(sender_id)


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

## In a HidingSpot closet right now. Every peer can tell: the closet's occupant is synced.
func is_hiding() -> bool:
	return HidingSpot.is_peer_hidden(get_tree(), name.to_int())


## Host → owner: step into or out of a closet (HidingSpot). Like teleport, but the hotbar is left alone and
## the body turns to face out of the door.
@rpc("any_peer", "call_local", "reliable")
func move_to(to: Vector3, facing: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return  # only the host moves players
	global_position = to
	velocity = Vector3.ZERO
	rotation.y = facing
	reset_view_smoothing()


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
	_pitch = 0.0
	head.rotation.x = 0.0
	selected_slot = 0  # a new run starts with an empty hotbar and the first slot picked
