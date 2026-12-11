class_name Room
extends Node3D
## One room of the museum (task A0). Every room scene copies scenes/rooms/room_template.tscn
## and keeps this layout:
##
##   Room (this script)
##     Entry, Exit           Marker3D at the doorway centres, on the floor. Rooms run along -Z,
##                           Entry at local (0, 0, 0). The vault has no Exit: it's the end of the run.
##     NavigationRegion3D    Everything guards walk on or around: the Geometry (CSG, use_collision on)
##                           and every prop that blocks the way. Baked when the room is built, so no
##                           one has to press Bake. Moving parts (gates) stay outside it.
##       Geometry
##     EntryLink             NavigationLink3D through the Entry doorway, so a guard can follow
##                           you into the previous room.
##     Ceiling               Outside the region, so its top isn't baked as floor.
##   Optional: GuardWaypoints (patrol loop, guards are children of the room), ThrowableSpots,
##   ExitGate (a RoomGate), GadgetSocket. Vault only: ArtifactSpot. (Spawns and the extraction spot
##   are outside on the plaza: see MuseumLayout.)
##
## The builder lines rooms up so each Entry sits on the previous room's Exit. Rooms are never rotated.

## The navmesh is baked and the navigation server has it, a few frames after the room enters the
## tree. Guards should wait for it (and one more physics frame for the map to sync) before asking for paths.
signal baked

## The contract sizes. assets/interior/source/tools/int_dims.py (DOOR_W, WALL_H, WALL_T) mirrors them for the art.
const DOOR_WIDTH := 3.0
const WALL_HEIGHT := 4.0
const WALL_THICKNESS := 0.5
## Must match cell_height in the template's NavigationMesh.
const NAV_CELL_HEIGHT := 0.1
## A RoomGate this close to a room's Entry stands in that room's doorway (the previous room's ExitGate
## sits 0.25 m inside its Exit). While it's shut, the room's EntryLink is off.
const GATE_REACH := 1.0
## Half the widest room (the vault's gallery is 16 m across), for contains_point.
const MAX_HALF_WIDTH := 8.0

## Gadget targets (task C2 and later) join this group and implement a host-only
## `jam(seconds: float) -> void`. The gadget finds them through the group.
const JAMMABLE_GROUP := &"jammable"

## Navigation layers. Every navmesh and link is on the default layer; the librarian's agent also walks
## LIBRARIAN_NAV_LAYER (boss.gd). A shut gate with her wicket (RoomGate.librarian_wicket) leaves its
## doorway link on that layer alone, so she crosses and her staff and the players' gate stays shut.
const DEFAULT_NAV_LAYER := 1
const LIBRARIAN_NAV_LAYER := 2

## Bake the navmesh on load. Turn it off only for a room whose navmesh you baked by hand.
@export var bake_on_ready := true

@onready var entry: Marker3D = $Entry
@onready var exit: Marker3D = get_node_or_null(^"Exit")
@onready var nav_region: NavigationRegion3D = $NavigationRegion3D
@onready var entry_link: NavigationLink3D = get_node_or_null(^"EntryLink")

## False while a shut gate stands in this room's Entry doorway (the librarian may still pass it).
var entry_open := true


func _ready() -> void:
	add_to_group("rooms")
	_match_gate_at_entry()
	if not bake_on_ready:
		return
	if not multiplayer.is_server():
		# Guards only think on the host, so a client never needs the navmesh.
		baked.emit.call_deferred()
		return
	# CSG builds its shapes at the end of the frame it enters the tree, so wait for them.
	await get_tree().process_frame
	for i in 10:
		if _csg_built():
			break
		await get_tree().process_frame
	# Rooms bake at a 0.1 m cell height so a 0.46 m bench isn't a step guards can climb.
	# The map has to match, or it warns and merges coarser. The plaza's navmesh uses 0.1 too.
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, NAV_CELL_HEIGHT)
	# Every instance of a room scene shares its NavigationMesh resource; bake into a copy of our own.
	var mesh := nav_region.navigation_mesh.duplicate() as NavigationMesh
	NavigationServer3D.bake_from_source_geometry_data(mesh, _source_geometry(mesh))  # a few milliseconds
	nav_region.navigation_mesh = mesh
	await _confirm_on_server(mesh)
	baked.emit()


## For a room added after startup, the server can drop the baked mesh if it arrives while the
## region's first update (the empty mesh) is still in flight (seen in 4.7.2). So check that the server
## really has it, and hand it over again until it does.
func _confirm_on_server(mesh: NavigationMesh) -> void:
	var vertices := mesh.get_vertices()
	if vertices.is_empty():
		return
	var rid := nav_region.get_rid()
	var probe := nav_region.global_transform * vertices[0]
	for attempt in 20:
		for i in 2:
			await get_tree().physics_frame
		if NavigationServer3D.region_get_closest_point(rid, probe).distance_to(probe) < 0.5:
			return
		NavigationServer3D.region_set_navigation_mesh(rid, mesh)
	push_warning("Room %s: the navigation server never took its navmesh." % name)


