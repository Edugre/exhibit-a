class_name GuardWatch
extends Node
## Two checks for the HW #4 feedback "retest guard movement through doorframes and puzzle areas". Host
## only: guards only think on the host, and only the host bakes the rooms' navmeshes.
##
## Path check: about 2 s after every build (once every room has its navmesh and the librarian has her
## route), F7 at any time, or headless with `-- --path-check`. It asks the navigation server for every
## path a guard is meant to walk: each room from entry to exit, each doorway into the next room, each
## night staff's patrol loop, and every leg of the librarian's route. A path that doesn't arrive is a
## problem, unless a shut exit gate stands in the way (expected until it opens). Then it sweeps a capsule
## the size of a guard's body along every arriving path, so a path through a gap the body can't fit
## (the HW #4 bug: furniture, doorway corners) shows up as a hit, naming what's in the way. A path the
## full body only brushes (the navmesh is baked on a 0.25 m grid, so its corners can come a few cm closer
## than its 0.5 m radius) is swept again with a body 0.1 m thinner: if that one passes, it's listed as a
## brush (she slides past it), not a problem.
## Written to user://verify/path_check.txt.
##
## Stuck log: while a heist runs, a guard who is trying to walk (has somewhere to go, isn't stopping to
## look) but moves less than 0.3 m in 1.5 s is logged as stuck, and again when she gets going, with how
## long it lasted. Written to user://verify/guard_stuck.csv.

const KEY := KEY_F7
## After every room has its navmesh: long enough for the map to join the rooms up and the librarian to
## take her route (boss.gd waits 1.2 s).
const SETTLE := 2.0
const READY_TIMEOUT := 15.0
## The librarian's route turns this far inside each doorway (boss.gd ROUTE_INSET).
const ROUTE_INSET := 1.5
## A guard's body (guard.tscn, staff.tscn): a capsule of radius 0.4. The swept capsule is lifted off the
## floor so the floor, door sills and small steps under it don't count as hits.
const BODY_RADIUS := 0.4
## The second, thinner sweep that tells a brush from a body that doesn't fit.
const SLIDE_RADIUS := 0.3
const BODY_HEIGHT := 1.3
const BODY_LIFT := 0.35
## Guards collide with the world only (layer 1).
const WORLD_MASK := 1
const CHECKS_PER_FRAME := 6
const STUCK_TIME := Guard.STUCK_TIME
const STUCK_DISTANCE := Guard.STUCK_DISTANCE
const PATH_FILE := "path_check.txt"
const STUCK_FILE := "guard_stuck.csv"
const STUCK_HEADER := "stamp,run,guard,kind,state,room,x,z,target_x,target_z,timer,seconds_stuck,ended"
const ROOMS_PREFIX := "/root/Main/World/Museum/Rooms/"

var _tools: DebugTools
var _batch := false
var _rooms_key := ""
var _waiting := false
var _settled := 0.0
var _checking := false
## Guard instance id -> {guard, anchor, time, event}
var _watch := {}
var _stuck_count := 0
var _longest := 0.0
## Patrol soak only: guard label -> {walked, last, rooms (label -> seconds spent there)}
var _coverage := {}
var _soaking := false


func _ready() -> void:
	_tools = get_parent() as DebugTools


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY:
		return
	get_viewport().set_input_as_handled()
	if not _is_host():
		print("The guard path check runs on the host.")
		return
	run_check("run %d, F7" % DebugTools.run_number(get_tree()))


func _is_host() -> bool:
	return DebugTools.role(get_tree()) == "host"


func _physics_process(delta: float) -> void:
	if not _is_host():
		return
	if not _batch:
		_follow_builds(delta)
	_monitor(delta)


# --- Path check ------------------------------------------------------------------

## Starts a check a moment after each new build has its navmeshes.
func _follow_builds(delta: float) -> void:
	var layout := DebugTools.museum(get_tree())
	if layout == null:
		return
	var rooms := layout.get_rooms()
	var key := ",".join(rooms.map(func(r: Room) -> String: return str(r.name)))
	if key != _rooms_key:
		_rooms_key = key
		_waiting = not rooms.is_empty()
		_settled = 0.0
		_stuck_count = 0
		_longest = 0.0
		_tools.set_line("stuck", "")
		return
	if not _waiting or not _all_baked(rooms):
		return
	_settled += delta
	if (_settled >= SETTLE and _boss_ready()) or _settled >= READY_TIMEOUT:
		_waiting = false
		run_check("run %d, automatic after the build" % DebugTools.run_number(get_tree()))


