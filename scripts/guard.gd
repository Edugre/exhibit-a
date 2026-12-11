class_name Guard
extends CharacterBody3D
## Museum guard. Every decision runs on the host; the MultiplayerSynchronizer
## copies position, rotation, `alerted` and `model_state` to the client.
##
## PATROL      walk the GuardWaypoints loop, pausing at each one
## INVESTIGATE walk to a point (a noise, or where a player was last seen), look around
## CHASE       a player was seen long enough: follow them; catching one ends the heist
## CAUGHT      she tackled a player; nothing more happens until the next heist

enum State { PATROL, INVESTIGATE, CHASE, CAUGHT }

const GuardModel := preload("res://scripts/guard_model.gd")

const PATROL_SPEED := 2.0
const INVESTIGATE_SPEED := 3.0
const CHASE_SPEED := 4.5          # slower than walking (5), faster than sneaking (2.5)
const TURN_SPEED := 6.0
## She moves on physics steps. Her model glides between them, so she doesn't stutter on a fast screen.
const GLIDE_SPEED := 22.0
const SNAP_DISTANCE := 3.0

# Spotting uses the beam players can see, so those numbers live with the beam.
const VIEW_DISTANCE := GuardModel.BEAM_RANGE
const VIEW_HALF_ANGLE := GuardModel.BEAM_ANGLE
# No beam shows during a chase, so she can keep track of a player beyond it.
const CHASE_VIEW_DISTANCE := 12.0
const CHASE_VIEW_HALF_ANGLE := 35.0
const DETECT_TIME := 0.6          # seconds of continuous sight before a chase starts
const LOSE_SIGHT_TIME := 2.0      # seconds out of sight before the guard gives up
## Seconds she keeps coming after the one she's chasing steps into a closet (HidingSpot). Get to them in that
## time and she saw which door it was, and pulls them out; after it she searches where she last saw them.
const HIDDEN_GIVE_UP := 0.6
const CATCH_DISTANCE := 1.2
const CATCH_HEIGHT := 2.0         # she can pull someone down off a crate, not off a terrace
## A player can squeeze into a gap she can't walk into (between a desk and a wall, behind crates): her
## navmesh keeps 0.5 m off everything, their body only needs to fit. If she's got as close as she can and
## sees them within this reach, she has them cornered and catches them. Without it she stood at the gap's
## mouth for good, and they couldn't get past her (HW5 Round 2, P5 in the Lobby). The widest such gap in
## the museum is 2.7 m deep (the Sculpture Hall, seed 42).
const CORNER_REACH := 3.0
## Seeing a player she can neither reach nor corner (further in than CORNER_REACH), she gives up after this
## long, so a standoff can't last the rest of the run.
const UNREACHABLE_GIVE_UP := 2.0
## A path that turns back on itself within this distance of her is skipped past (see _next_step). A doorway
## link starts 1 m inside each room and the room's navmesh stops 0.5 m short of the doorway, so between two
## rooms' meshes she can be up to 1.5 m past the link's start.
const DOUBLE_BACK := 1.6
## A patrol point counts as reachable if a path ends this close to it (markers sit on the floor, the
## navmesh a little above it and away from walls).
const REACH_SLACK := 1.0
## If she's trying to walk but has moved less than STUCK_DISTANCE in STUCK_TIME, she's caught on
## something: she gives up on that point instead of pushing into it for the rest of the run.
const STUCK_TIME := 1.5
const STUCK_DISTANCE := 0.3
const PATROL_PAUSE := 1.0
const LOOK_AROUND_TIME := 3.0
const LOOK_AROUND_SPEED := 1.5    # radians per second while searching

const CALM_LIGHT := Color(1.0, 0.93, 0.74)
const ALERT_LIGHT := Color(1.0, 0.2, 0.2)

## Guards are children of their room (scripts/room.gd), next to its patrol markers.
@export var waypoints_path: NodePath = ^"../GuardWaypoints"

## Replicated to the client so its flashlight turns red during a chase.
@export var alerted := false:
	set(value):
		alerted = value
		if is_node_ready():
			flashlight.light_color = ALERT_LIGHT if alerted else CALM_LIGHT

