class_name FrameTimeLogger
extends Node
## F6 starts a frame-time recording and F6 again stops it (HW #5: "record a representative performance
## measure ... and explain the measurement method"). Every rendered frame's time is measured with the
## microsecond clock between one _process and the next, so it is the real time from frame to frame,
## including rendering and any waiting for vsync.
##
## On stop it writes:
##   user://verify/perf_<date>_<time>.csv   every frame: frame, elapsed_ms, frame_ms
##   user://verify/perf_summary.csv         one row per recording: the machine, the settings, where the
##                                          segment started and ended, and the statistics
## and prints the summary. A frame over 33.3 ms (two 60 Hz frames) is counted as a visible stutter.

const KEY := KEY_F6
const SUMMARY_FILE := "perf_summary.csv"
const STUTTER_MS := 1000.0 / 30.0
const HITCH_MS := 50.0
const MIN_FRAMES := 30
const LEVEL_NAMES: Array[String] = ["Low", "Medium", "High"]
const VSYNC_NAMES: Array[String] = ["off", "on", "adaptive", "mailbox"]
const SUMMARY_HEADER := "stamp,role,os,cpu,cpu_threads,gpu,gpu_vendor,renderer,driver,godot,window,render_scale,vsync,max_fps,graphics_level,graphics_choice,run,rooms,start_room,end_room,start_timer,end_timer,seconds,frames,avg_ms,avg_fps,median_ms,p95_ms,p99_ms,worst_ms,one_percent_low_fps,frames_over_33ms,frames_over_50ms,notes,frames_file"

var recording := false

var _frames := PackedFloat32Array()
var _last_usec := 0
var _start_usec := 0
var _start := {}
var _notes := PackedStringArray()
var _tools: DebugTools


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tools = get_parent() as DebugTools


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY:
		if recording:
			stop()
		else:
			start()
		get_viewport().set_input_as_handled()


## Something during the recording that could explain a slow frame (another debug tool's work, a
## graphics level change). It goes in the summary's notes.
func note(text: String) -> void:
	if recording and not _notes.has(text):
		_notes.append(text)


func start() -> void:
	recording = true
	_frames = PackedFloat32Array()
	_notes = PackedStringArray()
	_last_usec = 0  # the first frame starts at the next _process, not halfway through this one
	_start_usec = Time.get_ticks_usec()
	_start = _where()
	print("Frame-time recording started (%s, timer %s)." % [_start.room, _start.timer])


func _process(_delta: float) -> void:
	if not recording:
		return
	var now := Time.get_ticks_usec()
	if _last_usec != 0:
		_frames.append((now - _last_usec) / 1000.0)
	_last_usec = now
	var level := _graphics_level()
	if level != _start.level:
		note("graphics level changed to %s" % level)
	_tools.set_banner("● REC frame time  %d s  (F6 stops)" % int((now - _start_usec) / 1000000.0))


func stop() -> void:
	recording = false
	_tools.set_banner("")
	if _frames.size() < MIN_FRAMES:
		print("Frame-time recording discarded: only %d frames." % _frames.size())
		_tools.set_line("perf", "Perf: recording too short, discarded")
		return
	var stats := _stats(_frames)
	var end := _where()
	var frames_file := "perf_%s.csv" % DebugTools.file_stamp()
	_write_frames(frames_file)
	var machine := _machine()
	DebugTools.append_lines(SUMMARY_FILE, [DebugTools.csv_row([
		DebugTools.stamp(), DebugTools.role(get_tree()), machine.os, machine.cpu, machine.cpu_threads,
		machine.gpu, machine.gpu_vendor, machine.renderer, machine.driver, machine.godot, machine.window,
		machine.render_scale, machine.vsync, machine.max_fps, _start.level, machine.choice, _start.run,
		_start.rooms, _start.room, end.room, _start.timer, end.timer, "%.1f" % stats.seconds, stats.frames,
		"%.2f" % stats.avg_ms, "%.1f" % stats.avg_fps, "%.2f" % stats.median_ms, "%.2f" % stats.p95_ms,
		"%.2f" % stats.p99_ms, "%.2f" % stats.worst_ms, "%.1f" % stats.low_fps, stats.stutters,
		stats.hitches, "; ".join(_notes), frames_file,
	])], SUMMARY_HEADER)
	var text := "Perf: %.1f s, avg %.2f ms (%.0f fps), 1%% low %.0f fps, worst %.1f ms, %d frames > 33 ms" % [
		stats.seconds, stats.avg_ms, stats.avg_fps, stats.low_fps, stats.worst_ms, stats.stutters]
	print("Frame-time recording: %s → %s. %s, %s, Graphics %s. Saved to %s" % [_start.room, end.room, text,
		machine.gpu, _start.level, ProjectSettings.globalize_path(DebugTools.LOG_DIR.path_join(SUMMARY_FILE))])
	_tools.set_line("perf", text)


