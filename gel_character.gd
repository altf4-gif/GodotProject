extends Node3D

## Procedural blue glass-gel hero ported from Project CityO/slab.html.
## Builds torso (lathe), head, hands, energy rings and ground shadow at runtime
## and reproduces characterTransforms() from the WebGL2 demo.

const CHAR_SCALE := 0.38
const CHAR_HOVER := 1.25
const CHAR_HEAD_Y := 3.92 # torso ends at y=2.56 -> visible gap before head bottom (2.90)

const WALK_SPEED := 4.2
const RUN_SPEED := 10.8

const GEL_BODY_SHADER := preload("res://shaders/gel_body.gdshader")
const GEL_OUTLINE_SHADER := preload("res://shaders/gel_outline.gdshader")
const GEL_RING_SHADER := preload("res://shaders/gel_ring.gdshader")
const GEL_GROUND_SHADER := preload("res://shaders/gel_ground.gdshader")

## CHAR_RINGS from slab.html.
const RINGS := [
	{
		"pos": Vector3(0.0, -0.18, 0.0),
		"tilt_x": 0.05,
		"r": 1.06,
		"tube": Vector2(0.15, 0.032),
		"core": Color(0.0, 0.85, 1.0, 1.0),
		"outer": Color(0.0, 0.44, 1.0, 1.0),
		"intensity": 0.90,
		"wave": 0.030,
	},
	{
		"pos": Vector3(0.0, -0.58, 0.0),
		"tilt_x": -0.06,
		"r": 1.28,
		"tube": Vector2(0.26, 0.052),
		"core": Color(0.0, 0.95, 1.0, 1.0),
		"outer": Color(0.0, 0.50, 1.0, 1.0),
		"intensity": 1.40,
		"wave": 0.048,
	},
	{
		"pos": Vector3(0.0, -0.95, 0.0),
		"tilt_x": 0.03,
		"r": 0.86,
		"tube": Vector2(0.12, 0.026),
		"core": Color(0.0, 0.72, 1.0, 1.0),
		"outer": Color(0.0, 0.36, 1.0, 1.0),
		"intensity": 0.70,
		"wave": 0.022,
	},
]

var _time := 0.0
var _first_person := false
var _body_root: Node3D
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _hand_l: MeshInstance3D
var _hand_r: MeshInstance3D
var _ring_nodes: Array[MeshInstance3D] = []
var _ring_materials: Array[ShaderMaterial] = []
var _ground: MeshInstance3D
var _ground_mat: ShaderMaterial


func _ready() -> void:
	_build_character()


func set_first_person(fp: bool) -> void:
	_first_person = fp
	if _body_root != null:
		_body_root.visible = not fp


func is_first_person() -> bool:
	return _first_person


