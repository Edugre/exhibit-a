class_name GridPanel
extends StaticBody3D
## A maintenance fuse box for the Hall of Arms' laser grid, tucked low on a wall where nobody looks
## (HW5 change: the grid's switches used to be pressure pads out in the open, so pairs never needed the jammer).
## Hold E on it and the grid loses power for as long as you keep holding; let go, look away or walk off and
## it comes back. One player holds it while the other crosses, so the relay across the grid stays the same.
## It doesn't glow or carry a hint bubble on purpose: the jammer is the easy way, the panel is the one you earn.
## A faint electrical buzz, close up, is its only tell.
##
## The host decides: the player's interact request starts a hold (interact), the player's release request ends
## it (release_hold), and every physics frame the host drops a hold whose player has gone or walked out of
## reach. `is_pressed` is synced by the MultiplayerSynchronizer; the setter updates the lever and lamp on
## both peers. LaserCorridor reads `is_pressed`.

signal pressed_changed(pressed: bool)

const PROMPT := "Hold E: cut the grid power"
const HELD_PROMPT := "Holding: grid power cut"
const REACH := 4.0  # same as Player.INTERACT_RANGE
const LEVER_UP := deg_to_rad(-35.0)
const LEVER_DOWN := deg_to_rad(35.0)
const LAMP_IDLE_GLOW := 0.4
const LAMP_HELD_GLOW := 4.0

@export var is_pressed := false:
	set(value):
		if value == is_pressed:
			return
		is_pressed = value
		_update_visual()
		if is_node_ready():
			clunk.play()  # not on spawn, only when someone pulls or lets go
		pressed_changed.emit(is_pressed)

@onready var lever: Node3D = $Lever
@onready var lamp: MeshInstance3D = $Lamp
@onready var clunk: AudioStreamPlayer3D = $Clunk

var _holders: Array[int] = []  # host only: peer ids holding E on it right now
var _lamp_material: StandardMaterial3D


func _ready() -> void:
	add_to_group("interactable")
	_lamp_material = lamp.get_active_material(0).duplicate() as StandardMaterial3D
	lamp.set_surface_override_material(0, _lamp_material)
	GameState.heist_reset.connect(_on_heist_reset)  # only fires on the host
	_update_visual()


func prompt() -> String:
	return HELD_PROMPT if is_pressed else PROMPT


# --- Host only -----------------------------------------------------------------

## Called by the player's interact request, once the host has checked who and how far.
func interact(peer_id: int) -> void:
	if not multiplayer.is_server() or GameState.phase != GameState.Phase.PLAYING:
		return
	if peer_id not in _holders:
		_holders.append(peer_id)
	is_pressed = true


## Called by the player's release request: they let go of E or looked away.
func release_hold(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_holders.erase(peer_id)
	is_pressed = not _holders.is_empty()


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or _holders.is_empty():
		return
	for peer_id in _holders.duplicate():
		var player := _find_player(peer_id)
		if player == null or player.global_position.distance_to(global_position) > REACH \
				or GameState.phase != GameState.Phase.PLAYING:
			_holders.erase(peer_id)
	is_pressed = not _holders.is_empty()


func _find_player(peer_id: int) -> Node3D:
	for player: Node3D in get_tree().get_nodes_in_group("players"):
		if player.name.to_int() == peer_id:
			return player
	return null


func _on_heist_reset(_respawn_players: bool) -> void:
	_holders.clear()
	is_pressed = false


# --- Every peer -------------------------------------------------------------------

func _update_visual() -> void:
	if not is_node_ready():
		return
	lever.rotation.x = LEVER_DOWN if is_pressed else LEVER_UP
	# Told by brightness as well as colour, like the plates (polish audit A1).
	PressurePlate.style_gem(_lamp_material, is_pressed)
	_lamp_material.emission_energy_multiplier = LAMP_HELD_GLOW if is_pressed else LAMP_IDLE_GLOW
