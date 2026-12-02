class_name ItemHint
extends Node3D
## A pop-up hint (HW #5, from the Round 1 playtests: nobody found the jammer without a hint, and S1 didn't
## know what the crowbar was for). A label floats over the thing it explains, showing where it is and what
## it does, then fades away after a few seconds.
##
## It's only on-screen help, so each peer decides for itself, from where its own player is: no network
## traffic and no game state. It pops up the first time your player walks into the room it's in, during a
## heist. It's drawn through furniture and walls, so it shows where the item is even when it's out of
## sight. Under a Carryable it goes for good once someone picks the item up. A restart rebuilds the rooms,
## so every hint shows again in a new run.
##
## Put it as a child of the item (or anywhere in a room, for a puzzle) and write its text in the Inspector.

## Seconds to fade out, once it has been up for show_time.
const FADE_TIME := 1.2
## A room is built while the players may still be inside the old one, a frame before a restart moves them
## out, so a hint waits this long before it can pop up.
const SETTLE := 1.0
const INK := Color(0.98, 0.93, 0.8)
const OUTLINE := Color(0.08, 0.05, 0.02)

## First line, the name of the thing.
@export var title := "Item"
## What it's for and how to use it. Wrapped to a few short lines.
@export_multiline var text := ""
## How high over this node the label floats, in metres.
@export var height := 0.6
## Seconds it stays fully shown before it fades. Longer text wants longer.
@export var show_time := 6.0

var _label: Label3D
var _room: Room
var _age := -1.0  # seconds since it popped up, or -1 before it has
var _wait := SETTLE


func _ready() -> void:
	_room = _find_room()
	_label = Label3D.new()
	_label.top_level = true  # stays upright over a tumbling item
	_label.text = "%s\n%s\n▼" % [title, text] if not text.is_empty() else "%s\n▼" % title
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true  # seen through the shelves and the desk: it shows where the item is
	_label.render_priority = 10
	_label.shaded = false
	_label.double_sided = true
	_label.font_size = 36
	_label.outline_size = 10
	_label.pixel_size = 0.0035
	_label.width = 640.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM  # the arrow sits just over the item
	_label.modulate = INK
	_label.outline_modulate = OUTLINE
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	if _is_held():
		queue_free()  # someone found it: no need to point at it any more, even if it's put down again
		return
	_label.global_position = global_position + Vector3.UP * height
	if _age < 0.0:
		_wait = maxf(_wait - delta, 0.0)
		if _wait == 0.0 and _should_pop_up():
			_age = 0.0
			_label.visible = true
		return

	_age += delta
	var alpha := clampf(1.0 - (_age - show_time) / FADE_TIME, 0.0, 1.0)
	_label.modulate.a = alpha
	_label.outline_modulate.a = alpha
	if alpha <= 0.0:
		queue_free()


func _should_pop_up() -> bool:
	if GameState.phase != GameState.Phase.PLAYING or _room == null:
		return false
	var me := _my_player()
	return me != null and _room.contains_point(me.global_position)


## This peer's own player, or null before it's spawned.
func _my_player() -> Node3D:
	for player: Node3D in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			return player
	return null


func _is_held() -> bool:
	var item := get_parent() as Carryable
	return item != null and item.holder_id != 0


func _find_room() -> Room:
	var node := get_parent()
	while node != null and not (node is Room):
		node = node.get_parent()
	return node as Room
