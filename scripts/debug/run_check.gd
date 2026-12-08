class_name RunCheck
extends Node
## The restart check, for the HW #4 feedback "reset every carried item on restart ... verify both host and
## client stay synchronized after a new run". 2.5 s into every heist (the first, and every restart), on
## both peers:
##   1. Reset checks: what every new run must start with. Nobody carries anything, every hotbar is on
##      slot 1, one jammer with full charges, one crowbar, a $0 haul, no loot pocketed, no case broken,
##      the book locked in the vault, exit gates and the vault door shut, no alert, a fresh timer.
##   2. A fingerprint of the run's shared state, built only from values the host replicates: the rooms,
##      their night staff, every loot item, case, gate and door, every carryable (who holds it, which slot,
##      which room it lies in, the jammer's charges), each player's picked slot, and the heist state.
##      The client sends its fingerprint to the host, which compares them field by field and shows MATCH,
##      or every difference, on both screens.
## Each peer writes its own log: user://verify/run_checks_host.txt and run_checks_client.txt (two instances
## on one computer share the folder).

## Long enough for the client to receive the rebuilt rooms, short enough that nobody has reached the
## lobby's items yet (the players start on the plaza).
const DELAY := 2.5
## How long the host waits for the client's fingerprint before saying it never came.
const CLIENT_WAIT := 10.0
const ROOMS_PREFIX := "/root/Main/World/Museum/Rooms/"

var _tools: DebugTools
## Run number -> fingerprint (as JSON would carry it), until both sides are in.
var _host_prints := {}
var _client_prints := {}
var _client_id := 0


func _ready() -> void:
	_tools = get_parent() as DebugTools
	GameState.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: int) -> void:
	if phase != GameState.Phase.PLAYING:
		return
	await get_tree().create_timer(DELAY).timeout
	if GameState.phase == GameState.Phase.PLAYING:
		_take()


func _take() -> void:
	var tree := get_tree()
	if DebugTools.museum(tree) == null:
		return
	var role := DebugTools.role(tree)
	var run := DebugTools.run_number(tree)
	var fingerprint := _fingerprint()
	var checks := _reset_checks()
	var passed := checks.filter(func(c: Array) -> bool: return bool(c[1])).size()
	var digest := JSON.stringify(fingerprint).md5_text().substr(0, 8)
	var layout := DebugTools.museum(tree)
	var lines := PackedStringArray(["=== %s  %s  run %d%s" % [DebugTools.stamp(), role, run,
		"  (seed %d)" % layout.last_seed if role == "host" else ""],
		"  rooms: %s" % " > ".join(fingerprint.rooms),
		"  reset checks: %d/%d pass" % [passed, checks.size()]])
	for check: Array in checks:
		lines.append("    %s  %s%s" % ["PASS" if check[1] else "FAIL", check[0], "" if (check[2] as String).is_empty() else ": " + check[2]])
	lines.append("  fingerprint %s" % digest)
	_log(lines)
	_tools.set_line("run", "Run %d reset: %d/%d pass · fingerprint %s · sync: %s" % [run, passed, checks.size(), digest,
		"waiting for the client" if role == "host" else "waiting for the host"])
	if role == "host":
		_host_prints[run] = JSON.parse_string(JSON.stringify(fingerprint))
		_compare(run)
		_expect_client(run)
	elif role == "client":
		_submit.rpc_id(1, run, JSON.stringify(fingerprint))


## Client → host: the client's fingerprint of run `run`.
@rpc("any_peer", "call_remote", "reliable")
func _submit(run: int, json: String) -> void:
	if not multiplayer.is_server():
		return
	_client_id = multiplayer.get_remote_sender_id()
	var parsed: Variant = JSON.parse_string(json)
	if parsed is Dictionary:
		_client_prints[run] = parsed
		_compare(run)


## Host → client: how the comparison came out, for the client's overlay and log.
@rpc("authority", "call_remote", "reliable")
func _show_result(run: int, text: String, details: PackedStringArray) -> void:
	var lines := PackedStringArray(["=== %s  client  run %d sync with the host: %s" % [DebugTools.stamp(), run, text]])
	for line in details:
		lines.append("    " + line)
	_log(lines)
	_update_sync_line(text)


