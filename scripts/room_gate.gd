class_name RoomGate
extends Node3D
## A door across a room's Exit (task A0). Closed, it blocks the way; open, it slides up into the wall.
## Only the host opens or closes it; a MultiplayerSynchronizer copies `is_open` to the client and
## the setter moves the door on both peers. A puzzle rule (like TwinPlateGate) calls open().
## Keep it outside the room's NavigationRegion3D, so the baked navmesh doesn't treat it as a wall.
##
## The librarian has a key to the small door (wicket) set into the leaf. While the gate is shut she still
## walks through it: her doorway link stays on for her alone (Room.set_entry_open), the leaf's collision
## lets her body pass, and the wicket swings open on every peer while she's in it. For players the leaf
## stays one solid wall, so the puzzle is still the only way through.

const SLIDE_TIME := 1.2
## How near the librarian (across the doorway, in metres from the leaf) opens the wicket, and how far
## to either side of the doorway's centre she can be.
const WICKET_REACH := 1.1
const WICKET_HALF_WIDTH := 1.0
const WICKET_ANGLE := 1.75  # radians, about 100 degrees
const WICKET_TIME := 0.25

## Open at the start of every heist. For rooms whose exit is always open.
@export var starts_open := false
## Once the artifact has been taken, open for good, so the way back out is about stealth,
## not doing the puzzle again.
@export var stays_open_on_return := true

@export var is_open := false:
	set(value):
		if value == is_open:
			return
		is_open = value
		_apply(true)

## The librarian lets herself through the wicket while the gate is shut. Turn off for a gate she
## shouldn't cross until it opens.
@export var librarian_wicket := true

## Host decides, synced: 0 shut, 1 or -1 swung open away from the side she came from.
@export var wicket_swing := 0:
	set(value):
		if value == wicket_swing:
			return
		wicket_swing = value
		_swing_wicket()

var _slide: Tween
var _wicket_tween: Tween
var _excepted_boss: PhysicsBody3D = null

@onready var leaf: Node3D = $Leaf
@onready var body: StaticBody3D = $Leaf/Body
@onready var shape: CollisionShape3D = $Leaf/Body/CollisionShape3D
@onready var wicket: Node3D = $Leaf/Wicket


func _ready() -> void:
	add_to_group("room_gates")
	is_open = starts_open
	_apply(false)
	GameState.heist_reset.connect(_on_heist_reset)  # only fires on the host


func _process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	_let_the_librarian_through()
	if is_open or not stays_open_on_return:
		return
	if GameState.phase != GameState.Phase.PLAYING:
		return
	var taken := GameState.artifact_state == GameState.ArtifactState.CARRIED \
		or GameState.artifact_state == GameState.ArtifactState.DROPPED
	if taken:
		open()


## Host only.
func open() -> void:
	if multiplayer.is_server():
		is_open = true


## Host only.
func close() -> void:
	if multiplayer.is_server():
		is_open = false


func _on_heist_reset(_respawn_players: bool) -> void:
	is_open = starts_open
	wicket_swing = 0


## Host: her body passes the leaf (only hers: an exception on her side, so players and staff still hit
## it), and the wicket opens while she's in the doorway of a shut gate.
func _let_the_librarian_through() -> void:
	if not librarian_wicket or not is_current():
		return
	var boss := get_tree().get_first_node_in_group("boss") as PhysicsBody3D
	if boss == null:
		return
	if boss != _excepted_boss:
		boss.add_collision_exception_with(body)
		_excepted_boss = boss
	var local := to_local(boss.global_position)
	var in_doorway := absf(local.z) <= WICKET_REACH and absf(local.x) <= WICKET_HALF_WIDTH
	if is_open or not in_doorway:
		wicket_swing = 0
	elif wicket_swing == 0:
		wicket_swing = 1 if local.z > 0.0 else -1  # swings away from her


## False once its room is on its way out (a restart frees the old rooms while it builds the new ones,
## in the same places), so an old gate never decides a new room's doorway.
func is_current() -> bool:
	var room := get_parent()
	return not is_queued_for_deletion() and not (room != null and room.is_queued_for_deletion())


## True if this gate stands in the doorway at `point` (a room's Entry).
func stands_at(point: Vector3) -> bool:
	return global_position.distance_to(point) <= Room.GATE_REACH


## The room behind this gate turns its EntryLink on or off with it (see Room._match_gate_at_entry).
func _update_link() -> void:
	if not is_current():
		return
	for room: Room in get_tree().get_nodes_in_group("rooms"):
		if room != get_parent() and not room.is_queued_for_deletion() and stands_at(room.entry.global_position):
			room.set_entry_open(is_open, librarian_wicket)


func _swing_wicket() -> void:
	if not is_node_ready():
		return
	if _wicket_tween:
		_wicket_tween.kill()
	_wicket_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_wicket_tween.tween_property(wicket, "rotation:y", WICKET_ANGLE * wicket_swing, WICKET_TIME)


func _apply(animate: bool) -> void:
	if not is_node_ready():
		return
	_update_link()
	var target_y := Room.WALL_HEIGHT if is_open else 0.0
	shape.set_deferred("disabled", is_open)  # passable as soon as it starts rising
	if _slide:
		_slide.kill()
	if not animate:
		leaf.position.y = target_y
		return
	_slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_slide.tween_property(leaf, "position:y", target_y, SLIDE_TIME)