func _all_baked(rooms: Array[Room]) -> bool:
	return rooms.all(func(r: Room) -> bool: return r.nav_region.navigation_mesh.get_polygon_count() > 0)


func _boss_ready() -> bool:
	var boss := get_tree().get_first_node_in_group("boss") as Guard
	return boss == null or boss._nav_ready


## Checks every guard path in the current build, a few per physics frame. Returns {problems, checks}.
func run_check(label: String) -> Dictionary:
	if _checking:
		return {"problems": 0, "checks": 0}
	_checking = true
	(_tools.get_node(^"FrameTime") as FrameTimeLogger).note("guard path check ran")
	var layout := DebugTools.museum(get_tree())
	var rooms: Array[Room] = []
	if layout:
		rooms = layout.get_rooms()
	if rooms.is_empty():
		_checking = false
		print("Path check: no rooms built yet.")
		return {"problems": 0, "checks": 0}
	var key := ",".join(rooms.map(func(r: Room) -> String: return str(r.name)))
	var map := rooms[0].get_world_3d().navigation_map
	var jobs := _jobs(rooms)
	var problems := PackedStringArray()
	var expected := PackedStringArray()
	var movable := PackedStringArray()
	var brushes := PackedStringArray()
	var done := 0
	var interrupted := false
	for job: Dictionary in jobs:
		if done % CHECKS_PER_FRAME == 0:
			await get_tree().physics_frame  # direct space queries belong in the physics step
			if ",".join(layout.get_rooms().map(func(r: Room) -> String: return str(r.name))) != key:
				interrupted = true  # a restart rebuilt the museum under us
				break
		done += 1
		var space := rooms[0].get_world_3d().direct_space_state
		var result := _check(map, space, job)
		match result.status:
			"problem":
				problems.append("%s: %s" % [job.what, result.detail])
			"expected":
				expected.append("%s: %s" % [job.what, result.detail])
			"movable":
				movable.append("%s: %s" % [job.what, result.detail])
			"brush":
				brushes.append("%s: %s" % [job.what, result.detail])
	_checking = false
	var summary := "%d paths checked: %d problems, %d blocked by a shut gate (expected), %d brushing a corner, %d with a loose item in the way" % [
		done, problems.size(), expected.size(), brushes.size(), movable.size()]
	if interrupted:
		summary = "INTERRUPTED by a rebuild after %d of %d paths. " % [done, jobs.size()] + summary
	var lines := PackedStringArray(["=== %s  %s  run %d (seed %d)  %s" % [DebugTools.stamp(), label,
		DebugTools.run_number(get_tree()), layout.last_seed, " > ".join(rooms.map(func(r: Room) -> String: return DebugTools.room_label(r)))],
		"  " + summary])
	for line in problems:
		lines.append("  PROBLEM   " + line)
	for line in brushes:
		lines.append("  brush     " + line)
	for line in movable:
		lines.append("  item      " + line)
	for line in expected:
		lines.append("  expected  " + line)
	DebugTools.append_lines(PATH_FILE, lines)
	print("\n".join(lines))
	_tools.set_line("paths", "Path check run %d: %d problems / %d paths (F7 reruns)" % [
		DebugTools.run_number(get_tree()), problems.size(), done])
	return {"problems": problems.size(), "checks": done}


