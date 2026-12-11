extends CanvasLayer
## Heads-up display: time, artifact, the team's haul, alert, waiting message, and the end screen.
## Only reads GameState; the one thing it asks for is a restart. Loot calls toast() on whoever pockets it.

const TOAST_SECONDS := 2.2
## The controls card stays up when a heist begins until the player first moves, then this many seconds more.
## (HW5: P5 read it at the start but it went before she'd finished; a fixed 8 s timer ran out while reading.)
const CARD_AFTER_MOVE := 4.0
## Time running out is shown by size and motion, not by colour alone: under a minute the timer grows, under
## 30 s it also pulses, and each mark gets one message over the hotbar.
const LOW_TIME := 60.0
const LAST_TIME := 30.0
const TIME_FONT := 16
const LOW_TIME_FONT := 24
const LAST_TIME_FONT := 30
const LOW_TIME_COLOUR := Color(1.0, 0.78, 0.35)
const LAST_TIME_COLOUR := Color(1.0, 0.4, 0.3)

@onready var top_bar: Control = %TopBar
@onready var time_label: Label = %TimeLabel
@onready var artifact_label: Label = %ArtifactLabel
@onready var alert_label: Label = %AlertLabel
@onready var waiting_label: Label = %WaitingLabel
@onready var end_panel: PanelContainer = %EndPanel
@onready var result_label: Label = %ResultLabel
@onready var reason_label: Label = %ReasonLabel
@onready var restart_button: Button = %RestartButton

var _last_phase: GameState.Phase = GameState.Phase.LOBBY
var _watching_getaway: bool = false
var _loot_label: Label
var _toast: Label
var _toast_note: Label
var _toast_left := 0.0
## A one-line state under the top bar that lasts only while someone keeps asking for it (show_status), like
## "Laser grid: power cut" while a fuse box is held. Time.get_ticks_msec() of the last ask.
var _status: Label
var _status_asked_at := -100000
const STATUS_HOLD_MS := 150
var _card: ControlsCard
var _card_hint: Label
var _card_left := 0.0
var _card_until_move := false  # the heist began and this player hasn't moved yet: the card stays
var _waiting_text := ""  # the scene's "Waiting for your partner…"
var _join_hint := ""     # host only: where the partner can join from another computer
var _join_hint_ready := false
var _time_warned := INF  # the lowest mark already announced this heist (INF: none yet)
var _jumpscare: Jumpscare
## Black behind the end card for the player she caught: their camera is left inside her after the tackle.
var _blackout: ColorRect
## A small dot in the middle of the screen, so you can see what you're aiming at (HW5: P6 asked for a
## crosshair). Interacting, prying and the hint bubbles all go by where it points.
const CROSSHAIR_RADIUS := 3.0
const CROSSHAIR_COLOUR := Color(1.0, 0.97, 0.9, 0.85)
const CROSSHAIR_EDGE := Color(0.0, 0.0, 0.0, 0.8)
var _crosshair: Control
## The card on the left when you pick up a gadget (Carryable.picked_up_text): once per gadget per heist.
const PICKUP_CARD_SECONDS := 8.0
var _pickup_card: PanelContainer
var _pickup_title: Label
var _pickup_text: Label
var _pickup_left := 0.0
var _pickup_cards_shown: Dictionary[String, bool] = {}


func _ready() -> void:
	add_to_group("hud")
	_loot_label = Label.new()
	top_bar.add_child(_loot_label)
	top_bar.move_child(_loot_label, artifact_label.get_index() + 1)
	_build_toast()
	_build_status()
	_card = ControlsCard.new()
	_card.visible = false
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 40)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH  # under the top bar, clear of the hotbar
	_waiting_text = waiting_label.text
	waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # it's two lines for the host
	_card_hint = Label.new()
	_card_hint.text = "Hold Tab: controls"
	_card_hint.modulate = Color(1, 1, 1, 0.85)
	top_bar.add_child(_card_hint)
	restart_button.pressed.connect(GameState.request_restart)
	_add_quit_button()
	_build_crosshair()
	_build_pickup_card()
	add_child(PauseMenu.new())  # Esc in a heist (the player opens it)
	_jumpscare = Jumpscare.new()
	add_child(_jumpscare)
	_blackout = ColorRect.new()
	_blackout.color = Color.BLACK
	_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blackout.visible = false
	add_child(_blackout)
	move_child(_blackout, 0)  # under everything else on the HUD, the end card included
	_blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.phase_changed.connect(_on_phase_changed)
	_on_phase_changed(GameState.phase)


