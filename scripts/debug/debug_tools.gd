class_name DebugTools
extends Node
## HW #5 verification tools: the frame-time logger, the guard path check and stuck log, and the restart
## check with its host/client fingerprint. On in debug builds (running from the editor) and in any build
## started with `-- --verify`. They only read the game: nothing here changes shared state, apart from
## the headless `--path-check` run, which hosts an empty game of its own and quits.
## main.gd adds this node as Main/DebugTools on every peer, so the fingerprint RPC finds it on both.
## Every log goes under user://verify/ (the full path is printed at start).
##
## Keys: F6 frame-time recording (start/stop), F7 guard path check now (host), F9 show/hide the overlay.
## Design and use: docs/hw5_verification_tools.md.

const LOG_DIR := "user://verify"
const OVERLAY_KEY := KEY_F9
const FONT_SIZE := 15

var _overlay: Label
var _banner: Label
var _lines := {}  # source -> text, shown in the order they were first set


## True if the tools should run in this build.
static func enabled() -> bool:
	return OS.is_debug_build() or OS.get_cmdline_user_args().has("--verify") or not path_check_seeds_arg().is_empty()


## The value of `--path-check` (or `--path-check=42,7`) on the command line, "" if absent. "all" means
## the default seed list.
static func path_check_seeds_arg() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg == "--path-check":
			return "all"
		if arg.begins_with("--path-check="):
			return arg.get_slice("=", 1)
	return ""


## Seconds of `--patrol-soak=SECONDS` (with --path-check): how long each seed's empty heist runs so the
## stuck log can watch the guards patrol. 0 if absent; `--patrol-soak` alone is 90 s.
static func patrol_soak_seconds() -> float:
	for arg in OS.get_cmdline_user_args():
		if arg == "--patrol-soak":
			return 90.0
		if arg.begins_with("--patrol-soak="):
			return maxf(arg.get_slice("=", 1).to_float(), 0.0)
	return 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	_build_overlay()
	var logger := FrameTimeLogger.new()
	logger.name = "FrameTime"
	add_child(logger)
	var watch := GuardWatch.new()
	watch.name = "GuardWatch"
	add_child(watch)
	var check := RunCheck.new()
	check.name = "RunCheck"
	add_child(check)
	print("Debug tools on: F6 frame-time recording, F7 guard path check (host), F9 overlay. Logs: %s"
		% ProjectSettings.globalize_path(LOG_DIR))
	var seeds := path_check_seeds_arg()
	if not seeds.is_empty():
		watch.run_batch.call_deferred(seeds)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == OVERLAY_KEY:
		_overlay.visible = not _overlay.visible
		get_viewport().set_input_as_handled()


# --- Overlay -----------------------------------------------------------------

## One line of the overlay, per source. An empty text removes it.
func set_line(source: String, text: String) -> void:
	if text.is_empty():
		_lines.erase(source)
	else:
		_lines[source] = text
	_overlay.text = "\n".join(_lines.values()) if not _lines.is_empty() else "Debug tools (F9 hides)"


## A line shown even while the overlay is hidden: the recording light.
func set_banner(text: String) -> void:
	_banner.text = text
	_banner.visible = not text.is_empty()


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 95
	add_child(layer)
	_overlay = _make_label(Color(0.85, 0.95, 0.85))
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	_overlay.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_overlay.visible = false
	layer.add_child(_overlay)
	set_line("", "")
	_banner = _make_label(Color(1.0, 0.35, 0.3))
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_banner.position.y = 120.0
	_banner.visible = false
	layer.add_child(_banner)


func _make_label(colour: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


# --- Shared helpers ------------------------------------------------------------

## "2026-12-08 14:03:22", local time.
static func stamp() -> String:
	return Time.get_datetime_string_from_system(false, true)


## The same, safe for a file name: "2026-12-08_14-03-22".
static func file_stamp() -> String:
	return stamp().replace(" ", "_").replace(":", "-")


## Appends lines to a log under user://verify/, writing `header` first if the file is new.
static func append_lines(file_name: String, lines: PackedStringArray, header := "") -> void:
	var path := LOG_DIR.path_join(file_name)
	var is_new := not FileAccess.file_exists(path)
	var file := FileAccess.open(path, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if file == null:
		push_warning("DebugTools: can't write %s (error %d)." % [path, FileAccess.get_open_error()])
		return
	file.seek_end()
	if is_new and not header.is_empty():
		file.store_line(header)
	for line in lines:
		file.store_line(line)


## One CSV field, quoted when it needs to be.
static func csv(value: Variant) -> String:
	var text := str(value)
	if text.contains(",") or text.contains("\"") or text.contains("\n"):
		return "\"%s\"" % text.replace("\"", "\"\"")
	return text


static func csv_row(values: Array) -> String:
	return ",".join(values.map(func(v: Variant) -> String: return csv(v)))


## "host", "client", or "offline" (in the menu).
static func role(tree: SceneTree) -> String:
	var mp := tree.get_multiplayer()
	if not mp.has_multiplayer_peer() or mp.multiplayer_peer is OfflineMultiplayerPeer:
		return "offline"
	return "host" if mp.is_server() else "client"


static func museum(tree: SceneTree) -> MuseumLayout:
	return tree.get_first_node_in_group("museum") as MuseumLayout


## The run number, from the build counter at the end of every room's name (entrance_room_3 → 3), so
## host and client agree on it. 0 before any rooms exist.
static func run_number(tree: SceneTree) -> int:
	var layout := museum(tree)
	if layout == null or layout.get_rooms().is_empty():
		return 0
	var first := str(layout.get_rooms()[0].name)
	return first.get_slice("_", first.get_slice_count("_") - 1).to_int()


## The room `point` is in, by its scene name without the build counter ("laser_corridor_room"), or
## "outside" (the plaza, the street).
static func room_at(tree: SceneTree, point: Vector3) -> String:
	var layout := museum(tree)
	if layout:
		for room in layout.get_rooms():
			if room.contains_point(point):
				return room_label(room)
	return "outside"


static func room_label(room: Node) -> String:
	var parts := str(room.name).split("_")
	if parts.size() > 1 and parts[parts.size() - 1].is_valid_int():
		parts.remove_at(parts.size() - 1)
	return "_".join(parts)


## The timer as the HUD shows it, "3:52".
static func clock(seconds: float) -> String:
	var whole := int(ceil(maxf(seconds, 0.0)))
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]


## This peer's own player, or null.
static func local_player(tree: SceneTree) -> Node3D:
	for player: Node3D in tree.get_nodes_in_group("players"):
		if player.is_multiplayer_authority():
			return player
	return null


## Every node under `root` (itself included) for which `test` is true.
static func find_all(root: Node, test: Callable) -> Array:
	var found: Array = []
	if test.call(root):
		found.append(root)
	for child in root.get_children():
		found.append_array(find_all(child, test))
	return found