func _expect_client(run: int) -> void:
	await get_tree().create_timer(CLIENT_WAIT).timeout
	if _host_prints.has(run):
		_host_prints.erase(run)
		var text := "NO CLIENT FINGERPRINT for run %d within %d s (did the client get this run's rooms?)" % [run, int(CLIENT_WAIT)]
		_log(PackedStringArray(["=== %s  host  run %d sync: %s" % [DebugTools.stamp(), run, text]]))
		_update_sync_line("no client fingerprint")


## Host: once both fingerprints of a run are in, compares every field.
func _compare(run: int) -> void:
	if not _host_prints.has(run) or not _client_prints.has(run):
		return
	var host: Dictionary = _host_prints[run]
	var client: Dictionary = _client_prints[run]
	_host_prints.erase(run)
	_client_prints.erase(run)
	var details := PackedStringArray()
	var fields := 0
	for section: String in host.keys() + client.keys().filter(func(k: Variant) -> bool: return not host.has(k)):
		var a: Variant = host.get(section)
		var b: Variant = client.get(section)
		if a is Dictionary and b is Dictionary:
			var keys: Array = (a as Dictionary).keys()
			for k: Variant in (b as Dictionary).keys():
				if not keys.has(k):
					keys.append(k)
			keys.sort()
			for k: Variant in keys:
				fields += 1
				_diff(details, "%s %s" % [section, k], (a as Dictionary).get(k), (b as Dictionary).get(k))
		else:
			fields += 1
			_diff(details, section, a, b)
	var text := "MATCH (%d fields)" % fields if details.is_empty() else "MISMATCH in %d of %d fields" % [details.size(), fields]
	var lines := PackedStringArray(["=== %s  host  run %d sync with the client: %s" % [DebugTools.stamp(), run, text]])
	for line in details:
		lines.append("    " + line)
	_log(lines)
	_update_sync_line(text)
	if _client_id != 0:
		_show_result.rpc_id(_client_id, run, text, details)


func _diff(details: PackedStringArray, field: String, a: Variant, b: Variant) -> void:
	var ja := JSON.stringify(a)
	var jb := JSON.stringify(b)
	if ja != jb:
		details.append("%s: host %s, client %s" % [field, "missing" if a == null else ja, "missing" if b == null else jb])


func _update_sync_line(text: String) -> void:
	var current: String = _tools._lines.get("run", "")
	if current.is_empty():
		return
	_tools.set_line("run", current.get_slice(" · sync: ", 0) + " · sync: " + text)


func _log(lines: PackedStringArray) -> void:
	DebugTools.append_lines("run_checks_%s.txt" % DebugTools.role(get_tree()), lines)
	print("\n".join(lines))


# --- What a new run must start with ---------------------------------------------------

## [description, passed, detail] for each rule.
func _reset_checks() -> Array[Array]:
	var tree := get_tree()
	var out: Array[Array] = []
	var items := _carryables()

	var held := PackedStringArray()
	for item in items:
		if item.holder_id != 0:
			held.append("%s held by peer %d in slot %d" % [item.display_name, item.holder_id, item.slot + 1])
	out.append(["nobody carries an item (every hotbar empty)", held.is_empty(), ", ".join(held)])

	var slots := PackedStringArray()
	for player: Node in tree.get_nodes_in_group("players"):
		if int(player.get("selected_slot")) != 0:
			slots.append("player %s on slot %d" % [player.name, int(player.get("selected_slot")) + 1])
	out.append(["every player has hotbar slot 1 picked", slots.is_empty(), ", ".join(slots)])

	var jammers: Array = []
	var crowbars := 0
	for item in items:
		if item is JammerPickup:
			jammers.append(item)
		elif item is Crowbar:
			crowbars += 1
	var charges := PackedStringArray()
	for jammer: JammerPickup in jammers:
		charges.append(str(jammer.charges))
	out.append(["one jammer, with %d charges" % JammerPickup.MAX_CHARGES,
		jammers.size() == 1 and (jammers[0] as JammerPickup).charges == JammerPickup.MAX_CHARGES,
		"%d jammers, charges %s" % [jammers.size(), "/".join(charges)]])

	out.append(["one crowbar", crowbars == 1, "%d crowbars" % crowbars])

	out.append(["the haul is $0", GameState.loot_total == 0, "$%d" % GameState.loot_total])

	var taken := PackedStringArray()
	var broken := PackedStringArray()
	var gates := PackedStringArray()
	var doors := PackedStringArray()
	var layout := DebugTools.museum(tree)
	for room in layout.get_rooms():
		for loot: Loot in _under(room, func(n: Node) -> bool: return n is Loot):
			if loot.taken:
				taken.append(loot.display_name)
		for case: DisplayCase in _under(room, func(n: Node) -> bool: return n is DisplayCase):
			if case.broken:
				broken.append(_short(case))
		for gate: RoomGate in _under(room, func(n: Node) -> bool: return n is RoomGate):
			if gate.is_open != gate.starts_open:
				gates.append("%s is %s" % [_short(gate), "open" if gate.is_open else "shut"])
		for door: VaultDoor in _under(room, func(n: Node) -> bool: return n is VaultDoor):
			if door.is_open:
				doors.append(_short(door))
	out.append(["no loot pocketed", taken.is_empty(), ", ".join(taken)])
	out.append(["no display case broken", broken.is_empty(), ", ".join(broken)])
	out.append(["the book is locked in the vault",
		GameState.artifact_state == GameState.ArtifactState.LOCKED and GameState.artifact_holder == 0,
		"%s, holder %d" % [GameState.ArtifactState.keys()[GameState.artifact_state], GameState.artifact_holder]])
	out.append(["exit gates as at the start (shut unless always open)", gates.is_empty(), ", ".join(gates)])
	out.append(["the vault door is shut", doors.is_empty(), ", ".join(doors)])
	out.append(["no alert", not GameState.guard_alerted, ""])
	out.append(["the timer restarted", GameState.time_left >= GameState.heist_duration - DELAY - 3.0,
		"%s left of %s" % [DebugTools.clock(GameState.time_left), DebugTools.clock(GameState.heist_duration)]])
	return out