func _process(_delta: float) -> void:
	visible = _is_connected()
	if not visible:
		return
	top_bar.visible = GameState.phase != GameState.Phase.LOBBY and not _watching_getaway and not _blackout.visible
	waiting_label.visible = GameState.phase == GameState.Phase.LOBBY
	_crosshair.visible = GameState.phase == GameState.Phase.PLAYING and not _watching_getaway \
		and not _blackout.visible and not _jumpscare.is_playing() \
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if waiting_label.visible:
		waiting_label.text = _waiting_text + _host_join_hint()
	time_label.text = _format_time(GameState.time_left)
	_show_time_pressure()
	artifact_label.text = _artifact_text()
	_loot_label.text = "Loot: $%s" % Loot.dollars(GameState.loot_total)
	if _pickup_left > 0.0:
		_pickup_left -= get_process_delta_time()
		_pickup_card.modulate.a = clampf(_pickup_left / 0.6, 0.0, 1.0)
	_pickup_card.visible = _pickup_left > 0.0 and GameState.phase == GameState.Phase.PLAYING \
		and not _watching_getaway and not _blackout.visible
	if _toast_left > 0.0:
		_toast_left -= get_process_delta_time()
		_toast.modulate.a = clampf(_toast_left / 0.5, 0.0, 1.0)
		_toast.visible = _toast_left > 0.0
	alert_label.text = "ALERT!" if GameState.guard_alerted else "Quiet"
	alert_label.modulate = Color(1.0, 0.3, 0.3) if GameState.guard_alerted else Color.WHITE
	if _card_until_move and _player_moved():
		_card_until_move = false
		_card_left = CARD_AFTER_MOVE
	_status.visible = GameState.phase == GameState.Phase.PLAYING \
		and Time.get_ticks_msec() - _status_asked_at < STATUS_HOLD_MS
	_card_left = maxf(_card_left - get_process_delta_time(), 0.0)
	var playing := GameState.phase == GameState.Phase.PLAYING and not _watching_getaway
	_card.visible = playing and (_card_until_move or _card_left > 0.0 or Input.is_action_pressed("show_controls"))


func _player_moved() -> bool:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back") != Vector2.ZERO \
		or Input.is_action_pressed("jump")


func _on_phase_changed(phase: GameState.Phase) -> void:
	var ended := phase == GameState.Phase.WON or phase == GameState.Phase.LOST
	if phase != GameState.Phase.PLAYING:
		_pickup_cards_shown.clear()  # a new heist shows each card again
		_pickup_left = 0.0
	end_panel.visible = false
	end_panel.clear()
	_blackout.visible = false
	if ended:
		result_label.text = "HEIST COMPLETE!" if phase == GameState.Phase.WON else "BUSTED"
		reason_label.text = GameState.end_text()
		var taken := GameState.heist_duration - GameState.time_left
		var had_book := GameState.artifact_state == GameState.ArtifactState.CARRIED or GameState.artifact_state == GameState.ArtifactState.DROPPED
		var out_of_time := GameState.end_reason == GameState.TIME_UP_REASON
		var reason := GameState.end_text()
		if phase == GameState.Phase.WON:
			await _watch_getaway()
			if GameState.phase != phase:
				return  # the host left while the van was driving off
		elif GameState.caught_peer == multiplayer.get_unique_id():
			# Only the one she caught gets her in their face; the partner goes straight to the card.
			# caught_peer arrives before the phase does (GameState.catch), so it's already right here.
			_blackout.visible = true  # the jumpscare fades out onto black, and the card sits on it
			_jumpscare.play()
			await _jumpscare.finished
			if GameState.phase != phase:
				return  # the host left mid-scream
		end_panel.visible = true
		end_panel.stamp_card(phase == GameState.Phase.WON, reason, taken, had_book, out_of_time, GameState.loot_total)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # so the Restart button can be clicked
	elif phase == GameState.Phase.PLAYING:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED  # the card may have left the mouse free
		_card_until_move = true  # every heist starts with the job and the keys on screen
	_last_phase = phase


