class_name Jumpscare
extends CanvasLayer
## The librarian's jumpscare: the screen cuts to black, she lunges out of the dark into your face with her
## glasses flaring, shrieking (assets/characters/librarian_scream.wav, from tools/audio/make_librarian_scream.py),
## the picture shakes and splits red and cyan, then it all cuts to black and fades.
##
## Played by the HUD for the player she caught, before the end card (scenes/debug/jumpscare_preview.tscn plays
## it on its own). Cosmetic only, and local: it has a little 3D world of its own (her model, two lights and a
## camera in a SubViewport), so it never touches the museum or the network. Call play(); `finished` fires at
## the end.

signal finished

const GuardModel := preload("res://scripts/guard_model.gd")
const MODEL_SCENE := preload("res://scenes/guard_model.tscn")
const SCREAM := preload("res://assets/characters/librarian_scream.wav")

const LAYER := 90  # over the HUD and the hotbar

## Timeline, in seconds from play().
const DARK := 0.08        # a beat of black before she's there
const LUNGE := 0.2        # from the far end of the dark to her face filling the screen
const HOLD := 1.15        # her face, shaking, while she screams
const FADE := 0.45        # the cut to black fades the overlay out

const START_DISTANCE := 3.2  # metres from the camera when she appears
const END_DISTANCE := 0.42
const FACE_ABOVE_HEAD := 0.07  # her eyes, above the head bone
const FALLBACK_HEAD_Y := 1.87

const SHAKE_PIXELS := 26.0
const SPLIT_PIXELS := 9.0

var _view: SubViewport
var _camera: Camera3D
var _model: GuardModel
var _under_light: OmniLight3D
var _key_light: SpotLight3D
var _picture: TextureRect
var _red: TextureRect
var _cyan: TextureRect
var _flash: ColorRect
var _vignette: TextureRect
var _scream: AudioStreamPlayer
var _root: Control
var _face_y := FALLBACK_HEAD_Y + FACE_ABOVE_HEAD
var _skeleton: Skeleton3D
var _head := -1
var _age := -1.0
var _shake := 0.0  # 0..1, how hard the picture shakes right now


func _ready() -> void:
	layer = LAYER
	_build()
	_root.visible = false


func is_playing() -> bool:
	return _age >= 0.0


func play() -> void:
	_age = 0.0
	_shake = 0.0
	_root.visible = true
	_root.modulate.a = 1.0
	_picture.visible = false
	_red.visible = false
	_cyan.visible = false
	_flash.color = Color(0, 0, 0, 1)
	_model.position = Vector3(0.0, -_face_y, -START_DISTANCE)
	_model.state = GuardModel.State.ALERT  # upright, glasses flaring
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_scream.play()


func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta

	if _age < DARK:
		return
	_picture.visible = true
	_red.visible = true
	_cyan.visible = true

	var lunge := clampf((_age - DARK) / LUNGE, 0.0, 1.0)
	var close := lunge * lunge * lunge  # slow, then all at once
	var distance := lerpf(START_DISTANCE, END_DISTANCE, close)
	var held := _age - DARK - LUNGE
	var jitter := Vector3.ZERO
	if held > 0.0:
		jitter = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012
		distance -= minf(held, HOLD) * 0.06  # she keeps pressing in
	_model.position = Vector3(0.0, -_face_y, -distance) + jitter
	_aim_face_at(Vector3(0.0, 0.0, -distance) + jitter)
	_model.rotation.z = sin(_age * 37.0) * 0.03 * close

	# The impact: a white flash and the hardest shake, the moment she's in your face.
	if lunge >= 1.0 and held < 0.12:
		_flash.color = Color(1, 1, 1, clampf(1.0 - held / 0.12, 0.0, 1.0) * 0.85)
		_shake = 1.0
	else:
		_flash.color = Color(0, 0, 0, 0)
		_shake = maxf(_shake - delta * 0.9, 0.35 * close)

	# The lights stutter like a dying bulb.
	_key_light.light_energy = 6.0 * (0.35 if randf() < 0.18 else 1.0)
	_under_light.light_energy = 3.5 + 1.5 * sin(_age * 61.0)

	var offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * SHAKE_PIXELS * _shake
	_picture.position = offset
	var split := Vector2(SPLIT_PIXELS * (0.3 + _shake), 0.0)
	_red.position = offset + split
	_cyan.position = offset - split
	_vignette.modulate.a = 0.75 + 0.25 * sin(_age * 18.0)

	var end := DARK + LUNGE + HOLD
	if _age >= end:
		_picture.visible = false  # hard cut to black, then fade the black away
		_red.visible = false
		_cyan.visible = false
		_root.modulate.a = clampf(1.0 - (_age - end) / FADE, 0.0, 1.0)
	if _age >= end + FADE:
		_age = -1.0
		_root.visible = false
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		finished.emit()