## state keys used here:
## speed, air_blend, air_move, air_rise, anim_phase, land_squash, land_t,
## land_power, heading, head_yaw, head_pitch, air_height, shadow_floor_y.
func update_state(delta: float, state: Dictionary) -> void:
	_time += delta
	if _body_root == null:
		return

	# Shader clocks.
	for mat in _ring_materials:
		mat.set_shader_parameter("time", _time)
	if _ground_mat != null:
		_ground_mat.set_shader_parameter("time", _time)

	var s := CHAR_SCALE
	var speed: float = float(state.get("speed", 0.0))
	var walk_amt := clampf(speed / WALK_SPEED, 0.0, 1.0)
	var run_amt := smoothstep(WALK_SPEED * 1.05, RUN_SPEED * 0.92, speed)
	var move_fade := smoothstep(0.02, 0.35, speed)
	var air := clampf(float(state.get("air_blend", 0.0)), 0.0, 1.0)
	var air_leap := air * clampf(float(state.get("air_move", 0.0)), 0.0, 1.0)
	var air_hop := air - air_leap
	var rise := clampf(float(state.get("air_rise", 0.0)), -1.0, 1.0)
	var ground_fade := 1.0 - air
	var phase: float = float(state.get("anim_phase", 0.0))
	var swing := sin(phase)
	var bounce := 0.5 - 0.5 * cos(2.0 * phase)
	var idle_fade := 1.0 - move_fade
	var land_sq := clampf(float(state.get("land_squash", 0.0)), -0.5, 1.25)
	var land_t: float = float(state.get("land_t", 10.0))
	var land_power: float = float(state.get("land_power", 0.0))

	# Springy hop on the ground; stretch on take-off and squash on fall/landing.
	var squash := (bounce - 0.5) * (0.17 + 0.08 * run_amt) * move_fade * ground_fade \
		+ air * (0.03 + 0.09 * rise) - 0.50 * land_sq
	var sq := clampf(squash, -0.45, 0.5)
	var body_bob := sin(_time * 2.1) * 0.05 * idle_fade * ground_fade \
		+ (bounce - 0.5) * (0.50 + 0.22 * run_amt) * move_fade * ground_fade \
		+ 0.06 * air

	# Lean forward (walk -> run), roll side to side, twist torso in stride.
	var ground_lean := 0.15 * walk_amt + 0.20 * run_amt \
		+ sin(_time * 4.2) * 0.012 * (0.4 + 0.6 * walk_amt) * idle_fade \
		+ 0.035 * sin(phase * 2.0) * move_fade
	var hop_lean := 0.02 - 0.12 * rise
	var fall := maxf(0.0, -rise)
	var leap_lean := 0.42 + 0.24 * fall - 0.10 * maxf(0.0, rise)
	var lean := ground_lean * ground_fade + hop_lean * air_hop + leap_lean * air_leap

	var ground_roll := swing * (0.16 + 0.06 * run_amt) * move_fade \
		+ sin(_time * 1.3) * 0.018 * idle_fade
	var air_roll := sin(_time * 5.2) * 0.10 * air_leap + sin(_time * 2.8) * 0.03 * air_hop
	var land_wobble := sin(land_t * 11.0) * 0.09 * land_power * exp(-3.2 * land_t)
	var roll := ground_roll * ground_fade + air_roll + land_wobble
	var twist := swing * (0.13 + 0.05 * run_amt) * move_fade * ground_fade \
		+ sin(_time * 6.0) * 0.08 * air_leap

	# Local +Z is the face; RotY(PI - heading) points the body along its movement.
	var sx := s * (1.0 - 0.42 * sq)
	var sy := s * (1.0 + sq)
	var sz := s * (1.0 - 0.42 * sq)
	var heading: float = float(state.get("heading", 0.0))

	var root_basis := Basis(Vector3.UP, PI - heading + twist) \
		* Basis(Vector3.RIGHT, lean) \
		* Basis(Vector3(0.0, 0.0, 1.0), roll) \
		* Basis.from_scale(Vector3(sx, sy, sz))
	var root_y := CHAR_HOVER * s \
		+ (-0.26 * maxf(0.0, land_sq) + 0.08 * maxf(0.0, -land_sq)) * s
	var root_xf := Transform3D(root_basis, Vector3(0.0, root_y, 0.0))

	# Torso.
	_torso.transform = _translated(root_xf, Vector3(0.0, body_bob, 0.0))

	# Head floats separately and looks where the camera looks (limited by the neck).
	var step_bob := absf(swing) * 0.14 * move_fade * ground_fade
	var air_head_bob := air_hop * (0.10 * maxf(0.0, rise) + sin(_time * 8.0) * 0.03)
	var land_head_dip := land_sq * 0.62
	var head_anchor := root_xf * Vector3(
		0.0,
		CHAR_HEAD_Y + body_bob * 1.15 + step_bob + air_head_bob + land_head_dip,
		0.0
	)
	var head_yaw: float = float(state.get("head_yaw", 0.0))
	var head_pitch: float = float(state.get("head_pitch", -0.14))
	var head_look_pitch := clampf(head_pitch, -0.65, 0.65)
	var head_tilt := swing * 0.10 * move_fade * ground_fade \
		+ sin(_time * 1.6) * 0.03 * idle_fade \
		+ sin(_time * 4.0) * 0.08 * air_leap \
		+ land_wobble * 1.6
	var head_basis := Basis(Vector3.UP, PI - head_yaw) \
		* Basis(Vector3.RIGHT, -head_look_pitch) \
		* Basis(Vector3(0.0, 0.0, 1.0), head_tilt) \
		* Basis.from_scale(Vector3(s, s * 1.02, s))
	_head.transform = Transform3D(head_basis, head_anchor)

	# Hands: float in counter-phase at rest; pump forward/back while moving.
	var idle_hand_l := 1.38 + sin(_time * 2.4 + PI) * 0.24
	var idle_hand_r := 1.38 + sin(_time * 2.4) * 0.24
	var arm_amp_z := 1.15 * walk_amt + 0.85 * run_amt
	var arm_amp_y := 0.42 * walk_amt + 0.45 * run_amt
	var arm_base_y := 1.42 + 0.35 * run_amt
	var pump_l := swing
	var pump_r := -swing
	var up_l := maxf(0.0, pump_l)
	var up_r := maxf(0.0, pump_r)
	var tuck := 0.25 * run_amt
	var left_x := -2.15 + (tuck + 0.22 * up_l) * move_fade
	var right_x := 2.15 - (tuck + 0.22 * up_r) * move_fade
	var left_y := idle_hand_l * idle_fade + (arm_base_y + up_l * arm_amp_y + bounce * 0.30) * move_fade
	var right_y := idle_hand_r * idle_fade + (arm_base_y + up_r * arm_amp_y + bounce * 0.30) * move_fade
	var left_z := 0.22 + (pump_l * arm_amp_z + 0.20 * run_amt) * move_fade
	var right_z := 0.22 + (pump_r * arm_amp_z + 0.20 * run_amt) * move_fade

	# Air poses are weighted directly by air_hop / air_leap (not normalised by
	# the tiny air_blend value), so the arms ease back to the ground pose
	# instead of staying up until air_blend snaps to zero.
	var hop_w := clampf(air_hop, 0.0, 1.0)
	if hop_w > 0.001:
		# Vertical jump: both hands fly up and wave "hooray!".
		var wave_l := 3.35 + sin(_time * 9.0) * 0.10
		var wave_r := 3.35 + sin(_time * 9.0 + 2.2) * 0.10
		left_x = _mix(left_x, -2.55, hop_w)
		right_x = _mix(right_x, 2.55, hop_w)
		left_y = _mix(left_y, wave_l, hop_w)
		right_y = _mix(right_y, wave_r, hop_w)
		left_z = _mix(left_z, 0.12, hop_w)
		right_z = _mix(right_z, 0.12, hop_w)
	var leap_w := clampf(air_leap, 0.0, 1.0)
	if leap_w > 0.001:
		# Leap after a running jump: back on take-off, spread at apex, forward on fall.
		var f := clampf((1.0 - rise) * 0.5, 0.0, 1.0)
		var flutter := sin(_time * 10.0) * 0.12
		var flutter2 := sin(_time * 10.0 + 1.7) * 0.12
		var leap_lx := _key3(-2.35, -3.0, -1.55, f)
		var leap_rx := _key3(2.35, 3.0, 1.55, f)
		var leap_ly := _key3(1.6, 2.3, 2.55, f) + flutter * 0.5
		var leap_ry := _key3(1.6, 2.3, 2.55, f) + flutter2 * 0.5
		var leap_lz := _key3(-1.65, -0.15, 2.15, f) + flutter
		var leap_rz := _key3(-1.65, -0.15, 2.15, f) + flutter2
		left_x = _mix(left_x, leap_lx, leap_w)
		right_x = _mix(right_x, leap_rx, leap_w)
		left_y = _mix(left_y, leap_ly, leap_w)
		right_y = _mix(right_y, leap_ry, leap_w)
		left_z = _mix(left_z, leap_lz, leap_w)
		right_z = _mix(right_z, leap_rz, leap_w)

	# Landing gesture: eases in from the air pose, slaps the hands down/out,
	# springs back up with the body squash and settles smoothly into idle.
	var land_attack := smoothstep(0.0, 0.14, land_t)
	var land_w := minf(1.0, clampf(land_power, 0.0, 1.25) * land_attack * exp(-3.0 * land_t))
	if land_w > 0.001:
		var land_norm := land_sq / maxf(0.4, land_power)
		var land_y := 0.78 + 1.9 * maxf(0.0, -land_norm)
		left_x = _mix(left_x, -2.75, land_w)
		right_x = _mix(right_x, 2.75, land_w)
		left_y = _mix(left_y, land_y, land_w)
		right_y = _mix(right_y, land_y, land_w)
		left_z = _mix(left_z, 0.55, land_w)
		right_z = _mix(right_z, 0.55, land_w)

	_hand_l.transform = _translated(root_xf, Vector3(left_x, left_y, left_z))
	_hand_r.transform = _translated(root_xf, Vector3(right_x, right_y, right_z))

	# Energy rings around the character.
	for i in range(_ring_nodes.size()):
		var ring: Dictionary = RINGS[i]
		var pos: Vector3 = ring["pos"]
		var tube: Vector2 = ring["tube"]
		var ring_node := _ring_nodes[i]
		var ring_local := Transform3D(
			Basis(Vector3.RIGHT, float(ring["tilt_x"])) * Basis(Vector3.UP, _time * 0.9),
			Vector3(pos.x, pos.y + body_bob, pos.z)
		)
		ring_node.transform = root_xf * ring_local
		var ring_mat := _ring_materials[i]
		ring_mat.set_shader_parameter("ring_radius", float(ring["r"]))
		ring_mat.set_shader_parameter("tube_scale", tube)
		ring_mat.set_shader_parameter("wave_amp", float(ring["wave"]))

	# Ground shadow stays on the floor even during a jump and shrinks with height.
	var air_height: float = float(state.get("air_height", 0.0))
	var floor_y: float = float(state.get("shadow_floor_y", global_position.y))
	var shadow_scale := 1.0 - clampf(air_height * 0.10, 0.0, 0.30) + 0.12 * maxf(0.0, land_sq)
	var base_pos := global_position
	if get_parent() is Node3D:
		base_pos = (get_parent() as Node3D).global_position
	var shadow_w := 1.85 * s * shadow_scale
	_ground.global_transform = Transform3D(
		Basis.from_scale(Vector3(shadow_w, 1.0, shadow_w)),
		Vector3(base_pos.x, floor_y + 0.012, base_pos.z)
	)


