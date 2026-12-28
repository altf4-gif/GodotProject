extends Node3D

## Frutiger Aero projector stage ported from Project CityO/slab.html.
## Everything is built procedurally in _ready() so the scene file stays tiny.
## Local coordinates match slab.html: slab top is y = 0, +Z faces the approaching player.

const SLAB_HALF := 8.0
const SLAB_HEIGHT := 0.6

const CUBE_X := 1.6
const CUBE_Z := -2.4
const CUBE_HALF := 0.65

## Floating 16:9 hologram screen above the cube; the beam comes out of the cube top.
const HOLO_WIDTH := 1.6
const HOLO_HEIGHT := 0.9
const HOLO_Y := 2.42
const HOLO_Z := -0.72 # CUBE_Z + CUBE_HALF + 1.03

const SUN_DIR := Vector3(-0.35, 0.9, 0.55)
const BEAM_APEX := Vector3(1.6, 1.312, -2.4) # CUBE_X, CUBE_HALF * 2 + 0.012, CUBE_Z
const FLARE_SIZE := 0.62

## Hologram proximity / reveal tuning (identical to HOLO in slab.html).
const HOLO_ENTER := 5.0
const HOLO_EXIT := 6.0
const HOLO_REVEAL_TIME := 2.0
const HOLO_HIDE_TIME := 1.1

const SITE_TEXTURE := preload("res://hologram/site_texture.png")
const SITE_HTML := "res://holo_site/index.html"

const AERO_BOX_SHADER := preload("res://shaders/aero_box.gdshader")
const HOLO_SCREEN_SHADER := preload("res://shaders/holo_screen.gdshader")
const BEAM_CONE_SHADER := preload("res://shaders/beam_cone.gdshader")
const BEAM_SCAN_SHADER := preload("res://shaders/beam_scan.gdshader")
const FLARE_SHADER := preload("res://shaders/flare.gdshader")

var _time := 0.0
var _reveal := 0.0
var _near := false
var _player: Node3D = null

var _holo_root: Node3D
var _screen: MeshInstance3D
var _scan: MeshInstance3D
var _cone: MeshInstance3D
var _flare: MeshInstance3D
var _screen_mat: ShaderMaterial
var _scan_mat: ShaderMaterial
var _cone_mat: ShaderMaterial
var _flare_mat: ShaderMaterial


func _ready() -> void:
	add_to_group("aero_hologram")
	_build_stage()
	_update_holo()


func _process(delta: float) -> void:
	_time += delta

	var dist := _player_distance()
	if _near:
		_near = dist <= HOLO_EXIT
	else:
		_near = dist < HOLO_ENTER

	var target := 1.0 if _near else 0.0
	if _reveal < target:
		_reveal = minf(target, _reveal + delta / HOLO_REVEAL_TIME)
	else:
		_reveal = maxf(target, _reveal - delta / HOLO_HIDE_TIME)

	_update_holo()


## True while the approach prompt should be visible.
func can_show_prompt() -> bool:
	if not _near or _reveal <= 0.35:
		return false
	return _player_distance() <= HOLO_EXIT


## True when E is allowed to open the site.
func can_open() -> bool:
	if _player_distance() > HOLO_EXIT:
		return false
	return FileAccess.file_exists(SITE_HTML)


## Opens the exported interactive Frutiger Aero site (holo_site/index.html)
## in a real browser. OS.shell_open() is not enough on Windows because the
## .html file association can point to an editor (e.g. Notepad); so we launch
## the default browser (or a known installed one) explicitly.
func open_site() -> bool:
	if not FileAccess.file_exists(SITE_HTML):
		push_warning("Holo site not found: %s" % SITE_HTML)
		return false
	var path := ProjectSettings.globalize_path(SITE_HTML)
	if OS.get_name() == "Windows":
		path = path.replace("/", "\\")
		if _launch_in_browser_windows(path):
			return true
		# Last resort: let Windows resolve the file:// URL via the default
		# HTTP handler instead of the broken .html association.
		var url := "file:///" + path.replace("\\", "/").uri_encode()
		OS.shell_open(url)
		return true
	OS.shell_open(path)
	return true