# --- Building ----------------------------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)

	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.size = Vector2i(1280, 720)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_root.add_child(_view)
	_build_world()

	_picture = _view_rect(Color.WHITE, false)
	_red = _view_rect(Color(0.9, 0.05, 0.05, 0.55), true)
	_cyan = _view_rect(Color(0.0, 0.6, 0.7, 0.35), true)

	_vignette = TextureRect.new()
	_vignette.texture = _vignette_texture()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_vignette)

	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

	_scream = AudioStreamPlayer.new()
	_scream.stream = SCREAM
	_scream.bus = &"Effects"
	_scream.volume_db = 2.0
	add_child(_scream)

	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.08, 0.06)
	environment.ambient_light_energy = 0.4
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.05, 0.0, 0.0)
	environment.fog_density = 0.12
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_view.add_child(world_environment)

	_camera = Camera3D.new()
	_camera.fov = 62.0
	_camera.near = 0.05
	_view.add_child(_camera)

	_model = MODEL_SCENE.instantiate() as GuardModel
	_model.rotation.y = PI  # she faces the camera
	_view.add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	_head = _skeleton.find_bone("head") if _skeleton else -1
	if _head >= 0:
		var head_y := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_head)).origin.y - _model.global_position.y
		if head_y > 0.5:
			_face_y = head_y + FACE_ABOVE_HEAD

	# Lit from below in red, like a face over a flashlight, with a cold, stuttering key from above.
	_under_light = OmniLight3D.new()
	_under_light.light_color = Color(1.0, 0.18, 0.1)
	_under_light.omni_range = 2.5
	_under_light.position = Vector3(0.0, -0.55, -0.4)
	_camera.add_child(_under_light)
	_key_light = SpotLight3D.new()
	_key_light.light_color = Color(0.75, 0.85, 1.0)
	_key_light.spot_range = 8.0
	_key_light.spot_angle = 30.0
	_key_light.position = Vector3(0.4, 0.9, 0.2)
	_camera.add_child(_key_light)
	_key_light.look_at_from_position(_key_light.position, Vector3(0.0, 0.0, -1.5))


## Her clip moves her head about, so the whole model is shifted to keep her eyes on `point`, straight in
## front of the camera. Without the head bone, the fixed `_face_y` placement stands.
func _aim_face_at(point: Vector3) -> void:
	if _head < 0:
		return
	var eyes := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_head)).origin + Vector3.UP * FACE_ABOVE_HEAD
	_model.global_position += _camera.global_transform * point - eyes


func _view_rect(tint: Color, additive: bool) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = _view.get_texture()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.modulate = tint
	if additive:
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		rect.material = material
	_root.add_child(rect)
	return rect


func _fit_view() -> void:
	var size := get_viewport().get_visible_rect().size
	_view.size = Vector2i(maxi(int(size.x), 2), maxi(int(size.y), 2))


func _vignette_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	gradient.set_offset(0, 0.45)
	gradient.set_color(1, Color(0.35, 0.0, 0.0, 0.95))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.05, 1.05)
	texture.width = 256
	texture.height = 256
	return texture