# ---------------------------------------------------------------------------
# Scene construction
# ---------------------------------------------------------------------------

func _build_character() -> void:
	_body_root = Node3D.new()
	_body_root.name = "BodyRoot"
	add_child(_body_root)

	var torso_mat := _make_gel_material(0)
	var head_mat := _make_gel_material(1)
	var hand_mat := _make_gel_material(2)

	# Torso: lathe surface from buildTorsoLatheMesh(64).
	_torso = MeshInstance3D.new()
	_torso.name = "Torso"
	_torso.mesh = _build_torso_mesh(64)
	_torso.material_override = torso_mat
	_body_root.add_child(_torso)

	# Head: sphere radius 1.0, 48 x 32.
	var head_sphere := SphereMesh.new()
	head_sphere.radius = 1.0
	head_sphere.height = 2.0
	head_sphere.radial_segments = 48
	head_sphere.rings = 32
	_head = MeshInstance3D.new()
	_head.name = "Head"
	_head.mesh = head_sphere
	_head.material_override = head_mat
	_body_root.add_child(_head)

	# Hands: spheres radius 0.5, 32 x 20.
	var hand_sphere := SphereMesh.new()
	hand_sphere.radius = 0.5
	hand_sphere.height = 1.0
	hand_sphere.radial_segments = 32
	hand_sphere.rings = 20
	_hand_l = MeshInstance3D.new()
	_hand_l.name = "HandLeft"
	_hand_l.mesh = hand_sphere
	_hand_l.material_override = hand_mat
	_body_root.add_child(_hand_l)
	_hand_r = MeshInstance3D.new()
	_hand_r.name = "HandRight"
	_hand_r.mesh = hand_sphere
	_hand_r.material_override = hand_mat
	_body_root.add_child(_hand_r)

	# Energy rings (unit torus topology; the shader rebuilds positions from UV).
	var ring_mesh := _build_ring_mesh(96, 16)
	for ring_value in RINGS:
		var ring: Dictionary = ring_value
		var mat := ShaderMaterial.new()
		mat.shader = GEL_RING_SHADER
		mat.render_priority = 4
		mat.set_shader_parameter("core_color", ring["core"])
		mat.set_shader_parameter("outer_color", ring["outer"])
		mat.set_shader_parameter("intensity", float(ring["intensity"]))
		mat.set_shader_parameter("edge_on_floor", 0.55)
		mat.set_shader_parameter("ring_radius", float(ring["r"]))
		mat.set_shader_parameter("tube_scale", ring["tube"])
		mat.set_shader_parameter("wave_amp", float(ring["wave"]))
		_ring_materials.append(mat)

		var ring_node := MeshInstance3D.new()
		ring_node.name = "EnergyRing"
		ring_node.mesh = ring_mesh
		ring_node.material_override = mat
		ring_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_node.extra_cull_margin = 4.0
		add_child(ring_node)
		_ring_nodes.append(ring_node)

	# Ground contact shadow + neon ring (top-level so it stays on the floor).
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = GEL_GROUND_SHADER
	_ground_mat.render_priority = -1
	_ground_mat.set_shader_parameter("ring_core_color", Color(0.0, 0.85, 1.0, 1.0))
	_ground_mat.set_shader_parameter("ring_glow_color", Color(0.0, 0.50, 1.0, 1.0))
	_ground_mat.set_shader_parameter("shadow_opacity", 0.72)
	plane.material = _ground_mat
	_ground = MeshInstance3D.new()
	_ground.name = "GroundShadow"
	_ground.mesh = plane
	_ground.material_override = _ground_mat
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground.top_level = true
	add_child(_ground)