# --- The fingerprint -------------------------------------------------------------------------

func _fingerprint() -> Dictionary:
	var tree := get_tree()
	var rooms: Array = []
	var staff := {}
	var loot := {}
	var cases := {}
	var gates := {}
	var doors := {}
	var layout := DebugTools.museum(tree)
	for room in layout.get_rooms():
		rooms.append(str(room.name))
		var names: Array = []
		for child in room.get_children():
			if child is Staff:
				names.append(str(child.name))
		names.sort()
		staff[str(room.name)] = names
		for item: Loot in _under(room, func(n: Node) -> bool: return n is Loot):
			loot[_short(item)] = "%s%s" % [item.display_name, " (taken)" if item.taken else ""]
		for case: DisplayCase in _under(room, func(n: Node) -> bool: return n is DisplayCase):
			cases[_short(case)] = case.broken
		for gate: RoomGate in _under(room, func(n: Node) -> bool: return n is RoomGate):
			gates[_short(gate)] = gate.is_open
		for door: VaultDoor in _under(room, func(n: Node) -> bool: return n is VaultDoor):
			doors[_short(door)] = door.is_open
	var items := {}
	for item in _carryables():
		var entry := {
			"holder": item.holder_id,
			"slot": item.slot,
			"room": DebugTools.room_at(tree, item.global_position) if item.holder_id == 0 else "held",
		}
		if item is JammerPickup:
			entry["charges"] = (item as JammerPickup).charges
		items[_short(item)] = entry
	var players := {}
	for player: Node in tree.get_nodes_in_group("players"):
		var held: Array = Carryable.held_by(tree, str(player.name).to_int()).map(func(i: Carryable) -> String: return i.display_name)
		held.sort()
		players[str(player.name)] = {"selected_slot": player.get("selected_slot"), "holding": held}
	return {
		"rooms": rooms,
		"staff": staff,
		"loot": loot,
		"cases": cases,
		"gates": gates,
		"vault_door": doors,
		"items": items,
		"players": players,
		"game": {
			"phase": GameState.Phase.keys()[GameState.phase],
			"artifact": GameState.ArtifactState.keys()[GameState.artifact_state],
			"artifact_holder": GameState.artifact_holder,
			"haul": GameState.loot_total,
			"duration": GameState.heist_duration,
			"alert": GameState.guard_alerted,
		},
	}


func _carryables() -> Array[Carryable]:
	var found: Array[Carryable] = []
	for item: Carryable in get_tree().get_nodes_in_group("carryables"):
		if not item.is_queued_for_deletion():
			found.append(item)
	return found


func _under(root: Node, test: Callable) -> Array:
	return DebugTools.find_all(root, test)


func _short(node: Node) -> String:
	return str(node.get_path()).trim_prefix(ROOMS_PREFIX).trim_prefix("/root/Main/World/")
