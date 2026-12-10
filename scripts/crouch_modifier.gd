class_name CrouchModifier
extends SkeletonModifier3D
## The sneak crouch (HW5: P5 said sneaking with Ctrl didn't look like anything but walking slowly).
## The body has no crouch clip, so this bends the pose the AnimationPlayer already made: hips down, knees bent,
## back leaning in. It runs after the animation, every frame, on whatever clip is playing (idle or walk), and
## `influence` (from SkeletonModifier3D) blends it in and out, so PlayerModel only has to ease that from 0 to 1.
## Cosmetic: each peer works it out from the player's synced `sneaking`.

const HIP_DROP := 0.32
const THIGH_BEND := deg_to_rad(-50.0)  # knees come forward
const SHIN_BEND := deg_to_rad(90.0)    # feet back under the hips
const FOOT_BEND := deg_to_rad(-40.0)   # soles flat again
const LEAN := deg_to_rad(16.0)         # back leans in
const HEAD_UP := deg_to_rad(-12.0)     # eyes stay on what's ahead

var _hips := -1
var _spine := -1
var _head := -1
var _legs: Array[PackedInt32Array] = []  # per leg: thigh, shin, foot


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	_hips = skeleton.find_bone("hips")
	_spine = skeleton.find_bone("spine")
	_head = skeleton.find_bone("head")
	for side: String in ["l", "r"]:
		_legs.append(PackedInt32Array([
			skeleton.find_bone("thigh_" + side),
			skeleton.find_bone("shin_" + side),
			skeleton.find_bone("foot_" + side),
		]))


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _hips < 0:
		return
	skeleton.set_bone_pose_position(_hips, skeleton.get_bone_pose_position(_hips) + Vector3(0.0, -HIP_DROP, 0.0))
	_bend(skeleton, _spine, LEAN)
	_bend(skeleton, _head, HEAD_UP)
	for leg in _legs:
		_bend(skeleton, leg[0], THIGH_BEND)
		_bend(skeleton, leg[1], SHIN_BEND)
		_bend(skeleton, leg[2], FOOT_BEND)


## Turns a bone about its own X axis (the hinge for this rig's knees and spine) on top of its current pose.
static func _bend(skeleton: Skeleton3D, bone: int, angle: float) -> void:
	if bone < 0:
		return
	var turned := skeleton.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, angle)
	skeleton.set_bone_pose_rotation(bone, turned)