## Every path a guard is meant to walk in this build.
func _jobs(rooms: Array[Room]) -> Array[Dictionary]:
	var jobs: Array[Dictionary] = []
	for i in rooms.size():
		var room := rooms[i]
		var label := DebugTools.room_label(room)
		if room.exit:
			var entry_in := room.global_transform * Vector3(0.0, 0.0, -ROUTE_INSET)
			var exit_in := room.global_transform * (room.exit.position + Vector3(0.0, 0.0, ROUTE_INSET))
			jobs.append(_job("%s: entry to exit" % label, entry_in, exit_in, ""))
			if i + 1 < rooms.size():
				var next := rooms[i + 1]
				var next_in := next.global_transform * Vector3(0.0, 0.0, -ROUTE_INSET)
				var shut := not next.entry_open
				jobs.append(_job("%s to %s doorway" % [label, DebugTools.room_label(next)], exit_in, next_in,
					"the exit gate is shut" if shut else ""))
		for child in room.get_children():
			if child is Guard and not child.is_in_group("boss"):
				_add_loop(jobs, rooms, "%s/%s" % [label, child.name], child as Guard, false)
	var boss := get_tree().get_first_node_in_group("boss") as Guard
	if boss:
		_add_loop(jobs, rooms, "librarian", boss, true)
	return jobs


## A guard's patrol: from where she starts to her first point, then round the loop. The librarian's route
## goes out and back over the same legs, so a leg already listed is skipped.
func _add_loop(jobs: Array[Dictionary], rooms: Array[Room], who: String, guard: Guard, dedupe: bool) -> void:
	var points: Array[Vector3] = guard._waypoints
	if points.is_empty():
		return
	var layers := guard.agent.navigation_layers
	jobs.append(_job("%s: start to point 1" % who, guard._start_transform.origin, points[0],
		_gate_between(rooms, guard._start_transform.origin, points[0], layers), layers))
	var seen := {}
	for k in points.size():
		var a := points[k]
		var b := points[(k + 1) % points.size()]
		if dedupe:
			var ends := ["%.1f,%.1f" % [a.x, a.z], "%.1f,%.1f" % [b.x, b.z]]
			ends.sort()
			if seen.has(str(ends)):
				continue
			seen[str(ends)] = true
		var where := "%s to %s" % [DebugTools.room_at(get_tree(), a), DebugTools.room_at(get_tree(), b)]
		jobs.append(_job("%s: point %d to %d (%s)" % [who, k + 1, (k + 1) % points.size() + 1, where], a, b,
			_gate_between(rooms, a, b, layers), layers))


func _job(what: String, from: Vector3, to: Vector3, blocked_ok: String,
		layers := Room.DEFAULT_NAV_LAYER) -> Dictionary:
	return {"what": what, "from": from, "to": to, "blocked_ok": blocked_ok, "layers": layers}


## Why a path from a to b may be blocked on purpose: a shut gate in a doorway between their rooms that
## this guard (her navigation `layers`) has no way through. The librarian's wicket links don't count.
func _gate_between(rooms: Array[Room], a: Vector3, b: Vector3, layers: int) -> String:
	var ia := -1
	var ib := -1
	for i in rooms.size():
		if rooms[i].contains_point(a):
			ia = i
		if rooms[i].contains_point(b):
			ib = i
	if ia < 0 or ib < 0:
		return ""
	for j in range(mini(ia, ib) + 1, maxi(ia, ib) + 1):
		var link := rooms[j].entry_link
		if link != null and (not link.enabled or (link.navigation_layers & layers) == 0):
			return "the %s exit gate is shut" % DebugTools.room_label(rooms[j - 1])
	return ""


## One path: does it arrive, and does a guard's body fit along it?
func _check(map: RID, space: PhysicsDirectSpaceState3D, job: Dictionary) -> Dictionary:
	var from: Vector3 = job.from
	var to: Vector3 = job.to
	var path := NavigationServer3D.map_get_path(map, from, to, true, job.layers)
	if path.is_empty():
		return _blocked(job, "no path at all")
	if path[0].distance_to(from) > Guard.REACH_SLACK:
		return {"status": "problem", "detail": "the start (%s) is %.1f m from the navmesh" % [_xz(from), path[0].distance_to(from)]}
	var short := path[path.size() - 1].distance_to(to)
	if short > Guard.REACH_SLACK:
		return _blocked(job, "the path stops %.1f m short, at %s" % [short, _xz(path[path.size() - 1])])
	var brush := {}
	for k in path.size() - 1:
		var hit := _sweep(space, path[k], path[k + 1], BODY_RADIUS)
		if hit.is_empty():
			continue
		var collider: Object = hit.collider
		var what := _name_of(collider)
		if collider is RigidBody3D:
			return {"status": "movable", "detail": "%s lies in the way at %s" % [what, _xz(hit.at)]}
		if _sweep(space, path[k], path[k + 1], SLIDE_RADIUS).is_empty():
			if brush.is_empty():
				brush = {"status": "brush", "detail": "the body brushes %s at %s" % [what, _xz(hit.at)]}
			continue
		return {"status": "problem", "detail": "a guard's body doesn't fit past %s at %s" % [what, _xz(hit.at)]}
	return brush if not brush.is_empty() else {"status": "ok", "detail": ""}


