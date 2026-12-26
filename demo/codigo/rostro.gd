extends RefCounted
class_name Rostro
## Cabezas fotograficas (Microsoft Rocketbox, MIT; tools/caras). Cada persona usa el rostro de un avatar con su
## propio tono de piel, pelo y ojos. El protagonista se arma aqui: por zonas (ojos y frente, nariz, boca, mandibula)
## hereda la forma y la piel de su madre o de su padre, y el pelo lo pone el peinado que elija.

const DIR := "res://demo/rostros/"
static var _d := {}
static var _campos := {}
static var _mallas := {}
static var _mezclas := {}
static var _mats := {}

static func datos() -> Dictionary:
	if _d.is_empty():
		_d = Mundo.leer_json(DIR + "rostros.json")
	return _d

static func avatar(a: String) -> Dictionary:
	return datos().avatares[a]

static func hay(id: String) -> bool:
	return datos().gente.has(id)

static func tex(n: String) -> Texture2D:
	return load(DIR + "tex/" + n)

static func malla(a: String) -> Mesh:
	if not _mallas.has(a):
		_mallas[a] = load(DIR + "mallas/rostro_%s.res" % a)
	return _mallas[a]

static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

static func lineal(hex: String) -> Vector3:
	var c := Color(hex).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)

# ------------------------------------------------------------------ herencia