func _launch_in_browser_windows(path: String) -> bool:
	var browsers: Array[String] = []
	var default_exe := _windows_default_browser_exe()
	if default_exe != "":
		browsers.append(default_exe)
	var env_roots: Array[String] = []
	for var_name in ["ProgramFiles", "ProgramW6432", "ProgramFiles(x86)", "LOCALAPPDATA"]:
		var root := OS.get_environment(var_name)
		if root != "":
			env_roots.append(root)
	var rel_paths: Array[String] = [
		"Google\\Chrome\\Application\\chrome.exe",
		"Microsoft\\Edge\\Application\\msedge.exe",
		"Yandex\\YandexBrowser\\Application\\browser.exe",
		"Browser\\Application\\browser.exe",
		"Mozilla Firefox\\firefox.exe",
		"Opera\\opera.exe",
		"Programs\\Opera\\opera.exe",
		"BraveSoftware\\Brave-Browser\\Application\\brave.exe",
		"Vivaldi\\Application\\vivaldi.exe",
	]
	for root in env_roots:
		for rel in rel_paths:
			var exe := root.path_join(rel)
			if FileAccess.file_exists(exe) and not browsers.has(exe):
				browsers.append(exe)
	for exe in browsers:
		var pid := OS.create_process(exe, [path])
		if pid > 0:
			return true
	return false


func _windows_default_browser_exe() -> String:
	# Default Windows browser is stored as the http URL association (ProgId),
	# independent of the .html file association.
	var prog_id := _reg_query_value(
		"HKCU\\Software\\Microsoft\\Windows\\Shell\\Associations\\UrlAssociations\\http\\UserChoice",
		"ProgId"
	)
	if prog_id == "":
		return ""
	var command := _reg_query_default("HKCR\\" + prog_id + "\\shell\\open\\command")
	if command == "":
		return ""
	var exe := _extract_command_exe(command)
	if exe != "" and FileAccess.file_exists(exe):
		return exe
	return ""


func _reg_query_value(key: String, value_name: String) -> String:
	var out: Array = []
	var code := OS.execute("reg", ["query", key, "/v", value_name], out, true)
	if code != 0 or out.is_empty():
		return ""
	var text := String(out[0])
	for line in text.split("\n", false):
		var trimmed := line.strip_edges()
		if trimmed.begins_with(value_name):
			var tokens := trimmed.split(" ", false)
			if tokens.size() >= 3:
				return String(tokens[tokens.size() - 1]).strip_edges()
	return ""


func _reg_query_default(key: String) -> String:
	var out: Array = []
	var code := OS.execute("reg", ["query", key, "/ve"], out, true)
	if code != 0 or out.is_empty():
		return ""
	var text := String(out[0])
	for line in text.split("\n", false):
		var trimmed := line.strip_edges()
		var idx := trimmed.find("REG_SZ")
		if idx >= 0:
			return trimmed.substr(idx + 6).strip_edges()
	return ""


func _extract_command_exe(command: String) -> String:
	var c := command.strip_edges()
	if c.begins_with("\""):
		var end := c.find("\"", 1)
		if end > 1:
			return c.substr(1, end - 1)
	var lower := c.to_lower()
	var exe_pos := lower.find(".exe")
	if exe_pos >= 0:
		return c.substr(0, exe_pos + 4)
	return ""


func get_reveal() -> float:
	return _reveal


func _get_player() -> Node3D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


func _player_distance() -> float:
	var player := _get_player()
	if player == null:
		return 1.0e9
	var cube_world := to_global(Vector3(CUBE_X, 0.0, CUBE_Z))
	return Vector2(player.global_position.x - cube_world.x, player.global_position.z - cube_world.z).length()


# ---------------------------------------------------------------------------
# Scene construction
# ---------------------------------------------------------------------------