func _blocked(job: Dictionary, detail: String) -> Dictionary:
	if not (job.blocked_ok as String).is_empty():
		return {"status": "expected", "detail": "%s (%s)" % [detail, job.blocked_ok]}
	return {"status": "problem", "detail": detail}


## Sweeps a guard capsule of `radius` from a to b. {} if nothing is in the way, else {collider, at}.
func _sweep(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, radius: float) -> Dictionary:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = BODY_HEIGHT
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = WORLD_MASK
	var skip: Array[RID] = []
	for player: CollisionObject3D in get_tree().get_nodes_in_group("players"):
		skip.append(player.get_rid())  # players are on layer 1 too, but they're not the room
	params.exclude = skip
	var lift := Vector3.UP * (BODY_LIFT + BODY_HEIGHT / 2.0)
	params.transform = Transform3D(Basis(), a + lift)
	params.motion = b - a
	var fractions := space.cast_motion(params)
	if fractions[1] >= 1.0:
		return {}
	params.transform = Transform3D(Basis(), a + lift + (b - a) * fractions[1])
	params.motion = Vector3.ZERO
	var info := space.get_rest_info(params)
	var collider: Object = instance_from_id(info.collider_id) if info.has("collider_id") else null
	return {"collider": collider, "at": params.transform.origin}


func _name_of(collider: Object) -> String:
	if collider is Node:
		return str((collider as Node).get_path()).trim_prefix(ROOMS_PREFIX)
	return "something (no collider reported)"


static func _xz(point: Vector3) -> String:
	return "(%.1f, %.1f)" % [point.x, point.z]


# --- Headless batch ------------------------------------------------------------------

## `godot --headless --path . -- --path-check[=seed,seed,...] [--patrol-soak[=seconds]]`: hosts an empty
## game, builds each seed's museum, checks it with the gates as at the start and again with every gate and
## the vault door open (the way back), then quits with exit code 0 (no problems) or 1. With --patrol-soak,
## each seed also runs an empty heist (no players): the first half with the gates as at the start, the
## second with them open, while the stuck log watches the guards patrol. Stuck events count as problems.
func run_batch(arg: String) -> void:
	_batch = true
	var layout := DebugTools.museum(get_tree())
	var seeds := _batch_seeds(layout, arg)
	if NetworkManager.host_game() != OK and NetworkManager.host_game(NetworkManager.DEFAULT_PORT + 11) != OK:
		printerr("Path check: couldn't host (is the game already running?).")
		get_tree().quit(2)
		return
	var total := 0
	var report := PackedStringArray()
	for seed_value in seeds:
		layout.debug_seed = seed_value
		layout.build()
		var order := " > ".join(layout._names(layout.last_order))
		if not await _wait_ready(layout):
			total += 1
			report.append("seed %d: the rooms never got their navmesh" % seed_value)
			continue
		var at_start := await run_check("seed %d, gates as at the start" % seed_value)
		_open_everything(layout)
		for i in 20:
			await get_tree().physics_frame  # the map takes the opened links in on its next sync
		var way_back := await run_check("seed %d, every gate and the vault door open (the way back)" % seed_value)
		total += at_start.problems + way_back.problems
		report.append("seed %d (pool rooms %s): %d problems at the start, %d on the way back, %d paths" % [
			seed_value, order, at_start.problems, way_back.problems, at_start.checks + way_back.checks])
		var soak := DebugTools.patrol_soak_seconds()
		if soak > 0.0:
			var stuck := await _patrol_soak(layout, soak)
			total += stuck
			report.append("seed %d: patrol soak %d s, no players: %d stuck events (longest %.1f s)" % [
				seed_value, int(soak), stuck, _longest])
	print("\n=== Path check summary (%s)" % ProjectSettings.globalize_path(DebugTools.LOG_DIR.path_join(PATH_FILE)))
	for line in report:
		print("  " + line)
	print("  %s" % ("NO PROBLEMS" if total == 0 else "%d PROBLEMS" % total))
	get_tree().quit(1 if total > 0 else 0)


