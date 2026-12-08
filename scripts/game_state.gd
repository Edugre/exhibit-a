extends Node
## Autoload "GameState": heist phase, countdown, artifact/alert status, and outcome.
## The host runs these rules and broadcasts every change; clients only display them.
## Other systems report events through the host-only API below.

signal phase_changed(phase: Phase)
## Host only. Fired at the start of every heist so level objects can reset
## themselves (door closed, puzzle unsolved...). respawn_players is true on a restart.
signal heist_reset(respawn_players: bool)

enum Phase { LOBBY, PLAYING, WON, LOST }
enum ArtifactState { LOCKED, AVAILABLE, CARRIED, DROPPED, DELIVERED }

## The timer rule (task A4): every heist gets BASE_DURATION, plus TIME_PER_ROOM for each pool room
## in this run, since a longer museum is a longer walk and more guards to get past.
const BASE_DURATION := 180.0  # seconds; set to ~20 temporarily to test the timeout
const TIME_PER_ROOM := 30.0
const TIME_UP_REASON := "Time's up. The museum opened."
## In a catch's end reason, stands for whoever was caught. Each peer reads it as "you" or "your partner"
## (end_text), so one reason, sent once, reads right on both screens.
const CAUGHT_WHO := "{who}"
const TIME_SYNC_INTERVAL := 0.5

var phase: Phase = Phase.LOBBY
## This heist's full time, set by the host when it starts. Synced, so the end screen can work out the time taken.
var heist_duration := BASE_DURATION
var time_left := BASE_DURATION
var end_reason := ""
var artifact_state: ArtifactState = ArtifactState.LOCKED
var artifact_holder := 0  # peer id carrying the artifact, 0 if nobody
var guard_alerted := false
## The team's haul (stretch goal: scoring): dollars of loot pocketed this heist, by either player. It only
## counts if they get away with the book; the end card says what happened to it. Synced.
var loot_total := 0
## The peer a guard caught, for the end card. Synced. 0 when nobody was caught.
var caught_peer := 0

var _time_sync := 0.0


func _ready() -> void:
	NetworkManager.host_disconnected.connect(_reset_local)


func _process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	time_left = maxf(time_left - delta, 0.0)  # every peer ticks, for a smooth display
	if not multiplayer.is_server():
		return
	_time_sync += delta
	if _time_sync >= TIME_SYNC_INTERVAL:
		_time_sync = 0.0
		_sync_time.rpc(time_left)  # host corrects any drift on the client
	if time_left <= 0.0:
		end_heist(false, TIME_UP_REASON)


# --- Host-only API: other systems report events here ----------------------

func start_heist(respawn_players := false) -> void:
	if not multiplayer.is_server():
		return
	_apply_state.rpc(Phase.PLAYING, heist_duration, "", ArtifactState.LOCKED, 0, false)
	_set_loot.rpc(0)
	_set_caught.rpc(0)
	heist_reset.emit(respawn_players)  # on a restart the museum builds the new run here
	_set_duration.rpc(_duration_for_run())


## A guard caught `peer_id`. `reason` says who and where, with CAUGHT_WHO for the player.
func catch(peer_id: int, reason: String) -> void:
	if not multiplayer.is_server() or phase != Phase.PLAYING:
		return
	_set_caught.rpc(peer_id)  # sent first, on the same reliable channel, so the end card has it
	end_heist(false, reason)


func end_heist(won: bool, reason: String) -> void:
	if not multiplayer.is_server() or phase != Phase.PLAYING:
		return
	var result := Phase.WON if won else Phase.LOST
	_apply_state.rpc(result, time_left, reason, artifact_state, artifact_holder, guard_alerted)


func stop_heist() -> void:
	## Partner left: back to waiting.
	if not multiplayer.is_server():
		return
	_apply_state.rpc(Phase.LOBBY, heist_duration, "", ArtifactState.LOCKED, 0, false)


func set_artifact(state: ArtifactState, holder: int = 0) -> void:
	if not multiplayer.is_server():
		return
	_apply_state.rpc(phase, time_left, end_reason, state, holder, guard_alerted)


## A guard reports a change in her own `alerted`. The alert stays up while any guard is still alerted,
## so one guard calming down doesn't hide another one's chase.
func set_alert(alerted: bool) -> void:
	if not multiplayer.is_server():
		return
	if not alerted:
		for guard in get_tree().get_nodes_in_group("guards"):
			if guard.alerted:
				alerted = true
				break
	if alerted == guard_alerted:
		return
	_apply_state.rpc(phase, time_left, end_reason, artifact_state, artifact_holder, alerted)


## Loot reports a pocketed item. Only while the heist is on.
func add_loot(value: int) -> void:
	if not multiplayer.is_server() or phase != Phase.PLAYING:
		return
	_set_loot.rpc(loot_total + value)


# --- Any peer ---------------------------------------------------------------

## The end reason as this peer should read it: a catch says "you" or "your partner".
func end_text() -> String:
	var who := "you" if caught_peer == multiplayer.get_unique_id() else "your partner"
	return end_reason.replace(CAUGHT_WHO, who)


func request_restart() -> void:
	_request_restart.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _request_restart() -> void:
	if not multiplayer.is_server():
		return
	if phase != Phase.WON and phase != Phase.LOST:
		return
	start_heist(true)


# --- Replication ------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_state(new_phase: int, new_time: float, reason: String, new_artifact: int, holder: int, alerted: bool) -> void:
	var phase_did_change := new_phase != phase
	phase = new_phase as Phase
	time_left = new_time
	end_reason = reason
	artifact_state = new_artifact as ArtifactState
	artifact_holder = holder
	guard_alerted = alerted
	if phase_did_change:
		phase_changed.emit(phase)


@rpc("authority", "call_local", "reliable")
func _set_loot(total: int) -> void:
	loot_total = total


@rpc("authority", "call_local", "reliable")
func _set_caught(peer_id: int) -> void:
	caught_peer = peer_id


## Host only. How long this run gets: the base time plus time for each pool room the museum built.
func _duration_for_run() -> float:
	var museum := get_tree().get_first_node_in_group("museum") as MuseumLayout
	var rooms := museum.last_order.size() if museum else 0
	return BASE_DURATION + TIME_PER_ROOM * rooms


@rpc("authority", "call_local", "reliable")
func _set_duration(seconds: float) -> void:
	heist_duration = seconds
	time_left = seconds


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync_time(host_time: float) -> void:
	time_left = host_time


func _reset_local() -> void:
	var phase_did_change := phase != Phase.LOBBY
	phase = Phase.LOBBY
	heist_duration = BASE_DURATION
	time_left = BASE_DURATION
	end_reason = ""
	artifact_state = ArtifactState.LOCKED
	artifact_holder = 0
	guard_alerted = false
	loot_total = 0
	caught_peer = 0
	if phase_did_change:
		phase_changed.emit(phase)


# --- Debug shortcuts for testing: host only, debug builds only (running from the editor). An exported
# release build ignores them. Listed in the README under "Debug shortcuts".

func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not multiplayer.is_server() or phase != Phase.PLAYING:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F1:
			end_heist(true, "Debug: artifact delivered.")
		KEY_F2:
			end_heist(false, "Debug: caught by the guard.")
		KEY_F3:
			set_alert(not guard_alerted)
		KEY_F4:
			set_artifact(ArtifactState.CARRIED, multiplayer.get_unique_id())  # lets you try the drop zone
