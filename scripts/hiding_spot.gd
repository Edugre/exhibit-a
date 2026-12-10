class_name HidingSpot
extends StaticBody3D
## A staff storage closet with louvred doors that one player can hide in (HW5: P5 asked for somewhere to
## hide during a chase). E steps in, E again steps out. Inside, you can look out through the slats but not
## move, and guards can't see you (Guard._find_visible_player skips you).
## Our rules for it:
##   - One player at a time. The one carrying the book can't get in (the player's interact request already
##     refuses anything while the book is in their hands): the book doesn't fit, and it keeps the getaway tense.
##   - Hiding doesn't wipe her memory. If she's chasing you she walks to where she last saw you; if she gets
##     there quickly enough (Guard.HIDDEN_GIVE_UP) she saw which door you went through and pulls you out.
##     Hide while she's a few seconds behind and she searches the spot, gives up, and goes back to patrol.
##
## The host decides who's inside: `occupant` (a peer id, 0 for nobody) is synced by the MultiplayerSynchronizer,
## and the host moves the player in and out with their own move_to RPC. Every peer reads `occupant`
## (Player.is_hiding) to hide that player's body and freeze their movement.
##
## Front (+Z) is the door. The origin is on the floor at the closet's middle. The collision is hollow (back,
## sides, top and door), so the player stands inside it; the door's collider is what the interact ray hits
## from inside and out.

const PROMPT_IN := "E: hide in the closet"
const PROMPT_OUT := "E: step out"
const PROMPT_TAKEN := "Someone's already in there"
const INSIDE := Vector3(0.0, 0.05, 0.0)
const OUTSIDE := Vector3(0.0, 0.05, 1.35)  # where you come out, in front of the door
const SLATS := 14
const DOOR_WIDTH := 0.6
const DOOR_HEIGHT := 2.3
const SLAT_TILT := deg_to_rad(40.0)

@export var occupant := 0:
	set(value):
		if value == occupant:
			return
		occupant = value
		if is_node_ready():
			creak.play()

@onready var creak: AudioStreamPlayer3D = $Creak
@onready var doors: Node3D = $Doors


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("hiding_spots")
	GameState.heist_reset.connect(_on_heist_reset)  # only fires on the host
	_build_doors()


func prompt() -> String:
	var me := multiplayer.get_unique_id()
	if occupant == 0:
		return PROMPT_IN
	return PROMPT_OUT if occupant == me else PROMPT_TAKEN


# --- Host only -----------------------------------------------------------------

## Called by the player's interact request, once the host has checked who and how far.
func interact(peer_id: int) -> void:
	if not multiplayer.is_server() or GameState.phase != GameState.Phase.PLAYING:
		return
	var player := _find_player(peer_id)
	if player == null:
		return
	if occupant == peer_id:
		occupant = 0
		_move(player, OUTSIDE)
	elif occupant == 0:
		occupant = peer_id
		_move(player, INSIDE)


func _physics_process(_delta: float) -> void:
	if multiplayer.is_server() and occupant != 0 and _find_player(occupant) == null:
		occupant = 0  # they left the game


func _move(player: Node3D, local_point: Vector3) -> void:
	# Facing out of the door, whichever way they come in or out.
	var facing := atan2(global_basis.z.x, global_basis.z.z) + PI
	player.move_to.rpc_id(player.name.to_int(), to_global(local_point), facing)


func _find_player(peer_id: int) -> Node3D:
	for player: Node3D in get_tree().get_nodes_in_group("players"):
		if player.name.to_int() == peer_id:
			return player
	return null


func _on_heist_reset(_respawn_players: bool) -> void:
	occupant = 0


## True if `peer_id` is in any closet. Every peer can ask; `occupant` is synced.
static func is_peer_hidden(tree: SceneTree, peer_id: int) -> bool:
	for spot: HidingSpot in tree.get_nodes_in_group("hiding_spots"):
		if spot.occupant == peer_id and peer_id != 0:
			return true
	return false


# --- Every peer -------------------------------------------------------------------

## Two louvred door leaves: a frame and tilted slats with gaps, so the one inside can see out.
func _build_doors() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.22, 0.14)
	wood.roughness = 0.75
	for side in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(side * DOOR_WIDTH * 0.5, 0.0, 0.0)
		doors.add_child(leaf)
		for part in [
			[Vector3(DOOR_WIDTH, 0.08, 0.04), Vector3(0.0, 0.08, 0.0)],
			[Vector3(DOOR_WIDTH, 0.08, 0.04), Vector3(0.0, DOOR_HEIGHT - 0.04, 0.0)],
			[Vector3(0.07, DOOR_HEIGHT, 0.04), Vector3(-DOOR_WIDTH * 0.5 + 0.035, DOOR_HEIGHT * 0.5, 0.0)],
			[Vector3(0.07, DOOR_HEIGHT, 0.04), Vector3(DOOR_WIDTH * 0.5 - 0.035, DOOR_HEIGHT * 0.5, 0.0)],
			[Vector3(DOOR_WIDTH, 0.08, 0.04), Vector3(0.0, 1.1, 0.0)],  # the middle rail
		]:
			leaf.add_child(_box(part[0], part[1], wood))
		var step := (DOOR_HEIGHT - 0.24) / SLATS
		for i in SLATS:
			var y := 0.16 + step * (i + 0.5)
			if absf(y - 1.1) < step * 0.6:
				continue  # behind the middle rail
			var slat := _box(Vector3(DOOR_WIDTH - 0.12, step * 0.75, 0.012), Vector3(0.0, y, 0.0), wood)
			slat.rotation.x = SLAT_TILT
			leaf.add_child(slat)


static func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	return instance
