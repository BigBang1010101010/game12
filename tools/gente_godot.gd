extends SceneTree
## PASO 4: vuelve recursos de Godot los binarios de gente_mallas.py (con niveles de detalle y gestos).
## Uso: godot --headless --script tools/gente_godot.gd -- [filtro]
const TMP := "/tmp/gente_bin/"
var out := "res://demo/gente/mallas/"
func _initialize() -> void:
	var filtro := ""
	if OS.get_cmdline_user_args().size() > 0:
		filtro = OS.get_cmdline_user_args()[0]
	var arch := "meta_arboles.json" if filtro == "arbol" else "meta_caras.json" if filtro == "cara" else "meta_pelo.json" if filtro == "pelo" else "meta.json"
	if filtro == "arbol":
		out = "res://demo/modelos/"
	if filtro == "pelo":
		out = "res://demo/pelo/"
		filtro = ""
	if filtro == "cara":
		out = "res://demo/rostros/mallas/"
		filtro = ""
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TMP + arch))
	var n := 0
	for nombre in meta.mallas:
		if filtro != "" and not filtro in nombre:
			continue
		_una(nombre, meta.mallas[nombre])
		n += 1
	print("recursos: ", n)
	quit()

func _f(b: PackedByteArray, r: Array) -> PackedFloat32Array:
	return b.slice(int(r[0]), int(r[0]) + int(r[1]) * 4).to_float32_array()
func _i(b: PackedByteArray, r: Array) -> PackedInt32Array:
	return b.slice(int(r[0]), int(r[0]) + int(r[1]) * 4).to_int32_array()
func _v3(a: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(a.size() / 3)
	for i in o.size():
		o[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return o
func _v2(a: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.resize(a.size() / 2)
	for i in o.size():
		o[i] = Vector2(a[i * 2], a[i * 2 + 1])
	return o

func _una(nombre: String, m: Dictionary) -> void:
	var b := FileAccess.get_file_as_bytes(TMP + nombre + ".bin")
	var im := ImporterMesh.new()
	im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	for f in m.formas:
		im.add_blend_shape(f)
	for s in m.sups:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v3(_f(b, s.v))
		a[Mesh.ARRAY_NORMAL] = _v3(_f(b, s.n))
		a[Mesh.ARRAY_TANGENT] = _f(b, s.t)
		a[Mesh.ARRAY_TEX_UV] = _v2(_f(b, s.uv))
		if s.has("uv2"):
			a[Mesh.ARRAY_TEX_UV2] = _v2(_f(b, s.uv2))
		if s.has("c"):
			var cc := _f(b, s.c)
			var pc := PackedColorArray()
			pc.resize(cc.size() / 4)
			for i in pc.size():
				pc[i] = Color(cc[i * 4], cc[i * 4 + 1], cc[i * 4 + 2], cc[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = pc
		if s.has("b"):
			a[Mesh.ARRAY_BONES] = _i(b, s.b)
			a[Mesh.ARRAY_WEIGHTS] = _f(b, s.w)
		a[Mesh.ARRAY_INDEX] = _i(b, s.i)
		var bs := []
		for f in s.formas:
			var x := []
			x.resize(Mesh.ARRAY_MAX)
			x[Mesh.ARRAY_VERTEX] = _v3(_f(b, f[0]))
			x[Mesh.ARRAY_NORMAL] = _v3(_f(b, f[1]))
			x[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
			bs.append(x)
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, bs, {}, null, s.mat)
	if not nombre.begins_with("pelo_") and not nombre.begins_with("arbol"):
		im.generate_lods(60, 25, [])
	var am := im.get_mesh()
	for i in am.get_surface_count():
		am.surface_set_name(i, m.sups[i].mat)
	am.set_meta("suela", float(m.nota.get("suela", 0.0)))
	am.set_meta("bajo", float(m.nota.get("bajo", 9.0)))
	if nombre.begins_with("pelo_"):
		# las hebras se ensanchan en el shader: la caja lleva margen
		am.custom_aabb = am.get_aabb().grow(0.03)
	ResourceSaver.save(am, out + nombre + ".res", ResourceSaver.FLAG_COMPRESS)