func _build_stage() -> void:
	var cube_world := to_global(Vector3(CUBE_X, 0.0, CUBE_Z))

	# Slab top (grid + contact shadow around the cube).
	var slab_mat := ShaderMaterial.new()
	slab_mat.shader = AERO_BOX_SHADER
	slab_mat.set_shader_parameter("base_color", Color(0.40, 0.46, 0.53, 1.0))
	slab_mat.set_shader_parameter("grid_amount", 1.0)
	slab_mat.set_shader_parameter("sun_dir", SUN_DIR)
	slab_mat.set_shader_parameter("cube_center_xz", Vector2(cube_world.x, cube_world.z))
	slab_mat.set_shader_parameter("cube_half", CUBE_HALF)

	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(SLAB_HALF * 2.0, SLAB_HEIGHT, SLAB_HALF * 2.0)
	slab_mesh.material = slab_mat
	var slab := MeshInstance3D.new()
	slab.name = "Slab"
	slab.mesh = slab_mesh
	slab.position = Vector3(0.0, -SLAB_HEIGHT * 0.5, 0.0)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slab)

	var slab_body := StaticBody3D.new()
	slab_body.name = "SlabCollision"
	slab_body.position = Vector3(0.0, -SLAB_HEIGHT * 0.5, 0.0)
	var slab_shape := CollisionShape3D.new()
	var slab_box := BoxShape3D.new()
	slab_box.size = Vector3(SLAB_HALF * 2.0, SLAB_HEIGHT, SLAB_HALF * 2.0)
	slab_shape.shape = slab_box
	slab_body.add_child(slab_shape)
	add_child(slab_body)

	# Orange cube on the slab.
	var cube_mat := ShaderMaterial.new()
	cube_mat.shader = AERO_BOX_SHADER
	cube_mat.set_shader_parameter("base_color", Color(0.95, 0.46, 0.14, 1.0))
	cube_mat.set_shader_parameter("grid_amount", 0.0)
	cube_mat.set_shader_parameter("sun_dir", SUN_DIR)

	var cube_size := CUBE_HALF * 2.0
	var cube_mesh := BoxMesh.new()
	cube_mesh.size = Vector3(cube_size, cube_size, cube_size)
	cube_mesh.material = cube_mat
	var cube := MeshInstance3D.new()
	cube.name = "Cube"
	cube.mesh = cube_mesh
	cube.position = Vector3(CUBE_X, CUBE_HALF, CUBE_Z)
	add_child(cube)

	var cube_body := StaticBody3D.new()
	cube_body.name = "CubeCollision"
	cube_body.position = Vector3(CUBE_X, CUBE_HALF, CUBE_Z)
	var cube_shape := CollisionShape3D.new()
	var cube_box := BoxShape3D.new()
	cube_box.size = Vector3(cube_size, cube_size, cube_size)
	cube_shape.shape = cube_box
	cube_body.add_child(cube_shape)
	add_child(cube_body)

	# Hologram group.
	_holo_root = Node3D.new()
	_holo_root.name = "Hologram"
	add_child(_holo_root)

	# Beam cone: four triangles from the cube top to the screen corners.
	var corners := [
		Vector3(CUBE_X - HOLO_WIDTH * 0.5, HOLO_Y - HOLO_HEIGHT * 0.5, HOLO_Z - 0.004),
		Vector3(CUBE_X + HOLO_WIDTH * 0.5, HOLO_Y - HOLO_HEIGHT * 0.5, HOLO_Z - 0.004),
		Vector3(CUBE_X + HOLO_WIDTH * 0.5, HOLO_Y + HOLO_HEIGHT * 0.5, HOLO_Z - 0.004),
		Vector3(CUBE_X - HOLO_WIDTH * 0.5, HOLO_Y + HOLO_HEIGHT * 0.5, HOLO_Z - 0.004),
	]
	var cone_st := SurfaceTool.new()
	cone_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		_add_cone_vertex(cone_st, BEAM_APEX, Vector2(0.0, 0.5))
		_add_cone_vertex(cone_st, a, Vector2(1.0, 0.0))
		_add_cone_vertex(cone_st, b, Vector2(1.0, 1.0))
	var cone_mesh := cone_st.commit()

	_cone_mat = ShaderMaterial.new()
	_cone_mat.shader = BEAM_CONE_SHADER
	_cone_mat.render_priority = 0
	_cone = MeshInstance3D.new()
	_cone.name = "BeamCone"
	_cone.mesh = cone_mesh
	_cone.material_override = _cone_mat
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_root.add_child(_cone)

	# Hologram screen quad.
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = HOLO_SCREEN_SHADER
	_screen_mat.render_priority = 1
	_screen_mat.set_shader_parameter("site_tex", SITE_TEXTURE)
	var screen_mesh := QuadMesh.new()
	screen_mesh.size = Vector2(HOLO_WIDTH, HOLO_HEIGHT)
	_screen = MeshInstance3D.new()
	_screen.name = "HoloScreen"
	_screen.mesh = screen_mesh
	_screen.material_override = _screen_mat
	_screen.position = Vector3(CUBE_X, HOLO_Y, HOLO_Z)
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_root.add_child(_screen)

	# Light flare at the beam source on top of the cube.
	_flare_mat = ShaderMaterial.new()
	_flare_mat.shader = FLARE_SHADER
	_flare_mat.render_priority = 2
	var flare_mesh := QuadMesh.new()
	flare_mesh.size = Vector2(FLARE_SIZE, FLARE_SIZE)
	_flare = MeshInstance3D.new()
	_flare.name = "Flare"
	_flare.mesh = flare_mesh
	_flare.material_override = _flare_mat
	_flare.position = BEAM_APEX
	_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_root.add_child(_flare)

	# Scanning beam line (drawn over the screen while revealing).
	_scan_mat = ShaderMaterial.new()
	_scan_mat.shader = BEAM_SCAN_SHADER
	_scan_mat.render_priority = 3
	var scan_mesh := QuadMesh.new()
	scan_mesh.size = Vector2(HOLO_WIDTH * 1.12, 0.12)
	_scan = MeshInstance3D.new()
	_scan.name = "ScanBeam"
	_scan.mesh = scan_mesh
	_scan.material_override = _scan_mat
	_scan.position = Vector3(CUBE_X, HOLO_Y, HOLO_Z + 0.008)
	_scan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_root.add_child(_scan)


