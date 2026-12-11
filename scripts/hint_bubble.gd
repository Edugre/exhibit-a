class_name HintBubble
extends Control
## How an ItemHint looks: a round badge with the item's own model turning slowly inside it, on a little
## tail that points down at the item. Idle, a faint ring ripples out of it now and then so it catches the
## eye. Aimed at, the badge swells and a card unfolds beside it with the name and what the thing is for,
## the words typed out. ItemHint decides when it shows, where it sits on screen and when it goes.
##
## The bubble's origin is the tip of the tail, so ItemHint just puts it on the item's screen point.

const BADGE := 64.0  # the circle's diameter, in pixels at full size
const TAIL := 10.0
const GAP := 10.0  # between the badge and the card
const CARD_WIDTH := 330.0
const EDGE := 16.0  # the card flips to the badge's left before it gets this close to the screen's edge
const ICON_PX := 128
const RIPPLE_EVERY := 1.8
const SPIN_SPEED := 0.7  # radians a second
const FADE_TIME := 1.2

## Near-opaque, with a dark outline on the text and a shadow round the card, so it reads over a bright
## room too (HW5: P7 and P8 said the hints were hard to read against the background).
const BG := Color(0.04, 0.035, 0.03, 0.94)
const TITLE_SIZE := 19
const TEXT_SIZE := 16
const RING := Color(0.85, 0.72, 0.45, 0.85)
const RING_HOT := Color(0.98, 0.82, 0.46, 1.0)
const INK := Color(1.0, 0.97, 0.9)

var _body: Control  # popped in and out, from the tail's tip
var _badge: Control
var _card: PanelContainer
var _text_label: Label
var _view: SubViewport
var _spin: Node3D
var _aimed := false
var _age := 0.0
var _hot := 0.0  # 0 idle, 1 aimed at: the ring brightens and the ripple stops (tweened)
var _aim_tween: Tween


## Call once, after it's in the tree (the icon's framing needs global transforms).
func build(title: String, text: String, model: Node3D) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_body = _plain_control()
	add_child(_body)

	_badge = _plain_control()
	_badge.size = Vector2(BADGE, BADGE)
	_badge.position = Vector2(-BADGE * 0.5, -TAIL - BADGE)
	_badge.pivot_offset = Vector2(BADGE, BADGE) * 0.5
	_badge.draw.connect(_draw_badge)
	_body.add_child(_badge)
	_badge.add_child(_make_icon(model))

	_card = PanelContainer.new()
	_card.mouse_filter = MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", _card_style())
	_card.visible = false
	_card.modulate.a = 0.0
	_body.add_child(_card)
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	_card.add_child(column)
	var title_label := _label(TITLE_SIZE, RING_HOT)
	title_label.text = title
	column.add_child(title_label)
	if not text.is_empty():
		_text_label = _label(TEXT_SIZE, INK)
		_text_label.text = text
		_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text_label.custom_minimum_size.x = CARD_WIDTH - 24.0
		_text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # the card keeps its size while it types
		_text_label.visible_ratio = 0.0
		column.add_child(_text_label)


## Where the badge's centre is on screen, for ItemHint's aim check.
func badge_center() -> Vector2:
	return position + Vector2(0.0, -TAIL - BADGE * 0.5) * scale.y


## The badge's radius on screen.
func badge_radius() -> float:
	return BADGE * 0.5 * scale.x


