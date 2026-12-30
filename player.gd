extends CharacterBody3D

## First-person / third-person player controller for the gel hero.
## Movement constants and character animation state come from slab.html:
## walk 4.2, run 10.8, jump 9.4, gravity 20, orbit camera (dist 4.3, shoulder 0.75).

const WALK_SPEED := 4.2
const RUN_SPEED := 10.8
const JUMP_SPEED := 9.4
const GRAVITY := 20.0
const STEP_HEIGHT := 0.36
const STEP_PROBE := 0.32
const MOUSE_SENSITIVITY := 0.0022
const EYE_HEIGHT := 1.7
const FP_FOV := 75.0

## Orbit camera from slab.html (third-person mode, toggled with V).
const TP_DIST := 4.3
const TP_TARGET_Y := 1.42
const TP_SHOULDER := 0.75
const TP_FOV := 65.0
const TP_PITCH_MIN := -1.05
const TP_PITCH_MAX := 0.16
const TP_MIN_DIST := 0.45

const HEAD_YAW_LIMIT := 0.95
const HEAD_PITCH_MIN := -0.65
const HEAD_PITCH_MAX := 0.65
const FP_PITCH_LIMIT := 1.45

@export var first_person := true

@onready var camera: Camera3D = $Camera3D
@onready var character = $GelCharacter

# Camera look (slab.html convention: yaw=0 looks toward -Z, mouse right increases yaw).
var yaw := 0.0
var pitch := -0.14

# Character body facing (0 = -Z, positive turns toward +X) and animation state.
var heading := 0.0
var head_yaw := 0.0
var head_pitch := -0.14
var anim_phase := 0.0
var air_blend := 0.0
var air_move := 0.0
var air_rise := 0.0
var land_squash := 0.0
var land_t := 10.0
var land_power := 0.0

var controls_enabled := true
var site_open := false

var _jump_requested := false
var _was_on_floor := true
var _prev_vertical_velocity := 0.0
var _hologram: Node = null

var _crosshair_parts: Array[Control] = []
var _prompt: Label
var _help: Label
var _site_overlay: Control


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.top_level = true
	camera.current = true
	camera.near = 0.05
	_build_hud()
	if character != null and character.has_method("set_first_person"):
		character.set_first_person(first_person)
	_update_character(0.0)
	_update_camera()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and controls_enabled and not site_open:
			var motion := event as InputEventMouseMotion
			yaw += motion.relative.x * MOUSE_SENSITIVITY
			pitch = _clamp_pitch(pitch - motion.relative.y * MOUSE_SENSITIVITY)
		return

	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not site_open:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		var code := key.physical_keycode
		if code == KEY_NONE:
			code = key.keycode
		var plain_code := key.keycode
		var is_escape := code == KEY_ESCAPE or plain_code == KEY_ESCAPE
		var is_enter := code == KEY_ENTER or plain_code == KEY_ENTER \
			or code == KEY_KP_ENTER or plain_code == KEY_KP_ENTER

		if site_open:
			if is_escape or is_enter:
				_close_site()
				get_viewport().set_input_as_handled()
			return

		if is_escape:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return
		if not controls_enabled:
			return

		if code == KEY_V:
			_toggle_view()
		elif code == KEY_SPACE or plain_code == KEY_SPACE:
			_jump_requested = true
		elif code == KEY_E or plain_code == KEY_E:
			_try_open_site()


func _physics_process(delta: float) -> void:
	var forward := 0.0
	var strafe := 0.0
	if controls_enabled and not site_open:
		forward = (
			(1.0 if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) else 0.0)
			- (1.0 if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
		)
		strafe = (
			(1.0 if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) else 0.0)
			- (1.0 if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) else 0.0)
		)

	var wx := forward * sin(yaw) + strafe * cos(yaw)
	var wz := -forward * cos(yaw) + strafe * sin(yaw)
	var input_length := sqrt(wx * wx + wz * wz)
	if input_length > 0.0001:
		wx /= input_length
		wz /= input_length
		# Character turns smoothly toward the movement direction.
		var want_heading := atan2(wx, -wz)
		var dh := wrapf(want_heading - heading, -PI, PI)
		heading += dh * (1.0 - exp(-12.0 * delta))

	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := RUN_SPEED if running else WALK_SPEED
	var blend := 1.0 - exp(-12.0 * delta)
	velocity.x += (wx * speed - velocity.x) * blend
	velocity.z += (wz * speed - velocity.z) * blend

	if _jump_requested and controls_enabled and not site_open and is_on_floor():
		velocity.y = JUMP_SPEED
	_jump_requested = false

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	_prev_vertical_velocity = velocity.y
	if is_on_floor() and (absf(velocity.x) > 0.01 or absf(velocity.z) > 0.01):
		_try_step_up(delta)
	move_and_slide()

	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor and _prev_vertical_velocity < -1.5:
		land_t = 0.0
		land_power = clampf(-_prev_vertical_velocity / JUMP_SPEED, 0.4, 1.25)
	_was_on_floor = on_floor_now

	_update_character(delta)
	_update_camera()
	_update_hud()