## The clip she shows. The host picks it from what she's doing; every peer plays it.
@export var model_state: GuardModel.State = GuardModel.State.IDLE:
	set(value):
		if value == model_state:
			return  # replaying a clip that holds its last frame would restart it
		model_state = value
		if is_node_ready():
			model.state = value

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var eyes: Node3D = $Eyes
@onready var model: GuardModel = $Model
@onready var flashlight: SpotLight3D = model.flashlight

var state := State.PATROL
var _model_at := Vector3.ZERO
var _waypoints: Array[Vector3] = []
var _waypoint_index := 0
var _wait_timer := 0.0
var _suspicion := 0.0
var _target: Node3D = null
## The player her suspicion is building on. Climbing onto a plinth won't fool her about this one.
var _watched: Node3D = null
var _last_seen := Vector3.ZERO
var _lost_sight_timer := 0.0
var _start_transform: Transform3D
## False until her room's navmesh is on the server, so she doesn't ask for paths over nothing.
var _nav_ready := true
var _stuck_timer := 0.0
var _stuck_from := Vector3.ZERO
var _unreachable_for := 0.0


func _ready() -> void:
	add_to_group("guards")
	_start_transform = global_transform
	for marker in get_node(waypoints_path).get_children():
		_waypoints.append((marker as Node3D).global_position)
	flashlight.light_color = CALM_LIGHT
	GameState.heist_reset.connect(_on_heist_reset)  # only fires on the host
	var room := get_parent() as Room
	if room and room.bake_on_ready:
		_nav_ready = false
		room.baked.connect(_on_room_baked, CONNECT_ONE_SHOT)


func _on_room_baked() -> void:
	await get_tree().physics_frame  # one more step for the map to take her room in
	_nav_ready = true
	if not _waypoints.is_empty():
		agent.target_position = _waypoints[_waypoint_index]


func _process(delta: float) -> void:
	_model_at = _model_at.lerp(global_position, 1.0 - exp(-GLIDE_SPEED * delta))
	if _model_at.distance_to(global_position) > SNAP_DISTANCE:
		_model_at = global_position
	model.global_position = _model_at


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if GameState.phase != GameState.Phase.PLAYING or not _nav_ready:
		if state != State.CAUGHT:
			model_state = GuardModel.State.IDLE  # the tackle holds; anything else stands still
		return

	var seen := _find_visible_player()

	# Seeing a player builds suspicion; a full meter starts a chase.
	if state != State.CHASE:
		if seen:
			_suspicion += delta / DETECT_TIME
			if _suspicion >= 1.0:
				_start_chase(seen)
		else:
			_suspicion = maxf(_suspicion - delta / DETECT_TIME, 0.0)
	if seen != null:
		_watched = seen
	elif _suspicion <= 0.0:
		_watched = null

	if _suspicion > 0.0:
		_stop(delta)  # she stops to look until she's sure, or has lost them
	else:
		match state:
			State.PATROL:
				_patrol(delta)
			State.INVESTIGATE:
				_investigate(delta)
			State.CHASE:
				_chase(delta, seen)

	_update_model_state()


# --- Public (host): Phase 7's noise system calls this ---------------------

func hear_noise(at: Vector3) -> void:
	if not multiplayer.is_server() or state == State.CHASE or state == State.CAUGHT:
		return
	_investigate_at(at)


# --- States ----------------------------------------------------------------

func _patrol(delta: float) -> void:
	if _waypoints.is_empty():
		return
	if agent.is_navigation_finished():
		_stop(delta)
		_wait_timer += delta
		if _wait_timer >= PATROL_PAUSE:
			_wait_timer = 0.0
			_next_reachable_waypoint()
		return
	_move_along_path(PATROL_SPEED, delta)
	if _is_stuck(delta):
		_next_reachable_waypoint()


## Moves on to the next patrol point she can walk to. A shut gate cuts a staff guard's way (its doorway
## link is off for her), so the points behind it are skipped until it opens, and she turns back at the
## gate. The librarian has a key to every gate's wicket (RoomGate.librarian_wicket), so hers stay open.
func _next_reachable_waypoint() -> void:
	for i in _waypoints.size():
		_waypoint_index = (_waypoint_index + 1) % _waypoints.size()
		if _can_reach(_waypoints[_waypoint_index]):
			break
	agent.target_position = _waypoints[_waypoint_index]


