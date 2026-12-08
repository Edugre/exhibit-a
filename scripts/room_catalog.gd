class_name RoomCatalog
extends RefCounted
## Every room scene the builder can use (task A0). The pool is filled in ahead of time with the
## four planned rooms, so the room tasks never have to edit this file: a room joins the shuffle
## as soon as its scene exists.

const ENTRANCE := "res://scenes/rooms/entrance_room.tscn"
const VAULT := "res://scenes/rooms/vault_room.tscn"

## The rooms the shuffle picks from, in a fixed order. The ordering rule (task A3) refers to them by index.
const POOL: PackedStringArray = [
	"res://scenes/rooms/sculpture_hall_room.tscn",
	"res://scenes/rooms/twin_archives_room.tscn",
	"res://scenes/rooms/laser_corridor_room.tscn",
	"res://scenes/rooms/security_office_room.tscn",
]


## What players call each room, for messages like the end card's. The Laser Corridor is the Hall of Arms in
## the game; the vault scene is the gallery with the vault behind it.
const PLAYER_NAMES := {
	"res://scenes/rooms/entrance_room.tscn": "Lobby",
	"res://scenes/rooms/sculpture_hall_room.tscn": "Sculpture Hall",
	"res://scenes/rooms/twin_archives_room.tscn": "Twin Archives",
	"res://scenes/rooms/laser_corridor_room.tscn": "Hall of Arms",
	"res://scenes/rooms/security_office_room.tscn": "Security Office",
	"res://scenes/rooms/vault_room.tscn": "Vault gallery",
}


## Where `point` is, in players' words: a room's name, or "the plaza" outside the museum.
static func place_at(tree: SceneTree, point: Vector3) -> String:
	for room: Room in tree.get_nodes_in_group("rooms"):
		if not room.is_queued_for_deletion() and room.contains_point(point):
			return PLAYER_NAMES.get(room.scene_file_path, "the museum")
	return "the plaza"


## Indexes into POOL of the rooms whose scene exists yet.
static func available_pool() -> PackedInt32Array:
	var found := PackedInt32Array()
	for i in POOL.size():
		if ResourceLoader.exists(POOL[i]):
			found.append(i)
	return found