func _add_cone_vertex(st: SurfaceTool, pos: Vector3, uv: Vector2) -> void:
	st.set_normal(Vector3(0.0, 0.0, 1.0))
	st.set_uv(uv)
	st.add_vertex(pos)


func _update_holo() -> void:
	if _holo_root == null:
		return
	var visible_now := _reveal > 0.001
	_holo_root.visible = visible_now
	if not visible_now:
		return

	var scan := smoothstep(0.0, 0.035, _reveal) * (1.0 - smoothstep(0.93, 1.0, _reveal))
	var cone_intensity := smoothstep(0.0, 0.08, _reveal) * (0.62 + 0.38 * scan)

	_cone_mat.set_shader_parameter("time", _time)
	_cone_mat.set_shader_parameter("intensity", cone_intensity)

	_flare_mat.set_shader_parameter("time", _time)
	_flare_mat.set_shader_parameter("intensity", 0.9 * cone_intensity)

	var bob := sin(_time * 1.7) * 0.006
	_screen.position = Vector3(CUBE_X, HOLO_Y + bob, HOLO_Z)
	_screen_mat.set_shader_parameter("time", _time)
	_screen_mat.set_shader_parameter("reveal", _reveal)

	var show_scan := scan > 0.001
	_scan.visible = show_scan
	if show_scan:
		var line_t := 1.02 - 1.04 * _reveal
		var y := HOLO_Y + (line_t * 2.0 - 1.0) * HOLO_HEIGHT * 0.5
		_scan.position = Vector3(CUBE_X, y, HOLO_Z + 0.008)
		_scan_mat.set_shader_parameter("time", _time)
		_scan_mat.set_shader_parameter("intensity", scan)