func _make_gel_material(part_type: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GEL_BODY_SHADER
	mat.set_shader_parameter("part_type", part_type)
	mat.set_shader_parameter("refract_strength", 0.028)
	mat.set_shader_parameter("spec_intensity", 1.15)
	mat.render_priority = 0

	var outline := ShaderMaterial.new()
	outline.shader = GEL_OUTLINE_SHADER
	outline.set_shader_parameter("outline_color", Color(0.008, 0.016, 0.102, 1.0))
	outline.set_shader_parameter("base_width", 0.05)
	mat.next_pass = outline
	return mat


func _build_torso_mesh(radial_segments: int = 64) -> ArrayMesh:
	# Control points [radius, height] from slab.html's buildTorsoLatheMesh.
	var ctrl: Array[Vector2] = [
		Vector2(0.000, 0.000), Vector2(0.550, 0.002), Vector2(0.880, 0.020), Vector2(1.080, 0.075),
		Vector2(1.200, 0.200), Vector2(1.250, 0.420), Vector2(1.215, 0.730), Vector2(1.120, 1.120),
		Vector2(0.985, 1.500), Vector2(0.835, 1.820), Vector2(0.665, 2.090), Vector2(0.485, 2.290),
		Vector2(0.315, 2.440), Vector2(0.165, 2.525), Vector2(0.000, 2.560),
	]
	var profile: Array[Vector2] = []
	var sub_steps := 4
	var n := ctrl.size()
	for i in range(n - 1):
		var p0: Vector2 = ctrl[maxi(0, i - 1)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(n - 1, i + 2)]
		var steps := sub_steps + 1 if i == n - 2 else sub_steps
		for step in range(steps):
			var t := float(step) / float(sub_steps)
			var t2 := t * t
			var t3 := t2 * t
			var r := 0.5 * (
				(2.0 * p1.x)
				+ (-p0.x + p2.x) * t
				+ (2.0 * p0.x - 5.0 * p1.x + 4.0 * p2.x - p3.x) * t2
				+ (-p0.x + 3.0 * p1.x - 3.0 * p2.x + p3.x) * t3
			)
			var y := 0.5 * (
				(2.0 * p1.y)
				+ (-p0.y + p2.y) * t
				+ (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2
				+ (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3
			)
			profile.append(Vector2(maxf(0.0, r), y))

	# 2D profile normals (same construction as in slab.html).
	var normals2d: Array[Vector2] = []
	var profile_count := profile.size()
	for i in range(profile_count):
		var prev: Vector2 = profile[maxi(0, i - 1)]
		var curr: Vector2 = profile[i]
		var next: Vector2 = profile[mini(profile_count - 1, i + 1)]
		var dr := next.x - prev.x
		var dy := next.y - prev.y
		var nr := dy
		var ny := -dr
		if i == 0:
			nr = 0.0
			ny = -1.0
		if i == profile_count - 1:
			nr = 0.0
			ny = 1.0
		var length := sqrt(nr * nr + ny * ny)
		if length == 0.0:
			length = 1.0
		normals2d.append(Vector2(nr / length, ny / length))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := profile.size()
	var cols := radial_segments + 1
	for i in range(rings):
		var ring_point: Vector2 = profile[i]
		var ring_n: Vector2 = normals2d[i]
		var v := float(i) / float(rings - 1)
		for j in range(cols):
			var u := float(j) / float(radial_segments)
			var theta := u * TAU
			var cos_t := cos(theta)
			var sin_t := sin(theta)
			var pos := Vector3(ring_point.x * cos_t, ring_point.y, -ring_point.x * sin_t)
			var normal := Vector3(ring_n.x * cos_t, ring_n.y, -ring_n.x * sin_t)
			st.set_normal(normal)
			st.set_uv(Vector2(u, v))
			st.add_vertex(pos)

	# Godot uses clockwise front faces, slab.html indices are CCW -> reverse winding.
	for i in range(rings - 1):
		for j in range(radial_segments):
			var a := i * cols + j
			var b := a + 1
			var c := (i + 1) * cols + j
			var d := c + 1
			st.add_index(a)
			st.add_index(d)
			st.add_index(b)
			st.add_index(a)
			st.add_index(c)
			st.add_index(d)

	return st.commit()


func _build_ring_mesh(radial_segments: int = 96, tube_segments: int = 16) -> ArrayMesh:
	# The ring shader only reads UV and replaces VERTEX, so this mesh just needs
	# valid UVs laid out as (main ring angle, tube angle).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := tube_segments + 1
	for i in range(radial_segments + 1):
		var u := float(i) / float(radial_segments)
		var angle := u * TAU
		for j in range(tube_segments + 1):
			var v := float(j) / float(tube_segments)
			var tube_angle := v * TAU
			var rr := 1.3 + 0.25 * cos(tube_angle)
			var pos := Vector3(rr * cos(angle), 0.25 * sin(tube_angle), rr * sin(angle))
			st.set_normal(Vector3(cos(angle) * cos(tube_angle), sin(tube_angle), sin(angle) * cos(tube_angle)))
			st.set_uv(Vector2(u, v))
			st.add_vertex(pos)
	for i in range(radial_segments):
		for j in range(tube_segments):
			var a := i * cols + j
			var b := a + 1
			var c := (i + 1) * cols + j
			var d := c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(d)
			st.add_index(a)
			st.add_index(d)
			st.add_index(c)
	return st.commit()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _translated(xf: Transform3D, offset: Vector3) -> Transform3D:
	return Transform3D(xf.basis, xf * offset)


func _mix(a: float, b: float, k: float) -> float:
	return a + (b - a) * k


func _key3(back: float, spread: float, fwd: float, f: float) -> float:
	if f < 0.5:
		return _mix(back, spread, f / 0.5)
	return _mix(spread, fwd, (f - 0.5) / 0.5)