## Climbs obstacles up to STEP_HEIGHT (curbs, stair treads) without jumping.
## When horizontal motion is blocked, the capsule is lifted by STEP_HEIGHT,
## pushed forward past the step nosing (at least STEP_PROBE so its centre ends
## up over the tread) and dropped onto the surface above.
func _try_step_up(delta: float) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var speed := horizontal.length()
	if speed < 0.01:
		return
	var dir := horizontal / speed
	var motion := dir * speed * delta
	if not test_move(global_transform, motion):
		return
	var step_up := Vector3.UP * STEP_HEIGHT
	if test_move(global_transform, step_up):
		return
	var raised := global_transform.translated(step_up)
	var probe := maxf(speed * delta, STEP_PROBE)
	var fwd_col := KinematicCollision3D.new()
	var fwd_xf := raised.translated(dir * probe)
	if test_move(raised, dir * probe, fwd_col):
		var travel := fwd_col.get_travel()
		if travel.length() < 0.05:
			return
		fwd_xf = raised.translated(travel)
	var drop_col := KinematicCollision3D.new()
	if not test_move(fwd_xf, Vector3.DOWN * (STEP_HEIGHT + 0.02), drop_col):
		return
	if drop_col.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var target := fwd_xf.translated(drop_col.get_travel())
	var rise := target.origin.y - global_position.y
	if rise < 0.02 or rise > STEP_HEIGHT + 0.01:
		return
	global_transform = target
	velocity.y = 0.0


func _update_character(delta: float) -> void:
	if character == null or not character.has_method("update_state"):
		return

	var move_speed := Vector2(velocity.x, velocity.z).length()
	if controls_enabled and not site_open and move_speed > 0.05:
		anim_phase += delta * (1.7 * move_speed + 1.2)

	# Head looks where the camera looks, limited relative to the body.
	var cam_rel := clampf(wrapf(yaw - heading, -PI, PI), -HEAD_YAW_LIMIT, HEAD_YAW_LIMIT)
	var want_head_yaw := heading + cam_rel
	head_yaw += wrapf(want_head_yaw - head_yaw, -PI, PI) * (1.0 - exp(-16.0 * delta))
	var want_head_pitch := clampf(pitch, HEAD_PITCH_MIN, HEAD_PITCH_MAX)
	head_pitch += (want_head_pitch - head_pitch) * (1.0 - exp(-14.0 * delta))

	var air_target := 0.0 if is_on_floor() else 1.0
	# Slower fade on landing so the jump pose eases into the landing gesture.
	var air_rate := 9.0 if air_target > 0.5 else 5.5
	air_blend += (air_target - air_blend) * (1.0 - exp(-air_rate * delta))
	var vert_n := clampf(velocity.y / JUMP_SPEED, -1.0, 1.0)
	air_rise += (vert_n - air_rise) * (1.0 - exp(-12.0 * delta))
	var air_move_target := 0.0
	if air_target > 0.5:
		air_move_target = clampf(move_speed / WALK_SPEED, 0.0, 1.0)
	air_move += (air_move_target - air_move) * (1.0 - exp(-10.0 * delta))

	land_t += delta
	land_squash = land_power * exp(-3.0 * land_t) * cos(8.0 * land_t)

	var floor_y := _raycast_floor_y()
	var state := {
		"speed": move_speed,
		"air_blend": air_blend,
		"air_move": air_move,
		"air_rise": air_rise,
		"anim_phase": anim_phase,
		"land_squash": land_squash,
		"land_t": land_t,
		"land_power": land_power,
		"heading": heading,
		"head_yaw": head_yaw,
		"head_pitch": head_pitch,
		"air_height": maxf(0.0, global_position.y - floor_y),
		"shadow_floor_y": floor_y,
	}
	character.update_state(delta, state)


func _update_camera() -> void:
	if camera == null:
		return

	if first_person:
		camera.fov = FP_FOV
		var eye := global_position + Vector3(0.0, EYE_HEIGHT, 0.0)
		var basis := Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, pitch)
		camera.global_transform = Transform3D(basis, eye)
		return

	camera.fov = TP_FOV
	var cy := cos(yaw)
	var sy := sin(yaw)
	var cp := cos(pitch)
	var sp := sin(pitch)
	# Same orbit as cameraState() in slab.html: over-the-shoulder target, eye behind it.
	var dir := Vector3(sy * cp, sp, -cy * cp)
	var target := global_position + Vector3(cy * TP_SHOULDER, TP_TARGET_Y, sy * TP_SHOULDER)
	var dist := TP_DIST
	var eye := target - dir * dist

	# Keep the orbit camera out of world geometry (shorten the boom on a hit).
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(target, eye)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		dist = clampf(target.distance_to(hit_pos) - 0.20, TP_MIN_DIST, TP_DIST)
		eye = target - dir * dist

	camera.global_transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)


