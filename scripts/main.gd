extends Node
## Main scene: Host/Join menu + spawning players.
## Only the host spawns or removes players; the PlayerSpawner
## (MultiplayerSpawner) replicates them to the client automatically.

const PLAYER_SCENE := preload("res://scenes/player.tscn")

@onready var menu: Control = %Menu
@onready var address_input: LineEdit = %AddressInput
@onready var host_button: Button = %HostButton
@onready var join_button: Button = %JoinButton
@onready var status_label: Label = %StatusLabel
@onready var weather_option: OptionButton = %WeatherOption
@onready var seed_input: LineEdit = %SeedInput
@onready var players_root: Node3D = $World/Players
@onready var spawn_points: Array[Marker3D] = ($World/Museum as MuseumLayout).get_spawn_points()
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner


func _ready() -> void:
	player_spawner.spawn_function = _create_player
	if DebugTools.enabled():
		# HW #5 verification tools (scripts/debug/): read-only checks and logs. Same name on every peer,
		# so the restart check's RPC reaches the other side.
		var tools := DebugTools.new()
		tools.name = "DebugTools"
		add_child(tools)
	GameSettings.apply_all()  # the saved volume and window mode
	_add_menu_card()
	_add_settings_button()
	_add_quit_button()
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	weather_option.item_selected.connect(func(index: int) -> void: get_tree().get_first_node_in_group("exterior_weather").forced = index - 1)  # Surprise is -1, then Clear, Rain, Snow
	NetworkManager.connected_to_host.connect(_on_connected_to_host)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	NetworkManager.host_disconnected.connect(_on_host_disconnected)


## The objective and the controls beside the menu, so a new player reads them before they host or join.
func _add_menu_card() -> void:
	var card := ControlsCard.new()
	menu.get_parent().add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 72)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.visibility_changed.connect(func() -> void: card.visible = menu.visible)


## Quit, under the menu's settings: the game can be left without closing the window.
func _add_quit_button() -> void:
	var quit := Button.new()
	quit.text = "Quit"
	quit.pressed.connect(get_tree().quit)
	menu.add_child(quit)
	menu.move_child(quit, status_label.get_index())


## Settings, under the run's own choices (weather and seed): the same window as the Esc menu in a heist,
## with graphics, sound, mouse and hints. The weather and the seed stay out here, as they set up the host's run.
func _add_settings_button() -> void:
	var window := PauseMenu.new()
	window.in_game = false
	add_child(window)
	var settings := Button.new()
	settings.text = "Settings"
	settings.pressed.connect(window.open)
	menu.add_child(settings)
	menu.move_child(settings, status_label.get_index())


# --- Menu buttons ---------------------------------------------------------

func _on_host_pressed() -> void:
	var err: Error = NetworkManager.host_game()
	if err != OK:
		status_label.text = "Couldn't host (error %d). Is something else using port %d?" % [err, NetworkManager.DEFAULT_PORT]
		return
	var museum := $World/Museum as MuseumLayout
	museum.chosen_seed = MuseumLayout.seed_from_text(seed_input.text)  # the same rooms every run, if one was typed
	museum.build()  # the rooms exist before anyone can walk in, or join
	multiplayer.peer_connected.connect(_spawn_player)
	multiplayer.peer_disconnected.connect(_remove_player)
	GameState.heist_reset.connect(_on_heist_reset)
	_spawn_player(multiplayer.get_unique_id())  # the host is always peer 1
	menu.hide()


func _on_join_pressed() -> void:
	var address := address_input.text.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	var err: Error = NetworkManager.join_game(address)
	if err != OK:
		status_label.text = "Couldn't start connection (error %d)." % err
		return
	status_label.text = "Connecting to %s..." % address
	_set_buttons_enabled(false)


# --- Connection events (client side) --------------------------------------

func _on_connected_to_host() -> void:
	menu.hide()


func _on_connection_failed() -> void:
	status_label.text = "Couldn't connect. Check the IP, that the host is running, and that the game isn't full."
	_set_buttons_enabled(true)


func _on_host_disconnected() -> void:
	# The host left: go back to a clean menu.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()


# --- Spawning (the host decides, every peer builds) -----------------------

func _spawn_player(peer_id: int) -> void:
	var index := players_root.get_child_count()
	player_spawner.spawn({
		"peer_id": peer_id,
		"position": spawn_points[index % spawn_points.size()].global_position,
		"variant": _next_free_variant(),
	})
	if players_root.get_child_count() == 2:
		# Whoever was waiting may have wandered, even into the vault that's about to close.
		var waiting := players_root.get_child(0)
		waiting.teleport.rpc_id(waiting.name.to_int(), spawn_points[0].global_position)
		GameState.start_heist()  # both players are in: the heist begins


## Runs on every peer with the data the host passed to spawn(), so all peers
## build the same player. The spawner adds the returned node to World/Players.
func _create_player(data: Dictionary) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(data.peer_id)  # the name tells every peer who controls this player
	player.position = data.position
	player.variant = data.variant
	return player


## Lowest colour no current player is using, so teammates never match.
func _next_free_variant() -> int:
	var taken: Array[int] = []
	for player in players_root.get_children():
		taken.append(player.variant)
	var variant := 0
	while variant in taken:
		variant += 1
	return variant


func _remove_player(peer_id: int) -> void:
	var player := players_root.get_node_or_null(str(peer_id))
	if player:
		player.queue_free()
	GameState.stop_heist()  # partner left: back to waiting


func _on_heist_reset(respawn_players: bool) -> void:
	if not respawn_players:
		return
	Carryable.release_all(get_tree())  # empty hotbars for the new run (HW4 feedback)
	var index := 0
	for player in players_root.get_children():
		var spot: Vector3 = spawn_points[index % spawn_points.size()].global_position
		player.teleport.rpc_id(player.name.to_int(), spot)  # the owner moves its own player
		index += 1


func _set_buttons_enabled(enabled: bool) -> void:
	host_button.disabled = not enabled
	join_button.disabled = not enabled
