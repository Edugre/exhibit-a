extends Node
## Room rule for the Laser Corridor (task C3). A laser grid fills the doorway in the wall across the
## middle of the room, with a hidden switch panel (GridPanel) on each side of it.
## While anyone holds E on either panel, the grid has no power. So one player holds the near panel while
## the other crosses, then the one across holds the far panel while the first one follows.
## The Signal Jammer is the shortcut: one charge drops the grid for both of them at once, with no panel to find.
## The grid stays armed for the way back out too (HW5 balance change, from P4 and P5's Round 1 sessions: with
## the grid off after the book was taken, a saved jammer charge had no use). Once the book is taken, every
## peer shows a short notice that the grid is back on, with a crackle of power.
## While a panel is held, everyone in this room sees "power cut" under the top bar, so the one across the grid
## knows their partner has found the fuse box even though they can't see it.
## Only the host decides; the grid's and the panels' own syncs show it to the client.

const REARM_TEXT := "The laser grid is back online"
const REARM_NOTE := "The Hall of Arms is armed for the way out."
const CUT_STATUS := "Laser grid: power cut at the fuse box"
const REARM_SOUND := preload("res://assets/interior/sounds/sfx_laser_zap.wav")

@export var grid: LaserGrid
@export var switch_near: GridPanel
@export var switch_far: GridPanel

var _book_taken := false  # every peer: the notice shows once per heist


func _ready() -> void:
	GameState.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	_watch_for_book()
	_show_cut()
	if not multiplayer.is_server() or GameState.phase != GameState.Phase.PLAYING:
		return
	var held := switch_near.is_pressed or switch_far.is_pressed
	# set_powered() does nothing if the power doesn't change, so it's safe to call every frame.
	grid.set_powered(not held)


## Each peer reads the replicated artifact state for itself, so the notice needs no RPC of its own.
func _watch_for_book() -> void:
	if _book_taken or GameState.phase != GameState.Phase.PLAYING:
		return
	if GameState.artifact_state == GameState.ArtifactState.CARRIED \
			or GameState.artifact_state == GameState.ArtifactState.DROPPED:
		_book_taken = true
		var hud := get_tree().get_first_node_in_group("hud")
		if hud:
			hud.toast(REARM_TEXT, REARM_NOTE)
		var crackle := AudioStreamPlayer.new()  # not in 3D: the one who took the book is rooms away
		crackle.stream = REARM_SOUND
		crackle.volume_db = -10.0
		crackle.pitch_scale = 0.6
		crackle.bus = &"Effects"
		add_child(crackle)
		crackle.play()
		crackle.finished.connect(crackle.queue_free)


## Every peer: while a panel is held, tell whoever's in this room (both panels are synced).
func _show_cut() -> void:
	if GameState.phase != GameState.Phase.PLAYING or not (switch_near.is_pressed or switch_far.is_pressed):
		return
	var room := get_parent() as Room
	for player: Node3D in get_tree().get_nodes_in_group("players"):
		if player.is_multiplayer_authority() and (room == null or room.contains_point(player.global_position)):
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.show_status(CUT_STATUS)
			return


func _on_phase_changed(phase: GameState.Phase) -> void:
	if phase != GameState.Phase.PLAYING:
		_book_taken = false