func _can_reach(point: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(agent.get_navigation_map(), global_position, point, true,
		agent.navigation_layers)
	return not path.is_empty() and path[path.size() - 1].distance_to(point) <= REACH_SLACK


## Host: true once she has been trying to walk for STUCK_TIME without getting anywhere. Resets itself.
func _is_stuck(delta: float) -> bool:
	if _stuck_timer == 0.0:
		_stuck_from = global_position
	_stuck_timer += delta
	if _stuck_timer < STUCK_TIME:
		return false
	var moved := Vector2(global_position.x - _stuck_from.x, global_position.z - _stuck_from.z).length()
	_stuck_timer = 0.0
	return moved < STUCK_DISTANCE


func _investigate(delta: float) -> void:
	if not agent.is_navigation_finished():
		_move_along_path(INVESTIGATE_SPEED, delta)
		if _is_stuck(delta):
			agent.target_position = global_position  # as close as she can get: look around from here
		return
	_stop(delta)
	rotate_y(LOOK_AROUND_SPEED * delta)
	_wait_timer += delta
	if _wait_timer >= LOOK_AROUND_TIME:
		_return_to_patrol()


func _chase(delta: float, seen: Node3D) -> void:
	if seen:
		_target = seen
		_last_seen = seen.global_position
		_lost_sight_timer = 0.0
	else:
		var hiding: bool = is_instance_valid(_target) and _target.is_hiding()
		_lost_sight_timer += delta * (LOSE_SIGHT_TIME / HIDDEN_GIVE_UP if hiding else 1.0)
		if _lost_sight_timer >= LOSE_SIGHT_TIME:
			_investigate_at(_last_seen)  # go check where they were last seen
			return

	if is_instance_valid(_target) and _within_reach(_target):
		_catch(delta)
		return

	# As close as she can get, and they're still out of reach: a gap she can't walk into. She turns to them
	# (she'd stopped facing the way she walked, so they could be outside her view right beside her).
	if agent.is_navigation_finished() and is_instance_valid(_target):
		var to := _last_seen - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), TURN_SPEED * delta)
		if seen != null and seen == _target:
			if _within_reach(_target, CORNER_REACH):
				_catch(delta)
				return
			_unreachable_for += delta
			if _unreachable_for >= UNREACHABLE_GIVE_UP:
				_investigate_at(global_position)  # look around from here instead of standing guard for good
				return
	else:
		_unreachable_for = 0.0

	agent.target_position = _last_seen
	_move_along_path(CHASE_SPEED, delta)


func _catch(delta: float) -> void:
	_stop(delta)
	state = State.CAUGHT
	# Short enough for the end card's NOTE row: "Librarian got your partner, Security Office".
	var who := "Librarian" if is_in_group("boss") else "A guard"
	var place := RoomCatalog.place_at(get_tree(), _target.global_position)
	GameState.catch(_target.name.to_int(), "%s got %s, %s" % [who, GameState.CAUGHT_WHO, place])


func _within_reach(player: Node3D, reach := CATCH_DISTANCE) -> bool:
	var to_player := player.global_position - global_position
	return Vector2(to_player.x, to_player.z).length() <= reach and absf(to_player.y) <= CATCH_HEIGHT


# --- Transitions -------------------------------------------------------------

func _start_chase(player: Node3D) -> void:
	state = State.CHASE
	_target = player
	_last_seen = player.global_position
	_lost_sight_timer = 0.0
	_unreachable_for = 0.0
	_suspicion = 0.0
	alerted = true
	GameState.set_alert(true)


func _investigate_at(at: Vector3) -> void:
	state = State.INVESTIGATE
	_wait_timer = 0.0
	_stuck_timer = 0.0
	agent.target_position = at
	alerted = false
	GameState.set_alert(false)


func _return_to_patrol() -> void:
	state = State.PATROL
	_wait_timer = 0.0
	_stuck_timer = 0.0
	if not _waypoints.is_empty():
		if _can_reach(_waypoints[_waypoint_index]):
			agent.target_position = _waypoints[_waypoint_index]
		else:
			_next_reachable_waypoint()
	alerted = false
	GameState.set_alert(false)


