class_name ItemHint
extends Node3D
## A pop-up hint (HW #5, from the Round 1 playtests: nobody found the jammer without a hint, and S1 didn't
## know what the crowbar was for). A round bubble (HintBubble) floats over the thing it explains, with the
## thing's own model turning inside it, so it shows where the item is. Aim at the bubble (or the item under
## it) and it opens up to tell you what the item is and what it does.
##
## It's only on-screen help, so each peer decides for itself, from where its own player is: no network
## traffic and no game state. It pops up the first time your player walks into the room it's in, during a
## heist, if hint bubbles are on in the settings (GameSettings). Outside any room (the gadgets on the getaway
## van's bench) it pops up instead once your player comes within `reach` metres of it. It's drawn over
## everything, walls included, so it shows where the item is even when it's out of sight. It goes after show_time seconds on screen, sooner
## once it's been read (or, with stay_until_read, not before it's read: see there), and for good under a Carryable once someone picks the item up. A restart rebuilds
## the rooms, so every hint shows again in a new run; a hint outside the rooms (the van isn't rebuilt) just
## goes quiet instead of freeing itself, and wakes again at the start of the next heist.
##
## Put it as a child of the item (or anywhere in a room, for a puzzle) and write its text in the Inspector.

## A room is built while the players may still be inside the old one, a frame before a restart moves them
## out, so a hint waits this long before it can pop up.
const SETTLE := 1.0
## The crosshair counts as on the bubble within this many pixels of it, from no further than AIM_RANGE.
const AIM_SLACK := 18.0
const AIM_RANGE := 14.0
## Aimed at this long, it counts as read, and it goes AFTER_READ seconds after you look away.
const READ_TIME := 0.8
const AFTER_READ := 3.0
## Full size at this distance or nearer, smaller further off, but never under MIN_SCALE.
const NEAR := 4.0
const MIN_SCALE := 0.6
## Under the HUD and the hotbar.
const LAYER := 0
## Outside a room, an unread stay_until_read bubble fades once you're this many times `reach` away.
const AWAY_FACTOR := 2.0

## First line, the name of the thing.
@export var title := "Item"
## What it's for and how to use it. Shown when the bubble is aimed at, wrapped to a few short lines.
@export_multiline var text := ""
## How high over this node the bubble's tail points, in metres.
@export var height := 0.6
## Seconds the bubble stays up, counted only while it's on screen and not being read.
@export var show_time := 15.0
## On: the bubble doesn't time out before it's been read (HW #5 Round 2, P5: "it went too fast to read").
## It waits until it's read or the item is picked up; walk away (out of its room, or past AWAY_FACTOR × reach
## outside one) and it fades, to pop up again when you come back.
@export var stay_until_read := false
## Outside a room: how near your player has to come before it pops up, in metres.
@export var reach := 6.0
## The model drawn inside the bubble. Left empty: the parent's Model child. Neither: a question mark.
@export var icon_source: NodePath

var _room: Room
var _bubble: HintBubble
var _wait := SETTLE
var _life := 0.0
var _read_for := 0.0
var _was_read := false
var _leaving := false
var _distance := 0.0
var _retired := false


func _ready() -> void:
	_room = _find_room()
	if _room == null:
		GameState.phase_changed.connect(_on_phase_changed)


func _process(delta: float) -> void:
	if _retired:
		return
	if _is_held():
		if _room == null and _wait > 0.0:
			_wait = maxf(_wait - delta, 0.0)  # just restarted: the host's reset may not have reached us yet
			return
		_retire()  # someone found it: no need to point at it any more, even if it's put down again
		return
	if _bubble == null:
		_wait = maxf(_wait - delta, 0.0)
		if _wait == 0.0 and GameSettings.hint_bubbles() and _should_pop_up():
			_pop_up()
		return

	var on_screen := _place()
	if _leaving:
		return
	if not GameSettings.hint_bubbles() or GameState.phase != GameState.Phase.PLAYING:
		_leave()
		return

	var aimed := on_screen and _is_aimed()
	_bubble.set_aimed(aimed)
	if aimed:
		_read_for += delta
		_was_read = _was_read or _read_for >= READ_TIME
		return
	_read_for = 0.0
	if _was_read:
		_life = minf(_life, AFTER_READ)
	elif stay_until_read:
		if _walked_away():
			_put_away()
		return
	if on_screen:
		_life -= delta
		if _life <= 0.0:
			_leave()


func _pop_up() -> void:
	_life = show_time
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	_bubble = HintBubble.new()
	layer.add_child(_bubble)
	_bubble.build(title, text, _icon_model())
	_place()
	_bubble.pop_in()


func _leave() -> void:
	_leaving = true
	_bubble.set_aimed(false)
	_bubble.fade_out().finished.connect(_retire)


## Fades an unread bubble for now; it pops up again the next time _should_pop_up() holds.
func _put_away() -> void:
	_leaving = true
	_bubble.set_aimed(false)
	_bubble.fade_out().finished.connect(func() -> void:
		if _bubble != null:
			_bubble.get_parent().queue_free()  # its CanvasLayer
			_bubble = null
		_leaving = false
		_wait = SETTLE)


## Done for this run. In a room, which a restart rebuilds, that's for good; outside one, until next heist.
func _retire() -> void:
	if _room != null:
		queue_free()
		return
	_retired = true
	if _bubble != null:
		_bubble.get_parent().queue_free()  # its CanvasLayer
		_bubble = null


func _on_phase_changed(phase: GameState.Phase) -> void:
	if phase != GameState.Phase.PLAYING:
		return
	_retire()  # a bubble left over from the last run goes too
	_retired = false
	_leaving = false
	_wait = SETTLE
	_read_for = 0.0
	_was_read = false


## Puts the bubble over the item on screen. False when the item is behind the camera or off screen.
func _place() -> bool:
	var camera := get_viewport().get_camera_3d()
	var point := global_position + Vector3.UP * height
	if camera == null or camera.is_position_behind(point):
		_bubble.set_on_screen(false)
		return false
	var screen := camera.unproject_position(point)
	var on_screen := get_viewport().get_visible_rect().grow(HintBubble.BADGE).has_point(screen)
	_bubble.set_on_screen(on_screen)
	_distance = camera.global_position.distance_to(point)
	_bubble.position = screen
	_bubble.scale = Vector2.ONE * clampf(NEAR / maxf(_distance, 0.01), MIN_SCALE, 1.0)
	return on_screen


## The crosshair (the middle of the screen) on the badge, or on the line down from it to the item.
func _is_aimed() -> bool:
	if _distance > AIM_RANGE:
		return false
	var crosshair := get_viewport().get_visible_rect().size * 0.5
	var nearest := Geometry2D.get_closest_point_to_segment(crosshair, _bubble.badge_center(), _bubble.position)
	return crosshair.distance_to(nearest) <= _bubble.badge_radius() + AIM_SLACK


func _icon_model() -> Node3D:
	if not icon_source.is_empty():
		return get_node_or_null(icon_source) as Node3D
	return get_parent().get_node_or_null(^"Model") as Node3D


func _should_pop_up() -> bool:
	if GameState.phase != GameState.Phase.PLAYING:
		return false
	var me := _my_player()
	if me == null:
		return false
	if _room == null:
		return me.global_position.distance_to(global_position) <= reach
	return _room.contains_point(me.global_position)


## stay_until_read: has this peer's player left the hint behind?
func _walked_away() -> bool:
	var me := _my_player()
	if me == null:
		return false
	if _room == null:
		return me.global_position.distance_to(global_position) > reach * AWAY_FACTOR
	return not _room.contains_point(me.global_position)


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
