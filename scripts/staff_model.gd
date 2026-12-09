extends "res://scripts/guard_model.gd"
## A night staff member, as seen (docs/boss_and_staff.md): a museum security guard in a peaked cap and
## pale-blue uniform (assets/characters/staff.glb), built on the player's skeleton, with a flashlight in the
## right fist. The flashlight's beam is the librarian's, with the same reach and angle as their sight, so
## what you see is what spots you. It starts at the lens (the model's flashlight_socket bone) but always
## points the way they face, because it's also their line of sight; their clips hold the flashlight
## pointing ahead, so the two agree.
## Same states as hers, so the guard logic drives it unchanged. Cosmetic only.
## When they notice someone (ALERT, from the first flicker of suspicion through the bell ringing) they
## startle and snap the flashlight up at them (`notice`), then hold it there, free hand up, "hold it" (`aim`).

const LIGHT_ENERGY := 2.5
const AIM_ENERGY := 3.5
## The staff's own clips: idle and walk are the player's with the flashlight held out ahead.
## Carry is the player's; staff never chase, so it only covers states they don't reach.
const STAFF_CLIPS := {
	State.IDLE: &"staff_idle", State.PATROL: &"staff_walk", State.ALERT: &"notice",
	State.CHASE: &"staff_walk", State.TACKLE: &"carry", State.SHUSH: &"carry",
}
## Loops once `notice` has played through.
const AIM_CLIP := &"aim"
const WALK_STRIDE := 1.6
const LENS_BONE := "flashlight_socket"

var _beam_socket: Node3D
var _lens: Node3D


func _ready() -> void:
	_animation_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	for clip: StringName in [&"staff_idle", &"staff_walk", &"carry", AIM_CLIP]:
		_animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

	_beam_socket = Node3D.new()                # aims the beam ahead (+Y forward); follows the lens
	_beam_socket.position = Vector3(0.22, 1.1, -0.3)
	_beam_socket.rotation_degrees.x = -90.0
	add_child(_beam_socket)
	_add_light_to(_beam_socket)
	flashlight.light_energy = LIGHT_ENERGY

	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	var lens := BoneAttachment3D.new()
	skeleton.add_child(lens)
	lens.bone_name = LENS_BONE
	_lens = lens

	_last_position = global_position
	_apply_state()


func _physics_process(delta: float) -> void:
	var moved := global_position - _last_position
	_last_position = global_position
	moved.y = 0.0
	var step := moved.length() if moved.length() < TELEPORT_DISTANCE else 0.0
	_speed = lerpf(_speed, step / delta, 1.0 - exp(-SPEED_SMOOTHING * delta))
	_animation_player.speed_scale = _speed / WALK_STRIDE if state == State.PATROL and _speed > MOVING_SPEED else 1.0
	_beam_socket.global_position = _lens.global_position  # only the position follows the hand
	if _beam.visible:
		_trim_beam(delta)


func _apply_state() -> void:
	if not _animation_player:
		return
	_animation_player.play(STAFF_CLIPS[state], BLEND_TIME)
	var aiming := state == State.ALERT
	if aiming:
		_animation_player.queue(AIM_CLIP)
	# The beam shows on their rounds and stays on, brighter, while they hold it on someone.
	_beam.visible = state == State.IDLE or state == State.PATROL or aiming
	flashlight.light_energy = AIM_ENERGY if aiming else LIGHT_ENERGY
	_face_light.visible = false