## Que hereda de cada quien: siempre igual para los mismos padres y nombre. 1 = del padre, 0 = de la madre
## "rasgos" (el espejo) manda sobre el azar: {zonas: [4], piel: 0..1, pelo: 0..1, ojo: "", pecas, estatura, robusto}
static func herencia(madre: String, padre: String, genero: String, nombre: String, rasgos := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%s|%s" % [madre, padre, genero, nombre])
	var p := []
	for i in 4:
		p.append(rng.randf_range(0.70, 0.90) if rng.randf() < 0.5 else rng.randf_range(0.10, 0.30))
	# que no salga identico a uno solo
	var lado := 0
	for x in p:
		lado += 1 if x > 0.5 else 0
	if lado == 0 or lado == 4:
		var k := rng.randi() % 4
		p[k] = 1.0 - p[k]
	var dp: Array = datos().gente["p_" + padre]
	var dm: Array = datos().gente["p_" + madre]
	var t := rng.randf_range(0.35, 0.65)
	var a := piel_de(dp)
	var b := piel_de(dm)
	var piel := Vector3(pow(a.x, t) * pow(b.x, 1.0 - t), pow(a.y, t) * pow(b.y, 1.0 - t), pow(a.z, t) * pow(b.z, 1.0 - t))
	# el pelo oscuro domina
	var ha := pelo_de(dp)
	var hb := pelo_de(dm)
	var oscuro := ha if ha.length() < hb.length() else hb
	var claro := hb if ha.length() < hb.length() else ha
	var pelo := oscuro.lerp(claro, rng.randf_range(0.05, 0.35))
	var oa := String(dp[3])
	var ob := String(dm[3])
	var orden := ["negro", "cafe", "miel", "verde", "gris", "azul"]
	var ojo := oa if orden.find(oa) < orden.find(ob) else ob
	if oa != ob and rng.randf() < 0.3:
		ojo = ob if ojo == oa else oa
	if rasgos.has("zonas"):
		p = rasgos.zonas
	if rasgos.has("piel"):
		t = float(rasgos.piel)
		piel = Vector3(pow(a.x, t) * pow(b.x, 1.0 - t), pow(a.y, t) * pow(b.y, 1.0 - t), pow(a.z, t) * pow(b.z, 1.0 - t))
	if rasgos.has("pelo"):
		pelo = hb.lerp(ha, float(rasgos.pelo))
	if str(rasgos.get("ojo", "")) != "":
		ojo = str(rasgos.ojo)
	return {"tono": t, "zonas": p, "piel": piel, "pelo": pelo, "ojo": ojo, "padre": String(dp[0]), "madre": String(dm[0])}

static func piel_de(g: Array) -> Vector3:
	return lineal(g[1]) if g[1] != null else v3(avatar(g[0]).piel)

static func pelo_de(g: Array) -> Vector3:
	return lineal(g[2]) if g[2] != null else v3(avatar(g[0]).pelo)

static func texto_herencia(h: Dictionary) -> String:
	var n := ["los ojos y la frente", "la nariz", "la boca", "la mandíbula"]
	var pa := []
	var ma := []
	for i in 4:
		(pa if h.zonas[i] > 0.5 else ma).append(n[i])
	var une := func(l: Array) -> String: return l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " y " + l[-1]
	return "De tu mamá sacaste %s. De tu papá, %s." % [une.call(ma), une.call(pa)]

# ------------------------------------------------------------------ mezcla de formas

static func _campo(a: String) -> PackedFloat32Array:
	if not _campos.has(a):
		if OS.has_environment("RECURSOS"):
			print("CAMPO res://", DIR.trim_prefix("res://") + a + ".campo")
		var im := Image.create_from_data(256, 256, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(DIR + a + ".campo"))
		im.convert(Image.FORMAT_RGBAF)
		_campos[a] = im.get_data().to_float32_array()
	return _campos[a]

static func _lee(c: PackedFloat32Array, uv: Vector2) -> Vector4:
	var x := clampf(uv.x * 256.0 - 0.5, 0.0, 254.99)
	var y := clampf(uv.y * 256.0 - 0.5, 0.0, 254.99)
	var i := int(x)
	var j := int(y)
	var fx := x - i
	var fy := y - j
	var k := (j * 256 + i) * 4
	var a := Vector4(c[k], c[k + 1], c[k + 2], c[k + 3]).lerp(Vector4(c[k + 4], c[k + 5], c[k + 6], c[k + 7]), fx)
	k += 1024
	return a.lerp(Vector4(c[k], c[k + 1], c[k + 2], c[k + 3]).lerp(Vector4(c[k + 4], c[k + 5], c[k + 6], c[k + 7]), fx), fy)

static func _s(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

## Zonas de la cara en la textura (las mismas que regiones.png)
static func _zonas(uv: Vector2) -> Vector4:
	var y := uv.y
	var o := 1.0 - _s(0.29, 0.335, y)
	var n := _s(0.29, 0.335, y) * (1.0 - _s(0.385, 0.405, y)) * exp(-pow(absf(uv.x - 0.5) / 0.075, 4.0))
	var b := _s(0.385, 0.405, y) * (1.0 - _s(0.445, 0.47, y)) * exp(-pow(absf(uv.x - 0.5) / 0.095, 4.0))
	return Vector4(o, n, b, 1.0 - o - n - b)

static func _corre(uv: Vector2, cp: PackedFloat32Array, cm: PackedFloat32Array, cd: PackedFloat32Array, z: Array) -> Vector3:
	var r := _zonas(uv)
	var wp: float = r.x * z[0] + r.y * z[1] + r.z * z[2] + r.w * z[3]
	var a := _lee(cp, uv)
	var b := _lee(cm, uv)
	var d := _lee(cd, uv)
	var wa := wp * a.w
	var wb := (1.0 - wp) * b.w
	var m := Vector3(a.x, a.y, a.z) * wa + Vector3(b.x, b.y, b.z) * wb
	return m * 1.18 - Vector3(d.x, d.y, d.z) * minf(1.0, wa + wb)

static func _normales(v: PackedVector3Array, ix: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(v.size())
	for t in range(0, ix.size(), 3):
		var a := ix[t]
		var b := ix[t + 1]
		var c := ix[t + 2]
		var x := (v[c] - v[a]).cross(v[b] - v[a])
		n[a] += x
		n[b] += x
		n[c] += x
	for i in n.size():
		n[i] = n[i].normalized()
	return n

static func mezcla(peinado: String, h: Dictionary) -> Mesh:
	var clave := "%s%s%s%s" % [peinado, h.padre, h.madre, h.zonas]
	if _mezclas.has(clave):
		return _mezclas[clave]
	var base := malla(peinado)
	var av := avatar(peinado)
	var cp := _campo(h.padre)
	var cm := _campo(h.madre)
	var cd := _campo(peinado)
	var giro := []
	for l in av.parpados:
		var s := Vector3.ZERO
		for uv in l:
			s += _corre(Vector2(uv[0], 1.0 - uv[1]), cp, cm, cd, h.zonas)
		giro.append(s / maxf(1.0, l.size()))
	if float(av.ojos[0][0][0]) < 0.0:
		giro.reverse()
	var am := ArrayMesh.new()
	am.blend_shape_mode = base.blend_shape_mode
	for f in base.get_blend_shape_count():
		am.add_blend_shape(base.get_blend_shape_name(f))
	for s in base.get_surface_count():
		var a := base.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var nom: String = base.surface_get_name(s)
		var dv := PackedVector3Array()
		dv.resize(v.size())
		var v2 := v.duplicate()
		var ojo := nom in ["globo", "cornea"]
		for i in v.size():
			var x := Vector3.ZERO
			if ojo:
				x = giro[0] if v[i].x > 0.0 else giro[1]
			elif col[i].r > 0.003:
				x = _corre(uv2[i], cp, cm, cd, h.zonas) * col[i].r
			dv[i] = x
			v2[i] = v[i] + x
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var dn := PackedVector3Array()
		if not ojo and nom != "mechon":
			var n0 := _normales(v, ix)
			var n1 := _normales(v2, ix)
			dn.resize(n.size())
			for i in n.size():
				dn[i] = n1[i] - n0[i]
				n[i] = (n[i] + dn[i]).normalized()
		a[Mesh.ARRAY_VERTEX] = v2
		a[Mesh.ARRAY_NORMAL] = n
		var bs := base.surface_get_blend_shape_arrays(s)
		# en la version web los gestos se guardan como diferencias (pesan la quinta parte): ahi no se les suma nada
		for f in (bs if base.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED else []):
			var w: PackedVector3Array = f[Mesh.ARRAY_VERTEX]
			var wn: PackedVector3Array = f[Mesh.ARRAY_NORMAL]
			for i in w.size():
				w[i] += dv[i]
				if not dn.is_empty():
					wn[i] = (wn[i] + dn[i]).normalized()
			f[Mesh.ARRAY_VERTEX] = w
			f[Mesh.ARRAY_NORMAL] = wn
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, bs)
		am.surface_set_name(am.get_surface_count() - 1, nom)
	_mezclas[clave] = am
	return am

# ------------------------------------------------------------------ materiales

## Barbas: de que foto sale y que tan cerrada
const BARBAS := {"sombra": ["construction_m_08", 0.55], "candado": ["business_m_05", 1.0], "bigote": ["medical_m_03", 1.0], "barba_corta": ["police_m_07", 0.85], "barba": ["m_adult_04", 1.0]}

## Largo, volumen, puntas y mechas: valen igual para el pelo de la cabeza y para los mechones sueltos
## corte: 0 completo, 1 a los hombros, 2 a la barbilla
static func _corte(m: ShaderMaterial, r: Dictionary, av: Dictionary) -> void:
	var y: Array = av.get("pelo_y", [1.3, 1.72])
	var hombre: bool = av.g == "m"
	m.set_shader_parameter("tenido", 1.0 if r.pelo != null else 0.0)
	m.set_shader_parameter("alturas", Vector2(y[0], y[1]))
	m.set_shader_parameter("centro", Vector3(0, float(y[1]) - 0.115, 0.0))
	m.set_shader_parameter("corte", [-9.0, 1.50 if hombre else 1.315, 1.55 if hombre else 1.372][clampi(int(r.get("corte", 0)), 0, 2)])
	m.set_shader_parameter("volumen", [-0.008, 0.0, 0.014][clampi(int(r.get("volumen", 1)), 0, 2)])
	var pu: String = str(r.get("puntas", ""))
	m.set_shader_parameter("puntas", 1.0 if pu != "" and int(r.get("mechas", 0)) == 0 else 0.0)
	m.set_shader_parameter("mechas", [0.0, 0.55, 0.95][clampi(int(r.get("mechas", 0)), 0, 2)] if pu != "" else 0.0)
	if pu != "":
		m.set_shader_parameter("color_puntas", lineal(pu))

## r: {avatar, piel: Vector3, pelo: Vector3 o null, ojo, herencia: {} o null}
static func material(sup: String, r: Dictionary) -> Material:
	var a: String = r.avatar
	var av := avatar(a)
	match sup:
		"rostro", "boca":
			var m := ShaderMaterial.new()
			m.shader = load("res://demo/codigo/rostro.gdshader")
			m.set_shader_parameter("foto", tex(a + "_c.jpg"))
			m.set_shader_parameter("relieve", tex(a + "_n.png"))
			m.set_shader_parameter("datos", tex(a + "_s.png"))
			m.set_shader_parameter("piel_d", v3(av.piel))
			m.set_shader_parameter("cuello_d", v3(av.cuello))
			m.set_shader_parameter("nuca_d", v3(av.get("nuca", av.cuello)))
			m.set_shader_parameter("piel", r.piel)
			m.set_shader_parameter("pelo_d", v3(av.pelo))
			m.set_shader_parameter("pelo", r.pelo if r.pelo != null else v3(av.pelo))
			m.set_shader_parameter("es_boca", sup == "boca")
			if av.has("calva"):
				m.set_shader_parameter("calva", 1.0)
				if r.pelo == null:
					m.set_shader_parameter("pelo", v3(av.get("color_pelo", [0.03, 0.017, 0.009])))
			else:
				_corte(m, r, av)
			if sup == "rostro":
				m.set_shader_parameter("pecas", float(r.get("pecas", 0.0)))
				m.set_shader_parameter("barba_propia", 1.0 if av.get("barba", false) else 0.0)
				var b: Array = BARBAS.get(str(r.get("barba", "")), [])
				if not b.is_empty():
					m.set_shader_parameter("foto_b", tex(b[0] + "_c.jpg"))
					m.set_shader_parameter("piel_b", v3(avatar(b[0]).piel))
					m.set_shader_parameter("barba", b[1])
					var pb: Vector3 = r.pelo if r.pelo != null else v3(av.pelo)
					m.set_shader_parameter("pelo_b", pb)
			if r.get("herencia") != null and sup == "rostro":
				var h: Dictionary = r.herencia
				var hombre: bool = av.g == "m"
				m.set_shader_parameter("mezcla", true)
				m.set_shader_parameter("regiones", tex("regiones.png"))
				for q in [["p", h.padre], ["m", h.madre]]:
					m.set_shader_parameter("foto_" + q[0], tex(q[1] + "_c.jpg"))
					m.set_shader_parameter("datos_" + q[0], tex(q[1] + "_s.png"))
					m.set_shader_parameter("piel_" + q[0], v3(avatar(q[1]).piel))
				var z: Array = h.zonas
				m.set_shader_parameter("zonas", Vector4(z[0], z[1], z[2], z[3]))
				m.set_shader_parameter("bigote_p", 1.0 if avatar(h.padre).barba else 0.0)
				# barba del padre y maquillaje de la madre no se heredan
				m.set_shader_parameter("fuerza_p", Vector4(1.0 if hombre else 0.45, 1.0, 0.0 if avatar(h.padre).barba else (0.9 if hombre else 0.25), 0.0 if avatar(h.padre).barba or not hombre else 0.9))
				m.set_shader_parameter("fuerza_m", Vector4(0.55 if hombre else 1.0, 1.0, 0.35 if hombre else 0.95, 0.8 if hombre else 1.0))
			return m
		"mechon":
			return _m("me%s%s%s" % [a, r.pelo, [r.get("corte", 0), r.get("volumen", 0), r.get("puntas", ""), r.get("mechas", 0)]], func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/mechon.gdshader")
				m.set_shader_parameter("foto", tex(a + "_o.png"))
				m.set_shader_parameter("propio", v3(av.pelo_o))
				m.set_shader_parameter("color", r.pelo if r.pelo != null else v3(av.pelo_o))
				_corte(m, r, av)
				return m)
		"globo":
			return _m("ojo" + r.ojo, func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/ojo.gdshader")
				m.set_shader_parameter("foto", tex("ojo_%s.png" % r.ojo))
				return m)
		"cornea":
			return _m("cornea", func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/cornea.gdshader")
				return m)
	return _m("pestana", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.07, 0.047, 0.035, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.6
		m.metallic_specular = 0.2
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		# de lejos cada pestana mide menos de un pixel y solo ensucia el ojo
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 2.8
		m.distance_fade_max_distance = 0.8
		return m)

static func _m(clave: String, f: Callable) -> Material:
	if not _mats.has(clave):
		_mats[clave] = f.call()
	return _mats[clave]


## Pelo de cartas: una hebra tras otra, del color que sea. "corte" 0..2, "puntas" y "mechas" pintan reflejos
static func cabello(r: Dictionary) -> Material:
	var av := avatar(r.avatar)
	var col: Vector3 = r.pelo if r.pelo != null else v3(av.get("color_pelo", [0.03, 0.017, 0.009]))
	return _m("cab%s%s%s" % [av.g, col, [r.get("corte", 0), r.get("puntas", ""), r.get("mechas", 0)]], func():
		var m := ShaderMaterial.new()
		m.shader = load("res://demo/codigo/cabello.gdshader")
		m.set_shader_parameter("mechones", load("res://demo/pelo/mechones.png"))
		m.set_shader_parameter("color", col)
		var hombre: bool = av.g == "m"
		m.set_shader_parameter("corte", [-9.0, 1.50 if hombre else 1.315, 1.56 if hombre else 1.385][clampi(int(r.get("corte", 0)), 0, 2)])
		m.set_shader_parameter("coronilla", 1.70 if hombre else 1.505)
		var pu: String = str(r.get("puntas", ""))
		m.set_shader_parameter("puntas", 1.0 if pu != "" and int(r.get("mechas", 0)) == 0 else 0.0)
		m.set_shader_parameter("mechas", [0.0, 0.28, 0.5][clampi(int(r.get("mechas", 0)), 0, 2)] if pu != "" else 0.0)
		if pu != "":
			m.set_shader_parameter("color_puntas", lineal(pu))
		return m)