## Grows out of the item, with a little overshoot.
func pop_in() -> void:
	_body.scale = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(_body, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Aimed at: swell and unfold the card, typing the words out. Looked away: fold it back.
func set_aimed(on: bool) -> void:
	if on == _aimed:
		return
	_aimed = on
	if _aim_tween:
		_aim_tween.kill()
	_aim_tween = create_tween().set_parallel()
	if on:
		_card.visible = true
		if _card.modulate.a <= 0.01:
			_card.scale = Vector2(0.3, 0.3)
		_aim_tween.tween_property(_badge, "scale", Vector2.ONE * 1.18, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_aim_tween.tween_property(self, "_hot", 1.0, 0.2)
		_aim_tween.tween_property(_card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.08)
		_aim_tween.tween_property(_card, "modulate:a", 1.0, 0.18).set_delay(0.08)
		if _text_label:
			var typing := clampf(_text_label.text.length() * 0.012, 0.3, 1.4) * (1.0 - _text_label.visible_ratio)
			_aim_tween.tween_property(_text_label, "visible_ratio", 1.0, typing).set_delay(0.22)
	else:
		_aim_tween.tween_property(_badge, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_aim_tween.tween_property(self, "_hot", 0.0, 0.18)
		_aim_tween.tween_property(_card, "scale", Vector2(0.85, 0.85), 0.15)
		_aim_tween.tween_property(_card, "modulate:a", 0.0, 0.15)
		_aim_tween.chain().tween_callback(func() -> void: _card.visible = false)


## Fades the whole bubble away. The caller frees it when the tween finishes.
func fade_out() -> Tween:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	return tween


## Off screen there's nothing to draw, so the icon's little world stops rendering too.
func set_on_screen(on: bool) -> void:
	visible = on
	if _view:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if not visible or _badge == null:
		return
	_age += delta
	_body.position.y = sin(_age * 2.4) * 2.0 * (1.0 - _hot)  # a gentle bob, still while it's being read
	if _spin:
		_spin.rotate_y(delta * SPIN_SPEED)
	_badge.queue_redraw()
	if _card.visible:
		_place_card()


## Beside the badge, on the right, or on the left if the right runs off the screen.
func _place_card() -> void:
	var card_size := _card.get_combined_minimum_size()
	_card.size = card_size
	var right_edge := position.x + (BADGE * 0.5 + GAP + card_size.x) * scale.x
	var on_left := right_edge > get_viewport_rect().size.x - EDGE
	var y := -TAIL - BADGE * 0.5 - card_size.y * 0.5
	if on_left:
		_card.position = Vector2(-BADGE * 0.5 - GAP - card_size.x, y)
		_card.pivot_offset = Vector2(card_size.x, card_size.y * 0.5)
	else:
		_card.position = Vector2(BADGE * 0.5 + GAP, y)
		_card.pivot_offset = Vector2(0.0, card_size.y * 0.5)


func _draw_badge() -> void:
	var center := Vector2(BADGE, BADGE) * 0.5
	var radius := BADGE * 0.5
	var ring := RING.lerp(RING_HOT, _hot)
	# The ripple, idle only: a ring that spreads and fades, every RIPPLE_EVERY seconds
	var phase := fmod(_age, RIPPLE_EVERY) / RIPPLE_EVERY
	var ripple := Color(RING, (1.0 - phase) * 0.55 * (1.0 - _hot))
	if ripple.a > 0.01:
		_badge.draw_arc(center, radius + phase * 14.0, 0.0, TAU, 48, ripple, 2.0, true)
	# The tail, pointing down at the item
	_badge.draw_colored_polygon(PackedVector2Array([
		Vector2(center.x - 7.0, BADGE - 4.0), Vector2(center.x + 7.0, BADGE - 4.0), Vector2(center.x, BADGE + TAIL),
	]), ring)
	_badge.draw_circle(center, radius, BG, true, -1.0, true)
	_badge.draw_arc(center, radius - 1.5, 0.0, TAU, 64, ring, 2.5 + 1.5 * _hot, true)


## The item's own model in a little world of its own, lit and turning (as in the hotbar's slots).
## No model: a question mark instead.
func _make_icon(model: Node3D) -> Control:
	var inset := 6.0
	if model == null:
		var mark := _label(30, RING_HOT)
		mark.text = "?"
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.custom_minimum_size = Vector2(BADGE, BADGE)
		return mark

	_view = SubViewport.new()
	_view.size = Vector2i(ICON_PX, ICON_PX)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	var key_light := DirectionalLight3D.new()
	key_light.rotation = Vector3(-0.7, 0.6, 0.0)
	key_light.light_energy = 1.4
	_view.add_child(key_light)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, PI + 0.8, 0.0)
	fill.light_energy = 0.5
	fill.light_color = Color(0.7, 0.8, 1.0)
	_view.add_child(fill)
	var camera := Camera3D.new()
	camera.fov = 30.0
	_view.add_child(camera)
	_spin = Node3D.new()
	_view.add_child(_spin)
	var holder := Node3D.new()
	_spin.add_child(holder)

	var copy := model.duplicate() as Node3D
	copy.visible = true
	copy.transform = model.transform
	holder.add_child(copy)
	# Frame it: centre it on the turning pivot and back the camera off to fit inside the circle
	var box := _bounds(copy, holder.global_transform.affine_inverse())
	holder.position = -box.get_center()
	var radius := maxf(box.size.length() * 0.5, 0.05)
	var distance := radius / sin(deg_to_rad(camera.fov * 0.5)) * 1.02
	camera.position = Vector3(0.0, distance * 0.3, distance).normalized() * distance
	camera.look_at(Vector3.ZERO)
	camera.near = maxf(distance - radius * 1.5, 0.01)
	camera.far = distance + radius * 2.0

	var icon := TextureRect.new()
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.texture = _view.get_texture()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(inset, inset)
	icon.size = Vector2(BADGE, BADGE) - Vector2(inset, inset) * 2.0
	return icon


func _bounds(node: Node, to_local: Transform3D) -> AABB:
	var box := AABB()
	var first := true
	for inst: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false) + ([node] if node is VisualInstance3D else []):
		var piece := (to_local * inst.global_transform) * inst.get_aabb()
		box = piece if first else box.merge(piece)
		first = false
	return box


func _plain_control() -> Control:
	var control := Control.new()
	control.mouse_filter = MOUSE_FILTER_IGNORE
	return control


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1.0))
	label.add_theme_constant_override("outline_size", 5)
	return label


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = RING
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 10.0
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 8
	return style