## Quit beside Restart on the end card. The other player is told as usual: a client leaving sends the host
## back to waiting, and the host leaving sends the client back to the menu.
func _add_quit_button() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = restart_button.size_flags_vertical
	row.size_flags_horizontal = restart_button.size_flags_horizontal
	var column := restart_button.get_parent()
	column.add_child(row)
	column.move_child(row, restart_button.get_index())
	restart_button.reparent(row, false)
	restart_button.size_flags_vertical = Control.SIZE_SHRINK_END
	var quit := Button.new()
	quit.text = "Quit"
	quit.size_flags_vertical = Control.SIZE_SHRINK_END
	quit.pressed.connect(get_tree().quit)
	row.add_child(quit)


func _watch_getaway() -> void:
	_watching_getaway = true
	await get_tree().create_timer(TrojanVan.SCENE_TIME).timeout
	_watching_getaway = false


## For the host while they wait: the address a partner on another computer types into Join. Worked out
## once, since the host's network doesn't change while they wait.
func _host_join_hint() -> String:
	if not multiplayer.is_server():
		return ""
	if not _join_hint_ready:
		_join_hint_ready = true
		var addresses := lan_addresses()
		if not addresses.is_empty():
			_join_hint = "\nOn another computer, join at: %s" % ", ".join(addresses)
	return _join_hint


## This computer's IPv4 addresses on a local network (no loopback or self-assigned ones), private ranges first.
static func lan_addresses() -> PackedStringArray:
	var private := PackedStringArray()
	var other := PackedStringArray()
	for address in IP.get_local_addresses():
		if not address.contains(".") or address.begins_with("127.") or address.begins_with("169.254."):
			continue
		var parts := address.split(".")
		var second := parts[1].to_int()
		if parts[0] == "10" or (parts[0] == "192" and parts[1] == "168") or (parts[0] == "172" and second >= 16 and second <= 31):
			private.append(address)
		else:
			other.append(address)
	var all := private + other
	return all.slice(0, 2)


func _show_time_pressure() -> void:
	var left := GameState.time_left
	var playing := GameState.phase == GameState.Phase.PLAYING
	if left > LOW_TIME + 1.0:
		_time_warned = INF  # a new heist: announce the marks again
	var size := TIME_FONT
	var colour := Color.WHITE
	var alpha := 1.0
	if playing and left <= LAST_TIME:
		size = LAST_TIME_FONT
		colour = LAST_TIME_COLOUR
		alpha = 0.6 + 0.4 * absf(cos(Time.get_ticks_msec() / 1000.0 * PI))  # one pulse a second
	elif playing and left <= LOW_TIME:
		size = LOW_TIME_FONT
		colour = LOW_TIME_COLOUR
	time_label.add_theme_font_size_override("font_size", size)
	time_label.add_theme_color_override("font_color", colour)
	time_label.modulate.a = alpha
	if not playing:
		return
	for mark: float in [LOW_TIME, LAST_TIME]:
		if left <= mark and mark < _time_warned and left > 0.0:
			_time_warned = mark
			var note := "Get the book to the van!" if GameState.artifact_state != GameState.ArtifactState.LOCKED else "The museum opens soon."
			toast("1 minute left" if mark == LOW_TIME else "30 seconds left", note)


func _is_connected() -> bool:
	var peer := multiplayer.multiplayer_peer
	if peer == null or peer is OfflineMultiplayerPeer:
		return false
	return peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _format_time(seconds: float) -> String:
	var total := ceili(seconds)
	return "%d:%02d" % [total / 60, total % 60]