func _toggle_view() -> void:
	first_person = not first_person
	pitch = _clamp_pitch(pitch)
	if character != null and character.has_method("set_first_person"):
		character.set_first_person(first_person)
	if not site_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_camera()
	_update_hud()


func _clamp_pitch(value: float) -> float:
	if first_person:
		return clampf(value, -FP_PITCH_LIMIT, FP_PITCH_LIMIT)
	return clampf(value, TP_PITCH_MIN, TP_PITCH_MAX)


func _raycast_floor_y() -> float:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0.0, 0.6, 0.0)
	var to := global_position + Vector3(0.0, -6.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return global_position.y
	var hit_pos: Vector3 = hit["position"]
	return hit_pos.y


func _get_hologram() -> Node:
	if _hologram == null or not is_instance_valid(_hologram):
		_hologram = get_tree().get_first_node_in_group("aero_hologram")
		if _hologram == null:
			var scene := get_tree().current_scene
			if scene != null:
				_hologram = scene.get_node_or_null("AeroSlabStage")
	return _hologram


func _try_open_site() -> void:
	var holo := _get_hologram()
	if holo == null or not holo.has_method("open_site"):
		return
	if holo.has_method("can_open") and not holo.can_open():
		return
	var opened: bool = holo.open_site()
	if not opened:
		return
	site_open = true
	controls_enabled = false
	_jump_requested = false
	velocity.x = 0.0
	velocity.z = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_update_hud()


func _close_site() -> void:
	if not site_open:
		return
	site_open = false
	controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()


# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PlayerHUD"
	add_child(layer)

	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Crosshair: dark backing square + bright dot (only in first person).
	var back := ColorRect.new()
	back.color = Color(0.0, 0.0, 0.0, 0.45)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_center(back, 8.0, 8.0)
	root.add_child(back)
	_crosshair_parts.append(back)

	var dot := ColorRect.new()
	dot.color = Color(0.92, 0.98, 1.0, 0.95)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_center(dot, 4.0, 4.0)
	root.add_child(dot)
	_crosshair_parts.append(dot)

	# Bottom-left controls hint.
	_help = Label.new()
	_help.name = "Help"
	_help.text = "WASD — идти · Shift — бег · Space — прыжок · V — 1-е / 3-е лицо · E — сайт"
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.add_theme_font_size_override("font_size", 15)
	_help.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0, 0.92))
	_help.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	_help.add_theme_constant_override("outline_size", 5)
	_help.anchor_left = 0.0
	_help.anchor_right = 0.0
	_help.anchor_top = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_left = 16.0
	_help.offset_right = 900.0
	_help.offset_top = -42.0
	_help.offset_bottom = -14.0
	root.add_child(_help)

	# Bottom-center hologram prompt.
	_prompt = Label.new()
	_prompt.name = "HoloPrompt"
	_prompt.text = "E — открыть сайт в браузере"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_font_size_override("font_size", 19)
	_prompt.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.08, 0.95))
	_prompt.add_theme_constant_override("outline_size", 7)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -320.0
	_prompt.offset_right = 320.0
	_prompt.offset_top = -104.0
	_prompt.offset_bottom = -68.0
	_prompt.visible = false
	root.add_child(_prompt)

	# Note shown while the site is open in the system browser.
	var panel := PanelContainer.new()
	panel.name = "SiteOverlayPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.08, 0.13, 0.88)
	style.border_color = Color(0.35, 0.75, 1.0, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	panel.add_theme_stylebox_override("panel", style)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -300.0
	panel.offset_right = 300.0
	panel.offset_top = -48.0
	panel.offset_bottom = 48.0
	var overlay_label := Label.new()
	overlay_label.text = "Сайт открыт в браузере\nEsc / Enter — вернуться в игру"
	overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_label.add_theme_font_size_override("font_size", 18)
	overlay_label.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0, 1.0))
	panel.add_child(overlay_label)
	panel.visible = false
	root.add_child(panel)
	_site_overlay = panel


func _anchor_center(rect: Control, width: float, height: float) -> void:
	rect.anchor_left = 0.5
	rect.anchor_right = 0.5
	rect.anchor_top = 0.5
	rect.anchor_bottom = 0.5
	rect.offset_left = -width * 0.5
	rect.offset_right = width * 0.5
	rect.offset_top = -height * 0.5
	rect.offset_bottom = height * 0.5


func _update_hud() -> void:
	var show_crosshair := first_person and not site_open
	for part in _crosshair_parts:
		part.visible = show_crosshair

	var show_prompt := false
	if not site_open:
		var holo := _get_hologram()
		if holo != null and holo.has_method("can_show_prompt"):
			show_prompt = holo.can_show_prompt()
	if _prompt != null:
		_prompt.visible = show_prompt
	if _site_overlay != null:
		_site_overlay.visible = site_open
	if _help != null:
		_help.visible = not site_open
