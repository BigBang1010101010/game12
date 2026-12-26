extends Node3D
class_name HojaVolante
## La hoja amarilla en el mundo: se pega, se la lleva el viento, cae, o llega doblada como avioncito.

var _m: MeshInstance3D
var _t := 0.0
var vuela_ya := false
var temblor := 0.0

static var _mat: StandardMaterial3D
static func nueva(esc := 1.0) -> HojaVolante:
	var h := HojaVolante.new()
	h.name = "Hoja"
	h._m = MeshInstance3D.new()
	# hoja tamaño carta, un poco curva
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var u := Vector2(q[0], (i + q[1]) / 6.0)
			var y := (0.5 - u.y)
			st.set_uv(u)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3((u.x - 0.5) * 0.24, 0.10 * y * y + 0.03 * sin(u.y * 6.0), -y * 0.31))
	st.generate_normals()
	h._m.mesh = st.commit()
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load("res://demo/interfaz/hora/hoja.png")
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mat.alpha_scissor_threshold = 0.4
		_mat.roughness = 0.9
		_mat.emission_enabled = true
		_mat.emission_texture = _mat.albedo_texture
		_mat.emission_energy_multiplier = 0.10
		_mat.albedo_color = Color(0.86, 0.84, 0.78)
	h._m.material_override = _mat
	h._m.scale = Vector3.ONE * esc
	h.add_child(h._m)
	return h

## Doblada como avioncito de papel
func avion() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3(0, 0.0, -0.19)
	for s in [-1.0, 1.0]:
		var ala := Vector3(s * 0.115, 0.035, 0.12)
		var quilla := Vector3(s * 0.012, 0.0, 0.12)
		var abajo := Vector3(0, -0.055, 0.12)
		for t in [[n, quilla, ala], [n, abajo, quilla]]:
			for k in 3:
				st.set_uv(Vector2(0.5 + t[k].x * 3.0, 0.2 + (t[k].z + 0.19) * 2.4))
				st.add_vertex(t[k])
	st.generate_normals()
	_m.mesh = st.commit()
	_m.scale = Vector3.ONE * 1.5

func vuela(a: Vector3, seg: float, arco := 1.2) -> void:
	vuela_ya = true
	var de := global_position
	var t := 0.0
	var giro := randf_range(-2.0, 2.0)
	while t < seg and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := clampf(t / seg, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 1.7)
		var p := de.lerp(a, e) + Vector3(0, sin(k * PI) * arco, 0)
		var dir := p - global_position
		global_position = p
		if _m.mesh.get_surface_count() > 0 and _m.scale.x > 1.4:
			if dir.length() > 0.001:
				look_at(p + dir, Vector3.UP)
			rotation.z = sin(t * 9.0) * 0.2
		else:
			rotation = Vector3(sin(t * 7.0) * 0.8 * (1.0 - k), rotation.y + giro * get_process_delta_time() * 3.0, cos(t * 6.0) * 0.7 * (1.0 - k))
	vuela_ya = false

func _process(dt: float) -> void:
	_t += dt
	if temblor > 0.0 and not vuela_ya:
		_m.rotation.x = sin(_t * 13.0) * 0.10 * temblor
		_m.rotation.z = sin(_t * 17.0 + 1.0) * 0.07 * temblor