func _artifact_text() -> String:
	match GameState.artifact_state:
		GameState.ArtifactState.LOCKED:
			return "Artifact: locked in the vault"
		GameState.ArtifactState.AVAILABLE:
			return "Artifact: vault open!"
		GameState.ArtifactState.CARRIED:
			var who := "you" if GameState.artifact_holder == multiplayer.get_unique_id() else "your partner"
			return "Artifact: carried by %s" % who
		GameState.ArtifactState.DROPPED:
			return "Artifact: dropped!"
		GameState.ArtifactState.DELIVERED:
			return "Artifact: in the van"
	return ""


## A short "+$300  Gold ring" over the hotbar, for whoever just pocketed something.
func toast(text: String, note: String = "") -> void:
	_toast.text = text
	_toast_note.text = note
	_toast_left = TOAST_SECONDS
	_toast.modulate.a = 1.0
	_toast.visible = true


## "Picked up: Signal Jammer" and how to use it, on the left, for PICKUP_CARD_SECONDS. Only the first time
## each gadget is picked up in a heist.
func show_pickup_card(title: String, text: String) -> void:
	if _pickup_cards_shown.has(title):
		return
	_pickup_cards_shown[title] = true
	_pickup_title.text = "Picked up: %s" % title
	_pickup_text.text = text
	_pickup_left = PICKUP_CARD_SECONDS
	_pickup_card.modulate.a = 1.0


## Shows `text` under the top bar for as long as the caller keeps calling this (every physics step is fine).
func show_status(text: String) -> void:
	_status.text = text
	_status_asked_at = Time.get_ticks_msec()


func _build_pickup_card() -> void:
	_pickup_card = PanelContainer.new()
	_pickup_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pickup_card.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = HintBubble.BG
	style.border_color = HintBubble.RING
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14.0)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 8
	_pickup_card.add_theme_stylebox_override("panel", style)
	add_child(_pickup_card)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	_pickup_card.add_child(column)
	_pickup_title = _card_label(HintBubble.TITLE_SIZE + 3, HintBubble.RING_HOT)
	column.add_child(_pickup_title)
	_pickup_text = _card_label(HintBubble.TEXT_SIZE + 1, HintBubble.INK)
	_pickup_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pickup_text.custom_minimum_size.x = 420.0
	column.add_child(_pickup_text)
	_pickup_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_pickup_card.grow_vertical = Control.GROW_DIRECTION_BOTH


func _card_label(font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1.0))
	label.add_theme_constant_override("outline_size", 5)
	return label


func _build_crosshair() -> void:
	_crosshair = Control.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.visible = false
	add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.draw.connect(func() -> void:
		_crosshair.draw_circle(Vector2.ZERO, CROSSHAIR_RADIUS + 1.5, CROSSHAIR_EDGE, true, -1.0, true)
		_crosshair.draw_circle(Vector2.ZERO, CROSSHAIR_RADIUS, CROSSHAIR_COLOUR, true, -1.0, true))


func _build_status() -> void:
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 18)
	_status.add_theme_color_override("font_color", Color(0.6, 0.95, 0.7))
	_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_status.add_theme_constant_override("outline_size", 5)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status.visible = false
	add_child(_status)
	_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_status.offset_top = 44.0
	_status.offset_bottom = 70.0
	_status.offset_left = -300.0
	_status.offset_right = 300.0


func _build_toast() -> void:
	_toast = Label.new()
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 26)
	_toast.add_theme_color_override("font_color", Color(0.98, 0.84, 0.46))
	_toast.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02, 0.9))
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.offset_top = -250.0
	_toast.offset_bottom = -215.0
	_toast.offset_left = -300.0
	_toast.offset_right = 300.0
	_toast_note = Label.new()
	_toast_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_note.add_theme_font_size_override("font_size", 15)
	_toast_note.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	_toast_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_toast_note.add_theme_constant_override("outline_size", 4)
	_toast_note.position = Vector2(0.0, 36.0)
	_toast_note.size = Vector2(600.0, 22.0)
	_toast.add_child(_toast_note)