## Average, median, 95th and 99th percentile and worst frame time; the "1% low" is the frame rate over
## the slowest 1% of frames (at least one).
static func _stats(frames: PackedFloat32Array) -> Dictionary:
	var sorted := frames.duplicate()
	sorted.sort()
	var count := sorted.size()
	var total := 0.0
	var stutters := 0
	var hitches := 0
	for ms in sorted:
		total += ms
		if ms > STUTTER_MS:
			stutters += 1
		if ms > HITCH_MS:
			hitches += 1
	var slowest := maxi(1, ceili(count * 0.01))
	var slow_total := 0.0
	for i in range(count - slowest, count):
		slow_total += sorted[i]
	return {
		"frames": count,
		"seconds": total / 1000.0,
		"avg_ms": total / count,
		"avg_fps": count / (total / 1000.0),
		"median_ms": sorted[floori(count / 2.0)],
		"p95_ms": sorted[mini(count - 1, ceili(count * 0.95) - 1)],
		"p99_ms": sorted[mini(count - 1, ceili(count * 0.99) - 1)],
		"worst_ms": sorted[count - 1],
		"low_fps": 1000.0 / (slow_total / slowest),
		"stutters": stutters,
		"hitches": hitches,
	}


func _write_frames(file_name: String) -> void:
	var lines := PackedStringArray()
	var elapsed := 0.0
	for i in _frames.size():
		elapsed += _frames[i]
		lines.append("%d,%.2f,%.3f" % [i + 1, elapsed, _frames[i]])
	DebugTools.append_lines(file_name, lines, "frame,elapsed_ms,frame_ms")


## Where the segment is: this peer's room, the timer, the run.
func _where() -> Dictionary:
	var tree := get_tree()
	var me := DebugTools.local_player(tree)
	var playing := GameState.phase == GameState.Phase.PLAYING
	var rooms := PackedStringArray()
	var layout := DebugTools.museum(tree)
	if layout:
		for room in layout.get_rooms():
			rooms.append(DebugTools.room_label(room))
	return {
		"room": DebugTools.room_at(tree, me.global_position) if me else "menu",
		"timer": DebugTools.clock(GameState.time_left) if playing else GameState.Phase.keys()[GameState.phase].to_lower(),
		"run": DebugTools.run_number(tree),
		"rooms": " > ".join(rooms),
		"level": _graphics_level(),
	}


func _graphics_level() -> String:
	var quality := get_tree().get_first_node_in_group("graphics_quality")
	if quality == null:
		return "unknown"
	var level: int = quality.get("level")
	return LEVEL_NAMES[level] if level >= 0 and level < LEVEL_NAMES.size() else str(level)


func _machine() -> Dictionary:
	var quality := get_tree().get_first_node_in_group("graphics_quality")
	var choice: int = quality.get("choice") if quality else -1
	var vsync := DisplayServer.window_get_vsync_mode()
	return {
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"cpu": OS.get_processor_name(),
		"cpu_threads": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"godot": Engine.get_version_info().string,
		"window": "%dx%d" % [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"render_scale": "%.2f" % get_viewport().scaling_3d_scale,
		"vsync": VSYNC_NAMES[vsync] if vsync >= 0 and vsync < VSYNC_NAMES.size() else str(vsync),
		"max_fps": Engine.max_fps,
		"choice": "Auto" if choice < 0 else (LEVEL_NAMES[choice] if choice < LEVEL_NAMES.size() else str(choice)),
	}