## What the navmesh is baked from: every collider under the region. CSG is read from its collision
## shape, not its visible mesh, which Godot would have to fetch back from the GPU (and warn about).
func _source_geometry(mesh: NavigationMesh) -> NavigationMeshSourceGeometryData3D:
	var source := NavigationMeshSourceGeometryData3D.new()
	var csg_roots: Array[CSGShape3D] = []
	for node in nav_region.find_children("*", "CSGShape3D", true, false):
		var csg := node as CSGShape3D
		if csg.is_root_shape() and csg.use_collision:
			csg_roots.append(csg)
	# Hide the CSG from the parser for a moment, then add its collision faces ourselves
	var layers: Array[int] = []
	for csg in csg_roots:
		layers.append(csg.collision_layer)
		csg.collision_layer = 0
	NavigationServer3D.parse_source_geometry_data(mesh, source, nav_region)
	for i in csg_roots.size():
		csg_roots[i].collision_layer = layers[i]
		var shape := csg_roots[i].bake_collision_shape()
		if shape and not shape.get_faces().is_empty():
			source.add_faces(shape.get_faces(), csg_roots[i].global_transform)  # world space, like the parser
	return source


func _csg_built() -> bool:
	for node in nav_region.find_children("*", "CSGShape3D", true, false):
		var csg := node as CSGShape3D
		if csg.is_root_shape() and csg.use_collision:
			var shape := csg.bake_collision_shape()
			if shape == null or shape.get_faces().is_empty():
				return false
	return true


## Gates are outside the navmesh, and the EntryLink runs straight through the previous room's ExitGate.
## So a shut gate turns the link off: guards then can't plan a path through it, and don't walk into it
## and stand there (the librarian used to wait at the Twin Archives gate until the plates were solved).
## The librarian is the exception: she has a key to the gate's wicket, so for her the link stays on.
## Rooms are spawned front to back, so the gate before this one already exists; later changes come
## from RoomGate._apply. Runs on every peer; only the host's guards use it.
func _match_gate_at_entry() -> void:
	for gate: RoomGate in get_tree().get_nodes_in_group("room_gates"):
		if gate.is_current() and gate.stands_at(entry.global_position):
			set_entry_open(gate.is_open, gate.librarian_wicket)
			return


## `librarian_passes`: the gate has her wicket, so while it's shut the link stays on for her alone.
func set_entry_open(open: bool, librarian_passes := false) -> void:
	entry_open = open
	if entry_link:
		entry_link.enabled = open or librarian_passes
		entry_link.navigation_layers = (DEFAULT_NAV_LAYER | LIBRARIAN_NAV_LAYER) if open else LIBRARIAN_NAV_LAYER


## True if `point` (world space) is in this room: between its Entry and its Exit (or its back wall, for
## the vault). Rooms run one after another along -Z and are never rotated, so the depth decides it.
func contains_point(point: Vector3) -> bool:
	var local := to_local(point)
	return local.z <= entry.position.z and local.z >= MuseumLayout.deepest_z(self) and absf(local.x) <= MAX_HALF_WIDTH


## Moves the room so its Entry sits on `point` (the previous room's Exit, in world space).
func snap_entry_to(point: Vector3) -> void:
	global_position += point - entry.global_position


## How far the room reaches along -Z, from Entry to Exit. 0 for the vault.
func get_length() -> float:
	return entry.position.z - exit.position.z if exit else 0.0


func get_spawn_points() -> Array[Marker3D]:
	return _markers(^"SpawnPoints")


func get_throwable_spots() -> Array[Marker3D]:
	return _markers(^"ThrowableSpots")


## The node whose children are the patrol markers, the shape guard.gd expects. null if none.
func get_guard_waypoints() -> Node3D:
	return get_node_or_null(^"GuardWaypoints") as Node3D


func get_artifact_spot() -> Marker3D:
	return get_node_or_null(^"ArtifactSpot") as Marker3D


func get_extraction_spot() -> Marker3D:
	return get_node_or_null(^"ExtractionSpot") as Marker3D


func get_exit_gate() -> RoomGate:
	return get_node_or_null(^"ExitGate") as RoomGate


func get_gadget_socket() -> Marker3D:
	return get_node_or_null(^"GadgetSocket") as Marker3D


func _markers(path: NodePath) -> Array[Marker3D]:
	var found: Array[Marker3D] = []
	var holder := get_node_or_null(path)
	if holder:
		for child in holder.get_children():
			if child is Marker3D:
				found.append(child)
	return found