## The seeds to check: those given, or 42 (the playtest seed) plus the first seeds that bring in each
## pool room 42 leaves out, so every room gets checked.
func _batch_seeds(layout: MuseumLayout, arg: String) -> PackedInt32Array:
	var seeds := PackedInt32Array()
	if arg != "all":
		for part in arg.split(",", false):
			if part.strip_edges().is_valid_int():
				seeds.append(part.strip_edges().to_int())
		return seeds
	seeds.append(42)
	var covered := {}
	for index in layout._pick(42):
		covered[index] = true
	var pool := RoomCatalog.available_pool()
	for candidate in range(1, 5000):
		if covered.size() >= pool.size():
			break
		var order := layout._pick(candidate)
		if Array(order).any(func(index: int) -> bool: return not covered.has(index)):
			seeds.append(candidate)
			for index in order:
				covered[index] = true
	return seeds


## Batch only, on an empty game: runs a heist with nobody in it for `seconds` (half with the gates as at
## the start, half with them open) and returns how many times a guard got stuck.
func _patrol_soak(layout: MuseumLayout, seconds: float) -> int:
	_stuck_count = 0
	_longest = 0.0
	_coverage = {}
	GameState.start_heist()  # resets the gates and puts every guard on patrol
	_soaking = true
	await get_tree().create_timer(seconds / 2.0).timeout
	_open_everything(layout)
	await get_tree().create_timer(seconds / 2.0).timeout
	_soaking = false
	GameState.stop_heist()  # the stuck log closes any open event as the heist ends
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lines := PackedStringArray(["=== %s  seed %d patrol soak %d s (half with the gates as at the start, half open): %d stuck events (longest %.1f s), see %s" % [
		DebugTools.stamp(), layout.last_seed, int(seconds), _stuck_count, _longest, STUCK_FILE]])
	var all_rooms := layout.get_rooms().map(func(r: Room) -> String: return DebugTools.room_label(r))
	for who: String in _coverage.keys():
		var c: Dictionary = _coverage[who]
		var visited := PackedStringArray()
		var missed := PackedStringArray()
		for room: String in all_rooms:
			if (c.rooms as Dictionary).has(room):
				visited.append("%s %d s" % [room, int(c.rooms[room])])
			elif who == "librarian":
				missed.append(room)  # her route covers every room; staff keep to their own
		lines.append("  %s walked %d m: %s%s" % [who, int(c.walked), ", ".join(visited),
			"" if missed.is_empty() else "; NEVER IN: " + ", ".join(missed)])
	DebugTools.append_lines(PATH_FILE, lines)
	print("
".join(lines))
	return _stuck_count


## Patrol soak: how far each guard walks and how long she spends in each room.
func _cover(guard: Guard, delta: float) -> void:
	var who := _guard_label(guard)
	if not _coverage.has(who):
		_coverage[who] = {"walked": 0.0, "last": guard.global_position, "rooms": {}}
	var c: Dictionary = _coverage[who]
	c.walked += _flat(guard.global_position - (c.last as Vector3))
	c.last = guard.global_position
	var room := DebugTools.room_at(get_tree(), guard.global_position)
	c.rooms[room] = (c.rooms as Dictionary).get(room, 0.0) + delta


## Waits for a fresh build: every room baked, the map settled, and the librarian on her new route.
func _wait_ready(layout: MuseumLayout) -> bool:
	for i in 3:
		await get_tree().physics_frame  # the librarian notices the new rooms and stops
	var waited := 0.0
	var settled := 0.0
	while waited < READY_TIMEOUT:
		await get_tree().physics_frame
		var step := get_physics_process_delta_time()
		waited += step
		var rooms := layout.get_rooms()
		settled = settled + step if not rooms.is_empty() and _all_baked(rooms) else 0.0
		if settled >= SETTLE and _boss_ready():
			return true
	return false


## Batch only, on an empty game: every exit gate and the vault door open, as on the way back out.
func _open_everything(layout: MuseumLayout) -> void:
	for gate: RoomGate in get_tree().get_nodes_in_group("room_gates"):
		if gate.is_current():
			gate.open()
	for room in layout.get_rooms():
		for door in DebugTools.find_all(room, func(n: Node) -> bool: return n is VaultDoor):
			(door as VaultDoor).is_open = true


# --- Stuck log -------------------------------------------------------------------------

func _monitor(delta: float) -> void:
	for id in _watch.keys():
		if not is_instance_valid(_watch[id].guard):
			_close(_watch[id], "the room was rebuilt")
			_watch.erase(id)
	if GameState.phase != GameState.Phase.PLAYING:
		for w: Dictionary in _watch.values():
			_close(w, "the heist ended")
		_watch.clear()
		return
	for guard: Guard in get_tree().get_nodes_in_group("guards"):
		if _soaking:
			_cover(guard, delta)
		var id := guard.get_instance_id()
		if not _watch.has(id):
			_watch[id] = {"guard": guard, "anchor": guard.global_position, "time": 0.0, "event": {}}
		var w: Dictionary = _watch[id]
		var wants := _wants_to_move(guard)
		var moved := _flat(guard.global_position - (w.anchor as Vector3))
		if not (w.event as Dictionary).is_empty():
			if not wants:
				_close(w, "stopped trying (now %s)" % Guard.State.keys()[guard.state])
			elif moved > STUCK_DISTANCE * 2.0:
				_close(w, "got moving again")
			else:
				continue
			w.anchor = guard.global_position
			w.time = 0.0
			continue
		if not wants:
			w.anchor = guard.global_position
			w.time = 0.0
			continue
		w.time += delta
		if w.time < STUCK_TIME:
			continue
		if moved < STUCK_DISTANCE:
			_open(w, guard)
		w.anchor = guard.global_position
		w.time = 0.0


## She has somewhere to go and isn't standing still on purpose (a patrol pause, looking around, sizing
## someone up, the tackle).
func _wants_to_move(guard: Guard) -> bool:
	return guard._nav_ready and guard.state != Guard.State.CAUGHT and guard._suspicion <= 0.0 \
		and not guard.agent.is_navigation_finished()


func _open(w: Dictionary, guard: Guard) -> void:
	var target := guard.agent.target_position
	w.event = {
		"start": Time.get_ticks_msec() / 1000.0 - STUCK_TIME,
		"guard": _guard_label(guard),
		"kind": "librarian" if guard.is_in_group("boss") else "staff",
		"state": Guard.State.keys()[guard.state],
		"room": DebugTools.room_at(get_tree(), guard.global_position),
		"at": guard.global_position,
		"target": target,
		"timer": DebugTools.clock(GameState.time_left),
		"run": DebugTools.run_number(get_tree()),
	}
	_stuck_count += 1
	print("Guard stuck: %s (%s) in %s at %s, heading for %s, timer %s" % [w.event.guard, w.event.state,
		w.event.room, _xz(w.event.at), _xz(target), w.event.timer])
	_show_stuck()


func _close(w: Dictionary, how: String) -> void:
	var event: Dictionary = w.event
	if event.is_empty():
		return
	var seconds := Time.get_ticks_msec() / 1000.0 - (event.start as float)
	_longest = maxf(_longest, seconds)
	var at: Vector3 = event.at
	var target: Vector3 = event.target
	DebugTools.append_lines(STUCK_FILE, [DebugTools.csv_row([DebugTools.stamp(), event.run, event.guard,
		event.kind, event.state, event.room, "%.1f" % at.x, "%.1f" % at.z, "%.1f" % target.x, "%.1f" % target.z,
		event.timer, "%.1f" % seconds, how])], STUCK_HEADER)
	print("Guard unstuck: %s after %.1f s: %s" % [event.guard, seconds, how])
	w.event = {}
	_show_stuck()


func _show_stuck() -> void:
	_tools.set_line("stuck", "Guards stuck this run: %d (longest %.1f s), see guard_stuck.csv" % [_stuck_count, _longest])


func _guard_label(guard: Guard) -> String:
	if guard.is_in_group("boss"):
		return "librarian"
	return "%s/%s" % [DebugTools.room_label(guard.get_parent()), guard.name]


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