func _on_heist_reset(_respawn_players: bool) -> void:
	_watched = null
	global_transform = _start_transform
	velocity = Vector3.ZERO
	_suspicion = 0.0
	_target = null
	_wait_timer = 0.0
	_stuck_timer = 0.0
	_waypoint_index = 0
	state = State.PATROL
	alerted = false
	model_state = GuardModel.State.IDLE
	if not _waypoints.is_empty():
		agent.target_position = _waypoints[0]


# --- Model -----------------------------------------------------------------

func _update_model_state() -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 0.1
	match state:
		State.CAUGHT:
			model_state = GuardModel.State.TACKLE
		State.CHASE:
			model_state = GuardModel.State.CHASE if moving else GuardModel.State.ALERT
		_:
			if _suspicion > 0.0:
				model_state = GuardModel.State.ALERT
			else:
				model_state = GuardModel.State.PATROL if moving else GuardModel.State.IDLE


# --- Vision ----------------------------------------------------------------

func _find_visible_player() -> Node3D:
	var forward := -global_basis.z
	var eye := eyes.global_position
	var chasing := state == State.CHASE
	var view_distance := CHASE_VIEW_DISTANCE if chasing else VIEW_DISTANCE
	var view_half_angle := CHASE_VIEW_HALF_ANGLE if chasing else VIEW_HALF_ANGLE
	var best: Node3D = null
	var best_distance := INF

	for player: Node3D in get_tree().get_nodes_in_group("players"):
		if player.is_hiding():
			continue  # in a closet (HidingSpot): out of sight, though she may still know where they went
		if not chasing and player != _watched and player.is_posing_as_statue():
			continue  # one more statue, unless she was already watching them
		var chest := player.global_position + Vector3.UP * 1.2
		var to_player := chest - eye
		var distance := to_player.length()
		if distance > view_distance or distance >= best_distance:
			continue
		var flat := Vector3(to_player.x, 0.0, to_player.z)
		if flat.length() > 0.01 and rad_to_deg(forward.angle_to(flat.normalized())) > view_half_angle:
			continue  # outside the vision cone
		if not _has_line_of_sight(eye, chest, player):
			continue  # a wall or the door is in the way
		best = player
		best_distance = distance
	return best


func _has_line_of_sight(from: Vector3, to: Vector3, player: Node3D) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == player


# --- Movement ----------------------------------------------------------------

## Guards (the librarian and her staff) sit on collision layer 5 and only collide with the world (layer 1),
## so two of them meeting in a doorway or beside a crate walk through each other instead of pushing into a
## stalemate. Players still bump into them: the player's body also collides with layer 5.
func _move_along_path(speed: float, delta: float) -> void:
	var direction := (_next_step() if state == State.CHASE else agent.get_next_path_position()) - global_position
	direction.y = 0.0
	if direction.length() < 0.05:
		_stop(delta)
		return
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_apply_gravity(delta)
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), TURN_SPEED * delta)


## Where to head next: the path's next point, unless the path turns back on itself right beside her.
## Each room's navmesh stops short of a doorway and a link joins the two, starting 1 m inside the room.
## A chase asks for a new path every step (the player keeps moving), and asked from just past the link's
## start, the path goes back to it first. She'd step back, then on again, then back, for good, under the
## doorway's arch (HW5 Round 2, P5 on the way out of the vault). So while the path's points stay within
## DOUBLE_BACK of her, she looks along them for one on her other side, and heads straight for it.
## Chases only: a patrol's path is asked for once, and the agent has to reach each point to move on.
func _next_step() -> Vector3:
	var next := agent.get_next_path_position()
	var path := agent.get_current_navigation_path()
	var first := _flat(next - global_position)
	var i := agent.get_current_navigation_path_index()
	while i + 1 < path.size() and _flat(path[i] - global_position).length() < DOUBLE_BACK:
		var later := _flat(path[i + 1] - global_position)
		if later.dot(first) < 0.0:
			return path[i + 1]
		i += 1
	return next


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _stop(delta: float) -> void:
	_stuck_timer = 0.0  # standing still on purpose isn't being stuck
	velocity.x = 0.0
	velocity.z = 0.0
	_apply_gravity(delta)
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
